-- The macros for spells that help somebody in need (Modules/Hands).

local BOP, FREEDOM, SACRIFICE, LAY, PURIFY, CLEANSE = 1022, 1044, 6940, 633, 1152, 4987
local FIRST = "/cast [@mouseover,help,nodead][help,nodead]"

describe("helping hands", function()
    local client, module

    local function login(opts)
        opts = opts or {}
        opts.known = opts.known or { BOP, FREEDOM, SACRIFICE, LAY, PURIFY, CLEANSE }
        client = NewClient(opts)
        client:login():advance(30)
        module = client.Addon:GetModule("Hands")
        return client
    end
    local function args()
        local config = LibStub("AceConfigRegistry-3.0"):GetOptionsTable("Lightwork", "dialog", "test-1")
        return config.args.modules.args.Hands.args
    end
    local function body(name)
        local index = GetMacroIndexByName("Lightwork " .. name)
        return index > 0 and client.macroSlots[index].body or nil
    end
    local function make(key)
        args()[key .. "Macro"].func()
    end
    local function choose(key, mode)
        args()[key].set({ key }, mode)
    end
    local function group(raid)
        client
            :group({
                { name = "Tia", class = "WARRIOR", role = "TANK" },
                { name = "Eve", class = "PRIEST" },
                { name = "Dru", class = "DRUID", role = "HEALER" },
                { name = "Mag", class = "MAGE" },
            }, raid)
            :advance(30)
    end

    it("casts on the mouse, then your friendly target, then the tank", function()
        login()
        group()
        make("layOnHands")
        assert.are.equal("#showtooltip Lay on Hands\n" .. FIRST .. "[@party1,help,nodead] Lay on Hands", body("Lay"))
        assert.are.equal("Lightwork Lay", client.pickedMacro)
    end)

    it("casts on a healer: who has the role, and a priest of whom nobody tells", function()
        login()
        group()
        make("protection")
        assert.is_truthy(
            body("BoP"):find(FIRST .. "[@party2,help,nodead][@party3,help,nodead] Blessing of Protection", 1, true)
        )
    end)

    it("goes by what a player's addon says", function()
        login()
        group()
        client:spec("Eve", 1, "DAMAGER"):advance(5)
        client:spec("Dru", 1, "TANK"):advance(5)
        make("protection")
        make("layOnHands")
        assert.are.equal(FIRST .. " Blessing of Protection", body("BoP"):match("\n(.*)"))
        assert.are.equal(
            FIRST .. "[@party1,help,nodead][@party3,help,nodead] Lay on Hands",
            body("Lay"):match("\n(.*)")
        )
    end)

    it("takes the player when they tank, but not for what can't be cast on yourself", function()
        login()
        group()
        client:respec("TANK"):advance(5)
        make("freedom")
        make("sacrifice")
        assert.is_truthy(body("BoF"):find("[@player,help,nodead][@party1,help,nodead]", 1, true))
        assert.are.equal(FIRST .. "[@party1,help,nodead] Blessing of Sacrifice", body("Sac"):match("\n(.*)"))
        assert.is_nil(args().sacrifice.values.self)
        assert.is_string(args().freedom.values.self)
    end)

    it("takes the best spell you know, and yourself for it", function()
        login()
        make("cleanse")
        assert.are.equal("#showtooltip Cleanse\n" .. FIRST .. "[@player,help,nodead] Cleanse", body("Dispel"))
        login({ known = { PURIFY } })
        make("cleanse")
        assert.are.equal("#showtooltip Purify\n" .. FIRST .. "[@player,help,nodead] Purify", body("Dispel"))
    end)

    it("follows your choice, also in the macro you have already", function()
        login()
        group()
        make("layOnHands")
        choose("layOnHands", "attacked")
        assert.is_truthy(body("Lay"):find("[@targettarget,help,nodead] Lay", 1, true))
        choose("layOnHands", "nobody")
        assert.are.equal(FIRST .. " Lay on Hands", body("Lay"):match("\n(.*)"))
        assert.is_nil(body("BoP"))
    end)

    it("follows the group, after a fight when in one, and skips who is offline", function()
        login()
        group()
        make("layOnHands")
        client:combat(true)
        client:group({ { name = "Eve", class = "PRIEST" }, { name = "Tia", class = "WARRIOR", role = "TANK" } })
        client:advance(5)
        assert.is_truthy(body("Lay"):find("@party1", 1, true))
        client:combat(false):advance(5)
        assert.is_truthy(body("Lay"):find("@party2", 1, true))
        client:group({ { name = "Tia", class = "WARRIOR", role = "TANK", offline = true } }):advance(30)
        assert.are.equal(FIRST .. " Lay on Hands", body("Lay"):match("\n(.*)"))
        assert.are.same({}, client.errors)
    end)

    it("puts in as many as fit", function()
        login()
        local tanks = {}
        for index = 1, 20 do
            tanks[index] = { name = "T" .. index, class = "WARRIOR", role = "TANK" }
        end
        client:group(tanks, true):advance(30)
        make("layOnHands")
        assert.is_true(#body("Lay") <= 255)
        assert.is_truthy(body("Lay"):find("Lay on Hands$"))
    end)

    it("shows who it would be now", function()
        login()
        assert.is_truthy(args().layOnHandsNow.name():find("Nobody", 1, true))
        group()
        assert.is_truthy(args().layOnHandsNow.name():find("Tia", 1, true))
        assert.is_truthy(args().protectionNow.name():find("Eve, Dru", 1, true))
        assert.are.equal(" ", args().cleanseNow.name())
    end)

    it("shows only the spells you have", function()
        login({ known = { FREEDOM } })
        assert.is_true(args().layOnHands.hidden())
        assert.is_true(args().layOnHandsMacro.hidden())
        assert.is_true(args().layOnHandsNow.hidden())
        assert.are.equal("", args().layOnHands.name())
        assert.is_false(args().freedom.hidden())
        assert.are.equal("Blessing of Freedom", args().freedom.name())
    end)

    it("leaves the macros alone once it is off", function()
        login()
        group()
        make("layOnHands")
        client.Addon:SetModuleOn("Hands", false)
        local was = body("Lay")
        client:group({}):advance(30)
        assert.are.equal(was, body("Lay"))
        client.Addon:SetModuleOn("Hands", true)
        assert.are.equal(FIRST .. " Lay on Hands", body("Lay"):match("\n(.*)"))
        assert.is_true(module:IsEnabled())
    end)
end)
