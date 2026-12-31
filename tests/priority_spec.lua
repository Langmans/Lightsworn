-- What to press next (Modules/Priority): the order for a build, which icon is lit while cooldowns run, the
-- seal's own clock, and an order of your own.

local JUDGEMENT, SWIFT, WRATH, STRIKE, CONSECRATION, EXORCISM = 20271, 1310994, 24275, 679, 26573, 879
local HOLY_SHIELD, HOLY_SHOCK, COMMAND, FURY, RIGHTEOUSNESS = 20925, 20473, 20375, 1311649, 21084
local UNDEAD, HUMANOID = 6, 7

local function login(known, opts)
    opts = opts or {}
    opts.known = { 19740, unpack(known) }
    local client = NewClient(opts):login()
    client.Addon:SetModuleOn("Priority", true)
    client:advance(1)
    return client, client.Addon:GetModule("Priority")
end

local function options()
    return LibStub("AceConfigRegistry-3.0"):GetOptionsTable("Lightwork", "dialog", "test-1").args.modules.args.Priority.args
end

---The spells of the list, in their order.
local function row(module)
    local keys = {}
    for _, shown in ipairs(module.shown) do
        if not shown.spell.taunt then keys[#keys + 1] = shown.spell.key end
    end
    return keys
end

---What you see: the lit icon that lies on top.
local function lit(module)
    if module.frame:GetAlpha() == 0 then return nil end
    local top
    for _, shown in ipairs(module.shown) do
        local front = shown.front
        if front:GetAlpha() == 1 and (not top or front:GetFrameLevel() > top.front:GetFrameLevel()) then top = shown end
    end
    return top and top.spell.key
end

local function cast(client, spell, cooldown)
    client:fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", spell)
    if cooldown then
        client.cooldowns[spell] = client.time + cooldown
        client:fire("SPELL_UPDATE_COOLDOWN")
    end
    client:advance(0.2)
end

describe("what to press next", function()
    it("asks for a seal again when yours is purged in a fight", function()
        local client, module = login({ JUDGEMENT, STRIKE, COMMAND })
        client:combat(true)
        cast(client, COMMAND)
        cast(client, STRIKE, 20)
        cast(client, JUDGEMENT, 8)
        assert.is_nil(lit(module))
        client.unusable[JUDGEMENT] = true
        client:fire("SPELL_UPDATE_USABLE"):advance(1)
        assert.are.equal("seal", lit(module))
    end)

    it("is off until you switch it on", function()
        local client = NewClient({ known = { JUDGEMENT } }):login()
        assert.is_false(client.Addon:GetModule("Priority"):IsEnabled())
        assert.is_true(client.Addon:GetModule("CombatTracker"):IsEnabled())
    end)

    it("goes by the build, with only the spells you have", function()
        local _, module = login({ JUDGEMENT, STRIKE, COMMAND, CONSECRATION, WRATH, EXORCISM })
        assert.are.same({ "judgement", "hammerOfWrath", "holyStrike", "seal", "consecration", "exorcism" }, row(module))
        _, module = login({ JUDGEMENT, SWIFT, STRIKE, FURY, CONSECRATION, HOLY_SHIELD })
        assert.are.same(
            { "judgement", "swiftJudgement", "seal", "consecration", "holyShield", "holyStrike" },
            row(module)
        )
        _, module = login({ JUDGEMENT, STRIKE, COMMAND, CONSECRATION, HOLY_SHOCK })
        assert.are.same({ "judgement", "consecration", "seal", "holyStrike", "holyShock" }, row(module))
    end)

    it("is the first that is ready, a moment before it is", function()
        local client, module = login({ JUDGEMENT, STRIKE, COMMAND, CONSECRATION })
        client:combat(true)
        client:advance(0.2)
        assert.are.equal("holyStrike", lit(module), "a judgement needs a seal")
        cast(client, STRIKE, 6)
        assert.are.equal("seal", lit(module))
        cast(client, COMMAND)
        assert.are.equal("judgement", lit(module))
        cast(client, JUDGEMENT, 10)
        assert.are.equal("consecration", lit(module))
        cast(client, CONSECRATION, 8)
        assert.is_nil(lit(module))
        client:advance(5)
        assert.are.equal("holyStrike", lit(module))
        assert.are.same({}, client.errors)
    end)

    it("asks for the seal again before it runs out, the one you cast last", function()
        local client, module = login({ RIGHTEOUSNESS, COMMAND })
        client:combat(true)
        client:advance(0.2)
        local seal = module.shown[1]
        assert.are.equal(135000 + COMMAND, seal.icon.texture)
        cast(client, RIGHTEOUSNESS)
        assert.is_nil(lit(module))
        assert.are.equal(135000 + RIGHTEOUSNESS, seal.icon.texture)
        cast(client, SECRET)
        client:fire("UNIT_SPELLCAST_SUCCEEDED", "party1", "cast", COMMAND)
        client:advance(27)
        assert.is_nil(lit(module))
        client:advance(2)
        assert.are.equal("seal", lit(module))
        cast(client, RIGHTEOUSNESS)
        client:fire("PLAYER_DEAD")
        client:advance(0.2)
        assert.are.equal("seal", lit(module))
    end)

    it("knows a seal from before the fight, and leaves a hidden one alone", function()
        local client, module = login({ JUDGEMENT, COMMAND })
        client.units.player.buffs = { [COMMAND] = client.time + 20 }
        client:fire("PLAYER_TARGET_CHANGED")
        client:combat(true)
        client:advance(0.2)
        assert.are.equal("judgement", lit(module))
        client:combat(false)
        client.units.player.buffs = { [COMMAND] = SECRET }
        client:fire("PLAYER_TARGET_CHANGED")
        client:combat(true)
        client:advance(0.2)
        assert.are.equal("judgement", lit(module))
        client.units.player.buffs = {}
        client:combat(false)
        client:fire("PLAYER_TARGET_CHANGED")
        client:combat(true)
        client:advance(0.2)
        assert.are.equal("seal", lit(module))
    end)

    it("asks for the seal by the spell, whose buff can have another ID", function()
        local client, module = login({ RIGHTEOUSNESS, COMMAND })
        client.units.player.buffs = { [20154] = client.time + 1 }
        client:fire("PLAYER_TARGET_CHANGED")
        client:combat(true)
        client:fire("SPELLS_CHANGED")
        client:advance(1)
        assert.are.equal("seal", lit(module))
        assert.are.equal(RIGHTEOUSNESS, module.shown[1].id)
        assert.are.same({}, client.errors)
    end)

    it("skips what cannot be cast: too little mana, a healthy target, one that is no undead", function()
        local client, module = login({ WRATH, EXORCISM })
        client.units.target = { name = "Wolf", enemy = true, creature = HUMANOID }
        client.unusable[WRATH] = true
        client:combat(true)
        client:advance(0.2)
        assert.is_nil(lit(module))
        client.units.target.creature = UNDEAD
        client:advance(0.2)
        assert.are.equal("exorcism", lit(module))
        client.units.target.creature = SECRET
        client:advance(0.2)
        assert.is_nil(lit(module))
        client.unusable[WRATH] = nil
        client:advance(0.2)
        assert.are.equal("hammerOfWrath", lit(module))
    end)

    it("asks the mana for your highest rank", function()
        local rank2 = 20116
        local client, module = login({ CONSECRATION, rank2 })
        client.unusable[rank2] = true
        client:combat(true)
        client:advance(0.2)
        assert.is_nil(lit(module))
    end)

    it("keeps your seal in mind where buffs are hidden, as in a battleground", function()
        local client, module = login({ JUDGEMENT, COMMAND })
        client.aurasSecret = true
        cast(client, COMMAND)
        client.units.target = { name = "Orc", enemy = true }
        client:fire("PLAYER_TARGET_CHANGED")
        assert.are.equal("judgement", lit(module))
    end)

    it("knows which rank of Holy Shock is the highest", function()
        local _, module = login({ HOLY_SHOCK, 1311606 })
        assert.are.equal(HOLY_SHOCK, module.shown[1].id)
    end)

    it("takes a spell for ready when the game gives no cooldown", function()
        local client, module = login({ STRIKE })
        client.cooldowns[STRIKE] = false
        client:combat(true)
        client:advance(0.2)
        assert.are.equal("holyStrike", lit(module))
    end)

    it("shows when you say, and does nothing while it does not", function()
        local client, module = login({ STRIKE })
        assert.are.equal(0, module.frame:GetAlpha())
        assert.is_nil(module.ticker)
        client.units.target = { name = "Wolf", enemy = true }
        client:fire("PLAYER_TARGET_CHANGED")
        assert.are.equal(1, module.frame:GetAlpha())
        client.units.target = nil
        client:fire("PLAYER_TARGET_CHANGED")
        assert.are.equal(0, module.frame:GetAlpha())
        assert.is_false(options().preview.disabled())
        options().preview.set({}, true)
        assert.is_true(options().preview.get())
        assert.are.equal("holyStrike", lit(module))
        client:combat(true)
        assert.is_true(options().preview.disabled())
        assert.is_false(options().preview.get())
        client.Addon:SetModuleOn("Priority", false)
        assert.is_nil(module.ticker)
        assert.is_false(module.frame:IsShown())
        assert.are.same({}, client.errors)
    end)

    it("can have an order of your own, without what you leave out", function()
        local client, module = login({ JUDGEMENT, STRIKE, COMMAND })
        local list = options().listBox.args
        assert.is_true(list.automatic.disabled())
        assert.is_nil(list.holyShock, "not known")
        assert.is_true(list.judgementUp.disabled)
        assert.is_true(list.sealDown.disabled)
        list.sealUp.func()
        client:advance(1)
        assert.are.same({ "judgement", "seal", "holyStrike" }, row(module))
        options().listBox.args.judgementDown.func()
        client:advance(1)
        assert.are.same({ "seal", "judgement", "holyStrike" }, row(module))
        local judgement = options().listBox.args.judgement
        assert.is_true(judgement.get())
        judgement.set({}, false)
        client:advance(1)
        assert.are.same({ "seal", "holyStrike" }, row(module))
        judgement.set({}, true)
        options().listBox.args.automatic.func()
        client:advance(1)
        assert.are.same({ "judgement", "holyStrike", "seal" }, row(module))
    end)

    it("has the whole list in small below it, if you want", function()
        local client, module = login({ STRIKE, COMMAND })
        local strike = module.shown[1]
        assert.is_true(strike.small:IsShown())
        client:combat(true)
        cast(client, STRIKE, 6)
        assert.are.near(6, strike.cooldown.duration.total, 0.2)
        assert.is_false(strike.smallIcon.desaturated)
        options().list.set({ "list" }, false)
        client:advance(1)
        assert.is_false(strike.small:IsShown())
        options().scale.set({ "scale" }, 2)
        client:advance(1)
        assert.are.equal(2, module.frame.scale)
    end)
end)
