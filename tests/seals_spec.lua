-- Who keeps which Judgement on the boss (Core/Seals.lua): handing the seals out, telling the group with the
-- messages of Sealed & Blessed, and your own on the bar.

local ME, BO, CY = "Aldo Dawn", "Bo Lee", "Cy Ray"
local LIGHT, WISDOM, CRUSADER, JUSTICE = 20165, 20166, 21082, 20164
local ALL = "H;1.0.0;0;wisdom,light,crusader,justice;"
local SELF = "SELF 101010nnnnnn@nnnnnnnnn"

local client, Addon

local function paladin(name, surname, fields)
    local member = { name = name, surname = surname, class = "PALADIN" }
    for key, value in pairs(fields or {}) do
        member[key] = value
    end
    return member
end

---What went to the group about seals since the last look.
local function sent()
    client:advance(2)
    local texts = {}
    for _, message in ipairs(client.sent) do
        if message[1] == "BLESSED1" then texts[#texts + 1] = message[2] end
    end
    wipe(client.sent)
    return texts
end

---A message from somebody's addon that knows seals.
local function hear(sender, text)
    client:receive(sender, text, "PARTY", "BLESSED1"):advance(0.5)
end

---You with every seal, Bo and Cy in a group, whose addons have spoken but not about seals.
local function start(opts, raid)
    opts = opts or {}
    opts.known = opts.known or { 19740, 465, LIGHT, WISDOM, CRUSADER, JUSTICE }
    client = NewClient(opts):login()
    Addon = client.Addon
    client:group({ paladin("Bo", "Lee"), paladin("Cy", "Ray"), { name = "Wyn", class = "WARRIOR" } }, raid)
    client:receive(BO, SELF):receive(CY, SELF):advance(6)
end

local function seals()
    local given = {}
    for name, one in pairs(Addon.plan.paladins) do
        given[name] = one.seal
    end
    return given
end

local function tooltipHas(text)
    for _, line in ipairs(client.tooltipLines) do
        if tostring(line[1]):find(text, 1, true) then return true end
    end
    return false
end

describe("handing out the seals", function()
    after_each(function()
        assert.are.same({}, client.errors)
    end)

    it("is done by Auto-assign, no seal twice, and by nobody else", function()
        start()
        client:advance(6)
        assert.are.same({}, seals())
        Addon:AutoAssignAll()
        local given, seen = seals(), {}
        for _, name in ipairs({ ME, BO, CY }) do
            seen[given[name]] = true
        end
        assert.are.same({ wisdom = true, light = true, crusader = true }, seen)
        Addon:Undo()
        assert.are.same({}, seals())
        Addon:Undo()
        assert.are.same(given, seals())
        Addon:ClearAll()
        assert.are.same({}, seals())
    end)

    it("leaves out the seal of who you may not change", function()
        start(nil, true)
        client.units.player.leader = false
        client:receive(BO, "FREEASSIGN NO"):advance(1)
        hear(BO, ALL .. "wisdom")
        Addon.me.free = false
        Addon:AutoAssignAll()
        assert.are.same({ [BO] = "wisdom", [ME] = "light" }, seals())
    end)

    it("leaves the only paladin the seal they have, and who doesn't want it as well", function()
        start()
        client:group({ { name = "Wyn", class = "WARRIOR" } }):advance(1)
        Addon:AutoAssignAll()
        assert.is_nil(Addon.me.seal)
        Addon:SetSeal(ME, "justice")
        Addon:AutoAssignAll()
        assert.are.equal("justice", Addon.me.seal)
        start()
        Addon.db.profile.seals = false
        Addon:AutoAssignAll()
        assert.are.same({}, seals())
    end)

    it("begins with the one of the options", function()
        start({ known = { 19740, LIGHT, WISDOM, JUSTICE } })
        client:group({ paladin("Bo", "Lee") })
        hear(BO, "H;1.0.0;0;light;-")
        Addon.db.profile.wishes.seal = "justice"
        Addon:AutoAssignAll()
        assert.are.same({ [ME] = "justice", [BO] = "light" }, seals())
    end)

    it("takes only what somebody knows", function()
        start({ known = { 19740, LIGHT } })
        assert.is_false(Addon:SetSeal(ME, "wisdom"))
        assert.is_true(Addon:SetSeal(ME, "light"))
        Addon:CycleSeal(ME, 1)
        assert.is_nil(Addon.me.seal)
        Addon:CycleSeal(ME, 1)
        assert.are.equal("light", Addon.me.seal)
    end)

    it("goes by the level of who doesn't say what they know", function()
        client = NewClient():login()
        Addon = client.Addon
        client:group({ paladin("Bo", "Lee", { level = 32 }) }):advance(16)
        local bo = Addon.plan.paladins[BO]
        assert.is_not_nil(bo.seals.light)
        assert.is_not_nil(bo.seals.justice)
        assert.is_nil(bo.seals.wisdom)
        hear(BO, "H;1.0.0;0;crusader,moon;crusader")
        assert.are.same({ "crusader" }, { next(bo.seals), nil })
        assert.is_nil(next(bo.seals, "crusader"))
        client:advance(16)
        assert.is_nil(bo.seals.light, "their addon knows better")
    end)
end)

describe("the messages about seals", function()
    after_each(function()
        assert.are.same({}, client.errors)
    end)

    it("say yours on joining, and when somebody asks", function()
        start()
        local texts = sent()
        assert.are.same({ "H;Lightwork;0;wisdom,light,crusader,justice;-", "R" }, texts)
        Addon:SetSeal(ME, "wisdom")
        assert.are.same({ "J;Aldo Dawn;wisdom" }, sent())
        hear(BO, "R")
        assert.are.same({ "H;Lightwork;0;wisdom,light,crusader,justice;wisdom" }, sent())
        Addon:SetSeal(ME, nil)
        assert.are.same({ "J;Aldo Dawn;-" }, sent())
    end)

    it("say them again after you learned one", function()
        start({ known = { 19740, LIGHT } })
        sent()
        client.known[WISDOM] = true
        client:fire("SPELLS_CHANGED")
        assert.are.same({ "H;Lightwork;0;wisdom,light;-" }, sent())
    end)

    it("wait while the game keeps addons out of the chat", function()
        start()
        sent()
        client.chatLocked = true
        Addon:SetSeal(ME, "light")
        assert.are.same({}, sent())
        client.chatLocked = false
        client:fire("ADDON_RESTRICTION_STATE_CHANGED")
        assert.are.same({ "J;Aldo Dawn;light" }, sent())
    end)

    it("are taken from who may, and told you in the chat", function()
        start(nil, true)
        client.units.player.leader = false
        client.units.raid2.leader = true
        client:fire("PARTY_LEADER_CHANGED"):advance(15)
        hear(CY, "J;Aldo Dawn;light")
        assert.is_nil(Addon.me.seal, "Cy leads nobody")
        hear(BO, "J;Aldo Dawn;light")
        assert.are.equal("light", Addon.me.seal)
        assert.are.equal("light", Addon.db.char.seal)
        client:advance(4)
        assert.is_true(client:printedContains("Bo changed your part: Judgement of Light on the boss"))
        hear(BO, "J;Aldo Dawn;-")
        client:advance(4)
        assert.is_nil(Addon.me.seal)
        assert.is_true(client:printedContains("no Judgement"))
        hear(CY, "J;Cy Ray;justice")
        assert.are.equal("justice", Addon.plan.paladins[CY].seal)
    end)

    it("that are odd change nothing, nor do those of other classes", function()
        start()
        for _, text in ipairs({ "J;Aldo Dawn;moon", "J;Nobody;light", "J", "X;1", "", "J;Wyn;light" }) do
            hear(BO, text)
        end
        hear("Wyn", "H;1.0.0;11650;;-")
        hear("Stranger", ALL .. "light")
        assert.are.same({}, seals())
        assert.is_nil(Addon.plan.paladins.Wyn)
    end)

    it("from the leader say what who has no such addon was given", function()
        start()
        Addon:SetSeal(BO, "light")
        hear(CY, ALL .. "wisdom")
        sent()
        hear(CY, "R")
        assert.are.same({ "J;Bo Lee;light", "H;Lightwork;0;wisdom,light,crusader,justice;-" }, sent())
    end)

    it("go as a whisper to who has an addon without seals", function()
        start()
        Addon.OfferStop = function() end
        assert.is_false(Addon:HasNews())
        Addon:SetSeal(BO, "light")
        Addon:SetBlessing(BO, "WARRIOR", "might")
        assert.is_true(Addon:HasNews())
        Addon:WhisperNews()
        client:advance(1)
        assert.are.equal(1, #client.said)
        assert.are.same({ "[Lightwork] Please give: Judgement of Light on the boss", "WHISPER", BO }, client.said[1])
        assert.is_false(Addon:HasNews())
        hear(BO, ALL .. "wisdom")
        assert.is_false(Addon:HasNews())
        -- Who asks hears all of it.
        Addon:SetSeal(CY, "wisdom")
        client:fire("CHAT_MSG_WHISPER", "!bless", CY):advance(1)
        assert.is_false(Addon:HasNews())
        assert.is_not_nil(client.said[2][1]:find("Judgement of Wisdom", 1, true))
    end)
end)

describe("the seals that were handed out", function()
    after_each(function()
        assert.are.same({}, client.errors)
    end)

    it("stay when their other addon speaks late, and go with a CLEAR", function()
        client = NewClient():login()
        Addon = client.Addon
        client:group({ paladin("Bo", "Lee") }):advance(16)
        Addon:SetSeal(BO, "light")
        client:receive(BO, SELF):advance(1)
        assert.are.equal("light", Addon.plan.paladins[BO].seal)
        Addon:SetSeal(ME, nil)
        client:receive(BO, "CLEAR SKIP"):advance(1)
        assert.are.equal("light", Addon.plan.paladins[BO].seal)
        client:receive(BO, "CLEAR"):advance(1)
        assert.is_nil(Addon.plan.paladins[BO].seal)
    end)

    it("come back after a reload", function()
        start()
        Addon:SetSeal(ME, "wisdom")
        Addon:SetSeal(BO, "light")
        client:logout()
        client = NewClient({ saved = Saved(), known = { 19740, LIGHT, WISDOM } }):login(true)
        Addon = client.Addon
        client:group({ paladin("Bo", "Lee") })
        client:receive(BO, SELF):advance(16)
        assert.are.same({ [ME] = "wisdom", [BO] = "light" }, seals())
    end)

    it("come back too for who has no addon at all", function()
        client = NewClient():login()
        Addon = client.Addon
        client:group({ paladin("Bo", "Lee") }):advance(16)
        Addon:SetSeal(BO, "light")
        client:logout()
        client = NewClient({ saved = Saved() }):login(true)
        Addon = client.Addon
        client:group({ paladin("Bo", "Lee") }):advance(21)
        assert.are.equal("light", Addon.plan.paladins[BO].seal)
    end)

    it("don't stand in the way of blessings after a reload, and are those their own addon tells", function()
        start({ known = { 19740, LIGHT } })
        client:group({ paladin("Bo", "Lee"), { name = "Wyn", class = "WARRIOR" } })
        Addon.plan.paladins[BO].heard = false
        Addon:SetBlessing(BO, "WARRIOR", "might")
        Addon:SetSeal(BO, "light")
        client:logout()
        client = NewClient({ saved = Saved() }):login(true)
        Addon = client.Addon
        client:group({ paladin("Bo", "Lee"), { name = "Wyn", class = "WARRIOR" } })
        hear(BO, ALL .. "wisdom")
        client:advance(20)
        local bo = Addon.plan.paladins[BO]
        assert.are.equal("might", bo.assign.WARRIOR)
        assert.are.equal("wisdom", bo.seal)
    end)

    it("are in a setup, also as text", function()
        start()
        Addon:SetSeal(BO, "light")
        Addon:SaveSetup("Raid")
        Addon:SetSeal(BO, nil)
        Addon:LoadSetup("Raid")
        assert.are.equal("light", Addon.plan.paladins[BO].seal)
        local text = Addon:SetupAsText("Raid")
        assert.are.equal("SETUP2;", text:sub(1, 7))
        Addon:DeleteSetup("Raid")
        Addon:AddSetupText(text)
        assert.are.equal("light", Addon.db.global.setups.Raid[BO].seal)
        -- Without seals the text is one that older versions read too.
        Addon:ClearAll()
        Addon:SaveSetup("Bare")
        assert.are.equal("SETUP1;", Addon:SetupAsText("Bare"):sub(1, 7))
        Addon:AddSetupText("SETUP2;Odd;Bo Lee;devotion;;;moon;end;")
        assert.is_nil(Addon.db.global.setups.Odd[BO].seal)
        assert.are.equal("devotion", Addon.db.global.setups.Odd[BO].aura)
    end)

    it("that somebody can't take from a setup are said", function()
        start()
        Addon:SetSeal(BO, "light")
        Addon:SaveSetup("Raid")
        hear(BO, "H;1.0.0;0;wisdom;-")
        Addon:LoadSetup("Raid")
        assert.is_nil(Addon.plan.paladins[BO].seal)
        assert.is_true(client:printedContains("Bo Lee can't give: Judgement of Light on the boss"))
    end)

    it("are kept as the last group's", function()
        start()
        Addon:SetSeal(BO, "light")
        client:logout()
        assert.are.equal("light", Addon.db.char.last[BO].seal)
    end)
end)

describe("the seals in the window", function()
    local chip
    before_each(function()
        start()
        client:slash("")
        for _, one in ipairs(Addon.window.chips) do
            if one.name == BO then chip = one end
        end
    end)
    after_each(function()
        assert.are.same({}, client.errors)
    end)

    it("are beside the aura: a menu, the mouse wheel, and red when somebody else has the same", function()
        client:run(chip.seal.frame, "OnClick")
        client:pick("Judgement of Light")
        client:advance(1)
        assert.are.equal("light", Addon.plan.paladins[BO].seal)
        assert.are.equal(135000 + LIGHT, chip.seal.icon.texture)
        assert.is_false(chip.seal.conflict:IsShown())
        Addon:SetSeal(ME, "light")
        client:advance(1)
        assert.is_true(chip.seal.conflict:IsShown())
        client:run(chip.seal.frame, "OnEnter")
        assert.is_true(tooltipHas("Judgement of Light"))
        assert.is_true(tooltipHas("same"))
        assert.is_true(tooltipHas("doesn't show seals"))
        client:run(chip.seal.frame, "OnMouseWheel", -1)
        client:advance(1)
        assert.are.equal("crusader", Addon.plan.paladins[BO].seal)
        client:run(chip.seal.frame, "OnClick")
        assert.is_true(client.menu[4].isSelected())
        client:pick("None")
        client:advance(1)
        assert.is_nil(Addon.plan.paladins[BO].seal)
        client:run(chip.seal.frame, "OnEnter")
        assert.is_true(tooltipHas("No Judgement"))
    end)

    it("are not there when you don't want them", function()
        assert.is_true(chip.seal.frame:IsShown())
        Addon.db.profile.seals = false
        Addon:UpdateMatrix()
        assert.is_false(chip.seal.frame:IsShown())
    end)
end)

describe("your own seal on the bar", function()
    after_each(function()
        assert.are.same({}, client.errors)
    end)

    for look, find in pairs({
        complete = function(bar)
            return bar.own.seal
        end,
        pallypower = function(bar)
            return bar.pally.seal
        end,
        slim = function(bar)
            return Addon.ownBar.squares.seal
        end,
    }) do
        it("is a click that casts it, in the look " .. look, function()
            start({ barLook = look })
            local button = find(Addon.bar)
            assert.is_false(button.frame:IsShown())
            local width, height = Addon.bar.frame:GetSize()
            Addon:SetSeal(ME, "light")
            client:advance(1)
            assert.is_true(button.frame:IsShown())
            assert.are.equal("Seal of Light", button.frame.attributes.spell1)
            assert.are.equal(135000 + LIGHT, button.icon.texture)
            -- The complete look is as wide as its classes already.
            local grows = Addon.bar.frame:GetWidth() > width or Addon.bar.frame:GetHeight() > height
            assert.are.equal(look ~= "complete", grows)
            client:run(button.frame, "OnEnter")
            assert.is_true(tooltipHas("Judgement of Light"))
            Addon.db.profile.seals = false
            Addon:QueueRefresh()
            client:advance(1)
            assert.is_false(button.frame:IsShown())
        end)
    end
end)
