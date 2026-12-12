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
        assert.are.equal("Profiles", client.pageNames[2])
        assert.are.equal(3, #client.pageNames)
        assert.are.same({}, client.errors)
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
        assert.are.equal(5, #client.printed)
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
