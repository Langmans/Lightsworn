local _, ns = ...

-- A key for after a wipe: each press resurrects whoever should be next. It is for every class with a spell for that
-- outside of a fight, where an addon may still choose whom a button casts on.

---@type Addon
local Addon = ns
local L = Addon.L
local M = Addon:GetModule("Rescues") --[[@as AddonRescues]]

M.RESURRECT_COMMAND = "CLICK " .. Addon.Global("Resurrect") .. ":LeftButton"
_G["BINDING_NAME_" .. M.RESURRECT_COMMAND] = L.RESURRECT

-- By class, each rank from low to high. A druid of Era has only Rebirth, for in a fight.
local SPELLS = {
    PRIEST = { 2006, 2010, 10880, 10881, 20770 },
    SHAMAN = { 2008, 20609, 20610, 20776, 20777 },
    PALADIN = { 7328, 10322, 10324, 20772, 20773 },
    DRUID = not Addon.isEra and { 437138, 1237948, 1237949, 1237950, 1237951 } or nil,
}
---@type table<number, boolean>
local raises = {}
for _, ranks in pairs(SPELLS) do
    for _, id in ipairs(ranks) do
        raises[id] = true
    end
end
local OFFER_LASTS = 60 -- seconds somebody has to accept
-- The order after who can resurrect.
local TANK, OTHER, OFFERED = 10, 20, 100
-- The others by how much they have to do before the next pull, less than OTHER: a mage makes water for all who drink; a
-- warlock calls a demon, makes healthstones and a soulstone; a hunter raises the pet; a rogue poisons two weapons.
---@type table<string, number>
local BUSY = { MAGE = 11, WARLOCK = 12, HUNTER = 13, ROGUE = 14 }

-- Who is being resurrected, and when that stopped: done, so they have the question on their screen, or broken off.
---@type table<string, boolean>, table<string, number>
local coming, offered = {}, {}
-- A number per player, drawn once: two who press at the same time then choose differently among equals.
---@type table<string, number>
local luck = {}
local mySpells ---@type number[]?
local target ---@type string? whom you began to cast on, by the name the game gives

---How soon somebody's turn is: the lowest is first.
---@param member AddonMember
---@return number
local function Turn(member)
    local turn = M.RaiserRank(member) or Addon.Tanks(member) and TANK or BUSY[member.class] or OTHER
    if GetTime() - (offered[member.name] or -OFFER_LASTS) < OFFER_LASTS then turn = turn + OFFERED end
    luck[member.name] = luck[member.name] or math.random()
    -- Then the highest level, then the draw.
    return turn - member.level / 100 + luck[member.name] / 1000
end

---@param member AddonMember
---@param spell string
---@return boolean
local function CanRaise(member, spell)
    local unit = member.unit
    if member.owner or not member.online or not Addon.Yes(UnitIsDeadOrGhost(unit)) then return false end
    if not Addon.Yes(UnitIsVisible(unit)) or Addon.Yes(UnitHasIncomingResurrection(unit)) then return false end
    local inRange = C_Spell.IsSpellInRange(spell, unit)
    return not Addon.Readable(inRange) or inRange ~= false
end

---Whoever should be next.
---@param spell string
---@return AddonMember?
local function Next(spell)
    ---@type AddonMember?, number
    local best, first = nil, math.huge
    for _, member in ipairs(Addon.members) do
        if CanRaise(member, spell) then
            local turn = Turn(member)
            if turn < first then
                best, first = member, turn
            end
        end
    end
    return best
end

---Aims the button as it is pressed. In a fight the game lets nothing change, and has no such spell either.
---@param button Button
---@param _ string the mouse button
---@param down boolean
local function Aim(button, _, down)
    if InCombatLockdown() then return end
    local id = M:IsEnabled() and Addon.HighestKnown(mySpells --[[@as number[] ]])
    local spell = id and C_Spell.GetSpellName(id)
    local member = spell and Next(spell)
    button:SetAttribute("type", member and "spell" or nil)
    button:SetAttribute("spell", spell or nil)
    button:SetAttribute("unit", member and member.unit)
    if down and spell and not member then Addon:Print(L.RESURRECT_NOBODY) end
end

---Shown, or the game would not click it, but without a size.
---@return Button
local function NewButton()
    local button = CreateFrame("Button", Addon.Global("Resurrect"), UIParent, "SecureActionButtonTemplate") --[[@as Button]]
    button:RegisterForClicks("AnyUp", "AnyDown")
    button:SetScript("PreClick", Aim)
    return button
end

---@param _ string the event
---@param unit string
function M:OnIncoming(_, unit)
    local member = Addon.memberByUnit[unit]
    if not member then return end
    local now = Addon.Yes(UnitHasIncomingResurrection(unit))
    if coming[member.name] and not now then offered[member.name] = GetTime() end
    coming[member.name] = now
end

---@param _ string the event
---@param unit string
---@param name string whom it is cast on
function M:OnRaiseSent(_, unit, name)
    if unit == "player" then target = Addon.Readable(name) and name ~= "" and name or nil end
end

---@param _ string the event
---@param unit string
---@param _cast string
---@param spell number
function M:OnRaiseStart(_, unit, _cast, spell)
    if unit ~= "player" or not self.db.profile.announce or not target then return end
    local channel = Addon.Channel()
    if not channel or not Addon.Readable(spell) or not raises[spell] then return end
    Addon:Say(L.RESURRECT_SAY:format(target), channel)
end

---Whether your class can resurrect outside of a fight.
---@return boolean
function M.CanResurrect()
    return mySpells ~= nil
end

---Makes the button, for who has a use for it. In a fight it waits for the end.
function M:SetupResurrect()
    local _, class = UnitClass("player")
    mySpells = SPELLS[class]
    if not mySpells or InCombatLockdown() then return end
    self.resurrect = self.resurrect or NewButton()
    self:RegisterEvent("INCOMING_RESURRECT_CHANGED", "OnIncoming")
    self:RegisterEvent("UNIT_SPELLCAST_SENT", "OnRaiseSent")
    self:RegisterEvent("UNIT_SPELLCAST_START", "OnRaiseStart")
end
