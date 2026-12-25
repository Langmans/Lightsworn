-- A ready check (Core/ReadyCheck.lua): what would not last the pull is cast again, and paladins who
-- tank without Righteous Fury are named.

local ME, BO = "Aldo Dawn", "Bo Lee"
local FURY, DEVOTION, MIGHT, GREATER_MIGHT = 25780, 465, 19740, 25782
local PROTECTION = 11541

describe("at a ready check", function()
    local client, Addon, engine

    local function start(opts)
        opts = opts or {}
        opts.known = opts.known or { MIGHT, DEVOTION, FURY }
        client = NewClient(opts):login()
        Addon = client.Addon
        Addon.OfferStop = function() end -- has its own specs
        engine = LibStub("LibCheers-1.0").engine
        Addon.db.profile.soloAssign = false
        client:slash("bar always"):advance(0.5)
    end
    ---The toast that is up and not fading.
    local function up()
        local entry = engine.current
        return entry and not engine.fadeStart and entry.info or nil
    end
    ---Lets the toasts' clock run until they are gone.
    local function finish()
        while engine.current do
            engine.driver.scripts.OnUpdate(engine.driver, 1)
        end
    end
    local function check()
        client:fire("READY_CHECK"):advance(0.5)
    end
    ---What the key casts, and on whom.
    local function key()
        local attributes = Addon.bar.bless.attributes
        return attributes.spell, attributes.unit
    end
    ---A group of warriors of whom you bless the class.
    local function bless(seconds, spell)
        client:group({
            { name = "Ana", surname = "Far", class = "WARRIOR" },
            { name = "Bob", surname = "Far", class = "WARRIOR" },
        })
        Addon:SetBlessing(Addon.player, "WARRIOR", "might")
        client:buff("party1", spell or MIGHT, seconds):buff("party2", spell or MIGHT, 3000)
        finish()
    end

    it("a blessing with less than ten minutes is due, for the toast, the key and the glow", function()
        start()
        bless(500)
        assert.is_nil(key())
        check()
        assert.are.equal("Ana", up().text)
        local spell, unit = key()
        assert.is_truthy(spell:find("Blessing of Might", 1, true))
        assert.are.equal("party1", unit)
        assert.is_truthy(Addon.bar.glowing)
        client:buff("party1", MIGHT, 3600)
        assert.is_nil(up())
        assert.is_nil(key())
        assert.are.same({}, client.errors)
    end)

    it("so is your own Righteous Fury, and an aura that is on is not", function()
        start()
        Addon:SetAura(ME, "devotion")
        client:buff("player", DEVOTION, 0):respec("TANK"):buff("player", FURY, 500)
        finish()
        assert.is_nil(key())
        check()
        assert.are.equal("Righteous Fury runs out: 8m", up().title)
        assert.are.equal("Righteous Fury", (key()))
    end)

    it("that is over after two minutes, and when the fight starts", function()
        start()
        bless(900)
        Addon.db.profile.pullMinutes = 14
        client:advance(100)
        check()
        assert.is_truthy(key())
        client:advance(125)
        assert.is_nil(key())
        check()
        assert.is_truthy(key())
        client:combat(true):combat(false):advance(0.5)
        assert.is_nil(key())
    end)

    it("the options set the minutes, none for what is due anyway", function()
        start()
        bless(500)
        Addon.db.profile.pullMinutes = 5
        check()
        assert.is_nil(up())
        Addon.db.profile.pullMinutes = 0
        client:buff("party1", MIGHT, 50)
        check()
        assert.are.equal("Ana", up().text)
    end)

    it("Era: the plain blessing never lasts that long and the greater one does", function()
        start({ era = true })
        bless(290)
        check()
        assert.is_nil(up())
        assert.is_nil(key())
        start({ era = true, known = { MIGHT, GREATER_MIGHT } })
        bless(290, GREATER_MIGHT)
        check()
        assert.are.equal("Ana", up().text)
        assert.is_truthy(key():find("Greater Blessing of Might", 1, true))
    end)

    describe("another paladin who tanks", function()
        local function tank(fields)
            local member = { name = "Bo", surname = "Lee", class = "PALADIN" }
            for field, value in pairs(fields or {}) do
                member[field] = value
            end
            client:group({ member, { name = "Wyn", surname = "Far", class = "WARRIOR", role = "TANK" } })
            finish()
        end

        it("is named without Righteous Fury, or with little left, until it is on", function()
            start()
            tank({ role = "TANK" })
            assert.is_nil(up(), "no ready check yet")
            check()
            assert.are.equal("Righteous Fury needed", up().title)
            assert.are.equal("Bo: off", up().text)
            client:buff("party1", FURY, 1800)
            assert.is_nil(up())
            finish()
            client:buff("party1", FURY, 400)
            check()
            assert.are.equal("Bo: 6m", up().text)
            assert.are.same({}, client.errors)
        end)

        it("without an addon does not get Righteous Fury among the blessings they can give", function()
            start()
            tank({ role = "TANK", sources = { [FURY] = "party1" } })
            client:advance(16):buff("party1", FURY, 1800)
            check()
            assert.is_table(Addon.plan.paladins[BO])
            assert.is_nil(Addon.plan.paladins[BO].known.fury)
        end)

        it("is whispered at a click, never without", function()
            start()
            tank({ role = "TANK" })
            client.said = {}
            check()
            assert.are.equal("Click: whisper them.", up().hint)
            assert.are.same({}, client.said)
            up().OnClick()
            client:advance(0.5)
            assert.are.same({ { "[Lightsworn] Your Righteous Fury is off.", "WHISPER", BO } }, client.said)
            client:buff("party1", FURY, 400)
            finish()
            client.said = {}
            check()
            up().OnClick()
            client:advance(0.5)
            assert.are.same({ { "[Lightsworn] Your Righteous Fury runs out: 6m", "WHISPER", BO } }, client.said)
        end)

        it("is not offered a whisper while the game keeps addons out of the chat", function()
            start()
            tank({ role = "TANK" })
            client.chatLocked = true
            check()
            assert.are.equal("Bo: off", up().text)
            assert.is_nil(up().OnClick)
            assert.is_nil(up().hint)
        end)

        it("is known by their role, as main tank, or by their specialization", function()
            for _, how in ipairs({ { role = "TANK" }, { mainTank = true }, { spec = "TANK" } }) do
                start()
                tank(how)
                if how.spec then client:spec(BO, PROTECTION, "TANK") end
                check()
                assert.is_table(up())
            end
            for _, how in ipairs({ {}, { role = "HEALER" }, { spec = "DAMAGER" } }) do
                start()
                tank(how)
                if how.spec then client:spec(BO, PROTECTION, "DAMAGER") end
                check()
                assert.is_nil(up())
            end
        end)

        it("is left out offline, dead, out of sight or unread, and with the switch off", function()
            for _, field in ipairs({ "offline", "dead", "away", "hidden" }) do
                start()
                tank({ role = "TANK", [field] = true })
                check()
                assert.is_nil(up(), field)
            end
            start()
            tank({ role = "TANK" })
            Addon.db.profile.remindTanks = false
            check()
            assert.is_nil(up())
        end)
    end)
end)
