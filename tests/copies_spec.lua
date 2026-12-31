-- The sounds of the copies Unsealed Wrath keeps of your seal (Modules/EchoWatch.lua, Modules/SpellSounds): one beat
-- for the first, two for the second, and at the third that it is time to change seals.

local UNSEALED, JUDGEMENT = 1310735, 20271
local RIGHTEOUSNESS, COMMAND, FURY, CRUSADER = 20154, 20375, 1311649, 21082
local ECHO_OF_COMMAND = 1311703
local MAIN = 0
local PHYSICAL = 1 -- a school

local function options()
    local all = LibStub("AceConfigRegistry-3.0"):GetOptionsTable("Lightsworn", "dialog", "test-1")
    return all.args.modules.args.SpellSounds.args.copyBox
end

---Sets one of the options of the copies, out of combat.
local function set(client, key, value)
    client:combat(false)
    options().args[key].set({ "copyBox", key }, value)
    client:advance(1):combat(true)
    client.played = {}
end

local function cast(client, seal)
    client:fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", seal)
end

---In a fight with a seal on; the Combat Tracker is off, as these sounds do without.
local function login(seal, opts)
    opts = opts or {}
    opts.known, opts.traits = opts.known or { JUDGEMENT }, opts.traits or { UNSEALED }
    local client = NewClient(opts)
    client:login()
    client.Addon:SetModuleOn("CombatTracker", false)
    client.units.target = { name = "Wolf", enemy = true }
    client:advance(1)
    cast(client, seal or COMMAND)
    client:advance(4):combat(true)
    client.played = {}
    return client, client.Addon:GetModule("SpellSounds")
end

---A swing whose hit is told half a second later.
local function swing(client, action)
    client:fire("PLAYER_SWING", 3.4, MAIN):advance(0.5)
    client:fire("UNIT_COMBAT", "target", action or "WOUND", "", 50, PHYSICAL):advance(2.9)
end

