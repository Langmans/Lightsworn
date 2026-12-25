-- The hint that says what the next press of the wheel, the jump key or the key casts (Modules/CastKey/Hint.lua).

local ME = "Aldo Dawn"
local MIGHT, DEVOTION = 19740, 465

describe("the hint for the next press", function()
    local client, Addon

    local function start(borrow, key)
        client = NewClient({ known = { MIGHT, DEVOTION } }):login()
        Addon = client.Addon
        client.bindings = { CAMERAZOOMIN = "MOUSEWHEELUP", CAMERAZOOMOUT = "MOUSEWHEELDOWN", JUMP = "SPACE" }
        client.bindings[Addon.BLESS_COMMAND] = key
        Addon.db.profile.bar = "always"
        Addon:GetModule("CastKey").db.profile.borrow = borrow or "never"
        Addon:GetModule("CastKey").db.profile.barHint = true
        Addon:SetBlessing(ME, "PALADIN", "might")
        Addon:ApplySettings()
        client:advance(1)
    end
    local function shown()
        return Addon.hint.frame:IsShown()
    end
    ---The hint's two lines: what casts what, and on whom.
    local function lines()
        return Addon.hint.text.text, Addon.hint.who.text
    end

    it("is off until you choose it", function()
        start("wheel")
        Addon:GetModule("CastKey").db.profile.barHint = false
        Addon:Refresh()
        assert.is_false(shown())
    end)

    it("says what a turn of the wheel casts, with the wheel moving", function()
        start("wheel")
        assert.is_true(shown())
        local what, who = lines()
        assert.are.equal("Scroll: Blessing of Might", what)
        assert.are.equal("", who, "nobody named for yourself")
        assert.are.equal("wheel", Addon.hint.input)
    end)

    it("names who in the group it blesses", function()
        start("wheel")
        client:buff("player", MIGHT, 300)
        Addon.db.profile.soloAssign = false
        client:group({ { name = "Ann", surname = "Oak", class = "WARRIOR", level = 55 } })
        Addon:SetBlessing(ME, "WARRIOR", "might")
        client:advance(1)
        local _, who = lines()
        assert.are.equal("|cff3fbf3f55|r |cff7f7f7fAnn|r", who)
        local tint = Addon.hint.tint
        assert.are.equal("Interface\\AddOns\\" .. Addon.NAME .. "\\Art\\wheel-color", tint.texture)
        assert.are.same({ 0.5, 0.5, 0.5 }, tint.vertexColor, "in their class's colour")
        assert.are.same(Addon.hint.art.crop, tint.crop)
    end)

    it("names nobody whose name the game does not know yet", function()
        start("wheel")
        client:group({ { name = UNKNOWNOBJECT, class = "WARRIOR", level = 55 } })
        Addon:GetModule("CastKey"):ShowHint({ mode = "wheel", spell = "Blessing of Might", unit = "party1" })
        local _, who = lines()
        assert.are.equal("", who)
    end)

    it("is gold for yourself, or as the options colour it", function()
        start("wheel")
        assert.are.same({ 1, 0.82, 0 }, Addon.hint.tint.vertexColor)
        local profile = Addon:GetModule("CastKey").db.profile
        profile.hintOwnClass = true
        Addon:GetModule("CastKey"):ShowHint({ mode = "wheel", spell = "Blessing of Might", unit = "player" })
        assert.are.same({ 0.5, 0.5, 0.5 }, Addon.hint.tint.vertexColor, "your own class's")
        profile.hintClass = false
        profile.hintColor = { r = 0, g = 1, b = 0.5 }
        Addon:GetModule("CastKey"):ShowHint({ mode = "wheel", spell = "Blessing of Might", unit = "player" })
        assert.are.same({ 0, 1, 0.5 }, Addon.hint.tint.vertexColor, "the one you chose")
    end)

    it("plays its own drawing of the wheel or the key, frame by frame, with the key's name pressed along", function()
        start("wheel")
        local art = Addon.hint.art
        assert.are.equal("Interface\\AddOns\\" .. Addon.NAME .. "\\Art\\wheel", art.texture)
        assert.are.same({ 0, 1 / 8, 0, 1 }, art.crop)
        for _ = 1, 4 do
            client:nextFrame()
        end
        assert.are.same({ 1 / 8, 2 / 8, 0, 1 }, art.crop, "16 frames a second")
        Addon:Refresh()
        assert.are.same({ 1 / 8, 2 / 8, 0, 1 }, art.crop, "not from the start again")
        start("jump")
        art = Addon.hint.art
        assert.are.equal("Interface\\AddOns\\" .. Addon.NAME .. "\\Art\\key", art.texture)
        local at = Addon.hint.cap.points[1][5]
        for _ = 1, 16 do
            client:nextFrame()
        end
        assert.are.same({ 4 / 8, 5 / 8, 0, 1 }, art.crop)
        assert.are.equal(at - 2.5, Addon.hint.cap.points[1][5], "as deep as the cap")
        Addon.HideHint()
        local crop = art.crop
        client:nextFrame()
        assert.are.equal(crop, art.crop, "still while hidden")
    end)

    it("says what the jump key casts", function()
        start("jump")
        assert.are.equal("Jump: Blessing of Might", (lines()))
        assert.are.equal("key", Addon.hint.input)
        assert.are.equal("SpB", Addon.hint.cap.text, "shortened as ElvUI does")
        assert.are.equal(1, Addon.hint.cap.textScale)
    end)

    it("shortens a long key on the cap as ElvUI does, and makes it fit", function()
        start("never", "CTRL-ALT-SHIFT-BUTTON4")
        assert.are.equal("CTRL-ALT-SHIFT-BUTTON4: Blessing of Might", (lines()), "in full beside it")
        assert.are.equal("CASM4", Addon.hint.cap.text)
        assert.are.equal(2 / 3, Addon.hint.cap.textScale, "small enough for the cap")
    end)

    it("says what your key casts, also next to the wheel", function()
        start("never", "F")
        assert.are.equal("F: Blessing of Might", (lines()))
        assert.are.equal("F", Addon.hint.cap.text)
        assert.are.equal(1, Addon.hint.cap.textScale)
        start("wheel", "F")
        assert.are.equal("Scroll or F: Blessing of Might", (lines()))
    end)

    it("shows nothing without a wheel, jump key or key to cast with", function()
        start("never")
        assert.is_false(shown())
    end)

    it("shows nothing when nothing is needed, or in combat", function()
        start("wheel")
        client:buff("player", MIGHT, 300):advance(1)
        assert.is_false(shown())
        client:buff("player", MIGHT, nil):advance(1)
        assert.is_true(shown())
        client:combat(true)
        assert.is_false(shown())
        client:combat(false)
        assert.is_true(shown())
    end)

    it("names who is blessed outside the group: level by difficulty, name in class colour", function()
        start("wheel")
        Addon:GetModule("CastKey").db.profile.borrowSocial = true
        Addon:ApplySettings()
        client:buff("player", MIGHT, 300)
        client:target({ name = "Wyn", surname = "Far", class = "WARRIOR", level = 52 }):advance(1)
        local what, who = lines()
        assert.is_truthy(what:find("^Scroll: Blessing of Might"))
        assert.is_truthy(who:find("52", 1, true))
        assert.is_truthy(who:find("|cff7f7f7fWyn|r", 1, true))
        client:target({ name = "Xan", surname = "Far", class = "WARRIOR", level = 60 }):advance(1)
        local _, top = lines()
        assert.is_falsy(top:find("60", 1, true), "no level at the highest")
    end)

    it("can be shown on its own to drag it to its place", function()
        start("never")
        Addon:GetModule("CastKey").ShowHintToMove()
        assert.is_true(shown())
        local frame = Addon.hint.frame
        client:run(frame, "OnMouseDown", "LeftButton")
        frame:ClearAllPoints()
        frame:SetPoint("TOP", UIParent, "TOP", 10, -20)
        client:run(frame, "OnMouseUp", "LeftButton")
        assert.are.same({ point = "TOP", x = 10, y = -20 }, Addon:GetModule("CastKey").db.profile.hintPlace)
        assert.is_true(shown(), "until you right-click it")
        client:run(frame, "OnMouseUp", "RightButton")
        assert.is_false(shown())
        assert.are.same({}, client.errors)
    end)
end)
