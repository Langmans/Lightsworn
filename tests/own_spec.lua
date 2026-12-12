-- Your own aura and Righteous Fury: whether they are on (Core/Own.lua), and their row on the bar
-- (UI/Bar.lua).

local ME = "Aldo Dawn"
local FURY, DEVOTION, RETRIBUTION = 25780, 465, 7294

describe("your own aura and Righteous Fury", function()
    local client, Addon, own
    local function use(opts)
        opts = opts or {}
        opts.known = opts.known or { 19740, DEVOTION, RETRIBUTION, FURY }
        client = NewClient(opts):login()
        Addon = client.Addon
        own = Addon.bar.own
        client:slash("bar always")
        client:advance(0.5)
    end
    local function color(square)
        for name, rgba in pairs(Addon.STATUS_COLORS) do
            if square.fill.color[1] == rgba[1] and square.fill.color[4] == rgba[4] then return name end
        end
    end
    local function mode(value)
        Addon.db.profile.furyMode = value
        Addon:ApplySettings()
    end
    local function tooltipHas(text)
        for _, line in ipairs(client.tooltipLines) do
            if line[1] and line[1]:find(text, 1, true) then return true end
        end
        return false
    end
    before_each(function()
        use()
    end)

    it("the aura is the one assigned to you: red when it is off, green when on", function()
        assert.are.equal("none", color(own.aura))
        assert.is_nil(own.aura.frame.attributes.spell1)
        Addon:SetAura(ME, "devotion")
        client:advance(0.5)
        assert.are.equal("Devotion Aura(Rank 1)", own.aura.frame.attributes.spell1)
        assert.are.equal("player", own.aura.frame.attributes.unit1)
        assert.are.equal("missing", color(own.aura))
        client:buff("player", RETRIBUTION, 0)
        assert.are.equal("missing", color(own.aura), "another one")
        client:buff("player", RETRIBUTION):buff("player", DEVOTION, 0)
        assert.are.equal("good", color(own.aura))
    end)

    it("another paladin's aura on you is not yours", function()
        Addon:SetAura(ME, "devotion")
        client.units.player.others = { [DEVOTION] = true }
        client:buff("player", DEVOTION, 0)
        assert.are.equal("missing", color(own.aura))
    end)

    it("Righteous Fury is wanted while you tank, also after a change of spec", function()
        assert.are.equal("none", color(own.fury))
        assert.are.equal("Righteous Fury", own.fury.frame.attributes.spell1)
        client:respec("TANK")
        assert.are.equal("missing", color(own.fury))
        client:buff("player", FURY, 1500)
        assert.are.equal("good", color(own.fury))
        assert.are.equal("24m", own.label.text)
        client:respec("DAMAGER")
        assert.are.equal("some", color(own.fury), "on, though you don't tank")
    end)

    it("Era: you tank with most points in Protection, and only your own talents count", function()
        use({ era = true })
        client.talents = { ["Improved Blessing of Might"] = 5 }
        client.protection = 6
        client:fire("ACTIVE_TALENT_GROUP_CHANGED"):advance(0.5)
        assert.are.equal("missing", color(own.fury))
        client.protection = 4
        client:fire("ACTIVE_TALENT_GROUP_CHANGED"):advance(0.5)
        assert.are.equal("none", color(own.fury))
    end)

    it("Righteous Fury is wanted always or never, as set", function()
        mode("always")
        assert.are.equal("missing", color(own.fury))
        mode("never")
        assert.is_false(own.fury.frame.shown)
        assert.are.equal("", own.label.text)
        use({ known = { 19740, DEVOTION } })
        assert.is_false(own.fury.frame.shown, "not learned")
    end)

    it("a right-click takes Righteous Fury off", function()
        assert.are.equal("cancelaura", own.fury.frame.attributes.type2)
        assert.are.equal("Righteous Fury", own.fury.frame.attributes.spell2)
    end)

    it("the key does these first, Righteous Fury also when it is about to run out", function()
        local bless = Addon.bar.bless.attributes
        Addon:SetBlessing(ME, "PALADIN", "might")
        Addon:SetAura(ME, "devotion")
        mode("always")
        client:advance(0.5)
        assert.are.equal("Devotion Aura(Rank 1)", bless.spell)
        assert.is_true(client.glowing[own.aura.frame])
        client:buff("player", DEVOTION, 0)
        assert.are.equal("Righteous Fury", bless.spell)
        assert.are.equal("player", bless.unit)
        client:buff("player", FURY, 1000)
        assert.are.equal("Blessing of Might(Rank 1)", bless.spell)
        client:advance(750)
        assert.are.equal("Righteous Fury", bless.spell)
    end)

    it("what was last read stands while the client hides it", function()
        Addon:SetAura(ME, "devotion")
        client:respec("TANK"):buff("player", DEVOTION, 0):buff("player", FURY, 1500)
        client:combat(true)
        client.units.player.hidden = true
        client:fire("UNIT_AURA", "player"):advance(1)
        assert.are.equal("good", color(own.aura))
        assert.are.equal("good", color(own.fury))
        client:advance(1600)
        assert.are.equal("missing", color(own.fury), "it runs out on time")
        assert.are.same({}, client.errors)
    end)

    it("not known yet is grey, and nothing for the key", function()
        client = NewClient({ known = { DEVOTION, FURY } })
        client.units.player.hidden = true
        client:login()
        Addon = client.Addon
        Addon:SetAura(ME, "devotion")
        mode("always")
        client:advance(0.5)
        assert.are.equal("unknown", color(Addon.bar.own.aura))
        assert.are.equal("unknown", color(Addon.bar.own.fury))
        assert.is_nil(Addon.bar.bless.attributes.spell)
    end)

    it("the tooltips say what they are and how they do", function()
        client:run(own.aura.frame, "OnEnter")
        assert.is_true(tooltipHas("No aura"))
        Addon:SetAura(ME, "devotion")
        client:run(own.aura.frame, "OnEnter")
        assert.is_true(tooltipHas("Devotion Aura"))
        assert.is_true(tooltipHas("missing"))
        client:buff("player", FURY, 1500):run(own.fury.frame, "OnEnter")
        assert.is_true(tooltipHas("Righteous Fury"))
        assert.is_true(tooltipHas("24m"))
        assert.is_true(tooltipHas("you don't tank"))
        client:respec("TANK"):buff("player", FURY, 0):run(own.fury.frame, "OnEnter")
        assert.is_true(tooltipHas("has it"))
    end)

    it("stand above the classes; no casts for another class", function()
        assert.are.equal(-3, own.aura.frame.points[1][3])
        assert.are.equal(-23, Addon.bar.rows[1].frame.points[1][3])
        use({ class = "MAGE" })
        assert.is_nil(own.aura.frame.attributes.spell1)
        assert.is_false(own.fury.frame.shown)
        assert.are.same({}, client.errors)
    end)
end)
