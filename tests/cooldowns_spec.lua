-- Your cooldowns (Modules/Cooldowns): which spells for a build, where each is on the line while the game keeps the time
-- secret, and as icons.

local JUDGEMENT, STRIKE, SHOCK, SHIELD, VIGIL, BULWARK = 20271, 679, 20473, 20925, 1310911, 1311015
local BUBBLE, HAMMER, EXORCISM = 642, 853, 879

local function login(known, opts)
    opts = opts or {}
    opts.known = { 19740, unpack(known) }
    local client = NewClient(opts):login()
    client.Addon:SetModuleOn("Cooldowns", true)
    client:advance(1)
    return client, client.Addon:GetModule("Cooldowns")
end

local function options()
    return LibStub("AceConfigRegistry-3.0"):GetOptionsTable("Lightwork", "dialog", "test-1").args.modules.args.Cooldowns.args
end

local function set(client, key, value)
    local option = options()[key]
    option.set({ key }, value)
    client:advance(1)
end

---The spells that show, in their order.
local function row(module)
    local keys = {}
    for index, shown in ipairs(module.shown) do
        keys[index] = shown.spell.key
    end
    return table.concat(keys, " ")
end

---Where a spell is: "ready", or its place on the line from 0 to 1.
local function where(module, key)
    for _, shown in ipairs(module.shown) do
        if shown.spell.key == key then
            local ready, slides = shown.front:GetAlpha(), shown.rider:GetAlpha()
            assert(ready + slides == 1, "in one place")
            return ready == 1 and "ready" or math.floor(shown.bar:GetValue() * 100 + 0.5) / 100
        end
    end
end

local function cast(client, spell, seconds)
    client.cooldowns[spell] = client.time + seconds
    client:fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", spell)
    client:fire("SPELL_UPDATE_COOLDOWN")
    client:nextFrame():nextFrame()
end

