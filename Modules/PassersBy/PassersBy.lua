local _, ns = ...

-- A blessing for somebody outside the group: who just gave you something, your target, focus and who
-- those target, or whoever is near with a nameplate. The game hides the buffs this reads in combat, and
-- lets no addon change a casting button then, so it is for out of combat only.

---@type Addon
local Addon = ns
local L = Addon.L
local Yes = Addon.Yes

-- Who outside the group is offered a blessing, each with those before it: nobody, who gave you
-- something, your target and focus, everyone near.
Addon.SOCIAL_MODE_ORDER = { "never", "gift", "target", "nearby" }
Addon.socialModes = Addon.SelfKeyed(Addon.SOCIAL_MODE_ORDER)

local socialModes = Addon.socialModes

---@type AddonPassersBy
local M = Addon:NewModule("PassersBy")
M.title, M.description = L.PASSERS_BY, L.PASSERS_BY_DESC
M.paladinOnly = true
M.needsBlessings = true
M.defaults = { profile = { social = socialModes.target, crowd = 20, giftToast = true } }
M.moved = { "social", "crowd" }
M.answers = {}

local GIFT_TIME = 60 -- seconds in which to give something back
local PASS_TIME = 300 -- seconds a right-click passes over somebody
local DONE_TIME = 10 -- the same after blessing them: their buffs take a moment to show
local CAST_TIME = 3 -- seconds within which a click's blessing goes off
local SCAN_DELAY = 0.5 -- seconds to gather nameplates coming and going into one look
local NAMEPLATES = 40
local QUIET = 0.6 -- of the crowd, under which a crowd starts to count as gone
local QUIET_TIME = 30 -- seconds it takes that long to be gone

-- Whether there were too many players near to offer them all; since when there have been few.
Addon.crowded = false
---@type number?
local quietSince

-- The units a button can cast on, first choice first.
local UNITS = { "target", "focus", "targettarget", "focustarget" }

-- Who gave you something, by name.
---@type table<string, AddonStranger>
local givers = {}
-- Until when somebody is passed over, by name.
---@type table<string, number>
local passed = {}
-- Your buffs as last read: spell -> when it runs out. nil until the first read: what you had then is
-- nobody's gift.
---@type table<number, number>?
local had
-- The table for the next read; the two take turns.
---@type table<number, number>
local spare = {}
-- The player of the unit looked at.
local seen = {} --[[@as AddonStranger]]
-- Whom the last click was for, and when.
---@type string?, number
local clicked, clickedAt = nil, 0

---Picks a stranger's blessing: the first of their class's list they don't have. Never Salvation: they
---may be tanking.
---@param stranger AddonStranger
---@param has table<string, number>? the blessings they have; nil when that can't be seen
---@return boolean found
local function Pick(stranger, has)
    local me = Addon.me --[[@as AddonPaladin]]
    for _, key in ipairs(Addon.PRIORITIES[stranger.class]) do
        local open = key ~= "salvation" and me.known[key] and not (has and has[key])
        local spell = open and Addon:CastFor(key, stranger)
        if spell then
            stranger.key, stranger.spell = key, spell
            return true
        end
    end
    return false
end

---Reads a unit: a living friendly player outside the group, with the blessing for them. Not who has one
---of yours, which another would replace, or whose buffs the game won't tell.
---@param unit string
---@param stranger AddonStranger filled in
---@param flags boolean? who would get you flagged for PvP, instead of who would not
---@return boolean
local function ReadStranger(unit, stranger, flags)
    if not Yes(UnitIsPlayer(unit)) or not Yes(UnitCanAssist("player", unit)) then return false end
    stranger.flags = Yes(UnitIsPVP(unit)) and not Yes(UnitIsPVP("player"))
    if Yes(UnitIsDeadOrGhost(unit)) or stranger.flags ~= (flags == true) then return false end
    local name, _, class = Addon.FullName(unit), UnitClass(unit)
    if not name or not Addon.Readable(class) or Addon.memberByName[name] then return false end
    stranger.name, stranger.class, stranger.level = name, class, UnitLevel(unit)
    local yours = Addon.ReadAuras(unit, "HELPFUL|PLAYER", Addon.blessingBySpell)
    if not yours or next(yours) then return false end
    local has = Addon.ReadAuras(unit, "HELPFUL", Addon.blessingBySpell)
    return has ~= nil and Pick(stranger, has)
end

---Reads who cast an aura on you when they are no unit now: neither targeted nor with a nameplate.
---Only Forever tells; their own buffs and PvP flag stay unknown.
---@param aura AuraData
---@param stranger AddonStranger filled in
---@return boolean
local function ReadCaster(aura, stranger)
    local id = aura.auraInstanceID
    if not C_UnitAuras.GetAuraCasterGUID or not Addon.Readable(id) then return false end
    local guid = C_UnitAuras.GetAuraCasterGUID("player", id)
    if not Addon.Readable(guid) then return false end
    local _, class, _, _, _, first, second = GetPlayerInfoByGUID(guid --[[@as string]])
    -- Forever's eighth value, which the annotations of the game don't have.
    local level = select(8, GetPlayerInfoByGUID(guid --[[@as string]])) --[[@as number?]]
    local name = Addon.WholeName(first, second)
    if not name or not Addon.Readable(class) or not Addon.Readable(level) or Addon.memberByName[name] then
        return false
    end
    stranger.name, stranger.class, stranger.level = name, class, level --[[@as number]]
    return Pick(stranger)
