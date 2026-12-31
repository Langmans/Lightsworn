local _, ns = ...

-- A sound when you cast a seal, in place of the one the game has for all of them, and in a fight when it is about to
-- run out and when it is gone. The seal has a clock here, from your cast on, as the game hides your buffs in combat.

---@type Addon
local Addon = ns
local L = Addon.L

---@type AddonSealSounds
local M = Addon:NewModule("SealSounds")
M.title, M.description = L.SEALSOUNDS, L.SEALSOUNDS_DESC
M.paladinOnly = true

M.EACH_SEAL = "each" -- in place of a sound: every seal has its own, in sealSounds
M.VARIED = "varied" -- in place of a sound of one seal: any of its tries, another one each time
M.GAME_SOUND = "game" -- in place of a sound: what the game plays itself

M.defaults = {
    profile = {
        sealCast = M.GAME_SOUND, -- until the player says otherwise (AskSound.lua): EACH_SEAL, or a name as below
        castAsked = false, -- whether that was asked
        sealWeapon = true, -- the weapon in your hand sounds with a cast
        sealSoon = M.EACH_SEAL, -- or a name in LibSharedMedia, as the one below
        soonSeconds = 5, -- how long before the seal runs out that one sounds
        sealGone = M.EACH_SEAL,
        sealSounds = {}, -- seal -> its own sealCast, sealSoon and sealGone
    },
}
M.movedFrom = "CombatTracker"
M.moved = { "sealCast", "castAsked", "sealWeapon", "sealSoon", "soonSeconds", "sealGone", "sealSounds" }

for seal, own in pairs(Addon.sealSounds) do
    -- A cast comes often, so it varies; a warning is known by its one sound.
    M.defaults.profile.sealSounds[seal] =
        { sealCast = M.VARIED, sealSoon = own.sealSoon[1], sealGone = own.sealGone[1] }
end

M.shownSeal = Addon.SEALS[1].key -- the seal whose own sounds the options show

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
    if not seal then return end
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
    lastTry = (lastTry + math.random(Addon.SOUND_TRIES - 1) - 1) % Addon.SOUND_TRIES + 1
    return Addon.sealSounds[seal][setting][lastTry]
end

---Plays what is set for a seal.
---@param seal string its key
---@param setting string sealCast, sealSoon or sealGone
function M:PlaySeal(seal, setting)
    local name = self.db.profile[setting] --[[@as string]]
    if name == self.EACH_SEAL then name = self.OwnSound(seal, setting) end
    Addon.PlaySound(name)
    if setting == "sealCast" and name ~= self.GAME_SOUND and name ~= Addon.NO_SOUND then self:PlayWeapon() end
end

local casts = 0 -- of seals: a clock only goes on while its cast is the last
local on = false -- whether that one is still on you, as far as is known

---Plays a seal's sound in a fight, while it is on you. Its last is that it is gone.
---@param seal string its key
---@param setting "sealSoon"|"sealGone"
local function Warn(seal, setting)
    if not on or not M:IsEnabled() then return end
    on = setting ~= "sealGone"
    if InCombatLockdown() then M:PlaySeal(seal, setting) end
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
    Warn(seal, "sealGone")
end

---@param _ string the event
---@param unit string
---@param _cast string
---@param spell number
function M:OnSpellCast(_, unit, _cast, spell)
    local seal = Addon.OwnSeal(unit, spell)
    if not seal then return end
    casts, on = casts + 1, true
    self:PlaySeal(seal.key, "sealCast")
    self:AskSound(seal.key)
    SealSound(seal.key, "sealSoon", Addon.SEAL_LASTS - self.db.profile.soonSeconds)
    SealSound(seal.key, "sealGone", Addon.SEAL_LASTS)
end

function M:PLAYER_REGEN_ENABLED()
    self:AskSound()
end

function M:OnEnable()
    self:UnmuteGame()
    self:RegisterEvent("UNIT_SPELLCAST_SENT", "OnSpellSent")
    self:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED", "OnSpellCast")
    self:RegisterEvent("PLAYER_REGEN_ENABLED")
    self:RegisterMessage(Addon.messages.sealLost, "OnSealLost")
end

function M:OnDisable()
    self:UnmuteGame()
    self.askAbout = nil
end
