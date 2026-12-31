-- What to press next when you tank and your target attacks somebody else (Modules/Priority/Taunt.lua): on Forever
-- Judgement taunts, with Seal of Fury on.

local JUDGEMENT, SWIFT, STRIKE, FURY, COMMAND, HOLY_SHIELD = 20271, 1310994, 679, 1311649, 20375, 20925
local MAGE = { name = "Wyn", surname = "Far", class = "MAGE" }
local TANK = { name = "Bo", surname = "Wall", class = "WARRIOR", role = "TANK" }

describe("a taunt for a loose target", function()
    local client, module

    local function login(known)
        client =
            NewClient({ known = { 19740, unpack(known or { JUDGEMENT, SWIFT, STRIKE, FURY, COMMAND, HOLY_SHIELD }) } })
        client:login()
        client.Addon.tanking = true
        client.Addon:SetModuleOn("Priority", true)
        module = client.Addon:GetModule("Priority")
        client:group({ MAGE, TANK })
        client:advance(1)
        client.units.target = { name = "Orc", enemy = true, attacks = "party1" }
        client:fire("PLAYER_TARGET_CHANGED")
        client:combat(true)
        client:advance(0.2)
    end
    ---The lit icon that lies on top.
    local function lit()
        local top
        for _, shown in ipairs(module.shown) do
            local front = shown.front
            if front:GetAlpha() == 1 and (not top or front:GetFrameLevel() > top.front:GetFrameLevel()) then
                top = shown
            end
        end
        return top and top.spell.key, top
    end
    local function cast(spell, cooldown)
        client:fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", spell)
        if cooldown then
            client.cooldowns[spell] = client.time + cooldown
            client:fire("SPELL_UPDATE_COOLDOWN")
        end
        client:advance(0.4)
    end
    local function attacks(token)
        client.units.target.attacks = token
        client:advance(0.2)
    end
    local function options()
        local config = LibStub("AceConfigRegistry-3.0"):GetOptionsTable("Lightwork", "dialog", "test-1")
        return config.args.modules.args.Priority.args
    end

    it("asks for Seal of Fury, then Judgement, then Swift Judgement, and says whom it attacks", function()
        login()
        cast(COMMAND)
        local key, shown = lit()
        assert.are.equal("tauntSeal", key)
        assert.are.equal(135000 + FURY, shown.icon.texture)
        assert.is_truthy(shown.victim.text:find("Wyn", 1, true))
        cast(FURY)
        key, shown = lit()
        assert.are.equal("tauntJudgement", key)
        assert.is_truthy(shown.victim.text:find("Wyn", 1, true))
        cast(JUDGEMENT, 10)
        assert.are.equal("tauntSwift", (lit()))
        cast(SWIFT, 60)
        assert.are.equal("holyShield", (lit()), "nothing left to taunt with")
        assert.are.same({}, client.errors)
    end)

    it("goes before an order of your own", function()
        login()
        client:combat(false)
        module.db.char.order = { "holyStrike", "judgement" }
        module:Update()
        client:combat(true)
        cast(FURY)
        assert.are.equal("tauntJudgement", (lit()))
        attacks("player")
        assert.are.equal("holyStrike", (lit()))
    end)

    it("is not for a target that you or another tank has, nor for one that is after nobody", function()
        login()
        cast(COMMAND)
        for _, token in ipairs({ "player", "party2", "nobody" }) do
            attacks(token)
            assert.are.equal("judgement", (lit()), token)
        end
        attacks(nil)
        assert.are.equal("judgement", (lit()))
        attacks("party1")
        assert.are.equal("tauntSeal", (lit()))
    end)

    it("leaves it when the game hides whom it attacks", function()
        login()
        cast(COMMAND)
        attacks(SECRET)
        assert.are.equal("judgement", (lit()))
    end)

    it("leaves alone what cannot hit anybody", function()
        login()
        cast(COMMAND)
        client.units.target.controlled = true
        client:advance(0.2)
        assert.are.equal("judgement", (lit()))
        client.units.target.controlled = "refused"
        client:advance(0.2)
        assert.are.equal("tauntSeal", (lit()), "not known: rather too often than never")
        client.units.target.enemy = false
        client:advance(0.2)
        assert.are.equal("judgement", (lit()))
    end)

    it("is for who tanks", function()
        login()
        cast(COMMAND)
        client.Addon.tanking = false
        client:advance(0.2)
        assert.are.equal("judgement", (lit()))
        client.Addon.ownBuffs = { fury = client.time + 600 }
        client:advance(0.2)
        assert.are.equal("tauntSeal", (lit()), "with Righteous Fury on")
    end)

    it("can be off, and needs the spells", function()
        login()
        cast(COMMAND)
        assert.is_false(options().taunt.hidden())
        assert.is_true(options().taunt.get({ "taunt" }))
        options().taunt.set({ "taunt" }, false)
        client:advance(0.5)
        assert.are.equal("judgement", (lit()))
        login({ JUDGEMENT, STRIKE, COMMAND })
        assert.is_true(options().taunt.hidden())
        cast(COMMAND)
        assert.are.equal("judgement", (lit()))
    end)

    it("is not in the list, nor in the preview", function()
        login({ JUDGEMENT, STRIKE, FURY, HOLY_SHIELD })
        client:combat(false)
        options().preview.set({ "preview" }, true)
        assert.are.equal("judgement", (lit()))
        for _, shown in ipairs(module.shown) do
            if shown.spell.taunt then assert.is_false(shown.small:IsShown()) end
        end
    end)

    it("glows on your action bars too, also when only chances do", function()
        login()
        module.db.profile.glow = module.glowModes.chance
        module:Update()
        cast(FURY)
        local _, shown = lit()
        assert.is_true(shown.spell.chance)
        assert.are.equal(1, shown.glow.frame:GetAlpha())
    end)
end)