end

---Whether somebody is not passed over now.
---@param name string
---@return boolean
local function IsOpen(name)
    local till = passed[name]
    return not till or till <= GetTime()
end

---Who gave you something the longest ago and has nothing back yet.
---@return AddonStranger?
local function NextGiver()
    ---@type AddonStranger?
    local first
    for name, giver in pairs(givers) do
        if giver.till <= GetTime() or Addon.memberByName[name] then
            givers[name] = nil
        elseif IsOpen(name) and (not first or giver.till < first.till) then
            first = giver
        end
    end
    return first
end

---Looks whether a giver is one of UNITS now, to cast on directly.
---@param giver AddonStranger
---@return boolean open false when they turn out to need nothing: they are forgotten
local function FindGiver(giver)
    giver.unit = nil
    for _, unit in ipairs(UNITS) do
        if Addon.FullName(unit) == giver.name then
            if ReadStranger(unit, giver) then
                giver.unit = unit
                return true
            end
            givers[giver.name] = nil
            return false
        end
    end
    return true
end

---The first of UNITS with something to give.
---@param flags boolean? who would get you flagged for PvP, instead of who would not
---@return AddonStranger?
local function NextUnit(flags)
    for _, unit in ipairs(UNITS) do
        if ReadStranger(unit, seen, flags) and IsOpen(seen.name) then
            seen.unit, seen.near = unit, nil
            return seen
        end
    end
    return nil
end

---Somebody in range with a nameplate.
---@return AddonStranger?
local function NextNear()
    seen.unit, seen.near = nil, true
    for index = 1, NAMEPLATES do
        local unit = "nameplate" .. index
        if ReadStranger(unit, seen) and IsOpen(seen.name) and Yes(C_Spell.IsSpellInRange(seen.spell, unit)) then
            return seen
        end
    end
    return nil
end

---Whether there are so many players near that offering them all would never end: more with a nameplate than
---the options' crowd. It lasts until there have been fewer than QUIET of it for QUIET_TIME, so walking
---past a crowd does not switch it on and off.
---@return boolean
local function Crowded()
    local crowd = M.db.profile.crowd --[[@as number]]
    local players = 0
    for index = 1, NAMEPLATES do
        if Yes(UnitIsPlayer("nameplate" .. index)) then players = players + 1 end
    end
    local now = GetTime()
    if crowd > 0 and players > crowd then
        Addon.crowded, quietSince = true, nil
    elseif not Addon.crowded then
        return false
    elseif crowd == 0 or players >= crowd * QUIET then
        quietSince = nil
        Addon.crowded = crowd > 0
    elseif not quietSince then
        quietSince = now
        Addon:Soon("UpdateBar", QUIET_TIME)
    elseif now - quietSince >= QUIET_TIME then
        Addon.crowded, quietSince = false, nil
    end
    return Addon.crowded
end

---Looks for who to bless next outside the group, into Addon.stranger. With nobody else, that is who you
---look at but would get you flagged for PvP, for the bar to say so. Counts the crowd for the borrowed keys.
function M.answers.FindStranger()
    Addon.stranger = nil
    local mode = M.db.profile.social --[[@as string]]
    if not Addon.me or mode == socialModes.never or IsInInstance() or IsMounted() then return end
    local giver = NextGiver()
    while giver and not FindGiver(giver) do
        giver = NextGiver()
    end
    if giver or mode == socialModes.gift then
        Addon.stranger = giver
        return
    end
    local near = mode == socialModes.nearby
    if near then Crowded() end
    Addon.stranger = NextUnit() or near and NextNear() or NextUnit(true)
end

---The macro for who is none of UNITS: the game takes no name of a player outside the group to cast
---on, but does to target.
---@param stranger AddonStranger
---@param peaceful? boolean its lines do nothing in a fight
---@return string
function Addon.StrangerMacro(stranger, peaceful)
    return ("/%s %s%s\n/cast [%shelp,nodead] %s\n/%s%s"):format(
        Addon.isEra and "targetexact" or "target",
        peaceful and "[nocombat] " or "",
        stranger.name,
        peaceful and "nocombat," or "",
        stranger.spell,
        UnitExists("target") and "targetlasttarget" or "cleartarget",
        peaceful and " [nocombat]" or ""
    )
end

---Says who gave you what, where you can give something back.
---@param giver AddonStranger
---@param spell number
local function TellGift(giver, spell)
    local profile = M.db.profile
    if not profile.giftToast or profile.social == socialModes.never or IsInInstance() then return end
    local key = Addon.BlessKey()
    Addon:ToastNews({
        key = "gift",
        title = L.GIFT:format(Addon.ClassTag(giver.class, Addon.ShortName(giver.name))),
        text = C_Spell.GetSpellName(spell),
        hint = key and L.REMIND_KEY:format(key) or L.REMIND_CLICK,
        icon = C_Spell.GetSpellTexture(spell),
    })
