local addonName, ns = ...

-- The addon object, its fixed value sets and its saved data. The addon object is the namespace
-- the client hands every file (`Addon`), and other addons reach it through AceAddon. Every name the
-- game and other addons see is made from the folder's name, NAME (README > Renaming).

---@type Addon
local Addon = LibStub("AceAddon-3.0"):NewAddon(ns, addonName, "AceConsole-3.0", "AceEvent-3.0")
Addon.L = LibStub("AceLocale-3.0"):GetLocale(addonName)

-- The folder's name; the slash command is NAME in lower case, plus SLASH_ALIAS.
Addon.NAME = addonName
Addon.SLASH_ALIAS = "lsw"

-- Classic Era, where paladins have more blessings and pets can have them; else WoW: Forever.
Addon.isEra = WOW_PROJECT_ID == WOW_PROJECT_CLASSIC

---A global name of the addon's own (a frame's, the saved variables'), NAME first.
---@param suffix string
---@return string
function Addon.Global(suffix)
    return addonName .. suffix
end

---A string enum whose keys are its values: { "good", "some" } gives { good = "good", ... }.
---@param values string[]
---@return table<string, string>
function Addon.SelfKeyed(values)
    local enum = {}
    for _, value in ipairs(values) do
        enum[value] = value
    end
    return enum
end

---Whether a value the game gave is there and may be read: Forever hides some ("secret values").
---@param value GameValue
---@return boolean
function Addon.Readable(value)
    return value ~= nil and not (issecretvalue and issecretvalue(value))
end

---What a function of the game answers to a yes or no question; false when the client hides it.
---@param value GameValue
---@return boolean
function Addon.Yes(value)
    return Addon.Readable(value) and value == true
end

-- When anyone in the group may change your assignments: in a party, always, or never.
Addon.FREE_MODE_ORDER = { "party", "always", "never" }
Addon.freeModes = Addon.SelfKeyed(Addon.FREE_MODE_ORDER)

-- When the bar shows: always, in a group, or never.
Addon.BAR_MODE_ORDER = { "always", "group", "never" }
Addon.barModes = Addon.SelfKeyed(Addon.BAR_MODE_ORDER)

-- The bar's background: as the window's, see-through, or none.
Addon.BAR_STYLE_ORDER = { "normal", "translucent", "transparent" }
Addon.barStyles = Addon.SelfKeyed(Addon.BAR_STYLE_ORDER)

-- Where the bar's classes go from your own row: away from the nearest edge, down, or up.
Addon.GROW_MODE_ORDER = { "auto", "down", "up" }
Addon.growModes = Addon.SelfKeyed(Addon.GROW_MODE_ORDER)

-- Which way the bar grows wider: away from the nearest edge, to the left, or to the right.
Addon.GROW_SIDE_ORDER = { "auto", "left", "right" }
Addon.growSides = Addon.SelfKeyed(Addon.GROW_SIDE_ORDER)

-- What casts what is needed most besides the key: nothing, the scroll wheel, or the jump key.
Addon.BORROW_MODE_ORDER = { "never", "wheel", "jump" }
Addon.borrowModes = Addon.SelfKeyed(Addon.BORROW_MODE_ORDER)

-- When Righteous Fury counts as missing: while you tank, always, or never.
Addon.FURY_MODE_ORDER = { "tank", "always", "never" }
Addon.furyModes = Addon.SelfKeyed(Addon.FURY_MODE_ORDER)

-- Who outside the group is offered a blessing, each with those before it: nobody, who gave you
-- something, your target and focus, everyone near.
Addon.SOCIAL_MODE_ORDER = { "never", "gift", "target", "nearby" }
Addon.socialModes = Addon.SelfKeyed(Addon.SOCIAL_MODE_ORDER)

-- Whose assignments your chat says somebody else changed: yours, everybody's, or nobody's.
Addon.TELL_MODE_ORDER = { "mine", "all", "never" }
Addon.tellModes = Addon.SelfKeyed(Addon.TELL_MODE_ORDER)

-- When who has no flask or food shows: in a raid, always, or never.
Addon.SUPPLY_MODE_ORDER = { "raid", "always", "never" }
Addon.supplyModes = Addon.SelfKeyed(Addon.SUPPLY_MODE_ORDER)

-- Public messages (AceEvent SendMessage). planChanged: an assignment, override or aura changed, by
-- you or by a message from the group. coverageChanged: the coverage was computed again.
Addon.messages = {
    planChanged = addonName:upper() .. "_PLAN_CHANGED",
    coverageChanged = addonName:upper() .. "_COVERAGE_CHANGED",
}

