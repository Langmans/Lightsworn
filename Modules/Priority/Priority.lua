local _, ns = ...

-- What to press next, on WoW: Forever. In combat the game keeps cooldowns secret, but an addon may let it draw
-- by them. So every spell has an icon on the same spot, in the order of the priority, and the game lights those
-- that are ready: the one on top is the one to press. What the spells ask besides, as a seal or an undead, is
-- known to the addon and decides whether an icon takes part.

---@type Addon
local Addon = ns
local L, Skin = Addon.L, Addon.Skin
local Known = Addon.HighestKnown

---@type AddonPriority
local M = Addon:NewModule("Priority")
M.title = L.PRIORITY
M.description = L.PRIORITY_DESC
M.paladinOnly = true

local UNDEAD, DEMON = 6, 3 -- the game's numbers for kinds of creatures

-- Every rank from low to high. The seal is the one you cast last.
---@type table<string, AddonPrioritySpell>
M.SPELLS = {
    judgement = { key = "judgement", ranks = { 20271 }, sealed = true },
    swiftJudgement = { key = "swiftJudgement", ranks = { 1310994 }, sealed = true },
    hammerOfWrath = { key = "hammerOfWrath", ranks = { 24275, 24274, 24239 }, chance = true },
    holyStrike = { key = "holyStrike", ranks = { 679, 678, 1866, 680, 2495, 5569, 10332, 10333 } },
    seal = { key = "seal", ranks = {} },
    consecration = { key = "consecration", ranks = { 26573, 20116, 20922, 20923, 20924 } },
    exorcism = {
        key = "exorcism",
        ranks = { 879, 5614, 5615, 10312, 10313, 10314 },
        against = { [UNDEAD] = true, [DEMON] = true },
        chance = true,
    },
    holyShock = { key = "holyShock", ranks = { 1311606, 20473, 20929, 20930 } },
    holyShield = { key = "holyShield", ranks = { 20925, 20927, 20928, 1239570 } },
}

-- The order per build, after the rotations of WoWSims Forever; what a build lacks is left out.
---@type table<string, string[]>
M.LISTS = {
    protection = {
        "judgement",
        "swiftJudgement",
        "seal",
        "consecration",
        "holyShock",
        "holyShield",
        "holyStrike",
        "exorcism",
        "hammerOfWrath",
    },
    shock = {
        "judgement",
        "swiftJudgement",
        "consecration",
        "seal",
        "holyStrike",
        "holyShock",
        "hammerOfWrath",
        "exorcism",
        "holyShield",
    },
    retribution = {
        "judgement",
        "swiftJudgement",
        "hammerOfWrath",
        "holyStrike",
        "seal",
        "consecration",
        "exorcism",
        "holyShock",
        "holyShield",
    },
}
-- The seal before you cast one: the first of these you know.
local FIRST_SEALS = { protection = { "fury", "righteousness" }, other = { "command", "righteousness" } }

M.defaults = {
    profile = {
        source = "own", -- who says what is next: this list, or a provider's key (Providers.lua)
        hideTheirs = true, -- whether that provider's own display goes
        show = Addon.showModes.target,
        list = true, -- all of them in small below it
        icons = true, -- those below your character
        taunt = true, -- before all else, when your target attacks who does not tank (Taunt.lua)
        keys = true, -- the key to press, on the big icon
        glow = "next", -- what glows: a glowMode (BarGlow.lua)
        glowBars = true, -- on your action bars
        glowCooldowns = true, -- in the game's Cooldown Manager
        glowColor = { r = 1, g = 0.82, b = 0.2 },
        scale = 1,
        x = 0,
        y = -230,
    },
    char = {
        order = {}, -- your own; empty: by the build
        off = {}, -- spell -> true for those left out
    },
}

local UPDATE_DELAY = 0.2 -- seconds to gather a burst of changes into one update
local TICK = 0.1 -- seconds between two looks, while it shows
local LEAD = 0.5 -- seconds before a spell is ready that it lights
local SEAL_LEAD = 2 -- the same before the seal runs out
local SIZE, SMALL, GAP = 44, 22, 3
M.SIZE, M.SMALL, M.GAP = SIZE, SMALL, GAP
local KEY_FONT = 14
local LEVELS = 3 -- frame levels per icon, as ElvUI's border lies above its box

