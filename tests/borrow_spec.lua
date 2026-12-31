-- The scroll wheel and the jump key that cast what is needed most (Modules/CastKey/Borrow.lua).

local ME = "Aldo Dawn"
local MIGHT, DEVOTION, DRINK, FORTITUDE = 19740, 465, 430, 1243

describe("a borrowed key", function()
    local client, Addon, player

    local function start(mode, opts)
        opts = opts or {}
        opts.known = { MIGHT, DEVOTION }
        client = NewClient(opts):login()
        Addon = client.Addon
        player = client.units.player
        client.bindings = { CAMERAZOOMIN = "MOUSEWHEELUP", CAMERAZOOMOUT = "MOUSEWHEELDOWN", JUMP = "SPACE" }
        Addon.db.profile.bar = "always"
        Addon:GetModule("CastKey").db.profile.borrow = mode or Addon:GetModule("CastKey").db.profile.borrow
        Addon:SetBlessing(ME, "PALADIN", "might")
        Addon:ApplySettings()
        client:advance(1)
    end
    ---What a key does now: the spell it casts, without its rank, or the game's own command.
    local function does(key)
        local click = client.overrides[key]
        return click and _G[click.name].attributes.spell:match("^[^(]+") or GetBindingAction(key)
    end
    local function press(key)
        client:press(key):advance(0.1)
    end
    ---The spell of yours goes off.
    local function land()
        client:fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", MIGHT):advance(3)
    end
    local function stranger(name, fields)
        local member = { name = name, surname = "Far", class = "WARRIOR", level = 60 }
        for key, value in pairs(fields or {}) do
            member[key] = value
        end
        return member
    end
    ---Whom the wheel blesses now: a unit, a macro, or nil when it only zooms.
    local function onWheel()
        local click = client.overrides.MOUSEWHEELUP
        local attributes = click and _G[click.name].attributes
        return attributes and (attributes.type == "macro" and attributes.macrotext or attributes.unit)
    end

    it("goes back to the game with the module off, and the hint with it", function()
        start("wheel")
        Addon:GetModule("CastKey").db.profile.barHint = true
        Addon:ApplySettings()
        client:advance(1)
        assert.are.equal("Blessing of Might", does("MOUSEWHEELUP"))
        assert.is_true(Addon.hint.frame:IsShown())
        Addon:SetModuleOn("CastKey", false)
        client:advance(1)
        assert.are.equal("CAMERAZOOMIN", does("MOUSEWHEELUP"))
        assert.is_false(Addon.hint.frame:IsShown())
        Addon:SetModuleOn("CastKey", true)
        client:advance(1)
        assert.are.equal("Blessing of Might", does("MOUSEWHEELUP"))
        assert.are.same({}, client.errors)
    end)

    it("is none of yours until you choose it", function()
        start(nil)
        assert.are.equal("never", Addon:GetModule("CastKey").db.profile.borrow)
        assert.are.same({}, client.overrides)
    end)

    it("casts on yourself also while the bar is hidden by its setting", function()
        for _, show in ipairs({ "group", "never" }) do
            start("wheel")
            client:slash("bar " .. show):advance(1)
            assert.is_false(Addon.bar.frame.shown, show)
            assert.are.equal("Blessing of Might", does("MOUSEWHEELUP"), show)
        end
    end)

    it("casts on the scroll wheel, which zooms all the same", function()
        start("wheel")
        assert.are.equal("Blessing of Might", does("MOUSEWHEELUP"))
        assert.are.equal("Blessing of Might", does("MOUSEWHEELDOWN"))
        assert.are.equal("JUMP", does("SPACE"))
        press("MOUSEWHEELUP")
        assert.are.equal(1, client.zoom)
        client:advance(3)
        press("MOUSEWHEELDOWN")
        assert.are.equal(0, client.zoom)
        assert.are.same({}, client.errors)
    end)

    it("casts on the jump key, and jumps again right after", function()
        start("jump")
        assert.are.equal("Blessing of Might", does("SPACE"))
        assert.are.equal("CAMERAZOOMIN", does("MOUSEWHEELUP"))
        press("SPACE")
        assert.are.equal("JUMP", does("SPACE"), "while the spell lands")
        client:advance(3)
        assert.are.equal("Blessing of Might", does("SPACE"), "it did not land")
        client:buff("player", MIGHT, 300):advance(1)
        assert.are.equal("JUMP", does("SPACE"), "nothing is needed")
    end)

    it("casts a blessing that runs out soon, as many seconds before as the options say", function()
        start("wheel")
        client:buff("player", MIGHT, 300):advance(230)
        assert.are.equal("CAMERAZOOMIN", does("MOUSEWHEELUP"))
        client:advance(15)
        assert.are.equal("Blessing of Might", does("MOUSEWHEELUP"), "less than a minute")
        assert.is_truthy(Addon.bar.glowing)
        client:buff("player", MIGHT, 300):advance(1)
        assert.are.equal("CAMERAZOOMIN", does("MOUSEWHEELUP"), "cast again")
        Addon.db.profile.blessLow = 0
        client:advance(290)
        assert.are.equal("CAMERAZOOMIN", does("MOUSEWHEELUP"), "not before it is gone")
        client:advance(15)
        assert.are.equal("Blessing of Might", does("MOUSEWHEELUP"))
        assert.are.same({}, client.errors)
    end)

    it("goes to who has no blessing before who still has one for a moment", function()
        start("wheel")
        client:group({
            { name = "Ana", surname = "Far", class = "WARRIOR" },
            { name = "Bob", surname = "Far", class = "WARRIOR" },
            { name = "Cid", surname = "Far", class = "ROGUE" },
            { name = "Dan", surname = "Far", class = "WARRIOR", away = true },
        })
        Addon:SetBlessing(ME, "WARRIOR", "might")
        Addon:SetBlessing(ME, "ROGUE", "might")
        client:buff("player", MIGHT, 3000):buff("player", DEVOTION, 0)
        client:buff("party1", MIGHT, 50):buff("party2", MIGHT, 40):advance(1)
        assert.are.equal("party3", onWheel())
        client:buff("party3", MIGHT, 3000):advance(1)
        assert.are.equal("party2", onWheel(), "then the first to run out")
    end)

    it("goes to who is in sight and runs out before a whole class behind a wall", function()
        start("wheel")
        local members = { { name = "Cid", surname = "Far", class = "ROGUE" } }
        for index = 1, 20 do
            members[index + 1] = { name = "W" .. index, surname = "Far", class = "WARRIOR" }
        end
        client:group(members, true)
        Addon:SetBlessing(ME, "WARRIOR", "might")
        Addon:SetBlessing(ME, "ROGUE", "might")
        Addon.OutOfSight = function(unit)
            return select(2, UnitClass(unit)) == "WARRIOR"
        end
        client:buff("raid1", MIGHT, 3000):buff("raid1", DEVOTION, 0):buff("raid2", MIGHT, 40):advance(1)
        assert.are.equal("raid2", onWheel())
    end)

    it("leaves a wheel that does something else alone", function()
        start("wheel")
        client.bindings.CAMERAZOOMIN, client.bindings.ACTIONBUTTON1 = "HOME", "MOUSEWHEELUP"
        Addon:GetModule("CastKey").db.profile.borrow = "never"
        Addon:ApplySettings()
        Addon:GetModule("CastKey").db.profile.borrow = "wheel"
        Addon:ApplySettings()
        assert.are.equal("ACTIONBUTTON1", does("MOUSEWHEELUP"))
        assert.are.equal("CAMERAZOOMIN", does("HOME"))
        assert.are.equal("Blessing of Might", does("MOUSEWHEELDOWN"))
    end)

    it("is given back in combat, in town, on a mount, and while you drink", function()
        start("jump")
        client:combat(true)
        assert.are.equal("JUMP", does("SPACE"))
        client:combat(false):advance(1)
        assert.are.equal("Blessing of Might", does("SPACE"))
        for _, field in ipairs({ "resting", "mounted", "onTaxi" }) do
            client[field] = true
            Addon:Refresh()
            assert.are.equal("JUMP", does("SPACE"), field)
            client[field] = nil
            Addon:Refresh()
            assert.are.equal("Blessing of Might", does("SPACE"))
        end
        client:buff("player", DRINK, 20)
        assert.are.equal("JUMP", does("SPACE"), "drinking")
        player.buffs = {}
        Addon:Refresh()
        assert.are.equal("Blessing of Might", does("SPACE"))
        assert.are.same({}, client.errors)
    end)

    it("casts in a town too if you want", function()
        start("wheel")
        client.resting = true
        Addon:GetModule("CastKey").db.profile.borrowInTown = true
        Addon:ApplySettings()
        assert.are.equal("Blessing of Might", does("MOUSEWHEELUP"))
        client.mounted = true
        Addon:Refresh()
        assert.are.equal("CAMERAZOOMIN", does("MOUSEWHEELUP"), "still not on a mount")
    end)

    it("follows you onto a mount at once", function()
        start("jump")
        client.mounted = true
        client:fire("PLAYER_MOUNT_DISPLAY_CHANGED"):advance(0.5)
        assert.are.equal("JUMP", does("SPACE"))
    end)

    it("leaves who is outside the group to the bar until you choose it", function()
        start("wheel")
        client:buff("player", MIGHT, 300)
        client:target(stranger("Wyn"))
        assert.is_not_nil(Addon.stranger)
        assert.is_nil(onWheel())
    end)

    local function startSocial()
        start("wheel")
        Addon:GetModule("CastKey").db.profile.borrowSocial = true
        Addon:ApplySettings()
    end

    it("blesses who is offered one outside the group, after your own", function()
        startSocial()
        client:target(stranger("Wyn"))
        assert.are.equal("player", onWheel())
        client:buff("player", MIGHT, 300):advance(1)
        assert.are.equal("target", onWheel())
        assert.are.equal("Blessing of Might", does("MOUSEWHEELUP"))
        press("MOUSEWHEELUP")
        land()
        assert.is_nil(Addon.stranger, "passed over: they have one now")
        assert.is_nil(onWheel())
        assert.are.same({}, client.errors)
    end)

    it("leaves who is too far or would flag you for PvP", function()
        startSocial()
        client:buff("player", MIGHT, 300)
        client:target(stranger("Wyn", { far = true }))
        assert.is_not_nil(Addon.stranger)
        assert.is_nil(onWheel())
        client:target(stranger("Wyn", { pvp = true }))
        assert.is_true(Addon.stranger.flags)
        assert.is_nil(onWheel())
    end)

    it("leaves everyone near to the bar in a crowd, but not your target", function()
        startSocial()
        Addon:GetModule("PassersBy").db.profile.social = "nearby"
        Addon:GetModule("PassersBy").db.profile.crowd = 2
        client:buff("player", MIGHT, 300)
        client.units.nameplate1 = stranger("Wyn")
        client:fire("NAME_PLATE_UNIT_ADDED", "nameplate1"):advance(1)
        assert.is_truthy(onWheel():find("Wyn", 1, true), "a passer-by")
        client.units.nameplate2 = stranger("Xan")
        client.units.nameplate3 = stranger("Yve")
        client:fire("NAME_PLATE_UNIT_ADDED", "nameplate3"):advance(1)
        assert.is_true(Addon.crowded)
        assert.is_not_nil(Addon.stranger, "the bar still offers them")
        assert.is_nil(onWheel(), "in a crowd")
        client:target(stranger("Zed"))
        assert.are.equal("target", onWheel())
    end)

    it("tries somebody outside the group once in a while, not at every turn", function()
        startSocial()
        client:buff("player", MIGHT, 300)
        client:target(stranger("Wyn"))
        press("MOUSEWHEELUP")
        client:advance(5)
        assert.is_not_nil(Addon.stranger, "it did not land")
        assert.is_nil(onWheel())
        client:target(stranger("Xan"))
        assert.are.equal("target", onWheel(), "somebody else")
        client:target(stranger("Wyn")):advance(40)
        assert.are.equal("target", onWheel())
    end)

    it("gives back to who buffed you, also where the bar only came up for them", function()
        startSocial()
        Addon.db.profile.bar = "group"
        Addon:ApplySettings()
        client:buff("player", MIGHT, 300):advance(1)
        client.units.nameplate1 = stranger("Wyn")
        player.sources = { [FORTITUDE] = "nameplate1" }
        client:buff("player", FORTITUDE, 1800):advance(1)
        assert.is_truthy(onWheel():find("Wyn", 1, true))
        client.resting = true
        Addon:Refresh()
        assert.is_nil(onWheel(), "in a town")
        client.resting = nil
        client:target(stranger("Wyn")):advance(1)
        assert.are.equal("target", onWheel())
        client:buff("target", MIGHT, 300):advance(1)
    end)

    it("is given back when you press it just before the fight", function()
        start("jump")
        press("SPACE")
        client:combat(true):advance(3)
        assert.are.equal("JUMP", does("SPACE"))
        assert.are.same({}, client.errors)
    end)
end)
