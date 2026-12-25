-- The options (Core/Options.lua), the slash command (Core/Commands.lua) and the minimap button
-- (Core/Broker.lua).

---The options table as AceConfig gets it.
local function options()
    return LibStub("AceConfigRegistry-3.0"):GetOptionsTable("Lightsworn", "dialog", "test-1")
end

---The option at a path, and AceConfig's info for it.
local function at(path)
    local root = options()
    local node, info = root, { options = root }
    for i, key in ipairs(path) do
        node = assert(node.args[key], "no option " .. key)
        info[i] = key
    end
    return node, info
end
local function set(path, value)
    local node, info = at(path)
    node.set(info, value)
end
local function get(path)
    local node, info = at(path)
    return node.get(info)
end

describe("the options", function()
    it("say what food the levels below your own come down to, unless flasks and food never show", function()
        local client = NewClient():login()
        local path = { "modules", "GroupCheck", "foodBehind" }
        local option = at(path)
        assert.are.equal(25, get(path))
        assert.truthy(option.desc():find("at your level, 60, that is food of level 35 and up", 1, true))
        set(path, 60)
        assert.truthy(option.desc():find("food of level 1 and up", 1, true))
        local onBar = at({ "modules", "GroupCheck", "barSupplies" })
        assert.is_false(option.disabled() or onBar.disabled())
        client.Addon:GetModule("GroupCheck").db.profile.supplies = "never"
        assert.is_true(option.disabled() and onBar.disabled())
        assert.is_false(at({ "modules", "GroupCheck", "repairBelow" }).disabled())
        assert.is_false(onBar.hidden())
        NewClient({ class = "MAGE" }):login()
        assert.is_true(at({ "modules", "GroupCheck", "barSupplies" }).hidden())
    end)

    it("are pages in the game's settings", function()
        local client = NewClient():login()
        local names = { "Lightsworn", "Bar", "Reminders", "Auto-assign", "Modules" }
        names[#names + 1] = "Profiles"
        for index, name in ipairs(names) do
            assert.are.equal(name, client.pageNames[index])
        end
        assert.are.equal(#names + 1, #client.pageNames)
        assert.are.same({}, client.errors)
    end)

    it("leave out what only a paladin needs for who is none", function()
        local ours = {
            { "bar" },
            { "general", "freeMode" },
            { "general", "answer" },
            { "remind", "remindAura" },
            { "remind", "remindFury" },
            { "remind", "remindBless" },
        }
        NewClient():login()
        for _, path in ipairs(ours) do
            assert.is_false(at(path).hidden(), path[#path])
        end
        local client = NewClient({ class = "MAGE" }):login()
        assert.are.equal("Reminders", client.pageNames[2])
        for _, path in ipairs(ours) do
            assert.is_true(at(path).hidden(), path[#path])
        end
        assert.is_nil(at({ "remind", "remindTanks" }).hidden)
        assert.are.same({}, client.errors)
    end)

    it("ask how solid the bar is only when it is translucent", function()
        NewClient():login()
        local node = at({ "bar", "lookBox", "barAlpha" })
        assert.is_true(node.disabled())
        set({ "bar", "lookBox", "barStyle" }, "translucent")
        assert.is_false(node.disabled())
    end)

    it("list the modules at the left of one tab, wide enough for their names", function()
        NewClient():login()
        assert.are.equal("tab", options().childGroups)
        assert.are.equal("tree", options().args.modules.childGroups)
        local status = LibStub("AceConfigDialog-3.0"):GetStatusTable("Lightsworn", { "modules" })
        assert.are.equal(170, status.groups.treewidth)
    end)

    it("ask where and for whom only once a key is borrowed", function()
        NewClient():login()
        local town, social = at({ "modules", "CastKey", "borrowInTown" }), at({ "modules", "CastKey", "borrowSocial" })
        assert.is_true(town.disabled() and social.disabled())
        set({ "modules", "CastKey", "borrow" }, "wheel")
        assert.is_false(town.disabled() or social.disabled())
        set({ "modules", "PassersBy", "enabled" }, false)
        assert.is_true(social.disabled(), "nobody to cast it on")
    end)

    it("set the key that casts what is needed most", function()
        local client = NewClient():login()
        local path, command = { "bar", "castBox", "key" }, "CLICK LightswornBless:LeftButton"
        local node, info = at(path)
        assert.is_nil(get(path))
        assert.is_false(node.confirm(info, "F"), "free")
        set(path, "F")
        assert.are.equal("F", get(path))
        assert.are.same({ [command] = "F" }, client.bindings)
        assert.are.equal(2, client.savedBindings)
        assert.is_false(node.confirm(info, "F"), "its own already")
        set(path, "SHIFT-G")
        assert.are.same({ [command] = "SHIFT-G" }, client.bindings, "one key at a time")
        client.bindings.JUMP = "SPACE"
        assert.is_truthy(node.confirm(info, "SPACE"):find("JUMP (name)", 1, true), "asks first")
        assert.is_false(node.confirm(info, ""))
        set(path, "")
        assert.are.same({ JUMP = "SPACE" }, client.bindings)
        client:combat(true)
        assert.is_true(node.disabled())
        set(path, "F")
        assert.is_nil(get(path), "the game allows no change in combat")
        assert.are.same({}, client.errors)
    end)

    it("switch ElvUI's look off, the toasts' too, and ask before the reload that takes", function()
        local client = NewClient():login()
        assert.is_true(at({ "general", "elvui" }).hidden())
        client = NewClient({ elvui = true }):login()
        local path, toast = { "general", "elvui" }, client.Addon.db.profile.toast
        assert.is_false(at(path).hidden())
        assert.is_true(at(path).confirm)
        assert.is_true(get(path))
        set(path, false)
        assert.is_false(get(path))
        assert.are.equal("card", toast.skin)
        assert.are.equal(1, client.reloads)
        set(path, true)
        assert.is_nil(toast.skin)
        toast.skin = "elvuisplash"
        set(path, false)
        assert.are.equal("card", toast.skin)
        toast.skin = "raidwarning"
        set(path, true)
        set(path, false)
        assert.are.equal("raidwarning", toast.skin, "your choice, and not ElvUI's look")
        assert.are.same({}, client.errors)
    end)

    it("switch EllesmereUI's look off the same way, greyed while ElvUI's goes first", function()
        local client = NewClient():login()
        local path = { "general", "ellesmere" }
        assert.is_true(at(path).hidden())
        client = NewClient({ ellesmere = true }):login()
        local toast = client.Addon.db.profile.toast
        assert.is_false(at(path).hidden())
        assert.is_false(at(path).disabled())
        assert.is_true(at(path).confirm)
        assert.is_true(get(path))
        toast.skin = "ellesmeresplash"
        set(path, false)
        assert.is_false(get(path))
        assert.are.equal("card", toast.skin)
        assert.are.equal(1, client.reloads)
        set(path, true)
        assert.is_nil(toast.skin)
        client = NewClient({ ellesmere = true, elvui = true }):login()
        assert.is_true(at(path).disabled())
        assert.are.same({}, client.errors)
    end)

    it("bend what Auto-assign gives, at once for the only paladin", function()
        local client = NewClient({ known = { 19740, 19742, 20217, 465, 7294 } }):login()
        local me = client.Addon.me
        client:group({ { name = "Wyn", surname = "Far", class = "WARRIOR" } })
        local warrior = { "auto", "firstBox", "WARRIOR" }
        assert.are.equal("auto", get(warrior))
        assert.are.equal("Automatic (Kings)", at(warrior).values.auto)
        set(warrior, "might")
        assert.are.equal("might", get(warrior))
        assert.are.equal("might", me.assign.WARRIOR)
        set(warrior, "auto")
        assert.are.equal("kings", me.assign.WARRIOR)

        local single, singleInfo = at({ "general", "single" })
        assert.is_true(single.get(singleInfo))
        single.set(singleInfo, false)
        assert.is_false(single.get(singleInfo))
        assert.is_false(client.Addon.AutoAssign.wishes.single)
        local never, info = at({ "auto", "never" })
        assert.is_false(never.get(info, "kings"))
        never.set(info, "kings", true)
        assert.is_true(never.get(info, "kings"))
        assert.are.equal("might", me.assign.WARRIOR)
        assert.are.equal("Automatic (Might)", at(warrior).values.auto)
        never.set(info, "kings", false)

        assert.are.equal("devotion", me.aura)
        client.Addon:SetBlessing(me.name, "WARRIOR", "wisdom")
        client.Addon:SetAura(me.name, "devotion")
        set(warrior, "might")
        assert.are.equal("might", me.assign.WARRIOR, "the option is the later choice")
        set(warrior, "auto")
        set({ "auto", "aura" }, "retribution")
        assert.are.equal("retribution", get({ "auto", "aura" }))
        assert.are.equal("retribution", me.aura)
        set({ "auto", "aura" }, "auto")
        assert.are.equal("auto", get({ "auto", "aura" }))
        client.Addon.db:ResetProfile()
        assert.are.equal("kings", me.assign.WARRIOR)
        assert.are.same({}, client.errors)
    end)

    it("say what a class never gets, a dropdown each", function()
        local client = NewClient():login()
        client:group({ { name = "Wyn", surname = "Far", class = "WARRIOR" } })
        local me, wishes = client.Addon.me, client.Addon.db.profile.wishes
        local option, info = at({ "auto", "skipBox", "WARRIOR" })
        assert.are.equal("Warrior", option.name)
        assert.is_false(option.get(info, "kings"))
        assert.are.equal("kings", me.assign.WARRIOR)
        option.set(info, "kings", true)
        assert.is_true(option.get(info, "kings"))
        assert.are.equal("might", me.assign.WARRIOR)
        assert.are.equal("Automatic (Might)", at({ "auto", "firstBox", "WARRIOR" }).values.auto)
        option.set(info, "kings", false)
        assert.are.same({}, wishes.skip, "nothing left behind")
        assert.are.equal("kings", me.assign.WARRIOR)
        assert.are.same({}, client.errors)
    end)

    it("list what single players always get, and forget the one you pick", function()
        local client = NewClient():login()
        local option = at({ "auto", "wished" })
        assert.is_true(option.hidden())
        client.Addon:SetWish("Wyn Far", "wisdom")
        client.Addon:SetWish("Al Bee", "kings")
        assert.is_false(option.hidden())
        assert.are.same({ ["Wyn Far"] = "Wyn Far: Wisdom", ["Al Bee"] = "Al Bee: Kings" }, option.values())
        set({ "auto", "wished" }, "Wyn Far")
        assert.are.same({ ["Al Bee"] = "kings" }, client.Addon.db.profile.wishes.players)
        assert.is_nil(get({ "auto", "wished" }))
        assert.are.same({}, client.errors)
    end)

    it("list only the classes and blessings the client has", function()
        NewClient():login()
        assert.is_nil(at({ "auto", "firstBox", "WARRIOR" }).values.salvation)
        assert.is_nil(options().args.auto.args.firstBox.args.PET)
        NewClient({ era = true }):login()
        assert.are.equal("Salvation", at({ "auto", "firstBox", "WARRIOR" }).values.salvation)
        assert.are.equal("Pets", at({ "auto", "firstBox", "PET" }).name)
    end)

    it("the bar follows its settings", function()
        local client = NewClient():login()
        assert.are.equal("group", get({ "bar", "showBox", "bar" }))
        set({ "bar", "showBox", "bar" }, "always")
        assert.is_true(client.Addon.bar.frame.shown)
        assert.are.equal(1, get({ "bar", "lookBox", "barScale" }))
        set({ "bar", "lookBox", "barScale" }, 1.5)
        assert.are.equal(1.5, client.Addon.bar.frame.scale)
        assert.are.equal(1.5, get({ "bar", "lookBox", "barScale" }))
        assert.are.equal(2, get({ "bar", "castBox", "greaterFrom" }))
        assert.are.equal("tank", get({ "bar", "castBox", "furyMode" }))
        set({ "bar", "showBox", "barLocked" }, true)
        assert.is_true(client.Addon.db.profile.barLocked)
    end)

    it("the buttons' height is asked only without the size ratio", function()
        NewClient():login()
        local args = LibStub("AceConfigRegistry-3.0"):GetOptionsTable("Lightsworn", "dialog", "test-1").args
        local bar = args.bar.args.lookBox.args
        assert.is_true(get({ "bar", "lookBox", "barKeepRatio" }))
        assert.are.equal("Button size", bar.barSize.name())
        assert.is_true(bar.barHeight.hidden())
        set({ "bar", "lookBox", "barKeepRatio" }, false)
        assert.are.equal("Button width", bar.barSize.name())
        assert.is_false(bar.barHeight.hidden())
    end)

    it("the crowd that leaves out everyone near, only for everyone near", function()
        NewClient():login()
        local cast = options().args.modules.args.PassersBy.args
        assert.is_true(cast.crowd.disabled())
        set({ "modules", "PassersBy", "social" }, "nearby")
        assert.is_false(cast.crowd.disabled())
        assert.are.equal(20, cast.crowd.get({ "crowd" }))
    end)

    it("the hint's colour as ElvUI's health: by class, or else one you pick, only with the hint on", function()
        local client = NewClient():login()
        local cast = options().args.modules.args.CastKey.args
        assert.is_true(cast.hintClass.disabled())
        set({ "modules", "CastKey", "barHint" }, true)
        assert.is_false(cast.hintClass.disabled())
        assert.is_false(cast.hintOwnClass.disabled())
        assert.are.same({ 1, 0.82, 0 }, { cast.hintColor.get() })
        cast.hintColor.set({}, 0.2, 0.4, 0.6)
        assert.are.same({ r = 0.2, g = 0.4, b = 0.6 }, client.Addon:GetModule("CastKey").db.profile.hintColor)
        set({ "modules", "CastKey", "hintClass" }, false)
        assert.is_true(cast.hintOwnClass.disabled())
    end)

    it("a word on ElvUI's movers when ElvUI moves the bar", function()
        NewClient():login()
        local show = options().args.bar.args.showBox.args
        assert.is_true(show.barMover.hidden())
        assert.are.equal("Lock the bar's place", show.barLocked.name())
        assert.matches("square", show.barLocked.desc())
        local client = NewClient({ elvui = true }):login()
        show = options().args.bar.args.showBox.args
        assert.is_false(show.barMover.hidden())
        assert.are.equal("Hide the paperclip", show.barLocked.name())
        assert.matches("/moveui", show.barLocked.desc())
        show.barMover.func()
        assert.are.same({ client.Addon.Global("BarMover") }, client.elvMoveModes, "a button for it too")
        assert.are.equal("To the left", show.barGrowSide.values.left)
    end)

    it("free assign is told to the group", function()
        local client = NewClient():login():group({ { name = "Bo", surname = "Lee", class = "PALADIN" } })
        client:takeSent()
        set({ "general", "freeMode" }, "never")
        assert.are.same({ "FREEASSIGN NO | SYMCOUNT 10 | COOLDOWNS:n:n:n:n" }, client:takeSent())
        set({ "general", "windowBox", "windowScale" }, 1.2)
        assert.are.equal(1.2, client.Addon.window.frame.scale)
        assert.are.same({}, client:takeSent())
        client.Addon.db:ResetProfile()
        assert.are.same({ "FREEASSIGN YES | SYMCOUNT 10 | COOLDOWNS:n:n:n:n" }, client:takeSent())
        assert.are.equal(1, client.Addon.window.frame.scale)
    end)

    it("open in a window of their own, and close with the same command", function()
        local client = NewClient():login():slash("options")
        local dialog = LibStub("AceConfigDialog-3.0")
        local frame = dialog.OpenFrames.Lightsworn.frame
        assert.are.same({ 460, 340 }, frame.resizeBounds)
        -- AceConfigDialog lets the window go on the next frame drawn.
        client:slash("options"):nextFrame()
        assert.is_true(dialog.OpenFrames.Lightsworn == nil)
        assert.are.same({ 400, 200 }, frame.resizeBounds)
        client:slash("options"):slash("options"):nextFrame()
        assert.are.equal(1, #frame.hooks.OnHide, "hooked once")
    end)
end)

describe("the slash command", function()
    it("assigns and clears", function()
        local client = NewClient():login():slash("auto")
        assert.are.equal("wisdom", client.Addon.me.assign.PALADIN)
        client:slash("clear")
        assert.are.same({}, client.Addon.me.assign)
    end)

    it("helps with anything it doesn't know", function()
        local client = NewClient():login():slash("bar sideways")
        assert.is_true(client:printedContains("/lightsworn bar always||group||never"))
        wipe(client.printed)
        client:slash("what")
        assert.are.equal(13, #client.printed)
    end)
end)

describe("the minimap button", function()
    it("opens the window, or the options on a right-click", function()
        local client = NewClient():login()
        local button = client.minimap.object
        button.OnClick(nil, "LeftButton")
        assert.is_true(client.Addon.window.frame.shown)
        button.OnClick(nil, "RightButton")
        assert.is_table(LibStub("AceConfigDialog-3.0").OpenFrames.Lightsworn)
        GameTooltip:SetOwner(UIParent)
        button.OnTooltipShow(GameTooltip)
        assert.are.equal("Lightsworn", client.tooltipLines[1][1])
    end)

    describe("as a text for ElvUI's datatexts and the like", function()
        local client, Addon, button
        before_each(function()
            client = NewClient():login()
            Addon, button = client.Addon, client.minimap.object
        end)
        local function lines()
            GameTooltip:SetOwner(UIParent)
            button.OnTooltipShow(GameTooltip)
            return client.tooltipLines
        end

        it("says how many blessings are missing", function()
            assert.are.equal("data source", button.type)
            Addon:ClearAll()
            client:advance(1)
            assert.are.equal("Lightsworn", button.text, "nobody gives anything")
            client:group({ { name = "Wyn", class = "WARRIOR" }, { name = "Ann", class = "WARRIOR" } })
            Addon:ClearAll()
            Addon:SetBlessing(Addon.player, "WARRIOR", "kings")
            client:advance(1)
            assert.are.equal("|cffff5040" .. "2 missing|r", button.text)
            client:buff("party1", 20217, 300):advance(1)
            assert.are.equal("|cffff5040" .. "1 missing|r", button.text)
            client:buff("party2", 20217, 300):advance(1)
            assert.are.equal("|cff40d050" .. "All blessed|r", button.text)
            assert.are.same({}, client.errors)
        end)

        it("names in its tooltip what is missing, and who gives it", function()
            client:group({ { name = "Wyn", class = "WARRIOR" }, { name = "Ann", class = "WARRIOR" } })
            Addon:ClearAll()
            Addon:SetBlessing(Addon.player, "WARRIOR", "kings")
            client:buff("party1", 20217, 300):advance(1)
            local shown = lines()
            assert.are.equal("Kings: Warrior", shown[2][1])
            assert.are.equal("Aldo  1/2", shown[2][2])
            assert.are.equal(3, #shown, "with the hint under it")
            client:buff("party2", 20217, 300):advance(1)
            assert.are.equal(2, #lines())
        end)

        it("counts a player's own blessing, and leaves out who is dead or offline", function()
            client:group({ { name = "Wyn", class = "WARRIOR" }, { name = "Ann", class = "WARRIOR" } })
            Addon:ClearAll()
            Addon:SetOverride(Addon.player, Addon.memberByName.Wyn, "might")
            client:advance(1)
            assert.are.equal("Aldo  0/1", lines()[2][2])
            client.units.party1.dead = true
            client:advance(6)
            assert.are.equal("Lightsworn", button.text)
        end)
    end)

    it("hides when it is switched off", function()
        local client = NewClient():login()
        assert.is_true(get({ "general", "windowBox", "minimap" }))
        assert.is_false(client.minimap.hidden)
        set({ "general", "windowBox", "minimap" }, false)
        assert.is_true(client.minimap.hidden)
    end)
end)
