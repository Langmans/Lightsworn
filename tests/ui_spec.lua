-- The window (UI/Matrix.lua), the bar (UI/Bar.lua), what they share (UI/Common.lua) and their look
-- (UI/Skin.lua), through the frames a player clicks.

local ME, BO = "Aldo Dawn", "Bo Lee"

local function bo()
    return { name = "Bo", surname = "Lee", class = "PALADIN" }
end
local function war(name, fields)
    local member = { name = name or "Wyn", class = "WARRIOR" }
    for key, value in pairs(fields or {}) do
        member[key] = value
    end
    return member
end

---The row of a class, or of a player, in the window or the bar.
local function row(frame, name)
    for _, candidate in ipairs(frame.rows) do
        local member = candidate.member
        if candidate.frame.shown and (member and member.name or not member and candidate.class) == name then
            return candidate
        end
    end
end

---The cell of a blessing in a row.
local function cell(frame, name, key)
    for _, candidate in ipairs(assert(row(frame, name), "no row " .. name).cells) do
        if candidate.frame.shown and candidate.key == key then return candidate end
    end
end

local function tooltipHas(client, left, right)
    for _, line in ipairs(client.tooltipLines) do
        if line[1] and line[1]:find(left, 1, true) and (not right or line[2] == right) then return true end
    end
    return false
end

local function start(opts)
    local client = NewClient(opts):login()
    client:group({ bo(), war("Wyn"), war("Xan") })
    client:receive(BO, "SELF nn7510nnnnnn@nnnnnnnnn"):receive(BO, "ASELF 70nnnnnnnnnnnn@1")
    client:takeSent()
    return client, client.Addon
end

