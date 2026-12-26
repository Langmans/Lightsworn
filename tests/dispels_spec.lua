-- Who has something you can take off (Modules/Dispels): which debuffs the game is asked to show, on whom a square
-- casts, and when and where the squares show.

local CLEANSE, PURIFY = 4987, 1152
local BOB = { name = "Bob", class = "WARRIOR" }
local ANNA = { name = "Anna", class = "MAGE" }

local function login(known, members, raid)
    local client = NewClient({ known = { 19740, unpack(known) } }):login()
    if members then client:group(members, raid) end
    client.Addon:SetModuleOn("Dispels", true)
    client:advance(1)
    return client, client.Addon:GetModule("Dispels")
end

local function page()
    return LibStub("AceConfigRegistry-3.0"):GetOptionsTable("Lightsworn", "dialog", "test-1").args.modules.args.Dispels.args
end

local function set(client, key, value)
    page()[key].set({ key }, value)
    client:advance(1)
end

---The units whose squares show, in their order.
local function shown(module)
    local units = {}
    for _, square in ipairs(module.shown) do
        if square.button:IsShown() then units[#units + 1] = square.unit end
    end
    return units
end

---How many containers the game still fills.
local function filled(client, module)
    local count = 0
    for _, container in ipairs(client.containers) do
        local ours = container.slots.dispel and container.parent:GetParent() == module.frame
        if ours and container.on then count = count + 1 end
    end
    return count
end

local function raiders(count)
    local members = {}
    for index = 1, count do
        members[index] = { name = "Raider" .. index, class = "WARRIOR", subgroup = math.floor(index / 5) + 1 }
    end
    return members
end

describe("dispels", function()
    it("are off until you switch them on, and only for Forever", function()
        local client = NewClient({ known = { CLEANSE } }):login()
        assert.is_false(client.Addon:GetModule("Dispels"):IsEnabled())
        assert.is_nil(NewClient({ era = true }):login().Addon:GetModule("Dispels", true))
    end)

    it("have the game show what your spell takes off", function()
        local client, module = login({ PURIFY, CLEANSE }, { BOB })
        local slot = module.squares.party1.container.slots.dispel
        assert.are.equal("party1", module.squares.party1.container.unit)
        assert.are.equal("HARMFUL", slot.filter)
        assert.are.same({ Magic = true, Poison = true, Disease = true }, slot.types)
        assert.is_table(slot.given.SetIcon)
        assert.is_table(slot.given.AddDispelTypeTexture)
        assert.are.same({}, client.errors)
        _, module = login({ PURIFY }, { BOB })
        assert.are.same({ Poison = true, Disease = true }, module.squares.party1.container.slots.dispel.types)
    end)

    it("cast on the player of the square", function()
        local _, module = login({ CLEANSE }, { BOB })
        for _, unit in ipairs({ "player", "party1" }) do
            local button = module.squares[unit].button
            assert.are.equal("spell", button:GetAttribute("type"))
            assert.are.equal(CLEANSE, button:GetAttribute("spell"))
            assert.are.equal(unit, button:GetAttribute("unit"))
        end
    end)

    it("say whose square it is, in the colour of the class", function()
        local client, module = login({ CLEANSE }, { BOB, ANNA })
        assert.are.same({ "player", "party1", "party2" }, shown(module))
        RAID_CLASS_COLORS.WARRIOR = { r = 0.8, g = 0.6, b = 0.4 }
        client.units.party1.surname = "Boulder"
        client:fire("UNIT_NAME_UPDATE", "party1"):advance(1)
        assert.are.equal("Bob", module.squares.party1.name:GetText())
        assert.are.same({ 0.8, 0.6, 0.4 }, module.squares.party1.name.textColor)
        client.units.party1.name = UNKNOWNOBJECT
        client:fire("UNIT_NAME_UPDATE", "party1"):advance(1)
        assert.are.equal("", module.squares.party1.name:GetText())
    end)

    it("are nowhere without a spell for it, and there once you learn one", function()
        local client, module = login({}, { BOB })
        assert.are.same({}, shown(module))
        assert.are.equal("hide", module.frame.drivers.visibility)
        client.known[PURIFY] = true
        client:fire("SPELLS_CHANGED"):advance(1)
        assert.are.same({ "player", "party1" }, shown(module))
        client.known[CLEANSE] = true
        client:fire("SPELLS_CHANGED"):advance(1)
        assert.is_true(module.squares.party1.container.slots.dispel.types.Magic)
        assert.are.equal(CLEANSE, module.squares.party1.button:GetAttribute("spell"))
        assert.are.equal(5, filled(client, module), "the old containers are off")
        assert.are.same({}, client.errors)
    end)

    it("follow who comes and goes in a fight, and the rest waits for its end", function()
        local client, module = login({ CLEANSE }, { BOB })
        local container = module.squares.party1.container
        client:combat(true)
        local updates = container.updates
        client:group({ ANNA, BOB })
        assert.are.equal("Anna", module.squares.party1.name:GetText())
        assert.is_true(container.updates > updates, "the game looks at who is there now")
        client:group(raiders(9), true)
        assert.is_nil(module.squares.raid1)
        assert.are.same({}, client.errors)
        client:combat(false)
        client:advance(1)
        assert.are.equal(10, #shown(module))
        assert.are.equal("raid1", module.shown[1].unit)
        assert.is_false(module.squares.party1.button:IsShown())
        assert.is_false(module.squares.party1.container.on)
        client:group({ BOB })
        assert.are.same({ "player", "party1" }, shown(module))
        assert.is_true(module.squares.party1.container.on)
    end)

    it("are for the whole raid, your own group or not there in a raid", function()
        local client, module = login({ CLEANSE }, raiders(24), true)
        assert.are.equal(25, #shown(module))
        assert.are.equal(40, #module.shown, "who comes in a fight has a square too")
        assert.are.equal("[group] show; hide", module.frame.drivers.visibility)
        set(client, "raid", "own")
        assert.are.same({ "raid1", "raid2", "raid3", "raid4", "raid5" }, shown(module))
        set(client, "raid", "never")
        assert.are.equal("[group:raid] hide; [group] show; hide", module.frame.drivers.visibility)
    end)

    it("show in a group, always or in a fight, by the game itself", function()
        local client, module = login({ CLEANSE })
        assert.are.equal("[group] show; hide", module.frame.drivers.visibility)
        set(client, "show", "always")
        assert.are.equal("show", module.frame.drivers.visibility)
        assert.are.same({ "player" }, shown(module))
        set(client, "show", "combat")
        assert.are.equal("[combat] show; hide", module.frame.drivers.visibility)
    end)

    it("have a size, a place and a number per row", function()
        local client, module = login({ CLEANSE }, { BOB, ANNA })
        set(client, "size", 50)
        set(client, "perRow", 2)
        set(client, "x", 120)
        set(client, "y", -40)
        local first, third = module.squares.player.button, module.squares.party2.button
        assert.are.equal(50, first:GetWidth())
        local _, _, _, x, y = first:GetPoint()
        local _, _, _, thirdX, thirdY = third:GetPoint()
        assert.are.equal(x, thirdX)
        assert.is_true(thirdY < y - 50)
        assert.are.same({ "TOP", UIParent, "CENTER", 120, -40 }, { module.frame:GetPoint() })
    end)

    it("fit on the screen in a full raid, wherever you put them", function()
        local _, module = login({ CLEANSE }, raiders(39), true)
        local _, _, _, _, y = module.frame:GetPoint()
        local lowest = -768 / 2 -- from the middle; the interface is 768 high at its largest scale
        assert.is_true(y - module.frame:GetHeight() > lowest)
        assert.is_true(module.frame.clamped)
    end)

    it("can be nothing but the debuffs", function()
        local client, module = login({ CLEANSE }, { BOB })
        assert.is_true(module.squares.party1.back:IsShown())
        set(client, "empty", false)
        assert.is_false(module.squares.party1.back:IsShown())
        assert.is_true(module.squares.party1.button:IsShown())
    end)

    it("have a preview, which a fight ends", function()
        local client, module = login({ CLEANSE })
        assert.is_false(page().preview.get())
        page().preview.set(nil, true)
        client:advance(1)
        assert.is_true(page().preview.get())
        assert.are.equal("show", module.frame.drivers.visibility)
        assert.are.same({ "player", "party1", "party2", "party3", "party4" }, shown(module))
        assert.is_true(module.squares.player.example:IsShown())
        assert.is_false(module.squares.party4.example:IsShown())
        assert.are.equal(module.squares.player.back, module.squares.player.example.parent, "not hidden behind it")
        client:combat(true)
        assert.is_false(module.previewing)
        assert.are.equal("[group] show; hide", module.frame.drivers.visibility)
        assert.are.same({ "player" }, shown(module))
        assert.is_false(module.squares.player.example:IsShown())
        assert.is_true(page().preview.disabled())
        assert.are.same({}, client.errors)
    end)

    it("are gone when switched off, and back as they were", function()
        local client, module = login({ CLEANSE }, { BOB })
        client.Addon:SetModuleOn("Dispels", false)
        assert.are.equal("hide", module.frame.drivers.visibility)
        assert.are.equal(0, filled(client, module))
        client:fire("SPELLS_CHANGED"):advance(1)
        assert.are.equal("hide", module.frame.drivers.visibility)
        client.Addon:SetModuleOn("Dispels", true)
        client:advance(1)
        assert.are.equal("[group] show; hide", module.frame.drivers.visibility)
        assert.are.equal(5, filled(client, module))
    end)

    it("wait for the end of a fight you log in to", function()
        local client = NewClient({ known = { 19740, CLEANSE } }):login()
        client:group({ BOB })
        client.inCombat = true
        client.Addon:SetModuleOn("Dispels", true)
        client:advance(1)
        local module = client.Addon:GetModule("Dispels")
        assert.is_nil(module.frame)
        client:combat(false)
        client:advance(1)
        assert.are.same({ "player", "party1" }, shown(module))
        assert.are.same({}, client.errors)
    end)

    it("go on when the game's containers are not what they were", function()
        local client = NewClient({ known = { 19740, CLEANSE } }):login()
        local create = CreateFrame
        _G.CreateFrame = function(kind, ...)
            if kind == "AuraContainer" then error("no such frame") end
            return create(kind, ...)
        end
        client.Addon:SetModuleOn("Dispels", true)
        client:advance(1)
        local module = client.Addon:GetModule("Dispels")
        client:fire("GROUP_ROSTER_UPDATE"):advance(1)
        client.Addon:SetModuleOn("Dispels", false)
        assert.is_nil(module.squares.player.container)
        assert.are.same({}, client.errors)
    end)
end)
