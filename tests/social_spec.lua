-- A blessing for somebody outside the group (Modules/PassersBy): who you target, and who just gave you
-- something.

local KINGS, MIGHT, FORTITUDE = 20217, 19740, 1243

describe("a blessing for a passer-by", function()
    local client, Addon, square

    local function start(opts)
        client = NewClient(opts):login()
        Addon = client.Addon
        Addon.db.profile.bar = "always"
        Addon:ApplySettings()
        square = Addon.bar.own.social.frame
    end
    local function mode(value)
        Addon:GetModule("PassersBy").db.profile.social = value
        Addon:ApplySettings()
    end
    local function wyn(fields)
        local member = { name = "Wyn", surname = "Far", class = "WARRIOR" }
        for key, value in pairs(fields or {}) do
            member[key] = value
        end
        return member
    end
    ---Somebody near gives the player a buff.
    local function gift(member, spellID, seconds)
        member.level = member.level or 60
        client.units.nameplate1 = member
        client.units.player.sources = { [spellID or FORTITUDE] = "nameplate1" }
        client:buff("player", spellID or FORTITUDE, seconds or 1800)
    end
    ---A mouse button goes down and up on the square, and what it casts goes off.
    local function click(button, spellID)
        client:run(square, "PostClick", button, true)
        client:run(square, "PostClick", button, false)
        if spellID then client:fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", spellID) end
        client:advance(0.5)
    end

    it("is offered to nobody with the module off", function()
        start()
        gift(wyn(), FORTITUDE)
        assert.is_true(square.shown)
        Addon:SetModuleOn("PassersBy", false)
        client:advance(1)
        assert.is_nil(Addon.stranger)
        assert.is_false(square.shown)
        client:target(wyn())
        assert.is_false(square.shown)
        Addon:SetModuleOn("PassersBy", true)
        client:advance(1)
        assert.are.equal("target", Addon.stranger.unit, "the gift is forgotten, the target is not")
        assert.are.same({}, client.errors)
    end)

    it("is offered to who you target, the best they don't have", function()
        start()
        assert.is_false(square.shown)
        client:target(wyn())
        assert.is_true(square.shown)
        assert.are.same(
            { "spell", "Blessing of Kings", "target" },
            { square.attributes.type1, square.attributes.spell1, square.attributes.unit1 }
        )
        client:buff("target", KINGS, 600)
        client.units.target.others = { [KINGS] = true }
        client:buff("target", FORTITUDE, 600)
        assert.are.equal("Blessing of Might(Rank 1)", square.attributes.spell1)
        client:target()
        assert.is_false(square.shown)
        assert.are.same({}, client.errors)
    end)

    it("is offered to your focus and to who those two target, in that order", function()
        start()
        for _, unit in ipairs({ "focustarget", "targettarget", "focus", "target" }) do
            client.units[unit] = wyn({ name = unit, level = 60 })
            client:advance(5)
            assert.are.same(
                { "spell", unit, unit .. " Far" },
                { square.attributes.type1, square.attributes.unit1, Addon.stranger.name }
            )
        end
        client.units.target.enemy = true
        client:advance(5)
        assert.are.equal("focus", square.attributes.unit1)
        client.units.focus = nil
        client:fire("PLAYER_FOCUS_CHANGED"):advance(0.5)
        assert.are.equal("targettarget", square.attributes.unit1)
        client.units.targettarget = nil
        client:fire("UNIT_TARGET", "target"):advance(0.5)
        assert.are.equal("focustarget", square.attributes.unit1)
    end)

    it("is not offered to who has one of yours, the group, an enemy, the dead or a creature", function()
        start()
        for _, fields in ipairs({
            { buffs = { [MIGHT] = 0 } },
            { enemy = true },
            { dead = true },
            { npc = true },
            { hidden = true, buffs = { [MIGHT] = 0 } },
        }) do
            client:target(wyn(fields))
            assert.is_false(square.shown, next(fields))
        end
        client:group({ wyn() })
        client:target(wyn())
        assert.is_false(square.shown)
    end)

    it("shows who would flag you for PvP dark, casts nothing on them, and says why", function()
        start()
        client:target(wyn({ pvp = true }))
        assert.is_true(square.shown)
        local attributes = square.attributes
        assert.is_nil(attributes.type1 or attributes.spell1 or attributes.unit1 or attributes.macrotext1)
        assert.are.equal(0.4, Addon.bar.own.social.icon.vertexColor[1])
        client:run(square, "OnEnter")
        assert.are.same({
            { "Kings: Wyn Far" },
            { "Flagged for PvP: a blessing would flag you too." },
            { "Right-click: not for 5 minutes." },
        }, client.tooltipLines)
        client.units.player.pvp = true
        client:advance(5)
        assert.are.equal("Blessing of Kings", attributes.spell1, "you are flagged already")
        assert.are.equal(1, Addon.bar.own.social.icon.vertexColor[1])
        client.units.player.pvp = nil
        client:advance(5)
        assert.is_nil(attributes.spell1)
        click("RightButton")
        assert.is_false(square.shown)
        assert.are.same({}, client.errors)
    end)

    it("offers anybody else before who would flag you, and brings up no hidden bar for them", function()
        start()
        client:target(wyn({ pvp = true }))
        client.units.focus = wyn({ name = "Fay", level = 60 })
        client:advance(5)
        assert.are.equal("focus", square.attributes.unit1)
        client.units.focus = nil
        client.units.nameplate1 = wyn({ name = "Xan", level = 60 })
        mode("nearby")
        assert.are.equal("Xan Far", Addon.stranger.name)
        client.units.nameplate1.pvp = true
        client:advance(5)
        assert.are.equal("Wyn Far", Addon.stranger.name)
        client:target()
        assert.is_false(square.shown, "not who is only near")
        gift(wyn({ name = "Pia", pvp = true }))
        assert.is_false(square.shown)
        Addon.db.profile.bar = "group"
        Addon:ApplySettings()
        client:target(wyn({ pvp = true }))
        assert.is_false(Addon.bar.frame.shown)
    end)

    it("waits in an instance, on a mount, in combat, and when switched off", function()
        start()
        client:target(wyn())
        for _, where in ipairs({ "inInstance", "mounted" }) do
            client[where] = true
            client:advance(5)
            assert.is_false(square.shown, where)
            client[where] = nil
            client:advance(5)
            assert.is_true(square.shown, where)
        end
        client:combat(true)
        assert.is_false(square.shown)
        client:combat(false):advance(0.5)
        assert.is_true(square.shown)
        mode("gift")
        assert.is_false(square.shown)
        gift(wyn())
        assert.is_true(square.shown)
        mode("never")
        assert.is_false(square.shown)
        mode("target")
        assert.is_true(square.shown)
        assert.are.same({}, client.errors)
    end)

    it("is offered to everyone near, when so set, by their nameplates", function()
        start()
        local function plate(index, member)
            if member then member.level = 60 end
            client.units["nameplate" .. index] = member
            client:fire("NAME_PLATE_UNIT_" .. (member and "ADDED" or "REMOVED"), "nameplate" .. index):advance(1)
        end
        plate(1, wyn({ name = "Xan", far = true }))
        plate(2, wyn({ name = "Yve", class = "PRIEST" }))
        plate(3, wyn({ name = "Zed" }))
        assert.is_false(square.shown)
        mode("nearby")
        assert.is_truthy(square.attributes.macrotext1:find("/target Yve Far\n", 1, true), "who is in range")
        click("LeftButton", MIGHT)
        assert.is_truthy(square.attributes.macrotext1:find("/target Zed Far\n", 1, true))
        client.units.nameplate2.buffs = { [MIGHT] = 0 }
        plate(3)
        client:advance(20)
        assert.is_false(square.shown, "has one of yours")
        client:target(wyn())
        assert.are.equal("spell", square.attributes.type1)
        assert.are.same({}, client.errors)
    end)

    it("counts a crowd of players, until it has been quiet for half a minute, and still offers them", function()
        start()
        mode("nearby")
        Addon:GetModule("PassersBy").db.profile.crowd = 3
        local function plates(count, npcs)
            for index = 1, 6 do
                local member = index <= count + (npcs or 0)
                    and wyn({ name = "P" .. index, level = 60, npc = index > count or nil })
                client.units["nameplate" .. index] = member or nil
            end
            client:fire("NAME_PLATE_UNIT_ADDED", "nameplate1"):advance(1)
        end
        plates(3, 3)
        assert.is_false(Addon.crowded, "guards and vendors count for nothing")
        assert.is_true(Addon.stranger.near)
        plates(4)
        assert.is_true(Addon.crowded, "more players than the crowd")
        assert.is_true(square.shown, "the bar still offers them")
        assert.is_true(Addon.stranger.near)
        plates(3)
        client:advance(40)
        assert.is_true(Addon.crowded, "a few less is still a crowd")
        plates(1)
        client:advance(10)
        assert.is_true(Addon.crowded, "not yet quiet long enough")
        client:advance(25)
        assert.is_false(Addon.crowded)
        plates(6)
        assert.is_true(Addon.crowded)
        Addon:GetModule("PassersBy").db.profile.crowd = 0
        plates(6)
        assert.is_false(Addon.crowded, "never with 0")
        client:target(wyn())
        assert.is_nil(Addon.stranger.near, "your target is no passer-by")
    end)

    it("is on the Bless key when your group needs nothing, also in a crowd, never at the price of a flag", function()
        start()
        local bless = Addon.bar.bless
        mode("nearby")
        Addon:GetModule("PassersBy").db.profile.crowd = 1
        client.units.nameplate1 = wyn({ name = "Yve", level = 60 })
        client.units.nameplate2 = wyn({ name = "Zed", level = 60 })
        client:fire("NAME_PLATE_UNIT_ADDED", "nameplate2"):advance(1)
        assert.is_true(Addon.crowded)
        assert.are.equal("macro", bless.attributes.type)
        assert.is_truthy(bless.attributes.macrotext:find("/target Yve Far\n", 1, true))
        client:run(bless, "PostClick", "LeftButton", true)
        client:fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", KINGS):advance(0.5)
        assert.is_truthy(bless.attributes.macrotext:find("/target Zed Far\n", 1, true), "the next one")
        client:target(wyn({ level = 60 }))
        assert.are.same({ "spell", "target" }, { bless.attributes.type, bless.attributes.unit })
        assert.is_nil(bless.attributes.macrotext)
        client:target(wyn({ level = 60, pvp = true }))
        client.units.nameplate1, client.units.nameplate2 = nil, nil
        client:advance(1)
        assert.is_true(square.shown, "the square says so")
        assert.is_nil(bless.attributes.type)
        assert.are.same({}, client.errors)
    end)

    it("is in the macro for the action bar too, out of combat, beside its clicks", function()
        local clicks = "/click LightworkBless LeftButton 1\n/click LightworkBless LeftButton 0"
        start()
        client:advance(30)
        mode("nearby")
        local options = LibStub("AceConfigRegistry-3.0"):GetOptionsTable("Lightwork", "dialog", "test-1")
        options.args.modules.args.PassersBy.args.macro.func()
        local macro = client.macroSlots[GetMacroIndexByName("Lightwork Bless")]
        assert.are.equal(clicks, macro.body)
        macro.body = "/use [nocombat] Charger\n" .. clicks
        client.units.nameplate1 = wyn({ name = "Yve", level = 60 })
        client:fire("NAME_PLATE_UNIT_ADDED", "nameplate1"):advance(1)
        assert.are.equal(
            "/use [nocombat] Charger\n/target [nocombat] Yve Far\n/cast [nocombat,help,nodead] Blessing of Kings\n"
                .. "/cleartarget [nocombat]\n"
                .. clicks,
            macro.body
        )
        client:target(wyn({ level = 60 }))
        assert.are.equal("/use [nocombat] Charger\n" .. clicks, macro.body, "the button casts on your target itself")
        client:target(nil)
        client:advance(1)
        assert.is_truthy(macro.body:find("Yve Far", 1, true))
        mode("never")
        client:advance(1)
        assert.are.equal("/use [nocombat] Charger\n" .. clicks, macro.body)
        assert.are.same({}, client.errors)
    end)

    it("is not left in the macro from last time", function()
        client = NewClient()
        CreateMacro("Lightwork Bless", 1, "/target [nocombat] Zed Far\n/click LightworkBless LeftButton 1", true)
        client:login():advance(30)
        assert.are.equal(
            "/click LightworkBless LeftButton 1\n/click LightworkBless LeftButton 0",
            client.macroSlots[GetMacroIndexByName("Lightwork Bless")].body
        )
    end)

    it("is named in a message of its own when out of range", function()
        start()
        mode("nearby")
        client.units.nameplate1 = wyn({ name = "Yve", level = 60 })
        client:fire("NAME_PLATE_UNIT_ADDED", "nameplate1"):advance(1)
        client:run(Addon.bar.bless, "PreClick", "LeftButton", true)
        client:fire("UI_ERROR_MESSAGE", 51, ERR_SPELL_OUT_OF_RANGE)
        local text = client.redText[#client.redText]
        assert.is_truthy(text:find("Yve", 1, true))
        assert.is_truthy(text:find("Blessing of", 1, true))
        client.units.nameplate1 = nil
        client:fire("NAME_PLATE_UNIT_REMOVED", "nameplate1"):advance(1)
        client:run(Addon.bar.bless, "PreClick", "LeftButton", true)
        client:fire("UI_ERROR_MESSAGE", 51, ERR_SPELL_OUT_OF_RANGE)
        assert.are.equal(ERR_SPELL_OUT_OF_RANGE, client.redText[#client.redText], "a click on nobody")
    end)

    it("is offered for a minute to who gave you something, by name", function()
        start()
        gift(wyn({ name = "Pia", surname = "Near", class = "PRIEST" }))
        client.units.nameplate1 = nil
        client:advance(1)
        assert.is_true(square.shown)
        assert.are.equal("macro", square.attributes.type1)
        assert.are.equal(
            "/target Pia Near\n/cast [help,nodead] Blessing of Wisdom(Rank 1)\n/cleartarget",
            square.attributes.macrotext1
        )
        client:target(wyn({ enemy = true }))
        assert.are.equal(
            "/target Pia Near\n/cast [help,nodead] Blessing of Wisdom(Rank 1)\n/targetlasttarget",
            square.attributes.macrotext1
        )
        client:advance(65)
        assert.is_false(square.shown)
    end)

    it("knows who gave you something without their nameplate, on Forever", function()
        start()
        local function unseen(guid, info, seconds)
            client.guids[guid] = info
            client.units.player.casters = { [FORTITUDE] = guid }
            client:buff("player", FORTITUDE, seconds)
        end
        unseen("Creature-1", nil, 100)
        assert.is_false(square.shown)
        unseen("Player-1", { class = "PRIEST", name = "Pia", surname = "Near", level = 12 }, 200)
        assert.is_true(square.shown)
        assert.are.equal("Pia Near", Addon.stranger.name)
        assert.are.equal("Blessing of Wisdom(Rank 1)", square.attributes.spell1)
        click("LeftButton", 19742)
        assert.is_false(square.shown)
        unseen("Player-2", { class = "WARRIOR", name = "Low", surname = "Bie", level = 3 }, 300)
        assert.are.equal("Blessing of Might(Rank 1)", square.attributes.spell1, "too low for Kings")
        assert.are.same({}, client.errors)
    end)

    it("is not offered again for the same gift, nor for what you had at login or cast yourself", function()
        client = NewClient()
        client.units.player.buffs = { [FORTITUDE] = 2000 }
        client.units.player.sources = { [FORTITUDE] = "nameplate1" }
        client.units.nameplate1 = wyn({ level = 60 })
        client:login()
        Addon = client.Addon
        square = Addon.bar.own.social.frame
        client:buff("player", MIGHT, 300)
        assert.is_false(square.shown)
        gift(wyn())
        assert.is_true(square.shown, "renewed")
        click("LeftButton", KINGS)
        assert.is_false(square.shown, "given back")
        client:buff("player", MIGHT, 300)
        assert.is_false(square.shown)
        client.units.player.sources[MIGHT] = "player"
        client:buff("player", MIGHT, 600)
        assert.is_false(square.shown)
    end)

    it("goes to who gave you something before your target, and once to who is both", function()
        start()
        client:target(wyn())
        gift(wyn({ name = "Pia", surname = "Near", class = "PRIEST" }))
        assert.are.equal("macro", square.attributes.type1)
        click("LeftButton", KINGS)
        assert.are.equal("target", square.attributes.unit1)
        gift(client.units.target, FORTITUDE, 1900)
        assert.are.equal("spell", square.attributes.type1)
        client:buff("target", KINGS, 300)
        assert.is_false(square.shown)
        client:target()
        assert.is_false(square.shown, "has had theirs")
    end)

    it("passes over somebody for five minutes on a right-click", function()
        start()
        client:target(wyn())
        click("RightButton")
        assert.is_false(square.shown)
        client:target(wyn({ name = "Xan" }))
        assert.is_true(square.shown)
        client:target(wyn())
        assert.is_false(square.shown)
        client:advance(301)
        assert.is_true(square.shown)
    end)

    it("brings up a bar that hides alone, for a gift only", function()
        client = NewClient():login()
        Addon = client.Addon
        client:target(wyn())
        assert.is_false(Addon.bar.frame.shown)
        gift(wyn({ name = "Pia", surname = "Near", class = "PRIEST" }))
        assert.is_true(Addon.bar.frame.shown)
        client:combat(true)
        assert.is_false(Addon.bar.frame.shown)
        client:combat(false):advance(0.5)
        assert.is_true(Addon.bar.frame.shown)
        Addon.db.profile.bar = "never"
        Addon:ApplySettings()
        assert.is_false(Addon.bar.frame.shown)
    end)

    it("says in its tooltip who gets what, and why", function()
        start()
        client:target(wyn())
        client:run(square, "OnEnter")
        local function lines()
            local out = {}
            for _, line in ipairs(client.tooltipLines) do
                out[#out + 1] = line[1]
            end
            return table.concat(out, "|")
        end
        assert.are.equal(
            "Kings: Wyn Far|Not in your group.|Left-click: bless them. Right-click: not for 5 minutes.",
            lines()
        )
        gift(wyn({ name = "Pia", surname = "Near", class = "PRIEST" }))
        assert.are.equal(
            "Wisdom: Pia Near|Just gave you something.|Left-click: bless them. Right-click: not for 5 minutes.",
            lines()
        )
        client:run(square, "OnLeave"):target()
        assert.are.same({}, client.errors)
    end)

    it("on Era never is Salvation, and goes to a whole name", function()
        start({ era = true, known = { 1038, MIGHT } })
        client:target(wyn({ class = "ROGUE", surname = nil }))
        assert.are.equal("Blessing of Might(Rank 1)", square.attributes.spell1)
        client:target(wyn({ class = "PRIEST" }))
        assert.is_false(square.shown)
        gift({ name = "Rog", class = "ROGUE" })
        assert.is_truthy(square.attributes.macrotext1:find("/targetexact Rog\n", 1, true))
    end)

    it("is nothing for who is no paladin", function()
        client = NewClient({ class = "WARRIOR" }):login():target(wyn())
        gift(wyn())
        assert.is_false(client.Addon.bar.own.social.frame.shown)
        assert.are.same({}, client.errors)
    end)
end)
