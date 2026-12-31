-- What to press next on your own action bars (Modules/Priority/BarGlow.lua): which button glows, while the game
-- keeps from the addon what is ready.

local JUDGEMENT, STRIKE, CONSECRATION, EXORCISM, WRATH, COMMAND = 20271, 679, 26573, 879, 24275, 20375
local UNDEAD, HUMANOID = 6, 7

local client, module

---A button of the game's own bars.
local function gameButton(name)
    local made = CreateFrame("Button", name, UIParent)
    _G[name] = made
    return made
end

local function login(setup, known)
    client = NewClient({ known = { 19740, unpack(known or { STRIKE, CONSECRATION, EXORCISM, WRATH }) } })
    client.actions[1] = { "spell", STRIKE }
    client.actions[2] = { "spell", CONSECRATION }
    client.actions[61] = { "spell", EXORCISM }
    client.actions[62] = { "spell", WRATH }
    client.buttons = {
        strike = gameButton("ActionButton1"),
        consecration = gameButton("ActionButton2"),
        exorcism = gameButton("MultiBarBottomLeftButton1"),
        wrath = gameButton("MultiBarBottomLeftButton2"),
    }
    client.unusable = { [WRATH] = true }
    client.units.target = { name = "Wolf", enemy = true, creature = HUMANOID }
    if setup then setup() end
    client:login()
    module = client.Addon:GetModule("Priority")
    client.Addon:SetModuleOn("Priority", true)
    client:advance(1)
    client:combat(true)
    client:advance(1)
    client:nextFrame()
end

local function options()
    return LibStub("AceConfigRegistry-3.0"):GetOptionsTable("Lightwork", "dialog", "test-1").args.modules.args.Priority.args
end

local function set(key, value)
    options()[key].set({ key }, value)
    client:advance(1)
    client:nextFrame()
end

local function use(spell, cooldown)
    client:fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", spell)
    client.cooldowns[spell] = client.time + cooldown
    client:fire("SPELL_UPDATE_COOLDOWN")
    client:advance(0.2)
end

---One of the game's Cooldown Managers, with an icon for each of these spells.
local function manager(name, spells)
    local viewer = CreateFrame("Frame", name, UIParent)
    _G[name] = viewer
    local active = {}
    viewer.itemFramePool = {
        EnumerateActive = function()
            return pairs(active)
        end,
    }
    viewer.items = {}
    function viewer.RefreshData(_, now)
        wipe(active)
        for index, spell in ipairs(now) do
            local item = viewer.items[index] or CreateFrame("Frame", nil, viewer)
            viewer.items[index], active[item] = item, true
            rawset(item, "GetBaseSpellID", function()
                return spell
            end)
        end
    end
    viewer:RefreshData(spells)
    return viewer
end

---What the player sees of a frame: every parent's alpha counts.
local function seen(frame)
    local alpha = 1
    while frame do
        if not frame:IsShown() then return 0 end
        alpha = alpha * frame:GetAlpha()
        frame = frame:GetParent()
    end
    return alpha
end

---How bright each button glows, without those that do not.
local function glowing()
    local found = {}
    local function look(glow)
        for button, ring in pairs(glow.rings) do
            for name, known in pairs(client.buttons) do
                if known == button and seen(ring) > 0 then found[name] = seen(ring) end
            end
        end
    end
    for _, shown in ipairs(module.shown) do
        look(shown.glow)
    end
    look(module.pickGlow)
    return found
end

