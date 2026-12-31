-- The hammer that flies in when Hammer of Wrath can be cast (Modules/Hammer).

local WRATH, WRATH_3, JUDGEMENT = 24275, 24239, 20271
local FAR = 3 -- seconds in which every movement ends

local function login(opts)
    opts = opts or {}
    opts.known = opts.known or { 19740, WRATH }
    local client = NewClient(opts):login()
    client.unusable[WRATH] = true
    client.unusable[WRATH_3] = true
    client.Addon:SetModuleOn("Hammer", true)
    client.units.target = { name = "Orc", enemy = true }
    client:fire("PLAYER_TARGET_CHANGED"):advance(1)
    return client, client.Addon:GetModule("Hammer")
end

local function options()
    return LibStub("AceConfigRegistry-3.0"):GetOptionsTable("Lightwork", "dialog", "test-1").args.modules.args.Hammer.args
end

local function set(client, key, value)
    options()[key].set({ key }, value)
    client:advance(0.2)
end

---Lets the target get low, or not any more.
local function low(client, on)
    client.unusable[WRATH] = not on
    client:advance(0.2)
end

local function settle(client)
    client:advance(FAR):nextFrame()
end

local function cast(client, spell)
    client:fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", spell)
end

describe("the hammer for Hammer of Wrath", function()
    it("is off until you switch it on, and not on Classic Era", function()
        assert.is_false(NewClient():login().Addon:GetModule("Hammer"):IsEnabled())
        assert.is_nil(NewClient({ era = true }):login().Addon:GetModule("Hammer", true))
    end)

    it("flies in when the target is low, and leaves when it is not any more", function()
        local client, module = login()
        assert.is_false(module.hammer:IsShown())
        low(client, true)
        assert.is_true(module.hammer:IsShown())
        assert.is_true(select(4, module.hammer:GetPoint()) < 0, "from the lower left")
        settle(client)
        assert.are.same({ "CENTER", 0, 0 }, { module.hammer:GetPoint(), select(4, module.hammer:GetPoint()) })
        low(client, false)
        settle(client)
        assert.is_false(module.hammer:IsShown())
        assert.are.same({}, client.errors)
    end)

    it("is thrown as you cast, and back once it is ready", function()
        local client, module = login()
        low(client, true)
        settle(client)
        cast(client, JUDGEMENT)
        assert.is_true(module.up, "another spell")
        client:fire("UNIT_SPELLCAST_SUCCEEDED", "party1", "cast", WRATH)
        assert.is_true(module.up, "somebody else's")
        cast(client, WRATH)
        assert.is_false(module.up)
        client:advance(0.2):nextFrame()
        assert.is_true(select(4, module.hammer:GetPoint()) > 0, "to the upper right")
        settle(client)
        assert.is_false(module.hammer:IsShown())
        client:advance(4)
        assert.is_true(module.hammer:IsShown(), "after its 6 seconds")
    end)

    it("does nothing without the spell or a target, and stops with the module", function()
        local client, module = login({ known = { 19740 } })
        low(client, true)
        assert.is_false(module.hammer:IsShown())
        client, module = login()
        low(client, true)
        client.units.target = nil
        client:fire("PLAYER_TARGET_CHANGED")
        settle(client)
        assert.is_false(module.hammer:IsShown())
        assert.is_nil(module.ticker)
        client.units.target = { name = "Orc", enemy = true }
        client:fire("PLAYER_TARGET_CHANGED"):advance(1)
        assert.is_true(module.hammer:IsShown())
        client.Addon:SetModuleOn("Hammer", false)
        assert.is_false(module.hammer:IsShown())
        assert.is_nil(module.ticker)
    end)

    it("can stand still", function()
        local client, module = login()
        set(client, "move", false)
        low(client, true)
        assert.are.equal(0, select(4, module.hammer:GetPoint()) or 0)
        assert.is_true(module.hammer:IsShown())
        cast(client, WRATH)
        assert.is_false(module.hammer:IsShown())
    end)

    it("sounds when you want it", function()
        local client = login()
        local before = #client.played
        low(client, true)
        assert.are.equal(before, #client.played)
        low(client, false)
        set(client, "sound", "Lightwork: Holy chime")
        before = #client.played
        low(client, true)
        assert.are.equal(before + 1, #client.played)
        client:advance(3)
        assert.are.equal(before + 1, #client.played, "once")
        set(client, "preview", true)
        assert.are.equal(before + 1, #client.played, "not in the preview")
    end)

    it("has a preview that comes and goes, until a fight", function()
        local client, module = login()
        client.units.target = nil
        assert.is_false(options().preview.get())
        assert.is_false(options().preview.disabled())
        set(client, "preview", true)
        assert.is_true(options().preview.get())
        assert.is_true(module.up)
        client:advance(2.5)
        assert.is_false(module.up, "thrown")
        client:advance(2.5)
        assert.is_true(module.up)
        set(client, "scale", 1.5)
        assert.are.equal(1.5, module.frame:GetScale())
        client:combat(true)
        assert.is_false(options().preview.get())
        settle(client)
        assert.is_false(module.hammer:IsShown())
        client:combat(false):advance(1)
        set(client, "preview", true)
        set(client, "preview", false)
        settle(client)
        assert.is_false(module.hammer:IsShown())
    end)
end)