end

---Reads your buffs for new or renewed ones from a stranger.
local function ReadGifts()
    if not Addon.me then return end
    local now = wipe(spare)
    local index = 1
    while true do
        local ok, aura = pcall(C_UnitAuras.GetAuraDataByIndex, "player", index, "HELPFUL")
        if not ok then return end
        if aura == nil then break end
        if not Addon.Readable(aura) or not Addon.Readable(aura.spellId) or not Addon.Readable(aura.expirationTime) then
            return
        end
        local spell = aura.spellId --[[@as number]]
        local expires = aura.expirationTime --[[@as number]]
        now[spell] = expires
        if had and (not had[spell] or expires > had[spell] + 1) then
            local giver = { till = GetTime() + GIFT_TIME } --[[@as AddonStranger]]
            local source = aura.sourceUnit --[[@as string]]
            ---@type boolean
            local found
            if Addon.Readable(source) then
                found = ReadStranger(source, giver)
            else
                found = ReadCaster(aura, giver)
            end
            if found then
                local before = givers[giver.name]
                if not before or before.till <= GetTime() then TellGift(giver, spell) end
                givers[giver.name] = giver
            end
        end
        index = index + 1
    end
    had, spare = now, had or {}
end

---A mouse button went down or up on the square for strangers. The cast itself is the game's.
---@param button string
---@param down boolean
function M.answers:StrangerClicked(button, down)
    local stranger = Addon.stranger
    if not stranger then return end
    if button == "LeftButton" and down then
        clicked, clickedAt = stranger.name, GetTime()
    elseif button == "RightButton" and not down then
        passed[stranger.name] = GetTime() + PASS_TIME
        Addon:UpdateBar()
    end
end

---Whether somebody outside the group may be offered a blessing at all.
---@return boolean
function M.answers.OffersStrangers()
    return M.db.profile.social ~= socialModes.never
end

---Somebody's buffs changed: yours may be a gift, your target's change what to offer.
---@param _ string the event
---@param unit string
function M:OnUnitAura(_, unit)
    if unit == "player" then ReadGifts() end
    if unit == "player" or unit == "target" or unit == "focus" then Addon:QueueRefresh() end
end

---@param _ string the event
---@param unit string
---@param _cast string
---@param spellID number
function M:OnSpellCast(_, unit, _cast, spellID)
    if unit ~= "player" or not clicked or GetTime() - clickedAt > CAST_TIME then return end
    if not Addon.Readable(spellID) or not Addon.blessingBySpell[spellID] then return end
    givers[clicked] = nil
    passed[clicked] = GetTime() + DONE_TIME
    clicked = nil
    Addon:QueueRefresh()
end

---@param _ string the event
---@param unit string who has another target
function M:OnUnitTarget(_, unit)
    if unit == "target" or unit == "focus" then Addon:QueueRefresh() end
end

function M:OnNameplate()
    if self.db.profile.social == socialModes.nearby then Addon:Soon("UpdateBar", SCAN_DELAY) end
end

function M:OnEnable()
    self:StartAnswering()
    ReadGifts()
    for _, event in ipairs({ "PLAYER_TARGET_CHANGED", "PLAYER_FOCUS_CHANGED" }) do
        if C_EventUtils.IsEventValid(event) then
            self:RegisterEvent(event, function()
                Addon:QueueRefresh()
            end)
        end
    end
    self:RegisterEvent("UNIT_AURA", "OnUnitAura")
    self:RegisterEvent("UNIT_TARGET", "OnUnitTarget")
    self:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED", "OnSpellCast")
    self:RegisterEvent("NAME_PLATE_UNIT_ADDED", "OnNameplate")
    self:RegisterEvent("NAME_PLATE_UNIT_REMOVED", "OnNameplate")
end

function M:OnDisable()
    self:StopAnswering()
    Addon.stranger, Addon.crowded = nil, false
    -- What you get in the meantime is nobody's gift.
    had, quietSince, clicked = nil, nil, nil
    wipe(givers)
end

function M:GetOptions()
    return {
        args = {
            social = Addon.ModuleChoice(self, Addon.SOCIAL_MODE_ORDER, "SOCIAL_MODE", {
                name = L.SOCIAL_MODE,
                desc = L.SOCIAL_MODE_DESC,
                order = 1,
                width = "double",
            }),
            giftToast = Addon.ModuleSetting(self, {
                type = "toggle",
                name = L.GIFT_TOAST,
                desc = L.GIFT_TOAST_DESC,
                order = 3,
                width = "full",
                ---@return boolean
                disabled = function()
                    return self.db.profile.social == socialModes.never
                end,
            }),
            crowd = Addon.ModuleSetting(self, {
                type = "range",
                name = L.CROWD,
                desc = L.CROWD_DESC,
                order = 2,
                min = 0,
                max = 40,
                step = 1,
                ---@return boolean
                disabled = function()
                    return self.db.profile.social ~= socialModes.nearby
                end,
            }),
            macro = Addon.MacroOption(Addon.blessMacro, { order = 4 }),
        },
    }
end
