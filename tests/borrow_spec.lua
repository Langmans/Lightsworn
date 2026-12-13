-- The scroll wheel and the jump key that cast what is needed most (UI/Borrow.lua).

local ME = "Aldo Dawn"
local MIGHT, DEVOTION, DRINK = 19740, 465, 430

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
        Addon.db.profile.borrow = mode or Addon.db.profile.borrow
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

    it("is none of yours until you choose it", function()
        start(nil)
        assert.are.equal("never", Addon.db.profile.borrow)
        assert.are.same({}, client.overrides)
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

    it("leaves a wheel that does something else alone", function()
        start("wheel")
        client.bindings.CAMERAZOOMIN, client.bindings.ACTIONBUTTON1 = "HOME", "MOUSEWHEELUP"
        Addon.db.profile.borrow = "never"
        Addon:ApplySettings()
        Addon.db.profile.borrow = "wheel"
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
        Addon.db.profile.borrowInTown = true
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

    it("is given back when you press it just before the fight", function()
        start("jump")
        press("SPACE")
        client:combat(true):advance(3)
        assert.are.equal("JUMP", does("SPACE"))
        assert.are.same({}, client.errors)
    end)
end)
