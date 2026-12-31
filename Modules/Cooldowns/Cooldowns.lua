local _, ns = ...

-- Your cooldowns, on WoW: Forever: icons that slide along a line until they are ready, or stand in a row with the time
-- on them. In combat the game keeps the time secret, but an addon may let it draw by it: an icon hangs at the end of an
-- unseen status bar that is as full as the time left says, and the one for "ready" is lit by the same time.

---@type Addon
local Addon = ns
local L, Skin = Addon.L, Addon.Skin

---@type AddonCooldowns
local M = Addon:NewModule("Cooldowns")
M.title, M.description = L.COOLDOWNS, L.COOLDOWNS_DESC
M.paladinOnly = true

M.LOOK_ORDER = { "line", "icons" }
M.looks = Addon.SelfKeyed(M.LOOK_ORDER)
M.BUILD_ORDER = { "auto", "holy", "shock", "protection", "retribution" }
M.builds = Addon.SelfKeyed(M.BUILD_ORDER)

-- In the order they show, with the builds that have each at first; without `builds` it is for all of them.
---@type AddonCooldownSpell[]
M.SPELLS = {
    { key = "judgement", ranks = { 20271 } },
    { key = "swiftJudgement", ranks = { 1310994 } },
    { key = "holyStrike", ranks = { 679, 678, 1866, 680, 2495, 5569, 10332, 10333 } },
    { key = "holyShock", ranks = { 1311606, 20473, 20929, 20930 } },
    { key = "holyShield", ranks = { 20925, 20927, 20928, 1239570 }, builds = { protection = true } },
    { key = "vigil", ranks = { 1310911, 1311590, 1311595 }, builds = { holy = true } },
    {
        key = "consecration",
        ranks = { 26573, 20116, 20922, 20923, 20924 },
        builds = { shock = true, protection = true, retribution = true },
    },
    {
        key = "exorcism",
        ranks = { 879, 5614, 5615, 10312, 10313, 10314 },
        builds = { shock = true, retribution = true },
    },
    { key = "hammerOfWrath", ranks = { 24275, 24274, 24239 }, builds = { shock = true, retribution = true } },
    { key = "holyWrath", ranks = { 2812, 10318 }, builds = {} },
    { key = "hammerOfJustice", ranks = { 853, 5588, 5589, 10308 } },
    { key = "repentance", ranks = { 20066 } },
    { key = "divineFavor", ranks = { 20216 } },
    { key = "bulwark", ranks = { 1311015 } },
    { key = "divineShield", ranks = { 642, 1020 } },
    { key = "divineProtection", ranks = { 498, 5573 }, builds = {} },
    { key = "layOnHands", ranks = { 633, 2800, 10310 } },
    { key = "protection", ranks = { 1022, 5599, 10278 }, builds = { holy = true } },
    { key = "freedom", ranks = { 1044 }, builds = {} },
}

M.defaults = {
    profile = {
        look = M.looks.line,
        ready = true, -- what is ready, in a row above the line
        show = Addon.showModes.target,
        length = 260,
        scale = 1,
        x = 0,
        y = -310,
    },
    char = {
        build = M.builds.auto,
        spells = {}, -- spell -> true or false, where that is not as the build has it
    },
}

local UPDATE_DELAY = 0.2 -- seconds to gather a burst of changes into one update
local TICK = 0.03 -- seconds between two looks, while it shows
local SIZE, GAP, TRACK = 26, 3, 6
local READY = 0.05 -- seconds left that count as ready
local GREY = 0.6 -- how visible an icon on cooldown is
local WHITE = "Interface\\Buttons\\WHITE8X8"
-- Seconds left -> how far along the line: the last seconds get the most room, the long ones share the end.
local PLACES = { { 0, 0 }, { 10, 0.34 }, { 30, 0.58 }, { 60, 0.72 }, { 300, 0.94 }, { 1200, 1 } }
local MARKS = { 10, 30, 60, 300 }
-- The preview: how long the cooldowns in it are, in turns, and after how long it starts again.
local EXAMPLES = { 6, 10, 18, 60, 300 }
local EXAMPLE_LASTS = 15

---@type AddonCooldownEntry[]
M.shown = {}
---@type table<string, AddonCooldownEntry>
local icons = {}
-- Every rank -> the spell's key; and the spells by that key.
---@type table<number, string>, table<string, AddonCooldownSpell>
local keyOf, spells = {}, {}
for _, spell in ipairs(M.SPELLS) do
    spells[spell.key] = spell
    for _, id in ipairs(spell.ranks) do
        keyOf[id] = spell.key
    end
end
local stale = true -- whether a cooldown changed since the last look
local sinceLook, exampleEnds = 0, 0

