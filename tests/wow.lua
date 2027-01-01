-- A simulated WoW client, Forever or Classic Era: the API the addon and the Ace3 libraries touch, with
-- every value a test may want to vary exposed on the client object. NewClient() resets the globals
-- and loads the .toc's files (Ace3 included) into a fresh namespace, so tests never share state.
-- The load order and the .toc's metadata come from tests/helper.lua. The frame and Ace3 plumbing
-- follows FishCatchVisualizer's tests/wow.lua.

-- What a hidden value looks like to the addon: only issecretvalue tells it apart.
SECRET = setmetatable({}, {
    __tostring = function()
        return "<secret>"
    end,
})

-- Spell names by ID, first rank of each; NewClient names the higher ranks after them.
local SPELLS = {
    [19740] = { "Blessing of Might", { 19740, 19834, 19835, 19836, 19837, 19838, 25291 } },
    [19742] = { "Blessing of Wisdom", { 19742, 19850, 19852, 19853, 19854, 25290 } },
    [20217] = { "Blessing of Kings", { 20217 } },
    [1038] = { "Blessing of Salvation", { 1038 } },
    [19977] = { "Blessing of Light", { 19977, 19978, 19979 } },
    [20911] = { "Blessing of Sanctuary", { 20911, 20912, 20913, 20914 } },
    [25782] = { "Greater Blessing of Might", { 25782, 25916 } },
    [25894] = { "Greater Blessing of Wisdom", { 25894, 25918 } },
    [25898] = { "Greater Blessing of Kings", { 25898 } },
    [25895] = { "Greater Blessing of Salvation", { 25895 } },
    [25890] = { "Greater Blessing of Light", { 25890 } },
    [25899] = { "Greater Blessing of Sanctuary", { 25899 } },
    [465] = { "Devotion Aura", { 465, 10290, 643, 10291, 1032, 10292, 10293 } },
    [7294] = { "Retribution Aura", { 7294, 10298, 10299, 10300, 10301 } },
    [19746] = { "Concentration Aura", { 19746 } },
    [19876] = { "Shadow Resistance Aura", { 19876, 19895, 19896 } },
    [19888] = { "Frost Resistance Aura", { 19888, 19897, 19898 } },
    [19891] = { "Fire Resistance Aura", { 19891, 19899, 19900 } },
    [20218] = { "Sanctity Aura", { 20218 } },
    [20042] = { "Improved Blessing of Might", { 20042 } },
    [20244] = { "Improved Blessing of Wisdom", { 20244 } },
    [20138] = { "Improved Devotion Aura", { 20138 } },
    [20091] = { "Improved Retribution Aura", { 20091 } },
    [20254] = { "Improved Concentration Aura", { 20254 } },
    [25780] = { "Righteous Fury", { 25780 } },
    -- What other classes give.
    [1243] = { "Power Word: Fortitude", { 1243, 1244, 1245, 2791, 10937, 10938 } },
    [21562] = { "Prayer of Fortitude", { 21562, 21564 } },
    [1126] = { "Mark of the Wild", { 1126, 5232, 6756, 5234, 8907, 9884, 9885 } },
    [1459] = { "Arcane Intellect", { 1459, 1460, 1461, 10156, 10157 } },
    [14752] = { "Divine Spirit", { 14752, 14818, 14819, 27841 } },
    [976] = { "Shadow Protection", { 976, 10957, 10958 } },
    -- What you bring yourself.
    [17626] = { "Flask of the Titans", { 17626 } },
    [17628] = { "Supreme Power", { 17628 } },
    [19705] = { "Well Fed", { 19705 } },
    [430] = { "Drink", { 430 } },
    [433] = { "Food", { 433 } },
    -- What the Combat Tracker shows.
    [20154] = { "Seal of Righteousness", { 20154, 20288, 20293 } },
    [1310735] = { "Unsealed Wrath", { 1310735 } },
    [20224] = { "Improved Seals", { 20224 } },
    [25956] = { "Improved Judgement", { 25956 } },
    [20049] = { "Vengeance", { 20049, 20050 } },
    [1326084] = { "Reckoning", { 1326084 } },
    [21082] = { "Seal of the Crusader", { 21082 } },
    [20375] = { "Seal of Command", { 20375, 20920 } },
    [1311649] = { "Seal of Fury", { 1311649, 20423 } },
    [20165] = { "Seal of Light", { 20165 } },
    [20166] = { "Seal of Wisdom", { 20166 } },
    [20164] = { "Seal of Justice", { 20164 } },
    [20271] = { "Judgement", { 20271 } },
    -- What a judged seal leaves on the target.
    [20186] = { "Judgement of Wisdom", { 20186 } },
    [20185] = { "Judgement of Light", { 20185 } },
    [21183] = { "Judgement of the Crusader", { 21183 } },
    [20184] = { "Judgement of Justice", { 20184 } },
    [20925] = { "Holy Shield", { 20925, 20927, 20928, 1239570 } },
    [20128] = { "Redoubt", { 20128 } },
    [1328551] = { "Shieldsworn", { 1328551 } },
    [1311033] = { "Iron Creed", { 1311033 } },
    [437063] = { "Infusion of Light", { 437063 } },
    [642] = { "Divine Shield", { 642, 1020 } },
    [498] = { "Divine Protection", { 498, 5573 } },
    [25771] = { "Forbearance", { 25771 } },
    [1022] = { "Blessing of Protection", { 1022, 5599, 10278 } },
    [1044] = { "Blessing of Freedom", { 1044 } },
    [6940] = { "Blessing of Sacrifice", { 6940, 20729 } },
    [4987] = { "Cleanse", { 4987 } },
    [1152] = { "Purify", { 1152 } },
    [633] = { "Lay on Hands", { 633, 2800, 10310 } },
    [20216] = { "Divine Favor", { 20216 } },
    [1310909] = { "Light's Vigil", { 1310909, 1310911, 1311590, 1311595 } },
    -- What a paladin hits with.
    [21084] = { "Seal of Righteousness", { 21084 } },
    [1310994] = { "Swift Judgement", { 1310994 } },
    [24275] = { "Hammer of Wrath", { 24275, 24274, 24239 } },
    [679] = { "Holy Strike", { 679, 678, 1866, 680, 2495, 5569, 10332, 10333 } },
    [26573] = { "Consecration", { 26573, 20116, 20922, 20923, 20924 } },
    [879] = { "Exorcism", { 879, 5614, 5615, 10312, 10313, 10314 } },
    [20473] = { "Holy Shock", { 20473, 20929, 20930, 1311606 } },
    [19752] = { "Divine Intervention", { 19752 } },
    [7328] = { "Redemption", { 7328, 10322, 10324, 20772, 20773 } },
    [2006] = { "Resurrection", { 2006, 2010, 10880, 10881, 20770 } },
    [437138] = { "Revive", { 437138, 1237948, 1237949, 1237950, 1237951 } },
    [1311015] = { "Templar's Bulwark", { 1311015 } },
    [2812] = { "Holy Wrath", { 2812, 10318 } },
    [853] = { "Hammer of Justice", { 853, 5588, 5589, 10308 } },
    [20066] = { "Repentance", { 20066 } },
}
local SPELL_NAMES, SPELL_RANKS = {}, {}
for _, spell in pairs(SPELLS) do
    for rank, id in ipairs(spell[2]) do
        SPELL_NAMES[id] = spell[1]
        SPELL_RANKS[id] = #spell[2] > 1 and ("Rank " .. rank) or ""
    end
end

dofile("tests/fakes.lua")

