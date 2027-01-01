-- The tour that points at what to click and the guide to read (UI/Tutorial.lua, UI/Guide.lua), through
-- the real LibShowMe.

local MIGHT, WISDOM, KINGS, DEVOTION = 19740, 19742, 20217, 465
local KEY = "CLICK LightworkBless:LeftButton"

local client, Addon, lib

local function start(opts)
    opts = opts or {}
    opts.known = opts.known or { MIGHT, WISDOM, KINGS, DEVOTION }
    client = NewClient(opts):login()
    Addon, lib = client.Addon, LibStub("LibShowMe-1.0")
end

local function click(button)
    assert.is_true(button:IsVisible())
    client:run(button, "OnClick", "LeftButton")
end

describe("the tutorial", function()
    ---What the arrow points at; nil while there is none.
    local function at()
        return lib.tip and lib.tip.frame:IsVisible() and lib.tip.target or nil
    end
    local function asks()
        return lib.tip ~= nil and lib.tip.frame:IsVisible() and lib.tip.target == nil
    end
    local function next()
        click(lib.tip.next)
    end
    ---The first square of the bar that casts.
    local function square()
        for _, row in ipairs(Addon.bar.rows) do
            for _, cell in ipairs(row.cells) do
                if cell.frame:GetAttribute("spell1") then return cell.frame end
            end
        end
    end

    before_each(function()
        start()
    end)

    it("is offered the first time the window opens, not again", function()
        assert.is_false(asks())
        client:slash("")
        assert.is_true(asks())
        next()
        assert.are.equal(Addon.window.rows[1].frame, at())
        assert.is_true(lib.tip.icon.shown and lib.tip.subtitle.text ~= "")
        client:logout()
        start({ saved = Saved() })
        client:slash("")
        assert.is_false(asks())
        client:slash("tutorial")
        assert.are.equal(Addon.window.rows[1].frame, at(), "asked for, so without the question")
    end)

    it("opens the guide for who would rather read", function()
        client:slash("")
        click(lib.tip.stop)
        assert.is_false(asks())
        assert.is_true(lib.window.frame:IsVisible())
        assert.are.equal("Lightwork", lib.window.title.text)
    end)

    it("goes on when you do what it says", function()
        client:slash("tutorial")
        click(Addon.window.rows[1].frame)
        local cell = Addon.window.rows[1].cells[1]
        assert.are.equal(cell.frame, at())
        Addon:SetBlessing("Aldo Dawn", cell.class, cell.key)
        assert.are.equal(Addon.window.buttons.auto, at())
        click(Addon.window.buttons.auto)
        assert.is_false(Addon.window.frame.shown, "it would lie over the bar")
        assert.is_true(Addon.bar.frame.shown, "also outside a group")
        assert.are.equal(square(), at())
        client:fire("UNIT_SPELLCAST_SUCCEEDED", "party1", "cast", KINGS)
        client:fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", DEVOTION):advance(0.5)
        assert.are.equal(square(), at())
        client:fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", KINGS):advance(0.5)
        assert.are.equal(Addon.bar.handle, at())
        assert.are.equal(1, Addon.bar.handle.alpha, "to be seen without the mouse on it")
        client:run(Addon.bar.handle, "OnMouseDown", "LeftButton")
        client:run(Addon.bar.handle, "OnDragStart")
        client:run(Addon.bar.handle, "OnDragStop")
        assert.are.equal(Addon.bar.frame, at())
        client:fire("UPDATE_BINDINGS")
        assert.are.equal(Addon.bar.frame, at(), "not this key")
        client.bindings[KEY] = "F"
        client:fire("UPDATE_BINDINGS"):advance(0.5)
        local tracker = Addon:GetModule("CombatTracker")
        assert.are.equal(tracker.area, at())
        assert.is_true(tracker.previewing and tracker.sample.shown)
        assert.is_false(Addon.bar.frame.shown, "you are in no group")
        next()
        assert.is_false(tracker.previewing)
        assert.are.equal(Addon.window.buttons.options, at())
        assert.is_truthy(lib.tip.text.text:find(Addon.L.PRIORITY .. " is off", 1, true))
        assert.is_true(Addon.window.frame.shown)
        click(Addon.window.buttons.options)
        assert.is_nil(at())
        assert.is_table(LibStub("AceConfigDialog-3.0").OpenFrames.Lightwork)
        assert.is_true(client:printedContains("/lightwork tutorial"))
        assert.are.same({}, client.errors)
    end)

    ---Goes to the step of the tracker, past the window alone.
    local function toTracker()
        Addon.db.profile.bar = "never"
        client:slash("tutorial")
        next()
        next()
        next()
    end

    it("shows the tracker's example again after a fight, until you close the tour", function()
        toTracker()
        local tracker = Addon:GetModule("CombatTracker")
        assert.is_true(tracker.previewing)
        client:combat(true)
        assert.is_nil(at())
        assert.is_false(tracker.previewing, "a fight needs the real one")
        client:combat(false):advance(0.5)
        assert.are.equal(tracker.area, at())
        assert.is_true(tracker.previewing)
        click(lib.tip.stop)
        assert.is_false(tracker.previewing)
        assert.are.same({}, client.errors)
    end)

    it("shows only the parts that are on and have something to show", function()
        Addon:SetModuleOn("CombatTracker", false)
        Addon:SetModuleOn("Priority", true)
        toTracker()
        local priority = Addon:GetModule("Priority")
        assert.are.equal(priority.frame, at())
        assert.is_true(priority.previewing)
        next()
        assert.is_false(priority.previewing)
        assert.are.equal(Addon.window.buttons.options, at())
        client:logout()
        start()
        Addon:GetModule("CombatTracker").db.char.places = { seal = "never", judgement = "never" }
        toTracker()
        assert.are.equal(Addon.window.buttons.options, at())
        assert.is_false(Addon:GetModule("CombatTracker").previewing)
    end)

    it("has no tracker on Classic Era", function()
        start({ era = true })
        toTracker()
        assert.are.equal(Addon.window.buttons.options, at())
        assert.is_nil(lib.tip.text.text:find(Addon.L.PRIORITY, 1, true))
    end)

    it("leaves the bar's steps out when you never want the bar", function()
        Addon.db.profile.bar = "never"
        client:slash("tutorial")
        next()
        next()
        assert.are.equal(Addon.window.buttons.auto, at())
        next()
        assert.are.equal(Addon:GetModule("CombatTracker").area, at())
    end)

    it("leaves out the handle when ElvUI moves the bar, and the key you have", function()
        start({ elvui = true })
        client.bindings[KEY] = "F"
        client:slash("tutorial")
        next()
        next()
        click(Addon.window.buttons.auto)
        assert.are.equal(assert(square()), at())
        next()
        assert.are.equal(Addon:GetModule("CombatTracker").area, at())
    end)

    it("shows who may change nothing only the window and the options", function()
        start({ class = "MAGE" })
        client:slash("")
        next()
        assert.are.equal(Addon.window.rows[1].frame, at())
        next()
        assert.are.equal(Addon.window.buttons.options, at())
        next()
        assert.is_nil(at())
        assert.is_true(Addon.window.frame.shown)
        assert.are.same({}, client.errors)
    end)

    it("starts from the options too, whose window makes room", function()
        Addon:OpenOptions()
        local dialog = LibStub("AceConfigDialog-3.0")
        assert.is_table(dialog.OpenFrames.Lightwork)
        local options = LibStub("AceConfigRegistry-3.0"):GetOptionsTable("Lightwork", "dialog", "Test-1.0")
        local box = options.args.general.args.helpBox.args
        box.tour.func()
        -- AceConfigDialog lets the window go on the next frame drawn.
        client:nextFrame()
        assert.are.equal(Addon.window.rows[1].frame, at())
        assert.is_nil(dialog.OpenFrames.Lightwork)
        box.guide.func()
        client:nextFrame()
        assert.is_true(lib.window.frame:IsVisible())
        assert.is_nil(dialog.OpenFrames.Lightwork, "not opened again")
    end)
end)

