-- Another paladin addon beside this one: which of the two to keep (Core/Rivals.lua).

describe("another paladin addon", function()
    local client

    ---@param opts table NewClient's
    local function start(opts)
        client = NewClient(opts):login()
    end
    ---Whether the popup is up.
    local function asks()
        return client.popup ~= nil and client.popup.shown
    end

    it("is not asked about when there is none", function()
        start({})
        assert.is_false(asks())
    end)

    it("is asked about by its title, with or without ElvUI", function()
        for _, elvui in ipairs({ false, true }) do
            start({ elvui = elvui, addons = { PPForever = "PP |cffffffffForever|r" } })
            assert.is_true(asks())
            assert.is_truthy(client.popup.said:find("Lightwork and PP |cffffffffForever|r both", 1, true))
            assert.are.equal("Lightwork", client.popup.info.button1)
            assert.are.equal("PP |cffffffffForever|r", client.popup.info.button2)
            assert.are.equal("Both", client.popup.info.button3)
            assert.are.same({}, client.errors)
        end
    end)

    it("is asked about when it is Kadmai's Lightsworn, which hands out blessings too", function()
        start({ addons = { Lightsworn = "Lightsworn" } })
        assert.is_true(asks())
        assert.are.equal("Lightsworn", client.popup.info.button2)
    end)

    it("is not asked about when you are no paladin: it may be there for your own buffs", function()
        start({ class = "PRIEST", addons = { PPForever = "PP Forever" } })
        assert.is_false(asks())
    end)

    it("goes off for this character when you keep this one, and the interface reloads", function()
        start({ addons = { PPForever = "PP Forever" } })
        client:choose(1)
        assert.are.same({ { "PPForever", UnitGUID("player") } }, client.disabled)
        assert.are.equal(1, client.reloads)
    end)

    it("stays when you keep that one, and this one goes off", function()
        start({ addons = { PallyPower = "PallyPower" } })
        client:choose(2)
        assert.are.same({ { "Lightwork", UnitGUID("player") } }, client.disabled)
        assert.are.equal(1, client.reloads)
    end)

    it("is not asked about again when you keep both, though another one is", function()
        start({ addons = { PPForever = "PP Forever" } })
        client:choose(3)
        assert.are.same({}, client.disabled)
        assert.are.equal(0, client.reloads)
        client:logout()
        start({ saved = Saved(), addons = { PPForever = "PP Forever" } })
        assert.is_false(asks())
        start({ saved = Saved(), addons = { PPForever = "PP Forever", HolyOrders = "HolyOrders" } })
        assert.is_true(asks())
        assert.are.equal("HolyOrders", client.popup.info.button2)
    end)

    it("is not chosen by Escape or by another popup that takes its place", function()
        start({ addons = { PPForever = "PP Forever" } })
        assert.is_nil(client.popup.info.hideOnEscape)
        assert.is_nil(client.popup.info.OnCancel, "the game calls it then too")
    end)
end)
