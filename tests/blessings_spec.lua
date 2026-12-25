-- The blessings as a module (Modules/Blessings): off, nothing of them is left, in the group's chat neither, and
-- the other modules go on.

describe("the blessings", function()
    local client, addon

    ---@param opts table? NewClient's
    local function start(opts)
        client = NewClient(opts):login()
        addon = client.Addon
    end
    local function switch(on)
        addon:SetModuleOn("Blessings", on)
        client:advance(1)
    end
    local function options()
        return LibStub("AceConfigRegistry-3.0"):GetOptionsTable("Lightsworn", "dialog", "test-1").args
    end
    local function raid()
        client:group({ { name = "Anna", class = "PALADIN" }, { name = "Bob", class = "WARRIOR" } }, true)
        client:advance(3)
    end

    after_each(function()
        assert.are.same({}, client.errors)
    end)

    it("are on at first, and first in the list of modules", function()
        start()
        assert.is_true(addon:Blesses())
        assert.are.equal("Blessings", addon.orderedModules[1]:GetName())
    end)

    it("take the bar and what the key casts along when they go off, and bring them back", function()
        start({ known = { 19740 } })
        raid()
        addon:SetBlessing(addon.player, "WARRIOR", "might")
        client:slash("bar always"):advance(1)
        assert.is_true(addon.bar.frame:IsShown())
        assert.is_truthy(addon.bar.bless:GetAttribute("spell"))
        switch(false)
        assert.is_false(addon.bar.frame:IsShown())
        assert.is_nil(addon.bar.bless:GetAttribute("spell"))
        switch(true)
        assert.is_true(addon.bar.frame:IsShown())
        assert.is_truthy(addon.bar.bless:GetAttribute("spell"))
    end)

    it("say nothing to the group and hear nothing while off, and ask again once on", function()
        start({ known = { 19740 } })
        switch(false)
        client:takeSent()
        raid()
        client:receive("Anna", "REQ"):advance(3)
        client.said = {}
        client:fire("CHAT_MSG_WHISPER", "!bless", "Anna"):advance(1)
        assert.are.same({}, client.said)
        assert.are.same({}, client:takeSent())
        switch(true)
        assert.is_truthy(table.concat(client:takeSent(), " "):find("REQ", 1, true))
    end)

    it("give no toasts while off, and what whispers by itself is silent", function()
        start({ known = { 19740, 465 } })
        local engine = LibStub("LibCheers-1.0").engine
        client:slash("bar always"):advance(1)
        addon:SetAura(addon.player, "devotion")
        client:advance(1)
        assert.is_true(engine.current ~= nil and not engine.fadeStart)
        addon.db.profile.autoWhisper = true
        addon:DelayWhisper()
        assert.is_number(addon.WhisperIn())
        switch(false)
        assert.is_true(engine.current == nil or engine.fadeStart ~= nil)
        assert.is_nil(addon.WhisperIn())
        addon:DelayWhisper()
        assert.is_nil(addon.WhisperIn())
    end)

    it("leave the window to the group check, and without that it opens the options", function()
        start({ known = { 19740 } })
        raid()
        client:slash(""):advance(1)
        local window = addon.window
        assert.is_true(window.headers[1].frame:IsShown() and window.rows[1].frame:IsShown())
        switch(false)
        assert.is_true(window.frame:IsShown())
        assert.is_true(window.others[1].frame:IsShown())
        assert.is_false(window.buttons.auto:IsShown() or window.buttons.setups:IsShown() or window.empty:IsShown())
        assert.is_true(window.buttons.options:IsShown())
        for _, list in ipairs({ window.rows, window.chips, window.headers }) do
            for _, part in ipairs(list) do
                assert.is_false(part.frame:IsShown())
            end
        end
        switch(true)
        assert.is_true(window.buttons.auto:IsShown() and window.rows[1].frame:IsShown())
        client:slash("")
        assert.is_false(window.frame:IsShown())
        switch(false)
        addon:SetModuleOn("GroupCheck", false)
        client:slash("")
        assert.is_false(window.frame:IsShown())
        assert.is_truthy(LibStub("AceConfigDialog-3.0").OpenFrames.Lightsworn)
    end)

    it("say they are off when a command or the tour is about them", function()
        start()
        switch(false)
        for _, command in ipairs({ "auto", "missing", "bar always", "load Raid", "tutorial" }) do
            client.printed = {}
            client:slash(command)
            assert.is_true(client:printedContains("The blessings are switched off"), command)
        end
        assert.are_not.equal("always", addon.db.profile.bar)
    end)

    it("take their options along, and say so where another module needs them", function()
        start()
        local args = options()
        local general = args.general.args
        assert.is_false(args.bar.hidden() or args.auto.hidden() or general.freeMode.hidden())
        assert.are.equal(addon:GetModule("CastKey").description, args.modules.args.CastKey.args.about.name())
        switch(false)
        args = options()
        general = args.general.args
        assert.is_true(args.bar.hidden() and args.auto.hidden() and general.freeMode.hidden())
        assert.is_true(general.single.hidden() and general.tellDelay.hidden() and args.remind.args.remindBless.hidden())
        assert.is_truthy(args.modules.args.CastKey.args.about.name():find("Blessings", 1, true))
        assert.are.equal("|cff808080" .. addon:GetModule("CastKey").title .. "|r", args.modules.args.CastKey.name())
    end)

    it("leave the text of the minimap button alone while off", function()
        start({ known = { 19740 } })
        raid()
        addon:SetBlessing(addon.player, "WARRIOR", "might")
        client:advance(1)
        local broker = LibStub("LibDataBroker-1.1"):GetDataObjectByName("Lightsworn")
        assert.are_not.equal("Lightsworn", broker.text)
        switch(false)
        assert.are.equal("Lightsworn", broker.text)
    end)

    it("don't ask which paladin addon to keep while off, only once they go on", function()
        start({ addons = { PPForever = "PP Forever" } })
        client:choose(3)
        client:logout()
        client = NewClient({ saved = Saved(), addons = { PPForever = "PP Forever" } })
        client:login()
        addon = client.Addon
        switch(false)
        addon.db.char.beside = {}
        client:logout()
        client = NewClient({ saved = Saved(), addons = { PPForever = "PP Forever" } }):login()
        addon = client.Addon
        assert.is_false(client.popup ~= nil and client.popup.shown == true)
        switch(true)
        assert.is_true(client.popup.shown)
    end)
end)
