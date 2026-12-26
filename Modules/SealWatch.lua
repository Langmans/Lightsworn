local _, ns = ...

-- Notices that your seal is gone before its time, by a purge or a click. In a fight the game hides your buffs, but
-- not whether Judgement can be cast, and that takes a seal.

---@type Addon
local Addon = ns

local JUDGEMENT = 20271
local DELAY = 0.3 -- seconds: when you change seals there is none for a moment

local watch = LibStub("AceEvent-3.0"):Embed({}) --[[@as AddonSealWatch]]
---@type string?
local seal -- the key of the one you cast last; nil when it is gone
local on = false -- whether it was seen on you since that cast
local queued = false

local function Look()
    queued = false
    if not seal then return end
    local usable, noMana = C_Spell.IsSpellUsable(JUDGEMENT)
    if not Addon.Readable(usable) or not Addon.Readable(noMana) then return end
    if usable then
        on = true
    elseif on and not noMana and not UnitIsDeadOrGhost("player") then
        local lost = seal
        seal = nil
        watch:SendMessage(Addon.messages.sealLost, lost)
    end
end

function watch:Queue()
    if not seal or queued then return end
    queued = true
    C_Timer.After(DELAY, Look)
end

---@param _ string the event
---@param unit string
---@param _cast string
---@param spell number
function watch:OnSpellCast(_, unit, _cast, spell)
    local cast = Addon.OwnSeal(unit, spell)
    if not cast or not C_SpellBook.IsSpellKnown(JUDGEMENT) then return end
    seal, on = cast.key, false
    self:Queue()
end

watch:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED", "OnSpellCast")
watch:RegisterEvent("SPELL_UPDATE_USABLE", "Queue")
