-- The modules (Core/Modules.lua): their switches, their saved settings and their pages in the options.

local function page(name)
    return LibStub("AceConfigRegistry-3.0"):GetOptionsTable("Lightsworn", "dialog", "test-1").args[name]
end

describe("a module", function()
    it("is on unless the profile switched it off, and stops and starts with its switch", function()
        local client = NewClient():login()
        local addon = client.Addon
        local module = addon:GetModule("CombatTracker")
        assert.is_true(module:IsEnabled())
        addon:SetModuleOn("CombatTracker", false)
        assert.is_false(module:IsEnabled())
        assert.is_false(addon.db.profile.modules.CombatTracker)
        client:logout()
        client = NewClient({ saved = Saved() }):login()
        assert.is_false(client.Addon:GetModule("CombatTracker"):IsEnabled())
        client.Addon:SetModuleOn("CombatTracker", true)
        assert.is_true(client.Addon:GetModule("CombatTracker"):IsEnabled())
        assert.are.same({}, client.errors)
    end)

    it("follows the profile", function()
        local client = NewClient():login()
        local addon = client.Addon
        addon:SetModuleOn("CombatTracker", false)
        addon.db:SetProfile("Other")
        assert.is_true(addon:GetModule("CombatTracker"):IsEnabled())
        addon.db:SetProfile("Default")
        assert.is_false(addon:GetModule("CombatTracker"):IsEnabled())
        assert.are.same({}, client.errors)
    end)

    it("follows a profile changed in combat once the fight is over", function()
        local client = NewClient():login()
        local addon = client.Addon
        addon:SetModuleOn("CombatTracker", false)
        client:combat(true)
        addon.db:SetProfile("Other")
        assert.is_false(addon:GetModule("CombatTracker"):IsEnabled())
        client:combat(false)
        assert.is_true(addon:GetModule("CombatTracker"):IsEnabled())
        assert.are.same({}, client.errors)
    end)

    it("has a switch among the general options and a page of its own, grey while it is off", function()
        local client = NewClient():login()
        local switch = page("general").args.modulesBox.args.CombatTracker
        assert.are.equal("Combat Tracker", switch.name)
        assert.is_true(switch.get())
        assert.are.equal("Combat Tracker", page("CombatTracker").name)
        assert.is_false(page("CombatTracker").disabled())
        switch.set(nil, false)
        assert.is_false(switch.get())
        assert.is_true(page("CombatTracker").disabled())
        assert.is_true(page("CombatTracker").hidden(), "its tab goes")
        client:combat(true)
        assert.is_true(switch.disabled())
    end)

    it("only for paladins is nowhere for anybody else", function()
        local client = NewClient({ class = "MAGE" }):login()
        assert.is_false(client.Addon:GetModule("CombatTracker"):IsEnabled())
        assert.is_nil(page("CombatTracker"))
        local box = page("general").args.modulesBox
        assert.is_nil(box and box.args.CombatTracker)
        assert.are.same({}, client.containers)
        assert.are.same({}, client.errors)
    end)

    it("made for Forever is not in the addon on Classic Era", function()
        local client = NewClient({ era = true }):login()
        assert.is_nil(client.Addon:GetModule("CombatTracker", true))
        assert.is_nil(page("general").args.modulesBox.args.CombatTracker)
        assert.is_table(page("general").args.modulesBox.args.Symbols)
        assert.are.same({}, client.errors)
    end)

    it("can be missing: nothing else needs it", function()
        for _, era in ipairs({ false, true }) do
            local all = {}
            for _, module in ipairs(NewClient({ era = era }).Addon.orderedModules) do
                all[#all + 1] = module:GetName()
            end
            for _, name in ipairs(all) do
                local client = NewClient({ era = era, without = name, known = { 19740, 25782, 20271, 20375 } })
                assert.is_nil(client.Addon:GetModule(name, true))
                client:login()
                for _, module in ipairs(client.Addon.orderedModules) do
                    client.Addon:SetModuleOn(module:GetName(), true)
                end
                client:slash("bar always"):slash(""):advance(1)
                client:group({ { name = "Anna", class = "PALADIN" }, { name = "Bob", class = "WARRIOR" } }, true)
                client:fire("READY_CHECK", "Anna", 30):fire("PLAYER_TARGET_CHANGED")
                client:fire("UNIT_AURA", "player"):fire("MERCHANT_SHOW"):advance(7)
                client:combat(true)
                client:advance(1)
                client:combat(false)
                client:fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 20375):advance(1)
                assert.is_table(page("general"))
                assert.are.same({}, client.errors, name)
            end
        end
    end)

    it("can be off together with all the others", function()
        for _, era in ipairs({ false, true }) do
            local client = NewClient({ era = era, known = { 19740, 25782, 20271, 20375 } }):login()
            for _, module in ipairs(client.Addon.orderedModules) do
                client.Addon:SetModuleOn(module:GetName(), false)
            end
            client:slash("bar always"):slash(""):advance(1)
            client:group({ { name = "Bob", class = "WARRIOR" } }, true)
            client:fire("READY_CHECK", "Bob", 30):advance(7)
            client:combat(true)
            client:combat(false)
            client:advance(1)
            assert.is_true(client.Addon.bar.frame:IsShown())
            assert.are.same({}, client.Addon:Gaps())
            assert.are.same({}, client.errors)
        end
    end)

    it("takes over the settings that were the addon's own, in every profile", function()
        local client = NewClient():login()
        client.Addon.db.profile.symbolsLow = 7
        client.Addon.db:SetProfile("Other")
        client.Addon.db.profile.buySymbols = true
        client:logout()
        client = NewClient({ saved = Saved() }):login()
        local db, module = client.Addon.db, client.Addon:GetModule("Symbols")
        assert.is_true(module.db.profile.buySymbols)
        assert.are.equal(20, module.db.profile.symbolsLow)
        assert.is_nil(db.profile.buySymbols)
        db:SetProfile("Default")
        assert.are.equal(7, module.db.profile.symbolsLow)
        assert.is_nil(db.profile.symbolsLow)
        -- What you set since stays.
        module.db.profile.symbolsLow = 9
        client:logout()
        client = NewClient({ saved = Saved() }):login()
        client.Addon.db:SetProfile("Default")
        assert.are.equal(9, client.Addon:GetModule("Symbols").db.profile.symbolsLow)
        assert.are.same({}, client.errors)
    end)
end)
