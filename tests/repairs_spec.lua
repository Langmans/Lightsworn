-- Whose gear needs repairs in a raid (Modules/GroupCheck/Repairs.lua): the box beside the boss mods, its tooltip, the toast.

local PREFIX = "LibDRBLT"

describe("repairs", function()
    local client, Addon, window

    local function start(opts)
        client = NewClient(opts):login()
        Addon = client.Addon
        local own, profile = Addon:GetModule("GroupCheck").db.profile, Addon.db.profile
        own.others, own.supplies, own.bossMods = false, "never", false
        profile.remindBless, profile.remindAura = false, false
        client:slash("")
        window = Addon.window
    end
    ---A raid with you, Wyn and Bo.
    local function raid()
        client:group({ { name = "Wyn", class = "WARRIOR" }, { name = "Bo", class = "MAGE" } }, true)
    end
    local function box()
        for _, candidate in ipairs(window.others) do
            if candidate.frame.shown and candidate.key == "repairs" then return candidate end
        end
    end
    ---LibDurability on somebody's side tells their percentage and how many pieces are broken.
    local function hear(name, percent, broken)
        client:receive(name, ("%d,%d"):format(percent, broken or 0), "RAID", PREFIX)
    end
    local function asked()
        local count = 0
        for _, sent in ipairs(client.sent) do
            if sent[1] == PREFIX and sent[2] == "R" then count = count + 1 end
        end
        return count
    end
    local function tooltip()
        client:run(box().frame, "OnEnter")
        local lines = {}
        for _, line in ipairs(client.tooltipLines) do
            lines[#lines + 1] = table.concat(line, ": ")
        end
        return lines
    end

    for _, era in ipairs({ false, true }) do
        it("names whose gear is under the limit or broken, and gives yours, era: " .. tostring(era), function()
            start({ era = era })
            raid()
            hear("Wyn", 12)
            hear("Bo", 80, 2)
            assert.are.equal("Repairs", box().who.text)
            assert.are.equal("1/3", box().count.text)
            assert.are.same({
                "Repairs",
                "Wyn (12%), Bo (80%, 2 broken)",
                "Yours: 100%",
                "Click: tell the group.",
            }, tooltip())
            client.said = {}
            client:run(box().frame, "OnClick")
            client:advance(5)
            assert.are.equal("[Lightsworn] Missing Repairs: Wyn (12%), Bo (80%, 2 broken)", client.said[1][1])
            hear("Wyn", 100)
            hear("Bo", 30)
            assert.are.same(Addon.STATUS_COLORS.good, box().fill.color)
            assert.are.same({ "Repairs", "Everybody has it.", "Yours: 100%" }, tooltip())
            assert.are.same({}, client.errors)
        end)
    end

    it("doesn't know who has no addon that tells it, nor who wears nothing that can break", function()
        start()
        raid()
        hear("Bo", 0, 0)
        client:advance(60)
        assert.are.equal("1/3", box().count.text)
        assert.are.equal(2, box().gap.unknown)
        assert.are.same({ "Repairs", "Yours: 100%", "Not known: 2" }, tooltip())
        client.gear = {}
        client:advance(6)
        assert.are.same(Addon.STATUS_COLORS.unknown, box().fill.color)
        hear("Stranger", 5)
        assert.are.same({}, box().gap.missing)
        assert.are.same({}, client.errors)
    end)

    it("looks at your own gear itself", function()
        start()
        raid()
        client.gear[2] = { 0, 100 }
        client:advance(6)
        assert.are.same({ "Aldo (50%, 1 broken)" }, box().gap.missing)
    end)

    it("goes by the limit of the options", function()
        start()
        raid()
        hear("Wyn", 45)
        assert.are.equal(0, #box().gap.missing)
        Addon:GetModule("GroupCheck").db.profile.repairBelow = 50
        Addon:ApplySettings()
        client:advance(1)
        assert.are.same({ "Wyn (45%)" }, box().gap.missing)
        Addon:GetModule("GroupCheck").db.profile.repairs = false
        Addon:ApplySettings()
        client:advance(1)
        assert.is_nil(box())
    end)

    it("asks who is here, and again only for somebody new or who has to repair", function()
        start()
        client:group({ { name = "Wyn", class = "WARRIOR" } }):advance(10)
        assert.is_nil(box())
        assert.are.equal(0, asked())
        raid()
        client:advance(6)
        assert.are.equal(1, asked())
        hear("Wyn", 90)
        client:advance(130)
        assert.are.equal(1, asked(), "Bo has nothing to answer with")
        client.units.raid4 = { name = "Ana", class = "PRIEST", level = 60 }
        client:fire("GROUP_ROSTER_UPDATE"):advance(6)
        assert.are.equal(2, asked())
        hear("Ana", 10)
        client:advance(30)
        assert.are.equal(2, asked(), "not at once")
        client:advance(35)
        assert.are.equal(3, asked())
        client:combat(true):advance(70)
        assert.are.equal(3, asked(), "not in a fight")
        client:combat(false)
        client.chatLocked = true
        client:advance(70)
        assert.are.equal(3, asked())
    end)

    it("is not there in a battleground", function()
        start()
        client.instance = "pvp"
        raid()
        client:advance(6)
        assert.is_nil(box())
        assert.are.equal(0, asked())
    end)

    it("goes with the rest of the group check when that is off, and comes back with it", function()
        start()
        raid()
        hear("Wyn", 12)
        assert.is_truthy(box())
        Addon:SetModuleOn("GroupCheck", false)
        client:advance(1)
        assert.is_nil(box())
        assert.are.same({}, Addon:Gaps())
        hear("Wyn", 12)
        Addon:SetModuleOn("GroupCheck", true)
        client:advance(1)
        local gap = Addon:GapOf("repairs")
        assert.are.equal(0, #gap.missing, "nothing is heard while it is off")
        assert.are.same({}, client.errors)
    end)

    it("is in a ready check's toast", function()
        start()
        local engine = LibStub("LibCheers-1.0").engine
        raid()
        while engine.current do
            engine.driver.scripts.OnUpdate(engine.driver, 1)
        end
        client:fire("READY_CHECK")
        hear("Wyn", 12)
        client:advance(6)
        assert.are.equal("Still missing", engine.current.info.title)
        assert.are.equal("Repairs: Wyn (12%)", engine.current.info.text)
        assert.is_truthy(engine.current.info.icon)
    end)

    it("forgets everybody when you leave the group", function()
        start()
        raid()
        hear("Wyn", 12)
        client:group({})
        raid()
        assert.are.equal(2, box().gap.unknown)
    end)
end)
