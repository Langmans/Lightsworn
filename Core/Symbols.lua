local _, ns = ...

-- The Symbols of Kings, one for every greater blessing: how many you carry, whether that is few, the way
-- to a vendor (Data\), and buying them there up to a number you set.

---@type Addon
local Addon = ns
local L = Addon.L

---Whether you can pay for a greater blessing: with a symbol, or without one by a Legacy talent.
---@return boolean
function Addon:CanPayGreater()
    local me = self.me
    return me ~= nil and (me.symbols > 0 or C_SpellBook.IsSpellKnown(self.REAGENT_ECONOMY))
end

---Whether you know a greater blessing that costs a symbol.
---@return boolean
function Addon:UsesSymbols()
    if not self.me or C_SpellBook.IsSpellKnown(self.REAGENT_ECONOMY) then return false end
    for _, def in pairs(self.blessingDefs) do
        for _, id in ipairs(def.greater) do
            if C_SpellBook.IsSpellKnown(id) then return true end
        end
    end
    return false
end

---How many you carry; nil when you use none.
---@return number?
function Addon:Symbols()
    local me = self.me
    return me and self:UsesSymbols() and me.symbols or nil
end

---Whether you use them and carry fewer than you want.
---@return boolean
function Addon:SymbolsLow()
    return (self:Symbols() or math.huge) < self.db.profile.symbolsLow
end

function Addon:ReadSymbols()
    local me = self.me
    if not me then return end
    local count = C_Item.GetItemCount(self.SYMBOL_OF_KINGS)
    if count == me.symbols then return end
    me.symbols = count
    self:QueueRefresh()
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
function Addon:BuySymbols()
    local profile = self.db.profile
    if not profile.buySymbols or not self:UsesSymbols() then return end
    local need = profile.symbolsTo - C_Item.GetItemCount(self.SYMBOL_OF_KINGS)
    for index = 1, need > 0 and GetMerchantNumItems() or 0 do
        if GetMerchantItemID(index) == self.SYMBOL_OF_KINGS then
            local price, stock = Offer(index)
            local count = price and math.min(need, stock, math.floor(GetMoney() / price)) or 0
            if count <= 0 then return end
            self:Print(L.SYMBOLS_BUYING:format(count, GetMoneyString(count * price)))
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
function Addon:GoToSymbols()
    if not self:UsesSymbols() then return end
    local side = UnitFactionGroup("player")
    ---@type LibGoTherePoint[]
    local spots = {}
    for _, vendor in ipairs(self.SYMBOL_VENDORS) do
        if not vendor.side or vendor.side == side then spots[#spots + 1] = vendor end
    end
    local goThere = LibStub("LibGoThere-1.0") --[[@as LibGoThere]]
    goThere:NavigateNearest(self.NAME, spots)
end

function Addon:SetupSymbols()
    if not self.me then return end
    self:ReadSymbols()
    self:RegisterEvent("BAG_UPDATE_DELAYED", "ReadSymbols")
    self:RegisterEvent("PLAYER_UPDATE_RESTING", "QueueRefresh")
    self:RegisterEvent("MERCHANT_SHOW", "BuySymbols")
end