-- What changes which key casts a spell.
local BAR_EVENTS = { "ACTIONBAR_SLOT_CHANGED", "ACTIONBAR_PAGE_CHANGED", "UPDATE_BINDINGS" }

---@type AddonPriorityIcon[]
M.shown = {}
M.taunts = 0 -- how many of those are taunts, which come first and are not in the list
---@type table<string, AddonPriorityIcon>
local icons = {}
local sealEnds = 0
---@type AddonTrackerVariant?
local lastSeal
local stale = true -- whether a cooldown changed since the last look

-- What turns the time left of a cooldown into an icon's alpha: lit once there is next to none.
---@type LuaCurveObject
local readiness
-- The other way around, for what comes after it.
---@type LuaCurveObject
local waiting

---@return string build a key of LISTS
function M:Build()
    if Known(self.SPELLS.holyShield.ranks) then return "protection" end
    return Known(self.SPELLS.holyShock.ranks) and "shock" or "retribution"
end

---Your own order, or that of your build.
---@return string[]
function M:Order()
    local own = self.db.char.order
    return own[1] and own or self.LISTS[self:Build()]
end

---The seal to show: the one you had last, else the usual one of the build. A buff's ID can differ from its spell's,
---so it goes by the ranks you know.
---@return number?
local function Seal()
    local last = lastSeal and Known(lastSeal.spells)
    if last then return last end
    for _, key in ipairs(FIRST_SEALS[M:Build()] or FIRST_SEALS.other) do
        for _, variant in ipairs(Addon.SEALS) do
            local id = variant.key == key and Known(variant.spells)
            if id then return id end
        end
    end
end

---The spell ID by which you have this one.
---@param spell AddonPrioritySpell
---@return number?
function M:Have(spell)
    if spell.key == "seal" then return Seal() end
    return Known(spell.ranks)
end

---Reads the seal you have on; while the game hides it, in combat and in a battleground, what was known stays.
local function ReadSeal()
    if C_Secrets.ShouldAurasBeSecret() then return end
    local ends = 0
    for _, variant in ipairs(Addon.SEALS) do
        local name = C_Spell.GetSpellName(variant.spells[1])
        local aura = name and C_UnitAuras.GetAuraDataBySpellName("player", name, "HELPFUL")
        if aura then
            if not Addon.Readable(aura.expirationTime) then return end
            ends, lastSeal = aura.expirationTime, variant
        end
    end
    sealEnds = ends
end

---The text for the key on a big icon.
---@param box Frame
---@param icon Texture
---@return FontString
function M.KeyText(box, icon)
    local text = Skin.Text(box, KEY_FONT)
    text:SetPoint("TOPRIGHT", icon, "TOPRIGHT", 0, -1)
    return text
end

---@param spell AddonPrioritySpell
---@return AddonPriorityIcon
local function MakeIcon(spell)
    local front, icon = Skin.IconBox(M.listFrame, SIZE)
    front:SetPoint("CENTER")
    local small, smallIcon = Skin.IconBox(M.listFrame, SMALL)
    local cooldown = CreateFrame("Cooldown", nil, small, "CooldownFrameTemplate") --[[@as AddonPriorityCooldown]]
    cooldown:SetAllPoints(smallIcon)
    cooldown:SetDrawEdge(false)
    cooldown:SetHideCountdownNumbers(true)
    return {
        spell = spell,
        front = front,
        icon = icon,
        key = M.KeyText(front, icon),
        small = small,
        smallIcon = smallIcon,
        cooldown = cooldown,
        glow = M.NewGlow(M.ownGlow),
        gate = CreateFrame("Frame", nil, M.ownGlow),
        id = 0,
    }
end

---Whether a spell takes part now, apart from its cooldown.
---@param shown AddonPriorityIcon
---@param now number
---@param victim AddonMember? whom to taunt your target off
---@return boolean
local function TakesPart(shown, now, victim)
    local spell = shown.spell
    if spell.taunt then
        if not victim then return false end
        local fury = lastSeal == Addon.sealByKey.fury and sealEnds > now
        if fury ~= (spell.sealed == true) then return false end
    end
    if spell.key == "seal" then
        if sealEnds - now >= SEAL_LEAD then return false end
    elseif spell.sealed and sealEnds <= now then
        return false
    end
    if spell.against then
        local _, kind = UnitCreatureType("target")
        ---@diagnostic disable-next-line: secret-table-key
        if not Addon.Readable(kind) or not spell.against[kind] then return false end
    end
    return Addon.Yes((C_Spell.IsSpellUsable(shown.id)))
