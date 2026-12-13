-- What other classes give (Core/Others.lua): who misses Fortitude, Mark of the Wild or Arcane Intellect,
-- under the matrix, and in a toast at a ready check.

local FORTITUDE, PRAYER, WILD, INTELLECT = 1243, 21562, 1126, 1459

describe("what other classes give", function()
    local client, Addon, engine, window

    local function start(members, opts)
        client = NewClient(opts):login()
        Addon = client.Addon
        engine = LibStub("LibCheers-1.0").engine
        Addon.db.profile.others = true
        Addon.db.profile.remindBless = false
        Addon.db.profile.remindAura = false
        client:slash("bar always"):group(members):slash("")
        window = Addon.window
    end
    ---Ana the priest and Wyn the warrior, with you three.
    local function pair(fields)
        local priest = { name = "Ana", surname = "Far", class = "PRIEST" }
        for field, value in pairs(fields or {}) do
            priest[field] = value
        end
        return { priest, { name = "Wyn", surname = "Dee", class = "WARRIOR" } }
    end
    ---The box under the matrix for what one class gives, when it shows.
    local function box(key)
        for _, candidate in ipairs(window.others) do
            if candidate.frame.shown and candidate.key == key then return candidate end
        end
    end
    local function buffAll(spell, seconds)
        for _, token in ipairs({ "player", "party1", "party2" }) do
            client:buff(token, spell, seconds)
        end
    end
    local function finish()
        while engine.current do
            engine.driver.scripts.OnUpdate(engine.driver, 1)
        end
    end
    local function check()
        client:fire("READY_CHECK"):advance(0.5)
        return engine.current and engine.current.info or nil
    end

    it("shows under the matrix how many have it, or when the first runs out", function()
        start(pair())
        local fortitude = box("fortitude")
        assert.are.equal("Fortitude", fortitude.who.text)
        assert.are.equal("0/3", fortitude.count.text)
        assert.are.same(Addon.STATUS_COLORS.missing, fortitude.fill.color)
        client:buff("party1", FORTITUDE, 1800):buff("player", PRAYER, 3600)
        assert.are.equal("2/3", fortitude.count.text)
        assert.are.same(Addon.STATUS_COLORS.some, fortitude.fill.color)
        client:buff("party2", FORTITUDE, 1230)
        assert.are.equal("20m", fortitude.count.text)
        assert.are.same(Addon.STATUS_COLORS.good, fortitude.fill.color)
        assert.are.same({}, client.errors)
    end)

    it("shows only what somebody here gives, and nothing with the option off", function()
        start(pair())
        assert.is_nil(box("wild"))
        assert.is_nil(box("intellect"))
        local height = window.frame.height
        Addon.db.profile.others = false
        Addon:ApplySettings()
        assert.is_nil(box("fortitude"))
        assert.is_true(window.frame.height < height)
        assert.is_false(window.othersLabel.shown)
        start(pair({ offline = true }))
        assert.is_nil(box("fortitude"))
        assert.is_false(NewClient():login().Addon.db.profile.others)
    end)

    it("counts Arcane Intellect only for who has mana", function()
        start(pair({ class = "MAGE" }))
        assert.are.equal("0/2", box("intellect").count.text)
        client:buff("player", INTELLECT, 1800):buff("party1", INTELLECT, 1800)
        assert.are.equal("29m", box("intellect").count.text)
    end)

    it("leaves out the dead, and Era's pets", function()
        start(pair({ class = "DRUID" }), { era = true })
        client.units.partypet1 = { name = "Cat", class = "WARRIOR", level = 60 }
        client:fire("UNIT_PET", "party1"):advance(1)
        assert.are.equal("0/3", box("wild").count.text)
        client.units.party2.dead = true
        client:advance(6)
        assert.are.equal("0/2", box("wild").count.text)
        client:buff("player", WILD, 1800)
        assert.are.equal("1/2", box("wild").count.text)
    end)

    it("says unknown rather than missing while no buffs can be read", function()
        start({ { name = "Ana", class = "PRIEST", hidden = true } }, { known = {} })
        client.units.player.hidden = true
        client:group({ { name = "Cy", class = "PRIEST", hidden = true } })
        assert.are.equal(1, #Addon:Gaps()[1].missing, "you were read before")
        assert.are.equal(1, Addon:Gaps()[1].unknown)
    end)

    it("its tooltip names who misses it and a click whispers the one who gives it", function()
        start(pair())
        client:buff("party1", FORTITUDE, 1800)
        local fortitude = box("fortitude")
        client:run(fortitude.frame, "OnEnter")
        assert.are.equal("Power Word: Fortitude", client.tooltipLines[1][1])
        assert.are.equal("Aldo, Wyn", client.tooltipLines[2][1])
        assert.are.equal("Click: whisper Ana who miss it.", client.tooltipLines[3][1])
        client.said = {}
        client:run(fortitude.frame, "OnClick")
        client:advance(5) -- ChatThrottleLib holds back just after login
        assert.are.same(
            { { "[Lightsworn] Missing Power Word: Fortitude: Aldo, Wyn", "WHISPER", "Ana Far" } },
            client.said
        )
    end)

    it("whispers nobody when everybody has it, or while the game keeps addons out of the chat", function()
        start(pair())
        client.said = {}
        client.chatLocked = true
        client:run(box("fortitude").frame, "OnEnter")
        assert.are.equal(2, #client.tooltipLines)
        client:run(box("fortitude").frame, "OnClick")
        client.chatLocked = false
        buffAll(FORTITUDE, 1800)
        client:run(box("fortitude").frame, "OnEnter")
        assert.are.equal("Everybody has it.", client.tooltipLines[2][1])
        assert.are.equal(2, #client.tooltipLines)
        client:run(box("fortitude").frame, "OnClick")
        client:advance(5)
        assert.are.same({}, client.said)
    end)

    it("a ready check names them in a toast until they have it, and a click whispers", function()
        start(pair())
        finish()
        assert.is_nil(engine.current, "no ready check yet")
        local toast = check()
        assert.are.equal("Buffs missing", toast.title)
        assert.are.equal("Fortitude: Aldo, Ana, Wyn", toast.text)
        assert.are.equal("Click: whisper them.", toast.hint)
        client.said = {}
        toast.OnClick()
        client:advance(0.5)
        assert.are.equal(1, #client.said)
        assert.are.equal("Ana Far", client.said[1][3])
        finish()
        buffAll(FORTITUDE, 1800)
        assert.is_nil(check())
        -- Too short for the pull.
        client:buff("party2", FORTITUDE, 300)
        assert.are.equal("Fortitude: Wyn", check().text)
        assert.are.same({}, client.errors)
    end)

    it("the toast does not offer a whisper that can't be sent", function()
        start(pair())
        finish()
        client.chatLocked = true
        local toast = check()
        assert.is_nil(toast.OnClick)
        assert.is_nil(toast.hint)
        assert.is_table(toast)
    end)

    it("gives a long list of names short", function()
        local members = { { name = "Ana", class = "PRIEST" } }
        for _, name in ipairs({ "Bea", "Cas", "Dan" }) do
            members[#members + 1] = { name = name, class = "WARRIOR" }
        end
        start(members)
        assert.are.equal("Aldo, Ana, Bea, Cas, Dan", Addon.SomeNames(Addon:Gaps()[1].missing))
        assert.are.equal("a, b, c, d, e, +2", Addon.SomeNames({ "a", "b", "c", "d", "e", "f", "g" }))
    end)
end)
