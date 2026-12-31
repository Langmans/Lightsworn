-- The key that resurrects whoever should be next (Modules/Rescues/Resurrect.lua).

local REDEMPTION, REDEMPTION_2, RESURRECTION, REVIVE = 7328, 10322, 2006, 437138

local function dead(name, class, more)
    local member = { name = name, class = class, dead = true, level = 60 }
    for key, value in pairs(more or {}) do
        member[key] = value
    end
    return member
end

local function login(members, opts, raid)
    opts = opts or {}
    opts.known = opts.known or { 19740, REDEMPTION, REDEMPTION_2 }
    local client = NewClient(opts):login()
    client:group(members, raid):advance(5)
    return client, client.Addon:GetModule("Rescues")
end

local function page()
    return LibStub("AceConfigRegistry-3.0"):GetOptionsTable("Lightwork", "dialog", "test-1").args.modules.args.Rescues.args
end

---Presses the key: whom it casts on, by name.
local function press(client)
    local button = _G[client.Addon.Global("Resurrect")]
    button.scripts.PreClick(button, "LeftButton", true)
    button.scripts.PreClick(button, "LeftButton", false)
    if button:GetAttribute("type") ~= "spell" then return nil end
    return UnitName(button:GetAttribute("unit")), button:GetAttribute("spell")
end

local casts = 0
---Somebody begins to resurrect a member, by any addon or none; `ending`: the event it ends with.
local function raise(client, caster, unit, ending)
    casts = casts + 1
    local by, spell, cast = client.units[caster], RESURRECTION, "cast" .. casts
    by.casting = { spell = spell, target = client.units[unit].name }
    client.units[unit].resurrecting = true
    if caster == "player" then client:fire("UNIT_SPELLCAST_SENT", caster, by.casting.target, cast, spell) end
    client:fire("UNIT_SPELLCAST_START", caster, cast, spell)
    client:fire("INCOMING_RESURRECT_CHANGED", unit)
    if not ending then return end
    by.casting, client.units[unit].resurrecting = nil, false
    client:fire(ending, caster, cast, spell)
    client:fire("INCOMING_RESURRECT_CHANGED", unit)
end

