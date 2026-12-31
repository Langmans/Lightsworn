-- The key for Divine Shield and then Hearthstone (Modules/Rescues/Escape.lua).

local SHIELD, SHIELD_2, HEARTHSTONE = 642, 1020, 6948

describe("the way home", function()
    local client, module

    local function login(opts)
        opts = opts or {}
        opts.known = opts.known or { 19740, SHIELD, SHIELD_2 }
        client = NewClient(opts)
        client.items = opts.items or { [HEARTHSTONE] = 1 }
        client:login()
        module = client.Addon:GetModule("Rescues")
    end
    local function macro()
        return module.escape:GetAttribute("macrotext")
    end
    local function press()
        client.printed = {}
        client:run(module.escape, "PreClick", "LeftButton", true)
        client:run(module.escape, "PreClick", "LeftButton", false)
        return client.printed[1]
    end
    ---The Hearthstone goes on cooldown.
    local function used(seconds)
        client.itemCooldowns[HEARTHSTONE] = { client.time, seconds }
        client:advance(6)
    end
    local function args()
        local config = LibStub("AceConfigRegistry-3.0"):GetOptionsTable("Lightwork", "dialog", "test-1")
        return config.args.modules.args.Rescues.args
    end

    it("casts Divine Shield, and with the next press Hearthstone", function()
        login()
        assert.are.equal("/castsequence reset=15 Divine Shield, item:6948", macro())
        assert.is_nil(press())
        assert.are.same({}, client.errors)
    end)

    it("keeps the shield while Hearthstone is on cooldown, and says for how long", function()
        login()
        used(1800)
        assert.is_nil(macro())
        assert.is_truthy(press():find("29m", 1, true))
        client:advance(1800)
        assert.is_string(macro())
        assert.is_nil(press())
    end)

    it("is not taken in by the global cooldown", function()
        login()
        used(1.5)
        assert.is_string(macro())
    end)

    it("does nothing without a Hearthstone", function()
        login({ items = {} })
        assert.is_nil(macro())
        assert.is_truthy(press():find(client.Addon.L.ESCAPE_NO_STONE, 1, true))
    end)

    it("keeps what it had in a fight, in which the game hides the cooldown", function()
        login()
        client:combat(true)
        client.itemCooldowns[HEARTHSTONE] = { SECRET, SECRET }
        client:advance(6)
        assert.is_string(macro())
        assert.is_nil(press())
        assert.are.same({}, client.errors)
    end)

    it("is made after a fight in which you reloaded", function()
        client = NewClient({ known = { 19740, SHIELD } })
        client.items = { [HEARTHSTONE] = 1 }
        client.inCombat = true
        client:login()
        module = client.Addon:GetModule("Rescues")
        client:advance(6)
        assert.is_nil(module.escape)
        client:combat(false)
        client:advance(1)
        assert.is_string(macro())
    end)

    it("is not for who has no Divine Shield, or with the module off", function()
        login({ known = { 19740 } })
        assert.is_nil(module.escape)
        assert.is_true(args().escape.hidden())
        login()
        client.Addon:SetModuleOn("Rescues", false)
        assert.is_nil(macro())
        assert.is_nil(press())
    end)

    it("has a key, and says where it takes you and whether the shield lasts", function()
        login()
        args().escape.set({}, "CTRL-H")
        assert.are.equal("CTRL-H", GetBindingKey(module.ESCAPE_COMMAND))
        assert.is_false(args().escape.hidden())
        assert.is_truthy(args().home.name():find("Goldshire", 1, true))
        assert.is_nil(args().home.name():find(client.Addon.L.ESCAPE_SHORT, 1, true))
        login({ known = { 19740, SHIELD } })
        assert.is_truthy(args().home.name():find(client.Addon.L.ESCAPE_SHORT, 1, true))
    end)
end)