describe("the guide's pages", function()
    ---Where a text is among a page's lines.
    local function place(client, key, text)
        for _, page in ipairs(client.Addon.guide.pages) do
            for index, line in ipairs(page.key == key and page.Lines() or {}) do
                if line.text and line.text:find(text, 1, true) then return index end
            end
        end
    end

    it("tell of a player's own wish, undo, sharing, a class's never and the datatext", function()
        local client = NewClient():login()
        assert.is_number(place(client, "window", "Click a player's |cffffd200name|r"))
        assert.is_number(place(client, "window", "also undo"))
        assert.is_number(place(client, "window", "Copy as text"))
        assert.is_number(place(client, "classes", "Never for a class"))
        assert.is_number(place(client, "bar", "datatexts"))
        assert.is_number(place(client, "group", "Whisper what is missing"))
        assert.is_number(place(client, "group", "!stop"))
        assert.is_nil(place(client, "window", "On Classic Era"))
    end)

    it("say on Era that blessings for one player are off, after what they are", function()
        local client = NewClient({ era = true }):login()
        local era = place(client, "window", "On Classic Era")
        assert.is_true(era > place(client, "window", "Click a player's square"))
        assert.is_true(era > place(client, "window", "Click a player's |cffffd200name|r"))
        assert.is_true(era < place(client, "window", "saves who gives what"))
    end)
end)

