-- Who may change you in a group the game made, and paladins who follow WhoDoesWhat's own plan (Core/OwnPlans.lua).

local BO, WYN = { name = "Bo", class = "PALADIN" }, { name = "Wyn", class = "WARRIOR" }

---What WhoDoesWhat sends.
local function encode(message)
    local Deflate = LibStub("LibDeflate")
    local text = Deflate:CompressDeflate(LibStub("LibSerialize"):Serialize(message))
    return Deflate:EncodeForWoWAddonChannel(text)
end

local function say(client, sender, message)
    return client:receive(sender, message.t and encode(message) or message, "RAID", "WhoDoesWhat")
end

local function state(source)
    return { t = "STATE", p = 10, rev = 1, state = { pallyBuffSource = source, roles = {} } }
end

describe("the leader of a group the game made", function()
    local client, Addon
    before_each(function()
        client = NewClient():login()
        Addon = client.Addon
        Addon.db.profile.freeMode, Addon.db.profile.soloAssign = "never", false
        client:group({ { name = "Bo", class = "PALADIN", leader = true }, WYN }, true):advance(5)
        client:receive("Bo", "ASSIGN Aldo Dawn 1 1")
        client:receive("Bo", "J;Aldo Dawn;light", "RAID", "BLESSED1")
    end)

    it("changes your blessings, aura and seal in a raid", function()
        assert.are.equal("wisdom", Addon.me.assign.WARRIOR)
        assert.are.equal("light", Addon.me.seal)
    end)

    it("changes nothing of yours there, as in a battleground", function()
        client.instanceGroup = true
        for _, text in ipairs({ "ASSIGN Aldo Dawn 1 2", "MASSIGN Aldo Dawn 2", "AASSIGN Aldo Dawn 2", "CLEAR" }) do
            client:receive("Bo", text, "INSTANCE_CHAT")
        end
        client:receive("Bo", "J;Aldo Dawn;-", "INSTANCE_CHAT", "BLESSED1")
        assert.are.equal("wisdom", Addon.me.assign.WARRIOR)
        assert.are.equal("light", Addon.me.seal)
        client:receive("Bo", "SELF 101010nnnnnn@2nnnnnnnn", "INSTANCE_CHAT")
        assert.are.equal("might", Addon.plan.paladins.Bo.assign.WARRIOR, "but their own")
    end)
end)

