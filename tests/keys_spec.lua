-- The key on the big icon of what to press next (Modules/Priority/Keys.lua): from the game's bars, those of
-- LibActionButton (ElvUI, Bartender), and out of macros.

local JUDGEMENT, STRIKE, CONSECRATION, EXORCISM = 20271, 679, 26573, 879

local client, module

local function login(setup)
    client = NewClient({ known = { 19740, JUDGEMENT, STRIKE, CONSECRATION, EXORCISM } })
    setup(client)
    client:login()
    module = client.Addon:GetModule("Priority")
    client.Addon:SetModuleOn("Priority", true)
    client:advance(1)
end

local function key(spell)
    return module:KeyOf(spell)
end

---@param fake table
---@param body string
---@param subtype string? "spell": the slot tells the spell the macro casts now
---@param id number
local function macro(fake, slot, body, id, subtype)
    fake.actions[slot] = { "macro", id, subtype }
    fake.macros.Mine, fake.macros[id] = { body = body }, { body = "/cast Exorcism" }
    fake.actionTexts[slot] = "Mine"
end

---A bar button as LibActionButton makes them.
local function button(slot, bound, kind)
    local made = CreateFrame("Frame", nil, UIParent)
    rawset(made, "GetAction", function()
        return kind or "action", slot
    end)
    rawset(made, "GetHotkey", function()
        return bound
    end)
    return made
end

describe("the key of what to press next", function()
    it("comes from the game's own bars", function()
        login(function(fake)
            fake.actions[2] = { "spell", JUDGEMENT }
            fake.actions[15] = { "spell", STRIKE }
            fake.actions[61] = { "spell", CONSECRATION }
            fake.actions[62] = { "item", 5 }
            fake.bindings.ACTIONBUTTON2 = "2"
            fake.bindings.ACTIONBUTTON3 = "3"
            fake.bindings.MULTIACTIONBAR1BUTTON1 = "SHIFT-Q"
            fake.bindings.MULTIACTIONBAR1BUTTON2 = "F"
        end)
        assert.are.equal("2", key(JUDGEMENT))
        assert.are.equal("SQ", key(CONSECRATION))
        assert.is_nil(key(STRIKE), "that is on the second page")
        assert.is_nil(key(nil))
        assert.is_nil(key(-1), "Hekili's number for what is no spell")
        client.actionPage = 2
        client:fire("ACTIONBAR_PAGE_CHANGED")
        client:fire("ACTIONBAR_PAGE_CHANGED")
        client:advance(1)
        assert.are.equal("3", key(STRIKE))
        assert.is_nil(key(JUDGEMENT))
    end)

    it("shows on the big icon, and only when you want it", function()
        login(function(fake)
            fake.actions[2] = { "spell", JUDGEMENT }
            fake.bindings.ACTIONBUTTON2 = "2"
        end)
        local icon
        for _, shown in ipairs(module.shown) do
            if shown.spell.key == "judgement" then icon = shown end
        end
        assert.are.equal("2", icon.key:GetText())
        client.bindings.ACTIONBUTTON2 = "CTRL-E"
        client:fire("UPDATE_BINDINGS")
        client:advance(1)
        assert.are.equal("CE", icon.key:GetText())
        local options =
            LibStub("AceConfigRegistry-3.0"):GetOptionsTable("Lightsworn", "dialog", "test-1").args.modules.args.Priority.args
        options.keys.set({ "keys" }, false)
        client:advance(1)
        assert.are.equal("", icon.key:GetText())
        client:fire("UPDATE_BINDINGS")
        client:advance(1)
        assert.are.equal("", icon.key:GetText())
    end)

    it("comes from a macro, whatever it would cast right now", function()
        login(function(fake)
            macro(
                fake,
                1,
                "#showtooltip\n/startattack\n/cast [mod:shift, harm] Exorcism; [nomod] !Judgement(Rank 2)\n"
                    .. "/castsequence reset=target Holy Strike, Consecration",
                7
            )
            fake.bindings.ACTIONBUTTON1 = "1"
        end)
        assert.are.equal("S1", key(EXORCISM))
        assert.are.equal("1", key(JUDGEMENT))
        assert.are.equal("1", key(STRIKE))
        assert.are.equal("1", key(CONSECRATION))
        client.macros.Mine.body = "/cast Exorcism"
        client:fire("UPDATE_MACROS")
        client:advance(1)
        assert.are.equal("1", key(EXORCISM))
        assert.is_nil(key(JUDGEMENT))
    end)

    it("goes by the spell alone when the macro's text cannot be told", function()
        login(function(fake)
            -- Two macros can share a name; this text is the other one's.
            macro(fake, 1, "/cast Exorcism", JUDGEMENT, "spell")
            fake.bindings.ACTIONBUTTON1 = "1"
        end)
        assert.are.equal("1", key(JUDGEMENT))
        assert.is_nil(key(EXORCISM))
    end)

    it("knows the macro's text when the slot tells the spell", function()
        login(function(fake)
            macro(fake, 1, "/cast [mod:alt] Exorcism; Judgement", JUDGEMENT, "spell")
            fake.bindings.ACTIONBUTTON1 = "1"
        end)
        assert.are.equal("1", key(JUDGEMENT))
        assert.are.equal("A1", key(EXORCISM))
    end)

    it("takes the button of the spell itself before a macro", function()
        login(function(fake)
            macro(fake, 1, "/cast Judgement", 7)
            fake.actions[2] = { "spell", JUDGEMENT }
            fake.bindings.ACTIONBUTTON1, fake.bindings.ACTIONBUTTON2 = "1", "2"
        end)
        assert.are.equal("2", key(JUDGEMENT))
    end)

    it("comes from the buttons of ElvUI and Bartender when they are there", function()
        login(function(fake)
            fake.actions[2] = { "spell", JUDGEMENT }
            fake.actions[30] = { "spell", STRIKE }
            fake.actions[31] = { "spell", CONSECRATION }
            fake.bindings.ACTIONBUTTON2 = "2"
            local hidden = button(31, "H")
            hidden:Hide()
            local all = { [button(30, "R")] = true, [button(2, nil)] = true, [hidden] = true }
            for _ = 1, 5 do
                all[button(30, nil)] = true
            end
            fake.hidden = hidden
            all[button(JUDGEMENT, "J", "spell")] = true
            local library = LibStub:NewLibrary("LibActionButton-1.0-ElvUI", 1)
            function library.GetAllButtons()
                return all
            end
        end)
        assert.are.equal("R", key(STRIKE))
        assert.is_nil(key(CONSECRATION), "a bar that is off")
        assert.is_nil(key(JUDGEMENT), "the game's own bars are not there then")
        client.hidden:Show()
        client:combat(true)
        client:advance(1)
        assert.are.equal("H", key(CONSECRATION), "a bar that comes with the fight")
    end)

    it("shows for what another addon says too", function()
        login(function(fake)
            fake.actions[2] = { "spell", JUDGEMENT }
            fake.bindings.ACTIONBUTTON2 = "2"
            _G.MaxDps = { rotationEnabled = true, Spell = JUDGEMENT }
        end)
        module.db.profile.source = "maxdps"
        module:Update()
        client:combat(true)
        client:advance(0.2)
        assert.are.equal("2", module.picks[1].key:GetText())
        _G.MaxDps.Spell = EXORCISM
        client:advance(0.2)
        assert.are.equal("", module.picks[1].key:GetText())
        _G.MaxDps = nil
        assert.are.same({}, client.errors)
    end)
end)
