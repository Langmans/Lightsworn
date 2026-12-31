local _, ns = ...

-- The paintings a bar can be filled with. Each buff has its own; all of them are in LibSharedMedia too, as straight
-- bar textures. Picked there for a bar of the tracker, a painting is bent to its shape and moves as the buff's own does.

---@type Addon
local Addon = ns
local M = Addon:GetModule("CombatTracker") --[[@as AddonCombatTracker]]
local LSM = LibStub("LibSharedMedia-3.0") --[[@as LibSharedMedia-3.0]]

-- What the files are called -> the buff they are for and what they look like: in English in every language, as
-- SharedMedia and the settings go by it.
local NAMES = {
    righteousness = "Righteousness (Lightning)",
    crusader = "Crusader (Sunfire)",
    command = "Command (Flame)",
    fury = "Fury (Lava)",
    light = "Light (Honey)",
    wisdom = "Wisdom (Water)",
    justice = "Justice (Gold plates)",
    holyShield = "Holy Shield (Holy fire)",
    redoubt = "Redoubt (Dark iron)",
    shieldsworn = "Shieldsworn (Ice crystal)",
    ironCreed = "Iron Creed (Glass plates)",
    infusion = "Infusion of Light (Ribbons)",
    divineFavor = "Divine Favor (Golden smoke)",
    defensive = "Divine Shield (Rose crystal)",
    bulwark = "Templar's Bulwark (Enamel shields)",
    freedom = "Blessing of Freedom (Runes)",
    forbearance = "Forbearance (Stripes)",
    vengeance = "Vengeance (Dark marble)",
    reckoning = "Reckoning (Slashes)",
    vigil = "Light's Vigil (Sunbeams)",
    -- Other ones for a buff, next to its own in the lists.
    paleIron = "Redoubt (Pale iron)",
    embers = "Blessing of Freedom (Embers)",
    paleMarble = "Vengeance (Pale marble)",
}

---@type table<string, string>
M.MATERIALS = {} -- the name in LibSharedMedia -> of the files
for art, name in pairs(NAMES) do
    name = Addon.NAME .. ": " .. name
    M.MATERIALS[name] = art
    LSM:Register("statusbar", name, "Interface\\AddOns\\" .. Addon.NAME .. "\\Art\\materials\\" .. art .. "-bar")
end

-- In how many pieces a rim and a ring are painted; as STACKS in tools/bend.mjs.
---@type table<string, number>
M.PIECES = { paleIron = 5, paleMarble = 5 }
for _, buff in ipairs(M.buffs) do
    for _, variant in ipairs(buff.max and buff.variants or {}) do
        M.PIECES[variant.key] = buff.max
    end
end

---The painting a buff's bar is filled with: that of the variant, or the one picked from LibSharedMedia.
---@param buff AddonTrackerBuff
---@param key string the variant's
---@return string? art nil when it is filled with something else
function M:Art(buff, key)
    local fill = self:Of(buff, "fill")
    if fill == self.fills.texture then return key end
    return fill == self.fills.media and self.MATERIALS[self:Of(buff, "media")] or nil
end

---Whether a buff's bar is filled with a painting.
---@param buff AddonTrackerBuff
---@return boolean
function M:Painted(buff)
    return self:Art(buff, buff.key) ~= nil
end
