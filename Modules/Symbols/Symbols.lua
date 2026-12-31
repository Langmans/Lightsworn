local _, ns = ...

-- The Symbols of Kings: their number on the bar, a toast in a town when there are few, the way to a vendor
-- (Data\), and buying them there up to a number you set.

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

---A vendor opened: buys what you lack of the number you set, as far as your gold and the stock go.
function M:OnMerchant()
    local profile = self.db.profile
    if not profile.buySymbols or not Addon:UsesSymbols() then return end
    local need = profile.symbolsTo - C_Item.GetItemCount(Addon.SYMBOL_OF_KINGS)
    for index = 1, need > 0 and GetMerchantNumItems() or 0 do
        if GetMerchantItemID(index) == Addon.SYMBOL_OF_KINGS then
            local price, stock = Offer(index)
            local count = price and math.min(need, stock, math.floor(GetMoney() / price)) or 0
            if count <= 0 then return end
            Addon:Print(L.SYMBOLS_BUYING:format(count, GetMoneyString(count * price)))
            if profile.boughtToast then
                Addon:ToastNews({
                    key = "bought",
                    title = L.SYMBOLS_BOUGHT:format(count),
                    text = GetMoneyString(count * price),
                    icon = C_Item.GetItemIconByID(Addon.SYMBOL_OF_KINGS),
                })
            end
            local most = GetMerchantItemMaxStack(index)
            while count > 0 do
                local quantity = math.min(count, most)
                BuyMerchantItem(index, quantity)
                count = count - quantity
            end
            return
        end
    end
end

---Shows the way to the nearest vendor who sells them to your faction, in the route or waypoint addon you
---have. Nothing for who uses none.
function M.answers.GoToSymbols()
    if not Addon:UsesSymbols() then return end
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

function M:OnEnable()
    self:StartAnswering()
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
    local route = GoThere:Option(Addon.NAME, function(id)
        self.db.profile.route = id
    end)
    route.order, route.width = 5, "double"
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
            boughtToast = Setting({ type = "toggle", name = L.BOUGHT_TOAST, order = 4.5, width = "full" }),
        },
    }
end