end

---@param shown AddonPriorityIcon
---@param ready number 1 when it is ready
---@param wait number 1 when it is not
local function Light(shown, ready, wait)
    shown.front:SetAlpha(ready)
    M:Shine(shown, ready, wait)
end

---Lights what is ready. What the curve gives is secret in combat: it can be passed on, but not looked at.
local function Look()
    local now = GetTime()
    local theirs = M:DrawPicks(now)
    M:GlowPick(theirs)
    if theirs and not M:GlowsByChance() then return end
    local victim = M:Taunts()[1] and M.Victim()
    for _, shown in ipairs(M.shown) do
        if stale then
            shown.duration = C_Spell.GetSpellCooldownDuration(shown.id, true)
            if shown.duration then shown.cooldown:SetCooldownFromDurationObject(shown.duration) end
        end
        local on = TakesPart(shown, now, victim)
        if on and shown.spell.taunt then
            M.NameVictim(shown, victim --[[@as AddonMember]])
        end
        shown.smallIcon:SetDesaturated(not on)
        if not on then
            Light(shown, 0, 1)
        elseif shown.duration then
            Light(
                shown,
                shown.duration:EvaluateRemainingDuration(readiness) --[[@as number]],
                shown.duration:EvaluateRemainingDuration(waiting) --[[@as number]]
            )
        else
            Light(shown, 1, 0)
        end
    end
    stale = false
end

---An example for setting it up: the first icon, whatever you could cast.
local function Example()
    M.picksFrame:Hide()
    M.listFrame:Show()
    M:GlowPick(false)
    local first = M.taunts + 1
    for index, shown in ipairs(M.shown) do
        shown.front:SetAlpha(index == first and 1 or 0)
        M:Shine(shown, (index == first or index > first and M:GlowsByChance()) and 1 or 0, index < first and 1 or 0)
        shown.smallIcon:SetDesaturated(false)
    end
end

---Shows it when the settings say, and only then looks at the spells.
function M:UpdateShown()
    local on = self.previewing or Addon.ShowsNow(self.db.profile.show, self.fighting)
    self.frame:SetAlpha(on and self.db.profile.icons and 1 or 0)
    self:ShowGlows(on)
    self:HideTheirs() -- what the game locked in the fight
    local looking = on and not self.previewing
    if self.ticker and not looking then
        self.ticker:Cancel()
        self.ticker = nil
    elseif looking and not self.ticker then
        self.ticker = C_Timer.NewTicker(TICK, Look)
    end
    if self.previewing then
        Example()
    elseif on then
        Look()
    end
end

