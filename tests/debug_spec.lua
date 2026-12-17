-- The log for _DebugLog (Core/Debug.lua), on a stand-in for that addon's DLAPI.

local ME = "Aldo Dawn"

describe("the debug log", function()
    local client, Addon, lines
    before_each(function()
        lines = {}
        _G.DLAPI = {
            DebugLog = function(tab, format, ...)
                assert.are.equal("Lightsworn", tab)
                lines[#lines + 1] = format:format(...)
            end,
        }
        client = NewClient({ dev = true }):login()
        Addon = client.Addon
        client:group({ { name = "Bo", surname = "Lee", class = "PALADIN" }, { name = "Wyn", class = "WARRIOR" } })
        client:advance(3)
    end)
    after_each(function()
        _G.DLAPI = nil
    end)

    local function assertLogged(text)
        for _, line in ipairs(lines) do
            if line == text then return end
        end
        error(("no line %q in:\n%s"):format(text, table.concat(lines, "\n")), 2)
    end

    it("has what was sent to the group", function()
        assertLogged("out~REQ")
        Addon:SetBlessing(ME, "WARRIOR", "might")
        assertLogged("out~ASSIGN Aldo Dawn 1 2")
    end)

    it("has what another addon on LibPallyPowerSync just sent, and so went out once", function()
        local sent = #client.sent
        LibStub("LibPallyPowerSync-1.0"):Send("AASSIGN Aldo Dawn 1", "PARTY")
        Addon:Send("AASSIGN Aldo Dawn 1")
        client:advance(1)
        assertLogged("WARN~out~sent already: AASSIGN Aldo Dawn 1")
        assert.are.equal(sent + 1, #client.sent)
    end)

    it("has what waits for the chat to open", function()
        client.chatLocked = true
        Addon:SetBlessing(ME, "WARRIOR", "might")
        assertLogged("WARN~out~waits: ASSIGN Aldo Dawn 1 2")
    end)

    it("has what came in, under the sender's name as the game gave it", function()
        client:receive("Bo", "SELF 607010nnnnnn@3nnnnnnnn")
        assertLogged("in~Bo: SELF 607010nnnnnn@3nnnnnnnn")
    end)

    it("says why a message did nothing", function()
        client:receive("Zed", "REQ")
        assertLogged("WARN~in~not in the group: Zed: REQ")
        client:receive("Bo Lee", "WHAT")
        assertLogged("WARN~in~not understood: Bo Lee: WHAT")
        client.Addon.db.profile.freeMode = "never"
        client.Addon:ApplySettings()
        client:receive("Bo Lee", "ASSIGN Aldo Dawn 1 2")
        assertLogged("WARN~in~not allowed: Bo Lee: ASSIGN Aldo Dawn 1 2")
    end)

    it("keeps a | from colouring the line, and a % as it is", function()
        Addon.Log("out", "a | b 100%")
        assertLogged("out~a || b 100%")
    end)

    it("has what a button casts, once per change", function()
        client:slash("bar always")
        Addon:SetBlessing(ME, "WARRIOR", "might")
        client:advance(3)
        local casts = 0
        for _, line in ipairs(lines) do
            if line:find("^cast~.*Blessing of Might.* on party2") then casts = casts + 1 end
        end
        assert.is_true(casts > 0, table.concat(lines, "\n"))
        local before = #lines
        Addon:UpdateBar()
        assert.are.equal(before, #lines)
    end)

    it("has the moments the dev screenshots note", function()
        Addon:DevOptions().args.on.set(nil, true)
        client:slash("")
        assertLogged("dev~window: in a party")
    end)

    it("does without _DebugLog", function()
        _G.DLAPI = nil
        Addon:SetBlessing(ME, "WARRIOR", "might")
        assert.are.equal("might", Addon.me.assign.WARRIOR)
    end)
end)
