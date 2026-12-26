-- Every name the game and other addons see is made from the addon's folder name, so a rename is the
-- folder, the .toc files and Bindings.xml (docs/06-development.md). Loaded here as "Tester" to prove it.

local sh = dofile("tests/sh.lua")

describe("the addon's names", function()
    local client, addon
    before_each(function()
        client = NewClient({ addonName = "Tester" }):login()
        addon = client.Addon
    end)

    it("start from the folder's name", function()
        assert.are.same({}, client.errors)
        assert.are.equal("Tester", addon.NAME)
        assert.are.equal(addon, LibStub("AceAddon-3.0"):GetAddon("Tester"))
        assert.are.equal("TESTER_PLAN_CHANGED", addon.messages.planChanged)
        assert.are.equal("TESTER_COVERAGE_CHANGED", addon.messages.coverageChanged)
    end)

    it("name the saved data, the frames, the launcher and the key", function()
        assert.is_table(_G.TesterDB)
        assert.is_table(_G.TesterWindow)
        assert.is_table(_G.TesterBar)
        assert.is_table(_G.TesterBless)
        assert.are.equal("Tester", client.minimap.name)
        assert.are.equal("Tester", BINDING_HEADER_TESTER)
        assert.is_string(_G["BINDING_NAME_CLICK TesterBless:LeftButton"])
    end)

    it("answer to the slash command by the folder's name and to its short alias", function()
        client:slash("bar always")
        assert.are.equal("always", addon.db.profile.bar)
        client:slash("bar never", "lsw")
        assert.are.equal("never", addon.db.profile.bar)
        assert.are.equal("Tester", client.pageNames[1])
    end)
end)

describe("the names that cannot be made from the folder", function()
    it("match it: the saved data in the .toc files, the key in Bindings.xml and the animation", function()
        local name = NewClient():login().Addon.NAME
        for _, toc in pairs(TOCS) do
            assert.are.equal(name .. "DB", toc.metadata.SavedVariables)
        end
        local bindings = sh.read("Bindings.xml")
        assert.is_truthy(bindings:find('name="CLICK ' .. name .. 'Bless:LeftButton"', 1, true))
        assert.is_truthy(bindings:find('name="CLICK ' .. name .. 'Move:LeftButton"', 1, true))
        assert.is_truthy(bindings:find('header="' .. name:upper() .. '"', 1, true))
        assert.is_table(TEMPLATES[name .. "SlideUp"])
    end)
end)
