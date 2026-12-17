local _, ns = ...

-- PallyPower's messages (prefix PLPWR) come from LibPallyPowerSync-1.0: this is its codec for this
-- client's classes, blessings and auras. Who may do what is Core\Plan.lua's.

---@type Addon
local Addon = ns

---@param defs table<string, AddonGift>
---@return table<string, number>
local function Numbers(defs)
    ---@type table<string, number>
    local numbers = {}
    for key, def in pairs(defs) do
        numbers[key] = def.wire
    end
    return numbers
end

local Sync = LibStub("LibPallyPowerSync-1.0") --[[@as LibPallyPowerSync]]
Addon.Sync = Sync
Addon.Wire = Sync:NewCodec({
    classes = Addon.CLASS_ORDER,
    blessings = Numbers(Addon.blessingDefs),
    auras = Numbers(Addon.auraDefs),
})