describe("a paladin with WhoDoesWhat", function()
    local client, Addon
    before_each(function()
        client = NewClient():login()
        Addon = client.Addon
        client:group({ BO, WYN }, true):advance(5)
        client:receive("Bo", "SELF 101010nnnnnn@nnnnnnnnn")
    end)

    ---The words under Bo's name in the window, and the window's tooltip for them.
    local function chip()
        if not Addon.window or not Addon.window.frame:IsShown() then Addon:ToggleWindow() end
        client:advance(1)
        for _, one in ipairs(Addon.window.chips) do
            if one.name == "Bo" then
                one.frame.scripts.OnEnter(one.frame)
                local lines = {}
                for index, line in ipairs(client.tooltipLines) do
                    lines[index] = line[1]
                end
                return one.talents:GetText() or "", table.concat(lines, " ")
            end
        end
    end

    it("follows its own plan, until the raid chooses PallyPower's", function()
        assert.is_false(Addon:FollowsOwnPlan("Bo"))
        say(client, "Bo", { t = "HELLO", p = 10 })
        assert.is_true(Addon:FollowsOwnPlan("Bo"))
        say(client, "Wyn", state("pallypower"))
        assert.is_false(Addon:FollowsOwnPlan("Bo"))
        say(client, "Wyn", state("wdw"))
        assert.is_true(Addon:FollowsOwnPlan("Bo"))
        assert.are.same({}, client.errors)
    end)

    it("is marked in the window, with what helps", function()
        local words, tooltip = chip()
        assert.is_nil(words:find("own plan", 1, true))
        assert.is_nil(tooltip:find("WhoDoesWhat", 1, true))
        say(client, "Bo", { t = "HELLO", p = 10 })
        words, tooltip = chip()
        assert.is_truthy(words:find("own plan", 1, true))
        assert.is_truthy(tooltip:find("Fix All", 1, true))
    end)

    it("is not marked in a group the game made, nor with the blessings off", function()
        say(client, "Bo", { t = "HELLO", p = 10 })
        client.instanceGroup = true
        assert.is_false(Addon:FollowsOwnPlan("Bo"))
        client.instanceGroup = false
        client:group({}):advance(3)
        client:group({ BO, WYN }, true):advance(5)
        assert.is_false(Addon:FollowsOwnPlan("Bo"), "another group: nothing is known")
        Addon:SetModuleOn("Blessings", false)
        say(client, "Bo", { t = "HELLO", p = 10 })
        assert.is_false(Addon:FollowsOwnPlan("Bo"))
    end)

    it("follows what your own copy says, when you have it too", function()
        say(client, "Bo", { t = "HELLO", p = 10 })
        say(client, "Aldo Dawn", state("pallypower"))
        assert.is_false(Addon:FollowsOwnPlan("Bo"))
        assert.is_false(Addon:FollowsOwnPlan("Aldo Dawn"))
    end)

    it("is not you, nor who isn't in the group, and what can't be read says nothing of the raid", function()
        say(client, "Aldo Dawn", { t = "HELLO", p = 10 })
        say(client, "Stranger", state("pallypower"))
        assert.is_false(Addon:FollowsOwnPlan("Aldo Dawn"))
        say(client, "Bo", "not theirs")
        say(client, "Bo", encode("a text"))
        say(client, "Bo", { t = "STATE", p = 10, state = "none" })
        assert.is_true(Addon:FollowsOwnPlan("Bo"))
        say(client, "Bo", SECRET)
        assert.are.same({}, client.errors)
    end)

    it("is read in the parts AceComm sends, and in one that begins with its sign", function()
        local text = encode(state("pallypower"))
        say(client, "Bo", "\003" .. text:sub(-4)) -- the end of one whose begin was missed
        assert.is_true(Addon:FollowsOwnPlan("Bo"))
        for _, part in ipairs({ "\001" .. text:sub(1, 5), "\002" .. text:sub(6, 9), "\003" .. text:sub(10) }) do
            assert.is_true(Addon:FollowsOwnPlan("Bo"))
            say(client, "Bo", part)
        end
        assert.is_false(Addon:FollowsOwnPlan("Bo"))
        say(client, "Bo", "\004" .. encode(state("wdw")))
        assert.is_true(Addon:FollowsOwnPlan("Bo"))
    end)

    ---The toast that is up, by the real LibCheers.
    local function toast()
        local entry = LibStub("LibCheers-1.0").engine.current
        return entry and entry.info
    end

    it("gives a toast that opens the window, unless it is switched off", function()
        Addon.db.profile.remindOwnPlans = false
        say(client, "Bo", { t = "HELLO", p = 10 })
        client:advance(1)
        assert.is_nil(toast())
        Addon.db.profile.remindOwnPlans = true
        Addon:QueueRefresh()
        client:advance(1)
        assert.are.equal("WhoDoesWhat: Bo", toast().text)
        toast().OnClick()
        toast().OnClick()
        assert.is_true(Addon.window.frame:IsShown(), "a second click leaves it open")
    end)

    it("gives no toast to who neither blesses nor hands out", function()
        client = NewClient({ class = "WARRIOR" }):login()
        client:group({ BO, { name = "Wyn", class = "WARRIOR", leader = true } }, true)
        client.units.player.leader = false
        client:advance(5)
        client:receive("Bo", "SELF 101010nnnnnn@nnnnnnnnn")
        say(client, "Bo", { t = "HELLO", p = 10 })
        client:advance(1)
        assert.is_true(client.Addon:FollowsOwnPlan("Bo"))
        assert.is_nil(toast())
    end)
end)
