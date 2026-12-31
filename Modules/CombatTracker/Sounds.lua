local _, ns = ...

-- A sound when a buff comes, gets another stack or goes. In combat the game keeps auras secret, but it can be
-- told before the fight to play a file by itself. That goes by spell, so what is on the target is left out:
-- it may be another paladin's. That your seal is gone is for the module SpellSounds, which knows when you only changed it.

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
            local file = M:CanSound(placed.buff, setting) and Addon.SoundFile(M:Of(placed.buff, setting))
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
