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
    it("are pages in the game's settings", function()
        local client = NewClient():login()
        assert.are.equal("Lightsworn", client.pageNames[1])
        assert.are.equal("Auto-assign", client.pageNames[2])
        assert.are.equal("Profiles", client.pageNames[3])
        assert.are.equal(4, #client.pageNames)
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
        assert.are.equal("group", get({ "general", "barBox", "bar" }))
        set({ "general", "barBox", "bar" }, "always")
        assert.is_true(client.Addon.bar.frame.shown)
        assert.are.equal(1, get({ "general", "barBox", "barScale" }))
        set({ "general", "barBox", "barScale" }, 1.5)
        assert.are.equal(1.5, client.Addon.bar.frame.scale)
        assert.are.equal(1.5, get({ "general", "barBox", "barScale" }))
        assert.are.equal(2, get({ "general", "barBox", "greaterFrom" }))
        assert.are.equal("tank", get({ "general", "barBox", "furyMode" }))
        set({ "general", "barBox", "barLocked" }, true)
        assert.is_true(client.Addon.db.profile.barLocked)
    end)

    it("the buttons' height is asked only without the size ratio", function()
        NewClient():login()
        local args = LibStub("AceConfigRegistry-3.0"):GetOptionsTable("Lightsworn", "dialog", "test-1").args
        local bar = args.general.args.barBox.args
        assert.is_true(get({ "general", "barBox", "barKeepRatio" }))
        assert.are.equal("Button size", bar.barSize.name())
        assert.is_true(bar.barHeight.hidden())
        set({ "general", "barBox", "barKeepRatio" }, false)
        assert.are.equal("Button width", bar.barSize.name())
        assert.is_false(bar.barHeight.hidden())
    end)

    it("free assign is told to the group", function()
        local client = NewClient():login():group({ { name = "Bo", surname = "Lee", class = "PALADIN" } })
        client:takeSent()
        set({ "general", "freeAssign" }, true)
        assert.are.same({ "FREEASSIGN YES | SYMCOUNT 10 | COOLDOWNS:n:n:n:n" }, client:takeSent())
        set({ "general", "windowBox", "windowScale" }, 1.2)
        assert.are.equal(1.2, client.Addon.window.frame.scale)
        assert.are.same({}, client:takeSent())
        client.Addon.db:ResetProfile()
        assert.are.same({ "FREEASSIGN NO | SYMCOUNT 10 | COOLDOWNS:n:n:n:n" }, client:takeSent())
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
        assert.are.equal(7, #client.printed)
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

    it("hides when it is switched off", function()
        local client = NewClient():login()
        assert.is_true(get({ "general", "windowBox", "minimap" }))
        assert.is_false(client.minimap.hidden)
        set({ "general", "windowBox", "minimap" }, false)
        assert.is_true(client.minimap.hidden)
    end)
end)