-- What the time left says of an icon: how far along the line, whether it is ready, and whether it is not.
---@type LuaCurveObject, LuaCurveObject, LuaCurveObject
local place, readiness, waiting

---The build whose spells show.
---@return string
function M:Build()
    local own = self.db.char.build
    if own ~= self.builds.auto then return own end
    ---@param key string
    ---@return boolean
    local function Knows(key)
        return Addon.HighestKnown(spells[key].ranks) ~= nil
    end
    if Knows("holyShield") then return self.builds.protection end
    if Knows("vigil") then return self.builds.holy end
    return Knows("holyShock") and self.builds.shock or self.builds.retribution
end

---Whether a spell shows, by your own choice or else by your build.
---@param spell AddonCooldownSpell
---@return boolean
function M:Shows(spell)
    ---@type boolean?
    local own = self.db.char.spells[spell.key]
    if own ~= nil then return own end
    return not spell.builds or spell.builds[self:Build()] == true
end

---An icon that comes from a point as you cast.
---@param frame Frame
---@return AnimationGroup
local function NewEntrance(frame)
    local group = frame:CreateAnimationGroup()
    local grow = group:CreateAnimation("Scale")
    grow:SetScaleFrom(0.3, 0.3)
    grow:SetScaleTo(1, 1)
    grow:SetDuration(0.25)
    grow:SetSmoothing("OUT")
    return group
end

---@param spell AddonCooldownSpell
---@return AddonCooldownEntry
local function MakeIcon(spell)
    -- In the row: a grey one with the time left, only as icons, and over it the one that says it is ready.
    local box, grey = Skin.IconBox(M.frame, SIZE)
    grey:SetDesaturated(true)
    grey:SetAlpha(GREY)
    local cooldown = CreateFrame("Cooldown", nil, box, "CooldownFrameTemplate") --[[@as AddonPriorityCooldown]]
    cooldown:SetAllPoints(grey)
    cooldown:SetDrawEdge(false)
    local front, icon = Skin.IconBox(M.frame, SIZE)
    front:SetFrameLevel(cooldown:GetFrameLevel() + 1)
    -- On the line: at the end of a bar nobody sees.
    local bar = CreateFrame("StatusBar", nil, M.line)
    bar:SetAllPoints()
    bar:SetStatusBarTexture(WHITE)
    bar:SetStatusBarColor(1, 1, 1, 0)
    bar:SetMinMaxValues(0, 1)
    local rider, riderIcon = Skin.IconBox(M.line, SIZE)
    rider:SetPoint("CENTER", bar:GetStatusBarTexture(), "RIGHT")
    return {
        spell = spell,
        id = 0,
        box = box,
        cooldown = cooldown,
        front = front,
        bar = bar,
        rider = rider,
        entrance = NewEntrance(rider),
        textures = { grey, icon, riderIcon },
    }
end

---The line itself, with marks for the time.
---@return Frame
local function NewLine()
    local line = CreateFrame("Frame", nil, M.frame, "BackdropTemplate")
    line:SetHeight(TRACK)
    Skin.ClosedBox(line)
    M.marks = {}
    for index, seconds in ipairs(MARKS) do
        local mark = line:CreateTexture(nil, "ARTWORK")
        mark:SetTexture(WHITE)
        mark:SetVertexColor(1, 1, 1, 0.5)
        mark:SetSize(1, TRACK)
        local text = Skin.Text(line, 9)
        text:SetPoint("TOP", mark, "BOTTOM", 0, -SIZE / 2 + TRACK / 2 - 1)
        text:SetText(Addon.TimeLeft(GetTime() + seconds))
        M.marks[index] = mark
    end
    return line
end

