-- The reminders (Core/Remind.lua): a toast, through the real LibCheers, for an aura, Righteous Fury or
-- blessings of yours that are needed.

local ME = "Aldo Dawn"
local FURY, DEVOTION, MIGHT, KINGS = 25780, 465, 19740, 20217

describe("a reminder", function()
    local client, Addon, engine

    local function start(opts)
        opts = opts or {}
        opts.known = { MIGHT, KINGS, DEVOTION, FURY }
        client = NewClient(opts):login()
        Addon = client.Addon
        engine = LibStub("LibCheers-1.0").engine
        Addon.db.profile.soloAssign = false
        client:slash("bar always")
        client:advance(0.5)
    end
    ---The toast that is up and not fading.
    local function up()
        local entry = engine.current
        return entry and not engine.fadeStart and entry.info or nil
    end
    ---Lets the toast's clock run until it is gone.
    local function finish()
        while engine.current do
            engine.driver.scripts.OnUpdate(engine.driver, 1)
        end
    end
    local function aura()
        Addon:SetAura(ME, "devotion")
        client:advance(0.5)
    end
    local function bless(members, raid)
        client:group(members, raid)
        Addon:SetBlessing(ME, "WARRIOR", "might")
        client:advance(0.5)
    end
    local function warrior(name, fields)
        local member = { name = name, surname = "Far", class = "WARRIOR" }
        for key, value in pairs(fields or {}) do
            member[key] = value
        end
        return member
    end

    it("says your aura is off, until it is on", function()
        start()
        assert.is_nil(up())
        aura()
        assert.are.equal("Devotion Aura is off", up().title)
        assert.are.equal("Click its square on the bar.", up().hint)
        client:buff("player", DEVOTION, 0)
        assert.is_nil(up())
        assert.are.same({}, client.errors)
    end)

    it("has the shadow the player has on in ElvUI", function()
        start({ elvui = true, windtools = true })
        aura()
        assert.is_true(up().title ~= nil and _G.LibCheersElvUI.shadow.wind)
        assert.are.same({}, client.errors)
    end)

    it("names the key, when there is one", function()
        start()
        client.bindings["CLICK LightswornBless:LeftButton"] = "SHIFT-B"
        aura()
        assert.are.equal("Press SHIFT-B.", up().hint)
    end)

    it("says Righteous Fury is off, and when it runs out", function()
        start()
        client:respec("TANK")
        assert.are.equal("Righteous Fury is off", up().title)
        client:buff("player", FURY, 400)
        assert.is_nil(up())
        finish()
        client:advance(105)
        assert.are.equal("Righteous Fury runs out: 4m", up().title)
    end)

    it("names who needs a blessing of yours", function()
        start()
        bless({ warrior("Ana"), warrior("Bob") })
        assert.are.equal("Blessings needed", up().title)
        assert.are.equal("Ana, Bob", up().text)
        client:buff("party1", MIGHT, 600):buff("party2", MIGHT, 600)
        assert.is_nil(up())
        finish()
        client:advance(545)
        assert.are.equal("Ana, Bob", up().text)
    end)

    it("comes as many seconds before a blessing runs out as the options say", function()
        start()
        Addon.db.profile.blessLow = 20
        bless({ warrior("Ana") })
        client:buff("party1", MIGHT, 300)
        finish()
        client:advance(270)
        assert.is_nil(up())
        client:advance(15)
        assert.are.equal("Ana", up().text)
    end)

    it("names five of them at most", function()
        start()
        local members = {}
        for index = 1, 7 do
            members[index] = warrior("W" .. index)
        end
        bless(members, true)
        assert.are.equal("W1, W2, W3, W4, W5, +2", up().text)
    end)

    it("leaves out who can't be blessed now", function()
        start()
        bless({
            warrior("Ana", { offline = true }),
            warrior("Bob", { dead = true }),
            warrior("Cid", { away = true }),
            warrior("Dan", { buffs = { [MIGHT] = 0 } }),
        })
        assert.is_nil(up())
    end)

    it("comes once: again after five minutes, or one when it was solved", function()
        start()
        aura()
        finish()
        client:advance(290)
        assert.is_nil(up())
        client:advance(15)
        assert.is_table(up())
        client:buff("player", DEVOTION, 0)
        finish()
        client:buff("player", DEVOTION):advance(10)
        assert.is_nil(up())
        client:advance(55)
        assert.is_table(up())
    end)

    it("comes again at a ready check and when you are alive again", function()
        start()
        aura()
        for _, event in ipairs({ "READY_CHECK", "PLAYER_ALIVE", "PLAYER_UNGHOST" }) do
            finish()
            client:fire(event):advance(0.5)
            assert.is_table(up(), event)
        end
    end)

    it("stays away in combat, dead, in a town, on a mount or a flight, but not while the bar is hidden", function()
        start()
        aura()
        local function away(what)
            client:fire("READY_CHECK"):advance(5)
            assert.is_nil(up(), what)
            finish()
        end
        for _, where in ipairs({ "inCombat", "resting", "mounted", "onTaxi" }) do
            client[where] = true
            away(where)
            client[where] = false
        end
        client.units.player.dead = true
        away("dead")
        client.units.player.dead = nil
        for _, mode in ipairs({ "never", "group" }) do
            client:slash("bar " .. mode)
            client:fire("READY_CHECK"):advance(5)
            assert.is_table(up(), mode)
            finish()
        end
    end)

    it("can be switched off, each on its own", function()
        start()
        aura()
        assert.is_table(up())
        Addon.db.profile.remindAura = false
        Addon:ApplySettings()
        assert.is_nil(up())
        finish()
        client:respec("TANK")
        assert.are.equal("Righteous Fury is off", up().title)
        Addon.db.profile.remindFury = false
        Addon:ApplySettings()
        finish()
        bless({ warrior("Ana") })
        assert.are.equal("Blessings needed", up().title)
        Addon.db.profile.remindBless = false
        Addon:ApplySettings()
        assert.is_nil(up())
    end)

    it("stays away with all toasts switched off, whatever the other switches say", function()
        start()
        aura()
        assert.is_table(up())
        Addon.db.profile.remindOn = false
        Addon:ApplySettings()
        assert.is_nil(up())
        finish()
        client:group({ { name = "Bo", surname = "Lee", class = "PALADIN", role = "TANK" } })
        client:fire("READY_CHECK"):advance(5)
        assert.is_nil(up(), "for the group")
        Addon.db.profile.remindOn = true
        client:fire("READY_CHECK"):advance(0.5)
        assert.is_table(up())
        assert.are.same({}, client.errors)
    end)

    describe("has options:", function()
        ---An option of the reminders' box, and AceConfig's info for it.
        local function option(key)
            local args = Addon.GetOptionsTable().args.remind.args
            return args[key], { key }
        end

        it("the switches, on at first", function()
            start()
            for _, key in ipairs({ "remindAura", "remindFury", "remindBless" }) do
                local node, info = option(key)
                assert.is_true(node.get(info), key)
            end
            assert.is_true(option("remindSalvation").hidden(), "no Salvation on Forever")
            start({ era = true })
            assert.is_false(option("remindSalvation").hidden())
        end)

        it("one switch for all, which greys out what is about toasts alone", function()
            start()
            local all, info = option("remindOn")
            assert.is_true(all.get(info))
            assert.is_false(option("remindBless").disabled())
            all.set(info, false)
            for _, key in ipairs({ "remindAura", "remindBless", "remindTanks", "look", "test", "place" }) do
                assert.is_true(option(key).disabled(), key)
            end
            for _, key in ipairs({ "remindOn", "blessLow", "pullMinutes" }) do
                assert.is_nil(option(key).disabled, key)
            end
        end)

        it("the look, which starts as the best there is", function()
            start()
            local node = option("look")
            assert.are.equal("", node.get())
            local names = LibStub("LibCheers-1.0"):SkinNames()
            assert.are.equal("Automatic (" .. names.card .. ")", node.values()[""])
            assert.are.equal(names.splash, node.values().splash)
            node.set(nil, "raidwarning")
            assert.are.equal("raidwarning", Addon.db.profile.toast.skin)
            assert.are.equal("raidwarning", node.get())
            node.set(nil, "")
            assert.is_nil(Addon.db.profile.toast.skin)
        end)

        it("a look's own options, LibSink's output", function()
            start()
            assert.is_nil((option("lookOptions")))
            local sink = LibStub:NewLibrary("LibSink-2.0", 1)
            function sink:Embed(target)
                target.GetSinkAce3OptionsDataTable = function()
                    return { type = "group", name = "Output", args = {} }
                end
                return target
            end
            function sink.SetSinkStorage() end
            option("look").set(nil, "libsink")
            local node = option("lookOptions")
            assert.are.same({ "Output", true }, { node.name, node.inline })
        end)

        it("an example to look at and drag, also in a town, and its own place again", function()
            start()
            client.resting = true
            option("test").func()
            assert.are.equal("Devotion Aura is off", up().title)
            client:advance(5)
            assert.is_table(up())
            option("test").func()
            assert.is_table(up())
            Addon.db.profile.toast.pos = { "CENTER", "CENTER", 1, 2 }
            option("place").func()
            assert.is_nil(Addon.db.profile.toast.pos)
        end)
    end)
end)
