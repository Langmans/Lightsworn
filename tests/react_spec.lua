-- The Combat Tracker reacts to the fight: a wilder light over a bar, in slots of its own, that hang in a frame
-- whose alpha the addon sets by what happens. The buttons of the game's slots are closed to addons in combat.

local JUDGEMENT, UNSEALED, VENGEANCE, RECKONING = 20271, 1310735, 20049, 20177
local HOLY_SHIELD, FAVOR, DIVINE_SHIELD = 20925, 20216, 642
local MAIN = 0

local function login(opts)
    opts = opts or {}
    opts.known = opts.known or { JUDGEMENT }
    opts.saved = opts.saved or { namespaces = { CombatTracker = { profiles = { Default = { motion = "alive" } } } } }
    local client = NewClient(opts)
    local module = client.Addon:GetModule("CombatTracker")
    local places = module.defaults.char.places
    places.vengeance, places.judgement = "auto", "auto"
    client:login()
    return client, module
end

local function page()
    return LibStub("AceConfigRegistry-3.0"):GetOptionsTable("Lightsworn", "dialog", "test-1").args.modules.args.CombatTracker.args
end

local function lookBox()
    return page().lookTab.args.lookBox.args
end

local function motionBox()
    return page().moveTab.args.motionBox.args
end

local function set(client, option, value)
    (lookBox()[option] or motionBox()[option]).set({ option }, value)
    client:advance(1)
end

---How wild a kind of bar is now, from 0 to 1, as the game shows it: the animation sinks from there to nothing.
local function energy(client, module, name)
    local surge = module.build.surges[name]
    local sink = surge.sink
    local playedAt = surge.group.playedAt
    if not playedAt then return 0 end
    return math.max(0, sink.fromAlpha * (1 - (client.time - playedAt) / sink.duration))
end

