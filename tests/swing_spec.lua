-- The Combat Tracker's swing timer: a line along the border of the seal, empty when the main hand hits again.

local JUDGEMENT, VENGEANCE = 20271, 20049
local MAIN, OFF = 0, 1

local function login(opts)
    opts = opts or {}
    opts.known = { JUDGEMENT }
    opts.traits = { VENGEANCE }
    opts.saved = opts.saved or { namespaces = { CombatTracker = { profiles = { Default = { swing = true } } } } }
    local client = NewClient(opts):login()
    return client, client.Addon:GetModule("CombatTracker")
end

local function options()
    return LibStub("AceConfigRegistry-3.0"):GetOptionsTable("Lightsworn", "dialog", "test-1").args.modules.args.CombatTracker.args
end

local function switch(client, option, value)
    local args = options();
    (args[option] or args.lookTab.args.stacksBox.args[option]).set({ option }, value)
    client:advance(1)
end

describe("the swing timer", function()
    it("runs out along the seal's border until the main hand hits again", function()
        local client, module = login()
        local bar = module.build.swing
        assert.are.equal(module.build, bar.parent.parent)
        assert.are.equal(0, bar.value, "empty before the first hit")
        client:combat(true):fire("PLAYER_SWING", 3.4, MAIN)
        assert.are.equal(client.time, bar.timer.start)
        assert.are.equal(3.4, bar.timer.length)
        assert.are.equal(Enum.StatusBarTimerDirection.RemainingTime, bar.timerDirection)
        client:advance(1)
        client:fire("PLAYER_SWING", 2, OFF)
        assert.are.equal(3.4, bar.timer.length, "not the off hand's")
        client:fire("PLAYER_SWING", 2.8, MAIN)
        assert.are.equal(client.time, bar.timer.start)
        assert.are.equal(2.8, bar.timer.length)
        assert.are.same({}, client.errors)
    end)

    it("is off until you switch it on, and not there without the seal", function()
        local client, module = login({ saved = {} })
        assert.is_false(options().lookTab.args.stacksBox.args.swing.get({ "swing" }))
        assert.is_nil(module.build.swing)
        client:fire("PLAYER_SWING", 3.4, MAIN)
        switch(client, "swing", true)
        assert.is_table(module.build.swing)
        module:SetPlace("seal", module.NEVER)
        client:advance(1)
        assert.is_nil(module.build.swing)
        client:fire("PLAYER_SWING", 3.4, MAIN)
        assert.are.same({}, client.errors)
    end)

    it("goes round the ring of a seal below the character too", function()
        local client, module = login()
        module:SetPlace("seal", module.places.center)
        client:advance(1)
        client:fire("PLAYER_SWING", 3.4, MAIN)
        assert.are.equal(3.4, module.build.swing.timer.length)
        assert.are.same({}, client.errors)
    end)

    it("has an example in the preview", function()
        local client, module = login()
        switch(client, "preview", true)
        assert.are.equal(0.65, module.sample.swing.value)
    end)

    it("does nothing while the module is off", function()
        local client, module = login()
        module:Disable()
        client:fire("PLAYER_SWING", 3.4, MAIN)
        assert.are.same({}, client.errors)
    end)
end)
