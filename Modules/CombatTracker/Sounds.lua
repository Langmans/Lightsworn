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
-- The addon's own sounds, shared with every addon that has a list of sounds. How they are made: tools/sounds/README.md.
---@type table<string, string>
local OWN = {
    ["holy-chime"] = "Holy chime",
    shimmer = "Shimmer",
    ["soft-tick"] = "Soft tick",
    ["fading-light"] = "Fading light",
    ["low-bell"] = "Low bell",
    ["bright-blade"] = "Bright blade",
    daybreak = "Daybreak",
    doomgong = "Doomgong",
    fervor = "Fervor",
    icefall = "Icefall",
    mending = "Mending",
    quake = "Quake",
    rime = "Rime",
    thunderhead = "Thunderhead",
    volley = "Volley",
    ["war-drum"] = "War drum",
}
local TRIES = 3
---@type table<string, table<string, string[]>>
local tries = {} -- seal -> setting -> the names of its sounds
for _, seal in ipairs(Addon.SEALS) do
    local own = { sealCast = {}, sealSoon = {}, sealGone = {} }
    -- Its name in English in every language, as SharedMedia and the settings go by it.
    local title = "Seal of " .. (seal.key == "crusader" and "the " or "") .. seal.key:gsub("^%l", string.upper)
    for try = 1, TRIES do
        for setting, words in pairs({
            sealCast = { "cast", "cast" },
            sealSoon = { "soon", "fading" },
            sealGone = { "gone", "gone" },
        }) do
            local name = ("%s, %s %d"):format(title, words[2], try)
            OWN[("%s-%s-%d"):format(seal.key, words[1], try)] = name
            own[setting][try] = Addon.NAME .. ": " .. name
        end
    end
    tries[seal.key] = own
    -- A cast comes often, so it varies; a warning is known by its one sound.
    M.defaults.profile.sealSounds[seal.key] =
        { sealCast = M.VARIED, sealSoon = own.sealSoon[1], sealGone = own.sealGone[1] }
end
for file, name in pairs(OWN) do
    local path = "Interface\\AddOns\\" .. Addon.NAME .. "\\Sounds\\" .. file .. ".ogg"
    LSM:Register("sound", Addon.NAME .. ": " .. name, path)
end

M.soundSeal = Addon.SEALS[1].key -- the seal whose own sounds the options show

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

-- What the game plays for every seal, one of the three each time. Other spells have it too, Inner Fire and Sweeping
-- Strikes among them, so it is muted only around the player's own cast.
local GAME_FILES = { 567953, 568511, 569015 }
local MUTED = 3 -- seconds; the longest of the three takes 2.5

---Lets the game's own sound for a seal be heard again. A mute outlives a reload, so the module starts with this too.
function M:UnmuteGame()
    self.muteEnds = nil
    for _, file in ipairs(GAME_FILES) do
        UnmuteSoundFile(file)
    end
end

local function UnmuteWhenDone()
    if M.muteEnds and GetTime() >= M.muteEnds then M:UnmuteGame() end
end

---Whether the seal has a place in the tracker.
---@return boolean
local function ShowsSeal()
    for _, placed in ipairs(M.layout) do
        if placed.buff.key == "seal" then return true end
    end
    return false
end

---Whether casting a seal sounds as in the game: for all of them, or for this one.
---@param seal string its key
---@return boolean
local function SoundsAsGame(seal)
    local profile = M.db.profile
    local name = profile.sealCast
    if name == M.EACH_SEAL then name = profile.sealSounds[seal].sealCast end
    return name == M.GAME_SOUND
end

---A seal is on its way: the game's sound has to be off before it is there, or on again when this seal keeps it.
---@param _ string the event
---@param unit string
---@param _target string?
---@param _cast string
---@param spell number
function M:OnSpellSent(_, unit, _target, _cast, spell)
    local seal = Addon.OwnSeal(unit, spell)
    if not seal or not ShowsSeal() then return end
    if SoundsAsGame(seal.key) then
        if self.muteEnds then self:UnmuteGame() end
        return
    end
    for _, file in ipairs(GAME_FILES) do
        MuteSoundFile(file)
    end
    self.muteEnds = GetTime() + MUTED
    C_Timer.After(MUTED, UnmuteWhenDone)
end

local lastTry = 1 -- of a sound that varies

---The sound a seal has of its own; of one that varies, another try than the last.
---@param seal string its key
---@param setting string sealCast, sealSoon or sealGone
---@return string name
function M.OwnSound(seal, setting)
    local name = M.db.profile.sealSounds[seal][setting]
    if name ~= M.VARIED then return name end
    lastTry = (lastTry + math.random(TRIES - 1) - 1) % TRIES + 1
    return tries[seal][setting][lastTry]
end

---Plays what is set for a seal.
---@param seal string its key
---@param setting string sealCast, sealSoon or sealGone
function M:PlaySeal(seal, setting)
    local name = self.db.profile[setting] --[[@as string]]
    if name == self.EACH_SEAL then name = self.OwnSound(seal, setting) end
    self:PlaySound(name)
    if setting == "sealCast" and name ~= self.GAME_SOUND and name ~= self.NO_SOUND then self:PlayWeapon() end
end

local casts = 0 -- of seals: a clock only goes on while its cast is the last
local on = false -- whether that one is still on you, as far as is known

---Plays a seal's sound in a fight, while it is on you. Its last is that it is gone.
---@param seal string its key
---@param setting "sealSoon"|"sealGone"
local function Warn(seal, setting)
    if not on or not M:IsEnabled() then return end
    on = setting ~= "sealGone"
    if M.fighting and ShowsSeal() then M:PlaySeal(seal, setting) end
end

---Plays a seal's sound so many seconds from now, when no seal was cast since.
---@param seal string its key
---@param setting "sealSoon"|"sealGone"
---@param delay number
local function SealSound(seal, setting, delay)
    local cast = casts
    C_Timer.After(delay, function()
        if cast == casts then Warn(seal, setting) end
    end)
end

---Your seal is gone, by a purge or by its time.
---@param _ string the message
---@param seal string its key
function M:OnSealLost(_, seal)
    self:SealOff()
    Warn(seal, "sealGone")
end

---@param _ string the event
---@param unit string
---@param _cast string
---@param spell number
function M:OnSpellCast(_, unit, _cast, spell)
    local seal = Addon.OwnSeal(unit, spell)
    if not seal then return end
    self:SealCast(seal.key)
    self:SealOn(seal.key)
    casts, on = casts + 1, true
    if not ShowsSeal() then return end
    self:PlaySeal(seal.key, "sealCast")
    self:AskSound(seal.key)
    SealSound(seal.key, "sealSoon", Addon.SEAL_LASTS - self.db.profile.soonSeconds)
    SealSound(seal.key, "sealGone", Addon.SEAL_LASTS)
end
