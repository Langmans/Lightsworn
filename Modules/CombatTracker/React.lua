local _, ns = ...

-- How the bars react to the fight. A bar that is alive has a second, wilder light, in slots of its own that hang in
-- a frame of the addon's: the game says whether the buff is there, the addon how much of that frame shows. It is as
-- much as the energy of its kind: what happens adds to that, and it sinks back by itself. The game plays the
-- sinking, so nothing runs per frame. (A layer in the slot of the bar itself is closed to addons in combat.)

---@type Addon
local Addon = ns
local M = Addon:GetModule("CombatTracker") --[[@as AddonCombatTracker]]
local Alive = LibStub("LibComeAlive-1.0") --[[@as LibComeAlive]]

-- What a kind reacts to, and how much energy each gives of the 1 that fits. `calm`: in how many seconds all of it
-- sinks away; with a long one a run of hits builds up a storm.
---@type table<string, AddonTrackerReaction>
local KINDS = {
    lightning = { calm = 6, swing = 0.4 },
    swing = { calm = 3, swing = 0.5 },
    light = { calm = 3, swing = 0.35, healed = 0.4 },
    command = { calm = 3, swing = 0.25, holy = 0.35, crit = 0.7 },
    struck = { calm = 4, struck = 0.35 },
    block = { calm = 3, block = 0.6 },
    crit = { calm = 6, crit = 0.4 },
    reckoning = { calm = 5, swing = 0.35, crit = 0.3 },
    -- Divine Favor and Infusion of Light are gone once a heal lands, so they flare up as you cast it too.
    heal = { calm = 3, casting = 0.8, healCrit = 0.6 },
    bounce = { calm = 2.5, bounce = 0.5 },
}
-- The kind of each variant, by its key.
---@type table<string, string>
local KIND_OF = {
    righteousness = "lightning",
    crusader = "swing",
    command = "command",
    fury = "struck",
    light = "light",
    wisdom = "swing",
    justice = "swing",
    holyShield = "block",
    redoubt = "block",
    shieldsworn = "struck",
    ironCreed = "struck",
    infusion = "heal",
    divineFavor = "heal",
    defensive = "bounce",
    vengeance = "crit",
    reckoning = "reckoning",
}
local PACE = 1.6 -- how much faster than the calm light the wild one moves
local PHYSICAL, HOLY = 1, 2 -- the schools of all that a paladin does
-- When a hit on the target can be yours, in seconds. What a seal adds comes with the swing or with its hit, and a
-- spell's hit at once, or a moment before the game says that you cast it. A swing's hit comes later, and how much
-- later differs from one session to the next, so that is learned from the hits.
local AT_ONCE, CAST_LEAD = 0.15, 0.03
local ROOM = 0.2 -- how far from that a swing's hit may be
local SOONEST, LATEST = 0.1, 1.2 -- what a hit is learned from
local STEP, GROUP_STEP = 0.1, 0.03 -- how much one hit teaches; in a group it can be somebody else's
-- The fight the preview plays: a swing, and one of the rest, in turns.
local BEAT = 0.8 -- seconds between those
local PLAYED = { "crit", "block", "struck", "casting", "holy", "healed", "bounce" }

---The wild light of a variant, when its buff reacts.
---@param buff AddonTrackerBuff
---@param key string the variant's
---@return AddonTrackerLight?
---@return string? kind
function M:WildLight(buff, key)
    local light = self.db.profile.react and self:Moves(buff) and self:LightOf(buff, key)
    if not light then return end
    return { art = light.art, color = light.color, seconds = light.seconds / PACE }, KIND_OF[key]
end

---The frame of a kind, unseen until something happens; made when it is first asked for.
---@param build AddonTrackerBuild
---@param kind string
---@return AddonTrackerSurge
function M:Surge(build, kind)
    local surge = build.surges[kind]
    if surge then return surge end
    surge = Alive:Surge(build, KINDS[kind].calm) --[[@as AddonTrackerSurge]]
    surge.containers = {}
    build.surges[kind] = surge
    return surge
end

---Something happened: every kind that reacts to it gets its energy.
---@param moment string
local function Stir(moment)
    local build = M.previewing and M.sample or M.build
    if not build or not M.previewing and IsInGroup() and not M.db.profile.reactGroup then return end
    for kind, surge in pairs(build.surges) do
        local more = KINDS[kind][moment] ---@type number?
        if more then surge:Stir(more) end
    end
end

