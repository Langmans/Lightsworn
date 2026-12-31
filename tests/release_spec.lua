-- The copies of a seal that Unsealed Wrath keeps go off at the first swing that lands with another seal. The game
-- hides the Echo then at once, so a copy of its bar bursts in its place, with a sound if you want one.

local UNSEALED, JUDGEMENT = 1310735, 20271
local RIGHTEOUSNESS, COMMAND, CRUSADER = 20154, 20375, 21082
local MAIN = 0
local PHYSICAL, HOLY = 1, 2 -- schools
local BELL = "Interface\\AddOns\\Tester\\bell.ogg"

---Each time the client starts, everything the tracker keeps in mind is new.
local function login(traits, members)
    local client = NewClient({ known = { JUDGEMENT }, traits = traits or { UNSEALED } })
    local module = client.Addon:GetModule("CombatTracker")
    LibStub("LibSharedMedia-3.0"):Register("sound", "Bell", BELL)
    client:login()
    client.Addon:SetModuleOn("SpellSounds", false) -- it listens too
    client:group(members or {})
    client.units.target = { name = "Wolf", enemy = true }
    client:advance(1):combat(true)
    return client, module
end

local function args(tab, box)
    local page =
        LibStub("AceConfigRegistry-3.0"):GetOptionsTable("Lightsworn", "dialog", "test-1").args.modules.args.CombatTracker.args
    return box and page[tab].args[box].args or page[tab].args
end

---Sets an option, out of combat.
local function set(client, option, value)
    client:combat(false)
    option.set({ option.key }, value)
    client:advance(1):combat(true)
end

local function burstOption()
    local option = args("moveTab", "appearBox").burst
    option.key = "burst"
    return option
end

local function soundOption()
    local option = args("soundsBox").soundBurst
    option.key = "soundBurst"
    return option
end

local function cast(client, seal)
    client:fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", seal)
end

local function hit(client, school, action)
    client:fire("UNIT_COMBAT", "target", action or "WOUND", "", 50, school)
end

---A swing whose hit lands, as white ones do, half a second later.
local function swing(client, action)
    client:fire("PLAYER_SWING", 3.4, MAIN):advance(0.5)
    hit(client, PHYSICAL, action)
    client:advance(2.9)
end

---The frame that bursts for a seal, when it does so now.
local function bursting(module, seal)
    local burst = module.build.bursts[seal]
    return burst ~= nil and burst.frame.shown
end

---Ends the burst of a seal, as the game does.
local function finish(module, seal)
    module.build.bursts[seal].group.scripts.OnFinished()
end

local function bells(client)
    local count = 0
    for _, played in ipairs(client.played) do
        if played:find(BELL, 1, true) then count = count + 1 end
    end
    return count
end

