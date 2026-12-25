-- Who has no boss mod in a raid (Modules/GroupCheck/BossMods.lua): the box beside flasks and food, its tooltip, the toast.

local BIGWIGS, DBM = "BigWigs", "D5"
local ASKS = { [BIGWIGS] = "Q^0^", [DBM] = "\t1\tH\t" }

describe("boss mods", function()
    local client, Addon, window

    local function start(opts)
        client = NewClient(opts):login()
        Addon = client.Addon
        Addon:GetModule("GroupCheck").db.profile.others, Addon:GetModule("GroupCheck").db.profile.supplies, Addon:GetModule(
            "GroupCheck"
        ).db.profile.repairs =
            false, "never", false
        Addon.db.profile.remindBless, Addon.db.profile.remindAura = false, false
        client:slash("")
        window = Addon.window
    end
    ---A raid with you, Wyn and Bo.
    local function raid()
        client:group({ { name = "Wyn", class = "WARRIOR" }, { name = "Bo", class = "MAGE" } }, true)
    end
    local function box()
        for _, candidate in ipairs(window.others) do
            if candidate.frame.shown and candidate.key == "bossMod" then return candidate end
        end
    end
    local function hearBigWigs(name, kind)
        client:receive(name, (kind or "V") .. "^427^fe75de4^0^", "RAID", BIGWIGS)
    end
    local function hearDBM(name)
        client:receive(name, "\t3\tV\t20261208\t20261208\t12.0.1\tenUS\ttrue\t29\t0\t0", "RAID", DBM)
    end
    ---How often each was asked for, and where.
    local function asked()
        local count = { [BIGWIGS] = 0, [DBM] = 0 }
        for _, sent in ipairs(client.sent) do
            if count[sent[1]] then
                assert.are.equal(ASKS[sent[1]], sent[2])
                assert.are.equal("RAID", sent[3])
                count[sent[1]] = count[sent[1]] + 1
            end
        end
        return count[BIGWIGS], count[DBM]
    end
    local function tooltip()
        client:run(box().frame, "OnEnter")
        local lines = {}
        for _, line in ipairs(client.tooltipLines) do
            lines[#lines + 1] = table.concat(line, ": ")
        end
        return lines
    end

    before_each(function()
        start()
    end)

    describe("when somebody else asks", function()
        ---The questions as BigWigs sends them, with its own version; DBM asks BigWigs by a 0.
        local function ask(name)
            hearBigWigs(name, "Q")
            client:receive(name, ASKS[DBM], "RAID", DBM)
        end

        it("takes that for its own question: your own boss mod's, or another's", function()
            for _, name in ipairs({ "Aldo", "Wyn" }) do
                start()
                raid()
                ask(name)
                client:advance(20)
                assert.are.same({ 0, 0 }, { asked() })
                assert.are.equal("1/3", box().count.text)
                assert.are.equal(0, box().gap.unknown)
            end
            assert.are.same({}, client.errors)
        end)

        it("asks only what they didn't", function()
            raid()
            client:receive("Wyn", ASKS[DBM], "RAID", DBM)
            client:advance(9)
            assert.are.same({ 1, 0 }, { asked() })
        end)

        it("still asks when it was a stranger, or long before", function()
            raid()
            ask("Stranger")
            client:advance(11)
            assert.are.same({ 1, 1 }, { asked() })
            start()
            client:group({ { name = "Wyn", class = "WARRIOR" } })
            ask("Wyn")
            client:advance(40)
            raid()
            client:advance(11)
            assert.are.same({ 1, 1 }, { asked() })
        end)
    end)

    it("asks BigWigs and DBM once in a raid, and knows nothing until they had time to answer", function()
        raid()
        assert.are.same({ 0, 0 }, { asked() }, "your boss mod goes first")
        client:advance(10)
        assert.are.same({ 1, 1 }, { asked() })
        assert.are.equal("Boss mod", box().who.text)
        assert.are.same(Addon.STATUS_COLORS.unknown, box().fill.color)
        assert.are.same({ "Boss mod", "Not known: 3" }, tooltip())
        hearBigWigs("Aldo")
        assert.are.same(Addon.STATUS_COLORS.unknown, box().fill.color, "two may still answer")
        client:advance(16)
        assert.are.equal("1/3", box().count.text)
        assert.are.same(Addon.STATUS_COLORS.some, box().fill.color)
        client:advance(60)
        assert.are.same({ 1, 1 }, { asked() })
        assert.are.same({}, client.errors)
    end)

    it("names who has none, and how many have which", function()
        raid()
        hearBigWigs("Aldo", "Q")
        hearDBM("Bo")
        client:advance(20)
        assert.are.equal("2/3", box().count.text)
        assert.are.same({
            "Boss mod",
            "Wyn",
            "BigWigs: 1",
            "DBM: 1",
            "No answer from BigWigs or DBM.",
            "Click: tell the group.",
        }, tooltip())
        client.said = {}
        client:run(box().frame, "OnClick")
        client:advance(1)
        assert.are.same({ { "[Lightsworn] Missing Boss mod: Wyn", "RAID" } }, client.said)
        -- One who plays with BigWigs may answer as DBM too.
        hearBigWigs("Wyn")
        hearDBM("Wyn")
        assert.are.equal("3/3", box().count.text)
        assert.are.same(Addon.STATUS_COLORS.good, box().fill.color)
        assert.are.same({ "Boss mod", "Everybody has it.", "BigWigs: 2", "DBM: 1" }, tooltip())
    end)

    it("does not take a question, other messages or a stranger for a boss mod", function()
        raid()
        client:receive("Wyn", ASKS[BIGWIGS], "RAID", BIGWIGS)
        client:receive("Wyn", "P^Break^5", "RAID", BIGWIGS)
        client:receive("Wyn", "\t1\tM\tx", "RAID", DBM)
        client:receive("Wyn", ASKS[DBM], "RAID", DBM)
        client:receive("Wyn", "V^427^x", "RAID", "Other")
        hearBigWigs("Stranger")
        client:receive("Wyn", SECRET, "RAID", BIGWIGS)
        client:advance(20)
        assert.are.equal("0/3", box().count.text)
        assert.are.same({}, client.errors)
    end)

    it("asks again for who comes later, but not at each of them", function()
        raid()
        client:advance(20)
        assert.are.equal(1, (asked()))
        client.units.raid4 = { name = "Ana", class = "PRIEST", level = 60 }
        client:fire("GROUP_ROSTER_UPDATE"):advance(6)
        assert.are.equal(1, (asked()))
        assert.are.equal("0/4", box().count.text)
        assert.are.equal(1, box().gap.unknown)
        client:advance(40)
        assert.are.equal(2, (asked()))
        assert.are.equal(0, box().gap.unknown)
    end)

    it("is only there in a raid, not in a battleground, and not with the option off", function()
        client:group({ { name = "Wyn", class = "WARRIOR" } })
        client:advance(6)
        assert.is_nil(box())
        assert.are.equal(0, (asked()))
        client.instance = "pvp"
        raid()
        client:advance(6)
        assert.is_nil(box())
        assert.are.equal(0, (asked()))
        client.instance = nil
        client:advance(6)
        assert.is_table(box())
        Addon:GetModule("GroupCheck").db.profile.bossMods = false
        Addon:ApplySettings()
        client:advance(1)
        assert.is_nil(box())
    end)

    it("asks once the game lets addons in the chat again", function()
        client.chatLocked = true
        raid()
        client:advance(30)
        assert.are.equal(0, (asked()))
        assert.are.equal(3, box().gap.unknown)
        client.chatLocked = false
        client:advance(6)
        assert.are.equal(1, (asked()))
    end)

    it("is in a ready check's toast, and that asks who never answered again", function()
        local engine = LibStub("LibCheers-1.0").engine
        raid()
        hearBigWigs("Aldo")
        hearBigWigs("Bo")
        client:advance(40)
        while engine.current do
            engine.driver.scripts.OnUpdate(engine.driver, 1)
        end
        client:fire("READY_CHECK"):advance(0.5)
        assert.are.equal("Still missing", engine.current.info.title)
        assert.are.equal("Boss mod: Wyn", engine.current.info.text)
        assert.is_truthy(engine.current.info.icon)
        assert.are.equal(2, (asked()))
        client:fire("READY_CHECK"):advance(0.5)
        assert.are.equal(2, (asked()), "just asked")
        assert.are.equal("2/3", box().count.text, "still known to have none")
        hearBigWigs("Wyn")
        client:advance(40):fire("READY_CHECK"):advance(0.5)
        assert.are.equal(2, (asked()), "everybody has one")
        assert.are.same({}, client.errors)
    end)

    it("forgets everybody when you leave the group", function()
        raid()
        hearBigWigs("Wyn")
        client:advance(20)
        client:group({})
        raid()
        assert.are.equal(3, box().gap.unknown)
    end)
end)