local swungAt, castAt = 0, 0
local swingLag = 0.47 -- how long after your swing its hit lands
---@type string?
local early -- what a hit would have stirred that nothing of yours explained yet
local earlyAt = 0

---Whether a hit or a heal that lands now can be yours.
---@param school number? nil: a heal, which no swing brings
---@return boolean
local function CanBeYours(school)
    local now = GetTime()
    if now - castAt <= AT_ONCE then return true end
    if not school then return false end
    local since = now - swungAt
    return math.abs(since - swingLag) <= ROOM or school == HOLY and since <= AT_ONCE
end

---Learns from a physical hit on the target how long a swing's takes. Each moves it a step at most, so it ends up where
---as many land before as after: a few that are not yours, or one that is late, hardly matter.
local function Learn()
    local now = GetTime()
    local since = now - swungAt
    if since < SOONEST or since > LATEST or now - castAt <= AT_ONCE then return end
    local step = IsInGroup() and GROUP_STEP or STEP
    swingLag = swingLag + math.max(-step, math.min(step, since - swingLag))
end

---A hit or a heal landed. The game does not say whose it is; alone it nearly always is yours.
---@param moment string
---@param school number? nil: a heal
local function Landed(moment, school)
    local yours = school == nil or school == PHYSICAL or school == HOLY
    if not IsInGroup() or yours and CanBeYours(school) then
        Stir(moment)
    elseif yours then
        early, earlyAt = moment, GetTime()
    end
end

---You cast a spell. What landed just before it was yours after all.
local function Cast()
    castAt = GetTime()
    if early and castAt - earlyAt <= CAST_LEAD then Stir(early) end
    early = nil
end

---@param action string UNIT_COMBAT's
---@param flag string
local function OnYou(action, flag)
    if action == "HEAL" then
        Stir("healed")
        if flag == "CRITICAL" then Landed("healCrit") end
        return
    end
    if action == "WOUND" then Stir("struck") end
    if action == "BLOCK" or flag == "BLOCK" or flag == "BLOCK_REDUCED" then Stir("block") end
    if action == "IMMUNE" or action == "ABSORB" or flag == "ABSORB" then Stir("bounce") end
end

---@param action string UNIT_COMBAT's
---@param flag string
---@param school number
local function OnTarget(action, flag, school)
    if action == "HEAL" and flag == "CRITICAL" then Landed("healCrit") end
    if action ~= "WOUND" then return end
    if school == PHYSICAL then Learn() end
    if flag == "CRITICAL" then
        Landed("crit", school)
    elseif school == HOLY then
        Landed("holy", school)
    end
end

---You swung, and so hit or missed.
function M:Swung()
    swungAt = GetTime()
    Stir("swing")
end

---@param _ Frame
---@param event string
---@param unit string
---@param action string
---@param flag string
---@param _amount number hidden or not, it does not matter here
---@param school number
local function OnEvent(_, event, unit, action, flag, _amount, school)
    if event == "UNIT_SPELLCAST_START" then
        Stir("casting")
        return
    end
    if event == "UNIT_SPELLCAST_SUCCEEDED" then
        Cast()
        return
    end
    -- What the client hides is as good as not there.
    if not Addon.Readable(action) then return end
    if not Addon.Readable(flag) then flag = "" end
    if unit == "player" then
        OnYou(action, flag)
    else
        OnTarget(action, flag, Addon.Readable(school) and school or PHYSICAL)
    end
end

-- Hears of your units only: these events come for everyone around.
---@type Frame?
local ears

---Listens to the fight while a bar reacts to it.
function M:Listen()
    if ears then ears:UnregisterAllEvents() end
    if not self.build or not next(self.build.surges) then return end
    if not ears then
        ears = CreateFrame("Frame")
        ears:SetScript("OnEvent", OnEvent)
    end
    ears:RegisterUnitEvent("UNIT_COMBAT", "player", "target")
    ears:RegisterUnitEvent("UNIT_SPELLCAST_START", "player")
    ears:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
end

---@type FunctionContainer?
local rehearsal

---Plays a fight for the bars of the preview, as long as that is up.
function M:Rehearse()
    local wanted = self.previewing and self.sample ~= nil and next(self.sample.surges) ~= nil
    if wanted == (rehearsal ~= nil) then return end
    if rehearsal then
        rehearsal:Cancel()
        rehearsal = nil
        return
    end
    local beat = 0
    rehearsal = C_Timer.NewTicker(BEAT, function()
        beat = beat + 1
        Stir(beat % 2 == 1 and "swing" or PLAYED[(beat / 2 - 1) % #PLAYED + 1])
    end)
end
