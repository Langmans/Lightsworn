-- A paladin asks for their part with !bless (Core/Ask.lua).

local ME, BO, CY = "Aldo Dawn", "Bo Lee", "Cy Moe"
local PART = "[Lightsworn] Please give: Might to Warrior"
local NOTHING = "[Lightsworn] Nothing for you yet."

describe("a paladin who asks for their part", function()
    local client, Addon

    ---Bo has no addon, Cy has one. Bo gives the warriors Might.
    local function start(opts, raid)
        client = NewClient(opts):login()
        Addon = client.Addon
        client:group({
            { name = "Bo", surname = "Lee", class = "PALADIN" },
            { name = "Cy", surname = "Moe", class = "PALADIN" },
            { name = "Wyn", class = "WARRIOR" },
        }, raid)
        client:receive(CY, "SELF 607010nnnnnn@nnnnnnnnn"):advance(16)
        Addon:SetBlessing(BO, "WARRIOR", "might")
        client:advance(0.5)
    end
    ---Somebody says something; returns what was answered.
    local function says(channel, name, text)
        client.said = {}
        client:fire("CHAT_MSG_" .. channel, text or "!bless", name)
        client:advance(0.5)
        return client.said
    end

    it("hears it by whisper", function()
        start()
        assert.are.same({ { PART, "WHISPER", BO } }, says("WHISPER", BO))
        assert.is_false(Addon:HasNews(), "no need to whisper it once more")
        assert.are.same({ { NOTHING, "WHISPER", CY } }, says("WHISPER", CY, " !Bless "))
        assert.are.same({}, client.errors)
    end)

    it("hears it once in a few seconds", function()
        start()
        assert.are.equal(1, #says("WHISPER", BO))
        assert.are.equal(0, #says("WHISPER", BO))
        client:advance(10)
        assert.are.equal(1, #says("WHISPER", BO))
    end)

    it("hears nothing after other words, from outside the group, or when no paladin", function()
        start()
        assert.are.same({}, says("WHISPER", BO, "!bless report"))
        assert.are.same({}, says("WHISPER", BO, "bless me"))
        assert.are.same({}, says("WHISPER", "Zed Far"))
        assert.are.same({}, says("WHISPER", "Wyn"))
        assert.are.same({}, says("PARTY", ME))
    end)

    it("hears nothing when that is off, or while the chat is shut", function()
        start()
        Addon.db.profile.answer = false
        assert.are.same({}, says("WHISPER", BO))
        Addon.db.profile.answer = true
        client.chatLocked = true
        assert.are.same({}, says("WHISPER", BO))
        client.chatLocked = false
        assert.are.same({}, says("WHISPER", BO, SECRET))
        assert.are.equal(1, #says("WHISPER", BO))
        assert.are.same({}, client.errors)
    end)

    it("is answered before silence has shown they have no addon", function()
        client = NewClient():login():group({ { name = "Bo", surname = "Lee", class = "PALADIN" } })
        Addon = client.Addon
        assert.are.same({ { NOTHING, "WHISPER", BO } }, says("WHISPER", BO))
    end)

    it("asks the group, and the leader answers", function()
        start()
        assert.are.same({ { PART, "WHISPER", BO } }, says("PARTY", BO))
        client.units.player.leader, client.units.party2.leader = false, true
        client:advance(10)
        assert.are.same({}, says("PARTY_LEADER", BO))
        assert.are.equal(1, #says("WHISPER", BO), "asked yourself you do")
    end)

    it("is answered by an assistant when the leader has no addon, else by the first name", function()
        start(nil, true)
        client.units.player.leader, client.units.raid2.leader = false, true
        assert.are.equal(1, #says("RAID", BO), "Aldo before Cy")
        client.units.raid3.assistant = true
        client:advance(10)
        assert.are.equal(0, #says("RAID", BO))
        client.units.player.assistant = true
        client:advance(10)
        assert.are.equal(1, #says("RAID_LEADER", BO))
    end)

    it("is answered by a leader of another class when no paladin has an addon", function()
        client = NewClient({ class = "WARRIOR" }):login()
        Addon = client.Addon
        client:group({ { name = "Bo", surname = "Lee", class = "PALADIN" } }):advance(16)
        assert.are.equal(1, #says("PARTY", BO))
        client.units.player.leader = false
        client:advance(10)
        assert.are.equal(0, #says("PARTY", BO))
    end)
end)
