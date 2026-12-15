-- A tank with Salvation loses the boss (Core/Remind.lua): a toast says who has it and from whom. Classic
-- Era only, where Salvation is.

local SALVATION, GREATER_SALVATION, MIGHT = 1038, 25895, 19740

describe("a tank with Salvation", function()
    local client, Addon, engine

    local function start(opts)
        opts = opts or {}
        opts.era = true
        opts.known = opts.known or { MIGHT, SALVATION }
        client = NewClient(opts):login()
        Addon = client.Addon
        engine = LibStub("LibCheers-1.0").engine
        Addon.db.profile.soloAssign = false
        Addon.db.profile.remindBless = false
    end
    ---The toast that is up and not fading.
    local function up()
        local entry = engine.current
        return entry and not engine.fadeStart and entry.info or nil
    end
    local function tank(fields)
        local wyn = { name = "Wyn", surname = "Far", class = "WARRIOR" }
        for field, value in pairs(fields or {}) do
            wyn[field] = value
        end
        client:group({ wyn, { name = "Ann", surname = "Far", class = "WARRIOR" } })
    end

    it("is named, with who gives Salvation to the class, until it is gone", function()
        start()
        tank({ role = "TANK" })
        Addon:SetBlessing(Addon.player, "WARRIOR", "salvation")
        client:buff("party2", GREATER_SALVATION, 900):advance(1)
        assert.is_nil(up(), "not for who doesn't tank")
        client:buff("party1", GREATER_SALVATION, 900):advance(1)
        assert.are.equal("Salvation on a tank", up().title)
        assert.are.equal("Wyn (from Aldo)", up().text)
        client:buff("party1", GREATER_SALVATION, nil):advance(1)
        assert.is_nil(up())
    end)

    it("is known as main tank, by what their addon says, and leaves out from whom when that isn't known", function()
        start()
        tank({ mainTank = true })
        client:buff("party1", SALVATION, 300):advance(1)
        assert.are.equal("Wyn", up().text)
    end)

    it("says so to you when you tank yourself", function()
        start()
        tank()
        Addon.tanking = true
        client:buff("player", SALVATION, 300):advance(1)
        assert.are.equal("You have Salvation, and you tank", up().title)
    end)

    it("can be switched off", function()
        start()
        tank({ role = "TANK" })
        Addon.db.profile.remindSalvation = false
        client:buff("party1", SALVATION, 300):advance(1)
        assert.is_nil(up())
    end)
end)
