local _, ns = ...

-- The Symbols of Kings, one for every greater blessing: how many you carry, and so whether you can cast one.
-- Modules\Symbols has the rest.

---@type Addon
local Addon = ns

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

function Addon:ReadSymbols()
    local me = self.me
    if not me then return end
    local count = C_Item.GetItemCount(self.SYMBOL_OF_KINGS)
    if count == me.symbols then return end
    me.symbols = count
    self:QueueRefresh()
end

function Addon:SetupSymbols()
    if not self.me then return end
    self:ReadSymbols()
    self:RegisterEvent("BAG_UPDATE_DELAYED", "ReadSymbols")
end
