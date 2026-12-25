-- Named setups: who gives what, saved and put back (Core/Setups.lua, the window's Setups button).

local ME, BO, CY = "Aldo Dawn", "Bo Lee", "Cy Moe"
local ALL_THREE = "607010nnnnnn@nnnnnnnnn" -- Wisdom 6, Might 7, Kings 1

describe("a setup", function()
    local client, Addon

    local function paladin(name, surname)
        return { name = name, surname = surname, class = "PALADIN" }
    end
    local function warrior()
        return { name = "Wyn", surname = "Far", class = "WARRIOR" }
    end
    local function start(opts)
        client = NewClient(opts):login():slash("")
        Addon = client.Addon
    end
    ---You and Bo, with Bo's Might on warriors, yours on Wyn apart, and an aura each.
    local function plan()
        client:group({ paladin("Bo", "Lee"), warrior() })
        client:receive(BO, "SELF " .. ALL_THREE):receive(BO, "ASELF 70nnnnnnnnnnnn@0")
        Addon:SetBlessing(ME, "WARRIOR", "kings")
        Addon:SetBlessing(BO, "WARRIOR", "might")
        Addon:SetOverride(ME, Addon.memberByName["Wyn Far"], "wisdom")
        Addon:SetAura(BO, "devotion")
        client:advance(0.5)
    end
    local function part(name)
        local theirs = Addon.plan.paladins[name]
        return { theirs.assign.WARRIOR, theirs.overrides["Wyn Far"], theirs.aura }
    end
    local function openMenu()
        client:run(Addon.window.buttons.setups, "OnClick")
        local texts = {}
        for index, entry in ipairs(client.menu) do
            texts[index] = entry.text
        end
        return texts
    end

    before_each(function()
        start()
    end)

    it("puts back who gave what, players apart and auras included, and tells the group", function()
        plan()
        Addon:SaveSetup("Raid")
        client:slash("clear")
        assert.are.same({}, part(BO))
        client:advance(2)
        client.sent = {}
        Addon:LoadSetup("Raid")
        client:advance(2)
        assert.are.same({ "kings", "wisdom" }, part(ME))
        assert.are.same({ "might", nil, "devotion" }, part(BO))
        assert.is_true(#client.sent > 0)
        assert.is_true(client:printedContains("Setup loaded: Raid"))
        assert.are.same({}, client.errors)
    end)

    it("is a copy: later changes don't touch it", function()
        plan()
        Addon:SaveSetup("Raid")
        Addon:SetBlessing(BO, "WARRIOR", "wisdom")
        Addon:LoadSetup("Raid")
        Addon:SetBlessing(BO, "WARRIOR", nil)
        Addon:LoadSetup("Raid")
        assert.are.equal("might", part(BO)[1])
    end)

    it("is there for another character of the account, after a restart", function()
        plan()
        Addon:SaveSetup("Raid")
        client:logout()
        client = NewClient({ saved = Saved() })
        client.units.player.name = "Alt"
        client:login()
        assert.are.same({ "Raid" }, client.Addon:SetupNames())
    end)

    describe("of the last group", function()
        ---@return boolean
        local function offered()
            for _, text in ipairs(openMenu()) do
                if text == "Last group" then return true end
            end
            return false
        end

        it("is offered after a reload, and gives who has no addon their part again", function()
            assert.is_false(offered(), "nothing to go back to yet")
            plan()
            client:logout()
            local saved = Saved()
            client = NewClient({ saved = saved }):login():slash("")
            Addon = client.Addon
            assert.is_false(offered(), "nobody to give a part")
            client:group({ paladin("Bo", "Lee"), warrior() })
            client:receive(BO, "SELF " .. ALL_THREE):receive(BO, "ASELF 70nnnnnnnnnnnn@0")
            assert.are.same({}, part(BO))
            assert.is_true(offered())
            client:pick("Last group")
            assert.are.same({ "kings", "wisdom" }, part(ME))
            assert.are.same({ "might", nil, "devotion" }, part(BO))
            assert.is_true(client:printedContains("Setup loaded: Last group"))
            assert.is_nil(Addon.lastSetup, "no name to save over")
            assert.are.same({}, Addon:SetupNames())
            Addon:Undo()
            assert.are.same({}, part(BO))
            assert.are.same({}, client.errors)
        end)

        it("is kept when the group ends, not when it had no part for anybody else", function()
            plan()
            client:group({}):advance(1)
            client:group({ paladin("Cy", "Moe"), warrior() }):advance(1)
            client:receive(CY, "SELF " .. ALL_THREE)
            client:group({}):advance(1)
            client:group({ paladin("Bo", "Lee"), warrior() })
            client:receive(BO, "SELF " .. ALL_THREE):receive(BO, "ASELF 70nnnnnnnnnnnn@0")
            assert.is_true(offered())
            client:pick("Last group")
            assert.are.same({ "might", nil, "devotion" }, part(BO))
            assert.are.same({}, client.errors)
        end)
    end)

    it("gives a part of who is not here to who does it best", function()
        plan()
        Addon:SetOverride(BO, Addon.memberByName["Wyn Far"], "wisdom")
        Addon:SaveSetup("Raid")
        client:group({ paladin("Cy", "Moe"), paladin("Dee", "Low"), warrior() })
        client:receive(CY, "SELF 60n010nnnnnn@nnnnnnnnn"):receive("Dee Low", "SELF " .. ALL_THREE)
        Addon:LoadSetup("Raid")
        assert.are.same({ "kings", "wisdom" }, part(ME))
        assert.are.same({ "might", "wisdom" }, part("Dee Low"))
        assert.are.same({}, part(CY))
        assert.is_true(client:printedContains("No part in it: Cy Moe"))
        assert.is_true(client:printedContains("Dee Low can't give: Devotion Aura"))
    end)

    it("says what nobody is there for, but not what gives nothing here", function()
        plan()
        Addon.plan:Paladin("Eve None")
        Addon:SaveSetup("Raid")
        client:group({ warrior() })
        Addon:LoadSetup("Raid")
        assert.is_true(client:printedContains("Nobody for the part of Bo Lee: Might to Warrior; Devotion Aura"))
        assert.is_false(client:printedContains("Eve None"))
        client.printed = {}
        client:group({})
        Addon.db.global.setups.Raid[BO].aura = nil
        Addon:LoadSetup("Raid")
        assert.is_false(client:printedContains("Bo Lee"))
    end)

    it("changes only who you may change, and only to what they know", function()
        plan()
        Addon:SaveSetup("Raid")
        client:slash("clear")
        client.units.player.leader = false
        client:receive(BO, "SELF 60n010nnnnnn@nnnnnnnnn")
        Addon:LoadSetup("Raid")
        assert.are.same({ "kings", "wisdom" }, part(ME))
        assert.are.same({}, part(BO))
        assert.is_false(client:printedContains("Bo Lee"), "their part is theirs")
        client.units.player.leader = true
        Addon:LoadSetup("Raid")
        assert.is_nil(part(BO)[1])
        assert.is_true(client:printedContains("Bo Lee can't give: Might to Warrior"))
    end)

    it("is nothing without a paladin to save or to change", function()
        start({ class = "MAGE" })
        Addon:SaveSetup("Raid")
        assert.are.same({}, Addon:SetupNames())
        assert.is_true(client:printedContains("No paladins in the group"))
        Addon.db.global.setups.Raid = { [BO] = { assign = {}, overrides = {} } }
        Addon:LoadSetup("Raid")
        assert.is_true(client:printedContains("no paladin here you may change"))
    end)

    it("is found however its name is typed, also by the slash command", function()
        plan()
        client:slash("save  Molten Core ")
        assert.are.same({ "Molten Core" }, Addon:SetupNames())
        client:slash("clear"):slash("LOAD molten core")
        assert.are.equal("might", part(BO)[1])
        client:slash("save MOLTEN core")
        assert.are.same({ "MOLTEN core" }, Addon:SetupNames())
        client:slash("load Onyxia")
        assert.is_true(client:printedContains("There is no setup named Onyxia"))
        client.printed = {}
        client:slash("load")
        assert.is_true(client:printedContains("load <name>"))
        client.printed = {}
        client:slash("save ||")
        assert.is_true(client:printedContains("save <name>"))
        assert.are.equal(1, #Addon:SetupNames())
    end)

    it("is saved over from the window however long its name", function()
        local long = ("Molten Core "):rep(5) .. "x"
        client:slash("save " .. long)
        openMenu()
        client:pick("Save as...")
        assert.is_true(client.popup.info.maxLetters >= #long)
    end)

    describe("as text", function()
        local function copy(name)
            openMenu()
            client:pick("Copy as text", name)
            return client.popup.box.text
        end
        local function paste(text)
            openMenu()
            client:pick("Paste a text...")
            assert.are.equal("", client.popup.box.text)
            client:answer(text)
        end

        it("goes to another account and back whole, through the window's button", function()
            plan()
            Addon:SaveSetup("Raid; 100%, a=b")
            local saved = CopyTable(Addon.db.global.setups["Raid; 100%, a=b"])
            local text = copy("Raid; 100%, a=b")
            assert.are.equal(0, client.popup.info.maxLetters, "however long")
            assert.is_nil(text:find("|", 1, true))
            client:answer(nil, true)
            assert.are.equal(1, #Addon:SetupNames(), "copying saves nothing")
            start()
            paste("  " .. text .. "\n")
            assert.is_true(client:printedContains("Setup saved: Raid; 100%, a=b"))
            assert.are.same(saved, Addon.db.global.setups["Raid; 100%, a=b"])
            assert.are.same({}, client.errors)
        end)

        it("never takes the place of one that is there", function()
            plan()
            Addon:SaveSetup("Raid")
            local text = copy("Raid")
            paste(text)
            paste(text)
            assert.are.same({ "Raid", "Raid (2)", "Raid (3)" }, Addon:SetupNames())
        end)

        it("is refused when it is something else, or not all of it", function()
            plan()
            Addon:SaveSetup("Raid")
            local text = copy("Raid")
            local wrong = { "", "hello", text:sub(1, -6), text:sub(5), "SETUP1;Raid;end;", "SETUP1; ;Bo;;;;end;" }
            for _, one in ipairs(wrong) do
                client.printed = {}
                paste(one)
                assert.is_true(client:printedContains("not a whole setup"), one)
            end
            assert.are.equal(1, #Addon:SetupNames())
        end)

        it("leaves out what this client doesn't know", function()
            paste("SETUP1;Odd;Bo Lee;moonkin;WARRIOR=might,MONK=kings,ROGUE=luck,MAGE;Wyn Far=wisdom,Ann=luck;end;")
            assert.are.same(
                { ["Bo Lee"] = { assign = { WARRIOR = "might" }, overrides = { ["Wyn Far"] = "wisdom" } } },
                Addon.db.global.setups.Odd
            )
        end)
    end)

    describe("undone", function()
        local before
        before_each(function()
            plan()
            before = { part(ME), part(BO) }
        end)

        it("puts back what Auto-assign took, and again what it gave", function()
            assert.are.same({ "Setups", "Save as...", "Paste a text..." }, openMenu(), "nothing to undo")
            client:run(Addon.window.buttons.auto, "OnClick")
            local after = { part(ME), part(BO) }
            assert.are_not.same(before, after)
            client:run(Addon.window.buttons.auto, "OnClick")
            assert.are.equal("Undo: Auto-assign", openMenu()[2], "a second time changed nothing")
            client:advance(2)
            client.sent = {}
            client:pick("Undo: Auto-assign")
            client:advance(2)
            assert.are.same(before, { part(ME), part(BO) })
            assert.is_true(#client.sent > 0, "the group hears it")
            openMenu()
            client:pick("Redo: Auto-assign")
            assert.are.same(after, { part(ME), part(BO) })
            assert.are.equal("Undo: Auto-assign", openMenu()[2])
            assert.are.same({}, client.errors)
        end)

        it("does the same for Clear and a loaded setup, also by the slash command", function()
            client:slash("undo")
            assert.is_true(client:printedContains("Nothing to undo"))
            client:slash("save Raid"):slash("clear"):slash("undo")
            assert.are.same(before, { part(ME), part(BO) })
            assert.is_true(client:printedContains("Undone: Clear"))
            client:slash("clear"):slash("load Raid")
            assert.are.equal("Undo: Raid", openMenu()[2])
            client:slash("undo")
            assert.are.same({ {}, {} }, { part(ME), part(BO) })
            client:slash("undo")
            assert.is_true(client:printedContains("Done again: Raid"))
            assert.are.same(before, { part(ME), part(BO) })
        end)

        it("leaves who you may not change, and who came since", function()
            client:slash("clear")
            client.units.player.leader = false
            client:slash("undo")
            assert.are.same({ before[1], {} }, { part(ME), part(BO) })
            client.units.player.leader = true
            client:slash("undo")
            client:group({ paladin("Cy", "Moe"), warrior() })
            client:receive(CY, "SELF " .. ALL_THREE)
            Addon:SetBlessing(CY, "WARRIOR", "wisdom")
            client:slash("undo")
            assert.are.same({ "wisdom" }, part(CY))
            assert.are.same({}, client.errors)
        end)

        it("is over in another group", function()
            client:slash("clear")
            client:group({})
            assert.are.same({ "Setups", "Save as...", "Paste a text..." }, openMenu())
        end)

        it("gives the only paladin their own choices back too", function()
            client:group({ warrior() })
            Addon:SetBlessing(ME, "WARRIOR", "wisdom")
            Addon:AutoAssignAll()
            assert.are_not.equal("wisdom", part(ME)[1])
            client:slash("undo")
            client:group({ warrior(), { name = "Xan", surname = "Far", class = "WARRIOR" } })
            assert.are.equal("wisdom", part(ME)[1])
            assert.are.equal("wisdom", Addon.db.char.picks.assign.WARRIOR)
        end)
    end)

    for name, era in pairs({ Forever = false, Era = true }) do
        it("is saved, renamed and deleted from the window's button: " .. name, function()
            start({ era = era })
            assert.are.same({ "Setups", "Save as...", "Paste a text..." }, openMenu())
            client:pick("Save as...")
            assert.are.equal("", client.popup.box.text)
            client:answer("")
            assert.are.same({}, Addon:SetupNames())
            openMenu()
            client:pick("Save as...")
            client:answer("Raid")
            assert.is_false(client.popup.shown)
            assert.are.same(
                { "Setups", "Raid", "Save as...", "Paste a text...", "Copy as text", "Rename", "Delete" },
                openMenu()
            )
            client:pick("Save as...")
            assert.are.equal("Raid", client.popup.box.text, "the last one used, to save over")
            client:answer("Boss", true)
            assert.are.same({ "Boss", "Raid" }, Addon:SetupNames())
            openMenu()
            client:pick("Rename", "Raid")
            assert.are.equal("Raid", client.popup.box.text)
            client:answer("boss")
            assert.is_true(client:printedContains("There is a setup named Boss already"))
            openMenu()
            client:pick("Rename", "Raid")
            client:answer("RAID")
            assert.are.same({ "Boss", "RAID" }, Addon:SetupNames())
            openMenu()
            client:pick("Delete", "Boss")
            assert.are.equal("Delete the setup Boss?", client.popup.said)
            assert.are.equal(2, #Addon:SetupNames())
            client:answer(nil, true)
            assert.are.same({ "RAID" }, Addon:SetupNames())
            openMenu()
            client:pick("RAID")
            assert.is_true(client:printedContains("Setup loaded: RAID"))
            client.popup.info = StaticPopupDialogs.LIGHTSWORN_SAVE_SETUP
            client.popup.shown = true
            client.popup.info.EditBoxOnEscapePressed(client.popup.box)
            assert.is_false(client.popup.shown)
            assert.are.same({}, client.errors)
        end)
    end
end)
