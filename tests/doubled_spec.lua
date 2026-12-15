-- Another paladin runs the aura you do (Core/Remind.lua): a toast says who, as long as it lasts.

local MIGHT, DEVOTION, RETRIBUTION = 19740, 465, 7294

describe("an aura run twice", function()
    local client, Addon, engine

    before_each(function()
        client = NewClient({ known = { MIGHT, DEVOTION, RETRIBUTION } }):login()
        Addon = client.Addon
        engine = LibStub("LibCheers-1.0").engine
        Addon.db.profile.soloAssign = false
        Addon.db.profile.remindBless = false
        client:group({ { name = "Bo", surname = "Far", class = "PALADIN" } })
        client:buff("player", DEVOTION, 0)
    end)
    ---The toast that is up and not fading.
    local function up()
        local entry = engine.current
        return entry and not engine.fadeStart and entry.info or nil
    end
    ---Bo runs an aura, cast by Bo or by somebody else.
    local function bo(spellID, source)
        client.units.party1.sources = { [spellID] = source or "party1" }
        client.units.party1.buffs = {}
        client:buff("party1", spellID, 0):advance(1)
    end

    it("names the other paladin who runs yours, until one of you changes", function()
        bo(DEVOTION)
        assert.are.equal("Devotion Aura twice", up().title)
        assert.are.equal("Also from Bo", up().text)
        bo(RETRIBUTION)
        assert.is_nil(up())
        bo(DEVOTION)
        client:buff("player", DEVOTION, nil):buff("player", RETRIBUTION, 0):advance(1)
        assert.is_nil(up(), "you changed")
        assert.are.same({}, client.errors)
    end)

    it("leaves out yours that reaches them", function()
        bo(DEVOTION, "player")
        assert.is_nil(up())
    end)

    it("can be switched off", function()
        Addon.db.profile.remindDoubled = false
        bo(DEVOTION)
        assert.is_nil(up())
    end)
end)