---Brings the icons in line with your spells and the settings.
function M:Update()
    if not self:IsEnabled() then return end
    local profile, off = self.db.profile, self.db.char.off
    ReadSeal()
    self:Connect(self:Provider())
    self.frame:SetScale(profile.scale)
    self.frame:ClearAllPoints()
    self.frame:SetPoint("CENTER", UIParent, "CENTER", profile.x / profile.scale, profile.y / profile.scale)
    for _, icon in pairs(icons) do
        icon.front:Hide()
        icon.small:Hide()
        icon.glow.frame:Hide()
    end
    wipe(self.shown)
    ---@param spell AddonPrioritySpell
    local function Add(spell)
        local id = self:Have(spell)
        if not id then return end
        local icon = icons[spell.key] or MakeIcon(spell)
        icons[spell.key], icon.id = icon, id
        self.shown[#self.shown + 1] = icon
    end
    for _, spell in ipairs(self:Taunts()) do
        Add(spell)
    end
    local taunts = #self.shown
    self.taunts = taunts
    for _, key in ipairs(self:Order()) do
        if not off[key] then Add(self.SPELLS[key]) end
    end
    local count, base = #self.shown, self.listFrame:GetFrameLevel()
    for index, icon in ipairs(self.shown) do
        local texture = C_Spell.GetSpellTexture(icon.id)
        icon.icon:SetTexture(texture)
        icon.smallIcon:SetTexture(texture)
        icon.front:SetFrameLevel(base + 1 + (count - index) * LEVELS)
        icon.front:Show()
        icon.small:SetShown(profile.list and index > taunts)
        icon.small:ClearAllPoints()
        local x = (index - taunts - (count - taunts + 1) / 2) * (SMALL + GAP)
        icon.small:SetPoint("TOP", self.frame, "CENTER", x, -SIZE / 2 - GAP)
    end
    stale = true
    self:ShowKeys()
    self:LayGlows()
    self:QueueKeys()
    self:UpdateShown()
end

---An update a little later, once for all changes until then.
function M:QueueUpdate()
    if self.queued then return end
    self.queued = true
    C_Timer.After(UPDATE_DELAY, function()
        self.queued = false
        self:Update()
    end)
end

---Moves a spell in the order, which is your own from then on.
---@param key string
---@param by number -1 is up
function M:Move(key, by)
    ---@type string[]
    local order = {}
    local from = 1
    for index, other in ipairs(self:Order()) do
        order[index] = other
        if other == key then from = index end
    end
    -- Past those you do not have, as they are not in the list you see.
    local to = from + by
    while order[to] and not self:Have(self.SPELLS[order[to]]) do
        to = to + by
    end
    table.remove(order, from)
    table.insert(order, to, key)
    self.db.char.order = order
    self:QueueUpdate()
end

---Back to the order of your build, with every spell.
function M:Automatic()
    self.db.char.order, self.db.char.off = {}, {}
    self:QueueUpdate()
end

---@param on boolean
function M:SetPreview(on)
    self.previewing = on
    self:Update()
end

---Where the tour points.
---@return Frame
function M:PreviewArea()
    return self.frame
end

function M:OnEnable()
    if not self.frame then
        self.frame = CreateFrame("Frame", nil, UIParent)
        self.frame:SetSize(SIZE, SIZE)
        self.frame:SetFrameStrata("LOW")
        self.listFrame = CreateFrame("Frame", nil, self.frame)
        self.listFrame:SetAllPoints()
        self.picksFrame = CreateFrame("Frame", nil, self.frame)
        self.picksFrame:SetAllPoints()
        self:MakePicks()
        self:MakeGlows()
        self:WatchIcons()
        local step = Enum.LuaCurveType.Step
        readiness = Addon.NewCurve(step, { { 0, 1 }, { LEAD - 0.01, 1 }, { LEAD, 0 } })
        waiting = Addon.NewCurve(step, { { 0, 0 }, { LEAD - 0.01, 0 }, { LEAD, 1 } })
    end
    self.frame:Show()
    self.fighting, self.previewing = InCombatLockdown(), false
    self:RegisterEvent("SPELLS_CHANGED", "QueueUpdate")
    for _, event in ipairs(BAR_EVENTS) do
        self:RegisterEvent(event, "QueueKeys")
    end
    self:RegisterEvent("UPDATE_MACROS", "OnMacros")
    self:RegisterEvent("PLAYER_TARGET_CHANGED", "OnTarget")
    self:RegisterEvent("PLAYER_REGEN_DISABLED", "OnFight")
    self:RegisterEvent("PLAYER_REGEN_ENABLED", "OnPeace")
    self:RegisterEvent("PLAYER_DEAD", "OnSealLost")
    self:RegisterMessage(Addon.messages.sealLost, "OnSealLost")
    self:RegisterEvent("SPELL_UPDATE_COOLDOWN", "OnCooldown")
    self:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED", "OnSpellCast")
    self:Update()
end

function M:OnDisable()
    self.previewing = false
    if self.ticker then self.ticker:Cancel() end
    self.ticker = nil
    self:Connect(nil)
    self.frame:Hide()
    self:ShowGlows(false)
end

---Between fights a seal can go without a cast: another look before the next one.
function M:OnTarget()
    ReadSeal()
    self:UpdateShown()
end

function M:OnFight()
    self.fighting, self.previewing = true, false
    self:QueueKeys() -- some bars show only in a fight
    self:UpdateShown()
end

function M:OnPeace()
    self.fighting = false
    self:UpdateShown()
end

---You died, or your seal is gone.
function M:OnSealLost()
    sealEnds = 0
end

function M:OnCooldown()
    stale = true
end

---@param _ string the event
---@param unit string
---@param _cast string
---@param spell number
function M:OnSpellCast(_, unit, _cast, spell)
    local seal = Addon.OwnSeal(unit, spell)
    if not seal then return end
    sealEnds = GetTime() + Addon.SEAL_LASTS
    if seal ~= lastSeal then
        lastSeal = seal
        self:Update()
    end
end