describe("the glow on your own action bars", function()
    after_each(function()
        assert.are.same({}, client.errors)
        for index = 1, 2 do
            _G["ActionButton" .. index], _G["MultiBarBottomLeftButton" .. index] = nil, nil
        end
        _G.MaxDps, _G.EssentialCooldownViewer, _G.UtilityCooldownViewer = nil, nil, nil
    end)

    describe("and in the Cooldown Manager", function()
        local essential
        local function start()
            login(function()
                essential = manager("EssentialCooldownViewer", { STRIKE, CONSECRATION })
                local utility = manager("UtilityCooldownViewer", { EXORCISM, false })
                client.buttons.first, client.buttons.second = essential.items[1], essential.items[2]
                client.buttons.useful = utility.items[1]
            end)
        end

        it("is on the icon of the same spell", function()
            start()
            assert.are.same({ strike = 1, first = 1 }, glowing())
            use(STRIKE, 6)
            assert.are.same({ consecration = 1, second = 1 }, glowing())
            client.units.target.creature = UNDEAD
            set("glow", "chance")
            assert.are.same({ exorcism = 1, useful = 1 }, glowing())
        end)

        it("goes along at once when the game lays the icons out again, in combat too", function()
            start()
            essential:RefreshData({ CONSECRATION, STRIKE })
            client:advance(0.1):nextFrame()
            assert.are.same({ strike = 1, second = 1 }, glowing())
            essential:RefreshData({ CONSECRATION })
            client:advance(0.1):nextFrame()
            assert.are.same({ strike = 1 }, glowing())
            client.Addon:SetModuleOn("Priority", false)
            essential:RefreshData({ STRIKE })
            client:nextFrame()
            client.Addon:SetModuleOn("Priority", true)
            client:advance(1)
            client:nextFrame()
            assert.are.same({ strike = 1, first = 1 }, glowing())
        end)

        it("can be there only, or on the bars only", function()
            start()
            set("glowBars", false)
            assert.are.same({ first = 1 }, glowing())
            client.bindings.ACTIONBUTTON1 = "1"
            client:fire("UPDATE_BINDINGS")
            client:advance(1)
            assert.are.equal("1", module:KeyOf(STRIKE), "the key is still known")
            set("glowBars", true)
            set("glowCooldowns", false)
            assert.are.same({ strike = 1 }, glowing())
            assert.is_false(options().glowCooldowns.disabled())
            set("glow", "off")
            assert.is_true(options().glowCooldowns.disabled() and options().glowBars.disabled())
        end)

        it("is for what another addon says when you chose that", function()
            _G.MaxDps = { rotationEnabled = true, Spell = CONSECRATION }
            start()
            set("source", "maxdps")
            assert.are.same({ consecration = 1, second = 1 }, glowing())
        end)
    end)

    it("is on the button of the first spell that is ready, and on no other", function()
        login()
        assert.are.same({ strike = 1 }, glowing())
        use(STRIKE, 6)
        assert.are.same({ consecration = 1 }, glowing())
        use(CONSECRATION, 8)
        assert.are.same({}, glowing())
        client.units.target.creature = UNDEAD
        client:advance(0.2)
        assert.are.same({ exorcism = 1 }, glowing())
        client.unusable[WRATH] = nil
        client:advance(0.2)
        assert.are.same({ wrath = 1 }, glowing())
        client:advance(6)
        assert.are.same({ wrath = 1 }, glowing())
    end)

    it("takes a spell for ready when the game gives no cooldown", function()
        login()
        client.cooldowns[STRIKE] = false
        client:fire("SPELL_UPDATE_COOLDOWN")
        client:advance(0.2)
        assert.are.same({ strike = 1 }, glowing())
    end)

    it("can be for what is only possible at times, whatever comes first", function()
        login()
        set("glow", "chance")
        assert.are.same({}, glowing())
        client.units.target.creature = UNDEAD
        client.unusable[WRATH] = nil
        client:advance(0.2)
        assert.are.same({ exorcism = 1, wrath = 1 }, glowing())
        use(EXORCISM, 15)
        assert.are.same({ wrath = 1 }, glowing())
    end)

    it("can be off, and the icons too", function()
        login()
        set("icons", false)
        assert.are.equal(0, module.frame:GetAlpha())
        assert.are.same({ strike = 1 }, glowing())
        set("glow", "off")
        assert.are.same({}, glowing())
        set("icons", true)
        assert.are.equal(1, module.frame:GetAlpha())
    end)

    it("shows when the icons do", function()
        login()
        client:combat(false)
        client.units.target = nil
        client:fire("PLAYER_TARGET_CHANGED")
        assert.are.same({}, glowing())
        options().preview.set({}, true)
        client:advance(1)
        client:nextFrame()
        assert.are.same({ wrath = 1 }, glowing(), "the first of the list")
        client.Addon:SetModuleOn("Priority", false)
        assert.are.same({}, glowing())
    end)

    it("needs no key on the button, nor the keys on the icon", function()
        login(function()
            client.bindings.ACTIONBUTTON2 = "2"
        end)
        set("keys", false)
        assert.are.same({ strike = 1 }, glowing())
        assert.is_nil(module:KeyOf(CONSECRATION))
    end)

    it("follows a bar that fades or goes", function()
        login()
        client.buttons.strike:SetAlpha(0.3)
        client:nextFrame()
        assert.are.same({ strike = 0.3 }, glowing())
        client.buttons.strike:Hide()
        client:nextFrame()
        assert.are.same({}, glowing())
    end)

    it("moves along when you change your bars or your order", function()
        login()
        client.actions[1], client.actions[2] = client.actions[2], client.actions[1]
        client:fire("ACTIONBAR_SLOT_CHANGED")
        client:advance(1)
        client:nextFrame()
        assert.are.same({ consecration = 1 }, glowing(), "Holy Strike is on the second button now")
        options().listBox.args.holyStrikeDown.func()
        options().listBox.args.holyStrikeDown.func()
        client:advance(1)
        client:nextFrame()
        assert.are.same({ strike = 1 }, glowing(), "Consecration comes first")
        options().listBox.args.consecration.set({}, false)
        client:advance(1)
        client:nextFrame()
        assert.are.same({ consecration = 1 }, glowing())
    end)

    it("is on every button that casts it, macros too", function()
        login(function()
            client.actions[2] = { "macro", 7 }
            client.macros.Mine, client.actionTexts[2] = { body = "/cast [mod:shift] Exorcism; Holy Strike" }, "Mine"
        end)
        assert.are.same({ strike = 1, consecration = 1 }, glowing())
    end)

    it("is on the buttons of ElvUI and Bartender when they are there", function()
        login(function()
            local mine = CreateFrame("Button", nil, UIParent)
            rawset(mine, "GetAction", function()
                return "action", 1
            end)
            rawset(mine, "GetHotkey", function() end)
            client.buttons.elvui = mine
            local library = LibStub:NewLibrary("LibActionButton-1.0-ElvUI", 1)
            function library.GetAllButtons()
                return { [mine] = true }
            end
        end)
        assert.are.same({ elvui = 1 }, glowing())
    end)

    it("is for what another addon says when you chose that", function()
        login(function()
            _G.MaxDps = { rotationEnabled = true, Spell = CONSECRATION }
        end)
        set("source", "maxdps")
        assert.are.same({ consecration = 1 }, glowing())
        _G.MaxDps.Spell = EXORCISM
        client:advance(0.2)
        assert.are.same({ exorcism = 1 }, glowing())
        _G.MaxDps.Spell = SECRET
        client:advance(0.2)
        assert.are.same({}, glowing())
        _G.MaxDps.rotationEnabled = false
        client:advance(0.2)
        assert.are.same({ strike = 1 }, glowing(), "the own list")
        _G.MaxDps.rotationEnabled, _G.MaxDps.Spell = true, CONSECRATION
        client.units.target.creature = UNDEAD
        set("glow", "chance")
        assert.are.same({ exorcism = 1 }, glowing(), "MaxDps does not say that")
    end)

    it("is not yet on a spell the other addon wants a moment later", function()
        login()
        module:RegisterProvider({
            key = "later",
            name = "Later",
            IsAvailable = function()
                return true
            end,
            IsReady = function()
                return true
            end,
            GetIcon = function(place)
                if place == 1 then return 1, client.readyAt, STRIKE end
            end,
        })
        client.readyAt = client.time + 5
        set("source", "later")
        assert.are.same({}, glowing())
        client:advance(4)
        assert.are.same({ strike = 1 }, glowing())
    end)

    it("stays on the other addon's spell while your bars change", function()
        login(function()
            _G.MaxDps = { rotationEnabled = true, Spell = CONSECRATION }
        end)
        set("source", "maxdps")
        module:LayGlows()
        client:nextFrame()
        assert.are.same({ consecration = 1 }, glowing())
    end)

    it("shows every chance in the preview", function()
        login()
        client:combat(false)
        set("glow", "chance")
        options().preview.set({}, true)
        client:nextFrame()
        assert.are.same({ exorcism = 1, wrath = 1 }, glowing())
    end)

    it("has the colour you give it", function()
        login()
        local ring = module.shown[2].glow.rings[client.buttons.strike]
        assert.are.same({ 1, 0.82, 0.2 }, { unpack(ring.ants.vertexColor, 1, 3) })
        assert.are.same({ 1, 0.82, 0.2 }, { options().glowColor.get({ "glowColor" }) })
        options().glowColor.set({ "glowColor" }, 0, 0.5, 1)
        client:advance(1)
        assert.are.same({ 0, 0.5, 1 }, { unpack(ring.ants.vertexColor, 1, 3) })
        assert.is_false(options().glowColor.disabled())
        set("glow", "off")
        assert.is_true(options().glowColor.disabled())
    end)

    it("knows your seal on the bar", function()
        login(function()
            client.actions[1] = { "spell", COMMAND }
        end, { JUDGEMENT, COMMAND })
        assert.are.same({ strike = 1 }, glowing(), "the first button has the seal here")
    end)
end)
