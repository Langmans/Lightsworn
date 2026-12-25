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
        assert.are.same(
            { "Party: everyone", "Party: only those without an addon", "Only you see it: who misses what" },
            menu()
        )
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
            "Only you see it: who misses what",
        }, menu())
        client:pick("Raid Warning: everyone")
        assert.are.equal("RAID_WARNING", client.said[1][2])
        client.units.player.leader = false
        assert.are.equal(3, #menu())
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
