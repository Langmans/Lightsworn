-- Screenshots for development (Core/Dev.lua): only in a copy straight from the repository, never
-- in a release (the packager comments it out), off until switched on.

local ME = "Aldo Dawn"
local function party()
    return { { name = "Bo", surname = "Lee", class = "PALADIN" }, { name = "Wyn", class = "WARRIOR" } }
end

---A development copy, logged in, with the screenshots switched on.
local function shooting()
    local client = NewClient({ dev = true }):login()
    local dev = client.Addon:DevOptions().args
    assert.is_false(dev.on.get(), "off until switched on")
    client:slash(""):slash("")
    client:advance(3)
    assert.are.equal(0, client.screenshots)
    dev.on.set(nil, true)
    return client
end

describe("development screenshots", function()
    it("take one the first time, after saying which, and once until forgotten", function()
        local client = shooting()
        client:run(client.Addon.window.close, "OnClick"):slash("")
        assert.is_true(client:printedContains("|cff888888[Lightsworn dev] window: alone|r"))
        client:advance(1)
        assert.are.equal(1, client.screenshots)
        client:slash(""):advance(3):slash(""):advance(3)
        assert.are.equal(1, client.screenshots)
        client.Addon:DevOptions().args.forget.func()
        client:advance(6)
        assert.are.equal(2, client.screenshots)
    end)

    it("know the moments from the in-game checks", function()
        local client = shooting()
        local Addon = client.Addon
        local steps = {
            function()
                client:slash("options")
            end,
            function()
                client:group(party())
            end,
            function()
                client:slash("")
            end,
            function()
                Addon:SetBlessing(ME, "WARRIOR", "kings")
            end,
            function()
                Addon:SetOverride(ME, Addon.memberByName.Wyn, "might")
            end,
            function()
                client:run(Addon.window.rows[1].frame, "OnClick")
            end,
            function()
                client:run(Addon.window.rows[1].cells[1].frame, "OnEnter")
            end,
            function()
                client:receive("Bo Lee", "SELF 607010nnnnnn@3nnnnnnnn")
            end,
            function()
                client:slash("unlock")
                client.mouseOver = Addon.bar.frame
            end,
            function()
                Addon:SetAura(ME, "devotion")
            end,
            function()
                client:respec("TANK"):buff("player", 25780, 1500)
            end,
            function()
                Addon:GetModule("CombatTracker").db.profile.swing = true
                client:combat(true)
            end,
            function()
                client:combat(false):group(party(), true)
            end,
            function()
                client:target({ name = "Pip", surname = "Far", class = "WARRIOR", pvp = true })
            end,
            function()
                client:target({ name = "Pop", surname = "Far", class = "WARRIOR" })
            end,
            function()
                client:run(Addon.window.buttons.setups, "OnClick")
            end,
            function()
                Addon:LoadSetup("Raid")
            end,
            function()
                Addon:GetModule("CombatTracker"):SetPreview(true)
            end,
            function()
                Addon:SetModuleOn("Priority", true)
                Addon:GetModule("Priority"):SetPreview(true)
            end,
        }
        for _, step in ipairs(steps) do
            step()
            client:advance(11)
        end
        local shots = Addon.db.global.dev.shots
        for _, kind in ipairs({
            "window: in a party",
            "window: in a raid",
            "window: a class folded out",
            "window: a cell missing",
            "window: a player with their own blessing",
            "window: another paladin",
            "bar: a cell missing",
            "bar: a square glows",
            "bar: in combat",
            "bar: its handle",
            "bar: your aura missing",
            "bar: Righteous Fury good",
            "bar: somebody outside the group, flagged for PvP",
            "bar: somebody outside the group, by target",
            "tooltip of a cell",
            "setups: the menu",
            "setups: one loaded",
            "options window",
            "tracker: in combat, straight",
            "tracker: the preview, straight",
            "tracker: well into a fight, calm",
            "tracker: the swing timer",
            "what to press next: the preview",
        }) do
            assert.is_string(shots[kind], kind)
        end
        client:slash("options")
    end)

    it("are in the options, and nowhere in a release", function()
        NewClient({ dev = true }):login()
        local function page()
            return LibStub("AceConfigRegistry-3.0"):GetOptionsTable("Lightsworn", "dialog", "test-1").args.general
        end
        assert.is_table(page().args.dev)
        local client = NewClient():login()
        assert.is_nil(client.Addon.DevOptions)
        assert.is_nil(page().args.dev)
    end)
end)
