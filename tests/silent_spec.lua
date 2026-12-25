-- Paladins without an addon (Core/Silent.lua): found by their silence, in the plan with what their
-- level lets them give, and told their part by whisper.

local ME, BO = "Aldo Dawn", "Bo Lee"

local function bo(fields)
    local member = { name = "Bo", surname = "Lee", class = "PALADIN" }
    for key, value in pairs(fields or {}) do
        member[key] = value
    end
    return member
end
local function war(name)
    return { name = name or "Wyn", class = "WARRIOR" }
end

---Long enough for a silent paladin to be taken for one without an addon.
local function wait(client)
    client:advance(16)
    client:takeSent()
end

---A group in which Bo says nothing.
local function start(opts, fields)
    local client = NewClient(opts):login()
    client:group({ bo(fields), war("Wyn"), { name = "Pim", class = "PRIEST" } })
    wait(client)
    client.Addon.OfferStop = function() end -- has its own specs
    return client, client.Addon
end

local function ranks(known)
    local out = {}
    for key, spell in pairs(known) do
        out[key] = spell.rank
    end
    return out
end

describe("a paladin without an addon", function()
    it("is in the plan after some ten silent seconds, with what their level gives", function()
        local client = NewClient():login():group({ bo({ level = 25 }) })
        local plan = client.Addon.plan
        client:advance(8)
        assert.are.same({ ME }, plan:Names())
        client:advance(8)
        assert.are.same({ ME, BO }, plan:Names())
        local paladin = plan.paladins[BO]
        assert.is_false(paladin.heard)
        assert.are.same({ might = 3, wisdom = 2, kings = 1 }, ranks(paladin.known))
        assert.are.same({ devotion = 3, retribution = 1, concentration = 1 }, ranks(paladin.auras))
        client.units.party1.level = 34
        client:advance(6)
        assert.are.equal(3, paladin.known.wisdom.rank, "learns as they level")
        client.units.party1.level = -1
        client:advance(6)
        assert.are.equal(7, paladin.known.might.rank, "a level the game doesn't show")
    end)

    it("is no more once their addon speaks, with what it says", function()
        local client, Addon = start()
        Addon:SetBlessing(BO, "WARRIOR", "kings")
        Addon:SetAura(BO, "devotion")
        client:receive(BO, "SELF nn2010nnnnnn@n2nnnnnnn")
        local paladin = Addon.plan.paladins[BO]
        assert.is_true(paladin.heard)
        assert.are.same({ might = 2, kings = 1 }, ranks(paladin.known))
        assert.are.same({ ROGUE = "might" }, paladin.assign)
        assert.are.same({}, paladin.auras)
        assert.is_nil(paladin.aura)
        client:advance(20)
        assert.is_nil(paladin.known.wisdom)
    end)

    it("is not called so while offline, in the game's own groups, or while the chat is shut", function()
        local client = NewClient():login():group({ bo({ offline = true }) })
        local plan = client.Addon.plan
        client:advance(20)
        assert.are.same({ ME }, plan:Names())
        client.units.party1.offline = false
        client.chatLocked = true
        client:advance(20)
        assert.are.same({ ME }, plan:Names())
        client.chatLocked, client.instanceGroup = false, true
        client:advance(20)
        assert.are.same({ ME }, plan:Names())
        client.instanceGroup = false
        client:advance(8)
        assert.are.same({ ME }, plan:Names(), "counted from here")
        client:advance(8)
        assert.are.same({ ME, BO }, plan:Names())
        client:group({ war() })
        assert.are.same({ ME }, plan:Names())
        client:advance(6):group({ bo() }):advance(8)
        assert.are.same({ ME }, plan:Names(), "back again: counted anew")
    end)

    it("Era: has no talent blessing until somebody has it from them", function()
        local client, Addon = start({ era = true })
        local known = Addon.plan.paladins["Bo-Lee"].known
        assert.is_nil(known.kings)
        assert.is_nil(known.sanctuary)
        assert.are.equal(1, known.salvation.rank)
        assert.is_nil(Addon.plan.paladins["Bo-Lee"].auras.sanctity)
        client.units.party2.sources = { [20914] = "party1" }
        client:buff("party2", 20914, 300):advance(6)
        assert.are.equal(4, known.sanctuary.rank)
        client.units.party2.sources[20217] = "player"
        client:buff("party2", 20217, 300)
        assert.is_nil(known.kings, "that one is yours")
    end)

    it("gets a part from the automatic assignment, after who has an addon among equals", function()
        local _, Addon = start()
        Addon:AutoAssignAll()
        assert.are.equal("kings", Addon.me.assign.WARRIOR)
        assert.are.equal("might", Addon.plan.paladins[BO].assign.WARRIOR, "the higher rank")
        assert.are.equal("devotion", Addon.plan.paladins[BO].aura)
    end)

    it("keeps the aura they run when you are not the leader: you get another", function()
        local client, Addon = start({ known = { 19740, 465, 7294 } })
        client.units.party1.sources = { [465] = "party1" }
        client:buff("party1", 465, 0):advance(1)
        client.units.player.leader = false
        Addon:AutoAssignAll()
        assert.are.equal("retribution", Addon.me.aura)
        assert.is_nil(Addon.plan.paladins[BO].aura, "seen, not assigned")
    end)

    it("the leader tells who asks what they were given: nobody else does", function()
        local client, Addon = start()
        Addon:SetBlessing(BO, "WARRIOR", "kings")
        Addon:SetAura(BO, "devotion")
        Addon:SetOverride(BO, Addon.memberByName.Pim, "might")
        client:takeSent()
        client:receive("Wyn", "REQ")
        local sent = client:takeSent()
        assert.are.equal("PASSIGN Bo Lee@3nnnnnnnn", sent[1])
        assert.are.equal("AASSIGN Bo Lee 1", sent[2])
        assert.are.equal("NASSIGN Bo_Lee 3 Pim 2", sent[3])
        client.units.player.leader = false
        client:receive("Wyn", "REQ")
        assert.are.equal(3, #client:takeSent(), "only about yourself")
    end)
end)

describe("the whisper to a paladin without an addon", function()
    local client, Addon, button
    before_each(function()
        client, Addon = start()
        client:slash("")
        button = Addon.window.buttons.whisper
    end)
    local function press()
        wipe(client.said)
        client:run(button, "OnClick")
        return client.said
    end

    it("says what they give, in one line, at the press of a button", function()
        assert.is_false(button.shown, "nothing to say yet")
        Addon:SetBlessing(BO, "WARRIOR", "might")
        Addon:SetBlessing(BO, "PALADIN", "might")
        Addon:SetBlessing(BO, "PRIEST", "wisdom")
        Addon:SetBlessing(BO, "MAGE", "wisdom")
        Addon:SetOverride(BO, Addon.memberByName.Wyn, "kings")
        Addon:SetAura(BO, "devotion")
        client:advance(0.5)
        assert.are.same({}, client.said, "not by itself")
        assert.is_true(button.shown)
        local text =
            "[Lightsworn] Please give: Might to Warrior, Paladin; Wisdom to Priest; Kings to Wyn; Devotion Aura"
        client:run(button, "OnEnter")
        assert.are.same({ { "Whisper" }, { BO }, { text } }, { unpack(client.tooltipLines, 1, 3) })
        assert.are.same({ { text, "WHISPER", BO } }, press())
        assert.is_false(button.shown, "told")
        assert.is_false(GameTooltip.shown)
    end)

    it("goes out again only when there is something new", function()
        Addon:SetBlessing(BO, "WARRIOR", "might")
        client:advance(0.5)
        assert.are.equal(1, #press())
        Addon:SetBlessing(BO, "WARRIOR", nil)
        client:advance(0.5)
        assert.is_false(button.shown, "nothing to give")
        Addon:SetBlessing(BO, "WARRIOR", "might")
        client:advance(0.5)
        assert.is_false(button.shown, "they know")
        Addon:SetBlessing(BO, "WARRIOR", "kings")
        client:advance(0.5)
        assert.is_true(button.shown)
        assert.are.equal("[Lightsworn] Please give: Kings to Warrior", press()[1][1])
        client:group({ war() }):advance(6)
        client:group({ bo(), war() })
        wait(client)
        Addon:SetBlessing(BO, "WARRIOR", "kings")
        client:advance(0.5)
        assert.is_true(button.shown, "came back without remembering")
    end)

    describe("by itself", function()
        local TEXT = "[Lightsworn] Please give: Might to Warrior"
        before_each(function()
            Addon.db.profile.autoWhisper = true
        end)

        it("goes out ten seconds after your last change, and the button counts", function()
            Addon:SetBlessing(BO, "WARRIOR", "kings")
            client:advance(0.5)
            assert.are.equal("Whisper (10)", button.text)
            client:advance(4)
            assert.are.equal("Whisper (6)", button.text)
            Addon:SetBlessing(BO, "WARRIOR", "might")
            client:advance(9.5)
            assert.are.equal("Whisper (1)", button.text)
            assert.are.same({}, client.said)
            client:advance(1)
            assert.are.same({ { TEXT, "WHISPER", BO } }, client.said)
            assert.is_false(button.shown)
            client:advance(30)
            assert.are.equal(1, #client.said, "once")
        end)

        it("is done when the button is pressed before", function()
            Addon:SetBlessing(BO, "WARRIOR", "might")
            client:advance(3)
            assert.are.equal(1, #press())
            Addon.db.profile.autoWhisper = false
            Addon:SetBlessing(BO, "WARRIOR", "kings")
            client:advance(0.5)
            assert.are.equal("Whisper", button.text)
            client:advance(20)
            assert.are.equal(1, #client.said)
        end)

        it("waits as long as the options say, and stops when they switch it off", function()
            Addon.db.profile.whisperDelay = 20
            Addon:SetBlessing(BO, "WARRIOR", "might")
            client:advance(15)
            assert.are.equal("Whisper (5)", button.text)
            Addon.db.profile.autoWhisper = false
            client:advance(1)
            assert.are.equal("Whisper", button.text)
            client:advance(20)
            assert.are.same({}, client.said)
        end)

        it("waits for the chat to open", function()
            Addon:SetBlessing(BO, "WARRIOR", "might")
            client.chatLocked = true
            client:advance(20)
            assert.are.same({}, client.said)
            client.chatLocked = false
            client:advance(2)
            assert.are.equal(1, #client.said)
        end)

        it("leaves somebody else's change to them", function()
            Addon.plan.paladins[BO].assign.WARRIOR = "might"
            Addon:PlanChanged(true)
            client:advance(20)
            assert.is_true(button.shown)
            assert.are.equal("Whisper", button.text)
            assert.are.same({}, client.said)
        end)
    end)

    it("is the leader's to send, to who is online and while the chat is open", function()
        Addon:SetBlessing(BO, "WARRIOR", "might")
        client:advance(0.5)
        client.chatLocked = true
        client:advance(6)
        assert.is_false(button.shown)
        client.chatLocked = false
        client:fire("ADDON_RESTRICTION_STATE_CHANGED"):advance(0.5)
        assert.is_true(button.shown)
        client.units.party1.offline = true
        client:advance(6)
        assert.is_false(button.shown)
        client.units.party1.offline = false
        client:advance(6)
        assert.is_true(button.shown)
        client.units.player.leader = false
        client:fire("PARTY_LEADER_CHANGED"):advance(1)
        assert.is_false(button.shown)
    end)

    it("is for nobody with an addon", function()
        client:receive(BO, "SELF nn2010nnnnnn@nnnnnnnnn")
        Addon:SetBlessing(BO, "WARRIOR", "might")
        client:advance(0.5)
        assert.is_false(button.shown)
    end)

    it("takes a second line when one has no room", function()
        local members = { bo() }
        for i = 1, 20 do
            members[#members + 1] = war(("Wolfgangus%d"):format(i))
        end
        client:group(members, true)
        wait(client)
        for i = 1, 20 do
            Addon:SetOverride(BO, Addon.memberByName["Wolfgangus" .. i], "might")
        end
        client:advance(0.5)
        local said = press()
        assert.are.equal(2, #said)
        local names = 0
        for _, line in ipairs(said) do
            assert.is_true(#line[1] <= 255)
            assert.are.equal("[Lightsworn] Please give: Might to Wolfgangus", line[1]:sub(1, 45))
            names = names + select(2, line[1]:gsub("Wolfgangus", ""))
        end
        assert.are.equal(20, names)
    end)

    it("their chip says they have no addon, its tooltip that it is a guess", function()
        local chip = Addon.window.chips[2]
        assert.are.equal("no addon", chip.talents.text)
        client:run(chip.frame, "OnEnter")
        local text = {}
        for _, line in ipairs(client.tooltipLines) do
            text[#text + 1] = line[1]
        end
        text = table.concat(text, "\n")
        assert.is_truthy(text:find("from their level", 1, true))
        assert.is_nil(text:find("Symbols of Kings", 1, true))
        client:receive(BO, "SELF nn2010nnnnnn@nnnnnnnnn")
        assert.are.equal("", chip.talents.text)
    end)
end)

describe("a paladin without an addon, after a reload", function()
    local client, Addon

    ---@return table[]
    local function group()
        return { bo(), war("Wyn"), { name = "Pim", class = "PRIEST" } }
    end
    ---Bo's part given and whispered, then the game's interface loaded anew.
    ---@param isReload boolean false for logging out and in
    local function reload(isReload)
        client:logout()
        client = NewClient({ saved = Saved() }):login(isReload)
        Addon = client.Addon
        Addon.OfferStop = function() end
    end
    local function part()
        local theirs = Addon.plan.paladins[BO]
        return theirs and { theirs.assign.WARRIOR, theirs.assign.PRIEST, theirs.overrides.Wyn, theirs.aura }
    end

    before_each(function()
        client, Addon = start()
        Addon.db.profile.autoWhisper = true
        Addon.plan.paladins[BO].known.sanctuary = { rank = 1, talent = 0 }
        Addon:SetBlessing(BO, "WARRIOR", "might")
        Addon:SetBlessing(BO, "PRIEST", "sanctuary")
        Addon:SetOverride(BO, Addon.memberByName.Wyn, "wisdom")
        Addon:SetAura(BO, "devotion")
        client:advance(61)
        assert.is_true(#client.said > 0, "told")
    end)

    it("has the same part again by itself, is not told it twice, and the group hears it", function()
        reload(true)
        client:group(group()):advance(4)
        assert.is_nil(part())
        client:advance(12)
        assert.are.same({ "might", "sanctuary", "wisdom", "devotion" }, part())
        client:advance(61)
        assert.are.same({}, client.said)
        assert.is_true(table.concat(client:takeSent(), "\n"):find("PASSIGN " .. BO, 1, true) ~= nil)
        Addon:SetBlessing(BO, "WARRIOR", "kings")
        client:advance(61)
        assert.is_true(#client.said > 0, "what is new is told")
        assert.are.same({}, client.errors)
    end)

    it("has it after a second reload that came too soon", function()
        reload(true)
        client:group(group()):advance(4)
        reload(true)
        client:group(group()):advance(16)
        assert.are.same({ "might", "sanctuary", "wisdom", "devotion" }, part())
    end)

    it("has none after a login, in another group, or once you cleared all", function()
        reload(false)
        client:group(group()):advance(16)
        assert.are.same({}, part())
        for _, act in ipairs({
            function()
                client:group({}):advance(1)
                client:group(group())
            end,
            function()
                Addon:ClearAll()
            end,
        }) do
            Addon:SetBlessing(BO, "WARRIOR", "might")
            reload(true)
            client:group(group()):advance(4)
            act()
            client:advance(16)
            assert.are.same({}, part())
        end
    end)

    it("keeps what somebody else gave them meanwhile", function()
        reload(true)
        client:group(group()):advance(4)
        Addon.plan:Paladin(BO).aura = "retribution"
        client:advance(16)
        assert.are.same({ nil, nil, nil, "retribution" }, part())
    end)

    it("is left to the leader when that is not you", function()
        reload(true)
        client:group(group()):advance(4)
        Addon.CanEdit = function(_, name)
            return name == ME
        end
        client:advance(16)
        assert.are.same({}, part())
    end)
end)
