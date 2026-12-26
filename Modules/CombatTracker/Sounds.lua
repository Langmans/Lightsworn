local _, ns = ...

-- A sound when a buff comes, gets another stack or goes. In combat the game keeps auras secret, but it can be
-- told before the fight to play a file by itself. That goes by spell, so what is on the target is left out:
-- it may be another paladin's.
-- The seal has a clock of its own, from your cast on: that can warn beforehand too, stays quiet when you change
-- seals, and sounds only in a fight.

---@type Addon
local Addon = ns
local M = Addon:GetModule("CombatTracker") --[[@as AddonCombatTracker]]

local CHANNEL = "Master"
M.SOUND_ORDER = { "soundGain", "soundStack", "soundLost" }
---@type table<string, Enum.UnitAuraSoundTrigger>
local TRIGGERS = {
    soundGain = Enum.UnitAuraSoundTrigger.Added,
    soundStack = Enum.UnitAuraSoundTrigger.ApplicationsIncreased,
    soundLost = Enum.UnitAuraSoundTrigger.Removed,
}
local LSM = LibStub("LibSharedMedia-3.0") --[[@as LibSharedMedia-3.0]]
-- The addon's own sounds, shared with every addon that has a list of sounds: made by tools/sounds.mjs, and those of
-- a seal by tools/sounds/.
---@type table<string, string>
local OWN = {
    ["holy-chime"] = "Holy chime",
    shimmer = "Shimmer",
    ["soft-tick"] = "Soft tick",
    ["fading-light"] = "Fading light",
    ["low-bell"] = "Low bell",
}
for _, seal in ipairs({ "Righteousness", "Command" }) do
    for try = 1, 3 do
        OWN[("%s-soon-%d"):format(seal:lower(), try)] = ("%s, fading %d"):format(seal, try)
        OWN[("%s-gone-%d"):format(seal:lower(), try)] = ("%s, gone %d"):format(seal, try)
    end
end
for file, name in pairs(OWN) do
    local path = "Interface\\AddOns\\" .. Addon.NAME .. "\\Sounds\\" .. file .. ".ogg"
    LSM:Register("sound", Addon.NAME .. ": " .. name, path)
end

---@type number[]
local set = {} -- the game's IDs of the sounds that are set
local setFrom = "" -- what those were made from

---Whether a buff can have this sound.
---@param buff AddonTrackerBuff
---@param setting string of SOUND_ORDER
---@return boolean
function M:CanSound(buff, setting)
    if buff.onTarget or setting == "soundStack" and not buff.max then return false end
    return buff.key ~= "seal" or setting ~= "soundLost"
end

---The file of a sound; nil for none, or when its addon is gone.
---@param name string
---@return (string|number)? file its path, or its ID: LibSharedMedia has both
function M.SoundFile(name)
    return LSM:Fetch("sound", name, true) --[[@as (string|number)?]]
end

---Plays a sound now.
---@param name string
function M:PlaySound(name)
    local file = self.SoundFile(name)
    if file and not PlaySoundFile(file, CHANNEL) then Addon.Log("sound", tostring(file), "not played") end
end

function M:ClearSounds()
    for _, id in ipairs(set) do
        C_UnitAuras.RemoveAuraSound(id) ---@diagnostic disable-line: wrong-flavor-api
    end
    wipe(set)
    setFrom = ""
end

---Calls back for each sound the layout asks for.
---@param callback fun(buff: AddonTrackerBuff, setting: string, file: string|number)
local function EachSound(callback)
    for _, placed in ipairs(M.layout) do
        for _, setting in ipairs(M.SOUND_ORDER) do
            local file = M:CanSound(placed.buff, setting) and M.SoundFile(M:Of(placed.buff, setting))
            if file then callback(placed.buff, setting, file) end
        end
    end
end

---Sets the sounds anew when something in them changed.
function M:UpdateSounds()
    ---@type string[]
    local parts = {}
    EachSound(function(buff, setting, file)
        parts[#parts + 1] = buff.key .. setting .. file
    end)
    local from = table.concat(parts, " ")
    if from == setFrom then return end
    self:ClearSounds()
    local refused = false
    EachSound(function(buff, setting, file)
        local path = type(file) == "string" and file or nil
        local fileID = type(file) == "number" and file or nil
        for _, variant in ipairs(buff.variants) do
            for _, spell in ipairs(variant.spells) do
                local sound = {
                    unitToken = "player",
                    spellID = spell,
                    soundFileName = path,
                    soundFileID = fileID,
                    outputChannel = CHANNEL,
                }
                ---@diagnostic disable-next-line: wrong-flavor-api
                local id = C_UnitAuras.AddAuraSound(TRIGGERS[setting], sound)
                if id then
                    set[#set + 1] = id
                else
                    refused = true
                end
            end
        end
    end)
    -- What the game refused is tried again at the next update.
    if not refused then setFrom = from end
end

local casts = 0 -- of seals: a clock only goes on while its cast is the last

---Plays the sound of a setting so many seconds from now, when that is in a fight and no seal was cast since.
---@param setting "sealSoon"|"sealGone"
---@param delay number
local function SealSound(setting, delay)
    local cast = casts
    C_Timer.After(delay, function()
        if cast == casts and M.fighting and M:IsEnabled() then M:PlaySound(M.db.profile[setting]) end
    end)
end

---@param _ string the event
---@param unit string
---@param _cast string
---@param spell number
function M:OnSpellCast(_, unit, _cast, spell)
    local seal = unit == "player" and Addon.Readable(spell) and Addon.sealBySpell[spell]
    if not seal then return end
    self:SealCast(seal.key)
    casts = casts + 1
    for _, placed in ipairs(self.layout) do
        if placed.buff.key == "seal" then
            SealSound("sealSoon", Addon.SEAL_LASTS - self.db.profile.soonSeconds)
            SealSound("sealGone", Addon.SEAL_LASTS)
        end
    end
end
