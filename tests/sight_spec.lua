-- Who could not be blessed for something stood in between (Core/Sight.lua): the others go first.

local ME = "Aldo Dawn"
local MIGHT = 19740

describe("a player out of sight", function()
    local client, Addon, bar

    before_each(function()
        client = NewClient({ known = { MIGHT } }):login()
        Addon = client.Addon
        bar = Addon.bar
        client.bindings = { CAMERAZOOMIN = "MOUSEWHEELUP" }
        Addon.db.profile.soloAssign = false
        client:group({
            { name = "Ann", surname = "Oak", class = "WARRIOR" },
            { name = "Bea", surname = "Oak", class = "WARRIOR" },
            { name = "Cid", surname = "Oak", class = "ROGUE" },
        })
        Addon:SetBlessing(ME, "WARRIOR", "might")
        client:advance(1)
    end)
    ---The name of who the key blesses now.
    local function onKey()
        local unit = bar.bless.attributes.unit
        return unit and client.units[unit].name
    end
    local function press()
        client:run(bar.bless, "PreClick", "LeftButton", true)
    end
    local function fail(message)
        client:fire("UI_ERROR_MESSAGE", 50, message or SPELL_FAILED_LINE_OF_SIGHT):advance(0.5)
    end
    ---The unit of a member of the group.
    local function unitOf(name)
        for token, unit in pairs(client.units) do
            if unit.name == name then return token end
        end
    end

    it("comes after the others of their class, and is tried again when those are done", function()
        local first = onKey()
        press()
        fail()
        local second = onKey()
        assert.are_not.equal(first, second)
        client:buff(unitOf(second), MIGHT, 300):advance(1)
        assert.are.equal(first, onKey())
        client:buff(unitOf(second), MIGHT):advance(12)
        assert.are.equal(first, onKey(), "in sight again, as far as we know")
        assert.are.same({}, client.errors)
    end)

    it("comes after other classes too", function()
        Addon:SetBlessing(ME, "ROGUE", "might")
        client:advance(1)
        local first = onKey()
        press()
        fail()
        press()
        fail()
        assert.are_not.equal(first, onKey())
        assert.are.equal("Cid", onKey())
    end)

    it("is not who another error is about", function()
        local first = onKey()
        press()
        fail("Not enough mana")
        assert.are.equal(first, onKey())
        client:advance(3)
        fail()
        assert.are.equal(first, onKey(), "a cast of something else")
    end)

    it("leaves the scroll wheel to the game for a while", function()
        Addon.db.profile.bar, Addon.db.profile.borrow = "always", "wheel"
        client:buff(unitOf("Bea"), MIGHT, 300)
        Addon:ApplySettings()
        client:advance(1)
        client:press("MOUSEWHEELUP")
        fail()
        client:advance(4)
        assert.is_nil(client.overrides.MOUSEWHEELUP)
        client:advance(10)
        assert.is_not_nil(client.overrides.MOUSEWHEELUP)
    end)
end)
