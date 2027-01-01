-- What you keep on yourself (UI/BarOwn.lua): your aura, Righteous Fury, the seal for the boss and your Symbols of Kings,
-- as a row of the slim look or, with any look, on a bar of their own.

local ME, BO = "Aldo Dawn", "Bo Lee"
local DEVOTION, FURY, KINGS, GREATER = 465, 25780, 20217, 25898

local client, Addon, bar, own

---A paladin with Bo and Wyn, who knows Devotion Aura, Righteous Fury and a greater blessing.
local function start(opts)
    opts = opts or {}
    opts.barLook = opts.barLook or false
    opts.known = opts.known or { 19740, KINGS, GREATER, DEVOTION, FURY }
    client = NewClient(opts):login()
    Addon = client.Addon
    client:group({ { name = "Bo", surname = "Lee", class = "PALADIN" }, { name = "Wyn", class = "WARRIOR" } })
    client:receive(BO, "SELF nn7510nnnnnn@nnnnnnnnn"):takeSent()
    Addon:ClearAll()
    Addon:SetBlessing(Addon.player, "WARRIOR", "kings")
    client:advance(0.5)
    bar, own = Addon.bar, Addon.ownBar
end

---Changes a setting as the options do.
local function set(key, value)
    Addon.db.profile[key] = value
    Addon:ApplySettings()
    client:advance(0.5)
end