-- The saved data: the settings per profile, your own assignments per character, the setups for all.
local DEFAULTS = {
    profile = {
        freeMode = Addon.freeModes.party,
        tellChanges = Addon.tellModes.mine,
        tellDelay = 2,
        autoWhisper = false,
        whisperDelay = 10,
        soloAssign = true,
        -- single: on Era the plain blessing is over in five minutes.
        wishes = { first = {}, never = {}, single = not Addon.isEra },
        answer = true,
        others = true,
        supplies = Addon.supplyModes.raid,
        foodBehind = 25,
        bossMods = true,
        repairs = true,
        repairBelow = 30,
        bar = Addon.barModes.group,
        barLocked = true,
        barFade = false,
        barMine = false,
        barSupplies = false,
        barStyle = Addon.barStyles.normal,
        barAlpha = 0.4,
        barGrow = Addon.growModes.auto,
        barGrowSide = Addon.growSides.auto,
        borrow = Addon.borrowModes.never,
        borrowInTown = false,
        borrowSocial = false,
        barHint = false,
        hintClass = true,
        hintOwnClass = false,
        hintColor = { r = 1, g = 0.82, b = 0 },
        hintPlace = {},
        glow = true,
        elvui = true,
        ellesmere = true,
        windowScale = 1,
        window = {},
        barScale = 1,
        barSize = 18,
        barKeepRatio = true,
        barHeight = 18,
        barPlace = {},
        -- The players a class needs for the greater blessing. On Era it lasts longer than the plain
        -- one, on Forever as long.
        greaterFrom = Addon.isEra and 1 or 2,
        furyMode = Addon.furyModes.tank,
        social = Addon.socialModes.target,
        crowd = 20,
        ownErrors = true,
        minimap = {},
        remindAura = true,
        remindFury = true,
        remindBless = true,
        remindTanks = true,
        remindSalvation = true,
        remindDoubled = true,
        pullMinutes = 10,
        remindSymbols = true,
        symbolsLow = 20,
        buySymbols = false,
        symbolsTo = 40,
        toast = {},
        -- Module name -> false for those switched off.
        modules = { Priority = false },
    },
    char = { assign = {}, overrides = {}, picks = { assign = {}, players = {}, lent = {} }, beside = {} },
    global = { setups = {} },
}

local ROSTER_DELAY = 0.2 -- seconds to gather a burst of roster events into one read
local REFRESH_DELAY = 0.1 -- the same for the coverage
local TICK = 5 -- seconds between reads of what changes without an event: deaths, buffs running out

-- The methods Soon has waiting.
---@type table<string, boolean>
local queued = {}

---Runs a method a little later, once for all calls until then. A module's too, `Addon.Soon(module, ...)`,
---under a name no other has.
---@param method string
---@param delay number
function Addon:Soon(method, delay)
    if queued[method] then return end
    queued[method] = true
    C_Timer.After(delay, function()
        queued[method] = nil
        self[method](self)
    end)
end

function Addon:OnInitialize()
    self.db = LibStub("AceDB-3.0"):New(Addon.Global("DB"), DEFAULTS, true) --[[@as AddonDB]]
    self.Skin.Setup()
    self.coverage = self.Coverage.New()
    self:SetupModules()
    self:SetupCommands()
    self:SetupOptions()
    self:SetupBroker()
end

function Addon:OnEnable()
    self:SetupPlan()
    self:SetupSymbols()
    self:SetupComm()
    self.SetupBossMods()
    self:SetupRepairs()
    self:SetupAsk()
    self:SetupSpecs()
    self:SetupSocial()
    self:SetupSight()
    self:SetupRemind()
    self:SetupReadyCheck()
    self:SetupMatrix()
    self:SetupBar()
    self:SetupBorrow()
    self:SetupHint()
    self:SetupTutorial()
    self:SetupGuide()
    for _, event in ipairs({ "GROUP_ROSTER_UPDATE", "PLAYER_ENTERING_WORLD", "PARTY_LEADER_CHANGED", "UNIT_CONNECTION" }) do
        self:RegisterEvent(event, "OnRosterEvent")
    end
    if self.isEra then self:RegisterEvent("UNIT_PET", "OnRosterEvent") end
    self:RegisterEvent("UNIT_AURA", "OnUnitAura")
    self:RegisterEvent("SPELLS_CHANGED", "OnSpellsChanged")
    for _, event in ipairs({ "CHARACTER_POINTS_CHANGED", "ACTIVE_TALENT_GROUP_CHANGED" }) do
        if C_EventUtils.IsEventValid(event) then self:RegisterEvent(event, "OnSpellsChanged") end
    end
    -- What the bar could not do in combat.
    self:RegisterEvent("PLAYER_REGEN_ENABLED", "QueueRefresh")
    self:ReadRoster()
    self:AskRival()
    C_Timer.NewTicker(TICK, function()
        self:ReadStates()
        self:FindSilent()
        self:AskBossMods()
        self:AskRepairs()
        self:Refresh()
    end)
end

function Addon:OnRosterEvent()
    self:Soon("ReadRoster", ROSTER_DELAY)
end

---The plan changed: saves your part, tells other addons, and has the coverage computed again.
---@param byGroup boolean? by somebody else's message
function Addon:PlanChanged(byGroup)
    self:NotePicks(byGroup or false)
    self.db.char.aura = self.me and self.me.aura
    self:SendMessage(self.messages.planChanged)
    self:DelayWhisper(byGroup)
    self:QueueRefresh()
end

function Addon:QueueRefresh()
    self:Soon("Refresh", REFRESH_DELAY)
end

---Computes the coverage, redraws the window and the bar, and reminds of what is needed.
function Addon:Refresh()
    self.Coverage.Build(self.coverage, self.plan, self.members, self.buffs, GetTime())
    self:SendMessage(self.messages.coverageChanged)
    self:UpdateMatrix()
    self:UpdateBar()
    self:Remind()
end
