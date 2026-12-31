local _, ns = ...

-- A sound of its own for a spell, in place of the game's: casting a seal, Judgement, which sounds like the seal it
-- judges, and what saves a life. In a fight also when your seal is about to run out and when it is gone. And how many
-- copies Unsealed Wrath keeps of it. The seal has a clock here, from your cast on, as the game hides your buffs in
-- combat.

---@type Addon
local Addon = ns
local L = Addon.L

---@type AddonSpellSounds
local M = Addon:NewModule("SpellSounds")
M.title, M.description = L.SPELLSOUNDS, L.SPELLSOUNDS_DESC
M.paladinOnly = true

M.EACH_SEAL = "each" -- in place of a sound: every seal has its own, in sealSounds
M.VARIED = "varied" -- in place of a sound of one seal or ability: any of its tries, another one each time
M.GAME_SOUND = "game" -- in place of a sound: what the game plays itself

M.defaults = {
    profile = {
        sealCast = M.EACH_SEAL, -- or GAME_SOUND, or a name in LibSharedMedia
        judgement = M.EACH_SEAL, -- the same
        sealWeapon = true, -- the weapon in your hand sounds with the cast of a seal
        sealSoon = M.EACH_SEAL, -- or a name, as the one below
        soonSeconds = 5, -- how long before the seal runs out that one sounds
        sealGone = M.EACH_SEAL,
        copyFirst = M.EACH_SEAL, -- Unsealed Wrath kept a copy of your seal, or a name
        copySecond = M.EACH_SEAL,
        copyThird = M.EACH_SEAL,
        copyAgain = false, -- the third is heard with every hit until you change seals
        layOnHands = M.VARIED, -- or GAME_SOUND, or a name
        divineShield = M.VARIED, -- the same, for Divine Protection too: they do the same
        sealSounds = {}, -- seal -> its own sealCast, judgement, sealSoon and sealGone
    },
}
M.COPIES = { "copyFirst", "copySecond", "copyThird" }
-- What saves a life: the setting of its sound, and its spells, one of each name first.
---@type { setting: string, names: number[], spells: number[] }[]
M.ABILITIES = {
    { setting = "layOnHands", names = { 633 }, spells = { 633, 2800, 10310 } },
    { setting = "divineShield", names = { 642, 498 }, spells = { 642, 1020, 498, 5573 } },
}
---@type table<number, string>
local abilities = {} -- spell -> its setting
for _, ability in ipairs(M.ABILITIES) do
    for _, spell in ipairs(ability.spells) do
        abilities[spell] = ability.setting
    end
end
M.movedFrom = "CombatTracker"
M.moved = { "sealCast", "sealWeapon", "sealSoon", "soonSeconds", "sealGone", "sealSounds" }

for seal, own in pairs(Addon.sealSounds) do
    -- A cast comes often, so it varies; a warning is known by its one sound.
    M.defaults.profile.sealSounds[seal] =
        { sealCast = M.VARIED, judgement = M.VARIED, sealSoon = own.sealSoon[1], sealGone = own.sealGone[1] }
    for count, setting in ipairs(M.COPIES) do
        M.defaults.profile.sealSounds[seal][setting] = own.copy[count]
    end
end

M.shownSeal = Addon.SEALS[1].key -- the seal whose own sounds the options show

local JUDGEMENT = 20271

-- What the game plays itself: file -> how many seconds it is muted from your cast on, a bit longer than it takes.
-- Other spells have these too, so never longer than that. A seal has one of three each time, as do Inner Fire and
-- Sweeping Strikes. The first of the others is under nearly every holy spell. The second of Judgement is Consecration's
-- too, that of Lay on Hands a priest's Desperate Prayer's, and that of Divine Shield is every magic shield's.
---@type table<string, table<number, number>>
local GAME_FILES = {
    sealCast = { [567953] = 3, [568511] = 3, [569015] = 3 },
    judgement = { [569763] = 1, [569768] = 2 },
    layOnHands = { [569763] = 1, [568145] = 3 },
    divineShield = { [569763] = 1, [569738] = 3 },
}
---@type table<number, number>
local muted = {} -- file -> when it may be heard again, by GetTime

---Lets the game's own sounds for a spell be heard again.
---@param setting string one of GAME_FILES
local function Unmute(setting)
    for file in pairs(GAME_FILES[setting]) do
        UnmuteSoundFile(file)
        muted[file] = nil
    end
end

local function UnmuteWhenDone()
    for file, ends in pairs(muted) do
        if GetTime() >= ends then
            UnmuteSoundFile(file)
            muted[file] = nil
        end
    end
end

---A mute outlives a reload, so the module starts with this too.
local function UnmuteAll()
    for setting in pairs(GAME_FILES) do
        Unmute(setting)
    end
end

