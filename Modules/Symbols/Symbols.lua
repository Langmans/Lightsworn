local _, ns = ...

-- The Symbols of Kings: their number on the bar, a toast in a town when there are few, the way to a vendor
-- (Data\), and buying them there up to a number you set. The same, but for the bar, for the Symbol of Divinity that
-- Divine Intervention takes; those vendors sell both.

---@type Addon
local Addon = ns
local L = Addon.L

---@type AddonSymbols
local M = Addon:NewModule("Symbols")
M.title, M.description = L.SYMBOLS_BOX, L.SYMBOLS_MODULE_DESC
M.paladinOnly = true
M.defaults = {
    profile = {
        remindSymbols = true,
        symbolsLow = 20,
        buySymbols = false,
        symbolsTo = 40,
        boughtToast = true,
        remindDivinity = true,
        buyDivinity = false,
        divinityTo = 2,
        route = "auto", -- which addon shows the way: a provider's id of LibGoThere
    },
}
M.moved = { "remindSymbols", "symbolsLow", "buySymbols", "symbolsTo" }
M.answers = {}

local GoThere = LibStub("LibGoThere-1.0") --[[@as LibGoThere]]
GoThere:Prefer(Addon.NAME, function()
    return M.db.profile.route
end)

local AGAIN = 1800 -- seconds until the toast comes again: you may stay in town
local SYMBOL_OF_DIVINITY = 17033
local INTERVENTION = Addon.rescueSpells.divineIntervention[1]

---Whether you have Divine Intervention and it takes a Symbol of Divinity: not with the Legacy talent.
---@return boolean
local function NeedsDivinity()
    return C_SpellBook.IsSpellKnown(INTERVENTION) and not C_SpellBook.IsSpellKnown(Addon.REAGENT_ECONOMY)
end

---@return string
local function InterventionName()
    return C_Spell.GetSpellName(INTERVENTION) or ""
end

---How many you carry; nil when you use none.
---@return number?
function M.answers.Symbols()
    local me = Addon.me
    return me and Addon:UsesSymbols() and me.symbols or nil
end

---Whether you use them and carry fewer than you want.
---@return boolean
function M.answers.SymbolsLow()
    return (Addon:Symbols() or math.huge) < M.db.profile.symbolsLow
end

---What a vendor asks for an item. Forever gives it as a table, Era as GetMerchantItemInfo's returns.
---@param index number
---@return number? price in copper for one; nil when it can't be bought for gold
---@return number stock math.huge without end
local function Offer(index)
    ---@type number?, number?, number?, boolean?, boolean?
    local price, size, available, purchasable, tokens
    if C_MerchantFrame and C_MerchantFrame.GetItemInfo then
        local info = C_MerchantFrame.GetItemInfo(index)
        if not info then return nil, 0 end
        price, size, available = info.price, info.stackCount, info.numAvailable
        purchasable, tokens = info.isPurchasable, info.hasExtendedCost
    else
        ---@diagnostic disable-next-line: wrong-flavor-api
        local _, _, cost, stack, left, can, _, extended = GetMerchantItemInfo(index)
        price, size, available, purchasable, tokens = cost, stack, left, can, extended
    end
    if purchasable == false or tokens or not price or price <= 0 then return nil, 0 end
    local batch = math.max(size or 1, 1) --[[@as number]]
    return price / batch, available and available >= 0 and available * batch or math.huge
end

---What to buy, and how to say so.
---@type AddonPurchase
local kings = {
    item = Addon.SYMBOL_OF_KINGS,
    key = "bought",
    ---@param count number
    ---@param price string
    ---@return string
    Buying = function(count, price)
        return L.SYMBOLS_BUYING:format(count, price)
    end,
    ---@param count number
    ---@return string
    Bought = function(count)
        return L.SYMBOLS_BOUGHT:format(count)
    end,
}
---@type AddonPurchase
local divinity = {
    item = SYMBOL_OF_DIVINITY,
    key = "boughtDivinity",
    ---@param count number
    ---@param price string
    ---@return string
    Buying = function(count, price)
        return L.DIVINITY_BUYING:format(InterventionName(), count, price)
    end,
    ---@param count number
    ---@return string
    Bought = function(count)
        return L.DIVINITY_BOUGHT:format(InterventionName(), count)
    end,
}

---The place of an item at the vendor.
---@param item number
---@return number?
local function FindAtVendor(item)
    for index = 1, GetMerchantNumItems() do
        if GetMerchantItemID(index) == item then return index end
    end
end

---Buys what you lack of a number, as far as gold and the vendor's stock go.
---@param purchase AddonPurchase
---@param upTo number
---@param gold number in copper
---@return number gold what is left of it: the game's own count follows only later
local function Buy(purchase, upTo, gold)
    local need = upTo - C_Item.GetItemCount(purchase.item)
    local index = need > 0 and FindAtVendor(purchase.item)
    if not index then return gold end
    local price, stock = Offer(index)
    local count = price and math.min(need, stock, math.floor(gold / price)) or 0
    if count <= 0 then return gold end
    local cost = count * price --[[@as number]]
    Addon:Print(purchase.Buying(count, GetMoneyString(cost)))
    if M.db.profile.boughtToast then
        Addon:ToastNews({
            key = purchase.key,
            title = purchase.Bought(count),
            text = GetMoneyString(cost),
            icon = C_Item.GetItemIconByID(purchase.item),
        })
    end
    local most = GetMerchantItemMaxStack(index)
    while count > 0 do
        local quantity = math.min(count, most)
        BuyMerchantItem(index, quantity)
        count = count - quantity
    end
    return gold - cost
