-- The macros the options make for the action bar (Core/Macros.lua).

local MIGHT, INTERVENTION, REDEMPTION, SHIELD, HEARTHSTONE = 19740, 19752, 7328, 642, 6948
local EVE = { name = "Eve", class = "PRIEST" }
local BO = { name = "Bo", class = "PALADIN" }

describe("a macro for the action bar", function()
    local client

    local function login(opts)
        opts = opts or {}
        opts.known = opts.known or { MIGHT, INTERVENTION, REDEMPTION, SHIELD }
        client = NewClient(opts)
        client.items = { [HEARTHSTONE] = 1 }
        client:login():group({ EVE }):advance(30)
    end
    local function args()
        local config = LibStub("AceConfigRegistry-3.0"):GetOptionsTable("Lightwork", "dialog", "test-1")
        return config.args.modules.args.Rescues.args, config.args.bar.args.castBox.args
    end
    local function made(name)
        local index = GetMacroIndexByName(name)
        return index > 0 and client.macroSlots[index] or nil
    end

    it("clicks the button for a blessing, and hangs on the mouse", function()
        login()
        local _, bar = args()
        bar.keyMacro.func()
        local macro = made("Lightwork Bless")
        assert.are.equal("/click LightworkBless LeftButton 1\n/click LightworkBless LeftButton 0", macro.body)
        assert.is_number(macro.icon)
        assert.is_true(macro.character)
        assert.are.equal("Lightwork Bless", client.pickedMacro)
        client.pickedMacro = nil
        bar.keyMacro.func()
        assert.are.equal("Lightwork Bless", client.pickedMacro)
        assert.are.equal(1, client.macrosMade)
    end)

    it("clicks the button that resurrects, with the spell's icon", function()
        login()
        args().resurrectMacro.func()
        assert.are.equal(
            "#showtooltip Redemption\n/click LightworkResurrect LeftButton 1\n/click LightworkResurrect LeftButton 0",
            made("Lightwork Raise").body
        )
    end)

    it("holds the lines itself where the button has macro text, which a /click does not run", function()
        login()
        args().interveneMacro.func()
        args().escapeMacro.func()
        assert.are.equal(
            "#showtooltip Divine Intervention\n/cast [@party1,help,nodead] Divine Intervention",
            made("Lightwork DI").body
        )
        assert.are.equal(
            "#showtooltip item:6948\n/castsequence reset=15 Divine Shield, item:6948",
            made("Lightwork Home").body
        )
    end)

    it("keeps those lines up to date, and the player's own as they are", function()
        login()
        args().interveneMacro.func()
        local macro = made("Lightwork DI")
        macro.body = "#showtooltip\n/say Live!\n" .. macro.body:match("\n(.*)")
        client:group({ BO, EVE }):advance(30)
        assert.are.equal(
            "#showtooltip\n/say Live!\n/cast [@party2,help,nodead][@party1,help,nodead] Divine Intervention",
            macro.body
        )
        client:group({}):advance(30)
        assert.are.equal("#showtooltip\n/say Live!\n# Lightwork: not now", macro.body)
        client:group({ EVE }):advance(30)
        assert.is_truthy(macro.body:find("/cast [@party1", 1, true))
        macro.body = "/dance"
        client:group({ BO, EVE }):advance(30)
        assert.are.equal("/dance", macro.body)
    end)

    it("leaves room for what else is in the macro", function()
        local priests = {}
        for index = 1, 20 do
            priests[index] = { name = "P" .. index, class = "PRIEST" }
        end
        login()
        args().interveneMacro.func()
        client:group(priests, true):advance(30)
        assert.is_true(#made("Lightwork DI").body <= 255)
        assert.is_truthy(made("Lightwork DI").body:find("Divine Intervention$"))
    end)

    it("keeps the shield while Hearthstone is on cooldown, and changes nothing in a fight", function()
        login()
        args().escapeMacro.func()
        local macro = made("Lightwork Home")
        client:combat(true)
        client.itemCooldowns[HEARTHSTONE] = { client.time, 600 }
        client:advance(6)
        assert.is_truthy(macro.body:find("castsequence", 1, true))
        client:combat(false)
        client:advance(3)
        assert.are.equal("#showtooltip item:6948\n# Lightwork: not now", macro.body)
        assert.are.same({}, client.errors)
    end)

    it("goes among the general ones when yours are full, and says so when there is no room at all", function()
        login()
        for index = 1, 18 do
            CreateMacro("Mine " .. index, 1, "", true)
        end
        args().escapeMacro.func()
        assert.is_false(made("Lightwork Home").character)
        for index = 1, 120 do
            CreateMacro("General " .. index, 1, "", false)
        end
        client.pickedMacro, client.printed = nil, {}
        args().interveneMacro.func()
        assert.is_nil(made("Lightwork DI"))
        assert.is_nil(client.pickedMacro)
        assert.is_truthy(client.printed[1]:find("no room", 1, true))
    end)

    it("goes among the general ones when you want that", function()
        login()
        client.Addon.db.profile.macrosGeneral = true
        args().escapeMacro.func()
        assert.is_false(made("Lightwork Home").character)
        assert.are.equal("Lightwork Home", client.pickedMacro)
    end)

    it("stays as it is for a character without the spell, who shares the general ones", function()
        login({ known = {} })
        local bodies = {
            ["Lightwork DI"] = "/cast [@party1,help,nodead] Divine Intervention",
            ["Lightwork Home"] = "/castsequence reset=15 Divine Shield, item:6948",
            ["Lightwork Lay"] = "/cast [@mouseover,help,nodead][help,nodead] Lay on Hands",
        }
        for name, body in pairs(bodies) do
            CreateMacro(name, 1, body, false)
        end
        client:group({ BO, EVE }):advance(30)
        client.Addon:GetModule("Rescues").escapeMacro:Update()
        for name, body in pairs(bodies) do
            assert.are.equal(body, made(name).body)
        end
    end)

    it("is not made in a fight, also when it began with the options open", function()
        login()
        assert.is_false(args().escapeMacro.disabled())
        client:combat(true)
        assert.is_true(args().escapeMacro.disabled())
        args().escapeMacro.func()
        assert.is_nil(made("Lightwork Home"))
    end)

    it("is offered to who has a use for it", function()
        login({ class = "WARRIOR", known = {} })
        for _, name in ipairs({ "interveneMacro", "resurrectMacro", "escapeMacro" }) do
            assert.is_true(args()[name].hidden(), name)
        end
    end)

    it("has a name the game takes", function()
        login()
        local rescues, bar = args()
        for _, option in ipairs({ bar.keyMacro, rescues.interveneMacro, rescues.resurrectMacro, rescues.escapeMacro }) do
            option.func()
            assert.is_true(#client.pickedMacro <= 16, client.pickedMacro)
        end
    end)
end)