describe("the Echo that goes off", function()
    it("bursts at the first swing that lands with another seal", function()
        local client, module = login()
        cast(client, RIGHTEOUSNESS)
        swing(client)
        swing(client)
        assert.is_false(bursting(module, "righteousness"))
        cast(client, COMMAND)
        assert.is_false(bursting(module, "righteousness"), "not by the cast")
        swing(client)
        assert.is_true(bursting(module, "righteousness"))
        local burst = module.build.bursts.righteousness
        assert.are.equal(1, burst.bar.value, "whole")
        for _, loop in ipairs(burst.frame.loops) do
            assert.are_not.equal("Rotation", loop.animations[1].type, "it would spin while the frame grows")
        end
        local fade, grow = unpack(burst.group.animations)
        assert.are.same({ 1, 0 }, { fade.fromAlpha, fade.toAlpha })
        assert.is_true(grow.scaleTo[1] > 1)
        assert.are.equal("CENTER", grow.origin[1])
        finish(module, "righteousness")
        assert.is_false(burst.frame.shown)
        swing(client)
        assert.is_false(bursting(module, "righteousness"), "once")
        cast(client, RIGHTEOUSNESS)
        swing(client)
        assert.is_true(bursting(module, "command"))
        assert.are.same({}, client.errors)
    end)

    it("does so at once when a seal's own holy hit comes with the swing", function()
        local client, module = login()
        cast(client, COMMAND)
        swing(client)
        cast(client, RIGHTEOUSNESS)
        client:fire("PLAYER_SWING", 3.4, MAIN)
        hit(client, HOLY)
        assert.is_true(bursting(module, "command"))
        finish(module, "command")
        client:advance(0.5)
        hit(client, PHYSICAL)
        assert.is_false(bursting(module, "command"), "that swing was told already")
        assert.are.same({}, client.errors)
    end)

    it("waits for a swing that lands", function()
        local client, module = login()
        cast(client, RIGHTEOUSNESS)
        swing(client)
        cast(client, COMMAND)
        swing(client, "DODGE")
        assert.is_false(bursting(module, "righteousness"))
        client:fire("PLAYER_SWING", 3.4, MAIN):advance(0.8)
        hit(client, HOLY)
        hit(client, 16)
        assert.is_false(bursting(module, "righteousness"), "a spell's")
        hit(client, PHYSICAL)
        assert.is_true(bursting(module, "righteousness"))
    end)

    it("goes by the seal you swung with, not the one you have when it lands", function()
        local client, module = login()
        cast(client, RIGHTEOUSNESS)
        client:fire("PLAYER_SWING", 3.4, MAIN):advance(0.3)
        cast(client, COMMAND)
        client:advance(0.2)
        hit(client, PHYSICAL)
        assert.is_false(bursting(module, "righteousness"))
        client:advance(2)
        swing(client)
        assert.is_true(bursting(module, "righteousness"))
    end)

    it("does nothing without copies: none made, too old, no other seal, or a seal that leaves none", function()
        local client, module = login()
        local function quiet(why)
            assert.are.same({}, module.build.bursts, why)
        end
        swing(client)
        cast(client, RIGHTEOUSNESS)
        cast(client, COMMAND)
        swing(client)
        quiet("no swing with the first")
        client:advance(16)
        cast(client, RIGHTEOUSNESS)
        swing(client)
        quiet("too old")
        client.Addon:SendMessage(client.Addon.messages.sealLost, "righteousness")
        swing(client)
        quiet("your seal is gone")
        client:advance(16)
        cast(client, CRUSADER)
        swing(client)
        cast(client, COMMAND)
        swing(client)
        quiet("the Crusader leaves none")
        client:advance(31)
        swing(client)
        cast(client, RIGHTEOUSNESS)
        swing(client)
        quiet("the seal had run out")
        assert.are.same({}, client.errors)
    end)

    it("does nothing without Unsealed Wrath, or without a place for the Echo", function()
        local client, module = login({})
        module:SetPlace("echo", module.places.rightOuter)
        client:advance(1)
        cast(client, RIGHTEOUSNESS)
        swing(client)
        cast(client, COMMAND)
        swing(client)
        assert.are.same({}, module.build.bursts)
        client, module = login()
        client:combat(false)
        module:SetPlace("echo", "never")
        client:advance(1):combat(true)
        cast(client, RIGHTEOUSNESS)
        swing(client)
        cast(client, COMMAND)
        swing(client)
        assert.are.same({}, module.build.bursts)
    end)

    it("takes no notice of somebody else's hits in a group", function()
        local client, module = login(nil, { { name = "Mage", class = "MAGE" } })
        cast(client, RIGHTEOUSNESS)
        swing(client)
        cast(client, COMMAND)
        client:advance(3):fire("PLAYER_SWING", 3.4, MAIN):advance(0.1)
        hit(client, PHYSICAL)
        assert.is_false(bursting(module, "righteousness"))
        client:advance(0.4)
        hit(client, PHYSICAL)
        assert.is_true(bursting(module, "righteousness"))
    end)

    it("has a sound when you pick one, and each works without the other", function()
        local client, module = login()
        assert.is_true(burstOption().get({ "burst" }))
        assert.are.equal("none", soundOption().get({ "soundBurst" }))
        set(client, soundOption(), "Bell")
        assert.are.equal(1, bells(client), "to hear what you pick")
        cast(client, RIGHTEOUSNESS)
        swing(client)
        cast(client, COMMAND)
        swing(client)
        assert.are.equal(2, bells(client))
        assert.is_true(bursting(module, "righteousness"))
        finish(module, "righteousness")
        set(client, burstOption(), false)
        client:advance(20)
        cast(client, RIGHTEOUSNESS)
        swing(client)
        cast(client, COMMAND)
        swing(client)
        assert.are.equal(3, bells(client))
        assert.is_false(bursting(module, "righteousness"))
        set(client, soundOption(), "none")
        client:advance(20)
        cast(client, RIGHTEOUSNESS)
        swing(client)
        cast(client, COMMAND)
        swing(client)
        assert.are.equal(3, bells(client))
        for _, frame in ipairs(client.frames) do
            assert.is_nil(frame.events.UNIT_COMBAT, "nothing left to listen for")
        end
        assert.are.same({}, client.errors)
    end)

    it("shows in every look, and in the preview without a sound", function()
        local client, module = login()
        set(client, soundOption(), "Bell")
        client:combat(false)
        for _, look in ipairs(module.LOOK_ORDER) do
            module.db.profile.look = look
            module:SetPreview(true)
            client:advance(20)
            assert.is_true(bursting({ build = module.sample }, "righteousness"), look)
            module:SetPreview(false)
            client:advance(1)
        end
        assert.are.equal(1, bells(client), "only when it was picked")
        module:SetPreview(true)
        burstOption().set({ "burst" }, false)
        client:advance(1)
        finish({ build = module.sample }, "righteousness")
        client:advance(20)
        assert.is_false(bursting({ build = module.sample }, "righteousness"))
        assert.are.same({}, client.errors)
    end)

    it("has its options only while the Echo shows", function()
        local client, module = login()
        assert.is_false(burstOption().hidden())
        assert.is_false(soundOption().hidden())
        client:combat(false)
        module:SetPlace("echo", "never")
        client:advance(1)
        assert.is_true(burstOption().hidden())
        assert.is_true(soundOption().hidden())
    end)
end)
