-- The Symbols of Kings: their number on the bar, the toast when there are few, and buying them
-- (Modules/Symbols).

local SYMBOL, WATER = 21177, 8766
local MIGHT, GREATER_MIGHT = 19740, 25782

describe("the Symbols of Kings", function()
    local client, Addon, engine, settings

    local function start(opts)
        opts = opts or {}
        opts.known = opts.known or { MIGHT, GREATER_MIGHT }
        client = NewClient(opts):login()
        Addon = client.Addon
        settings = Addon:GetModule("Symbols").db.profile
        engine = LibStub("LibCheers-1.0").engine
        client:slash("bar always"):advance(0.5)
    end
    local function carry(count)
        client.symbols = count
        client:fire("BAG_UPDATE_DELAYED"):advance(0.5)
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
    local function tooltip()
        client:run(Addon.bar.own.rest, "OnEnter")
        local lines = {}
        for index, line in ipairs(client.tooltipLines) do
            lines[index] = line[1]
        end
        return table.concat(lines, "\n")
    end

    before_each(function()
        start()
    end)

    it("are counted on the bar, red when there are few", function()
        local text = Addon.bar.own.symbols
        carry(45)
        assert.is_truthy(text.text:find("45", 1, true))
        assert.is_nil(text.text:find("|cff", 1, true))
        assert.is_truthy(tooltip():find("Symbols of Kings: 45", 1, true))
        carry(3)
        assert.is_truthy(text.text:find("|cffff4d4d3|r", 1, true))
    end)

    it("count for who knows only a later rank of a greater blessing", function()
        start({ known = { MIGHT, 25916 } })
        carry(45)
        assert.is_truthy(Addon.bar.own.symbols.text:find("45", 1, true))
    end)

    it("are left out for who knows no greater blessing", function()
        start({ known = { MIGHT } })
        carry(3)
        assert.are.equal("", Addon.bar.own.symbols.text)
        assert.is_nil(tooltip():find("Symbols", 1, true))
        client.resting = true
        client:fire("PLAYER_UPDATE_RESTING"):advance(0.5)
        assert.is_nil(up())
    end)

    it("are not needed with Reagent Economy: no count, toast or purchase, and the greater blessing casts", function()
        start({ known = { MIGHT, GREATER_MIGHT } })
        local member = { level = 60 }
        carry(0)
        assert.is_nil(Addon:CastFor("might", member, true))
        client.known[1225503] = true
        client:fire("SPELLS_CHANGED"):advance(0.5)
        assert.is_truthy(Addon:CastFor("might", member, true))
        assert.are.equal("", Addon.bar.own.symbols.text)
        settings.buySymbols, client.resting = true, true
        client:shop({ { id = SYMBOL, price = 3000 } })
        assert.are.same({}, client.bought)
        assert.is_nil(up())
    end)

    it("bring a toast in a town when there are few, also outside a group and on a mount", function()
        client:slash("bar group")
        carry(19)
        assert.is_nil(up(), "nowhere to buy them")
        client.resting, client.mounted = true, true
        client:fire("PLAYER_UPDATE_RESTING"):advance(0.5)
        assert.are.equal("Symbols of Kings: 19", up().title)
        assert.are.equal("A reagent vendor sells them.", up().text)
        assert.are.equal("Click: the way to the nearest one.", up().hint)
        carry(20)
        assert.is_nil(up())
        finish()
        settings.symbolsLow = 30
        client:advance(65)
        assert.are.equal("Symbols of Kings: 20", up().title)
    end)

    it("turn red at the number you set", function()
        carry(45)
        local page =
            LibStub("AceConfigRegistry-3.0"):GetOptionsTable("Lightwork", "dialog", "test-1").args.modules.args.Symbols
        page.args.symbolsLow.set({ "symbolsLow" }, 50)
        client:advance(0.5)
        assert.is_truthy(Addon.bar.own.symbols.text:find("|cffff4d4d45|r", 1, true))
    end)

    it("are nowhere with the module off, but greater blessings still need them", function()
        settings.buySymbols = true
        client.resting = true
        carry(3)
        assert.is_table(up())
        Addon:SetModuleOn("Symbols", false)
        client:advance(1)
        assert.is_nil(up())
        assert.are.equal("", Addon.bar.own.symbols.text)
        assert.is_nil(tooltip():find("Symbols", 1, true))
        client:run(Addon.bar.own.rest, "OnClick", "LeftButton")
        assert.is_nil(client.wentTo)
        client:shop({ { id = SYMBOL, price = 3000 } })
        assert.are.same({}, client.bought)
        carry(0)
        assert.is_nil(Addon:CastFor("might", { level = 60 }, true))
        carry(1)
        assert.is_truthy(Addon:CastFor("might", { level = 60 }, true))
        Addon:SetModuleOn("Symbols", true)
        client:advance(1)
        assert.is_truthy(Addon.bar.own.symbols.text:find("1", 1, true))
        assert.are.same({}, client.errors)
    end)

    it("bring it not in a flight, dead, or switched off, and not every five minutes", function()
        carry(1)
        client.resting = true
        client.onTaxi = true
        client:advance(6)
        assert.is_nil(up())
        client.onTaxi, client.units.player.dead = false, true
        client:advance(6)
        assert.is_nil(up())
        client.units.player.dead = nil
        settings.remindSymbols = false
        client:advance(6)
        assert.is_nil(up())
        settings.remindSymbols = true
        client:advance(6)
        assert.is_table(up())
        finish()
        client:advance(600)
        assert.is_nil(up())
    end)

    describe("the way to a vendor", function()
        ---The names of the vendors the way was asked to.
        local function names()
            local byName = {}
            for _, spot in ipairs(client.wentTo[2]) do
                byName[spot[4]] = true
            end
            return byName
        end

        it("is by the route addon chosen on the module's page", function()
            local option =
                LibStub("AceConfigRegistry-3.0"):GetOptionsTable("Lightwork", "dialog", "test-1").args.modules.args.Symbols.args.route
            assert.are.equal("select", option.type)
            assert.are.equal("auto", client.routeChoice("Lightwork"))
            option.set({}, "tomtom")
            assert.are.equal("tomtom", client.routeChoice("Lightwork"))
            assert.are.equal("tomtom", Addon:GetModule("Symbols").db.profile.route)
        end)

        it("is shown at a click on the toast", function()
            client.resting = true
            carry(3)
            assert.is_nil(client.wentTo)
            up().OnClick()
            assert.are.equal("Lightwork", client.wentTo[1])
            assert.is_true(names()["Owen Vaughn"])
        end)

        it("is shown at a left-click on the bar's count, which says so", function()
            carry(45)
            assert.is_truthy(tooltip():find("Left-click: the way to the nearest vendor of Symbols of Kings.", 1, true))
            client:run(Addon.bar.own.rest, "OnClick", "LeftButton")
            assert.is_table(client.wentTo)
            assert.is_nil(Addon.window and Addon.window.frame:IsShown() or nil)
        end)

        it("is not for who uses no symbols", function()
            start({ known = { MIGHT } })
            assert.is_nil(tooltip():find("Left-click", 1, true))
            client:run(Addon.bar.own.rest, "OnClick", "LeftButton")
            assert.is_nil(client.wentTo)
        end)

        it("goes to your faction's vendors and the neutral ones", function()
            client.faction = "Horde"
            client:run(Addon.bar.own.rest, "OnClick", "LeftButton")
            assert.is_true(names()["Horthus"])
            assert.is_true(names()["Vi'el"])
            assert.is_nil(names()["Owen Vaughn"])
        end)

        for name, era in pairs({ Forever = false, Era = true }) do
            it("knows spots on the map: " .. name, function()
                start({ era = era })
                client:run(Addon.bar.own.rest, "OnClick", "LeftButton")
                assert.is_true(#client.wentTo[2] >= 10)
                for _, spot in ipairs(client.wentTo[2]) do
                    assert.is_true(spot[1] > 0 and spot[2] > 0 and spot[2] < 1 and spot[3] > 0 and spot[3] < 1, spot[4])
                end
            end)
        end
    end)

    for name, era in pairs({ Forever = false, Era = true }) do
        describe("at a vendor: " .. name, function()
            before_each(function()
                start({ era = era })
                settings.buySymbols = true
                carry(5)
            end)

            it("are bought up to the number you set, a stack at a time", function()
                client:shop({ { id = WATER, price = 10 }, { id = SYMBOL, price = 3000 } })
                assert.are.same({ { 2, 20 }, { 2, 15 } }, client.bought)
                assert.is_true(client:printedContains("Buying 35 Symbols of Kings for 105000c"))
                assert.are.same({}, client.errors)
            end)

            it("are not bought unless you asked, nor with enough of them", function()
                settings.buySymbols = false
                client:shop({ { id = SYMBOL, price = 3000 } })
                assert.are.same({}, client.bought)
                settings.buySymbols = true
                carry(40)
                client:shop({ { id = SYMBOL, price = 3000 } })
                assert.are.same({}, client.bought)
            end)

            it("are bought as far as your gold and the vendor's stock go", function()
                client.money = 10000
                client:shop({ { id = SYMBOL, price = 3000 } })
                assert.are.same({ { 1, 3 } }, client.bought)
                client.money = 1000000
                client:shop({ { id = SYMBOL, price = 15000, stackCount = 5, stock = 2 } })
                assert.are.same({ { 1, 10 } }, client.bought)
                client.money = 100
                client:shop({ { id = SYMBOL, price = 3000 } })
                assert.are.same({}, client.bought)
            end)

            it("are bought only for gold, and by who can use them", function()
                client:shop({ { id = WATER, price = 10 } })
                client:shop({ { id = SYMBOL, price = 0, tokens = true } })
                client:shop({ { id = SYMBOL, price = 3000, locked = true } })
                client:shop({ { id = SYMBOL, price = 3000, unloaded = true } })
                assert.are.same({}, client.bought)
                client.known[GREATER_MIGHT] = nil
                client:shop({ { id = SYMBOL, price = 3000 } })
                assert.are.same({}, client.bought)
            end)
        end)
    end

    describe("of Divinity, for Divine Intervention", function()
        local INTERVENTION, DIVINITY = 19752, 17033
        local function carryDivinity(count)
            client.items[DIVINITY] = count
            client:fire("BAG_UPDATE_DELAYED"):advance(0.5)
        end
        local function args()
            local config = LibStub("AceConfigRegistry-3.0"):GetOptionsTable("Lightwork", "dialog", "test-1")
            return config.args.modules.args.Symbols.args
        end

        before_each(function()
            start({ known = { MIGHT, INTERVENTION } })
        end)

        it("bring a toast in a town when there is none, until there is one", function()
            carryDivinity(0)
            assert.is_nil(up(), "nowhere to buy it")
            client.resting = true
            client:fire("PLAYER_UPDATE_RESTING"):advance(0.5)
            assert.are.equal("No symbol for Divine Intervention", up().title)
            up().OnClick()
            assert.are.equal("Lightwork", client.wentTo[1])
            carryDivinity(1)
            assert.is_nil(up())
        end)

        it("bring none for who lacks the spell, or wants no toast", function()
            client.known[INTERVENTION] = nil
            client.resting = true
            carryDivinity(0)
            assert.is_nil(up())
            client.known[INTERVENTION] = true
            settings.remindDivinity = false
            client:advance(6)
            assert.is_nil(up())
        end)

        it("are not needed with Reagent Economy", function()
            client.known[Addon.REAGENT_ECONOMY] = true
            settings.buyDivinity = true
            client.resting = true
            carryDivinity(0)
            assert.is_nil(up())
            client:shop({ { id = DIVINITY, price = 2000 } })
            assert.are.same({}, client.bought)
            assert.is_true(args().buyDivinity.hidden())
        end)

        it("are bought up to the number you set, once you ask", function()
            client:shop({ { id = DIVINITY, price = 2000 } })
            assert.are.same({}, client.bought)
            settings.buyDivinity, settings.divinityTo = true, 2
            client:shop({ { id = DIVINITY, price = 2000 } })
            assert.are.same({ { 1, 2 } }, client.bought)
            assert.is_true(client:printedContains("Buying symbols for Divine Intervention: 2, for 4000c"))
            assert.are.equal("Symbols for Divine Intervention bought: 2", up().title)
            client.known[INTERVENTION] = nil
            client:shop({ { id = DIVINITY, price = 2000 } })
            assert.are.same({}, client.bought)
        end)

        it("leave what is left of your gold for the Symbols of Kings", function()
            client.known[GREATER_MIGHT] = true
            settings.buyDivinity, settings.buySymbols = true, true
            client.money = 8000
            client:shop({ { id = SYMBOL, price = 3000 }, { id = DIVINITY, price = 2000 } })
            assert.are.same({ { 2, 2 }, { 1, 1 } }, client.bought)
        end)

        it("have options for who has the spell", function()
            assert.is_false(args().remindDivinity.hidden())
            assert.are.equal("Say when I have none for Divine Intervention", args().remindDivinity.name())
            assert.are.equal("Buy those for Divine Intervention too", args().buyDivinity.name())
            client.known[INTERVENTION] = nil
            for _, key in ipairs({ "remindDivinity", "buyDivinity", "divinityTo" }) do
                assert.is_true(args()[key].hidden(), key)
            end
        end)
    end)

    it("are nothing to who is no paladin", function()
        start({ class = "MAGE" })
        client.resting = true
        client:shop({ { id = SYMBOL, price = 3000 } })
        assert.are.same({}, client.bought)
        assert.are.equal("", Addon.bar.own.symbols.text)
        assert.are.same({}, client.errors)
    end)
end)
