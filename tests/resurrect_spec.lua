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

---The client says that somebody begins to resurrect a unit, or stops.
local function coming(client, unit, on)
    client.units[unit].resurrecting = on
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
        }, nil, true)
        assert.are.equal("Bo", (press(client)))
        coming(client, "raid5", true)
        assert.are.equal("Anna", (press(client)))
    end)

    it("leaves who was just resurrected for last: they may still have to accept", function()
        local client = login({ dead("Bo", "PALADIN"), dead("Anna", "MAGE") })
        coming(client, "party1", true)
        coming(client, "party1", false)
        assert.are.equal("Anna", (press(client)))
        coming(client, "party2", true)
        assert.are.equal("Bo", (press(client)))
        coming(client, "party2", false)
        client:advance(61)
        assert.are.equal("Bo", (press(client)), "the offer is over")
        client:fire("INCOMING_RESURRECT_CHANGED", "nameplate1")
        assert.are.same({}, client.errors)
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
        local client = login({ dead("Bo", "PALADIN") })
        local function cast(target, spell)
            client:fire("UNIT_SPELLCAST_SENT", "player", target, "cast", spell or REDEMPTION_2)
            client:fire("UNIT_SPELLCAST_START", "player", "cast", spell or REDEMPTION_2)
            client:advance(1)
        end
        local before = #client.said
        cast("Bo")
        assert.are.equal(before, #client.said)
        page().announce.set({ "announce" }, true)
        cast("Bo", 19740)
        cast("")
        client:fire("UNIT_SPELLCAST_START", "party1", "cast", REDEMPTION)
        client:advance(1)
        assert.are.equal(before, #client.said)
        cast("Bo")
        assert.are.equal(before + 1, #client.said)
        assert.are.same({ "Resurrecting Bo.", "PARTY" }, { client.said[#client.said][1], client.said[#client.said][2] })
        client:group({}):advance(1)
        cast("Bo")
        assert.are.equal(before + 1, #client.said, "nobody to tell")
    end)

    it("has a key in the options", function()
        local client, module = login({ dead("Bo", "PALADIN") })
        page().resurrect.set({}, "CTRL-R")
        assert.are.equal("CTRL-R", GetBindingKey(module.RESURRECT_COMMAND))
        assert.are.equal(client.Addon.L.RESURRECT, _G["BINDING_NAME_" .. module.RESURRECT_COMMAND])
    end)
end)