---The cooldown of a spell, or of the preview.
---@param shown AddonCooldownEntry
---@param index number
---@param now number
---@return LuaDurationObject?
local function DurationOf(shown, index, now)
    if not M.previewing then return C_Spell.GetSpellCooldownDuration(shown.id, true) end
    local duration = C_DurationUtil.CreateDuration()
    duration:SetTimeFromStart(now, EXAMPLES[(index - 1) % #EXAMPLES + 1])
    return duration
end

---Puts every icon where its time left says. What the curves give is secret in combat: it can be passed on, but not
---looked at.
local function Look()
    local now = GetTime()
    if M.previewing and now >= exampleEnds then
        exampleEnds, stale = now + EXAMPLE_LASTS, true
    end
    for index, shown in ipairs(M.shown) do
        if stale then
            shown.duration = DurationOf(shown, index, now)
            if shown.duration then shown.cooldown:SetCooldownFromDurationObject(shown.duration) end
        end
        local duration = shown.duration
        if duration then
            shown.front:SetAlpha(duration:EvaluateRemainingDuration(readiness) --[[@as number]])
            shown.rider:SetAlpha(duration:EvaluateRemainingDuration(waiting) --[[@as number]])
            shown.bar:SetValue(duration:EvaluateRemainingDuration(place) --[[@as number]])
        else
            shown.front:SetAlpha(1)
            shown.rider:SetAlpha(0)
        end
    end
    stale = false
end

---Shows it when the settings say; only then its frames look at the time.
function M:UpdateShown()
    local on = self.previewing or Addon.ShowsNow(self.db.profile.show, self.fighting)
    on = on and self.shown[1] ~= nil
    self.frame:SetShown(on)
    if on then Look() end
end

---Brings the icons in line with your spells and the settings.
function M:Update()
    if not self:IsEnabled() then return end
    local profile = self.db.profile
    local isLine = profile.look == self.looks.line
    self.frame:SetScale(profile.scale)
    self.frame:ClearAllPoints()
    self.frame:SetPoint("CENTER", UIParent, "CENTER", profile.x / profile.scale, profile.y / profile.scale)
    self.frame:SetSize(profile.length, SIZE)
    self.line:SetShown(isLine)
    self.line:SetWidth(profile.length)
    for index, mark in ipairs(self.marks) do
        mark:ClearAllPoints()
        mark:SetPoint("CENTER", self.line, "LEFT", PLACES[index + 1][2] * profile.length, 0)
    end
    for _, shown in pairs(icons) do
        shown.box:Hide()
        shown.front:Hide()
        shown.rider:Hide()
    end
    wipe(self.shown)
    for _, spell in ipairs(self.SPELLS) do
        local id = self:Shows(spell) and Addon.HighestKnown(spell.ranks)
        if id then
            local shown = icons[spell.key] or MakeIcon(spell)
            icons[spell.key], shown.id = shown, id
            self.shown[#self.shown + 1] = shown
        end
    end
    local count = #self.shown
    for index, shown in ipairs(self.shown) do
        for _, texture in ipairs(shown.textures) do
            texture:SetTexture(C_Spell.GetSpellTexture(shown.id))
        end
        -- The row is in the middle, above the line when there is one.
        local x = (index - (count + 1) / 2) * (SIZE + GAP)
        for _, frame in ipairs({ shown.box, shown.front }) do
            frame:ClearAllPoints()
            frame:SetPoint("CENTER", self.frame, "CENTER", x, isLine and SIZE + GAP or 0)
        end
        shown.box:SetShown(not isLine)
        shown.front:SetShown(not isLine or profile.ready)
        shown.rider:SetShown(isLine)
    end
    stale = true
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

---@param on boolean
function M:SetPreview(on)
    self.previewing, exampleEnds, stale = on, 0, true
    self:UpdateShown()
end

function M:OnEnable()
    if not self.frame then
        self.frame = CreateFrame("Frame", nil, UIParent)
        self.frame:SetFrameStrata("LOW")
        self.line = NewLine()
        self.line:SetPoint("CENTER")
        local kinds = Enum.LuaCurveType
        place = Addon.NewCurve(kinds.Linear, PLACES)
        readiness = Addon.NewCurve(kinds.Step, { { 0, 1 }, { READY, 0 } })
        waiting = Addon.NewCurve(kinds.Step, { { 0, 0 }, { READY, 1 } })
        ---@param _ Frame
        ---@param elapsed number
        self.frame:SetScript("OnUpdate", function(_, elapsed)
            sinceLook = sinceLook + elapsed
            if sinceLook < TICK then return end
            sinceLook = 0
            Look()
        end)
    end
    self.fighting, self.previewing = InCombatLockdown(), false
    self:RegisterEvent("SPELLS_CHANGED", "QueueUpdate")
    self:RegisterEvent("PLAYER_TARGET_CHANGED", "UpdateShown")
    self:RegisterEvent("PLAYER_REGEN_DISABLED", "OnFight")
    self:RegisterEvent("PLAYER_REGEN_ENABLED", "OnPeace")
    self:RegisterEvent("SPELL_UPDATE_COOLDOWN", "OnCooldown")
    self:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED", "OnSpellCast")
    self:Update()
end

function M:OnDisable()
    self.previewing = false
    self.frame:Hide()
end

function M:OnFight()
    self.fighting, self.previewing, stale = true, false, true
    self:UpdateShown()
end

function M:OnPeace()
    self.fighting = false
    self:UpdateShown()
end

function M:OnCooldown()
    stale = stale or not self.previewing
end

---@param _ string the event
---@param unit string
---@param _cast string
---@param spell number
function M:OnSpellCast(_, unit, _cast, spell)
    local key = unit == "player" and Addon.Readable(spell) and keyOf[spell]
    local shown = key and icons[key]
    if shown and shown.rider:IsShown() then shown.entrance:Play() end
end
