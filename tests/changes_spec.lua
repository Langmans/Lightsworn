-- Who changed the assignments, as a line in your own chat (Core/Changes.lua).

describe("somebody else's changes", function()
    local client, Addon

    ---A raid led by Bo, with Cy the paladin and Wyn and Rox; what came with joining is over.
    local function start(mode)
        client = NewClient():login()
        Addon = client.Addon
        if mode then Addon.db.profile.tellChanges = mode end
        client:group({
            { name = "Bo", surname = "Lee", class = "PALADIN", leader = true },
            { name = "Cy", surname = "Ray", class = "PALADIN" },
            { name = "Wyn", surname = "Dee", class = "WARRIOR" },
            { name = "Rox", surname = "Kay", class = "ROGUE" },
        }, true)
        client.units.player.leader = false
        client:receive("Cy Ray", "SELF 101010nnnnnn@nnnnnnnnn", "RAID")
        client:advance(15)
        wipe(client.printed)
    end
    ---The lines in the chat once it is quiet, without the addon's name.
    local function told()
        client:advance(3)
        local lines = {}
        for _, line in ipairs(client.printed) do
            lines[#lines + 1] = line:gsub("^.-|r: ", "")
        end
        wipe(client.printed)
        return lines
    end
    local function from(sender, ...)
        for _, text in ipairs({ ... }) do
            client:receive(sender, text, "RAID")
        end
    end

    it("to your part are told once they are done, with only what is new", function()
        start()
        from("Bo Lee", "ASSIGN Aldo Dawn 1 1", "ASSIGN Aldo Dawn 1 2", "ASSIGN Aldo Dawn 2 2", "AASSIGN Aldo Dawn 1")
        assert.are.same({}, client.printed, "Bo may still be busy")
        assert.are.same({ "Bo changed your part: Might to Warrior, Rogue; Devotion Aura" }, told())
        from("Bo Lee", "ASSIGN Aldo Dawn 2 3")
        assert.are.same({ "Bo changed your part: Kings to Rogue" }, told())
        from("Bo Lee", "CLEAR")
        assert.are.same({ "Bo changed your part: nothing to Warrior, Rogue; no aura" }, told())
        assert.are.same({}, client.errors)
    end)

    it("to your part give a toast too, that opens the window; not in combat, and by an option", function()
        local engine
        local function toast()
            local entry = engine.current
            return entry and not engine.fadeStart and entry.info or nil
        end
        start("never")
        engine = LibStub("LibCheers-1.0").engine
        Addon.db.profile.remindBless = false
        from("Bo Lee", "ASSIGN Aldo Dawn 1 2")
        assert.are.same({}, told(), "the chat is off")
        assert.are.equal("Bo changed your part", toast().title)
        assert.are.equal("Might to Warrior", toast().text)
        toast().OnClick()
        assert.is_true(Addon.window.frame:IsShown())
        start()
        engine = LibStub("LibCheers-1.0").engine
        Addon.db.profile.remindBless = false
        client.inCombat = true
        from("Bo Lee", "ASSIGN Aldo Dawn 1 2")
        assert.are.equal(1, #told())
        client.inCombat = false
        Addon.db.profile.remindChanges = false
        from("Bo Lee", "ASSIGN Aldo Dawn 1 3")
        assert.are.equal(1, #told())
        assert.is_nil(toast())
    end)

    it("make one line when they come a second apart", function()
        start()
        for class = 1, 2 do
            from("Bo Lee", ("ASSIGN Aldo Dawn %d 2"):format(class))
            client:advance(1)
            assert.are.same({}, client.printed)
        end
        assert.are.same({ "Bo changed your part: Might to Warrior, Rogue" }, told())
    end)

    it("wait as long as the options say", function()
        start()
        Addon.db.profile.tellDelay = 1
        from("Bo Lee", "ASSIGN Aldo Dawn 1 2")
        client:advance(1.2)
        assert.are.equal(1, #client.printed)
        Addon.db.profile.tellDelay = 20
        from("Bo Lee", "ASSIGN Aldo Dawn 1 3")
        client:advance(19)
        assert.are.equal(1, #client.printed)
        client:advance(1.2)
        assert.are.equal(2, #client.printed)
    end)

    it("for single players are told too", function()
        start()
        from("Bo Lee", "NASSIGN Aldo_Dawn 1 Wyn_Dee 3")
        assert.are.same({ "Bo changed your part: Kings to Wyn" }, told())
        from("Bo Lee", "NASSIGN Aldo_Dawn 1 Wyn_Dee 0")
        assert.are.same({ "Bo changed your part: Wyn as their class" }, told())
    end)

    it("are not told when nothing is different, for a class not here, or from who may not", function()
        start()
        from("Bo Lee", "ASSIGN Aldo Dawn 1 2", "ASSIGN Aldo Dawn 1 0", "ASSIGN Aldo Dawn 4 1", "REQ")
        from("Cy Ray", "ASSIGN Aldo Dawn 1 3")
        assert.are.same({}, told())
        Addon:SetBlessing(Addon.player, "WARRIOR", "might")
        assert.are.same({}, told(), "your own")
    end)

    it("to others are told only when the options say so", function()
        start()
        from("Bo Lee", "ASSIGN Cy Ray 1 2")
        from("Cy Ray", "ASSIGN Cy Ray 2 3")
        assert.are.same({}, told())
        start("all")
        from("Bo Lee", "ASSIGN Cy Ray 1 2", "ASSIGN Aldo Dawn 1 3")
        assert.are.same({ "Bo changed your part: Kings to Warrior", "Bo changed Cy's part: Might to Warrior" }, told())
        from("Cy Ray", "ASSIGN Cy Ray 2 3")
        assert.are.same({ "Cy changed their own part: Kings to Rogue" }, told())
        start("never")
        from("Bo Lee", "ASSIGN Aldo Dawn 1 2")
        assert.are.same({}, told())
    end)

    it("to others are not told just after joining, nor in a group the game made", function()
        start("all")
        client:group({})
        client:group({
            { name = "Bo", surname = "Lee", class = "PALADIN", leader = true },
            { name = "Wyn", class = "WARRIOR" },
        })
        wipe(client.printed)
        from("Bo Lee", "PASSIGN Bo Lee@2nnnnnnnn")
        assert.are.same({}, told())
        client:advance(10)
        client.instanceGroup = true
        from("Bo Lee", "PASSIGN Bo Lee@3nnnnnnnn")
        assert.are.same({}, told())
        client.instanceGroup = false
        from("Bo Lee", "PASSIGN Bo Lee@1nnnnnnnn")
        assert.are.same({ "Bo changed their own part: Wisdom to Warrior" }, told())
    end)

    it("are dropped when their paladin leaves meanwhile", function()
        start("all")
        from("Bo Lee", "ASSIGN Cy Ray 1 2")
        client:group({ { name = "Bo", surname = "Lee", class = "PALADIN", leader = true } }, true)
        assert.are.same({}, told())
        assert.are.same({}, client.errors)
    end)
end)