---The sounds of copies that played, as "command 1".
local function heard(client)
    local found = {}
    for _, file in ipairs(client.played) do
        local seal, count = file:match("(%a+)%-copy%-(%d)%.ogg Master")
        if seal then found[#found + 1] = seal .. " " .. count end
    end
    return found
end

describe("the copies Unsealed Wrath keeps", function()
    it("add up in sounds, and the third is heard once", function()
        local client = login()
        swing(client)
        assert.are.same({ "command 1" }, heard(client))
        swing(client)
        swing(client)
        swing(client)
        assert.are.same({ "command 1", "command 2", "command 3" }, heard(client))
        assert.are.same({}, client.errors)
    end)

    it("start anew with another seal, each with its own sound, Fury too", function()
        local client = login()
        for _ = 1, 3 do
            swing(client)
        end
        cast(client, FURY)
        client.played = {}
        swing(client)
        swing(client)
        assert.are.same({ "fury 1", "fury 2" }, heard(client))
    end)

    it("are counted by swings that land", function()
        local client = login()
        swing(client)
        swing(client, "DODGE")
        swing(client)
        assert.are.same({ "command 1", "command 2" }, heard(client))
    end)

    it("are heard with the swing when your buffs change with it, and that hit counts once", function()
        local client = login()
        client:fire("PLAYER_SWING", 3.4, MAIN):fire("UNIT_AURA", "player"):advance(0.3)
        assert.are.same({ "command 1" }, heard(client))
        client:fire("UNIT_COMBAT", "target", "WOUND", "", 50, PHYSICAL):advance(3)
        client:fire("UNIT_AURA", "player"):advance(0.1):fire("PLAYER_SWING", 3.4, MAIN):advance(0.3)
        assert.are.same({ "command 1", "command 2" }, heard(client), "also a moment before it")
        client:advance(3):fire("UNIT_AURA", "player"):advance(1):fire("PLAYER_SWING", 3.4, MAIN):advance(0.3)
        assert.are.same({ "command 1", "command 2" }, heard(client), "not one that has nothing to do with it")
    end)

    it("are too old after fifteen seconds", function()
        local client = login()
        swing(client)
        client:advance(13)
        swing(client)
        assert.are.same({ "command 1", "command 1" }, heard(client))
    end)

    it("are not heard for a seal that leaves none, without a seal or without the talent", function()
        for name, client in pairs({
            crusader = login(CRUSADER),
            untalented = login(COMMAND, { traits = {} }),
        }) do
            swing(client)
            assert.are.same({}, heard(client), name)
        end
        local client = login()
        client.Addon:SendMessage(client.Addon.messages.sealLost, "command")
        swing(client)
        assert.are.same({}, heard(client))
    end)

    it("begin when you learn the talent", function()
        local client = login(COMMAND, { traits = {} })
        swing(client)
        assert.is_true(options().hidden())
        client.traits = { UNSEALED }
        client:fire("TRAIT_CONFIG_UPDATED", 1):advance(1)
        assert.is_false(options().hidden())
        swing(client)
        assert.are.same({ "command 1" }, heard(client))
    end)

    it("are set right after a fight, when the game shows them again", function()
        local client = login()
        swing(client)
        client.units.player.buffs = { [ECHO_OF_COMMAND] = client.time + 12 }
        client.applications = { [ECHO_OF_COMMAND] = 2 }
        client:combat(false):combat(true)
        client.played = {}
        swing(client)
        assert.are.same({ "command 3" }, heard(client))
        client.units.player.buffs = {}
        client:fire("PLAYER_SWING", 3.4, MAIN):combat(false):combat(true)
        client:fire("UNIT_COMBAT", "target", "WOUND", "", 50, PHYSICAL):advance(3)
        client.played = {}
        swing(client)
        assert.are.same({ "command 1" }, heard(client))
        client.units.player.buffs = { [ECHO_OF_COMMAND] = client.time + 12 }
        client.applications[ECHO_OF_COMMAND] = SECRET
        client:combat(false):combat(true)
        swing(client)
        assert.are.same({ "command 1", "command 2" }, heard(client), "still hidden")
        assert.are.same({}, client.errors)
    end)

    it("can call again with every hit until you change seals", function()
        local client = login()
        assert.is_false(options().args.copyAgain.get({ "copyAgain" }))
        set(client, "copyAgain", true)
        for _ = 1, 5 do
            swing(client)
        end
        assert.are.same({ "command 1", "command 2", "command 3", "command 3", "command 3" }, heard(client))
        cast(client, RIGHTEOUSNESS)
        client.played = {}
        swing(client)
        assert.are.same({ "righteousness 1" }, heard(client))
    end)

    it("can each have another sound, or none", function()
        local client = login()
        assert.are.equal("Unsealed Wrath", options().name)
        for _, key in ipairs({ "copyFirst", "copySecond", "copyThird" }) do
            assert.are.equal("each", options().args[key].get({ key }))
        end
        set(client, "copyFirst", "none")
        set(client, "copySecond", "Lightsworn: Shimmer")
        client:advance(20)
        cast(client, COMMAND)
        client.played = {}
        swing(client)
        assert.are.same({}, client.played)
        swing(client)
        assert.is_truthy(client.played[1]:find("shimmer.ogg", 1, true))
        assert.is_false(options().args.copyAgain.hidden())
        set(client, "copyThird", "none")
        assert.is_true(options().args.copyAgain.hidden())
    end)

    it("are listened for only while something wants to know", function()
        local client, module = login()
        local function listening()
            for _, frame in ipairs(client.frames) do
                if frame.events.UNIT_COMBAT then return true end
            end
            return false
        end
        assert.is_true(listening())
        set(client, "copyFirst", "none")
        set(client, "copySecond", "none")
        set(client, "copyThird", "none")
        assert.is_false(listening())
        set(client, "copyThird", "each")
        assert.is_true(listening())
        module:Disable()
        assert.is_false(listening())
    end)
end)
