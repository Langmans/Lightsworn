-- Which seal does most with your weapon, on the tooltip of a seal (Modules/SealAdvice).

local COMMAND, RIGHTEOUSNESS, FURY = 20920, 20293, 20423
local IMPROVED_SEALS, IMPROVED_JUDGEMENT, UNSEALED_WRATH = 20224, 25956, 1310735

describe("the advice which seal to use", function()
    local client

    local function login(opts)
        opts = opts or {}
        opts.known = opts.known or { 19740, COMMAND, RIGHTEOUSNESS, FURY }
        client = NewClient(opts):login()
        client.units.player.level = opts.level or 60
        -- A slow two-hander.
        client.weapon = { 1, 8, "INVTYPE_2HWEAPON" }
        client.damage, client.swing = { 350, 400 }, 3.5
        client.Addon:GetModule("SealAdvice").db.profile.onSeal = true
    end

    ---A one-hander and a shield.
    local function tank()
        client.weapon, client.offhand = { 1, 7, "INVTYPE_WEAPONMAINHAND" }, { 2, 6, "INVTYPE_SHIELD" }
        client.damage, client.swing = { 90, 110 }, 1.6
    end

    ---The lines under the tooltip of a spell, without the empty one and the one above them.
    local function lines(spell)
        GameTooltip:SetOwner(UIParent, "ANCHOR_NONE")
        client:spellTooltip(spell or COMMAND)
        local found = {}
        for index = 3, #client.tooltipLines do
            local line = client.tooltipLines[index]
            found[#found + 1] = (table.concat(line, " "):gsub("|T.-|t ?", ""))
        end
        return found
    end

    local function set(key, value)
        local page = LibStub("AceConfigRegistry-3.0"):GetOptionsTable("Lightwork", "dialog", "test-1")
        local option = page.args.modules.args.SealAdvice.args[key]
        assert.is_false(option.hidden())
        option.set({ key }, value)
    end

    before_each(function()
        login()
    end)

    it("names the seals you know with their damage per second, the best first", function()
        local want = { "Seal of Command 48.4", "Seal of Righteousness 40.4", "Seal of Fury 21.4" }
        assert.are.same(want, lines())
        assert.are.same(want, lines(RIGHTEOUSNESS))
        assert.are.same(want, lines(1311649))
    end)

    it("names the weapon and each seal with its icon", function()
        lines()
        assert.matches("^With |T.-|t.+ in your hand, damage per second with Judgement:$", client.tooltipLines[2][1])
        assert.matches("^|T.-|t ?Seal of Command$", client.tooltipLines[3][1])
    end)

    it("puts a picture of the weapon before the short line", function()
        client.Addon:GetModule("SealAdvice").db.profile.layout = "line"
        GameTooltip:SetOwner(UIParent, "ANCHOR_NONE")
        client:spellTooltip(COMMAND)
        assert.are.equal("#  #|cff1aff1a48.4|r  #40.4  #21.4", (client.tooltipLines[1][1]:gsub("|T.-|t ?", "#")))
    end)

    it("puts Seal of Righteousness first on a weaker weapon", function()
        client.damage = { 200, 220 }
        assert.are.same({ "Seal of Righteousness 40.4", "Seal of Command 35.0", "Seal of Fury 21.4" }, lines())
    end)

    it("counts your spell power", function()
        client.spellPower = 100
        assert.are.same({ "Seal of Command 52.9", "Seal of Righteousness 48.1", "Seal of Fury 27.3" }, lines())
    end)

    it("goes by the hand of the weapon, and less for a fast one", function()
        tank()
        client.offhand = nil
        assert.are.same({ "Seal of Righteousness 32.5", "Seal of Fury 31.2", "Seal of Command 26.0" }, lines())
    end)

    it("says what Seal of Fury absorbs with a shield", function()
        tank()
        assert.are.equal("Seal of Fury 31.2, absorbs up to 18.1", lines()[2])
    end)

    it("counts a chance per swing by the weapon's own speed, not that of haste", function()
        client.swing, client.haste = 1.75, 100
        assert.are.same({ "Seal of Command 79.0", "Seal of Righteousness 62.9", "Seal of Fury 29.7" }, lines())
    end)

    it("counts Improved Seals and Improved Judgement by their points", function()
        login({ traits = { IMPROVED_SEALS, IMPROVED_JUDGEMENT } })
        client.traitRanks[IMPROVED_SEALS], client.traitRanks[IMPROVED_JUDGEMENT] = 5, 2
        client:fire("TRAIT_CONFIG_UPDATED")
        assert.are.equal("Seal of Command 60.8", lines()[1])
    end)

    describe("with a weapon of the other kind in the bags", function()
        local function bag(...)
            client.bag = { ... }
            client:fire("BAG_UPDATE_DELAYED")
        end
        local MACE = { 50, 4, "INVTYPE_WEAPONMAINHAND", damage = "80 - 128 Damage", speed = "Speed 2.60" }

        it("shows that one below your own", function()
            bag(MACE)
            client.attackPower = 420
            local all = lines()
            assert.are.equal("With Item 50 from your bags:", all[5])
            -- 182 a swing, from 40 a second and 30 more of the attack power.
            assert.are.same(
                { "Seal of Righteousness 33.8", "Seal of Command 32.7", "Seal of Fury 24.3" },
                { unpack(all, 6) }
            )
        end)

        it("takes the strongest that you can hold, and a comma for a dot", function()
            local tooHigh = { 51, 7, "INVTYPE_WEAPON", damage = "200 - 300 Damage", speed = "Speed 2.00", level = 61 }
            local dagger = { 52, 15, "INVTYPE_WEAPON", damage = "200 - 300 Damage", speed = "Speed 2.00" }
            local unread = { 53, 7, "INVTYPE_WEAPON" }
            local better = { 54, 0, "INVTYPE_WEAPON", damage = "100 - 160 Schaden", speed = "Tempo 2,60", level = 60 }
            local sameKind = { 55, 8, "INVTYPE_2HWEAPON", damage = "100 - 160 Damage", speed = "Speed 3.00" }
            bag(MACE, tooHigh, dagger, unread, better, sameKind)
            assert.are.equal("With Item 54 from your bags:", lines()[5])
            client.bag[5] = nil
            assert.are.equal("With Item 54 from your bags:", lines()[5])
            client:fire("PLAYER_EQUIPMENT_CHANGED")
            assert.are.equal("With Item 50 from your bags:", lines()[5])
        end)

        it("counts a shield from there for the one-hander only", function()
            bag(MACE, { 56, 6, "INVTYPE_SHIELD", class = 4 })
            local all = lines()
            assert.are.equal("Seal of Fury 21.4", all[3])
            assert.matches("^Seal of Fury 24.3, absorbs up to 11.2$", all[8])
        end)
    end)

    it("shows a two-hander, a one-hander or both, as you choose", function()
        client.bag = { { 50, 4, "INVTYPE_WEAPONMAINHAND", damage = "80 - 128 Damage", speed = "Speed 2.60" } }
        client:fire("BAG_UPDATE_DELAYED")
        assert.are.equal(8, #lines())
        set("twoHand", false)
        assert.are.equal(3, #lines())
        assert.are.equal("With Item 50 from your bags:", (client.tooltipLines[2][1]:gsub("|T.-|t ?", "")))
        set("oneHand", false)
        assert.are.same({}, lines())
        set("twoHand", true)
        assert.are.equal(3, #lines())
        assert.matches("^With .+ in your hand, damage per second with Judgement:$", client.tooltipLines[2][1])
    end)

    describe("compared with a set of talents", function()
        it("has a second number in brackets, and names the talents of both", function()
            set("compare", "retribution")
            assert.are.same({
                "Seal of Command 48.4 (60.8)",
                "Seal of Righteousness 40.4 (51.6)",
                "Seal of Fury 21.4 (28.4)",
                "3 × Seal of Command, 1 × Seal of Righteousness - (91.4)",
                " ",
                "Your talents: 0/0/0, Improved Seals 0, Improved Judgement 0",
                "In brackets: Retribution (12/8/31, Seal of Command, Improved Seals 5, Improved Judgement 2, Unsealed Wrath)",
            }, lines())
            set("compare", "none")
            assert.are.equal("Seal of Command 48.4", lines()[1])
        end)

        it("shows Seal of Command to who does not have it, or what goes without it", function()
            set("compare", "protection")
            assert.are.equal("Seal of Command 48.4 (-)", lines()[1])
            client.known[COMMAND] = nil
            set("compare", "retribution")
            assert.are.equal("Seal of Command - (60.8)", lines(RIGHTEOUSNESS)[3])
        end)
    end)

    local IMPROVED, TALENT = { 20224, 25956 }, 20375

    describe("with talents from elsewhere", function()
        ---A talent code as the game makes them: { value, width } pairs, the lowest bit first.
        local function code(...)
            local letters = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
            local bits, text = {}, ""
            for _, pair in ipairs({ ... }) do
                for index = 0, pair[2] - 1 do
                    bits[#bits + 1] = math.floor(pair[1] / 2 ^ index) % 2
                end
            end
            for first = 1, #bits, 6 do
                local value = 0
                for index = 0, 5 do
                    value = value + (bits[first + index] or 0) * 2 ^ index
                end
                text = text .. letters:sub(value + 1, value + 1)
            end
            return text
        end

        ---With Improved Seals at 3 points, Improved Judgement full, Seal of Command given, and nothing in the last one.
        local function build(version, spec, hash)
            local pairs = { { version, 8 }, { spec, 16 } }
            for index = 1, 16 do
                pairs[#pairs + 1] = { hash and hash * index or 0, 8 }
            end
            for _, pair in ipairs({ { 1, 1 }, { 1, 1 }, { 1, 1 }, { 3, 6 }, { 0, 1 } }) do
                pairs[#pairs + 1] = pair
            end
            for _, pair in ipairs({ { 1, 1 }, { 1, 1 }, { 0, 1 }, { 1, 1 }, { 0, 2 }, { 1, 1 }, { 0, 1 }, { 0, 1 } }) do
                pairs[#pairs + 1] = pair
            end
            return code(unpack(pairs))
        end

        local function page()
            local options = LibStub("AceConfigRegistry-3.0"):GetOptionsTable("Lightwork", "dialog", "test-1")
            return options.args.modules.args.SealAdvice.args
        end

        local function tabs()
            LibStub("AceConfigDialog-3.0"):CloseAll()
            page().window.func()
            return LibStub("AceConfigRegistry-3.0"):GetOptionsTable("LightworkSealAdvice", "dialog", "test-1").args
        end

        before_each(function()
            client.traits = { IMPROVED[1], IMPROVED[2], TALENT }
            client.traitRanks = { [IMPROVED[1]] = 0, [IMPROVED[2]] = 0, [TALENT] = 0 }
            client.traitMost, client.traitTree = { [IMPROVED[2]] = 2 }, { [IMPROVED[2]] = 3, [TALENT] = 3 }
            client:fire("TRAIT_CONFIG_UPDATED")
        end)

        it("compares with your other specialization", function()
            client.otherRanks = { [IMPROVED[1]] = 5, [IMPROVED[2]] = 2, [TALENT] = 1 }
            assert.are.equal("Your other talents", page().compare.values.other)
            set("compare", "other")
            local all = lines()
            assert.are.equal("Seal of Command 48.4 (60.8)", all[1])
            assert.are.equal(
                "In brackets: Your other talents (5/0/3, Seal of Command, Improved Seals 5, Improved Judgement 2)",
                all[6]
            )
            assert.are.equal("Your other talents", tabs().other.name)
            assert.is_nil(tabs().other.args.code)
        end)

        it("leaves that out with one specialization", function()
            set("compare", "other")
            assert.are.equal("Seal of Command 48.4", lines()[1])
            assert.is_nil(page().compare.values.other)
            assert.is_nil(tabs().other)
        end)

        it("takes over a talent code", function()
            local input = tabs().protection.args.code
            assert.are.equal("", input.get())
            for _, text in ipairs({ build(2, 70), " " .. build(2, 70, 1) .. "\n" }) do
                client.Addon:GetModule("SealAdvice").db.profile.sets.protection.trees = ""
                assert.is_true(input.validate({}, text))
                input.set({}, text)
                assert.are.same(
                    { command = true, seals = 3, judgement = 2, wrath = false, trees = "3/0/3" },
                    client.Addon:GetModule("SealAdvice").db.profile.sets.protection
                )
            end
        end)

        it("takes over a link of a planner", function()
            local input = tabs().protection.args.code
            local build = "050050002-503-05233011201301351"
            for _, text in ipairs({
                build,
                -- The forms that the code of Talents Forever and Forever Talents reads and writes.
                "https://talentsforever.com/paladin/60/" .. build .. "-12?a",
                "https://talentsforever.com/paladin/60/" .. build .. "-1-2--AB4cD-12",
                "paladin/60/" .. build .. "-AB4cD-10",
                "https://www.wowhead.com/forever/talent-calc/paladin/vgakgd" .. build,
                "https://www.wowhead.com/forever/talent-calc/paladin/vgakgd" .. build .. "_l40/0ab1C?x=1",
                "https://www.wowhead.com/forever/talent-calc/embed/paladin/vkndmh" .. build,
            }) do
                client.Addon:GetModule("SealAdvice").db.profile.sets.protection.trees = ""
                assert.is_true(input.validate({}, text))
                input.set({}, text)
                assert.are.same(
                    { command = true, seals = 5, judgement = 2, wrath = true, trees = "12/8/31" },
                    client.Addon:GetModule("SealAdvice").db.profile.sets.protection
                )
            end
        end)

        it("takes over a link of Icy Veins", function()
            local input = tabs().protection.args.code
            -- Made in its calculator on 1 January 2027.
            local link = "https://www.icy-veins.com/wow-forever/paladin-talent-calculator"
                .. "#tc-OOOOO44444yyyyyzzBBBE~71542-f80bf3f8"
            assert.is_true(input.validate({}, link))
            input.set({}, link)
            assert.are.same(
                { command = true, seals = 5, judgement = 2, wrath = false, trees = "10/0/11" },
                client.Addon:GetModule("SealAdvice").db.profile.sets.protection
            )
        end)

        it("refuses a link of another class, or what no paladin can have", function()
            local input = tabs().protection.args.code
            for _, text in ipairs({
                "https://talentsforever.com/warrior/60/0502-05-25-12",
                "https://talentsforever.com/paladin/60/0502-05-25", -- of before the talents changed
                "https://talentsforever.com/paladin/60/0502-05-25-9",
                "https://talentsforever.com/paladin/60/0502-05-25-AB",
                "https://www.icy-veins.com/wow-forever/warrior-talent-calculator#tc-00011a~71542-f80bf3f8",
                "https://www.icy-veins.com/wow-forever/paladin-talent-calculator",
                "https://www.icy-veins.com/wow-forever/paladin-talent-calculator#tc-OOZ~71542-f80bf3f8",
                "https://www.icy-veins.com/wow-forever/paladin-talent-calculator#tc-OOOOOO~71542-f80bf3f8",
                "https://www.wowhead.com/forever/talent-calc/warrior/vgakgd0502-05-25",
                "https://www.wowhead.com/forever/talent-calc/paladin/v20502-05-25",
                "000000000000000001-1",
                "1-1-1-1",
                "55555555555-5",
                "0-0-003",
            }) do
                assert.matches("^This is no build", input.validate({}, text))
            end
        end)

        it("says so when a code is of no use", function()
            local input = tabs().protection.args.code
            for _, text in ipairs({ "", "hello", build(1, 70), build(2, 71), build(2, 70, 2), build(2, 70):sub(1, 27) }) do
                assert.matches("^This is no build", input.validate({}, text))
            end
            client.traits = false
            assert.matches("^This is no build", input.validate({}, build(2, 70)))
        end)
    end)

    describe("with the builds of another addon", function()
        local function deltaSim()
            _G.DeltaSim = {
                text = function(key)
                    return "name of " .. key
                end,
            }
            _G.DeltaSimClasses = {
                active = {
                    builds = {
                        { name = "ret", code = "05005-1-00200001" },
                        { name = "ret", code = "05005-1-00200001" },
                        { name = "tank", code = "-5" },
                    },
                },
            }
        end

        local function page()
            local options = LibStub("AceConfigRegistry-3.0"):GetOptionsTable("Lightwork", "dialog", "test-1")
            return options.args.modules.args.SealAdvice.args
        end

        after_each(function()
            _G.DeltaSim, _G.DeltaSimClasses, _G.TalentsForeverBook, _G.ForeverTalents = nil, nil, nil, nil
            _G.TalentViewerLoader, _G.TalentViewer = nil, nil
        end)

        it("has the plan and the saved builds of Talents Forever", function()
            local ranks = { { 0, 5, 0, 0, 5 }, { 1 }, { 0, 0, 2, 0, 0, 0, 0, 1 } }
            _G.TalentsForeverBook = { plan = { cls = "PALADIN", ranks = ranks } }
            assert.is_nil(client.Addon:GetModule("SealAdvice").sources:Current())
            TalentsForeverBook.db = {
                builds = {
                    { name = "Raid", cls = "PALADIN", code = "a code" },
                    { name = "Broken", cls = "PALADIN", code = "another" },
                    { name = "Too much", cls = "PALADIN", code = "too much" },
                    { name = "Tank", cls = "WARRIOR", code = "a code" },
                },
            }
            TalentsForeverBook.Decode = function(text)
                if text == "a code" then return { cls = "PALADIN", ranks = { {}, { 5 }, {} } } end
                if text == "too much" then return { cls = "PALADIN", ranks = { {}, {}, { 0, 0, 3 } } } end
                return nil, "no such code"
            end
            page().source.set({}, "talentsforever")
            assert.are.same({
                none = "Nothing",
                ["talentsforever:plan"] = "Open build",
                ["talentsforever:build:Raid"] = "Raid",
            }, page().compare.values)
            set("compare", "talentsforever:plan")
            assert.are.equal("Seal of Command 48.4 (60.8)", lines()[1])
        end)

        it("sees a change over there after a few seconds", function()
            _G.TalentsForeverBook = { plan = { cls = "PALADIN", ranks = { { 1 }, {}, {} } }, db = { builds = {} } }
            page().source.set({}, "talentsforever")
            assert.is_string(page().compare.values["talentsforever:plan"])
            TalentsForeverBook.plan.cls = "WARRIOR"
            assert.is_string(page().compare.values["talentsforever:plan"])
            client:advance(5)
            assert.is_nil(page().compare.values["talentsforever:plan"])
            assert.is_string(page().compare.values.retribution)
        end)

        it("has the builds of Forever Talents", function()
            client.traits, client.traitRanks = { IMPROVED[1], IMPROVED[2], TALENT }, {}
            client.traitTree = { [IMPROVED[2]] = 3, [TALENT] = 3 }
            local nodes = { { id = 1, ranks = 5, entryID = 1 }, { id = 2, ranks = 2 }, { id = 3, ranks = 1 } }
            _G.ForeverTalents = {
                db = {
                    profiles = {
                        ["2:70"] = { classID = 2, builds = { { name = "Mine", nodes = nodes } }, previews = {} },
                        ["2:66"] = { classID = 2, previews = { { name = "Later", nodes = {} } } },
                        ["1:71"] = { classID = 1, builds = { { name = "Arms", nodes = nodes } } },
                    },
                },
            }
            page().source.set({}, "forevertalents")
            assert.are.same({
                none = "Nothing",
                ["forevertalents:build:Mine"] = "Mine",
                ["forevertalents:plan:Later"] = "Later",
            }, page().compare.values)
            set("compare", "forevertalents:build:Mine")
            assert.are.equal(
                "In brackets: Mine (5/0/3, Seal of Command, Improved Seals 5, Improved Judgement 2)",
                lines()[6]
            )
            client.traits = false
            client:advance(5)
            assert.is_string(page().compare.values.retribution)
        end)

        it("has the build that is open in Talent Tree Viewer", function()
            _G.TalentViewerLoader = {}
            page().source.set({}, "talenttreeviewer")
            assert.is_string(page().compare.values.retribution)
            local asked
            _G.TalentViewer = {
                treeId = 7,
                ExportLoadout = function(self)
                    asked = self
                    return "a code"
                end,
            }
            stub(client.Addon, "ReadTalentCode").returns({ points = { [IMPROVED[1]] = 5 }, trees = "5/0/0" })
            client:advance(5)
            assert.are.same({ none = "Nothing", ["talenttreeviewer:open"] = "Open build" }, page().compare.values)
            assert.are.equal(TalentViewer, asked)
            assert.stub(client.Addon.ReadTalentCode).was.called_with("a code")
            client.Addon.ReadTalentCode:revert()
        end)

        it("offers them in place of its own once you choose that addon", function()
            deltaSim()
            set("compare", "retribution")
            page().source.set({}, "deltasim")
            assert.are.equal("none", page().compare.get({ "compare" }))
            assert.are.same(
                { none = "Nothing", ["deltasim:ret"] = "name of build.ret", ["deltasim:tank"] = "name of build.tank" },
                page().compare.values
            )
            set("compare", "deltasim:ret")
            local all = lines()
            assert.are.equal("Seal of Command 48.4 (60.8)", all[1])
            assert.are.equal(
                "In brackets: name of build.ret (10/1/3, Seal of Command, Improved Seals 5, Improved Judgement 2)",
                all[6]
            )
            page().window.func()
            local tabs =
                LibStub("AceConfigRegistry-3.0"):GetOptionsTable("LightworkSealAdvice", "dialog", "test-1").args
            assert.is_nil(tabs.retribution)
            assert.is_nil(tabs["deltasim:tank"].args.code)
            assert.matches("^0/5/0, Improved Seals 0", tabs["deltasim:tank"].args.details.name())
        end)

        it("goes back to its own while that addon is gone, or breaks", function()
            deltaSim()
            page().source.set({}, "deltasim")
            set("compare", "deltasim:ret")
            _G.DeltaSimClasses = nil
            assert.are.equal("Seal of Command 48.4", lines()[1])
            assert.is_string(page().compare.values.retribution)
            deltaSim()
            _G.DeltaSimClasses.active.builds[1].code = nil
            assert.is_string(page().compare.values.retribution)
        end)
    end)

    describe("the window with the calculation", function()
        local WINDOW = "LightworkSealAdvice"

        local function tabs()
            return LibStub("AceConfigRegistry-3.0"):GetOptionsTable(WINDOW, "dialog", "test-1").args
        end

        local function open()
            local page = LibStub("AceConfigRegistry-3.0"):GetOptionsTable("Lightwork", "dialog", "test-1")
            page.args.modules.args.SealAdvice.args.window.func()
            client:nextFrame()
        end

        it("shows every step for your own talents", function()
            client.spellPower = 100
            open()
            local text = tabs().yours.args.details.name()
            assert.is_truthy(
                text:find("375.0 damage a swing, speed 3.50, 0.29 swings a second, 100 spell power", 1, true)
            )
            assert.is_truthy(text:find("Seal of Command: 52.9", 1, true))
            assert.is_truthy(text:find("A swing: 40.8% × 70% × (375.0 + 29% × 100) = 115.5", 1, true))
            assert.is_truthy(text:find("A swing: 18.80 × 3.50 × 1.20 + 12% × 100 = 91.0", 1, true))
            assert.is_truthy(text:find("A swing: 29.0 + 8.2% × 100 = 37.2", 1, true))
            assert.is_truthy(text:find("(178.0 + 21.4% × 100) × 1.00 / 10 = 19.9", 1, true))
        end)

        it("shows the steps of switching seals", function()
            open()
            local text = tabs().retribution.args.details.name()
            assert.is_truthy(text:find("3 × Seal of Command, 1 × Seal of Righteousness: 91.4", 1, true))
            assert.is_truthy(text:find("2 × (3 × 35.2 + 25.9) / 4 + 25.6 = 91.4", 1, true))
            tabs().retribution.args.wrath.set({}, false)
            assert.is_nil(tabs().retribution.args.details.name():find("3 × ", 1, true))
        end)

        it("has a tab per set, whose talents you can change", function()
            tank()
            open()
            local tab = tabs().protection
            assert.are.equal("Protection", tab.name)
            assert.is_nil(tab.args.details.name():find("Seal of Command", 1, true))
            assert.is_truthy(tab.args.details.name():find("Absorbs up to 18.1 a second", 1, true))
            assert.are.equal(0, tab.args.seals.get())
            tab.args.seals.set({}, 5)
            tab.args.command.set({}, true)
            assert.is_truthy(tab.args.details.name():find("Absorbs up to 20.8 a second", 1, true))
            assert.is_truthy(tab.args.details.name():find("Seal of Command: ", 1, true))
        end)

        it("works it out again after another weapon, and says when it can not", function()
            client:fire("BAG_UPDATE_DELAYED")
            open()
            client.weapon = nil
            client:fire("PLAYER_EQUIPMENT_CHANGED")
            client:nextFrame()
            assert.matches("^Nothing to work out", tabs().yours.args.details.name())
        end)

        it("closes with the same button", function()
            open()
            assert.is_table(LibStub("AceConfigDialog-3.0").OpenFrames[WINDOW])
            open()
            assert.is_nil(LibStub("AceConfigDialog-3.0").OpenFrames[WINDOW])
        end)
    end)

    it("says what switching seals does with Unsealed Wrath", function()
        login({ traits = { UNSEALED_WRATH } })
        assert.are.equal("3 × Seal of Command, 1 × Seal of Righteousness 75.0", lines()[4])
        client.Addon:GetModule("SealAdvice").db.profile.layout = "line"
        GameTooltip:SetOwner(UIParent, "ANCHOR_NONE")
        client:spellTooltip(COMMAND)
        assert.matches("75.0$", client.tooltipLines[1][1])
    end)

    it("goes by the rank you know and your level", function()
        login({ known = { 19740, 20375, 20288 }, level = 20 })
        client.damage = { 90, 110 }
        assert.are.same({ "Seal of Command 13.0", "Seal of Righteousness 9.4" }, lines())
    end)

    describe("on the tooltip of a weapon", function()
        local MACE = { 50, 4, "INVTYPE_WEAPONMAINHAND" }

        ---The lines under a weapon's tooltip, the empty one and the title left out.
        local function weaponLines(item, damage, speed)
            client.bag = { item }
            GameTooltip:SetOwner(UIParent, "ANCHOR_NONE")
            client:itemTooltip(item[1], damage or "80 - 128 Damage", speed or "Speed 2.60")
            local found = {}
            for index = 3, #client.tooltipLines do
                found[#found + 1] = (table.concat(client.tooltipLines[index], " "):gsub("|T.-|t ?", ""))
            end
            return found
        end

        it("says what each seal does with that weapon", function()
            client.attackPower = 420
            assert.are.same(
                { "Seal of Righteousness 33.8", "Seal of Command 32.7", "Seal of Fury 24.3" },
                weaponLines(MACE)
            )
        end)

        it("can take one line, with pictures and numbers or the best alone", function()
            client.attackPower = 420
            local function short(layout)
                client.Addon:GetModule("SealAdvice").db.profile.layout = layout
                GameTooltip:SetOwner(UIParent, "ANCHOR_NONE")
                weaponLines(MACE)
                assert.are.equal(1, #client.tooltipLines)
                return (client.tooltipLines[1][1]:gsub("|T.-|t ?", "#"))
            end
            assert.are.equal("#|cff1aff1a33.8|r  #32.7  #24.3", short("line"))
            set("compare", "protection")
            assert.are.equal("#|cff1aff1aSeal of Righteousness 33.8 (38.3)|r", short("best"))
        end)

        it("counts haste and a shield, and names the talents it compares with", function()
            client.haste, client.offhand = 100, { 2, 6, "INVTYPE_SHIELD" }
            set("compare", "protection")
            local all = weaponLines(MACE)
            assert.are.equal("Seal of Fury 35.4 (38.7), absorbs up to 22.3", all[2])
            assert.matches("^In brackets: Protection", all[6])
        end)

        it("leaves what is no weapon of yours, has no damage, or is hidden", function()
            assert.are.same({}, weaponLines({ 52, 15, "INVTYPE_WEAPON" }))
            assert.are.same({}, weaponLines({ 53, 4, "INVTYPE_SHIELD", class = 4 }))
            assert.are.same({}, weaponLines(MACE, "Name", "Sword"))
            assert.are.same({}, weaponLines(MACE, SECRET, "Speed 2.60"))
            client.attackPower = SECRET
            assert.are.same({}, weaponLines(MACE))
        end)

        it("can be there and not on a seal, or the other way round", function()
            set("onSeal", false)
            assert.are.same({}, lines())
            assert.are.equal(3, #weaponLines(MACE))
            set("onWeapon", false)
            assert.are.same({}, weaponLines(MACE))
        end)
    end)

    it("is silent with one seal, without a weapon, on another spell and when the game hides the numbers", function()
        assert.are.same({}, lines(19740))
        client.weapon = nil
        assert.are.same({}, lines())
        client.weapon = { 1, 8, "INVTYPE_2HWEAPON" }
        client.damage = { SECRET, SECRET }
        assert.are.same({}, lines())
        client.damage = { 350, 400 }
        client:spellTooltip(SECRET)
        client.known[RIGHTEOUSNESS], client.known[FURY] = nil, nil
        assert.are.same({}, lines())
    end)

    it("is a module with a switch", function()
        client.Addon:SetModuleOn("SealAdvice", false)
        assert.are.same({}, lines())
    end)
end)