end

---A vendor opened: buys what you want of each symbol.
function M:OnMerchant()
    local profile, gold = self.db.profile, GetMoney()
    if profile.buyDivinity and NeedsDivinity() then gold = Buy(divinity, profile.divinityTo, gold) end
    if profile.buySymbols and Addon:UsesSymbols() then Buy(kings, profile.symbolsTo, gold) end
end

---Shows the way to the nearest vendor who sells them to your faction, in the route or waypoint addon you
---have. Nothing for who uses none.
function M.answers.GoToSymbols()
    if not Addon:UsesSymbols() and not NeedsDivinity() then return end
    local side = UnitFactionGroup("player")
    ---@type LibGoTherePoint[]
    local spots = {}
    for _, vendor in ipairs(Addon.SYMBOL_VENDORS) do
        if not vendor.side or vendor.side == side then spots[#spots + 1] = vendor end
    end
    GoThere:NavigateNearest(Addon.NAME, spots)
end

Addon:AddReminder({
    key = "remind:symbols",
    solved = true,
    again = AGAIN,
    inTown = true,
    ---@return boolean
    On = function()
        return M:IsEnabled() and M.db.profile.remindSymbols
    end,
    Due = function()
        return Addon:SymbolsLow()
    end,
    ---@param toast LibCheersToast
    Fill = function(toast)
        toast.title = L.SYMBOLS:format(Addon:Symbols())
        toast.icon = C_Item.GetItemIconByID(Addon.SYMBOL_OF_KINGS)
        toast.text, toast.hint = L.SYMBOLS_WHERE, L.SYMBOLS_HINT
        toast.OnClick = function()
            Addon:GoToSymbols()
        end
    end,
})

Addon:AddReminder({
    key = "remind:divinity",
    solved = true,
    again = AGAIN,
    inTown = true,
    ---@return boolean
    On = function()
        return M:IsEnabled() and M.db.profile.remindDivinity
    end,
    ---@return boolean
    Due = function()
        return NeedsDivinity() and C_Item.GetItemCount(SYMBOL_OF_DIVINITY) == 0
    end,
    ---@param toast LibCheersToast
    Fill = function(toast)
        toast.title = L.DIVINITY_NONE:format(InterventionName())
        toast.icon = C_Item.GetItemIconByID(SYMBOL_OF_DIVINITY)
        toast.text, toast.hint = L.SYMBOLS_WHERE, L.SYMBOLS_HINT
        toast.OnClick = function()
            Addon:GoToSymbols()
        end
    end,
})

local carried = 0 -- Symbols of Divinity, at the last look

---Looks at the toast again once you bought or used one.
function M:OnBags()
    local count = C_Item.GetItemCount(SYMBOL_OF_DIVINITY)
    if count == carried then return end
    carried = count
    Addon:QueueRefresh()
end

function M:OnEnable()
    self:StartAnswering()
    self:RegisterEvent("BAG_UPDATE_DELAYED", "OnBags")
    self:RegisterEvent("MERCHANT_SHOW", "OnMerchant")
    self:RegisterEvent("PLAYER_UPDATE_RESTING", function()
        Addon:QueueRefresh()
    end)
end

function M:OnDisable()
    self:StopAnswering()
end

function M:GetOptions()
    ---@param option table
    ---@return table
    local function Setting(option)
        return Addon.ModuleSetting(self, option)
    end
    ---@param option table
    ---@param text string with the spell's name in it
    ---@return table
    local function ForIntervention(option, text)
        ---@return string
        option.name = function()
            return text:format(InterventionName())
        end
        ---@return boolean
        option.hidden = function()
            return not NeedsDivinity()
        end
        return Setting(option)
    end
    local route = GoThere:Option(Addon.NAME, function(id)
        self.db.profile.route = id
    end)
    route.order, route.width = 9, "double"
    return {
        args = {
            route = route,
            remindSymbols = Setting({
                type = "toggle",
                name = L.REMIND_SYMBOLS,
                desc = L.REMIND_SYMBOLS_DESC,
                order = 1,
            }),
            symbolsLow = Setting({ type = "range", name = L.SYMBOLS_LOW, order = 2, min = 1, max = 100, step = 1 }),
            buySymbols = Setting({ type = "toggle", name = L.BUY_SYMBOLS, desc = L.BUY_SYMBOLS_DESC, order = 3 }),
            symbolsTo = Setting({ type = "range", name = L.SYMBOLS_TO, order = 4, min = 1, max = 200, step = 1 }),
            remindDivinity = ForIntervention({ type = "toggle", order = 5, width = "full" }, L.REMIND_DIVINITY),
            buyDivinity = ForIntervention({
                type = "toggle",
                desc = L.BUY_SYMBOLS_DESC,
                order = 6,
                width = "double",
            }, L.BUY_DIVINITY),
            divinityTo = ForIntervention({ type = "range", order = 7, min = 1, max = 10, step = 1 }, L.SYMBOLS_TO),
            boughtToast = Setting({ type = "toggle", name = L.BOUGHT_TOAST, order = 8, width = "full" }),
        },
    }
end