---Which slots hang in the frame of a kind: "unit slot", sorted.
local function slotsOf(client, module, name)
    local found = {}
    for _, container in ipairs(client.containers) do
        if container.on and container.parent == module.build.surges[name].frame then
            for key in pairs(container.slots) do
                found[#found + 1] = container.unit .. " " .. key
            end
        end
    end
    table.sort(found)
    return found
end

---Whether anything listens to the hits.
local function listens(client)
    for _, frame in ipairs(client.frames) do
        if frame.events.UNIT_COMBAT then return true end
    end
    return false
end

describe("a bar that is alive reacts", function()
    it("with a light in slots of its own, in a frame that is unseen until something happens", function()
        local client, module = login({ traits = { UNSEALED, VENGEANCE } })
        assert.are.same({
            "player echo:righteousness",
            "player seal:righteousness",
        }, slotsOf(client, module, "lightning"))
        assert.are.same({
            "player echo:justice",
            "player echo:wisdom",
            "player seal:crusader",
            "player seal:justice",
            "player seal:wisdom",
            "target judgement:crusader",
            "target judgement:justice",
            "target judgement:wisdom",
        }, slotsOf(client, module, "swing"))
        assert.are.same({ "player vengeance:vengeance" }, slotsOf(client, module, "crit"))
        assert.is_nil(module.build.surges.block, "no bar here reacts to a block")
        for name, surge in pairs(module.build.surges) do
            assert.are.equal(0, surge.frame.alpha, name)
            assert.are.equal(module.build, surge.frame.parent)
        end
        assert.are.same({}, client.errors)
    end)

    it("that moves faster, shows without a rhythm and runs out with the bar", function()
        local client, module = login()
        local groups = {}
        for _, container in ipairs(client.containers) do
            if container.on then
                local slot = container.slots["seal:righteousness"]
                if slot then groups[container.parent == module.build and "calm" or "wild"] = slot end
            end
        end
        local function light(slot)
            for _, group in ipairs(slot.groups) do
                local first = group.animations[1]
                if group.looping and first.type == "Rotation" and first.target.texture:find("lightning") then
                    return first
                end
            end
        end
        assert.is_true(light(groups.wild).duration < light(groups.calm).duration)
        assert.are.equal(1, #groups.wild.groups, "only the flow")
        assert.is_true(#light(groups.wild).target.masks <= 3, "the game takes no more")
        assert.is_table(groups.wild.given.SetDurationBar)
        assert.is_nil(groups.wild.given.SetIcon)
        assert.are.same({}, client.errors)
    end)

    it("to your swings: fast ones build up, and it sinks back by itself", function()
        local client, module = login()
        client:combat(true):fire("PLAYER_SWING", 3.4, MAIN)
        local first = energy(client, module, "swing")
        assert.is_true(first > 0.3 and first < 1)
        client:advance(1)
        assert.is_true(energy(client, module, "swing") < first)
        for _ = 1, 6 do
            client:fire("PLAYER_SWING", 1, MAIN):advance(1)
        end
        client:fire("PLAYER_SWING", 1, MAIN)
        assert.are.equal(1, energy(client, module, "swing"), "never more than all of it")
        client:advance(10)
        assert.are.equal(0, energy(client, module, "swing"))
        assert.are.same({}, client.errors)
    end)

    it("each to what suits it", function()
        local client, module =
            login({ known = { JUDGEMENT, HOLY_SHIELD, DIVINE_SHIELD }, traits = { VENGEANCE, RECKONING, FAVOR } })
        module:SetPlace("defensive", module.places.center)
        module:SetPlace("divineFavor", module.places.center)
        module:SetPlace("vengeance", module.places.rightInner)
        client:advance(1):combat(true)
        local CASES = {
            { { "UNIT_COMBAT", "player", "WOUND", "", 50, 1 }, { "struck" } },
            { { "UNIT_COMBAT", "player", "WOUND", "BLOCK_REDUCED", 50, 1 }, { "struck", "block" } },
            { { "UNIT_COMBAT", "player", "BLOCK", "", 0, 1 }, { "block" } },
            { { "UNIT_COMBAT", "player", "WOUND", "ABSORB", 0, 1 }, { "struck", "bounce" } },
            { { "UNIT_COMBAT", "player", "IMMUNE", "", 0, 1 }, { "bounce" } },
            { { "UNIT_COMBAT", "player", "DODGE", "", 0, 1 }, {} },
            { { "UNIT_COMBAT", "player", "HEAL", "", 50, 2 }, { "light" } },
            { { "UNIT_COMBAT", "player", "HEAL", "CRITICAL", 50, 2 }, { "light", "heal" } },
            { { "UNIT_COMBAT", "target", "HEAL", "CRITICAL", 50, 2 }, { "heal" } },
            { { "UNIT_COMBAT", "target", "WOUND", "CRITICAL", 50, 1 }, { "crit", "command", "reckoning" } },
            { { "UNIT_COMBAT", "target", "WOUND", "", 50, 2 }, { "command" } },
            { { "UNIT_COMBAT", "target", "WOUND", "", 50, 1 }, {} },
            { { "UNIT_COMBAT", "target", "WOUND", "", 50, SECRET }, {} },
            { { "UNIT_COMBAT", "target", "WOUND", "CRITICAL", SECRET, SECRET }, { "crit", "command", "reckoning" } },
            { { "UNIT_COMBAT", "player", SECRET, SECRET, SECRET, SECRET }, {} },
            { { "UNIT_COMBAT", "player", "WOUND", SECRET, SECRET, SECRET }, { "struck" } },
            { { "UNIT_COMBAT", "nameplate3", "WOUND", "CRITICAL", 50, 1 }, {} },
            { { "UNIT_SPELLCAST_START", "player", "Cast-1", 635 }, { "heal" } },
            { { "PLAYER_SWING", 3.4, MAIN }, { "lightning", "swing", "light", "command", "reckoning" } },
        }
        for index, case in ipairs(CASES) do
            client:advance(20):fire(unpack(case[1]))
            local wild, expected = {}, {}
            for name in pairs(module.build.surges) do
                if energy(client, module, name) > 0 then wild[name] = true end
            end
            for _, name in ipairs(case[2]) do
                expected[name] = true
            end
            assert.are.same(expected, wild, "case " .. index)
        end
        assert.are.same({}, client.errors)
    end)

    it("in a group to a hit on the target only when it can be yours: right after your swing or spell", function()
        local client, module = login({ traits = { VENGEANCE } })
        client:group({ { name = "Mage", class = "MAGE" } })
        client:combat(true):advance(20)
        client:fire("UNIT_COMBAT", "target", "WOUND", "CRITICAL", 50, 1)
        assert.are.equal(0, energy(client, module, "crit"), "someone else's")
        client:fire("PLAYER_SWING", 3.4, MAIN):advance(0.5)
        client:fire("UNIT_COMBAT", "target", "WOUND", "CRITICAL", 50, 1)
        assert.is_true(energy(client, module, "crit") > 0)
        client:advance(20):fire("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-1", JUDGEMENT)
        client:fire("UNIT_COMBAT", "target", "WOUND", "CRITICAL", 50, 1)
        assert.is_true(energy(client, module, "crit") > 0)
        assert.are.same({}, client.errors)
    end)

    it("takes hits that come at once as one", function()
        local client, module = login({ traits = { VENGEANCE } })
        client:combat(true):fire("UNIT_COMBAT", "target", "WOUND", "CRITICAL", 50, 1)
        local once, started = energy(client, module, "crit"), client.animated
        client:fire("UNIT_COMBAT", "target", "WOUND", "CRITICAL", 50, 1)
        assert.are.equal(once, energy(client, module, "crit"))
        assert.are.equal(started, client.animated)
    end)

    it("only when alive and switched on; else nothing is made and nobody listens", function()
        local client, module = login()
        assert.is_true(motionBox().react.get({ "react" }))
        assert.is_false(motionBox().react.hidden())
        assert.is_true(listens(client))
        set(client, "react", false)
        assert.are.same({}, module.build.surges)
        assert.is_false(listens(client))
        client:fire("PLAYER_SWING", 3.4, MAIN)
        set(client, "react", true)
        assert.is_true(listens(client))
        set(client, "motion", "flow")
        assert.are.same({}, module.build.surges)
        assert.is_true(motionBox().react.hidden())
        set(client, "motion", "alive")
        assert.is_true(listens(client))
        module:Disable()
        assert.is_false(listens(client))
        assert.are.same({}, client.errors)
    end)

    it("not on an arc that runs out along the circle, whose texture stays still", function()
        local client, module = login()
        set(client, "style", "round")
        assert.are.same({}, module.build.surges)
        assert.is_false(listens(client))
        assert.are.same({}, client.errors)
    end)

    it("in the preview to a fight that is played for you, as long as that is up", function()
        local client, module = login({ traits = { VENGEANCE, HOLY_SHIELD } })
        module:SetPreview(true)
        local sample = module.sample
        local wildest = {}
        for _ = 1, 100 do
            client:advance(0.1)
            for kind, surge in pairs(sample.surges) do
                wildest[kind] = math.max(wildest[kind] or 0, surge.energy)
            end
        end
        for _, kind in ipairs({ "lightning", "crit", "block" }) do
            assert.is_true((wildest[kind] or 0) > 0.3, kind)
        end
        assert.are.equal(0, module.build.surges.lightning.energy)
        module:SetPreview(false)
        local last = sample.surges.lightning.at
        client:advance(10)
        assert.are.equal(last, sample.surges.lightning.at)
        assert.are.same({}, client.errors)
    end)

    it("on the next target too", function()
        local client, module = login()
        local function updates()
            local count = 0
            for _, container in ipairs(client.containers) do
                if container.on and container.unit == "target" and container.parent ~= module.build then
                    count = count + container.updates
                end
            end
            return count
        end
        local before = updates()
        client:fire("PLAYER_TARGET_CHANGED")
        assert.is_true(updates() > before)
    end)
end)
