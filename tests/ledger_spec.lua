-- The ledger of the blessings you gave (Modules/Ledger).

local MIGHT, GREATER_MIGHT, WISDOM, JUDGEMENT = 19740, 25782, 19742, 20271

describe("the ledger", function()
    local client, module, toast

    local function login()
        client = NewClient({ known = { MIGHT, WISDOM, GREATER_MIGHT } }):login()
        module = client.Addon:GetModule("Ledger")
        toast = nil
        local Show = client.Addon.toasts.Show
        client.Addon.toasts.Show = function(toaster, info)
            if info.key == "remind:ledger" then toast = info end
            return Show(toaster, info)
        end
        client:group({
            { name = "Bo", surname = "Wall", class = "WARRIOR" },
            { name = "Cy", surname = "Axe", class = "WARRIOR" },
            { name = "Wyn", surname = "Far", class = "MAGE" },
        })
    end
    local function bless(target, spell, sent)
        client:fire("UNIT_SPELLCAST_SENT", "player", target, "cast", sent or spell)
        client:fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", spell)
    end
    local function args()
        local config = LibStub("AceConfigRegistry-3.0"):GetOptionsTable("Lightwork", "dialog", "test-1")
        return config.args.modules.args.Ledger.args
    end
    local function book()
        return args().book.name()
    end
    ---The ledger's toast. The one that is up may be another, so all that go to the toaster are caught.
    local function up()
        return toast
    end

    before_each(login)

    it("counts what you give, by kind and by whom", function()
        bless("Wyn Far", WISDOM)
        bless("Bo Wall", MIGHT)
        bless("Bo Wall", MIGHT)
        local ledger = module:Ledger()
        assert.are.equal(3, ledger.count)
        assert.are.equal(0, ledger.symbols)
        assert.are.same({ wisdom = 1, might = 2 }, ledger.kinds)
        assert.are.same({ count = 2, class = "WARRIOR" }, ledger.people["Bo Wall"])
        assert.are.same({ "Bo Wall", "Wyn Far" }, module:Most())
    end)

    it("counts a greater blessing for everybody of the class in sight, and its Symbol of Kings", function()
        bless("Bo Wall", GREATER_MIGHT)
        local ledger = module:Ledger()
        assert.are.equal(2, ledger.count)
        assert.are.equal(1, ledger.symbols)
        assert.are.equal(1, ledger.people["Cy Axe"].count)
        client.units.party2.dead = true
        client:advance(6)
        client.known[1225503] = true -- Reagent Economy
        bless("Bo Wall", GREATER_MIGHT)
        assert.are.equal(3, ledger.count)
        assert.are.equal(1, ledger.symbols)
    end)

    it("counts who is not in the group without a name, and you neither", function()
        bless("Some One", MIGHT)
        bless(client.Addon.player, MIGHT)
        bless(nil, MIGHT)
        bless(SECRET, MIGHT)
        assert.are.equal(4, module:Ledger().count)
        assert.are.same({}, module:Ledger().people)
    end)

    it("counts no other spell, nor what others cast, nor what the game hides", function()
        bless("Bo Wall", JUDGEMENT)
        bless("Bo Wall", SECRET)
        client:fire("UNIT_SPELLCAST_SENT", "party1", "Wyn Far", "cast", MIGHT)
        client:fire("UNIT_SPELLCAST_SUCCEEDED", "party1", "cast", MIGHT)
        assert.are.equal(0, module:Ledger().count)
        bless("Bo Wall", MIGHT, JUDGEMENT)
        assert.are.equal(1, module:Ledger().count, "sent something else: nobody's name")
        assert.are.same({}, module:Ledger().people)
        assert.are.same({}, client.errors)
    end)

    it("is in the options, and stays when the settings are reset", function()
        assert.is_truthy(book():find(client.Addon.L.LEDGER_EMPTY, 1, true))
        assert.is_true(args().tell.disabled())
        bless("Bo Wall", GREATER_MIGHT)
        assert.is_truthy(book():find("Blessings: 2", 1, true))
        assert.is_truthy(book():find("Bo", 1, true))
        client.Addon:ResetModule(module)
        assert.are.equal(2, module:Ledger().count)
        args().clear.func()
        assert.are.equal(0, module:Ledger().count)
        assert.is_truthy(book():find(client.Addon.L.LEDGER_EMPTY, 1, true))
    end)

    it("tells the group when you press the button, or only you", function()
        bless("Bo Wall", GREATER_MIGHT)
        client.said = {}
        args().tell.func()
        client:advance(1)
        local text, channel = unpack(client.said[1])
        assert.are.equal("PARTY", channel)
        assert.is_truthy(text:find("Blessings I gave: 2. Symbols of Kings: 1. Most to: Bo (1), Cy (1)", 1, true))
        client:group({})
        client.printed = {}
        args().tell.func()
        assert.are.equal(1, #client.printed)
    end)

    it("gives a toast at a round number, after the fight, and its click opens the ledger", function()
        module:Ledger().count = 99
        client:combat(true)
        bless("Bo Wall", GREATER_MIGHT)
        assert.is_nil(up())
        client:combat(false)
        client:advance(6)
        assert.is_truthy(up().title:find("100", 1, true))
        up().OnClick()
        assert.is_table(LibStub("AceConfigDialog-3.0").OpenFrames.Lightwork)
        assert.are.same({}, client.errors)
    end)

    it("goes on with every so many after the last round number", function()
        module:Ledger().count = 14999
        bless("Bo Wall", MIGHT)
        assert.is_truthy(up().title:find("15000", 1, true))
    end)

    it("gives none when you want no toasts", function()
        for _, off in ipairs({ module.db.profile, client.Addon.db.profile }) do
            local key = off == module.db.profile and "milestones" or "remindOn"
            off[key] = false
            module:Ledger().count = 99
            bless("Bo Wall", MIGHT)
            assert.is_nil(up())
            assert.are.equal(key == "remindOn", args().milestones.disabled())
            off[key] = true
        end
    end)

    it("forgets who had the least when there are very many", function()
        local people = module:Ledger().people
        for index = 1, 300 do
            people["Player" .. index] = { count = index, class = "MAGE" }
        end
        client.Addon:SetModuleOn("Ledger", false)
        client.Addon:SetModuleOn("Ledger", true)
        assert.is_nil(people.Player100)
        assert.is_table(people.Player101)
    end)
end)