local function seen()
    local out = {}
    for _, key in ipairs({ "aura", "fury", "seal", "symbols" }) do
        if own.squares[key].frame:IsVisible() then out[#out + 1] = key end
    end
    return table.concat(out, " ")
end

local function color(square)
    return square.fill.color
end

local function tooltipHas(left)
    for _, line in ipairs(client.tooltipLines) do
        if line[1] and line[1]:find(left, 1, true) then return true end
    end
    return false
end

describe("yourself, part of the slim look", function()
    before_each(function()
        start()
        client.symbols = 45
        client:fire("BAG_UPDATE_DELAYED"):advance(0.5)
    end)
    after_each(function()
        assert.are.same({}, client.errors)
    end)

    it("is a row below the squares, with what there is of yours", function()
        assert.are.equal(bar.slim.frame, own.frame.parent)
        assert.are.equal("fury symbols", seen())
        Addon:SetAura(ME, "devotion")
        Addon:SetSeal(ME, "light")
        client:advance(0.5)
        assert.are.equal("aura fury symbols", seen(), "no Seal of Light yet")
        assert.are.equal("Devotion Aura", own.squares.aura.frame.attributes.spell1:match("^[^(]+"))
        assert.are.equal("45", own.squares.symbols.label.text)
        assert.are.equal("TOPLEFT", own.frame.points[1][1])
        assert.is_true(-own.frame.points[1][5] >= bar.slim.squares[1].frame.height + bar.slim.hero.frame.height)
        assert.are.equal(-own.frame.points[1][5] + own.frame.height, bar.frame.height)
    end)

    it("is above them on a bar that grows up", function()
        set("barGrow", "up")
        assert.are.equal("BOTTOMLEFT", own.frame.points[1][1])
        assert.is_true(own.frame.points[1][5] > 0)
    end)

    it("leaves no room when there is nothing in it", function()
        local high = bar.frame.height
        for _, key in ipairs({ "ownAura", "ownFury", "ownSeal", "ownSymbols" }) do
            set(key, false)
        end
        assert.are.equal("", seen())
        assert.is_true(bar.frame.height < high)
    end)

    it("says that Righteous Fury is on while you don't tank, takes it off, and keeps the bar there", function()
        client:buff("party1", 1, 600)
        client:buff("party2", KINGS, 600)
        assert.is_true(bar.faded)
        client:buff("player", FURY, 1500)
        assert.are.same(Addon.STATUS_COLORS.some, color(own.squares.fury))
        assert.are.equal("24m", own.squares.fury.label.text)
        assert.is_false(bar.faded)
        assert.are.equal("cancelaura", own.squares.fury.frame.attributes.type2)
        assert.are.equal("Righteous Fury", own.squares.fury.frame.attributes.spell2)
        set("ownFury", false)
        assert.is_true(bar.faded, "not on the bar: nothing to see there")
    end)

    it("has a tooltip on each, and on the symbols the way to the vendor and the window", function()
        Addon:SetAura(ME, "devotion")
        client:advance(0.5)
        for key, says in pairs({ aura = "Devotion Aura", fury = "Righteous Fury", symbols = "Symbols of Kings: 45" }) do
            client:run(own.squares[key].frame, "OnEnter")
            assert.is_true(tooltipHas(says), key)
        end
        local asked = 0
        Addon.GoToSymbols = function()
            asked = asked + 1
        end
        client:run(own.squares.symbols.frame, "OnClick", "LeftButton")
        assert.are.equal(1, asked)
        client:run(own.squares.symbols.frame, "OnClick", "RightButton")
        assert.is_true(Addon.window.frame.shown)
    end)

    it("counts few symbols in red", function()
        client.symbols = 3
        client:fire("BAG_UPDATE_DELAYED"):advance(6)
        assert.are.equal("|cffff4d4d3|r", own.squares.symbols.label.text)
    end)
end)

describe("yourself, on a bar of its own", function()
    local function apart(opts)
        start(opts)
        set("ownBar", "apart")
        Addon:SetAura(ME, "devotion")
        client:advance(0.5)
    end
    after_each(function()
        assert.are.same({}, client.errors)
    end)

    for _, look in ipairs({ "slim", "pallypower", "complete" }) do
        it("leaves the bar itself, in the look " .. look, function()
            apart({ barLook = look })
            client.symbols = 45
            client:fire("BAG_UPDATE_DELAYED"):advance(0.5)
            assert.are.equal(UIParent, own.frame.parent)
            assert.are.equal("aura fury symbols", seen())
            if look == "pallypower" then
                assert.is_false(bar.pally.aura.frame.shown)
                assert.is_false(bar.pally.fury.frame.shown)
            elseif look == "complete" then
                assert.is_false(bar.own.aura.frame.shown)
                assert.is_false(bar.own.fury.frame.shown)
                assert.are.equal("", bar.own.symbols.text)
            end
            set("ownBar", "part")
            assert.are.equal(look == "slim", own.frame:IsVisible())
        end)
    end

    it("closes the gap in the complete look, and keeps the row while it has who is outside the group", function()
        start({ barLook = "complete", known = { KINGS, FURY } })
        local high = bar.frame.height
        set("ownBar", "apart")
        Addon.OffersStrangers = function()
            return false
        end
        set("ownBar", "apart")
        assert.is_true(bar.frame.height < high)
        assert.are.equal(-3, bar.rows[1].frame.points[1][3])
        assert.is_false(bar.own.rest.shown)
        Addon.OffersStrangers = function()
            return true
        end
        set("ownBar", "apart")
        assert.are.equal(high, bar.frame.height)
        assert.is_true(bar.own.rest.shown)
    end)

    it("leaves PallyPower's look empty when there is nobody to bless either", function()
        apart({ barLook = "pallypower" })
        Addon:ClearAll()
        client:advance(0.5)
        assert.are.equal(1, bar.frame.height)
    end)

    it("glows there when your aura is next, but on Slim's large button", function()
        apart({ barLook = "complete" })
        assert.is_true(client.glowing[own.squares.aura.frame])
        set("barLook", "slim")
        assert.is_true(client.glowing[bar.slim.hero.spot])
        assert.is_falsy(client.glowing[own.squares.aura.frame])
    end)

    it("shows when its own setting says, whatever the bar does", function()
        apart()
        set("bar", "never")
        assert.is_true(own.frame:IsVisible())
        set("ownShow", "never")
        assert.is_false(own.frame:IsVisible())
        client:group({})
        set("ownShow", "always")
        assert.is_true(own.frame:IsVisible())
        Addon:SetModuleOn("Blessings", false)
        client:advance(1)
        assert.is_false(own.frame:IsVisible())
    end)

    it("is dragged by its handle, and stays there", function()
        apart()
        set("barLocked", false)
        client.mouseOver = own.frame
        client:run(own.frame, "OnEnter")
        assert.are.equal(1, own.handle.alpha)
        client:run(own.handle, "OnDragStart")
        assert.is_true(own.frame.moving)
        local wide, high = UIParent:GetWidth(), UIParent:GetHeight()
        own.frame.rect = { wide / 2 + 100, high / 2 - 220, 100, 40 }
        client:run(own.handle, "OnDragStop")
        assert.are.same({ x = 150, y = -200 }, Addon.db.profile.ownPlace)
        assert.are.same({ "CENTER", UIParent, "CENTER", 150, -200 }, own.frame.points[1])
        client:run(own.handle, "OnEnter")
        assert.is_true(tooltipHas("Drag"))
        client.mouseOver = nil
        client:run(own.frame, "OnLeave")
        assert.are.equal(0, own.handle.alpha)
        set("barLocked", true)
        assert.is_false(own.handle.shown)
        client:run(own.handle, "OnDragStart")
        assert.is_false(own.frame.moving)
    end)

    it("lets go when a fight begins, and only follows with its colours in it", function()
        apart()
        set("barLocked", false)
        client:run(own.handle, "OnDragStart")
        client:combat(true)
        assert.is_false(own.frame.moving)
        assert.is_false(own.handle.shown)
        client:buff("player", DEVOTION, 0)
        client:advance(1)
        assert.are.same(Addon.STATUS_COLORS.good, color(own.squares.aura))
        set("ownBar", "part")
        assert.are.equal(UIParent, own.frame.parent)
        client:combat(false)
        client:advance(1)
        assert.are.equal(bar.slim.frame, own.frame.parent)
    end)

    it("opens the window and the options from its handle", function()
        apart()
        client:run(own.handle, "OnClick", "LeftButton")
        assert.is_true(Addon.window.frame.shown)
    end)

    it("has a mover of its own with ElvUI, from the first time it is apart", function()
        start({ elvui = true })
        local name = Addon.Global("OwnBarMover")
        assert.is_nil(client.elvMovers[name])
        set("ownBar", "apart")
        local holder = client.elvMovers[name].parent
        assert.are.same({ "CENTER", holder, "CENTER" }, { unpack(own.frame.points[1], 1, 3) })
        client:run(own.handle, "OnDragStart")
        assert.is_falsy(own.frame.moving, "ElvUI moves it")
        client:run(own.handle, "OnClick", "LeftButton")
        assert.are.equal(name, client.elvMoveModes[1])
        client:run(own.handle, "OnEnter")
        assert.is_true(tooltipHas("ElvUI"))
    end)

    it("goes with the profile in EllesmereUI", function()
        start({ ellesmere = true })
        set("ownBar", "apart")
        local element = client.unlockElements[Addon.Global("OwnBarMover")]
        element.savePos(nil, "CENTER", "CENTER", 300, -100)
        local holder = element.getFrame()
        assert.are.equal(300, holder.points[1][4])
        Addon.db:SetProfile("Another")
        set("ownBar", "apart")
        assert.are_not.equal(300, holder.points[1][4])
    end)
end)

describe("the options of yourself", function()
    it("show when only apart, and the symbols where the look has them", function()
        start()
        local args = Addon.GetOptionsTable().args.bar.args.ownBox.args
        local function hidden(key)
            local Hidden = args[key].hidden
            return Hidden ~= nil and Hidden()
        end
        assert.is_true(hidden("ownShow"))
        assert.is_false(hidden("ownSymbols"))
        Addon.db.profile.barLook = "pallypower"
        assert.is_true(hidden("ownSymbols"))
        Addon.db.profile.ownBar = "apart"
        assert.is_false(hidden("ownShow"))
        assert.is_false(hidden("ownSymbols"))
    end)
end)