---Whether a spell sounds as in the game: for all seals, or for this one.
---@param setting string one of GAME_FILES
---@param seal string? the key of the one that is cast or judged
---@return boolean
local function SoundsAsGame(setting, seal)
    local profile = M.db.profile
    local name = profile[setting] --[[@as string]]
    if seal and name == M.EACH_SEAL then name = profile.sealSounds[seal][setting] end
    return name == M.GAME_SOUND
end

local casts = 0 -- of seals: a clock only goes on while its cast is the last
---@type string?
local current -- the key of the seal on you, as far as is known

---What a spell of yours is here.
---@param unit string
---@param spell number
---@return string? setting one of GAME_FILES
---@return string? seal the key of the one that is cast or judged
local function Heard(unit, spell)
    local seal = Addon.OwnSeal(unit, spell)
    if seal then return "sealCast", seal.key end
    if unit ~= "player" or not Addon.Readable(spell) then return end
    if spell == JUDGEMENT and current then return "judgement", current end
    return abilities[spell]
end

---A spell is on its way: the game's sound has to be off before it is there, or on again when it stays.
---@param _ string the event
---@param unit string
---@param _target string?
---@param _cast string
---@param spell number
function M:OnSpellSent(_, unit, _target, _cast, spell)
    local setting, seal = Heard(unit, spell)
    if not setting then return end
    if SoundsAsGame(setting, seal) then
        Unmute(setting)
        return
    end
    for file, seconds in pairs(GAME_FILES[setting]) do
        MuteSoundFile(file)
        muted[file] = GetTime() + seconds
        C_Timer.After(seconds, UnmuteWhenDone)
    end
end

local lastTry = 1 -- of a sound that varies

---@param tries string[]
---@return string name another try than the last
local function Vary(tries)
    lastTry = (lastTry + math.random(Addon.SOUND_TRIES - 1) - 1) % Addon.SOUND_TRIES + 1
    return tries[lastTry]
end

---The sound a seal has of its own; of one that varies, another try than the last.
---@param seal string its key
---@param setting string sealCast, judgement, sealSoon or sealGone
---@return string name
function M.OwnSound(seal, setting)
    local name = M.db.profile.sealSounds[seal][setting]
    return name == M.VARIED and Vary(Addon.sealSounds[seal][setting]) or name
end

---Plays what is set for an ability.
---@param setting string that of one of ABILITIES
function M:PlayAbility(setting)
    local name = self.db.profile[setting] --[[@as string]]
    Addon.PlaySound(name == self.VARIED and Vary(Addon.abilitySounds[setting]) or name)
end

---Plays what is set for a seal.
---@param seal string its key
---@param setting string sealCast, judgement, sealSoon or sealGone
function M:PlaySeal(seal, setting)
    local name = self.db.profile[setting] --[[@as string]]
    if name == self.EACH_SEAL then name = self.OwnSound(seal, setting) end
    Addon.PlaySound(name)
    if setting == "sealCast" and name ~= self.GAME_SOUND and name ~= Addon.NO_SOUND then self:PlayWeapon() end
end

---Plays a seal's sound in a fight, while it is on you. Its last is that it is gone.
---@param seal string its key
---@param setting "sealSoon"|"sealGone"
local function Warn(seal, setting)
    if not current or not M:IsEnabled() then return end
    if setting == "sealGone" then current = nil end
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

---Unsealed Wrath kept a copy of your seal.
---@param _ string the message
---@param seal string its key
---@param count number how many there are now
---@param full boolean there were as many already
function M:OnEchoStored(_, seal, count, full)
    if full and not self.db.profile.copyAgain then return end
    self:PlaySeal(seal, self.COPIES[count])
end

---A setting changed: the copies are counted only while one has a sound.
function M:QueueUpdate()
    local wants = false
    for _, setting in ipairs(self.COPIES) do
        wants = wants or self.db.profile[setting] ~= Addon.NO_SOUND
    end
    Addon.echoWatch:Follow(self:GetName(), wants and self:IsEnabled())
end

---@param _ string the event
---@param unit string
---@param _cast string
---@param spell number
function M:OnSpellCast(_, unit, _cast, spell)
    local setting, seal = Heard(unit, spell)
    if not setting then return end
    if not seal then
        self:PlayAbility(setting)
        return
    end
    self:PlaySeal(seal, setting)
    if setting == "judgement" then return end
    casts, current = casts + 1, seal
    SealSound(seal, "sealSoon", Addon.SEAL_LASTS - self.db.profile.soonSeconds)
    SealSound(seal, "sealGone", Addon.SEAL_LASTS)
end

function M:OnEnable()
    UnmuteAll()
    self:RegisterEvent("UNIT_SPELLCAST_SENT", "OnSpellSent")
    self:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED", "OnSpellCast")
    self:RegisterMessage(Addon.messages.sealLost, "OnSealLost")
    self:RegisterMessage(Addon.messages.echoStored, "OnEchoStored")
    self:QueueUpdate()
end

function M:OnDisable()
    UnmuteAll()
    current = nil
    Addon.echoWatch:Follow(self:GetName(), false)
end
