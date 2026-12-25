-- The assignments to the group's chat (Core/Report.lua, the window's To chat button).

local BO = "Bo Lee"

describe("the assignments to the chat", function()
    local client, Addon, button
    local members = {
        { name = "Bo", surname = "Lee", class = "PALADIN" },
        { name = "Cy", surname = "Moe", class = "PALADIN" },
        { name = "Wyn", class = "WARRIOR" },
    }

    ---Cy has an addon, Bo none.
    local function start(raid)
        client = NewClient():login():slash("")
        Addon = client.Addon
        button = Addon.window.buttons.chat
        client:group(members, raid):receive("Cy Moe", "SELF 607010nnnnnn@nnnnnnnnn"):advance(16)
    end
    local function menu()
        client:run(button, "OnClick")
        local texts = {}
        for i = 2, #client.menu do
            texts[#texts + 1] = client.menu[i].text
        end
        return texts
    end

    it("has a button, in a group and while the chat is open", function()
        client = NewClient():login():slash("")
        button = client.Addon.window.buttons.chat
        assert.is_false(button.shown)
        client:group(members)
        assert.is_true(button.shown)
        client.chatLocked = true
        client:advance(6)
        assert.is_false(button.shown)
    end)

    it("go to the party, a line per paladin who gives something", function()
        start()
        assert.are.same({
            "Party: everyone",
            "Party: only those without an addon",
            "Whisper the paladins what is missing",
            "Only you see it: who misses what",
        }, menu())
        client:pick("Party: everyone")
        assert.are.same({}, client.said)
        assert.is_true(client:printedContains("nothing to report"))
        Addon:SetBlessing(BO, "WARRIOR", "might")
        Addon:SetAura(BO, "devotion")
        Addon:SetBlessing("Cy Moe", "WARRIOR", "kings")
        client:advance(0.5)
        menu()
        client:pick("Party: everyone")
        assert.are.same({
            { "Bo Lee: Might to Warrior; Devotion Aura", "PARTY" },
            { "Cy Moe: Kings to Warrior", "PARTY" },
        }, client.said)
    end)

    it("go only for those without an addon, when so chosen", function()
        start()
        Addon:SetBlessing(BO, "WARRIOR", "might")
        Addon:SetBlessing("Cy Moe", "WARRIOR", "kings")
        client:advance(0.5)
        menu()
        client:pick("Party: only those without an addon")
        assert.are.same({ { "Bo Lee: Might to Warrior", "PARTY" } }, client.said)
    end)

    it("go to the raid, and as its leader or assistant as a warning", function()
        start(true)
        Addon:SetBlessing(BO, "WARRIOR", "might")
        client:advance(0.5)
        assert.are.same({
            "Raid: everyone",
            "Raid: only those without an addon",
            "Raid Warning: everyone",
            "Raid Warning: only those without an addon",
            "Whisper the paladins what is missing",
            "Only you see it: who misses what",
        }, menu())
        client:pick("Raid Warning: everyone")
        assert.are.equal("RAID_WARNING", client.said[1][2])
        client.units.player.leader = false
        assert.are.equal(4, #menu())
        client.instanceGroup = true
        assert.are.equal("Instance: everyone", menu()[1])
    end)

    it("say only to you who misses what, by who gives it", function()
        start()
        Addon:ClearAll()
        client:slash("missing")
        assert.is_true(client:printedContains("nothing to report"))
        Addon:SetBlessing(BO, "WARRIOR", "might")
        Addon:SetBlessing("Cy Moe", "WARRIOR", "kings")
        Addon:SetBlessing("Cy Moe", "PALADIN", "kings")
        Addon:SetOverride(BO, Addon.memberByName["Cy Moe"], "wisdom")
        client:buff("party3", 20217, 300):buff("party1", 20217, 300):buff("player", 20217, 300):advance(0.5)
        menu()
        client.printed = {}
        client:pick("Only you see it: who misses what")
        assert.are.equal(3, #client.printed)
        assert.is_true(client:printedContains("Still missing"))
        assert.is_true(client:printedContains("Bo Lee: Might to Wyn; Wisdom to Cy"))
        assert.is_true(client:printedContains("Cy Moe: Kings to Cy"))
        assert.are.same({}, client.said, "nobody else hears it")
    end)

    it("say so when nobody misses anything, and whose buffs can't be read", function()
        start()
        Addon:ClearAll()
        Addon:SetBlessing(BO, "WARRIOR", "might")
        client:buff("party3", 19740, 300):advance(0.5)
        client:slash("missing")
        assert.is_true(client:printedContains("Nobody misses a blessing"))
        client.printed = {}
        Addon.buffs.Wyn = nil
        client:slash("missing")
        assert.is_false(client:printedContains("Nobody misses a blessing"))
        assert.is_true(client:printedContains("can't be read now: Wyn"))
    end)
end)

describe("what is missing, whispered without the bar", function()
    it("goes out for a leader of another class too, from the menu and by command", function()
        local client = NewClient({ class = "WARRIOR" }):login():slash("")
        local Addon = client.Addon
        Addon.OfferStop = function() end
        client:group({ { name = "Bo", surname = "Lee", class = "PALADIN" }, { name = "Wyn", class = "WARRIOR" } })
        client:advance(16)
        client.said = {}
        client:slash("whisper")
        assert.are.same({}, client.said)
        assert.is_true(client:printedContains("Nobody to whisper now"))
        Addon:SetBlessing(BO, "WARRIOR", "might")
        client:advance(0.5)
        client:run(Addon.window.buttons.chat, "OnClick")
        client:pick("Whisper the paladins what is missing")
        client:advance(1)
        assert.are.equal(1, #client.said)
        assert.are.equal(BO, client.said[1][3])
        assert.is_truthy(client.said[1][1]:find("Still missing: Might to Warrior", 1, true))
        client.printed = {}
        client:slash("whisper")
        assert.are.equal(1, #client.said, "only just now")
        assert.is_true(client:printedContains("Nobody to whisper now"))
        client:advance(61):slash("whisper")
        assert.are.equal(2, #client.said)
        assert.are.same({}, client.errors)
    end)
end)

describe("the bar's letter", function()
    local client, Addon, letter

    before_each(function()
        client = NewClient():login():slash("bar always")
        Addon = client.Addon
        Addon.OfferStop = function() end -- has its own specs
        Addon.db.profile.barLetter = true
        -- Their buffs are kept on them, so each test has its own.
        client
            :group({
                { name = "Bo", surname = "Lee", class = "PALADIN" },
                { name = "Cy", surname = "Moe", class = "PALADIN" },
                { name = "Wyn", class = "WARRIOR" },
                { name = "Wes", class = "WARRIOR" },
            })
            :receive("Cy Moe", "SELF 607010nnnnnn@nnnnnnnnn")
            :advance(16)
        Addon:ClearAll()
        Addon:SetBlessing(BO, "WARRIOR", "might")
        Addon:SetBlessing("Cy Moe", "WARRIOR", "kings")
        Addon:SetBlessing(client.Addon.player, "WARRIOR", "wisdom")
        client:buff("party4", 20217, 300):advance(0.5)
        client.said = {}
        letter = Addon.bar.letter
    end)

    it("whispers each paladin what is missing, by class where a greater blessing does it", function()
        assert.is_true(letter.frame.shown)
        assert.are.same(Addon.STATUS_COLORS.missing, letter.fill.color)
        client:run(letter.frame, "OnClick", "LeftButton")
        assert.are.same({
            {
                "[Lightsworn] I don't see PallyPower on you, so you can't see this yourself. Still missing: Might to Warrior",
                "WHISPER",
                BO,
            },
            { "[Lightsworn] Still missing: Kings to Wyn", "WHISPER", "Cy Moe" },
        }, client.said, "not to yourself")
    end)

    it("says it once, and again after a while", function()
        client:run(letter.frame, "OnClick", "LeftButton")
        client:run(letter.frame, "OnClick", "LeftButton")
        assert.are.equal(2, #client.said)
        assert.is_true(letter.icon.vertexColor[1] < 1, "dark")
        client:advance(61)
        assert.are.equal(1, letter.icon.vertexColor[1])
        client:run(letter.frame, "OnClick", "LeftButton")
        assert.are.equal(4, #client.said)
        assert.are.equal("[Lightsworn] Still missing: Might to Warrior", client.said[3][1], "explained once")
    end)

    it("shows what it will say, and tells only you with the right button", function()
        client:run(letter.frame, "OnEnter")
        local text = {}
        for _, line in ipairs(client.tooltipLines) do
            text[#text + 1] = line[1]
        end
        text = table.concat(text, "|")
        assert.is_truthy(text:find("Bo Lee: Might to Warrior|Cy Moe: Kings to Wyn", 1, true), text)
        client.printed = {}
        client:run(letter.frame, "OnClick", "RightButton")
        assert.are.same({}, client.said)
        assert.is_true(client:printedContains("Bo Lee: Might to Warrior"))
    end)

    it("is green with nothing to say, grey when buffs can't be read, and keeps quiet", function()
        client:buff("party3", 20217, 300)
        client:buff("party3", 19740, 300):buff("party4", 19740, 300):advance(0.5)
        assert.are.same(Addon.STATUS_COLORS.good, letter.fill.color)
        client:run(letter.frame, "OnEnter")
        client:run(letter.frame, "OnClick", "LeftButton")
        assert.are.same({}, client.said)
        Addon.buffs.Wyn = nil
        Addon:UpdateBar()
        assert.are.same(Addon.STATUS_COLORS.unknown, letter.fill.color)
    end)

    it("skips who is offline, and waits while the chat is closed", function()
        client.chatLocked = true
        client:run(letter.frame, "OnClick", "LeftButton")
        assert.are.same({}, client.said)
        client.chatLocked = false
        Addon.memberByName[BO].online = false
        client:run(letter.frame, "OnClick", "LeftButton")
        assert.are.equal(1, #client.said)
        assert.are.equal("Cy Moe", client.said[1][3])
    end)

    it("shows only where the options want it and there is another paladin", function()
        local height = Addon.bar.frame.height
        Addon.db.profile.barLetter = false
        Addon:ApplySettings()
        assert.is_false(letter.frame.shown)
        assert.are.equal(height - 20, Addon.bar.frame.height)
        Addon.db.profile.barLetter = true
        client:group({ { name = "Wyn", class = "WARRIOR" } }):advance(1)
        assert.is_false(letter.frame.shown)
        assert.are.same({}, client.errors)
    end)

    for _, locale in ipairs({ "enUS", "deDE", "esES", "frFR", "koKR", "ruRU" }) do
        it("fits its whispers in the game's 255 bytes, and explains itself only in the first: " .. locale, function()
            client = NewClient({ locale = locale }):login()
            Addon = client.Addon
            Addon.OfferStop = function() end
            local members = { { name = "Bo", surname = "Lee", class = "PALADIN" } }
            for i = 1, 30 do
                members[#members + 1] = { name = "Longfirstname" .. i, surname = "Longsurname", class = "WARRIOR" }
            end
            client:group(members, true):advance(16)
            Addon:ClearAll()
            for i, member in ipairs(Addon.members) do
                if member.class == "WARRIOR" then
                    Addon.plan.paladins[BO].overrides[member.name] = i % 2 == 0 and "might" or "wisdom"
                end
            end
            client.said = {}
            Addon:RemindOthers()
            client:advance(30)
            assert.is_true(#client.said > 1)
            local names = 0
            for i, said in ipairs(client.said) do
                assert.is_true(#said[1] <= 255)
                assert.are.equal(i == 1, said[1]:find("PallyPower", 1, true) ~= nil)
                names = names + select(2, said[1]:gsub("Longfirstname", ""))
            end
            assert.are.equal(30, names)
            assert.are.same({}, client.errors)
        end)
    end
end)