describe("the key that resurrects", function()
    ---Presses until nobody is left, each standing up at once.
    local function pressAll(client)
        local order = {}
        for index = 1, 40 do
            local name = press(client)
            if not name then break end
            order[index] = name
            for _, member in pairs(client.units) do
                if member.name == name then member.dead = false end
            end
        end
        return order
    end

    it("takes the others by how much they have to do before the next pull", function()
        local client = login({
            dead("War", "WARRIOR"),
            dead("Rog", "ROGUE"),
            dead("Hun", "HUNTER"),
            dead("Loc", "WARLOCK"),
            dead("Low", "MAGE", { level = 50 }),
            dead("Mag", "MAGE"),
            dead("Tom", "WARRIOR", { role = "TANK", level = 55 }),
        }, nil, true)
        assert.are.same({ "Tom", "Mag", "Low", "Loc", "Hun", "Rog", "War" }, pressAll(client))
    end)

    it("takes who can resurrect first, then the tanks, then the others", function()
        local client = login({
            dead("Anna", "MAGE", { level = 58 }),
            dead("Cas", "MAGE"),
            dead("Tom", "WARRIOR", { role = "TANK", level = 55 }),
            dead("Dee", "DRUID"),
        })
        assert.are.same({ "Dee", "Tom", "Cas", "Anna" }, pressAll(client))
        assert.is_nil(press(client))
        assert.is_truthy(client.printed[#client.printed]:find(client.Addon.L.RESURRECT_NOBODY, 1, true))
        assert.are.same({}, client.errors)
    end)

    it("casts the spell of your class, and is not there for who has none", function()
        local client = login({ dead("Eve", "PRIEST") })
        assert.are.equal("Redemption", select(2, press(client)))
        client = login({ dead("Eve", "PRIEST") }, { class = "PRIEST", known = { RESURRECTION } })
        assert.are.equal("Resurrection", select(2, press(client)))
        client = login({ dead("Eve", "PRIEST") }, { class = "DRUID", known = { REVIVE } })
        assert.are.equal("Revive", select(2, press(client)))
        client = login({ dead("Eve", "PRIEST") }, { known = { 19740 } })
        assert.is_nil(press(client))
        local _, module = login({ dead("Eve", "PRIEST") }, { class = "WARRIOR", known = {} })
        assert.is_nil(module.resurrect)
        assert.is_true(page().resurrect.hidden())
    end)

    it("skips who is out of reach, and who is being resurrected", function()
        local client = login({
            dead("Eve", "PRIEST", { far = true }),
            dead("Fay", "PRIEST", { offline = true }),
            dead("Gil", "PRIEST", { away = true }),
            dead("Bo", "PALADIN"),
            dead("Anna", "MAGE"),
            { name = "Hal", class = "PRIEST" },
        }, nil, true)
        assert.are.equal("Bo", (press(client)))
        raise(client, "raid7", "raid5")
        assert.are.equal("Anna", (press(client)))
    end)

    it("leaves who was resurrected for last: they still have to accept", function()
        local client = login({ dead("Bo", "PALADIN"), dead("Anna", "MAGE"), { name = "Hal", class = "PRIEST" } })
        raise(client, "party3", "party1", "UNIT_SPELLCAST_SUCCEEDED")
        assert.are.equal("Anna", (press(client)))
        client.units.party2.dead = false
        assert.are.equal("Bo", (press(client)), "nobody else is left")
        client.units.party2.dead = true
        client:advance(61)
        assert.are.equal("Bo", (press(client)), "the offer is over")
        assert.are.same({}, client.errors)
    end)

    it("takes somebody again at once whose resurrection was broken off", function()
        local client = login({ dead("Bo", "PALADIN"), dead("Anna", "MAGE"), { name = "Hal", class = "PRIEST" } })
        raise(client, "party3", "party1", "UNIT_SPELLCAST_INTERRUPTED")
        assert.are.equal("Bo", (press(client)))
    end)

    it("stays as it is in a fight, and does nothing with the module off", function()
        local client = login({ dead("Bo", "PALADIN") })
        press(client)
        client:combat(true)
        client.units.party1.dead = false
        assert.are.equal("Bo", (press(client)))
        client:combat(false)
        client.units.party1.dead = true
        client.Addon:SetModuleOn("Rescues", false)
        assert.is_nil(press(client))
    end)

    it("tells the group whom, when you want that", function()
        local client = login({ dead("Bo", "PALADIN"), { name = "Hal", class = "PRIEST" } })
        local before = #client.said
        ---How many lines went out on a cast.
        local function said(caster)
            raise(client, caster, "party1", "UNIT_SPELLCAST_INTERRUPTED")
            client:advance(1)
            local lines = #client.said - before
            before = #client.said
            return lines
        end
        assert.are.equal(0, said("player"))
        page().announce.set({ "announce" }, true)
        assert.are.equal(0, said("party2"))
        assert.are.equal(1, said("player"))
        assert.are.same({ "Resurrecting Bo.", "PARTY" }, { client.said[#client.said][1], client.said[#client.said][2] })
        client.Addon:SetModuleOn("Rescues", false)
        assert.are.equal(0, said("player"))
        client.Addon:SetModuleOn("Rescues", true)
        assert.are.equal(1, said("player"))
        assert.are.same({}, client.errors)
    end)

    it("tells nobody about somebody outside of the group", function()
        local client = login({ dead("Bo", "PALADIN") })
        page().announce.set({ "announce" }, true)
        client.units.target = dead("Far", "MAGE")
        local before = #client.said
        raise(client, "player", "target", "UNIT_SPELLCAST_SUCCEEDED")
        client:advance(1)
        assert.are.equal(before, #client.said)
    end)

    it("has a key in the options", function()
        local client, module = login({ dead("Bo", "PALADIN") })
        page().resurrect.set({}, "CTRL-R")
        assert.are.equal("CTRL-R", GetBindingKey(module.RESURRECT_COMMAND))
        assert.are.equal(client.Addon.L.RESURRECT, _G["BINDING_NAME_" .. module.RESURRECT_COMMAND])
    end)
end)
