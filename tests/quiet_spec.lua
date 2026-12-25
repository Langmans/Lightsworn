-- Whoever whispers !stop gets no more whispers (Core/Quiet.lua).

local BO, CY = "Bo Lee", "Cy Moe"
local OFFER = "[Lightsworn] Whisper !stop and you get no more of these from me."
local DONE = "[Lightsworn] OK, you get no more whispers from me."

describe("who wants no whispers", function()
    local client, Addon

    ---What was whispered to a player.
    local function heard(name)
        local lines = {}
        for _, said in ipairs(client.said) do
            if said[2] == "WHISPER" and said[3] == name then lines[#lines + 1] = said[1] end
        end
        return lines
    end
    local function says(name, text, event)
        client:fire(event or "CHAT_MSG_WHISPER", text, name)
        client:advance(0.5)
    end
    local function quietOption()
        return LibStub("AceConfigRegistry-3.0"):GetOptionsTable("Lightsworn", "dialog", "test-1").args.general.args.quiet
    end

    before_each(function()
        client = NewClient():login():slash("bar always")
        Addon = client.Addon
        Addon.db.profile.barLetter = true
        client
            :group({
                { name = "Bo", surname = "Lee", class = "PALADIN" },
                { name = "Cy", surname = "Moe", class = "PALADIN" },
                { name = "Wyn", class = "WARRIOR" },
            })
            :receive(CY, "SELF 607010nnnnnn@nnnnnnnnn")
            :advance(16)
        Addon:ClearAll()
        Addon:SetBlessing(BO, "WARRIOR", "might")
        Addon:SetBlessing(CY, "WARRIOR", "kings")
        client:advance(0.5)
        client.said = {}
    end)

    it("hears once how to stop them", function()
        Addon:RemindOthers()
        assert.are.equal(OFFER, heard(BO)[2])
        assert.are.equal(OFFER, heard(CY)[2])
        client:advance(61)
        client.said = {}
        Addon:RemindOthers()
        assert.are.equal(1, #heard(BO))
    end)

    it("gets one answer, and then nothing of what the addon whispers", function()
        says(BO, " !Stop ")
        assert.are.same({ DONE }, heard(BO))
        assert.is_true(client:printedContains("Bo Lee wants no more whispers"))
        says(BO, "!stop")
        assert.are.equal(1, #heard(BO))
        client.said = {}
        assert.is_false(Addon:HasNews())
        Addon:WhisperNews()
        Addon:RemindOthers()
        assert.are.same({}, heard(BO))
        assert.are.equal(2, #heard(CY), "the others do")
        says(BO, "!bless")
        assert.are.equal(1, #heard(BO), "asked for")
    end)

    it("is not whispered about Righteous Fury or a buff either", function()
        Addon.SetQuiet(BO, true)
        Addon.TankWithoutFury = function()
            return 0
        end
        Addon:WhisperTanks()
        assert.are.same({}, heard(BO))
        assert.are.equal(2, #heard("Wyn"))
        local gap = { key = "fortitude", giver = BO, missing = { "Wyn" } }
        assert.is_false(Addon:CanTellGap(gap))
        gap.giver = CY
        assert.is_true(Addon:CanTellGap(gap))
        Addon:TellGap(gap)
        assert.are.equal(OFFER, heard(CY)[2])
    end)

    it("says so in a whisper, from the group or after leaving it, not with other words", function()
        says(BO, "!stop", "CHAT_MSG_PARTY")
        says(BO, "stop")
        says("Zed Far", "!stop")
        says(BO, SECRET)
        assert.are.same({}, Addon.db.global.quiet)
        Addon:RemindOthers()
        client:group({ { name = "Wyn", class = "WARRIOR" } }):advance(1)
        says(BO, "!stop")
        assert.is_true(Addon.IsQuiet(BO))
    end)

    it("is heard with !bless off, and while the chat is shut without an answer", function()
        Addon.db.profile.answer = false
        client.chatLocked = true
        says(BO, "!stop")
        assert.is_true(Addon.IsQuiet(BO))
        assert.are.same({}, client.said)
        assert.are.same({}, client.errors)
    end)

    it("stands grey in the letter's tooltip, which goes dark with nobody else to write to", function()
        Addon.SetQuiet(BO, true)
        Addon.SetQuiet(CY, true)
        local letter = Addon.bar.letter
        assert.are.same(Addon.STATUS_COLORS.missing, letter.fill.color)
        assert.is_true(letter.icon.vertexColor[1] < 1)
        client:run(letter.frame, "OnEnter")
        assert.are.equal("Bo Lee: Might to Wyn", client.tooltipLines[2][1])
        assert.are.equal("Grey: wants no whispers.", client.tooltipLines[4][1])
    end)

    it("is in a list in the options, where a click ends it", function()
        assert.is_true(quietOption().hidden())
        Addon.SetQuiet(BO, true)
        assert.is_false(quietOption().hidden())
        assert.are.same({ [BO] = BO }, quietOption().values())
        assert.is_nil(quietOption().get())
        quietOption().set(nil, BO)
        assert.is_false(Addon.IsQuiet(BO))
    end)
end)