describe("the guide's page of modules", function()
    ---What it says, in one text.
    local function said(opts)
        local client = NewClient(opts):login()
        for _, page in ipairs(client.Addon.guide.pages) do
            if page.key == "modules" then
                local texts = {}
                for _, line in ipairs(page.Lines()) do
                    texts[#texts + 1] = line.heading or line.text
                end
                return table.concat(texts, "\n"), client.Addon.L
            end
        end
    end

    it("names each one there is for you, with what it does", function()
        local text, L = said()
        assert.is_truthy(text:find(L.TRACKER, 1, true) and text:find(L.TRACKER_DESC, 1, true))
        assert.is_truthy(text:find(L.PRIORITY, 1, true) and text:find(L.GROUP_CHECK, 1, true))
        assert.is_nil(said({ era = true }):find(L.TRACKER, 1, true), "not on Classic Era")
    end)
end)

describe("the guide", function()
    ---The text of every line on every page.
    local function everything()
        local text = {}
        for _, page in ipairs(lib.window.guide.pages) do
            assert.is_truthy(page.icon, page.key)
            for _, line in ipairs(page.Lines()) do
                text[#text + 1] = assert(line.heading or line.text or table.concat(line.cells, " "), page.key)
            end
        end
        return table.concat(text, "\n")
    end

    before_each(function()
        start()
    end)

    it("opens by command and from the window's question mark", function()
        client:slash("guide")
        assert.is_true(lib.window.frame:IsVisible())
        lib.window.frame:Hide()
        client:slash("")
        click(Addon.window.help)
        assert.is_true(lib.window.frame:IsVisible())
        assert.are.same({}, client.errors)
    end)

    it("says which blessing each class gets, with its icon and colour", function()
        client:slash("guide")
        local text = everything()
        assert.is_truthy(text:find("UI-Classes-Circles", 1, true))
        assert.is_truthy(text:find("|cff7f7f7fWarrior|r", 1, true))
        assert.is_truthy(text:find("Shaman", 1, true))
        assert.is_falsy(text:find("Salvation", 1, true), "not on Forever")
        start({ era = true })
        client:slash("guide")
        text = everything()
        assert.is_truthy(text:find("Salvation", 1, true))
        assert.is_truthy(text:find("Pets", 1, true))
        assert.is_falsy(text:find("Shaman", 1, true))
    end)

    it("has a table of who gets what: a class, then what each paladin gives it", function()
        client:slash("guide")
        for _, page in ipairs(lib.window.guide.pages) do
            if page.key == "classes" then
                local cells = page.Lines()[3].cells
                assert.is_truthy(cells[1]:find("Warrior", 1, true))
                assert.is_truthy(cells[2]:find("Kings", 1, true))
                assert.is_truthy(cells[3]:find("Might", 1, true))
            end
        end
    end)

    it("has the macro that does what the key does, whether the game casts on press or release", function()
        client:slash("guide")
        local text = everything()
        for _, down in ipairs({ 1, 0 }) do
            assert.is_truthy(text:find("/click " .. Addon.bar.bless.name .. " LeftButton " .. down, 1, true))
        end
        assert.is_truthy(text:find('"For the action bar"', 1, true))
    end)

    it("knows your key, and every command", function()
        client:slash("guide")
        assert.is_truthy(everything():find("Set it in the options", 1, true))
        client.bindings[KEY] = "F"
        local text = everything()
        assert.is_truthy(text:find("|cffffd200F|r", 1, true))
        for _, word in ipairs({ "auto", "save", "options", "tutorial", "guide" }) do
            assert.is_truthy(text:find("/lightwork " .. word, 1, true), word)
        end
    end)
end)