describe("your cooldowns", function()
    it("are off until you switch them on, and not on Classic Era", function()
        local client = NewClient():login()
        assert.is_false(client.Addon:GetModule("Cooldowns"):IsEnabled())
        assert.is_nil(NewClient({ era = true }):login().Addon:GetModule("Cooldowns", true))
    end)

    it("are those of your build", function()
        local common = { JUDGEMENT, STRIKE, EXORCISM, BUBBLE, HAMMER }
        for build, more in pairs({
            retribution = {},
            protection = { SHIELD, BULWARK },
            shock = { SHOCK },
            holy = { SHOCK, VIGIL },
        }) do
            local known = { unpack(common) }
            for _, spell in ipairs(more) do
                known[#known + 1] = spell
            end
            local _, module = login(known)
            assert.are.equal(build, module:Build())
            assert.is_truthy(row(module):find("judgement", 1, true))
            assert.are.equal(build == "protection", row(module):find("bulwark", 1, true) ~= nil)
            assert.are.equal(build == "holy", row(module):find("vigil", 1, true) ~= nil)
        end
    end)

    it("can be those of another build, or your own choice of spells", function()
        local client, module = login({ JUDGEMENT, STRIKE, EXORCISM, HAMMER })
        assert.are.equal("judgement holyStrike exorcism hammerOfJustice", row(module))
        assert.are.equal("auto", options().build.get())
        set(client, "build", "holy")
        assert.are.equal("judgement holyStrike hammerOfJustice", row(module))
        local list = options().spells.args
        assert.is_false(list.exorcism.get())
        list.exorcism.set(nil, true)
        list.judgement.set(nil, false)
        client:advance(1)
        assert.are.equal("holyStrike exorcism hammerOfJustice", row(module))
        assert.is_false(list.automatic.disabled())
        list.automatic.func()
        client:advance(1)
        assert.are.equal("judgement holyStrike hammerOfJustice", row(module))
        assert.is_true(options().spells.args.automatic.disabled())
        client.known[EXORCISM] = nil
        assert.is_nil(options().spells.args.exorcism, "only what you have")
    end)

    it("slide along the line until they are ready, also in a fight", function()
        local client, module = login({ JUDGEMENT, HAMMER, BUBBLE })
        client:combat(true)
        client:nextFrame():nextFrame()
        assert.are.equal("ready", where(module, "judgement"))
        cast(client, JUDGEMENT, 10)
        cast(client, HAMMER, 60)
        cast(client, BUBBLE, 300)
        local before = where(module, "judgement")
        assert.is_true(before < where(module, "hammerOfJustice"))
        assert.is_true(where(module, "hammerOfJustice") < where(module, "divineShield"))
        client:advance(5):nextFrame():nextFrame()
        assert.is_true(where(module, "judgement") < before)
        client:advance(5):nextFrame():nextFrame()
        assert.are.equal("ready", where(module, "judgement"))
        client.cooldowns[HAMMER] = false -- the game has none for it
        client:fire("SPELL_UPDATE_COOLDOWN")
        client:nextFrame():nextFrame()
        assert.are.equal("ready", where(module, "hammerOfJustice"))
        assert.are.same({}, client.errors)
    end)

    it("jump onto the line as you cast, whatever the rank", function()
        local client, module = login({ STRIKE, 678 })
        client:combat(true)
        local before = client.animated
        cast(client, 678, 10)
        assert.are.equal(before + 1, client.animated)
        client:fire("UNIT_SPELLCAST_SUCCEEDED", "target", "cast", STRIKE)
        client:fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", SECRET)
        client:fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 19740)
        assert.are.equal(before + 1, client.animated)
        assert.are.equal(678, module.shown[1].id, "the highest rank you know")
    end)

    it("can leave out what is ready, or be icons with the time on them", function()
        local client, module = login({ JUDGEMENT, HAMMER })
        local shown = module.shown[1]
        assert.is_true(module.line:IsShown() and shown.front:IsShown())
        assert.is_false(shown.box:IsShown())
        set(client, "ready", false)
        assert.is_false(shown.front:IsShown())
        set(client, "look", "icons")
        assert.is_false(module.line:IsShown() or shown.rider:IsShown())
        assert.is_true(shown.box:IsShown() and shown.front:IsShown())
        assert.is_true(options().ready.hidden() and options().length.hidden())
        client:combat(true)
        cast(client, JUDGEMENT, 10)
        assert.are.equal(0, shown.front:GetAlpha(), "the grey one below it")
        assert.is_truthy(shown.cooldown.duration)
    end)

    it("show with an enemy targeted, in a fight, or always", function()
        local client, module = login({ JUDGEMENT })
        assert.is_false(module.frame:IsShown())
        client:combat(true)
        assert.is_true(module.frame:IsShown())
        client:combat(false)
        assert.is_false(module.frame:IsShown())
        set(client, "show", "always")
        assert.is_true(module.frame:IsShown())
        set(client, "show", "target")
        client.units.target = { name = "Wolf", enemy = true }
        client:fire("PLAYER_TARGET_CHANGED")
        assert.is_true(module.frame:IsShown())
        client.Addon:SetModuleOn("Cooldowns", false)
        assert.is_false(module.frame:IsShown())
        client.Addon:SetModuleOn("Cooldowns", true)
        assert.is_true(module.frame:IsShown())
    end)

    it("have an example that goes round, until a fight begins", function()
        local client, module = login({ JUDGEMENT, HAMMER })
        local preview = options().preview
        preview.set(nil, true)
        assert.is_true(preview.get() and module.frame:IsShown())
        client:nextFrame():nextFrame()
        assert.is_number(where(module, "judgement"))
        client:advance(3):nextFrame():nextFrame()
        local before = where(module, "hammerOfJustice")
        client:fire("SPELL_UPDATE_COOLDOWN"):nextFrame():nextFrame()
        assert.are.equal(before, where(module, "hammerOfJustice"), "a real one leaves it alone")
        client:advance(20):nextFrame():nextFrame()
        client:nextFrame():nextFrame()
        assert.is_number(where(module, "judgement"), "it starts again")
        client:combat(true)
        client:nextFrame():nextFrame()
        assert.is_false(preview.get())
        assert.is_true(preview.disabled())
        assert.are.equal("ready", where(module, "judgement"))
        assert.are.same({}, client.errors)
    end)

    it("take new spells and a new size", function()
        local client, module = login({ JUDGEMENT })
        client.known[HAMMER] = true
        client:fire("SPELLS_CHANGED"):advance(1)
        assert.are.equal("judgement hammerOfJustice", row(module))
        client.known[HAMMER] = nil
        client:fire("SPELLS_CHANGED"):advance(1)
        assert.are.equal("judgement", row(module))
        set(client, "show", "always")
        options().spells.args.judgement.set(nil, false)
        client:advance(1)
        assert.is_false(module.frame:IsShown(), "nothing to show")
        options().spells.args.judgement.set(nil, true)
        set(client, "length", 400)
        assert.are.equal(400, module.line:GetWidth())
        client.Addon:SetModuleOn("Cooldowns", false)
        client:fire("SPELLS_CHANGED")
        module:QueueUpdate()
        client:advance(1)
        assert.are.same({}, client.errors)
    end)
end)
