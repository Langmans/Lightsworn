-- The bar's other two looks: Slim (UI/BarSlim.lua), the one at first, and PallyPower's (UI/BarPally.lua). What they
-- share with the complete one, who is next and the skipping (UI/BarCasts.lua), is here too.

local ME, BO = "Aldo Dawn", "Bo Lee"
local MIGHT, KINGS = 19740, 20217

local function member(name, class, fields)
    local out = { name = name, class = class or "WARRIOR" }
    for key, value in pairs(fields or {}) do
        out[key] = value
    end
    return out
end

local function tooltipHas(client, left)
    for _, line in ipairs(client.tooltipLines) do
        if line[1] and line[1]:find(left, 1, true) then return true end
    end
    return false
end

local function shown(squares)
    local out = {}
    for _, square in ipairs(squares or {}) do
        if square.frame:IsVisible() then out[#out + 1] = square end
    end
    return out
end

local client, Addon, bar
---A paladin with Bo, Wyn and Xan, who gives the warriors Kings; the bar in this look, or the one at first.
local function start(look, opts)
    opts = opts or {}
    opts.barLook, opts.known = look or false, opts.known or { MIGHT, 19742, KINGS, 465 }
    client = NewClient(opts):login()
    Addon = client.Addon
    client:group({ member("Bo", "PALADIN", { surname = "Lee" }), member("Wyn"), member("Xan") }, opts.raid)
    client:receive(BO, "SELF nn7510nnnnnn@nnnnnnnnn"):takeSent()
    Addon:ClearAll()
    Addon:SetBlessing(Addon.player, "WARRIOR", "kings")
    client:advance(0.5)
    bar = Addon.bar
end

describe("the bar's look", function()
    it("is Slim at first, and changes at once with the setting, after combat when in it", function()
        start()
        assert.are.equal("slim", Addon.db.profile.barLook)
        assert.is_true(bar.slim.frame:IsVisible())
        client:combat(true)
        Addon.db.profile.barLook = "pallypower"
        Addon:ApplySettings()
        assert.is_true(bar.slim.frame:IsVisible())
        client:combat(false)
        assert.is_false(bar.slim.frame:IsVisible())
        assert.is_true(bar.pally.frame:IsVisible())
        Addon.db.profile.barLook = "complete"
        Addon:ApplySettings()
        assert.is_false(bar.pally.frame:IsVisible())
        assert.is_true(bar.own.aura.frame:IsVisible())
        assert.are.same({}, client.errors)
    end)

    it("changes nothing about what the key casts", function()
        for _, look in ipairs({ "slim", "pallypower", "complete" }) do
            start(look)
            assert.are.equal("Blessing of Kings", LightworkBless.attributes.spell, look)
            assert.are.equal("party2", LightworkBless.attributes.unit, look)
        end
    end)

    it("has only its own settings in the options", function()
        start()
        local args = Addon.GetOptionsTable().args.bar.args
        local function hidden(box, key)
            local Hidden = args[box].args[key].hidden
            return Hidden ~= nil and Hidden()
        end
        for look, only in pairs({ slim = "slimFade", pallypower = "barFade", complete = "barFade" }) do
            Addon.db.profile.barLook = look
            assert.are.equal(look ~= "complete", hidden("lookBox", "barSize"), look)
            assert.are.equal(look ~= "complete", hidden("lookBox", "barStyle"), look)
            assert.are.equal(look ~= "complete", hidden("showBox", "barMine"), look)
            assert.are.equal(only ~= "slimFade", hidden("showBox", "slimFade"), look)
            assert.are.equal(only ~= "barFade", hidden("showBox", "barFade"), look)
        end
    end)
end)

describe("Slim", function()
    local slim, hero
    local function use(opts)
        start(nil, opts)
        slim = bar.slim
        hero = slim.hero
    end
    before_each(function()
        use()
    end)
    local function skip()
        client:run(hero.frame, "PostClick", "RightButton", true)
        client:run(hero.frame, "PostClick", "RightButton", false)
    end

    it("has one large button for who is next, with how far the group is", function()
        assert.are.equal("Wyn", hero.name.text)
        assert.are.equal("Kings", hero.what.text)
        assert.are.equal("0/2", hero.count.text)
        assert.are.equal("Blessing of Kings", hero.frame.attributes.spell1)
        assert.are.equal("party2", hero.frame.attributes.unit1)
        assert.is_true(client.glowing[hero.spot])
        client:buff("party2", KINGS, 600)
        assert.are.equal("Xan", hero.name.text)
        assert.are.equal("1/2", hero.count.text)
        assert.are.equal("party3", hero.frame.attributes.unit1)
        assert.are.equal(0.5, hero.done.width / hero.frame.width)
    end)

    it("says so when everybody is done, fades, and is back when something is needed", function()
        client:buff("party2", KINGS, 600):buff("party3", KINGS, 600)
        assert.are.equal("Done", hero.name.text)
        assert.are.equal("2/2", hero.count.text)
        assert.is_nil(hero.frame.attributes.type1)
        assert.is_true(bar.faded)
        client:buff("party3", KINGS)
        assert.is_false(bar.faded)
        assert.are.equal("Xan", hero.name.text)
        Addon.db.profile.slimFade = false
        client:buff("party3", KINGS, 600)
        assert.is_false(bar.faded)
    end)

    it("says when who still needs it is out of reach", function()
        client:buff("party2", KINGS, 600)
        client.units.party3.far = true
        client:advance(6)
        assert.are.equal("Waiting", hero.name.text)
        assert.are.equal("1/2", hero.count.text)
        assert.is_nil(hero.frame.attributes.type1)
        assert.is_false(bar.faded)
    end)

    it("your own aura and Righteous Fury come first", function()
        Addon:SetAura(Addon.player, "devotion")
        client:advance(0.5)
        assert.are.equal("Devotion Aura", hero.name.text)
        assert.are.equal("player", hero.frame.attributes.unit1)
        client:run(hero.frame, "OnEnter")
        assert.is_true(tooltipHas(client, "Devotion Aura"))
        client:buff("player", 465, 0)
        assert.are.equal("Wyn", hero.name.text)
    end)

    it("has Righteous Fury on it when you tank without", function()
        use({ known = { KINGS, 25780 } })
        Addon.db.profile.furyMode = "always"
        Addon:ApplySettings()
        assert.are.equal("Righteous Fury", hero.name.text)
        client:run(hero.frame, "OnEnter")
        assert.is_true(tooltipHas(client, "Righteous Fury"))
    end)

    it("is where the tour points, when it casts", function()
        local look = Addon.BarParts.looks.slim
        assert.are.equal(hero.frame, look.FirstCasting(bar))
        Addon:ClearAll()
        client:advance(0.5)
        assert.is_nil(look.FirstCasting(bar))
    end)

    it("a right-click skips a player for a while, for the key too", function()
        skip()
        assert.are.equal("Xan", hero.name.text)
        assert.are.equal("party3", LightworkBless.attributes.unit)
        skip()
        assert.are.equal("Waiting", hero.name.text)
        assert.is_nil(LightworkBless.attributes.type)
        client:advance(301)
        assert.are.equal("Wyn", hero.name.text)
    end)

    it("a right-click in combat skips nobody", function()
        client:combat(true)
        skip()
        client:combat(false)
        assert.are.equal("Wyn", hero.name.text)
    end)

    it("offers somebody outside the group when nobody in it needs anything", function()
        client:target({ name = "Zed", class = "MAGE" })
        assert.are.equal("Wyn", hero.name.text)
        client:buff("party2", KINGS, 600):buff("party3", KINGS, 600)
        assert.are.equal("Zed", hero.name.text)
        assert.are.equal("target", hero.frame.attributes.unit1)
        assert.is_false(bar.faded)
        client:run(hero.frame, "OnEnter")
        assert.is_true(tooltipHas(client, "Zed"))
        client:combat(true)
        assert.are.equal("Done", hero.name.text, "it could not follow another target in combat")
        assert.is_nil(hero.frame.attributes.type1)
        client:combat(false)
        assert.are.equal("Zed", hero.name.text)
        skip()
        assert.are.equal("Done", hero.name.text)
    end)

    it("has a square per player in a party, each with a cast of its own", function()
        Addon:SetBlessing(Addon.player, "PALADIN", "might")
        client:advance(0.5)
        local squares = shown(slim.squares)
        assert.are.equal(4, #squares)
        local xan = squares[4]
        assert.are.equal("Xan", xan.label.text)
        assert.are.equal("party3", xan.frame.attributes.unit1)
        assert.are.equal("Blessing of Kings", xan.frame.attributes.spell1)
        assert.are.same(Addon.STATUS_COLORS.missing, xan.fill.color)
        client:buff("party3", KINGS, 600)
        assert.are.same(Addon.STATUS_COLORS.good, xan.fill.color)
        client:run(xan.frame, "OnEnter")
        assert.is_true(tooltipHas(client, "Xan"))
        assert.is_false(tooltipHas(client, "Wyn"), "only this player")
        client.units.party3.far = true
        client:advance(6)
        assert.is_nil(xan.frame.attributes.type1)
    end)

    it("has a square per class in a raid", function()
        use({ raid = true })
        local squares = shown(slim.squares)
        assert.are.equal(1, #squares)
        assert.are.equal("0/2", squares[1].label.text)
        assert.are.equal("raid3", squares[1].frame.attributes.unit1)
        client:buff("raid3", KINGS, 600)
        assert.are.equal("1/2", squares[1].label.text)
        assert.are.equal("raid4", squares[1].frame.attributes.unit1)
        assert.are.same(Addon.STATUS_COLORS.some, squares[1].fill.color)
        client:run(squares[1].frame, "OnEnter")
        assert.is_true(tooltipHas(client, "Kings: Warrior"))
    end)

    it("in combat keeps its casts, and colours and counts go on", function()
        client:combat(true)
        client:buff("party2", KINGS, 600)
        assert.are.equal("1/2", hero.count.text)
        assert.are.equal("party2", hero.frame.attributes.unit1)
        assert.are.same(Addon.STATUS_COLORS.good, shown(slim.squares)[1].fill.color)
        client:group({})
        client:run(hero.frame, "OnEnter"):run(shown(slim.squares)[1].frame, "OnEnter")
        assert.are.same({}, client.errors)
        client:combat(false)
    end)

    it("grows up in the lower half of the screen, the large button lowest", function()
        assert.are.equal("TOP", slim.side)
        Addon.db.profile.barGrow = "up"
        client.cursor = { 300, 300 }
        Addon.db.profile.barPlace.point = "BOTTOMLEFT"
        Addon:ApplySettings()
        assert.are.equal("BOTTOM", slim.side)
        assert.are.equal("BOTTOMLEFT", hero.frame.points[1][1])
    end)
end)

describe("PallyPower's look", function()
    local pally
    before_each(function()
        start("pallypower")
        pally = bar.pally
    end)

    it("has a wide button per class you bless, with who still needs it and the time", function()
        local buttons = shown(pally.classes)
        assert.are.equal(1, #buttons)
        local warriors = buttons[1]
        assert.are.equal("2", warriors.count.text)
        assert.are.equal("", warriors.time.text)
        assert.are.same(Addon.STATUS_COLORS.missing, warriors.fill.color)
        assert.is_true(client.glowing[warriors.spot])
        client:buff("party2", KINGS, 610)
        assert.are.equal("1", warriors.count.text)
        assert.are.equal("10m", warriors.time.text)
        assert.are.same(Addon.STATUS_COLORS.some, warriors.fill.color)
        client:buff("party3", KINGS, 900)
        assert.are.equal("", warriors.count.text)
        assert.are.same(Addon.STATUS_COLORS.good, warriors.fill.color)
        client:run(warriors.frame, "OnEnter")
        assert.is_true(tooltipHas(client, "Kings: Warrior"))
    end)

    it("a left-click casts the greater blessing, a right-click the plain one", function()
        start("pallypower", { known = { KINGS, 25898, 465 } })
        local attributes = shown(bar.pally.classes)[1].frame.attributes
        assert.are.equal("Greater Blessing of Kings", attributes.spell1)
        assert.are.equal("Blessing of Kings", attributes.spell2)
    end)

    it("has your own aura above the classes, and Righteous Fury when you know it", function()
        assert.are.equal(1, #shown({ pally.aura, pally.fury }))
        Addon:SetAura(Addon.player, "devotion")
        client:advance(0.5)
        assert.is_true(client.glowing[pally.aura.spot])
        assert.are.equal("Devotion Aura", LightworkBless.attributes.spell:gsub("%(.*", ""))
        client:run(pally.aura.frame, "OnEnter")
        assert.is_true(tooltipHas(client, "Devotion Aura"))
        start("pallypower", { known = { KINGS, 465, 25780 } })
        assert.are.equal(2, #shown({ bar.pally.aura, bar.pally.fury }))
        client:buff("player", 25780, 1500)
        assert.are.equal("24m", bar.pally.fury.time.text)
        client:run(bar.pally.fury.frame, "OnEnter")
        assert.is_true(tooltipHas(client, "Righteous Fury"))
    end)

    it("folds the players of a class out under the mouse, in combat too", function()
        Addon:SetBlessing(Addon.player, "PALADIN", "might")
        client:advance(0.5):combat(true)
        local buttons = shown(pally.classes)
        local first, second = buttons[1], buttons[2]
        assert.are.equal(0, #shown(first.players))
        client:hover(first.frame)
        assert.are.equal(2, #shown(first.players))
        client:hover(second.frame)
        assert.are.equal(0, #shown(first.players), "one at a time")
        assert.are.equal(2, #shown(second.players))
        assert.are.equal(second.foldout, client.autoHide.frame)
        assert.is_true(client.autoHide.with[second.frame])
        assert.are.same({}, client.errors)
    end)

    it("each of them has a cast of their own", function()
        client:hover(shown(pally.classes)[1].frame)
        local xan = shown(shown(pally.classes)[1].players)[2]
        assert.are.equal("Xan", xan.name.text)
        assert.are.equal("party3", xan.frame.attributes.unit1)
        assert.are.equal("party3", xan.frame.attributes.unit2)
        client:buff("party3", KINGS, 610)
        assert.are.equal("10m", xan.time.text)
        assert.are.same(Addon.STATUS_COLORS.good, xan.fill.color)
        client:run(xan.frame, "OnEnter")
        assert.is_true(tooltipHas(client, "Xan"))
        client:combat(true):group({ member("Wyn") }):run(xan.frame, "OnEnter"):combat(false)
        assert.are.same({}, client.errors)
        client:hover(shown(pally.classes)[1].frame)
        assert.are.equal(1, #shown(shown(pally.classes)[1].players))
    end)

    it("is where the tour points, when a class casts", function()
        local look = Addon.BarParts.looks.pallypower
        assert.are.equal(shown(pally.classes)[1].frame, look.FirstCasting(bar))
        Addon:ClearAll()
        client:advance(0.5)
        assert.is_nil(look.FirstCasting(bar))
    end)

    it("folds out to the left when the bar hangs on the right", function()
        assert.are.equal("TOPLEFT", shown(pally.classes)[1].foldout.points[1][1])
        Addon.db.profile.barPlace = { point = "TOPRIGHT", x = -10, y = -10, grow = "auto", side = "auto" }
        Addon:ApplySettings()
        assert.are.equal("TOPRIGHT", shown(pally.classes)[1].foldout.points[1][1])
    end)

    it("shows somebody outside the group on a button of its own", function()
        assert.is_false(pally.social.frame.shown)
        client:target({ name = "Zed", class = "MAGE" })
        assert.is_true(pally.social.frame.shown)
        assert.are.equal("Zed", pally.social.name.text)
        assert.are.equal("target", pally.social.frame.attributes.unit1)
        client:run(pally.social.frame, "OnEnter")
        assert.is_true(tooltipHas(client, "Zed"))
        client:combat(true)
        assert.is_false(pally.social.frame.shown, "it could not follow another target in combat")
        client:combat(false):run(pally.social.frame, "PostClick", "RightButton", false)
        assert.is_false(pally.social.frame.shown)
    end)

    it("a class that left during combat stays, empty, until after it", function()
        client:combat(true):group({ member("Bo", "PALADIN", { surname = "Lee" }) })
        local warriors = shown(pally.classes)[1]
        assert.are.equal("", warriors.count.text)
        client:run(warriors.frame, "OnEnter")
        client:combat(false)
        assert.are.equal(0, #shown(pally.classes))
        assert.are.same({}, client.errors)
    end)
end)

describe("what the guide says of the right button", function()
    ---@param look string
    ---@return string
    local function barPage(look)
        local client = NewClient({ barLook = look, known = { KINGS } }):login()
        local text = {}
        for _, page in ipairs(client.Addon.guide.pages) do
            for _, line in ipairs(page.Lines()) do
                text[#text + 1] = line.text
            end
        end
        return table.concat(text, "\n")
    end

    it("follows the look", function()
        assert.is_truthy(barPage("slim"):find("skip the player", 1, true))
        assert.is_nil(barPage("complete"):find("skip the player", 1, true))
    end)
end)
