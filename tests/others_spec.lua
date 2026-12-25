-- What other classes give and what everybody brings (Modules/GroupCheck/Others.lua): who misses it, under the matrix,
-- and in a toast at a ready check.

local FORTITUDE, PRAYER, WILD, INTELLECT = 1243, 21562, 1126, 1459
local SPIRIT, SHADOW, FLASK = 14752, 976, 17626
local WELL_FED, WELL_FED_55, STAMINA_FOOD, FISHING_FOOD, HYJAL_FOOD = 19705, 1225782, 1248406, 1249521, 1294007
local BLESSED_SUNFRUIT = 18125

describe("what other classes give", function()
    local client, Addon, engine, window

    local function start(members, opts)
        client = NewClient(opts):login()
        Addon = client.Addon
        Addon.OfferStop = function() end -- has its own specs
        engine = LibStub("LibCheers-1.0").engine
        Addon:GetModule("GroupCheck").db.profile.others = true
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
        Addon:GetModule("GroupCheck").db.profile.others = false
        Addon:ApplySettings()
        assert.is_nil(box("fortitude"))
        assert.is_true(window.frame.height < height)
        assert.is_false(window.othersLabel.shown)
        start(pair({ offline = true }))
        assert.is_nil(box("fortitude"))
        assert.is_true(NewClient():login().Addon:GetModule("GroupCheck").db.profile.others)
    end)

    it("shows Divine Spirit and Shadow Protection once somebody has them", function()
        start(pair())
        assert.is_nil(box("spirit"), "a talent: the priest may not have it")
        assert.is_nil(box("shadow"))
        client:buff("party1", SPIRIT, 1800):buff("party1", SHADOW, 600)
        assert.are.equal("1/2", box("spirit").count.text, "not for who has no mana")
        assert.are.equal("1/3", box("shadow").count.text)
        -- Ten minutes is all it ever lasts: what is left of it doesn't matter at a ready check.
        buffAll(SHADOW, 500)
        buffAll(SPIRIT, 1800)
        buffAll(FORTITUDE, 1800)
        finish()
        assert.is_nil(check())
        -- Too short for everybody is still something somebody has.
        buffAll(SPIRIT, 480)
        finish()
        assert.are.equal("Spirit: Aldo, Ana", check().text)
    end)

    describe("and what everybody brings", function()
        it("shows in a raid, or as the option says", function()
            start(pair())
            assert.is_nil(box("flask"))
            client:group(pair(), true)
            assert.are.equal("Flask", box("flask").who.text)
            assert.are.equal("0/3", box("flask").count.text)
            assert.are.equal("Food", box("food").who.text)
            client:buff("raid2", FLASK, 7200):buff("raid2", WELL_FED_55, 900)
            assert.are.equal("1/3", box("flask").count.text)
            assert.are.equal("1/3", box("food").count.text)
            Addon:GetModule("GroupCheck").db.profile.supplies = "never"
            Addon:ApplySettings()
            assert.is_nil(box("flask"))
            Addon:GetModule("GroupCheck").db.profile.supplies = "always"
            Addon:GetModule("GroupCheck").db.profile.others = false
            Addon:ApplySettings()
            client:group(pair())
            assert.is_table(box("food"))
            assert.is_nil(box("fortitude"))
            assert.are.same({}, client.errors)
        end)

        it("has a row on the bar too, if you want", function()
            start(pair())
            client:group(pair(), true)
            local bar = Addon.bar
            local flask, food = bar.supplies.flask, bar.supplies.food
            local height = bar.frame.height
            assert.is_false(flask.frame.shown)
            Addon:GetModule("GroupCheck").db.profile.barSupplies = true
            Addon:ApplySettings()
            assert.is_true(flask.frame.shown and food.frame.shown)
            assert.are.equal(height + 20, bar.frame.height)
            assert.are.same(Addon.STATUS_COLORS.missing, flask.fill.color)
            client:buff("raid2", FLASK, 7200)
            assert.are.same(Addon.STATUS_COLORS.some, flask.fill.color)
            client:run(flask.frame, "OnEnter")
            assert.are.same({ { "Flask" }, { "Aldo, Wyn" } }, { unpack(client.tooltipLines, 1, 2) })
            wipe(client.said)
            client:run(flask.frame, "OnClick")
            assert.are.same({ { "[Lightsworn] Missing Flask: Aldo, Wyn", "RAID" } }, client.said)
            client:group(pair())
            assert.is_false(flask.frame.shown, "a party")
            assert.are.equal(height, bar.frame.height)
            assert.are.same({}, client.errors)
        end)

        it("leaves the bar's row to the colours in combat", function()
            start(pair())
            Addon:GetModule("GroupCheck").db.profile.barSupplies = true
            client:group(pair(), true):combat(true)
            client:buff("raid2", FLASK, 7200)
            assert.are.same(Addon.STATUS_COLORS.some, Addon.bar.supplies.flask.fill.color)
            Addon:GetModule("GroupCheck").db.profile.supplies = "never"
            Addon:ApplySettings()
            assert.is_true(Addon.bar.supplies.flask.frame.shown)
            client:combat(false):advance(1)
            assert.is_false(Addon.bar.supplies.flask.frame.shown)
            assert.are.same({}, client.errors)
        end)

        it("goes to a next line where the window ends", function()
            start(pair(), { known = {} })
            client:group({
                { name = "Ana", class = "PRIEST" },
                { name = "Bea", class = "DRUID" },
                { name = "Cas", class = "MAGE" },
            }, true)
            local perLine = #Addon.coverage.columns
            assert.are.equal(7, #Addon:Gaps())
            assert.is_true(perLine < 5)
            local _, left, top = window.others[1].frame:GetPoint(1)
            local _, nextLeft, nextTop = window.others[perLine + 1].frame:GetPoint(1)
            assert.are.equal(left, nextLeft)
            assert.is_true(nextTop < top)
        end)

        it("is told to the group at a click", function()
            start({}, {})
            Addon:GetModule("GroupCheck").db.profile.supplies = "always"
            Addon:ApplySettings()
            client:run(box("flask").frame, "OnEnter")
            assert.are.equal("Flask", client.tooltipLines[1][1])
            assert.are.equal(2, #client.tooltipLines, "nobody to tell")
            client:group(pair(), true)
            client:buff("raid2", FLASK, 7200)
            client:run(box("flask").frame, "OnEnter")
            assert.are.equal("Aldo, Wyn", client.tooltipLines[2][1])
            assert.are.equal("Click: tell the group.", client.tooltipLines[3][1])
            client:advance(5)
            client.said = {}
            client:run(box("flask").frame, "OnClick")
            client:advance(1)
            assert.are.same({ { "[Lightsworn] Missing Flask: Aldo, Wyn", "RAID" } }, client.said)
        end)

        it("does not count a flask or food that does nothing for their class, and says so", function()
            ---Wyn is of a class and has a buff, at 60: what a box says of Wyn, "" when it is fine.
            local function brings(key, class, spell, amount)
                start({}, {})
                client:group({ { name = "Wyn", class = class } }, true)
                client:buff("raid1", FLASK, 7200):buff("raid1", WELL_FED_55, 900)
                client.units.raid2.points = { [spell] = amount and { amount } }
                client:buff("raid2", spell, 900)
                return table.concat(box(key).gap.missing)
            end
            local WISDOM, SUPREME_POWER, RESISTANCE, MADNESS = 17627, 17628, 17629, 1213897
            assert.are.equal("Wyn (wrong kind)", brings("flask", "WARRIOR", WISDOM))
            assert.are.equal("Wyn (wrong kind)", brings("flask", "ROGUE", SUPREME_POWER))
            assert.are.equal("Wyn (wrong kind)", brings("flask", "HUNTER", SUPREME_POWER))
            assert.are.equal("Wyn (wrong kind)", brings("flask", "MAGE", MADNESS))
            assert.are.equal("", brings("flask", "MAGE", SUPREME_POWER))
            assert.are.equal("", brings("flask", "HUNTER", WISDOM))
            assert.are.equal("", brings("flask", "WARRIOR", MADNESS))
            for _, spell in ipairs({ WISDOM, SUPREME_POWER, MADNESS }) do
                assert.are.equal("", brings("flask", "DRUID", spell), "it goes by how they play")
            end
            for _, spell in ipairs({ FLASK, RESISTANCE }) do
                assert.are.equal("", brings("flask", "MAGE", spell), "health and resistance are for all")
                assert.are.equal("", brings("flask", "WARRIOR", spell))
            end
            local AGILITY_FOOD, NIGHTFIN = 1248420, 18194
            assert.are.equal("Wyn (wrong kind)", brings("food", "PRIEST", AGILITY_FOOD, 20))
            assert.are.equal("Wyn (wrong kind)", brings("food", "WARRIOR", NIGHTFIN))
            assert.are.equal("Wyn (wrong kind)", brings("food", "MAGE", 470367), "healing")
            assert.are.equal("", brings("food", "PRIEST", NIGHTFIN))
            assert.are.equal("", brings("food", "ROGUE", AGILITY_FOOD, 20))
            assert.are.equal("Wyn (weak)", brings("food", "ROGUE", AGILITY_FOOD, 5))
        end)

        it("goes by their specialization once their addon told it", function()
            local SUPREME_POWER, MADNESS, HEALING_FOOD, MAGE_FOOD = 17628, 1213897, 470367, 470361
            local BALANCE, FERAL, RESTORATION, HOLY, SHADOW = 11328, 11347, 11340, 11615, 11622
            ---What a box says of Wyn, before and after the specialization is known.
            local function told(key, class, specID, spell)
                start({}, {})
                client:group({ { name = "Wyn", class = class } }, true)
                client:buff("raid1", FLASK, 7200):buff("raid1", WELL_FED_55, 900):buff("raid2", spell, 900)
                assert.are.equal("", table.concat(box(key).gap.missing))
                client:spec("Wyn", specID)
                return table.concat(box(key).gap.missing)
            end
            assert.are.equal("Wyn (wrong kind)", told("flask", "DRUID", FERAL, SUPREME_POWER))
            assert.are.equal("Wyn (wrong kind)", told("flask", "DRUID", RESTORATION, SUPREME_POWER))
            assert.are.equal("", told("flask", "DRUID", BALANCE, SUPREME_POWER))
            assert.are.equal("Wyn (wrong kind)", told("flask", "DRUID", BALANCE, MADNESS))
            assert.are.equal("", told("flask", "DRUID", FERAL, MADNESS))
            assert.are.equal("Wyn (wrong kind)", told("food", "PRIEST", SHADOW, HEALING_FOOD))
            assert.are.equal("", told("food", "PRIEST", HOLY, HEALING_FOOD))
            assert.are.equal("Wyn (wrong kind)", told("food", "PRIEST", HOLY, MAGE_FOOD))
            assert.are.same({}, client.errors)
        end)

        describe("on Era, with LibClassicInspector", function()
            local SUPREME_POWER, FERAL_TREE, BALANCE_TREE = 17628, 2, 1
            local DRUIDS = { { name = "Wyn", class = "DRUID" }, { name = "Bo", class = "DRUID" } }
            local function missing()
                return table.concat(box("flask").gap.missing, ", ")
            end
            before_each(function()
                start({}, { era = true, inspector = true })
            end)

            it("goes by the talent tree it tells", function()
                client:group(DRUIDS, true):buff("raid1", FLASK, 7200)
                client:buff("raid2", SUPREME_POWER, 900):buff("raid3", SUPREME_POWER, 900)
                assert.are.equal("", missing())
                client:tree("Wyn", FERAL_TREE):tree("Bo", BALANCE_TREE)
                assert.are.equal("Wyn (wrong kind)", missing())
                assert.is_true(Addon.memberByName.Wyn.melee, "wants Might")
                assert.is_false(Addon.memberByName.Bo.melee)
                client:tree("Stranger", FERAL_TREE)
                assert.are.same({}, client.errors)
            end)

            it("knows who it heard of before they joined", function()
                client:tree("Wyn", FERAL_TREE)
                client:group(DRUIDS, true):buff("raid1", FLASK, 7200)
                client:buff("raid2", SUPREME_POWER, 900):buff("raid3", SUPREME_POWER, 900)
                assert.are.equal("Wyn (wrong kind)", missing())
            end)
        end)

        describe("in the tooltip", function()
            ---The tooltip's lines under its title, without icons.
            local function lines(key)
                client:run(box(key).frame, "OnEnter")
                local texts = {}
                for index = 2, #client.tooltipLines do
                    texts[#texts + 1] = table.concat(client.tooltipLines[index], ": "):gsub("|T.-|t ", "")
                end
                return texts
            end
            local HINT = "Click: tell the group."
            before_each(function()
                start({}, {})
                client:group({ { name = "Wyn", class = "WARRIOR" }, { name = "Bo", class = "MAGE" } }, true)
            end)

            it("says what food they have instead, and yours", function()
                client.units.raid1.points = { [STAMINA_FOOD] = { 20 } }
                client.units.raid2.points = { [STAMINA_FOOD] = { 5 } }
                client:buff("raid1", STAMINA_FOOD, 900):buff("raid2", STAMINA_FOOD, 900)
                assert.are.same(
                    { "Bo", "Wyn (weak): Stamina, level 15", "Yours: Stamina, level 45", HINT },
                    lines("food")
                )
                client:buff("raid3", FISHING_FOOD, 900)
                assert.are.same({
                    "Wyn (weak): Stamina, level 15",
                    "Bo (wrong kind): Fishing",
                    "Yours: Stamina, level 45",
                    HINT,
                }, lines("food"))
            end)

            it("says which flask it is", function()
                client:buff("raid1", FLASK, 7200):buff("raid2", 17628, 7200):buff("raid3", FLASK, 7200)
                assert.are.same(
                    { "Wyn (wrong kind): Supreme Power", "Yours: Flask of the Titans", HINT },
                    lines("flask")
                )
                client:buff("raid2", 17628, 0):buff("raid2", FLASK, 7200)
                assert.are.same({ "Everybody has it.", "Yours: Flask of the Titans" }, lines("flask"))
            end)

            it("names everything food can give", function()
                local WellFed = LibStub("LibWellFed-1.0")
                for spellID, kind in pairs(WellFed:GetBuffs()) do
                    if kind == "food" then
                        -- A text that isn't there gives its own key.
                        local key = "STAT_" .. WellFed:GetStat(spellID):upper()
                        assert.are_not.equal(key, Addon.L[key])
                    end
                end
            end)
        end)

        it("allows food as far below their level as the options say", function()
            start({}, {})
            client:group({ { name = "Wyn", class = "WARRIOR" } }, true)
            client.units.raid2.points = { [STAMINA_FOOD] = { 10 } }
            client:buff("raid1", WELL_FED_55, 900):buff("raid2", STAMINA_FOOD, 900)
            local function missing()
                client:advance(0.5)
                return table.concat(box("food").gap.missing)
            end
            assert.are.equal("Wyn (weak)", missing(), "of level 25")
            Addon:GetModule("GroupCheck").db.profile.foodBehind = 35
            Addon:ApplySettings()
            assert.are.equal("", missing())
            Addon:GetModule("GroupCheck").db.profile.foodBehind = 5
            Addon:ApplySettings()
            assert.are.equal("Wyn (weak)", missing())
        end)

        describe("of food", function()
            ---Wyn eats, at a level: what the box says of Wyn, "" when it is fine.
            local function eats(spell, amount, level)
                start({}, {})
                client:group({ { name = "Wyn", class = "WARRIOR", level = level } }, true)
                client:buff("raid1", WELL_FED_55, 900)
                client.units.raid2.points = { [spell] = amount and { amount } }
                client:buff("raid2", spell, 900)
                return table.concat(box("food").gap.missing)
            end

            it("does not count what is far below their level, and says so", function()
                assert.are.equal("Wyn (weak)", eats(STAMINA_FOOD, 10), "asks level 25")
                assert.are.equal("", eats(STAMINA_FOOD, 15), "asks level 35")
                assert.are.equal("", eats(STAMINA_FOOD, 20))
                assert.are.equal("", eats(STAMINA_FOOD, 10, 50))
                assert.are.equal("", eats(STAMINA_FOOD, 1, 20))
            end)

            it("knows food whose buff is always the same by that", function()
                assert.are.equal("Wyn (weak)", eats(WELL_FED))
                assert.are.equal("", eats(WELL_FED, nil, 20))
                assert.are.equal("", eats(WELL_FED_55))
            end)

            it("never counts what helps nobody fight", function()
                assert.are.equal("Wyn (wrong kind)", eats(FISHING_FOOD, 8))
                assert.are.equal("Wyn (wrong kind)", eats(FISHING_FOOD, 8, 10))
                assert.are.equal("Wyn (wrong kind)", eats(HYJAL_FOOD, 5), "only faster in Hyjal")
            end)

            it("counts Blessed Sunfruit, whose buff has that name", function()
                assert.are.equal("", eats(BLESSED_SUNFRUIT))
            end)

            it("counts it when the client doesn't say how strong it is", function()
                assert.are.equal("", eats(STAMINA_FOOD))
                assert.are.equal("", eats(STAMINA_FOOD, SECRET))
            end)
        end)

        it("is in the ready check's toast, however little is left of the food", function()
            start({ { name = "Wyn", class = "WARRIOR" } })
            client:group({ { name = "Wyn", class = "WARRIOR" } }, true)
            finish()
            client:buff("raid1", FLASK, 7200):buff("raid1", WELL_FED_55, 60)
            local toast = check()
            assert.are.equal("Flask: Wyn; Food: Wyn", toast.text)
            assert.is_nil(toast.hint, "nobody to whisper")
        end)
    end)

    it("tells a raid leader of any class all of it, the bar or not", function()
        start(pair(), { class = "MAGE" })
        client:group(pair(), true)
        finish()
        client.units.raid3 = { name = "Bo", surname = "Lee", class = "PALADIN", role = "TANK", level = 60 }
        client:fire("GROUP_ROSTER_UPDATE"):advance(1)
        assert.is_nil(engine.current)
        local titles = {}
        client:fire("READY_CHECK"):advance(0.5)
        while engine.current do
            titles[engine.current.info.title] = true
            engine.driver.scripts.OnUpdate(engine.driver, 1)
        end
        assert.is_true(titles["Still missing"])
        assert.is_true(titles["Righteous Fury needed"])
        assert.are.equal("0/3", box("fortitude").count.text)
        assert.are.same({}, client.errors)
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
        assert.are.equal("Still missing", toast.title)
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