describe("the window", function()
    local client, Addon, window
    before_each(function()
        client, Addon = start()
        client:slash("")
        window = Addon.window
    end)

    it("opens and closes with the command and its button, and Escape closes it", function()
        assert.is_true(window.frame.shown)
        client:slash("", "lw")
        assert.is_false(window.frame.shown)
        client:slash("")
        client:run(window.close, "OnClick")
        assert.is_false(window.frame.shown)
        -- LibShowMe's guide comes first.
        assert.are.equal("LightworkWindow", UISpecialFrames[2])
    end)

    it("has a row per class in the group and a column per blessing", function()
        assert.is_table(row(window, "PALADIN"))
        assert.are.equal("Warrior (2)", row(window, "WARRIOR").label.text)
        assert.is_nil(row(window, "MAGE"))
        assert.is_table(cell(window, "WARRIOR", "kings"))
        assert.are.equal("Kings", window.headers[3].label.text)
        client:group({ bo() })
        assert.is_nil(row(window, "WARRIOR"))
    end)

    it("a cell shows who gives it, how many have it and the first to run out", function()
        local might = cell(window, "WARRIOR", "might")
        assert.are.equal("", might.who.text)
        Addon:SetBlessing(BO, "WARRIOR", "might")
        client:advance(0.5)
        assert.are.equal("Bo", might.who.text)
        assert.are.equal("0/2", might.count.text)
        assert.are.same(Addon.STATUS_COLORS.missing, might.fill.color)
        client:buff("party2", 19740, 600)
        assert.are.equal("1/2", might.count.text)
        client:buff("party3", 19740, 60)
        assert.are.equal("59s", might.count.text)
        assert.are.same(Addon.STATUS_COLORS.good, might.fill.color)
        client:buff("party2", 19740, 0):buff("party3", 19740, 0)
        assert.are.equal("2/2", might.count.text, "without an end there is no time")
        client:receive(BO, "ASSIGN Bo Lee 1 2")
        Addon.me.assign.WARRIOR = "might"
        client:advance(6)
        assert.are.equal("Aldo +1", might.who.text, "one too many")
    end)

    it("assigns through the cell's menu, wheel and right-click", function()
        local kings = cell(window, "WARRIOR", "kings")
        client:run(kings.frame, "OnClick", "LeftButton")
        assert.are.equal("Kings: Warrior", client.menu[1].text)
        assert.is_true(client.menu[4].isSelected(), "None")
        assert.is_false(client.menu[2].isSelected())
        client:pick(ME)
        assert.are.equal("kings", Addon.me.assign.WARRIOR)
        client:run(kings.frame, "OnMouseWheel", -1)
        assert.are.equal("Bo", kings.who.text)
        client:run(kings.frame, "OnClick", "RightButton")
        assert.are.equal("", kings.who.text)
        client:run(kings.frame, "OnClick", "LeftButton"):pick(BO):pick("None")
        assert.are.equal("", kings.who.text)
    end)

    it("assigns by dragging a paladin onto a cell", function()
        local chip = window.chips[1]
        assert.are.equal(ME, chip.name)
        client:run(chip.frame, "OnDragStart")
        assert.is_true(window.ghost.frame.shown)
        client.cursor = { 50, 60 }
        client:nextFrame()
        client.mouseOver = cell(window, "WARRIOR", "kings").frame
        client:run(chip.frame, "OnDragStop")
        assert.is_false(window.ghost.frame.shown)
        assert.are.equal("kings", Addon.me.assign.WARRIOR)
        client:run(chip.frame, "OnDragStart")
        client.mouseOver = nil
        client:run(chip.frame, "OnDragStop")
        assert.are.equal("kings", Addon.me.assign.WARRIOR)
    end)

    it("folds out a class to give one player something else", function()
        Addon:SetBlessing(ME, "WARRIOR", "kings")
        client:run(row(window, "WARRIOR").frame, "OnClick")
        assert.are.equal("  Wyn", row(window, "Wyn").label.text)
        local might = cell(window, "Wyn", "might")
        client:run(might.frame, "OnClick", "LeftButton")
        assert.are.equal("Might for Wyn", client.menu[1].text)
        client:pick(ME)
        assert.are.equal("might", Addon.me.overrides.Wyn)
        assert.are.equal("Aldo", might.who.text)
        assert.is_true(cell(window, "WARRIOR", "might").corner.shown)
        assert.is_false(cell(window, "WARRIOR", "wisdom").corner.shown)
        client:run(might.frame, "OnClick", "LeftButton")
        assert.is_true(client.menu[2].isSelected())
        client:pick("As the rest of the class")
        assert.is_nil(Addon.me.overrides.Wyn)
        Addon:SetOverride(ME, Addon.memberByName.Wyn, "might")
        client:run(might.frame, "OnClick", "RightButton")
        assert.is_nil(Addon.me.overrides.Wyn)
        client:run(might.frame, "OnMouseWheel", 1)
        assert.is_nil(Addon.me.overrides.Wyn, "the wheel is for classes")
        client:run(window.chips[1].frame, "OnDragStart")
        client.mouseOver = might.frame
        client:run(window.chips[1].frame, "OnDragStop")
        assert.are.equal("might", Addon.me.overrides.Wyn)
        client:run(row(window, "WARRIOR").frame, "OnClick")
        assert.is_nil(row(window, "Wyn"))
    end)

    it("asks at a player's name what they always get, which Auto-assign keeps to", function()
        client:run(row(window, "WARRIOR").frame, "OnClick", "LeftButton")
        local wyn = row(window, "Wyn")
        client:run(wyn.frame, "OnEnter")
        assert.is_true(tooltipHas(client, "Click: choose what this player always gets"))
        client:run(wyn.frame, "OnClick", "LeftButton")
        assert.are.equal("Wyn always gets", client.menu[1].text)
        assert.is_true(client.menu[#client.menu].isSelected(), "nothing special")
        client:pick("Wisdom")
        assert.are.equal("wisdom", Addon.db.profile.wishes.players.Wyn)
        local icon = row(window, "Wyn").icon
        assert.is_true(icon.shown)
        assert.are.equal(Addon.GiftIcon(Addon.blessingDefs.wisdom), icon.texture, "its icon before the name")
        Addon:AutoAssignAll()
        local given
        for _, paladin in pairs(Addon.plan.paladins) do
            given = given or Addon.plan.BlessingFor(paladin, Addon.memberByName.Wyn) == "wisdom"
        end
        assert.is_true(given)
        client:run(wyn.frame, "OnClick", "LeftButton")
        assert.is_true(client.menu[3].isSelected())
        client:pick("Nothing special")
        assert.is_nil(Addon.db.profile.wishes.players.Wyn)
        assert.is_false(row(window, "Wyn").icon.shown)
        client.menu = nil
        Addon.db.profile.wishes.single = false
        client:run(wyn.frame, "OnClick", "LeftButton")
        assert.is_nil(client.menu, "without blessings for single players")
        client:run(wyn.frame, "OnEnter")
        assert.is_true(tooltipHas(client, "Blessings for single players are off in the options."))
        client:run(row(window, "WARRIOR").frame, "OnClick", "LeftButton")
        assert.are.same({}, client.errors)
    end)

    it("blessings for single players are off at first on Era", function()
        assert.is_true(Addon.AutoAssign.wishes.single)
        assert.is_false(NewClient({ era = true }):login().Addon.AutoAssign.wishes.single)
    end)

    it("without blessings for single players a player's cell only shows, and lets you take one away", function()
        Addon.db.profile.wishes.single = false
        client:run(row(window, "WARRIOR").frame, "OnClick")
        local might = cell(window, "Wyn", "might")
        client.menu = nil
        client:run(might.frame, "OnClick", "LeftButton")
        assert.is_nil(client.menu)
        client:run(window.chips[1].frame, "OnDragStart")
        client.mouseOver = might.frame
        client:run(window.chips[1].frame, "OnDragStop")
        assert.are.same({}, Addon.me.overrides)
        client:run(might.frame, "OnEnter")
        assert.is_true(tooltipHas(client, "Blessings for single players are off in the options."))
        -- One from before, or from somebody else's addon.
        Addon:SetOverride(ME, Addon.memberByName.Wyn, "might")
        client:advance(0.5)
        assert.are.equal("Aldo", might.who.text)
        client:run(might.frame, "OnClick", "RightButton")
        assert.are.same({}, Addon.me.overrides)
        client:run(row(window, "WARRIOR").frame, "OnClick")
    end)

    it("a player's cell shows whether they have it", function()
        Addon:SetBlessing(ME, "WARRIOR", "kings")
        client:run(row(window, "WARRIOR").frame, "OnClick")
        local kings = cell(window, "Wyn", "kings")
        assert.are.same(Addon.STATUS_COLORS.missing, kings.fill.color)
        client:buff("party2", 20217, 300)
        assert.are.same(Addon.STATUS_COLORS.good, kings.fill.color)
        assert.are.equal("4m", kings.count.text)
        client.units.party2.dead = true
        client:advance(6)
        assert.are.same(Addon.STATUS_COLORS.none, kings.fill.color)
        client:run(cell(window, "Xan", "kings").frame, "OnEnter")
        assert.is_true(tooltipHas(client, "Xan", "missing"))
    end)

    it("a paladin's chip shows the aura and picks another by menu or wheel", function()
        local chip = window.chips[2]
        assert.are.equal("Bo", chip.label.text)
        assert.are.equal("Might +5", chip.talents.text)
        client:run(chip.frame, "OnClick", "LeftButton")
        assert.is_true(client.menu[2].isSelected())
        assert.is_false(client.menu[3].isSelected())
        client:pick("None")
        assert.is_nil(Addon.plan.paladins[BO].aura)
        client:run(chip.frame, "OnClick", "LeftButton"):pick("Devotion Aura")
        assert.are.equal("devotion", Addon.plan.paladins[BO].aura)
        client:run(chip.frame, "OnMouseWheel", 1)
        assert.is_nil(Addon.plan.paladins[BO].aura)
    end)

    it("has an icon before what a paladin knows, in the tooltip and in the menu of auras", function()
        local chip = window.chips[2]
        local function icon(gift)
            return "|T" .. Addon.GiftIcon(gift) .. ":"
        end
        client:run(chip.frame, "OnEnter")
        assert.is_true(tooltipHas(client, icon(Addon.blessingDefs.might), "rank 7, improved +5"))
        assert.is_true(tooltipHas(client, icon(Addon.auraDefs.devotion), "rank 7"))
        assert.is_true(tooltipHas(client, "|T" .. C_Item.GetItemIconByID(Addon.SYMBOL_OF_KINGS) .. ":"))
        client:run(chip.frame, "OnClick", "LeftButton")
        assert.are.equal(1, (client.menu[2].text:find(icon(Addon.auraDefs.devotion), 1, true)))
        assert.are.equal("None", client.menu[#client.menu].text)
    end)

    it("shows two paladins holding the same aura, and one you may not change", function()
        Addon:SetAura(ME, "devotion")
        client:advance(0.5)
        local chip = window.chips[2]
        assert.is_true(chip.conflict.shown)
        client.units.player.leader = false
        client:fire("PARTY_LEADER_CHANGED"):advance(1)
        assert.are.equal(0.5, chip.frame.alpha)
        client:run(chip.frame, "OnEnter")
        assert.is_true(tooltipHas(client, BO))
        assert.is_true(tooltipHas(client, "Might", "rank 7, improved +5"))
        assert.is_true(tooltipHas(client, "Kings", "rank 1"))
        assert.is_true(tooltipHas(client, "Devotion Aura", "rank 7"))
        assert.is_true(tooltipHas(client, "holds the same aura"))
        assert.is_true(tooltipHas(client, "You can't change this paladin"))
        client:run(chip.frame, "OnLeave")
        assert.is_false(GameTooltip.shown)
        client:run(chip.frame, "OnClick", "LeftButton")
        assert.are.equal(1, #client.menu, "only the title: nothing to pick")
        client:run(window.chips[1].frame, "OnEnter")
        assert.is_true(tooltipHas(client, "Symbols of Kings: 10"))
        client:run(chip.frame, "OnDragStart")
        assert.is_false(window.ghost.frame.shown)
    end)

    it("the tooltips of a cell name everyone's state", function()
        client:group({
            bo(),
            war("Wyn"),
            war("Xan", { offline = true }),
            war("Yor", { dead = true }),
            war("Zed", { hidden = true, buffs = { [1] = 0 } }),
        }, true)
        Addon:SetBlessing(ME, "WARRIOR", "kings")
        client:buff("raid3", 20217, 0)
        client:run(cell(window, "WARRIOR", "kings").frame, "OnEnter")
        assert.is_true(tooltipHas(client, "From " .. ME))
        assert.is_true(tooltipHas(client, "Wyn", "has it"))
        assert.is_true(tooltipHas(client, "Xan", "offline"))
        assert.is_true(tooltipHas(client, "Yor", "dead"))
        assert.is_true(tooltipHas(client, "Zed", "can't be read"))
        client:run(cell(window, "WARRIOR", "might").frame, "OnEnter")
        assert.is_true(tooltipHas(client, "Nobody is assigned"))
        local frame = window.frame
        assert.are.same({ "TOPLEFT", frame, "TOPRIGHT", 4, 0 }, GameTooltip.points[1], "beside the window")
        frame.rect = { 1500, 300, 400, 500 }
        client:run(cell(window, "WARRIOR", "might").frame, "OnEnter")
        assert.are.same({ "TOPRIGHT", frame, "TOPLEFT", -4, 0 }, GameTooltip.points[1], "left of it near the edge")
        client:run(row(window, "WARRIOR").frame, "OnEnter")
        assert.is_true(tooltipHas(client, "Click to see each player"))
    end)

    it("shows a blessing from somebody outside the plan", function()
        client:buff("party2", 20217, 300)
        local kings = cell(window, "WARRIOR", "kings")
        assert.are.same(Addon.STATUS_COLORS.extra, kings.fill.color)
        assert.are.equal("", kings.who.text)
        assert.are.equal("+1", kings.count.text)
        client:run(kings.frame, "OnEnter")
        assert.is_true(tooltipHas(client, "Nobody is assigned"))
        assert.is_true(tooltipHas(client, "Wyn", "4m"))
        assert.is_false(tooltipHas(client, "Xan"))
        client:run(row(window, "WARRIOR").frame, "OnClick")
        assert.are.equal("4m", cell(window, "Wyn", "kings").count.text)
        assert.are.equal("", cell(window, "Xan", "kings").count.text)
    end)

    it("names who gives a blessing to single players only", function()
        Addon:SetOverride(ME, Addon.memberByName.Wyn, "might")
        client:advance(0.5)
        local might = cell(window, "WARRIOR", "might")
        assert.are.equal("Aldo", might.who.text)
        assert.is_true(might.corner.shown)
        client:run(might.frame, "OnEnter")
        assert.is_true(tooltipHas(client, "From " .. ME, "rank 1"))
    end)

    it("a cell's tooltip has a line with the rank for each paladin who gives it", function()
        Addon:SetBlessing(BO, "WARRIOR", "might")
        client:advance(0.5):run(cell(window, "WARRIOR", "might").frame, "OnEnter")
        assert.is_true(tooltipHas(client, "From " .. BO, "rank 7, improved +5"))
        Addon.plan.paladins[BO].known.might = nil
        client:run(cell(window, "WARRIOR", "might").frame, "OnEnter")
        assert.is_true(tooltipHas(client, "From " .. BO, ""), "a paladin whose ranks are not in yet")
    end)

    it("a chip without improved blessings has its name in the middle", function()
        local function top(chip)
            return (select(5, chip.label:GetPoint(1)))
        end
        assert.are.equal("", window.chips[1].talents.text)
        assert.is_true(top(window.chips[1]) < top(window.chips[2]))
    end)

    it("its buttons assign, clear and open the options", function()
        client:run(window.buttons.auto, "OnEnter")
        assert.is_true(tooltipHas(client, "Hands the blessings"))
        client:run(window.buttons.auto, "OnClick")
        assert.is_not_nil(Addon.me.assign.WARRIOR)
        client:run(window.buttons.clear, "OnClick")
        assert.are.same({}, Addon.me.assign)
        client:run(window.buttons.options, "OnClick")
        assert.is_table(LibStub("AceConfigDialog-3.0").OpenFrames.Lightwork)
    end)

    it("says so without a paladin", function()
        client = NewClient({ class = "MAGE" }):login():slash("")
        assert.is_true(client.Addon.window.empty.shown)
    end)

    it("stays where it was dragged", function()
        client.dropPoint = { "TOP", nil, "TOP", 5, -6 }
        client:run(window.frame, "OnDragStart"):run(window.frame, "OnDragStop"):logout()
        client = NewClient({ saved = Saved() }):login()
        assert.are.same({ "TOP", UIParent, "TOP", 5, -6 }, client.Addon.window.frame.points[1])
    end)

    it("Era: the talent-only Sanctuary has a column once a paladin knows it", function()
        client, Addon = start({ era = true })
        client:slash("")
        assert.is_nil(cell(Addon.window, "WARRIOR", "sanctuary"))
        client:receive("Bo-Lee", "SELF 101010101010@nnnnnnnnn")
        assert.is_table(cell(Addon.window, "WARRIOR", "sanctuary"))
        client:receive("Bo-Lee", "SELF 1010101010nn@nnnnnnnnn")
        assert.is_nil(cell(Addon.window, "WARRIOR", "sanctuary"))
        assert.is_nil(cell(Addon.bar, "WARRIOR", "sanctuary"))
    end)
end)

describe("the bar", function()
    local client, Addon, bar
    local function use(known, opts)
        opts = opts or {}
        opts.known = known
        client, Addon = start(opts)
        bar = Addon.bar
    end
    before_each(function()
        use({ 19740, 19742, 20217, 465 })
        client:slash("unlock")
    end)
    local function attributes(key)
        return cell(bar, "WARRIOR", key).frame.attributes
    end

    it("shows in a group, always or never, as chosen", function()
        assert.is_true(bar.frame.shown)
        client:group({})
        assert.is_false(bar.frame.shown)
        client:slash("bar always")
        assert.is_true(bar.frame.shown)
        client:slash("bar never")
        assert.is_false(bar.frame.shown)
        client = NewClient({ class = "MAGE" }):login():group({ bo() })
        assert.is_false(client.Addon.bar.frame.shown, "only for a paladin")
    end)

    it("colours every square and frames yours", function()
        Addon:SetBlessing(ME, "WARRIOR", "kings")
        Addon:SetBlessing(BO, "WARRIOR", "might")
        client:advance(0.5)
        local mine, theirs = cell(bar, "WARRIOR", "kings"), cell(bar, "WARRIOR", "might")
        assert.are.same(Addon.STATUS_COLORS.missing, mine.fill.color)
        assert.are.same(Addon.STATUS_COLORS.missing, theirs.fill.color)
        assert.are.same({ 1, 0.82, 0, 1 }, mine.frame.borderColor)
        assert.are.same({ 0, 0, 0, 1 }, theirs.frame.borderColor)
        assert.are.equal("0/2", row(bar, "WARRIOR").label.text)
        client:buff("party2", 20217, 0):buff("party3", 20217, 120)
        assert.are.equal("1m", row(bar, "WARRIOR").label.text)
        assert.are.equal("", row(bar, "PALADIN").label.text)
    end)

    it("a click casts the plain blessing on who needs it most", function()
        Addon:SetBlessing(ME, "WARRIOR", "kings")
        client:advance(0.5)
        assert.are.equal("spell", attributes("kings").type1)
        assert.are.equal("Blessing of Kings", attributes("kings").spell1)
        assert.are.equal("party2", attributes("kings").unit1)
        assert.is_nil(attributes("might").type1)
        client:buff("party2", 20217, 600)
        assert.are.equal("party3", attributes("kings").unit1)
        assert.are.equal("party3", attributes("kings").unit2)
        client:buff("party3", 20217, 900)
        assert.are.equal("party2", attributes("kings").unit1, "the first to run out")
        client.units.party2.far = true
        client:advance(6)
        assert.are.equal("party3", attributes("kings").unit1)
        client.units.party3.away = true
        client:advance(6)
        assert.is_nil(attributes("kings").type1)
    end)

    it("the left click casts the greater blessing when you know it and have a symbol", function()
        use({ 19740, 25782 })
        Addon:SetBlessing(ME, "WARRIOR", "might")
        client:advance(0.5)
        assert.are.equal("Greater Blessing of Might(Rank 1)", attributes("might").spell1)
        assert.are.equal("Blessing of Might(Rank 1)", attributes("might").spell2)
    end)

    it("a player with a blessing of their own gets that one, not the class's", function()
        Addon:SetBlessing(ME, "WARRIOR", "kings")
        Addon:SetOverride(ME, Addon.memberByName.Wyn, "might")
        client:advance(0.5)
        assert.are.equal("party3", attributes("kings").unit1)
        assert.are.equal("party2", attributes("might").unit1)
    end)

    it("one player's own blessing is a plain one: the greater would go over the class's", function()
        use({ 19740, 25782, 20217, 25898 })
        Addon:SetBlessing(ME, "WARRIOR", "kings")
        Addon:SetOverride(ME, Addon.memberByName.Wyn, "might")
        client:advance(0.5)
        assert.are.equal("Greater Blessing of Kings", attributes("kings").spell1)
        assert.are.equal("Blessing of Might(Rank 1)", attributes("might").spell1)
        assert.are.equal(attributes("might").unit2, attributes("might").unit1)
        client:buff("party3", 20217, 0):advance(1)
        assert.are.equal("Blessing of Might(Rank 1)", bar.bless.attributes.spell, "the key too")
    end)

    it("the greater blessing is for a class of so many, as set: two on Forever, one on Era", function()
        local greater, plain = "Greater Blessing of Kings", "Blessing of Kings"
        for _, era in ipairs({ false, true }) do
            use({ 20217, 25898 }, { era = era })
            Addon:SetBlessing(Addon.player, "WARRIOR", "kings")
            client:advance(0.5)
            assert.are.equal(greater, attributes("kings").spell1)
            Addon.db.profile.greaterFrom = 3
            Addon:ApplySettings()
            assert.are.equal(plain, attributes("kings").spell1)
            assert.are.equal(plain, bar.bless.attributes.spell, "the key too")
            Addon.db.profile.greaterFrom = Addon.db.defaults.profile.greaterFrom
            Addon:ApplySettings()
            client:group({ bo(), war("Wyn") }):advance(0.5)
            assert.are.equal(era and greater or plain, attributes("kings").spell1)
        end
    end)

    it("Era: pets get the plain blessing, the greater one is the warriors' too", function()
        use({ 19740, 25782 }, { era = true })
        client.units.pet = { name = "Cat", class = "WARRIOR", level = 60 }
        client:fire("UNIT_PET", "player"):advance(1)
        Addon:SetBlessing(Addon.player, "PET", "might")
        client:advance(0.5)
        assert.are.equal("Blessing of Might(Rank 1)", cell(bar, "PET", "might").frame.attributes.spell1)
    end)

    it("in combat only the colours change, the rest after it", function()
        Addon:SetBlessing(ME, "WARRIOR", "kings")
        client:advance(0.5):combat(true)
        client:buff("party2", 20217, 0)
        assert.are.same(Addon.STATUS_COLORS.some, cell(bar, "WARRIOR", "kings").fill.color)
        assert.are.equal("party2", attributes("kings").unit1)
        client:group({ bo() })
        assert.are.same(Addon.STATUS_COLORS.none, cell(bar, "WARRIOR", "kings").fill.color)
        assert.are.equal("", row(bar, "WARRIOR").label.text)
        client:combat(false)
        assert.is_nil(row(bar, "WARRIOR"))
    end)

    it("the square of yours with the most missing glows, and a key casts it", function()
        Addon:SetBlessing(ME, "WARRIOR", "kings")
        Addon:SetBlessing(ME, "PALADIN", "might")
        client:buff("player", 19740, 0)
        local kings = cell(bar, "WARRIOR", "kings").frame
        assert.is_true(client.glowing[kings])
        assert.are.equal("party2", LightworkBless.attributes.unit)
        assert.are.equal("Blessing of Kings", LightworkBless.attributes.spell)
        client:buff("party2", 20217, 0):buff("party3", 20217, 0)
        assert.is_nil(client.glowing[kings])
        assert.are.equal("party1", LightworkBless.attributes.unit, "the next one in need")
        Addon.db.profile.glow = false
        client:buff("party2", 20217)
        client:advance(1)
        assert.are.same({}, client.glowing)
        Addon:ClearAll()
        client:advance(0.5)
        assert.is_nil(LightworkBless.attributes.type)
        assert.are.equal("Lightwork", BINDING_HEADER_LIGHTWORK)
        assert.are.equal("Cast what is needed most", _G["BINDING_NAME_CLICK LightworkBless:LeftButton"])
    end)

    it("the key blesses nobody again while the only one who misses it is out of reach", function()
        Addon:SetBlessing(ME, "WARRIOR", "kings")
        client:buff("party2", 20217, 2000)
        client.units.party3.far = true
        client:advance(6)
        assert.is_nil(LightworkBless.attributes.type)
        assert.are.same({}, client.glowing)
        assert.are.equal("party2", cell(bar, "WARRIOR", "kings").frame.attributes.unit2, "a click still can")
        client.units.party3.far = nil
        client:advance(6)
        assert.are.equal("party3", LightworkBless.attributes.unit)
    end)

    it("shows the same tooltip as the window, with what a click does on yours", function()
        Addon:SetBlessing(ME, "WARRIOR", "kings")
        client:advance(0.5)
        client:run(cell(bar, "WARRIOR", "kings").frame, "OnEnter")
        assert.are.equal("ANCHOR_RIGHT", GameTooltip.anchor, "the bar's at the square")
        assert.is_true(tooltipHas(client, "Wyn", "missing"))
        assert.is_true(tooltipHas(client, "Left-click"))
        client:run(cell(bar, "WARRIOR", "might").frame, "OnEnter")
        assert.is_false(tooltipHas(client, "Left-click"))
        client:combat(true):group({ bo() })
        client:run(cell(bar, "WARRIOR", "kings").frame, "OnEnter")
        assert.is_true(tooltipHas(client, "Kings: Warrior"), "a class that left during combat")
    end)

    it("a square has the blessing's icon, dark where a click casts nothing", function()
        local kings, wisdom = cell(bar, "WARRIOR", "kings"), cell(bar, "WARRIOR", "wisdom")
        local function dark(square)
            return square.icon.vertexColor[1] < 1
        end
        Addon:SetBlessing(ME, "WARRIOR", "kings")
        Addon:SetBlessing(BO, "WARRIOR", "wisdom")
        client:advance(0.5)
        assert.are.equal(Addon.GiftIcon(Addon.blessingDefs.kings), kings.icon.texture)
        assert.is_false(dark(kings))
        assert.is_true(dark(wisdom), "another paladin's")
        assert.is_true(dark(cell(bar, "WARRIOR", "might")), "nobody's")
        client.units.party2.away, client.units.party3.away = true, true
        client:advance(6)
        assert.is_true(dark(kings), "nobody in reach")
    end)

    it("its squares are as large as set, and the bar with them, after combat when in it", function()
        local square, aura, warriors = cell(bar, "WARRIOR", "kings"), bar.own.aura, row(bar, "WARRIOR")
        local function size(pixels)
            Addon.db.profile.barSize = pixels
            Addon:ApplySettings()
        end
        local function sizes()
            return { square.frame.width, aura.frame.height, warriors.frame.width, bar.own.rest.height }
        end
        local columns, rows = #Addon.coverage.columns, 1 + bar.count
        assert.are.same({ 18, 18, 18, 18 }, sizes())
        Addon:SetBlessing(ME, "WARRIOR", "kings")
        client:advance(0.5)
        assert.is_true(client.glowing[square.frame])
        local width, height, top = bar.frame.width, bar.frame.height, -warriors.frame.points[1][3]
        size(30)
        assert.are.same({ 30, 30, 30, 30 }, sizes())
        assert.is_true(client.glowing[square.frame])
        assert.is_true(square.frame.shown)
        assert.are.equal(width + (1 + columns) * 12, bar.frame.width)
        assert.are.equal(height + rows * 12, bar.frame.height)
        assert.are.equal(1, #warriors.frame.points)
        assert.is_true(-warriors.frame.points[1][3] > top)
        client:combat(true)
        size(24)
        assert.are.equal(30, square.frame.width)
        client:combat(false):advance(0.5)
        assert.are.equal(24, square.frame.width)
        assert.are.same({}, client.errors)
    end)

    it("its squares have a height of their own without the size ratio, the icons cropped, not stretched", function()
        local square, aura, warriors = cell(bar, "WARRIOR", "kings"), bar.own.aura, row(bar, "WARRIOR")
        local function shape(width, height)
            Addon.db.profile.barSize, Addon.db.profile.barHeight = width, height
            Addon:ApplySettings()
        end
        local function crop()
            local left, top, _, bottom, right = square.icon:GetTexCoord()
            return ("%.2f %.2f %.2f %.2f"):format(left, right, top, bottom)
        end
        shape(40, 20)
        assert.are.same({ 40, 40 }, { square.frame.width, square.frame.height }, "the ratio kept")
        assert.are.equal("0.08 0.92 0.08 0.92", crop())
        Addon.db.profile.barKeepRatio = false
        Addon:ApplySettings()
        assert.are.same({ 40, 20 }, { square.frame.width, square.frame.height })
        assert.are.same({ 40, 20 }, { aura.frame.width, aura.frame.height })
        assert.are.same({ 40, 20 }, { warriors.frame.width, warriors.frame.height })
        assert.are.equal(20, bar.own.rest.height)
        assert.are.equal("0.08 0.92 0.29 0.71", crop())
        -- A class's round icon has no border to lose: it stays whole.
        assert.are.same({ 20, 20 }, { warriors.icon.width, warriors.icon.height })
        shape(20, 40)
        assert.are.equal("0.29 0.71 0.08 0.92", crop())
        assert.are.same({ 20, 20 }, { warriors.icon.width, warriors.icon.height })
        assert.are.equal(2 * 3 - 2 + (1 + bar.count) * 42, bar.frame.height)
        assert.are.same({}, client.errors)
    end)

    it("its handle opens the window", function()
        client:run(bar.handle, "OnClick")
        assert.is_true(Addon.window.frame.shown)
        client:run(bar.handle, "OnEnter")
        assert.is_true(tooltipHas(client, "open the window"))
        assert.is_true(tooltipHas(client, "Right-click"))
    end)

    it("a right-click on its handle opens the options", function()
        assert.are.same({ "LeftButtonUp", "RightButtonUp" }, bar.handle.clicks)
        client:run(bar.handle, "OnClick", "RightButton")
        assert.is_false(Addon.window.frame.shown)
        assert.is_table(LibStub("AceConfigDialog-3.0").OpenFrames.Lightwork)
    end)

    it("a right-click beside your aura and Righteous Fury opens the window, and its tooltip says so", function()
        local rest = bar.own.rest
        assert.are.same({ "LeftButtonUp", "RightButtonUp" }, rest.clicks)
        client:run(rest, "OnEnter")
        assert.is_true(tooltipHas(client, "Right-click: open the window"))
        client:run(rest, "OnLeave"):run(rest, "OnClick", "RightButton")
        assert.is_true(Addon.window.frame.shown)
        client:run(rest, "OnClick", "RightButton")
        assert.is_false(Addon.window.frame.shown)
    end)

    it("the tooltip of a square keeps up with it", function()
        client.units.player.buffs = nil
        local square = cell(bar, "PALADIN", "might").frame
        Addon:SetBlessing(ME, "PALADIN", "might")
        client:advance(0.5):run(square, "OnEnter")
        assert.is_true(tooltipHas(client, ME, "missing"))
        client:buff("player", 19740, 1500)
        assert.is_true(tooltipHas(client, ME, "24m"))
        client:run(square, "OnLeave")
        local before = client.tooltipLines[1]
        client:buff("player", 19740)
        assert.are.equal(before, client.tooltipLines[1], "left alone")
    end)

    ---Puts the mouse on a frame, or on none.
    local function mouse(frame)
        client.mouseOver = frame
    end
    ---Presses the handle and moves the mouse far enough for the game to call it a drag.
    local function drag()
        client:run(bar.handle, "OnMouseDown", "LeftButton"):run(bar.handle, "OnDragStart")
    end
    local function letGo()
        client:run(bar.handle, "OnMouseUp", "LeftButton"):run(bar.handle, "OnDragStop")
    end

    ---Whether the handle can be seen. It takes clicks only then.
    local function handleSeen()
        local seen = bar.handle.shown and bar.handle.alpha == 1
        assert.are.equal(seen, bar.handle.shown and bar.handle.takesClicks)
        return seen
    end

    it("is locked at first, until you unlock it", function()
        use({ 19740 })
        mouse(bar.frame)
        client:run(bar.frame, "OnEnter")
        assert.is_false(handleSeen())
        client:slash("unlock")
        assert.is_true(handleSeen())
        client:slash("lock")
        assert.is_false(handleSeen())
        assert.is_true(Addon.db.profile.barLocked)
        assert.are.equal("Move the bar", _G["BINDING_NAME_CLICK LightworkMove:LeftButton"])
        client:run(LightworkMove, "OnClick", "LeftButton")
        assert.is_true(handleSeen(), "a key unlocks it")
        client:run(LightworkMove, "OnClick", "LeftButton")
        assert.is_false(handleSeen(), "and locks it again")
    end)

    it("shows its handle while the mouse is on it, out of combat and not locked", function()
        local square = cell(bar, "WARRIOR", "kings").frame
        assert.is_false(handleSeen())
        mouse(bar.frame)
        client:run(bar.frame, "OnEnter")
        assert.is_true(handleSeen())
        mouse(bar.handle)
        client:run(bar.frame, "OnLeave")
        assert.is_true(handleSeen(), "to reach it")
        mouse(nil)
        client:run(bar.handle, "OnLeave")
        assert.is_false(handleSeen())
        mouse(bar.frame)
        client:run(square, "OnEnter")
        assert.is_true(handleSeen())
        client:combat(true)
        assert.is_false(handleSeen())
        client:run(square, "OnEnter")
        assert.is_false(handleSeen())
        client:combat(false):advance(0.5)
        assert.is_true(handleSeen(), "still there after the fight")
        Addon.db.profile.barLocked = true
        Addon:ApplySettings()
        assert.is_false(handleSeen())
        assert.are.same({}, client.errors)
    end)

    it("shows its handle when the mouse comes straight to where it is", function()
        client:advance(0.5)
        assert.is_true(bar.handle.shown, "there, or it would not notice the mouse")
        assert.is_false(handleSeen())
        mouse(bar.handle)
        client:run(bar.handle, "OnEnter")
        assert.is_true(handleSeen())
        assert.is_true(tooltipHas(client, "open the window"))
    end)

    it("hangs from a small square with four dots, at the corner it grows from", function()
        assert.are.equal(4, #bar.grip)
        assert.are.same({ 1, 0.82, 0, 1 }, bar.grip[1].color)
        assert.are.equal(bar.handle.width, bar.handle.height)
    end)

    it("keeps its handle while it is dragged", function()
        mouse(bar.handle)
        client:run(bar.frame, "OnEnter")
        drag()
        mouse(nil)
        client:run(bar.handle, "OnLeave")
        assert.is_true(handleSeen())
        letGo()
        assert.is_false(handleSeen())
    end)

    it("a quick drag: the mouse leaves the handle before the game calls it a drag", function()
        mouse(bar.handle)
        client:run(bar.frame, "OnEnter"):run(bar.handle, "OnMouseDown", "LeftButton")
        mouse(nil)
        client:run(bar.handle, "OnLeave")
        assert.is_true(handleSeen(), "hidden, it would get no drag")
        client:run(bar.handle, "OnDragStart")
        assert.is_true(bar.moving)
        letGo()
        assert.is_false(bar.moving)
        assert.is_false(handleSeen())
    end)

    it("a drag that starts after the button came up is none", function()
        client:run(bar.handle, "OnMouseDown", "LeftButton"):run(bar.handle, "OnMouseUp", "LeftButton")
        client:run(bar.handle, "OnDragStart")
        assert.is_falsy(bar.moving)
    end)

    ---Drags the handle to where the mouse is put, the handle's middle on it, and lets go.
    local function dragTo(x, y)
        drag()
        client.cursor = { x, y }
        client:nextFrame()
        letGo()
    end

    it("dragging the handle moves it, unless locked or in combat", function()
        dragTo(107, 987)
        assert.are.same({ "TOPLEFT", UIParent, "TOPLEFT", 100, -100 }, bar.frame.points[1])
        Addon.db.profile.barLocked = true
        dragTo(1813, 93)
        Addon.db.profile.barLocked = false
        client:combat(true)
        dragTo(1813, 93)
        assert.are.equal("TOPLEFT", bar.frame.points[1][1])
        client:combat(false)
        drag()
        client.cursor = { 1813, 93 }
        client:nextFrame()
        client:combat(true)
        letGo()
        client:combat(false):advance(0.5)
        assert.are.same({ "BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -100, 100 }, bar.frame.points[1], "combat lets go")
        assert.is_false(handleSeen())
        assert.are.same({}, client.errors)
        client:logout()
        client = NewClient({ saved = Saved() }):login()
        assert.are.same({ "BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -100, 100 }, client.Addon.bar.frame.points[1])
    end)

    ---Drops the bar, 120 by 80, with its left and bottom there: by its handle, which hangs below it in the
    ---lower half of the screen and above it in the upper, both in the bar's own scale.
    local function drop(left, bottom)
        local scale = Addon.db.profile.barScale
        bar.frame.rect = { left, bottom, 120, 80 }
        local up = bottom + 40 < 540 / scale
        dragTo((left + 7) * scale, (up and bottom - 7 or bottom + 87) * scale)
    end
    ---How the rows are stacked: the corner your own aura is in, and how far the first two classes are off.
    local function stacked()
        local aura, first, second =
            bar.own.aura.frame.points[1], bar.rows[1].frame.points[1], bar.rows[2].frame.points[1]
        return { aura[1], first[1], first[3], second[3] }
    end
    local DOWN, UP = { "TOPLEFT", "TOPLEFT", -23, -43 }, { "BOTTOMLEFT", "BOTTOMLEFT", 23, 43 }

    it("grows away from the nearest edge of the screen: up in its lower half", function()
        drop(100, 800)
        assert.are.same(DOWN, stacked())
        drop(100, 100)
        assert.are.same(UP, stacked())
        assert.are.same({ "BOTTOMLEFT", UIParent, "BOTTOMLEFT", 100, 100 }, bar.frame.points[1])
        assert.are.equal("BOTTOMRIGHT", bar.own.social.frame.points[1][1])
        assert.are.equal(1, #bar.rows[1].frame.points)
    end)

    it("grows up or down when you say so, from where it is", function()
        drop(100, 800)
        Addon.db.profile.barGrow = "up"
        Addon:ApplySettings()
        assert.are.same(UP, stacked())
        assert.are.same({ "BOTTOMLEFT", UIParent, "BOTTOMLEFT", 100, 800 }, bar.frame.points[1])
        Addon.db.profile.barGrow = "down"
        Addon:ApplySettings()
        assert.are.same({ "TOPLEFT", UIParent, "TOPLEFT", 100, -200 }, bar.frame.points[1])
        drop(100, 100)
        assert.are.same(DOWN, stacked())
    end)

    it("grows left or right when you say so, from where it is", function()
        drop(100, 800)
        Addon.db.profile.barGrowSide = "left"
        Addon:ApplySettings()
        assert.are.same({ "TOPRIGHT", UIParent, "TOPRIGHT", -1700, -200 }, bar.frame.points[1])
        assert.are.same({ "BOTTOMRIGHT", bar.frame, "TOPRIGHT" }, { unpack(bar.handle.points[1], 1, 3) })
        Addon.db.profile.barGrowSide = "right"
        Addon:ApplySettings()
        assert.are.same({ "TOPLEFT", UIParent, "TOPLEFT", 100, -200 }, bar.frame.points[1])
        dragTo(1813, 987)
        assert.are.same({ "TOPLEFT", UIParent, "TOPLEFT", 1806, -100 }, bar.frame.points[1], "dragged, still right")
    end)

    it("moves with ElvUI's movers when ElvUI is there, and hangs from the corner of its mover", function()
        use({ 19740 }, { elvui = true })
        local mover = client.elvMovers[Addon.Global("BarMover")]
        assert.are.equal(Addon.NAME, mover.text)
        local holder = mover.parent
        assert.are.same({ "CENTER", UIParent, "CENTER", 260, -120 }, holder.points[1], "where the bar was")
        assert.are.same({ "TOPLEFT", holder, "TOPLEFT" }, { unpack(bar.frame.points[1], 1, 3) })
        holder.rect = { 1700, 100, 120, 40 }
        mover.postdrag()
        assert.are.same({ "BOTTOMRIGHT", holder, "BOTTOMRIGHT" }, { unpack(bar.frame.points[1], 1, 3) })
        assert.are.same(UP, stacked())
        client:slash("unlock")
        mouse(bar.frame)
        client:run(bar.frame, "OnEnter")
        assert.is_true(handleSeen())
        assert.is_false(bar.grip[1].shown)
        assert.are.equal("Interface\\AddOns\\" .. Addon.NAME .. "\\Art\\paperclip", bar.clip.texture)
        client:run(bar.handle, "OnMouseDown", "LeftButton"):run(bar.handle, "OnDragStart")
        assert.is_falsy(bar.moving, "ElvUI moves it")
        letGo()
        client:run(bar.handle, "OnClick", "LeftButton")
        client:run(bar.handle, "OnClick", "LeftButton")
        assert.are.same({ Addon.Global("BarMover"), "" }, client.elvMoveModes, "only the bar's mover, then off")
        client:run(_G[Addon.Global("Move")], "OnClick", "LeftButton")
        assert.are.same(Addon.Global("BarMover"), client.elvMoveModes[3], "a key does the same")
        assert.is_false(Addon.window.frame.shown)
        assert.are.same({}, client.errors)
    end)

    it("stays where it is over logins with ElvUI, at any size", function()
        local db = { profileKeys = {}, profiles = { Default = { barScale = 0.5 } } }
        use({ 19740 }, { elvui = true, saved = db })
        local mover = client.elvMovers[Addon.Global("BarMover")]
        assert.are.same({ "CENTER", UIParent, "CENTER", 130, -60 }, mover.parent.points[1])
        mover.parent.rect = { 100, 900, 120, 40 }
        mover.postdrag()
        local place = Addon.db.profile.barPlace
        local screen = UIParent:GetHeight()
        assert.are.same({ "TOPLEFT", 200, (940 - screen) * 2 }, { place.point, place.x, place.y })
        use({ 19740 }, { elvui = true, saved = _G[Addon.Global("DB")] })
        mover = client.elvMovers[Addon.Global("BarMover")]
        assert.are.same({ "TOPLEFT", UIParent, "TOPLEFT", 100, 940 - screen }, mover.parent.points[1])
    end)

    it("moves in EllesmereUI's Unlock Mode without ElvUI, and comes back there", function()
        use({ 19740 }, { ellesmere = true })
        local element = client.unlockElements[Addon.Global("BarMover")]
        assert.are.equal(Addon.NAME, element.label)
        assert.are.same({ 120, 40 }, { element.getSize() })
        local holder = element.getFrame()
        assert.are.same({ "TOPLEFT", holder, "TOPLEFT" }, { unpack(bar.frame.points[1], 1, 3) })
        holder.rect = { 1700, 100, 120, 40 }
        element.savePos(nil, "CENTER", "CENTER", 700, -400)
        assert.are.same({ "BOTTOMRIGHT", holder, "BOTTOMRIGHT" }, { unpack(bar.frame.points[1], 1, 3) })
        client:run(bar.handle, "OnClick", "LeftButton")
        assert.is_true(client.unlocked)
        client:run(_G[Addon.Global("Move")], "OnClick", "LeftButton")
        assert.is_false(client.unlocked)
        client:run(bar.handle, "OnEnter")
        assert.matches("move the bar with EllesmereUI", client.tooltipLines[#client.tooltipLines][1])
        use({ 19740 }, { ellesmere = true, saved = _G[Addon.Global("DB")] })
        holder = client.unlockElements[Addon.Global("BarMover")].getFrame()
        assert.are.same({ "CENTER", UIParent, "CENTER", 700, -400 }, holder.points[1])
        client.inCombat = true
        Addon.db:SetProfile("Another")
        assert.are.equal(700, holder.points[1][4], "another profile waits for the end of the fight")
        client.inCombat = false
        client:fire("PLAYER_REGEN_ENABLED")
        client:advance(1)
        assert.are.same({ "CENTER", UIParent, "CENTER", 260, -120 }, holder.points[1])
        Addon.db.profile.barPlace.x = 90
        Addon:ApplySettings()
        assert.are.equal(90, holder.points[1][4], "starts where that profile has the bar")
        assert.are.same({}, client.errors)
    end)

    it("turns the rows that are hidden then too", function()
        drop(100, 800)
        local last = bar.rows[2].frame
        client:group({ war("Wyn") })
        assert.is_true(last.shown)
        client:group({})
        client:slash("bar always")
        assert.is_false(last.shown)
        drop(100, 100)
        client:group({ war("Wyn") })
        assert.is_true(last.shown)
        assert.are.equal("BOTTOMLEFT", last.points[1][1])
    end)

    it("keeps its direction while it grows, also past the middle", function()
        drop(100, 100)
        bar.frame.rect = { 100, 100, 120, 1000 }
        client:advance(6)
        assert.are.same(UP, stacked())
    end)

    it("is measured in its own scale", function()
        Addon.db.profile.barScale = 2
        Addon:ApplySettings()
        drop(100, 400)
        assert.are.same(
            { "TOPLEFT", UIParent, "TOPLEFT", 100, -60 },
            bar.frame.points[1],
            "the screen is 540 high in it"
        )
    end)

    it("hangs from its handle at the corner it grows from", function()
        drop(100, 800)
        assert.are.same({ "BOTTOMLEFT", bar.frame, "TOPLEFT" }, { unpack(bar.handle.points[1], 1, 3) })
        drop(1700, 100)
        assert.are.same({ "TOPRIGHT", bar.frame, "BOTTOMRIGHT" }, { unpack(bar.handle.points[1], 1, 3) })
        assert.are.equal(1, #bar.handle.points)
    end)

    it("turns over while it is dragged: the handle on the mouse, the bar away from the nearest edges", function()
        drag()
        client.cursor = { 107, 987 }
        client:nextFrame()
        assert.are.same({ "TOPLEFT", UIParent, "TOPLEFT", 100, -100 }, bar.frame.points[1])
        assert.are.same(DOWN, stacked())
        client.cursor = { 107, 93 }
        client:nextFrame()
        assert.are.same({ "BOTTOMLEFT", UIParent, "BOTTOMLEFT", 100, 100 }, bar.frame.points[1])
        assert.are.same(UP, stacked())
        letGo()
        client.cursor = { 500, 500 }
        client:nextFrame()
        assert.are.same({ "BOTTOMLEFT", UIParent, "BOTTOMLEFT", 100, 100 }, bar.frame.points[1], "let go")
        Addon.db.profile.barGrow = "down"
        Addon:ApplySettings()
        dragTo(107, 93)
        assert.are.same({ "TOPLEFT", UIParent, "TOPLEFT", 100, -994 }, bar.frame.points[1], "down when you say so")
        assert.are.same({}, client.errors)
    end)

    it("is as wide as your own blessings need, with room for what comes and goes", function()
        local profile = Addon.db.profile
        Addon:SetBlessing(ME, "WARRIOR", "kings")
        local function width()
            Addon:ApplySettings()
            client:advance(0.5)
            return bar.frame.width
        end
        Addon:GetModule("PassersBy").db.profile.social = "never"
        local whole = width()
        profile.barMine = true
        local one = width()
        assert.are.equal(whole - (#Addon.coverage.columns - 1) * 20, one, "one square beside the class")
        client.known[25780] = true
        client:fire("SPELLS_CHANGED")
        assert.are.equal(one, width(), "Righteous Fury and its time fit")
        Addon:GetModule("PassersBy").db.profile.social = "target"
        assert.are.equal(one + 20, width(), "room for somebody outside the group")
        Addon:SetOverride(ME, Addon.memberByName.Wyn, "might")
        assert.are.equal(one + 20, width(), "two squares have that room too")
    end)

    it("shows only your own blessings if you want, a row for each class that gets one", function()
        Addon:SetBlessing(BO, "WARRIOR", "might")
        Addon:SetBlessing(ME, "WARRIOR", "kings")
        client:advance(0.5)
        assert.is_not_nil(cell(bar, "WARRIOR", "might"))
        local wide = bar.frame.width
        Addon.db.profile.barMine = true
        Addon:ApplySettings()
        assert.is_nil(cell(bar, "WARRIOR", "might"))
        assert.is_nil(row(bar, "PALADIN"))
        local square = cell(bar, "WARRIOR", "kings")
        assert.are.equal(row(bar, "WARRIOR").cells[1], square, "beside the class")
        assert.are.equal("party2", square.frame.attributes.unit1)
        assert.are.equal("0/2", row(bar, "WARRIOR").label.text)
        assert.is_true(bar.frame.width <= wide)
        Addon:SetOverride(ME, Addon.memberByName.Wyn, "might")
        client:advance(0.5)
        assert.is_not_nil(cell(bar, "WARRIOR", "might"), "one player's own")
        assert.is_not_nil(cell(bar, "WARRIOR", "kings"))
        Addon.db.profile.barMine = false
        Addon:ApplySettings()
        assert.is_not_nil(row(bar, "PALADIN"))
        assert.are.same({}, client.errors)
    end)
end)

describe("the bar that fades out", function()
    local client, Addon, bar

    before_each(function()
        client = NewClient({ known = { 19740, 465 } }):login()
        Addon = client.Addon
        bar = Addon.bar
        Addon.db.profile.bar, Addon.db.profile.barFade = "always", true
        Addon:SetBlessing(ME, "PALADIN", "might")
        Addon:ApplySettings()
        client:advance(1)
    end)
    local function bless()
        client:buff("player", 19740, 300):advance(1)
    end

    it("goes when nothing needs a cast, and comes back when something does", function()
        assert.is_false(bar.faded, "might is missing")
        bless()
        assert.is_true(bar.faded)
        Addon:SetAura(ME, "devotion")
        client:advance(1)
        assert.is_false(bar.faded, "your aura is off")
        assert.are.equal(1, bar.frame.alpha)
        assert.are.same({}, client.errors)
    end)

    it("stays when the option is off", function()
        Addon.db.profile.barFade = false
        bless()
        assert.is_false(bar.faded)
    end)

    it("is there under the mouse, in combat and in the tour", function()
        bless()
        client.mouseOver = bar.frame
        client:run(bar.frame, "OnEnter")
        assert.is_false(bar.faded)
        client.mouseOver = nil
        client:run(bar.frame, "OnLeave")
        assert.is_true(bar.faded)
        client:combat(true)
        assert.is_false(bar.faded)
        client:combat(false):advance(1)
        assert.is_true(bar.faded)
        Addon:TourBar(true)
        assert.is_false(bar.faded)
        Addon:TourBar(false)
        assert.is_true(bar.faded)
    end)

    it("is there for somebody outside the group", function()
        bless()
        client:target({ name = "Ann", surname = "Far", class = "WARRIOR", level = 60 })
        client:advance(1)
        assert.is_not_nil(Addon.stranger)
        assert.is_false(bar.faded)
    end)

    it("starts over when it was hidden meanwhile", function()
        bless()
        Addon.db.profile.bar = "never"
        Addon:ApplySettings()
        assert.is_false(bar.faded)
    end)
end)

describe("the look", function()
    it("is ElvUI's when it is there", function()
        local client, Addon = start({ elvui = true })
        client:slash("")
        local window = Addon.window
        assert.are.equal("Transparent", window.frame.elvTemplate)
        assert.is_true(client.elvHandled.close[window.close])
        assert.is_true(client.elvHandled.button[window.buttons.auto])
        local might = cell(window, "WARRIOR", "might")
        assert.are.equal("Default", might.frame.elvTemplate)
        assert.is_number(might.who.elvFont)
        assert.is_true(window.chips[1].icon.elvCrop)
        assert.are.same({ 0.1, 0.1, 0.1, 1 }, cell(Addon.bar, "WARRIOR", "might").frame.borderColor)
        assert.are.same({ 0.2, 0.6, 0.9, 1 }, Addon.bar.grip[1].color, "its value colour")
    end)

    it("is its own beside ElvUI when the options say so", function()
        local client, Addon = start({ elvui = true })
        Addon.db.profile.elvui = false
        client:logout()
        client = NewClient({ elvui = true, saved = Saved() }):login()
        Addon = client.Addon
        client:slash("")
        local window = Addon.window
        assert.is_nil(window.frame.elvTemplate)
        assert.is_nil(client.elvHandled.close[window.close])
        assert.is_nil(client.elvHandled.button[window.buttons.auto])
        assert.are.same({ 1, 0.82, 0, 1 }, Addon.bar.grip[1].color)
        assert.is_true(Addon.tour.plain)
        assert.is_true(Addon.guide.plain)
        assert.are.same({}, client.errors)
    end)

    it("is EllesmereUI's when it is there: its font, and its border on a dark panel", function()
        local client, Addon = start({ ellesmere = true })
        client:slash("")
        local window, borders = Addon.window, client.ellesmereBorders
        assert.are.same({ 0, 0, 0, 1 }, borders[window.frame].color)
        assert.is_nil(window.frame.backdrop.edgeFile, "its border instead of the backdrop's")
        local might = cell(window, "WARRIOR", "might")
        assert.are.same({ "EllesmereFont", 11, "OUTLINE" }, might.who.font)
        assert.is_true(might.who.ellesmereShadow)
        assert.is_not_nil(borders[might.frame])
        local square = cell(Addon.bar, "WARRIOR", "might").frame
        assert.are.same({ 0, 0, 0, 1 }, borders[square].color, "coloured by Border, not by the backdrop")
        Addon.db.profile.barStyle = "transparent"
        Addon:ApplySettings()
        assert.are.equal(0, borders[Addon.bar.frame].color[4], "no border either")
        assert.is_not_nil(borders[square])
        Addon.db.profile.barStyle = "normal"
        Addon:ApplySettings()
        assert.are.equal(1, borders[Addon.bar.frame].color[4])
        assert.are.same({}, client.errors)
    end)

    it("is ElvUI's when both are there, and its own when the options leave EllesmereUI out", function()
        local client, Addon = start({ ellesmere = true, elvui = true })
        client:slash("")
        assert.are.equal("Transparent", Addon.window.frame.elvTemplate)
        assert.is_nil(client.ellesmereBorders[Addon.window.frame])
        Addon.db.profile.ellesmere = false
        client:logout()
        client = NewClient({ ellesmere = true, saved = Saved() }):login()
        client:slash("")
        assert.is_nil(client.ellesmereBorders[client.Addon.window.frame])
        assert.are.same({ 0, 0, 0, 1 }, client.Addon.window.frame.borderColor)
    end)

    it("the bar's background is see-through or gone if you want, the squares and the window as they were", function()
        local client, Addon = start()
        client:slash("")
        local frame, square = Addon.bar.frame, cell(Addon.bar, "WARRIOR", "might").frame
        local function style(name)
            Addon.db.profile.barStyle = name
            Addon:ApplySettings()
        end
        assert.are.equal(0.9, frame.backdropColor[4])
        style("translucent")
        assert.are.equal(0.4, frame.backdropColor[4])
        Addon.db.profile.barAlpha = 0.2
        Addon:ApplySettings()
        assert.are.equal(0.2, frame.backdropColor[4])
        style("transparent")
        assert.is_nil(frame.backdrop)
        assert.is_not_nil(square.backdrop)
        assert.is_not_nil(Addon.bar.handle.backdrop, "to drag it by")
        assert.are.equal(0.9, Addon.window.frame.backdropColor[4])
        style("normal")
        assert.is_not_nil(frame.backdrop)
        assert.are.equal(0.9, frame.backdropColor[4])
    end)

    it("the same with ElvUI's templates", function()
        local _, Addon = start({ elvui = true })
        local frame = Addon.bar.frame
        local seen = {}
        for _, name in ipairs({ "normal", "translucent", "transparent", "normal" }) do
            Addon.db.profile.barStyle = name
            Addon:ApplySettings()
            seen[#seen + 1] = frame.elvTemplate .. " " .. tostring(frame.customBackdropAlpha)
        end
        assert.are.same({ "Transparent nil", "Transparent 0.4", "NoBackdrop nil", "Transparent nil" }, seen)
    end)

    it("a class has a plus to fold it out, then a minus; ElvUI's own when it is there", function()
        for elvui, plus in pairs({ [false] = "Interface\\Buttons\\UI-PlusButton-Up", [true] = "elvui-plus" }) do
            local minus = plus:gsub("Plus", "Minus"):gsub("plus", "minus")
            local client, Addon = start({ elvui = elvui })
            client:slash("")
            local warriors = row(Addon.window, "WARRIOR")
            assert.is_true(warriors.toggle.shown)
            assert.are.equal(plus, warriors.toggle.texture)
            client:run(warriors.frame, "OnClick")
            assert.are.equal(minus, warriors.toggle.texture)
            assert.is_false(row(Addon.window, "Wyn").toggle.shown)
            client:run(warriors.frame, "OnClick")
            assert.are.equal(plus, warriors.toggle.texture)
        end
    end)

    it("crops the icons as ElvUI is set to, the pets' too", function()
        local client, Addon = start({ elvui = true, era = true })
        client.units.pet = { name = "Cat", class = "WARRIOR", level = 60 }
        client:fire("UNIT_PET", "player"):advance(1)
        assert.is_true(cell(Addon.bar, "WARRIOR", "might").icon.elvCrop)
        for _, row in ipairs(Addon.bar.rows) do
            assert.are.equal(row.class == "PET" or nil, row.icon.elvCrop, row.class)
        end
    end)
end)