---A file's source as a release has it: the packager (BigWigsMods) comments out the lines
---between `--@debug@` and `--@end-debug@`, unless `dev` (a copy straight from the repository).
---The line count stays, so coverage still points at the right lines.
---@param file string
---@param dev boolean
---@return string
local function AsPackaged(file, dev)
    local handle = assert(io.open(file, "rb"))
    local source = handle:read("*a")
    handle:close()
    if dev or not source:find("--@debug@", 1, true) then return source end
    local lines, inDebug = {}, false
    for line in (source .. "\n"):gmatch("(.-)\r?\n") do
        if line:match("^%s*%-%-@end%-debug@") then
            inDebug = false
        elseif inDebug then
            line = "--" .. line
        elseif line:match("^%s*%-%-@debug@") then
            inDebug = true
        end
        lines[#lines + 1] = line
    end
    return table.concat(lines, "\n")
end

---Compiled once per run and kind of copy: a file's chunk runs again for every client, each time
---from the top.
---@type table<string, function>
local chunks = {}
---@param file string
---@param dev boolean
---@return function
local function Chunk(file, dev)
    local key = (dev and "dev:" or "release:") .. file
    chunks[key] = chunks[key] or assert(loadstring(AsPackaged(file, dev), "@" .. file))
    return chunks[key]
end

---Packs varargs with their count, nils included (Lua 5.1 has no table.pack).
local function pack(...)
    return { n = select("#", ...), ... }
end

-- WoW's Lua 5.1 passes xpcall's extra arguments on to the function, as Lua 5.2 does; plain 5.1
-- drops them. Ace3 relies on it (AceAddon calls OnInitialize as xpcall(func, handler, addon)).
local plainXpcall = xpcall
function xpcall(func, handler, ...)
    local args = pack(...)
    return plainXpcall(function()
        return func(unpack(args, 1, args.n))
    end, handler)
end

---@class TestClientOptions
---@field saved table? the saved variables as the saved file left them
---@field addonName string? the addon's folder name: every name it shows the game comes from it
---@field dev boolean? a copy straight from the repository: `--@debug@` blocks run
---@field era boolean? Classic Era instead of WoW: Forever
---@field class string? the player's class, PALADIN by default
---@field barLook string|false? the bar's look, the complete one unless given; false: the one players start with
---@field inspector boolean? another addon brought LibClassicInspector (Era)
---@field elvui boolean? ElvUI is loaded
---@field windtools boolean? with ElvUI, its plugin WindTools is loaded
---@field elvuiNoCooldowns boolean? with ElvUI, its countdowns are switched off
---@field ellesmere boolean? EllesmereUI is loaded
---@field known number[]? the spell IDs the player knows
---@field traits number[]? the spell IDs of the player's talents on Forever

---@param opts TestClientOptions?
function NewClient(opts)
    opts = opts or {}
    local addonName = opts.addonName or "Lightwork"
    local function noop() end
    local toc = opts.era and TOCS.era or TOCS.forever
    local client = {
        time = 1000,
        frames = {},
        printed = {},
        errors = {},
        loggedIn = false,
        inCombat = false,
        raid = false,
        instanceGroup = false,
        chatLocked = false,
        symbols = 10,
        cursor = { 0, 0 },
        menus = {},
        -- The player's talents on Era, by name: { ["Improved Blessing of Might"] = 5 }, and their
        -- points in the second tree.
        talents = {},
        protection = 0,
    }
    -- The units by token. client:group sets them; the player alone to begin with.
    local class = opts.class or "PALADIN"
    client.units = {
        player = { name = "Aldo", surname = not opts.era and "Dawn" or nil, class = class, level = 60, leader = true },
    }
    client.known = {}
    for _, id in ipairs(opts.known or { 19740, 19742, 20217, 465 }) do
        client.known[id] = true
    end

    WOW_PROJECT_MAINLINE, WOW_PROJECT_CLASSIC, WOW_PROJECT_CAMELOT = 1, 2, 18
    WOW_PROJECT_ID = opts.era and WOW_PROJECT_CLASSIC or WOW_PROJECT_CAMELOT
    function GetLocale()
        return opts.locale or "enUS"
    end
    function GetTime()
        return client.time
    end
    -- What the player wears that can wear out: slot -> { durability, most }.
    client.gear = { [1] = { 100, 100 } }
    function GetInventoryItemDurability(slot)
        if client.gear[slot] then return unpack(client.gear[slot]) end
    end
    client.screenshots = 0
    date = os.date
    function Screenshot()
        client.screenshots = client.screenshots + 1
    end
    function IsLoggedIn()
        return client.loggedIn
    end
    -- An error the addon or a library reports without raising is kept for the test to check.
    function geterrorhandler()
        return function(err)
            client.errors[#client.errors + 1] = tostring(err)
        end
    end
    function securecallfunction(func, ...)
        return func(...)
    end
    function hooksecurefunc(target, name, hook)
        if type(target) ~= "table" then
            target, name, hook = _G, target, name
        end
        local original = target[name]
        target[name] = function(...)
            local results = pack(original(...))
            hook(...)
            return unpack(results, 1, results.n)
        end
    end
    function InCombatLockdown()
        return client.inCombat
    end
    -- The events only one of the two clients has.
    local ERA_ONLY = { CHARACTER_POINTS_CHANGED = true, ACTIVE_TALENT_GROUP_CHANGED = true }
    C_EventUtils = {
        IsEventValid = function(event)
            return opts.era or not ERA_ONLY[event]
        end,
    }
    issecretvalue = not opts.era and function(value)
        return value == SECRET
    end or nil

    -- Units. On Forever UnitName's second value is the surname, on Era the realm of a player from
    -- another one.
    local function unitOf(token)
        return client.units[token]
    end
    function UnitExists(token)
        return unitOf(token) ~= nil
    end
    function UnitName(token)
        local unit = unitOf(token)
        if unit then return unit.name, unit.surname end
    end
    UnitNameUnmodified = UnitName
    function UnitGUID(token)
        return unitOf(token) and "Player-1-" .. unitOf(token).name
    end
    function UnitClass(token)
        local unit = unitOf(token)
        if unit then return unit.class, unit.class end
    end
    function UnitClassBase(token)
        return unitOf(token) and unitOf(token).class
    end
    function UnitIsUnit(token, other)
        return unitOf(token) == unitOf(other)
    end
    function UnitLevel(token)
        return unitOf(token) and unitOf(token).level or 0
    end
    function GetMaxPlayerLevel()
        return 60
    end
    -- Grey far below you, green a little, yellow about even, red above: the game's own steps, simplified.
    function GetQuestDifficultyColor(level)
        local gap = level - UnitLevel("player")
        if gap >= 5 then return { r = 1, g = 0.1, b = 0.1 } end
        if gap >= -2 then return { r = 1, g = 1, b = 0 } end
        if gap >= -10 then return { r = 0.25, g = 0.75, b = 0.25 } end
        return { r = 0.5, g = 0.5, b = 0.5 }
    end
    function UnitRace()
        return "Human", "Human", 1
    end
    function UnitFactionGroup()
        return client.faction or "Alliance", client.faction or "Alliance"
    end
    function UnitIsConnected(token)
        return unitOf(token) ~= nil and not unitOf(token).offline
    end
    -- A unit is a friendly player, unless unit.npc or unit.enemy says else. unit.pvp: flagged.
    function UnitIsPlayer(token)
        return unitOf(token) ~= nil and not unitOf(token).npc
    end
    function UnitCanAssist(_, token)
        return unitOf(token) ~= nil and not unitOf(token).enemy
    end
    function UnitCanAttack(_, token)
        return unitOf(token) ~= nil and unitOf(token).enemy == true
    end
    function UnitIsPVP(token)
        return unitOf(token) ~= nil and unitOf(token).pvp == true
    end
    function IsInInstance()
        return client.inInstance == true or client.instance ~= nil, client.instance or "none"
    end
    function IsMounted()
        return client.mounted == true
    end
    function IsResting()
        return client.resting == true
    end
    function UnitOnTaxi()
        return client.onTaxi == true
    end
    -- client.bindings: command -> key.
    client.bindings = {}
    function GetBindingKey(command)
        return client.bindings[command]
    end
    function GetBindingText(key)
        return key
    end
    function GetBindingName(command)
        return command .. " (name)"
    end
    function GetBindingAction(key)
        for command, bound in pairs(client.bindings) do
            if bound == key then return command end
        end
        return ""
    end
    function SetBinding(key, command)
        client.bindings[GetBindingAction(key)] = nil
        if command then client.bindings[command] = key end
        client:fire("UPDATE_BINDINGS")
    end
    -- client.overrides: key -> the button it clicks instead, { name, click, owner }.
    client.overrides = {}
    function SetOverrideBindingClick(owner, _, key, name, click)
        if client.inCombat then error("blocked in combat: SetOverrideBindingClick", 2) end
        client.overrides[key] = { name = name, click = click, owner = owner }
    end
    function ClearOverrideBindings(owner)
        if client.inCombat then error("blocked in combat: ClearOverrideBindings", 2) end
        for key, override in pairs(client.overrides) do
            if override.owner == owner then client.overrides[key] = nil end
        end
    end
    SPELL_FAILED_LINE_OF_SIGHT, ERR_SPELL_OUT_OF_RANGE = "Target not in line of sight", "Out of range."
    -- client.zoom: steps the camera came closer.
    client.zoom = 0
    function CameraZoomIn(steps)
        client.zoom = client.zoom + steps
    end
    function CameraZoomOut(steps)
        client.zoom = client.zoom - steps
    end
    function GetCurrentBindingSet()
        return 2
    end
    -- client.savedBindings: the set the bindings were last saved to.
    function SaveBindings(set)
        client.savedBindings = set
    end
    function UnitIsDeadOrGhost(token)
        return unitOf(token) ~= nil and unitOf(token).dead == true
    end
    UnitIsDead = UnitIsDeadOrGhost
    function UnitHealth(token)
        return unitOf(token) and not unitOf(token).dead and 100 or 0
    end
    C_NamePlate = {
        GetNamePlates = function()
            return {}
        end,
    }
    C_DeathInfo = {}
    function canaccessvalue(value)
        return value ~= SECRET
    end
    -- unit.casting: { spell, target }, the spell's ID and the name of whom it is cast on.
    function UnitCastingInfo(token)
        local cast = unitOf(token) and unitOf(token).casting
        if not cast then return nil end
        local from = client.time * 1000
        return SPELL_NAMES[cast.spell], "", 0, from, from + 10000, false, "cast", false, cast.spell
    end
    function UnitSpellTargetName(token)
        local cast = unitOf(token) and unitOf(token).casting
        return cast and cast.target
    end
    function UnitHasIncomingResurrection(token)
        return unitOf(token) ~= nil and unitOf(token).resurrecting == true
    end
    function UnitIsVisible(token)
        return unitOf(token) ~= nil and not unitOf(token).away
    end
    function UnitIsGroupLeader(token)
        return unitOf(token) ~= nil and unitOf(token).leader == true
    end
    function UnitIsGroupAssistant(token)
        return unitOf(token) ~= nil and unitOf(token).assistant == true
    end
    -- unit.role: "TANK" and so on. unit.mainTank: the raid's leader made them one.
    function UnitGroupRolesAssigned(token)
        return unitOf(token) and unitOf(token).role or "NONE"
    end
    function GetPartyAssignment(assignment, token)
        assert(assignment == "MAINTANK")
        return unitOf(token) ~= nil and unitOf(token).mainTank == true
    end
    function GetNumGroupMembers()
        local n = 0
        for token in pairs(client.units) do
            if token:find(client.raid and "^raid%d" or "^party%d") or not client.raid and token == "player" then
                n = n + 1
            end
        end
        return n > 1 and n or 0
    end
    LE_PARTY_CATEGORY_INSTANCE = 2
    function IsInGroup(category)
        if category == LE_PARTY_CATEGORY_INSTANCE then return client.instanceGroup end
        return GetNumGroupMembers() > 0
    end
    function IsInRaid()
        return client.raid
    end
    ---The player is raid1 here.
    function UnitInRaid(token)
        return client.raid and token == "player" and 1 or nil
    end
    function GetRaidRosterInfo(index)
        local unit = unitOf("raid" .. index)
        if not unit then return nil end
        return unit.name, unit.leader and 2 or unit.assistant and 1 or 0, unit.subgroup or 1
    end
    function GetRealmName()
        return "Doomhowl"
    end
    GetNormalizedRealmName = GetRealmName
    function GetCurrentRegion()
        return 3
    end
    function GetCurrentRegionName()
        return "EU"
    end
    function Ambiguate(name)
        return (name:gsub("%-Doomhowl$", ""))
    end

    -- A unit's buffs are unit.buffs, { spell ID = expiration time }, 0 for none. unit.hidden: the
    -- client answers with secret fields, as Forever does in combat. unit.others: the spell IDs of
    -- those somebody else cast. unit.sources: who cast one, { spell ID = unit token }, for who has one;
    -- unit.casters the same with GUIDs, of which client.guids knows the players (Forever only). An
    -- aura's instance ID is its spell ID here.
    client.guids = {}
    function GetPlayerInfoByGUID(guid)
        local info = client.guids[guid]
        if not info then return nil end
        return info.class, info.class, "Race", "Race", 2, info.name, info.surname, info.level
    end
    -- The sounds the game plays by itself when an aura comes, stacks or goes, by their ID.
    client.auraSounds, client.played = {}, {}
    local lastSound = 0
    function PlaySoundFile(path, channel)
        table.insert(client.played, path .. " " .. channel)
        return not client.noFile
    end
    client.muted = {}
    function MuteSoundFile(file)
        client.muted[file] = true
    end
    function UnmuteSoundFile(file)
        client.muted[file] = nil
    end
    -- unit.attacks: the token of whom it is after, or SECRET.
    function UnitThreatSituation(token, mob)
        local attacks = unitOf(mob) and unitOf(mob).attacks
        if attacks == SECRET then return SECRET end
        if not attacks then return nil end
        return unitOf(attacks) == unitOf(token) and 3 or 0
    end
    C_UnitAuras = {
        -- unit.controlled: it is stunned, a sheep and so on; "refused": the client won't say.
        GetUnitAuraInstanceIDs = function(token, filter)
            assert(filter == "HARMFUL|CROWD_CONTROL")
            local controlled = unitOf(token).controlled
            if controlled == "refused" then error("no access") end
            return controlled and { 1 } or {}
        end,
        AddAuraSound = function(trigger, sound)
            assert(not client.inCombat, "sounds are set out of combat")
            if client.noAuraSounds then return nil end
            lastSound = lastSound + 1
            client.auraSounds[lastSound] = {
                trigger = trigger,
                spell = sound.spellID,
                file = sound.soundFileName,
                id = sound.soundFileID,
                unit = sound.unitToken,
            }
            return lastSound
        end,
        RemoveAuraSound = function(id)
            assert(client.auraSounds[id], "no such sound")
            client.auraSounds[id] = nil
        end,
        GetAuraCasterGUID = not opts.era and function(token, id)
            local casters = unitOf(token).casters
            return casters and casters[id]
        end or nil,
        -- client.applications: spell ID = how often it is stacked.
        GetPlayerAuraBySpellID = function(id)
            local expires = (unitOf("player").buffs or {})[id]
            return expires and { spellId = id, expirationTime = expires, applications = client.applications[id] }
        end,
        GetUnitAuraBySpellID = function() end,
        GetAuraDataBySpellName = function(token, name)
            if client.aurasSecret then return nil end
            for id, expires in pairs(unitOf(token).buffs or {}) do
                if SPELL_NAMES[id] == name then return { spellId = id, expirationTime = expires } end
            end
        end,
        GetAuraDataByIndex = function(token, index, filter)
            local mine = filter == "HELPFUL|PLAYER"
            assert(mine or filter == "HELPFUL")
            local unit, ids = unitOf(token), {}
            if not unit or unit.away then return nil end
            if unit.hidden and index == 1 then return { spellId = SECRET, expirationTime = SECRET } end
            for id in pairs(unit.buffs or {}) do
                if not (mine and unit.others and unit.others[id]) then ids[#ids + 1] = id end
            end
            table.sort(ids)
            local id = ids[index]
            if not id then return nil end
            if unit.hidden then return { spellId = SECRET, expirationTime = SECRET } end
            return {
                spellId = id,
                auraInstanceID = id,
                expirationTime = unit.buffs[id],
                sourceUnit = unit.sources and unit.sources[id],
                points = unit.points and unit.points[id],
            }
        end,
    }
    -- A buff's tooltip: unit.tooltips, { spell ID = its text }; the instance ID is the spell ID.
    C_TooltipInfo = {
        GetUnitBuffByAuraInstanceID = function(token, instance)
            local unit = unitOf(token)
            local text = unit and unit.tooltips and unit.tooltips[instance]
            if not text then return nil end
            return { lines = { { leftText = "Camp Benefits" }, { leftText = text } } }
        end,
    }
    -- Spells. unit.far: out of range.
    C_Spell = {
        GetSpellName = function(id)
            return SPELL_NAMES[id]
        end,
        GetSpellSubtext = function(id)
            return SPELL_RANKS[id]
        end,
        -- By ID, or by the name of a spell the player knows.
        GetSpellTexture = function(spell)
            for id, name in pairs(SPELL_NAMES) do
                if name == spell and client.known[id] then return 135000 + id end
            end
            return SPELL_NAMES[spell] and 135000 + spell or nil
        end,
        IsSpellInRange = function(spell, token)
            assert(spell, "a spell is asked")
            local unit = unitOf(token)
            if not unit or unit.away then return nil end
            return not unit.far
        end,
        -- client.unusable: spell -> true, or "mana" when that is what it wants.
        IsSpellUsable = function(spell)
            assert(client.known[spell], "not known: " .. tostring(spell))
            local why = client.unusable[spell]
            if why == SECRET then return SECRET, SECRET end
            return not why, why == "mana"
        end,
        -- client.cooldowns: spell -> when it ends. The object tells an addon nothing: it can only be drawn,
        -- or put through a curve.
        GetSpellCooldownDuration = function(spell, ignoreGCD)
            assert(ignoreGCD, "the global cooldown is not a spell's own")
            if client.cooldowns[spell] == false then return nil end
            local ends = client.cooldowns[spell] or 0
            return {
                total = math.max(0, ends - client.time),
                EvaluateRemainingDuration = function(_, curve)
                    return curve:At(math.max(0, ends - client.time))
                end,
            }
        end,
    }
    client.unusable, client.cooldowns = {}, {}
    -- client.cooldownTotals: spell -> how long all of it is; hidden in combat on Forever.
    client.cooldownTotals = {}
    C_Spell.GetSpellCooldown = function(spell)
        if client.inCombat and not opts.era then return { startTime = SECRET, duration = SECRET } end
        local ends, total = client.cooldowns[spell] or 0, client.cooldownTotals[spell] or 0
        if ends <= client.time then return { startTime = 0, duration = 0 } end
        return { startTime = ends - total, duration = total }
    end
    -- client.baseCooldowns: spell -> seconds. The game gives milliseconds.
    client.baseCooldowns = {}
    function GetSpellBaseCooldown(spell)
        return (client.baseCooldowns[spell] or 0) * 1000, 1500
    end
    -- client.aurasSecret: buffs are hidden outside combat too, as in a battleground.
    C_Secrets = {
        ShouldAurasBeSecret = function()
            return client.aurasSecret == true or client.inCombat == true
        end,
    }
    -- client.actions: slot -> { kind, id, subtype }; client.macros: place or name -> { body, spell }.
    client.actions, client.macros, client.actionTexts, client.actionPage = {}, {}, {}, 1
    function GetActionInfo(slot)
        return unpack(client.actions[slot] or {}, 1, 3)
    end
    function GetActionText(slot)
        return client.actionTexts[slot]
    end
    function GetActionBarPage()
        return client.actionPage
    end
    -- The macros made: client.macroSlots, each { name, icon, body, character }, by index; client.macrosMade counts;
    -- client.pickedMacro is on the mouse.
    client.macroSlots, client.macrosMade = {}, 0
    local function outOfCombat(what)
        if client.inCombat then error("blocked in combat: " .. what, 3) end
    end
    function GetMacroIndexByName(name)
        for index, macro in ipairs(client.macroSlots) do
            if macro.name == name then return index end
        end
        return 0
    end
    function GetMacroInfo(index)
        local macro = client.macroSlots[index]
        return macro.name, macro.icon, macro.body
    end
    function GetNumMacros()
        local account, character = 0, 0
        for _, macro in ipairs(client.macroSlots) do
            if macro.character then
                character = character + 1
            else
                account = account + 1
            end
        end
        return account, character
    end
    function CreateMacro(name, icon, body, character)
        outOfCombat("CreateMacro")
        assert(#name <= 16 and #body <= 255, "too long for a macro")
        client.macrosMade = client.macrosMade + 1
        table.insert(client.macroSlots, { name = name, icon = icon, body = body, character = character })
        return #client.macroSlots
    end
    function EditMacro(index, _, _, body)
        outOfCombat("EditMacro")
        client.macroSlots[index].body = body
    end
    function PickupMacro(name)
        outOfCombat("PickupMacro")
        client.pickedMacro = name
    end
    function GetMacroBody(macro)
        return client.macros[macro] and client.macros[macro].body
    end
    function GetMacroSpell(macro)
        return client.macros[macro] and client.macros[macro].spell
    end
    -- The game's rotation helper, there with client.assisted; its .spell is the next one.
    C_AssistedCombat = {
        IsAvailable = function()
            return client.assisted ~= nil, "not for this class"
        end,
        GetNextCastSpell = function()
            return client.assisted and client.assisted.spell
        end,
    }
    -- In a step curve each point's value holds until the next one; a linear one goes from the one to the other.
    TextureUtil = { AnimateTexCoords = function() end }
    C_CurveUtil = {
        CreateCurve = function()
            local curve = { points = {} }
            function curve:SetType(kind)
                self.kind = kind
            end
            function curve:At(x)
                local result
                for index, point in ipairs(self.points) do
                    local after = self.points[index + 1]
                    if x >= point[1] then
                        result = point[2]
                        if self.kind == Enum.LuaCurveType.Linear and after and x < after[1] then
                            result = result + (after[2] - result) * (x - point[1]) / (after[1] - point[1])
                        end
                    end
                end
                return result
            end
            function curve:AddPoint(x, y)
                self.points[#self.points + 1] = { x, y }
            end
            return curve
        end,
    }
    -- unit.creature: the kind's number.
    function UnitCreatureType(token)
        local unit = unitOf(token)
        if unit and unit.creature then return "a creature", unit.creature end
    end
    C_SpellBook = {
        IsSpellKnown = function(id)
            return client.known[id] == true
        end,
    }
    -- Forever's talents: client.traits lists the spell IDs of those learned. A node, its entry and its
    -- definition share a number here; the last node is one without a point in it, and the client has no
    -- configuration while it loads (client.traits false).
    client.applications = {}
    client.traits = opts.traits or {}
    client.traitRanks = {} -- spell ID -> the points in it, when not one
    client.traitMost, client.traitTree = {}, {} -- spell ID -> the most points, when not five; the tree, when not the first
    client.otherRanks = nil -- spell ID -> the points in your other specialization, when you have one
    function GetNumSpecGroups()
        return client.otherRanks and 2 or 1
    end
    C_SpecializationInfo = C_SpecializationInfo or {}
    C_SpecializationInfo.GetActiveSpecGroup = function()
        return 1
    end
    C_SpecializationInfo.GetCombatConfigIDForSpecGroup = function(group)
        return group
    end
    -- The game's reader of talent codes: six bits a character, the lowest first. It errs past the end, as the game's does.
    ExportUtil = {
        MakeImportDataStream = function(text)
            local letters = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
            local at = 0
            return {
                ExtractValue = function(_, width)
                    local value = 0
                    for index = 0, width - 1 do
                        local letter = letters:find(text:sub(math.floor(at / 6) + 1, math.floor(at / 6) + 1), 1, true)
                            - 1
                        if at >= 6 * #text then error("past the end") end
                        value = value + math.floor(letter / 2 ^ (at % 6)) % 2 * 2 ^ index
                        at = at + 1
                    end
                    return value
                end,
            }
        end,
    }
    C_ClassTalents = {
        GetActiveConfigID = function()
            return client.traits and 1 or nil
        end,
        GetTraitTreeForSpec = function(spec)
            return spec == 70 and 7 or 8
        end,
    }
    C_Traits = {
        GetConfigInfo = function()
            return { treeIDs = { 7 } }
        end,
        GetTreeNodes = function()
            local nodes = {}
            for index = 1, #client.traits + 1 do
                nodes[index] = index
            end
            return nodes
        end,
        GetNodeInfo = function(config, node)
            local spell = client.traits[node]
            local rank = spell and (client.traitRanks[spell] or 1) or 0
            if config == 2 then rank = client.otherRanks[spell] or 0 end
            return {
                activeRank = rank,
                maxRanks = client.traitMost[spell] or 5,
                activeEntry = rank > 0 and { entryID = node } or nil,
                entryIDs = { node },
                groupIDs = { client.traitTree[spell] or 1 },
            }
        end,
        GetGroupDisplayInfoByTreeID = function()
            return { { groupID = 1 }, { groupID = 2 }, { groupID = 3 } }
        end,
        GetLoadoutSerializationVersion = function()
            return 2
        end,
        GetTreeHash = function()
            return { 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16 }
        end,
        GetEntryInfo = function(_, entry)
            return { definitionID = entry }
        end,
        GetDefinitionInfo = function(definition)
            return { spellID = client.traits[definition] }
        end,
    }
    -- client.weapon: { item ID, weapon subclass, equip location? } in the main hand; client.offhand: the same; client.damage,
    -- client.swing, client.haste, client.spellPower: what the character sheet says of them; client.kits: the game's sounds that were played.
    client.kits, INVSLOT_MAINHAND = {}, 16
    function PlaySound(kit, channel)
        table.insert(client.kits, kit .. " " .. (channel or "SFX"))
        return true
    end
    function GetInventoryItemID(_, slot)
        local item = slot == 16 and client.weapon or slot == 17 and client.offhand
        return item and item[1] or nil
    end
    INVSLOT_OFFHAND = 17
    function UnitAttackPower()
        return client.attackPower, 0, 0
    end
    client.attackPower = 0
    -- client.bag: what the first bag holds, { item ID, subclass, equip location, class?, damage?, speed?, level? };
    -- damage and speed as its tooltip writes them.
    client.bag, NUM_BAG_SLOTS = {}, 1
    C_TooltipInfo.GetBagItem = function(_, slot)
        local item = client.bag[slot]
        if not item.damage then return end
        return { lines = { { leftText = "Name" }, { leftText = item.damage, rightText = item.speed } } }
    end
    client.damage, client.swing, client.haste, client.spellPower = { 1, 2 }, 2, 0, 0
    function UnitDamage()
        return client.damage[1], client.damage[2]
    end
    function UnitAttackSpeed()
        return client.swing
    end
    function GetMeleeHaste()
        return client.haste
    end
    function GetSpellBonusDamage()
        return client.spellPower
    end
    -- client.items: item -> how many; client.itemCooldowns: item -> { start, duration }, or SECRETs.
    client.items, client.itemCooldowns = {}, {}
    C_Container = C_Container or {}
    C_Container.GetContainerNumSlots = function(bag)
        return bag == 0 and #client.bag + 1 or 0
    end
    C_Container.GetContainerItemID = function(_, slot)
        return client.bag[slot] and client.bag[slot][1]
    end
    C_Container.GetItemCooldown = function(id)
        local cooldown = client.itemCooldowns[id] or { 0, 0 }
        return cooldown[1], cooldown[2], 1
    end
    function GetBindLocation()
        return client.home or "Goldshire"
    end
    C_Item = {
        GetItemInfoInstant = function(item)
            local worn = client.offhand and client.offhand[1] == item and client.offhand or client.weapon
            for _, kept in ipairs(client.bag) do
                if kept[1] == item then worn = kept end
            end
            return item, "Weapon", "", worn[3] or "", 0, worn.class or 2, worn[2]
        end,
        GetItemInfo = function(item)
            for _, kept in ipairs(client.bag) do
                if kept[1] == item then return "Item " .. item, nil, 2, 50, kept.level end
            end
        end,
        GetItemNameByID = function(item)
            return "Item " .. item
        end,
        GetItemCount = function(id)
            if id == 21177 then return client.symbols end
            return client.items[id] or 0
        end,
        GetItemIconByID = function(id)
            return 130000 + id
        end,
    }
    -- A vendor: client.merchant lists what it sells, { id, price, stackCount?, stock?, tokens?, locked?,
    -- unloaded? }.
    -- client.bought: every purchase, { index, quantity }. The classic clients give an item as
    -- GetMerchantItemInfo's returns, Forever as a table.
    client.merchant, client.bought, client.money = {}, {}, 1000000
    function GetMoney()
        return client.money
    end
    function GetMoneyString(copper)
        return copper .. "c"
    end
    function GetMerchantNumItems()
        return #client.merchant
    end
    function GetMerchantItemID(index)
        return client.merchant[index].id
    end
    function GetMerchantItemMaxStack()
        return 20
    end
    GetMerchantItemInfo = opts.era
            and function(index)
                local item = client.merchant[index]
                if item.unloaded then return nil end
                local stack, stock = item.stackCount or 1, item.stock or -1
                return "Item", 133000, item.price, stack, stock, not item.locked, true, item.tokens or false
            end
        or nil
    C_MerchantFrame = not opts.era
            and {
                GetItemInfo = function(index)
                    local item = client.merchant[index]
                    if item.unloaded then return nil end
                    return {
                        price = item.price,
                        stackCount = item.stackCount or 1,
                        numAvailable = item.stock or -1,
                        isPurchasable = not item.locked,
                        hasExtendedCost = item.tokens or false,
                    }
                end,
            }
        or nil
    function BuyMerchantItem(index, quantity)
        client.bought[#client.bought + 1] = { index, quantity }
    end
    ---Opens a vendor who sells this.
    function client:shop(items)
        self.merchant, self.bought = items, {}
        self:fire("MERCHANT_SHOW")
        return self:advance(0.5)
    end
    -- The talent frame's API, on Era only: the talents given in the first of the three trees, one
    -- talent in each of the others.
    GetNumTalentTabs, GetNumTalents, GetTalentInfo = nil, nil, nil
    if opts.era then
        local function list()
            local names = {}
            for name in pairs(client.talents) do
                names[#names + 1] = name
            end
            table.sort(names)
            return names
        end
        function GetNumTalentTabs()
            return 3
        end
        function GetNumTalents(tab)
            return tab == 1 and #list() or 1
        end
        function GetTalentInfo(tab, index, inspect)
            assert(not inspect, "that asks for the talents of who you inspect")
            if tab > 1 then return "Talent " .. tab, 0, 1, 1, tab == 2 and client.protection or 0, 5 end
            local name = list()[index]
            return name, 0, 1, 1, client.talents[name], 5
        end
    end

    -- Addon messages. client.sent: every one sent, { prefix, text, channel, target }. client.said: what
    -- players read in the chat, { text, channel, target }.
    client.sent, client.said, client.prefixes = {}, {}, {}
    Enum = {
        TooltipDataType = { Item = 0, Spell = 1 },
        ItemClass = { Weapon = 2, Armor = 4 },
        ItemWeaponSubclass = { Axe1H = 0, Axe2H = 1, Mace1H = 4, Mace2H = 5, Polearm = 6, Sword1H = 7, Sword2H = 8 },
        SendAddonMessageResult = { Success = 0, AddonMessageThrottle = 3, ChannelThrottle = 8 },
        RegisterAddonMessagePrefixResult = { Success = 0 },
        StatusBarRenderMode = { Linear = 0, Radial = 1 },
        LuaCurveType = { Linear = 0, Step = 1 },
        UnitAuraSoundTrigger = { Added = 0, ApplicationsIncreased = 1, Removed = 2 },
        CustomAuraButtonDispelTypeTextureStyle = { PreserveAsset = 3 },
        StatusBarTimerDirection = { ElapsedTime = 0, RemainingTime = 1 },
        StatusBarInterpolation = { Immediate = 0, ExponentialEaseOut = 1 },
        ItemWeaponSubclass = {
            Axe1H = 0,
            Axe2H = 1,
            Mace1H = 4,
            Mace2H = 5,
            Polearm = 6,
            Sword1H = 7,
            Sword2H = 8,
        },
        PlayerSwingType = { MainHand = 0, OffHand = 1, Ranged = 2 },
        CombatLogMessageOrder = { Newest = 0, Oldest = 1 },
    }
    -- The combat log with its window closed and the game's own filter, "My actions".
    COMBATLOG_FILTER_MINE = 0x511
    Blizzard_CombatLog_CurrentSettings = { filters = { { sourceFlags = { [COMBATLOG_FILTER_MINE] = true } } } }
    C_CombatLog = {
        AreFilteredEventsEnabled = function()
            return client.logLines or false
        end,
        SetFilteredEventsEnabled = function(on)
            client.logLines = on
        end,
    }
    COMBATLOG = {
        IsShown = function()
            return false
        end,
    }
    -- LibSharedMedia asks it of every file that is shared.
    C_UIFileAsset = {
        IsKnownFile = function()
            return true
        end,
    }
    C_DurationUtil = {
        CreateDuration = function()
            return {
                SetTimeFromStart = function(duration, start, length)
                    duration.start, duration.length = start, length
                end,
                EvaluateRemainingDuration = function(duration, curve)
                    return curve:At(math.max(0, duration.start + duration.length - client.time))
                end,
            }
        end,
    }
    function GetFramerate()
        return 60
    end
    C_ChatInfo = {
        RegisterAddonMessagePrefix = function(prefix)
            client.prefixes[prefix] = true
            return 0
        end,
        SendAddonMessage = function(prefix, text, channel, target)
            assert(#text <= 255, "too long: " .. text)
            client.sent[#client.sent + 1] = { prefix, text, channel, target }
            return Enum.SendAddonMessageResult.Success
        end,
        SendAddonMessageLogged = noop,
        SendChatMessage = function(text, channel, _, target)
            assert(#text <= 255, "too long: " .. text)
            assert(not client.chatLocked, "the chat is shut")
            client.said[#client.said + 1] = { text, channel, target }
        end,
        InChatMessagingLockdown = not opts.era and function()
            return client.chatLocked
        end or nil,
    }

    -- The client's bit library; plain Lua 5.1 has none.
    bit = {
        band = function(a, b)
            local result, place = 0, 1
            while a > 0 and b > 0 do
                if a % 2 == 1 and b % 2 == 1 then result = result + place end
                a, b, place = math.floor(a / 2), math.floor(b / 2), place * 2
            end
            return result
        end,
    }

    -- WoW's string and table shorthands.
    strmatch, strfind, strsub, strlower, strupper, strlen, format, gsub =
        string.match, string.find, string.sub, string.lower, string.upper, string.len, string.format, string.gsub
    tinsert, tremove, tconcat = table.insert, table.remove, table.concat
    min, max, floor = math.min, math.max, math.floor
    function strtrim(text, chars)
        chars = chars or " \t\r\n"
        local set = "[" .. chars:gsub("[%]%%%-%^]", "%%%0") .. "]"
        return (text:gsub("^" .. set .. "+", ""):gsub(set .. "+$", ""))
    end
    function strsplit(sep, text, limit)
        local parts, start = {}, 1
        while true do
            if limit and #parts == limit - 1 then break end
            local at = text:find(sep, start, true)
            if not at then break end
            parts[#parts + 1] = text:sub(start, at - 1)
            start = at + #sep
        end
        parts[#parts + 1] = text:sub(start)
        return unpack(parts)
    end
    string.split = strsplit
    function strlenutf8(text)
        return select(2, text:gsub("[^\128-\191]", ""))
    end
    function strjoin(sep, ...)
        return table.concat({ ... }, sep)
    end
    function tContains(list, value)
        for _, one in pairs(list) do
            if one == value then return true end
        end
        return false
    end
    function wipe(tbl)
        for key in pairs(tbl) do
            tbl[key] = nil
        end
        return tbl
    end
    table.wipe = wipe
    function tostringall(...)
        local out = pack(...)
        for i = 1, out.n do
            out[i] = tostring(out[i])
        end
        return unpack(out, 1, out.n)
    end

    -- Frames: a frame keeps its events, scripts, shown state, points, size, scale, colours, text and
    -- attributes; any other capitalised method is a no-op. A frame with a secure template is
    -- protected, and so is every frame it sits in: in combat the calls that move, size, show or
    -- rebind one raise, as the client blocks them.
    local Region = {}
    Region.__index = function(_, key)
        if Region[key] then return Region[key] end
        if type(key) == "string" and key:match("^%u") then return noop end
    end
    local function guard(self, what)
        if self.protected and client.inCombat and not client.secure then error("blocked in combat: " .. what, 3) end
    end
    function Region:Show()
        guard(self, "Show")
        if self.shown then return end
        self.shown = true
        if self.scripts.OnShow then self.scripts.OnShow(self) end
    end
    -- Hiding a shown frame runs its OnHide script and hooks, as on the client.
    function Region:Hide()
        guard(self, "Hide")
        if not self.shown then return end
        self.shown = false
        if self.scripts.OnHide then self.scripts.OnHide(self) end
        for _, hook in ipairs(self.hooks.OnHide or {}) do
            hook(self)
        end
    end
    function Region:SetShown(shown)
        if shown then
            self:Show()
        else
            self:Hide()
        end
    end
    function Region:IsShown()
        return self.shown
    end
    function Region:IsProtected()
        return self.protected == true
    end
    -- As in the game, a frame takes the strata of its new parent.
    function Region:SetParent(parent)
        guard(self, "SetParent")
        self.parent, self.strata = parent, parent and rawget(parent, "strata")
    end
    function Region:SetFrameStrata(strata)
        self.strata = strata
    end
    function Region:GetFrameStrata()
        return rawget(self, "strata") or "MEDIUM"
    end
    function Region:IsVisible()
        return self.shown and (not self.parent or self.parent:IsVisible())
    end
    function Region:SetResizeBounds(minWidth, minHeight)
        self.resizeBounds = { minWidth, minHeight }
    end
    function Region:RegisterEvent(event)
        assert(C_EventUtils.IsEventValid(event), "unknown event " .. event)
        self.events[event] = true
    end
    function Region:RegisterUnitEvent(event, ...)
        self:RegisterEvent(event)
        self.events[event] = {}
        for _, unit in ipairs({ ... }) do
            self.events[event][unit] = true
        end
    end
    function Region:UnregisterEvent(event)
        self.events[event] = nil
    end
    function Region:UnregisterAllEvents()
        self.events = {}
    end
    function Region:SetScript(script, handler)
        self.scripts[script] = handler
    end
    function Region:GetScript(script)
        return self.scripts[script]
    end
    function Region:HookScript(script, handler)
        self.hooks[script] = self.hooks[script] or {}
        table.insert(self.hooks[script], handler)
    end
    function Region:SetAttribute(name, value)
        guard(self, "SetAttribute")
        self.attributes[name] = value
    end
    function Region:GetAttribute(name)
        return self.attributes[name]
    end
    function Region:GetName()
        return self.name
    end
    function Region:GetParent()
        return self.parent
    end
    -- Sizes: what was set, else a plausible number, so layout code that does arithmetic on them
    -- (AceGUI's) runs.
    function Region:SetWidth(width)
        guard(self, "SetWidth")
        self.width = width
    end
    function Region:SetHeight(height)
        guard(self, "SetHeight")
        self.height = height
    end
    function Region:SetSize(width, height)
        guard(self, "SetSize")
        self.width, self.height = width, height
    end
    function Region:GetWidth()
        return self.width or 100
    end
    function Region:GetHeight()
        return self.height or 20
    end
    function Region:GetSize()
        return self:GetWidth(), self:GetHeight()
    end
    -- A font string is 6 pixels per character wide, times its text scale.
    function Region:GetStringWidth()
        return #(self.text or "") * 6 * (self.textScale or 1)
    end
    function Region:SetTextScale(scale)
        self.textScale = scale
    end
    Region.GetTextWidth = Region.GetStringWidth
    -- frame.rect: where the test says it is, { left, bottom, width, height }; else at the top left.
    local NOWHERE = { 0, 1080, 0, 0 }
    function Region:GetLeft()
        return (self.rect or NOWHERE)[1]
    end
    function Region:GetBottom()
        return (self.rect or NOWHERE)[2]
    end
    function Region:GetRight()
        return self:GetLeft() + (self.rect or NOWHERE)[3]
    end
    function Region:GetTop()
        return self:GetBottom() + (self.rect or NOWHERE)[4]
    end
    for _, getter in ipairs({ "GetStringHeight" }) do
        Region[getter] = function()
            return 0
        end
    end
    function Region:SetClampedToScreen(on)
        self.clamped = on
    end
    function Region:SetFrameLevel(level)
        self.level = level
    end
    -- Of its own, or one above its parent.
    function Region:GetFrameLevel()
        local parent = rawget(self, "parent")
        return rawget(self, "level") or (parent and parent:GetFrameLevel() + 1 or 0)
    end
    function Region:GetEffectiveScale()
        return 1
    end
    function Region:SetScale(scale)
        guard(self, "SetScale")
        self.scale = scale
    end
    function Region:GetScale()
        return self.scale or 1
    end
    function Region:SetAlpha(alpha)
        self.alpha = alpha
    end
    function Region:GetAlpha()
        return self.alpha or 1
    end
    function Region:GetEffectiveAlpha()
        return self:GetAlpha() * (self.parent and self.parent:GetEffectiveAlpha() or 1)
    end
    function Region:SetMouseClickEnabled(on)
        self.takesClicks = on
    end
    function Region:SetPoint(point, relativeTo, relativePoint, x, y)
        guard(self, "SetPoint")
        self.points[#self.points + 1] = { point, relativeTo, relativePoint, x, y }
    end
    function Region:ClearAllPoints()
        guard(self, "ClearAllPoints")
        self.points = {}
    end
    function Region:GetPoint(index)
        local p = self.points[index or 1]
        if p then return p[1], p[2], p[3], p[4], p[5] end
    end
    function Region:StartMoving()
        guard(self, "StartMoving")
        self.moving = true
    end
    -- Letting go leaves the frame where the test says: client.dropPoint, { point, _, point, x, y }.
    function Region:StopMovingOrSizing()
        guard(self, "StopMovingOrSizing")
        if self.moving and client.dropPoint then self.points = { client.dropPoint } end
        self.moving = false
    end
    function Region:RegisterForClicks(...)
        self.clicks = { ... }
    end
    -- client.mouseOver: the frame the mouse is on.
    function Region:IsMouseOver()
        return client.mouseOver == self
    end
    function Region:SetBackdrop(backdrop)
        self.backdrop = backdrop
    end
    function Region:GetBackdrop()
        return self.backdrop
    end
    function Region:GetBackdropBorderColor()
        return unpack(self.borderColor)
    end
    function Region:SetBackdropColor(r, g, b, a)
        self.backdropColor = { r, g, b, a }
    end
    function Region:SetBackdropBorderColor(r, g, b, a)
        self.borderColor = { r, g, b, a }
    end
    function Region:SetColorTexture(r, g, b, a)
        self.color = { r, g, b, a }
    end
    function Region:GetText()
        return self.text
    end
    function Region:SetText(text)
        self.text = text
    end
    function Region:SetFormattedText(pattern, ...)
        self.text = pattern:format(...)
    end
    function Region:SetTextColor(r, g, b)
        self.textColor = { r, g, b }
    end
    function Region:SetFont(path, size, flags)
        self.font = { path, size, flags }
        return true
    end
    function Region:SetTexture(texture)
        self.texture = texture
    end
    function Region:EnableMouse(on)
        self.mouse = on
    end
    function Region:SetDesaturated(on)
        self.desaturated = on
    end
    function Region:SetCooldownFromDurationObject(duration)
        self.duration = duration
    end
    function Region:SetTimerDuration(duration, _, direction)
        self.timer, self.timerDirection = duration, direction
    end
    function Region:SetVertexColor(r, g, b, a)
        self.vertexColor = { r, g, b, a }
    end
    -- A status bar.
    function Region:SetStatusBarColor(r, g, b, a)
        self.barColor = { r, g, b, a }
    end
    function Region:SetRenderMode(mode)
        self.renderMode = mode
    end
    function Region:SetValue(value)
        self.value = value
    end
    function Region:GetValue()
        return self.value
    end
    local function newRegion(fields)
        fields = fields or {}
        fields.shown = true
        fields.events, fields.scripts, fields.hooks, fields.attributes, fields.points = {}, {}, {}, {}, {}
        return setmetatable(fields, Region)
    end
    client.textures = {}
    function Region:CreateTexture()
        local texture = newRegion({ parent = self, kind = "Texture" })
        client.textures[#client.textures + 1] = texture
        return texture
    end
    Region.CreateMaskTexture = Region.CreateTexture
    function Region:CreateFontString()
        return newRegion({ parent = self, kind = "FontString" })
    end
    -- client.animated: how many animations were started by the addon.
    client.animated = 0
    -- A template of the addon's own (.xml) is a group with one animation in it.
    function Region:CreateAnimationGroup(_, template)
        local group = newRegion({ parent = self, kind = "AnimationGroup", animations = {} })
        if template then
            local xml = assert(TEMPLATES[template], template)
            group.looping, group[xml.key] = xml.looping, newRegion({ type = xml.type, offset = xml.offset })
            group.animations[1] = group[xml.key]
        end
        return group
    end
    function Region:CreateAnimation(type)
        local animation = newRegion({ type = type })
        -- The client has this one with its offset only from XML.
        if type == "TextureCoordTranslation" then animation.SetOffset = false end
        table.insert(self.animations, animation)
        return animation
    end
    function Region:SetLooping(how)
        self.looping = how
    end
    function Region:SetDegrees(degrees)
        self.degrees = degrees
    end
    function Region:SetTarget(target)
        self.target = target
    end
    function Region:SetBlendMode(mode)
        self.blend = mode
    end
    function Region:AddMaskTexture(mask)
        self.masks = self.masks or {}
        table.insert(self.masks, mask)
    end
    function Region:SetOrigin(...)
        self.origin = { ... }
    end
    function Region:SetOffset(...)
        self.offset = { ... }
    end
    function Region:SetScaleFrom(...)
        self.scaleFrom = { ... }
    end
    function Region:SetScaleTo(...)
        self.scaleTo = { ... }
    end
    function Region:SetFromAlpha(alpha)
        self.fromAlpha = alpha
    end
    function Region:SetToAlpha(alpha)
        self.toAlpha = alpha
    end
    function Region:SetDuration(seconds)
        self.duration = seconds
    end
    function Region:SetSmoothing(smoothing)
        self.smoothing = smoothing
    end
    function Region:Play()
        client.animated = client.animated + 1
        self.playedAt = client.time
    end
    -- A button's textures and label, made on first ask, as AceGUI's widgets style them.
    for _, getter in ipairs({
        "GetNormalTexture",
        "GetPushedTexture",
        "GetHighlightTexture",
        "GetDisabledTexture",
        "GetCheckedTexture",
        "GetFontString",
    }) do
        Region[getter] = function(self)
            local key = "_" .. getter
            if not rawget(self, key) then rawset(self, key, newRegion()) end
            return rawget(self, key)
        end
    end
    -- With eight numbers those are the four corners.
    function Region:SetAllPoints(region)
        self.allPoints = region
    end
    function Region:SetOrientation(orientation)
        self.orientation = orientation
    end
    function Region:SetGradient(...)
        self.gradient = { ... }
    end
    function Region:SetTexCoord(...)
        self.crop = { ... }
    end
    -- The game gives the four corners: upper left, lower left, upper right, lower right.
    function Region:GetTexCoord()
        if #self.crop == 8 then return unpack(self.crop) end
        local left, right, top, bottom = unpack(self.crop)
        return left, top, left, bottom, right, top, right, bottom
    end
    -- ElvUI's toolkit, on every frame once it is loaded.
    if opts.elvui then
        function Region:SetTemplate(template, _, ignoreUpdates)
            self.elvTemplate, self.elvIgnoresUpdates = template or "Default", ignoreUpdates
        end
        function Region:FontTemplate(_, size)
            self.elvFont = size
        end
        function Region:SetTexCoords()
            self.elvCrop = true
            self:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        end
    end

    local TEMPLATE_CHILDREN = {
        UIDropDownMenuTemplate = { "Left", "Middle", "Right", "Button", "Text" },
    }

    -- The game's secure handlers, as far as the addon goes: a frame can have others by name, and its _onenter runs
    -- as the game's own code, which may show and hide in combat. client.autoHide: what hides by itself once the
    -- mouse has left it and the frames `with` it.
    local function secureHandler(frame)
        local refs = {}
        function frame:SetFrameRef(label, other)
            guard(self, "SetFrameRef")
            refs[label] = other
        end
        function frame:GetFrameRef(label)
            assert(client.secure, "only in a secure snippet")
            return refs[label]
        end
        function frame:GetChildList(list)
            for _, other in ipairs(client.frames) do
                if other.parent == self and other.protected then list[#list + 1] = other end
            end
            return list
        end
        function frame:RegisterAutoHide()
            client.autoHide = { frame = self, with = {} }
        end
        function frame:AddToAutoHide(other)
            client.autoHide.with[other] = true
        end
        frame.scripts.OnEnter = function(self)
            local snippet = self:GetAttribute("_onenter")
            if not snippet then return end
            client.secure = true
            local run = assert(loadstring("local self, newtable = ... " .. snippet))
            run(self, function()
                return {}
            end)
            client.secure = false
        end
        frame.scripts.OnLeave = function() end
    end

    client.containers = {}
    function CreateFrame(kind, name, parent, template)
        local frame = newRegion({ kind = kind, name = name, parent = parent, template = template })
        client.frames[#client.frames + 1] = frame
        if kind == "AuraContainer" then
            assert(not opts.era and template == "CustomAuraContainerTemplate", "Forever's custom aura container")
            FakeAuraContainer(client, frame)
        end
        if name then _G[name] = frame end
        for _, suffix in ipairs(name and TEMPLATE_CHILDREN[template] or {}) do
            _G[name .. suffix] = newRegion({ name = name .. suffix, parent = frame })
        end
        if template and template:find("SecureHandler", 1, true) then secureHandler(frame) end
        if
            template
            and (template:find("SecureActionButtonTemplate", 1, true) or template:find("SecureHandler", 1, true))
        then
            local up = frame
            while up and up ~= UIParent do
                up.protected = true
                up = up.parent
            end
        end
        return frame
    end
    -- What has the game show and hide protected frames, in combat too. frame.drivers: state -> its conditions; a
    -- watched frame shows while the unit in its attribute is there, as it was at the last roster event.
    function RegisterStateDriver(frame, state, conditions)
        guard(frame, "RegisterStateDriver")
        frame.drivers = rawget(frame, "drivers") or {}
        frame.drivers[state] = conditions
    end
    client.watched = {}
    function RegisterUnitWatch(frame)
        guard(frame, "RegisterUnitWatch")
        client.watched[frame] = true
        frame:SetShown(UnitExists(frame:GetAttribute("unit")))
    end
    function UnregisterUnitWatch(frame)
        guard(frame, "UnregisterUnitWatch")
        client.watched[frame] = nil
    end
    UIParent = newRegion({ name = "UIParent", width = 1920, height = 1080 })
    WorldFrame = newRegion()
    SettingsPanel = newRegion({ name = "SettingsPanel", shown = false })
    function GetCursorPosition()
        return client.cursor[1], client.cursor[2]
    end

    -- The tooltip. client.tooltipLines: the lines since it was last given an owner, { left, right }.
    GameTooltip = newRegion({ name = "GameTooltip", shown = false })
    client.tooltipLines = {}
    function GameTooltip:SetOwner(owner, anchor)
        self.owner, self.anchor = owner, anchor
        wipe(client.tooltipLines)
    end
    function GameTooltip:AddLine(text)
        client.tooltipLines[#client.tooltipLines + 1] = { text }
    end
    function GameTooltip:AddDoubleLine(left, right)
        client.tooltipLines[#client.tooltipLines + 1] = { left, right }
    end

    -- What addons add to the tooltip of an item or a spell: client:itemTooltip(id, damage, speed) and
    -- client:spellTooltip(id) show one.
    local added = { [0] = {}, {} }
    TooltipDataProcessor = {
        AddTooltipPostCall = function(kind, callback)
            table.insert(added[kind], callback)
        end,
    }
    function client.spellTooltip(_, id)
        for _, callback in ipairs(added[1]) do
            callback(GameTooltip, { id = id })
        end
    end
    function client.itemTooltip(_, id, damage, speed)
        for _, callback in ipairs(added[0]) do
            callback(GameTooltip, { id = id, lines = { { leftText = damage, rightText = speed } } })
        end
    end

    -- Blizzard's context menu: client.menu is the last one opened, its entries { kind, text,
    -- callback, isSelected }; a button's own entries, its submenu, are in the button's.
    local MenuPart = {}
    MenuPart.__index = MenuPart
    local function addEntry(menu, entry)
        menu[#menu + 1] = setmetatable(entry, MenuPart)
        return entry
    end
    function MenuPart:CreateTitle(text)
        return addEntry(self, { kind = "title", text = text })
    end
    function MenuPart:CreateButton(text, callback)
        return addEntry(self, { kind = "button", text = text, callback = callback })
    end
    function MenuPart:CreateRadio(text, isSelected, callback)
        return addEntry(self, { kind = "radio", text = text, isSelected = isSelected, callback = callback })
    end
    function MenuPart:CreateDivider() end
    MenuUtil = {
        CreateContextMenu = function(owner, generator)
            local menu = setmetatable({ owner = owner }, MenuPart)
            generator(owner, menu)
            client.menu = menu
        end,
    }

    -- Blizzard's popups. client.popup: the one that is up, its text with the arguments filled in. The
    -- edit box is a method of it on Forever and a field on an older client.
    StaticPopupDialogs = {}
    StaticPopup1 = opts.era and { editBox = {} } or { GetEditBox = noop }
    function StaticPopup_Show(which, text1, text2, data)
        local info = assert(StaticPopupDialogs[which], "no dialog " .. which)
        local dialog = CreateFrame("Frame")
        local box = CreateFrame("EditBox", nil, dialog)
        dialog.info, dialog.data = info, data
        dialog.said = info.text:format(text1, text2)
        if opts.era then
            dialog.editBox = box
        else
            function dialog:GetEditBox()
                return box
            end
        end
        dialog.box = box
        client.popup = dialog
        if info.OnShow then info.OnShow(dialog, data) end
        return dialog
    end
    ---Answers the popup: types `text` (nil: leaves what is there) and presses Enter or clicks the first button.
    function client:answer(text, click)
        local dialog = self.popup
        if text then dialog.box:SetText(text) end
        if click then
            dialog.info.OnAccept(dialog, dialog.data)
            dialog:Hide()
        else
            dialog.info.EditBoxOnEnterPressed(dialog.box, dialog.data)
        end
        return self:advance(0.5)
    end
    ---Clicks one of the buttons of a popup with selectCallbackByIndex.
    function client:choose(index)
        local dialog = self.popup
        assert(dialog.info.selectCallbackByIndex, "its third button would do nothing")
        local keepOpen = dialog.info["OnButton" .. index](dialog, dialog.data, "clicked")
        if not keepOpen then dialog:Hide() end
        return self:advance(0.5)
    end
    function CreateColor(r, g, b, a)
        return { r = r, g = g, b = b, a = a }
    end

    function CopyTable(source)
        local copy = {}
        for key, value in pairs(source) do
            copy[key] = type(value) == "table" and CopyTable(value) or value
        end
        return copy
    end

    -- GlobalStrings LibAboutPanel labels its fields with.
    GAME_VERSION_LABEL, CATEGORY = "Version", "Category"
    -- Global strings and constants the Ace3 GUI and the addon read.
    FONT_COLOR_CODE_CLOSE, NORMAL_FONT_COLOR_CODE = "|r", "|cffffd200"
    NORMAL_FONT_COLOR = { r = 1, g = 0.82, b = 0 }
    HIGHLIGHT_FONT_COLOR = { r = 1, g = 1, b = 1 }
    STANDARD_TEXT_FONT = "Fonts\\FRIZQT__.TTF"
    ACCEPT, CANCEL, CLOSE, OKAY, NOT_BOUND, YES, NO = "Accept", "Cancel", "Close", "Okay", "Not Bound", "Yes", "No"
    LOCALIZED_CLASS_NAMES_MALE, RAID_CLASS_COLORS, CLASS_ICON_TCOORDS = {}, {}, {}
    for _, name in ipairs({
        "WARRIOR",
        "ROGUE",
        "PRIEST",
        "DRUID",
        "PALADIN",
        "HUNTER",
        "MAGE",
        "WARLOCK",
        "SHAMAN",
    }) do
        LOCALIZED_CLASS_NAMES_MALE[name] = name:sub(1, 1) .. name:sub(2):lower()
        RAID_CLASS_COLORS[name] = { r = 0.5, g = 0.5, b = 0.5 }
        CLASS_ICON_TCOORDS[name] = { 0, 0.25, 0, 0.25 }
    end
    PETS, UNKNOWNOBJECT = "Pets", "Unknown"

    -- The settings window: every page added, by ID.
    client.categories, client.pageNames = {}, {}
    local nextID = 1
    local function newCategory(frame, name, parent)
        local category = { frame = frame, name = name, parent = parent, ID = nextID }
        nextID = nextID + 1
        function category:GetID()
            return self.ID
        end
        return category
    end
    Settings = {
        RegisterCanvasLayoutCategory = newCategory,
        RegisterCanvasLayoutSubcategory = function(parent, frame, name)
            local category = newCategory(frame, name, parent)
            client.categories[category.ID] = category
            client.pageNames[#client.pageNames + 1] = name
            return category
        end,
        RegisterAddOnCategory = function(category)
            client.categories[category.ID] = category
            client.pageNames[#client.pageNames + 1] = category.name
        end,
        GetCategory = function(id)
            return client.categories[id]
        end,
        OpenToCategory = noop,
    }

    -- client.timers: pending C_Timer callbacks; client:advance runs the ones that come due.
    client.timers = {}
    C_Timer = {
        After = function(seconds, callback)
            client.timers[#client.timers + 1] = { at = client.time + seconds, callback = callback }
        end,
        NewTicker = function(seconds, callback)
            local timer = { at = client.time + seconds, callback = callback, every = seconds }
            client.timers[#client.timers + 1] = timer
            function timer:Cancel()
                self.cancelled = true
            end
            return timer
        end,
    }

    -- client.printed: every chat line, whether through print or the default chat frame.
    DEFAULT_CHAT_FRAME = newRegion()
    function DEFAULT_CHAT_FRAME:AddMessage(text)
        client.printed[#client.printed + 1] = text
    end
    function print(...)
        client.printed[#client.printed + 1] = table.concat({ tostringall(...) }, " ")
    end
    -- client.redText: what the game's frame for errors shows, its own way or an addon's.
    client.redText = {}
    CreateFrame("MessageFrame", "UIErrorsFrame")
    function UIErrorsFrame:AddMessage(text)
        client.redText[#client.redText + 1] = text
    end
    UIErrorsFrame:RegisterEvent("UI_ERROR_MESSAGE")
    UIErrorsFrame:SetScript("OnEvent", function(frame, _, _, message)
        frame:AddMessage(message)
    end)

    C_AddOns = {
        GetAddOnMetadata = function(name, key)
            if name == addonName then return toc.metadata[key] end
            return key == "Title" and opts.addons and opts.addons[name] or nil
        end,
        IsAddOnLoaded = function(name)
            local loaded = opts.addons ~= nil and opts.addons[name] ~= nil
            return loaded, loaded
        end,
        DisableAddOn = function(name, character)
            client.disabled[#client.disabled + 1] = { name, character }
        end,
    }
    -- opts.addons: the other addons that are on, name -> title. client.disabled: what was switched off,
    -- { name, character }. client.reloads: how often the interface was reloaded.
    client.disabled, client.reloads = {}, 0
    function ReloadUI()
        client.reloads = client.reloads + 1
    end

    SlashCmdList = {}
    hash_SlashCmdList = {}
    _G[TOC_SAVED] = opts.saved
    UISpecialFrames = {}

    -- ElvUI: its engine, whose Skins module notes what it was handed.
    -- opts.windtools: its plugin WindTools too, with its shadows on.
    ElvUI, WindTools = nil, nil
    if opts.elvui then
        client.elvHandled = { button = {}, close = {} }
        local skins = {
            HandleButton = function(_, button)
                client.elvHandled.button[button] = true
            end,
            HandleCloseButton = function(_, button)
                client.elvHandled.close[button] = true
            end,
        }
        -- Its movers, by name: the frame each moves, its text and what runs after a drag.
        client.elvMovers = {}
        -- What its move mode was toggled with, in turn: a mover's name, or "" for all.
        client.elvMoveModes = {}
        -- Its unit frames, on Forever: the aura bars' filter groups of the player, of which only the first
        -- is on, the aura filters by name, and client.elvUpdated, how often the player's frame was set up
        -- again. client.elvProfile: the name of ElvUI's profile.
        client.elvUpdated, client.elvProfile = 0, "DPS"
        local lists = {}
        for index = 1, 8 do
            lists["group" .. index] = { enable = index == 1, useBlocklist = false, blockList = "Blacklist" }
        end
        local unitFrames = {
            CreateAndUpdateUF = function(_, unit)
                assert(unit == "player" and not client.inCombat)
                client.elvUpdated = client.elvUpdated + 1
            end,
        }
        ElvUI = {
            {
                filterMax = not opts.era and 8 or nil,
                global = {
                    unitframe = { aurafilters = { Blacklist = { type = "Blacklist", spells = {} } } },
                },
                data = {
                    GetCurrentProfile = function()
                        return client.elvProfile
                    end,
                },
                CreatedMovers = client.elvMovers,
                -- Its countdowns: a formatter for each cooldown it was told of, by the group of settings.
                -- opts.elvuiNoCooldowns: switched off, and then it keeps none.
                RegisteredCooldowns = {},
                RegisterCooldown = function(self, cooldown, which)
                    if opts.elvuiNoCooldowns then return end
                    self.RegisteredCooldowns[cooldown] = { formatters = { text = { which = which } } }
                end,
                CreateMover = function(_, parent, name, text, _, _, postdrag)
                    local mover = CreateFrame("Frame")
                    mover:Hide()
                    client.elvMovers[name] = { parent = parent, text = text, postdrag = postdrag, mover = mover }
                end,
                SetMoverPoints = function() end,
                EnableMover = function() end,
                ToggleMovers = function(_, show, which)
                    for name, holder in pairs(client.elvMovers) do
                        holder.mover:SetShown(show and (which == "all" or which == name))
                    end
                end,
                ToggleMoveMode = function(self, which)
                    table.insert(client.elvMoveModes, which or "")
                    self.ConfigurationMode = which ~= nil or not self.ConfigurationMode
                    self:ToggleMovers(self.ConfigurationMode, which or "all")
                end,
                db = {
                    unitframe = { units = { player = { aurabar = { friendlyFilter = { filterLists = lists } } } } },
                },
                private = { unitframe = { enable = true }, WT = { skins = { enable = true, shadow = true } } },
                media = {
                    bordercolor = { 0.1, 0.1, 0.1 },
                    rgbvaluecolor = { 0.2, 0.6, 0.9 },
                    backdropfadecolor = { 0.06, 0.07, 0.08, 0.8 },
                },
                Media = { Textures = { PlusButton = "elvui-plus", MinusButton = "elvui-minus" } },
                GetModule = function(_, name)
                    return assert(({ Skins = skins, UnitFrames = unitFrames })[name])
                end,
            },
        }
        if opts.windtools then
            local windSkins = {}
            function windSkins:CreateShadow(frame)
                frame.shadow = newRegion({ wind = true })
                frame.shadow:SetBackdrop({ edgeSize = 5 })
                frame.shadow:SetBackdropBorderColor(0.1, 0.2, 0.3, 0.6)
            end
            WindTools = { { Modules = { Skins = windSkins } } }
        end
    end

    -- EllesmereUI: its fonts, and the borders it drew, by the frame they are on.
    EllesmereUI = nil
    if opts.ellesmere then
        client.ellesmereBorders = {}
        -- What its Unlock Mode moves, by key, and whether it is open.
        client.unlockElements, client.unlocked = {}, false
        EllesmereUI = {
            MakeUnlockElement = function(element)
                return element
            end,
            RegisterUnlockElements = function(_, elements)
                for _, element in ipairs(elements) do
                    client.unlockElements[element.key] = element
                end
            end,
            RegisterUnlockModeListener = function() end,
            IsUnlockModeActive = function()
                return client.unlocked
            end,
            ToggleUnlockMode = function()
                client.unlocked = not client.unlocked
            end,
            GetFontPath = function()
                return "EllesmereFont"
            end,
            GetFontOutlineFlag = function()
                return "OUTLINE"
            end,
            GetFontUseShadow = function()
                return true
            end,
            PrimeFontShadow = function(text, shadow)
                text.ellesmereShadow = shadow
            end,
            MakeBorder = function(parent, r, g, b, a)
                local border = { color = { r, g, b, a } }
                function border:SetColor(...)
                    self.color = { ... }
                end
                client.ellesmereBorders[parent] = border
                return border
            end,
        }
    end

    -- The libraries keep themselves in globals; a fresh client starts without any.
    LibStub, ChatThrottleLib = nil, nil
    local ns = {}
    for _, file in ipairs(toc.files) do
        -- What drives Blizzard frames this client has not gets a stand-in (tests/fakes.lua).
        local fake = file:gsub("^%./", ""):match("^Libs/([^/]+)/")
        fake = FAKE_LIBS[fake or ""]
        -- opts.without: the folder of a module that is not there at all.
        if file:gsub("^%./", ""):match("^Modules/([^/]+)/") == opts.without and opts.without then
            fake = nil
        elseif not fake then
            Chunk(file, opts.dev == true)(addonName, ns)
        elseif not LibStub:GetLibrary(fake.name, true) then
            fake.make(client, LibStub:NewLibrary(fake.name, 1))
        end
    end
    if opts.inspector then FakeInspector(client, LibStub:NewLibrary("LibClassicInspector", 1)) end
    -- client.Addon: the addon object, which is also the namespace the client hands its files.
    client.Addon = ns

    ---Delivers an event to every frame registered for it.
    function client:fire(event, ...)
        for _, frame in ipairs(self.frames) do
            local wanted = frame.events[event]
            if type(wanted) == "table" then wanted = wanted[(...)] end
            if wanted and frame.scripts.OnEvent then frame.scripts.OnEvent(frame, event, ...) end
        end
        return self
    end

    ---Moves the clock on and runs the timers that came due, in steps of a tenth of a second, so a
    ---timer set by another one runs too.
    function client:advance(seconds)
        local till = self.time + seconds
        while self.time < till - 0.001 do
            self.time = math.min(till, self.time + 0.1)
            local due = {}
            for i = #self.timers, 1, -1 do
                local timer = self.timers[i]
                if timer.cancelled then
                    table.remove(self.timers, i)
                elseif timer.at <= self.time + 0.001 then
                    table.insert(due, 1, timer)
                    if timer.every then
                        timer.at = timer.at + timer.every
                    else
                        table.remove(self.timers, i)
                    end
                end
            end
            for _, timer in ipairs(due) do
                timer.callback()
            end
            -- ChatThrottleLib sends what it held back as frames go by.
            local throttle = ChatThrottleLib.Frame
            if throttle.shown then throttle.scripts.OnUpdate(throttle, 0.1) end
        end
        return self
    end

    ---The next frame drawn: every shown frame's OnUpdate runs.
    function client:nextFrame()
        for _, frame in ipairs(self.frames) do
            local onUpdate = frame.scripts.OnUpdate
            if frame.shown and onUpdate then onUpdate(frame, 0.016) end
        end
        return self
    end

    ---What the client does at login: ADDON_LOADED, PLAYER_LOGIN, then the loading screen ends.
    ---@param isReload boolean? a /reload, not a login
    function client:login(isReload)
        self:fire("ADDON_LOADED", "SomeOtherAddon")
        self:fire("ADDON_LOADED", addonName)
        self.loggedIn = true
        if ns.db and opts.barLook ~= false then ns.db.profile.barLook = opts.barLook or "complete" end
        self:fire("PLAYER_LOGIN")
        self:fire("PLAYER_ENTERING_WORLD", not isReload, isReload or false)
        return self:advance(1)
    end

    function client:logout()
        return self:fire("PLAYER_LOGOUT")
    end

    ---Sets the group: the members after the player, as party units, or with `raid` as raid units
    ---(raid1 is the player). A member: { name, surname?, class, level?, subgroup?, leader?,
    ---assistant?, offline?, dead?, away?, far?, buffs?, hidden? }.
    ---@param members table[]
    ---@param raid boolean?
    function client:group(members, raid)
        local player = self.units.player
        self.units = { player = player }
        self.raid = raid or false
        if raid then self.units.raid1 = player end
        for i, member in ipairs(members) do
            member.level = member.level or 60
            self.units[raid and ("raid" .. (i + 1)) or ("party" .. i)] = member
        end
        for frame in pairs(self.watched) do
            frame.shown = UnitExists(frame:GetAttribute("unit"))
        end
        self:fire("GROUP_ROSTER_UPDATE")
        return self:advance(1)
    end

    ---Puts a buff on a unit, for `seconds` (nil: without end), or takes it off.
    function client:buff(token, spellID, seconds)
        local unit = self.units[token]
        unit.buffs = unit.buffs or {}
        unit.buffs[spellID] = seconds and (seconds == 0 and 0 or self.time + seconds) or nil
        self:fire("UNIT_AURA", token)
        return self:advance(0.5)
    end

    ---The player targets somebody outside the group, or nobody.
    ---@param member table?
    function client:target(member)
        if member then member.level = member.level or 60 end
        self.units.target = member
        self:fire("PLAYER_TARGET_CHANGED")
        return self:advance(0.5)
    end

    ---An addon message arrives from a group member.
    function client:receive(sender, text, channel, prefix)
        self:fire("CHAT_MSG_ADDON", prefix or "PLPWR", text, channel or "PARTY", sender)
        return self:advance(0.5)
    end

    ---The texts of PallyPower's messages sent since the last call, in order.
    ---@return string[]
    function client:takeSent()
        self:advance(4)
        local out = {}
        for _, sent in ipairs(self.sent) do
            if sent[1] == "PLPWR" then out[#out + 1] = sent[2] end
        end
        wipe(self.sent)
        return out
    end

    ---Combat begins or ends. The client says it begins just before it locks the secure frames.
    function client:combat(on)
        if on then self:fire("PLAYER_REGEN_DISABLED") end
        self.inCombat = on
        if not on then self:fire("PLAYER_REGEN_ENABLED") end
        return self:advance(0.5)
    end

    ---Presses a key that clicks a button by an override.
    function client:press(key)
        local override = assert(self.overrides[key], key .. " clicks nothing")
        local button = _G[override.name]
        if button.scripts.PreClick then button.scripts.PreClick(button, override.click, true) end
        button.scripts.PostClick(button, override.click, true)
        return self
    end

    ---Runs a frame's script, as the client does on a click, a drag and so on.
    function client:run(frame, script, ...)
        local hooks = frame.hooks[script]
        assert(frame.scripts[script] or hooks, "no " .. script)
        if frame.scripts[script] then frame.scripts[script](frame, ...) end
        for _, hook in ipairs(hooks or {}) do
            hook(frame, ...)
        end
        return self:advance(0.5)
    end

    ---Puts the mouse on a frame: its scripts run, the game's own secure ones too.
    function client:hover(frame)
        return self:run(frame, "OnEnter")
    end

    ---Picks the entry of the open menu with this text, with or without an icon before it.
    function client:pick(text, child)
        for _, entry in ipairs(self.menu) do
            if entry.text:gsub("^|T.-|t ", "") == text then
                for _, sub in ipairs(child and entry or {}) do
                    if sub.text == child then entry = sub end
                end
                assert(not child or entry.text == child, "no entry " .. tostring(child))
                entry.callback()
                return self:advance(0.5)
            end
        end
        error("no menu entry " .. text)
    end

    ---Runs a line of the addon's slash command the way the chat box does; `command` picks another
    ---of its commands (the alias), the addon's own name by default.
    function client:slash(message, command)
        SlashCmdList["ACECONSOLE_" .. (command or addonName):upper()](message)
        return self:advance(0.5)
    end

    function client:printedContains(text)
        for _, line in ipairs(self.printed) do
            if line:find(text, 1, true) then return true end
        end
        return false
    end

    return client
end

function Saved()
    return _G[TOC_SAVED]
end
