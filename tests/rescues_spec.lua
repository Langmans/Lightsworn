-- Which paladin has Lay on Hands and Divine Intervention ready: what goes to the group and what comes from it
-- (Core/Rescues.lua), and the list (Modules/Rescues).

local LAY_ON_HANDS, INTERVENTION = 633, 19752
local BO = { name = "Bo", class = "PALADIN" }
local CY = { name = "Cy", class = "PALADIN" }
local ANNA = { name = "Anna", class = "MAGE" }

local function login(opts, members, raid)
    opts = opts or {}
    opts.known = opts.known or { 19740, LAY_ON_HANDS, INTERVENTION }
    local client = NewClient(opts):login()
    if members then client:group(members, raid):advance(30) end
    return client, client.Addon:GetModule("Rescues")
end

local function page()
    return LibStub("AceConfigRegistry-3.0"):GetOptionsTable("Lightwork", "dialog", "test-1").args.modules.args.Rescues.args
end

local function set(client, key, value)
    page()[key].set({ key }, value)
    client:advance(1)
end

---The words of what went out, and the cooldowns of the last status.
local function told(client)
    local words, cooldowns = {}, nil
    for _, text in ipairs(client:takeSent()) do
        words[#words + 1] = text:match("^%u+")
        cooldowns = text:match("COOLDOWNS:(.*)$") or cooldowns
    end
    return cooldowns, table.concat(words, " ")
end

---You cast one, and the game starts its cooldown.
local function cast(client, spell, seconds)
    client.cooldowns[spell], client.cooldownTotals[spell] = client.time + seconds, seconds
    client:fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", spell)
    return client:advance(3)
end

---The list as text: "name lay on hands/divine intervention", as they show.
local function list(module)
    local lines = {}
    for _, row in ipairs(module.rows) do
        if row:IsShown() then
            local cells = {}
            for index, cell in ipairs(row.cells) do
                local time = cell.time:GetText() or ""
                cells[index] = time ~= "" and time or cell.icon.desaturated and "grey" or "ready"
            end
            lines[#lines + 1] = row.name:GetText() .. " " .. table.concat(cells, "/")
        end
    end
    return lines
end

describe("your life savers", function()
    it("are told to the group: ready, on cooldown, or not yours", function()
        local client = login(nil, { ANNA })
        assert.are.equal("0:0:0:0", (told(client)))
        client = login({ known = { 19740, LAY_ON_HANDS } }, { ANNA })
        assert.are.equal("0:0:n:n", (told(client)))
        client = login({ known = { 19740 } }, { ANNA })
        assert.are.equal("n:n:n:n", (told(client)))
    end)

    it("are told again when you cast one, after who you are: PallyPower takes them once after that", function()
        local client = login(nil, { ANNA })
        client:takeSent()
        cast(client, LAY_ON_HANDS, 1200)
        local cooldowns, words = told(client)
        assert.are.equal("SELF ASELF FREEASSIGN", words)
        local left = tonumber(cooldowns:match("^1200:(%d+):0:0$"))
        assert.is_true(left >= 1195 and left <= 1200, cooldowns)
        client:fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 19740)
        client:advance(3)
        assert.are.equal("", select(2, told(client)))
    end)

    it("are not on cooldown by the global one", function()
        local client = login()
        client.cooldowns[LAY_ON_HANDS], client.cooldownTotals[LAY_ON_HANDS] = client.time + 1.5, 1.5
        client:group({ ANNA }):advance(1)
        client.Addon:ReadRescues()
        assert.are.equal(0, client.Addon.RescueLeft(client.Addon.me, "layOnHands"))
    end)

    it("go by the spell's own cooldown in a fight on Forever, and by the game's after it", function()
        local client = login(nil, { ANNA })
        client:takeSent()
        client:combat(true)
        client.baseCooldowns[INTERVENTION] = 3600
        client:fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", INTERVENTION)
        client:advance(3)
        assert.is_truthy(told(client):find("^0:0:3600:35%d%d$"))
        -- A boss that wins gives it back.
        client:combat(false)
        client:advance(3)
        assert.are.equal("0:0:0:0", (told(client)))
        client:combat(true)
        client:combat(false)
        client:advance(3)
        assert.are.equal("", select(2, told(client)), "nothing changed")
    end)

    it("wait with the rest while the game keeps addons out of the chat, and are right by then", function()
        local client = login(nil, { ANNA })
        client:takeSent()
        client.chatLocked = true
        cast(client, LAY_ON_HANDS, 1200)
        client:advance(300)
        assert.are.equal("", select(2, told(client)))
        client.chatLocked = false
        client:fire("ADDON_RESTRICTION_STATE_CHANGED")
        client:advance(3)
        local left = tonumber((told(client):match("^1200:(%d+):0:0$")))
        assert.is_true(left < 900, tostring(left))
    end)
end)

describe("another paladin's life savers", function()
    local STATUS = "FREEASSIGN NO | SYMCOUNT 0 | COOLDOWNS:"

    it("come from their addon, and run out here", function()
        local client = login(nil, { BO })
        local Addon = client.Addon
        client:receive("Bo", STATUS .. "3600:90.5:n:n")
        local bo = Addon.plan.paladins.Bo
        assert.is_true(Addon.RescueLeft(bo, "layOnHands") > 80)
        assert.is_nil(Addon.RescueLeft(bo, "divineIntervention"))
        client:advance(100)
        assert.are.equal(0, Addon.RescueLeft(bo, "layOnHands"))
        client:receive("Bo", "FREEASSIGN NO | SYMCOUNT 0")
        assert.are.equal(0, Addon.RescueLeft(bo, "layOnHands"), "nothing said is no change")
    end)

    it("are seen when they cast one, with or without an addon", function()
        local client = login(nil, { BO, ANNA })
        local Addon = client.Addon
        client.baseCooldowns[LAY_ON_HANDS] = 1200
        for _, unit in ipairs({ "party1", "party2", "nameplate4" }) do
            client:fire("UNIT_SPELLCAST_SUCCEEDED", unit, "cast", LAY_ON_HANDS)
        end
        client:fire("UNIT_SPELLCAST_SUCCEEDED", "party1", "cast", SECRET)
        assert.are.equal(1200, Addon.RescueLeft(Addon.plan.paladins.Bo, "layOnHands"))
        assert.is_nil(Addon.RescueLeft(Addon.plan.paladins.Bo, "divineIntervention"))
        assert.are.equal(0, Addon.RescueLeft(Addon.me, "layOnHands"))
        assert.are.same({}, client.errors)
    end)
end)

describe("the list of life savers", function()
    local STATUS = "FREEASSIGN NO | SYMCOUNT 0 | COOLDOWNS:"

    it("has a row per paladin of the raid: ready, the time left, or not known", function()
        local client, module = login(nil, { BO, CY, ANNA }, true)
        client:receive("Bo", STATUS .. "3600:1230:0:0")
        assert.is_true(module.frame:IsShown())
        assert.are.same({ "Aldo ready/ready", "Bo 20m/ready", "Cy ?/?" }, list(module))
        client:advance(120)
        assert.are.equal("Bo 18m/ready", list(module)[2])
        client:group({ CY, ANNA }, true):advance(3)
        assert.are.same({ "Aldo ready/ready", "Cy ?/?" }, list(module))
        assert.are.same({}, client.errors)
    end)

    it("shows in a raid with another paladin, unless you say else", function()
        local client, module = login(nil, { BO })
        assert.is_false(module.frame:IsShown())
        set(client, "show", "group")
        assert.is_true(module.frame:IsShown())
        client:group({ ANNA }):advance(3)
        assert.is_false(module.frame:IsShown(), "yours are on your own bars")
        set(client, "show", "always")
        assert.is_true(module.frame:IsShown())
        client:group({ ANNA, BO }, true):advance(30)
        set(client, "show", "raid")
        assert.is_true(module.frame:IsShown())
        client.Addon:SetModuleOn("Rescues", false)
        assert.is_false(module.frame:IsShown())
        client.Addon:SetModuleOn("Rescues", true)
        assert.is_true(module.frame:IsShown())
    end)

    it("is there for a raid leader of another class too", function()
        local client, module = login({ class = "WARRIOR", known = {} }, { BO }, true)
        client:receive("Bo", STATUS .. "0:0:n:n")
        assert.are.same({ "Bo ready/?" }, list(module))
        assert.are.same({}, client.errors)
    end)

    it("has a preview, that you drag to its place", function()
        local client, module = login()
        assert.is_false(module.frame:IsShown())
        assert.is_false(page().preview.get())
        assert.is_false(page().preview.disabled())
        page().preview.set({}, true)
        assert.is_true(page().preview.get())
        assert.are.equal(3, #list(module))
        assert.is_true(module.frame.mouse)
        module.frame.rect = { 100, 700, 160, 60 }
        module.frame.scripts.OnDragStart(module.frame)
        module.frame.scripts.OnDragStop(module.frame)
        assert.are.equal(180 - 1920 / 2, module.db.profile.x)
        assert.are.equal(760 - 1080 / 2, module.db.profile.y)
        set(client, "scale", 1.5)
        assert.are.equal(1.5, module.frame.scale)
        client:fire("PLAYER_REGEN_DISABLED")
        assert.is_false(module.frame:IsShown())
        assert.is_false(module.frame.mouse, "clicks go through")
    end)
end)

describe("the button for Divine Intervention", function()
    local DEE = { name = "Dee", class = "DRUID" }
    local EVE = { name = "Eve", class = "PRIEST" }
    local FAY = { name = "Fay", class = "SHAMAN", level = 11 }

    local function macro(client)
        return _G[client.Addon.Global("Intervene")]:GetAttribute("macrotext")
    end

    it("casts on the first who lives and can resurrect, a priest before the others", function()
        local client = login(nil, { ANNA, DEE, BO, EVE, FAY })
        local spell = C_Spell.GetSpellName(INTERVENTION)
        assert.are.equal(
            "/cast [@party4,help,nodead][@party3,help,nodead][@party2,help,nodead] " .. spell,
            macro(client):gsub("%[@party5[^%]]*%]", "")
        )
        assert.are.equal("Who gets it, the first alive: Eve, Bo, Dee", page().order.name())
        client:group({ ANNA }):advance(30)
        assert.is_nil(macro(client))
        assert.are.equal("Nobody else in your group can resurrect.", page().order.name())
    end)

    it("stays as it is in a fight, and is right after it", function()
        local client = login(nil, { EVE })
        local before = macro(client)
        client:combat(true)
        client:group({ BO, EVE }):advance(30)
        assert.are.equal(before, macro(client))
        client:combat(false)
        client:advance(3)
        assert.is_truthy(macro(client):find("[@party2,help,nodead][@party1,help,nodead]", 1, true))
        assert.are.same({}, client.errors)
    end)

    it("is there after a fight in which you reloaded", function()
        local client = NewClient({ known = { 19740, INTERVENTION } })
        client.inCombat = true
        client:login():group({ EVE }):advance(30)
        assert.is_nil(client.Addon:GetModule("Rescues").intervene)
        client:combat(false)
        client:advance(3)
        assert.is_truthy(macro(client):find("@party1", 1, true))
    end)

    it("takes no more players than a macro holds", function()
        local priests = {}
        for index = 1, 20 do
            priests[index] = { name = "P" .. index, class = "PRIEST" }
        end
        local client = login(nil, priests, true)
        assert.is_true(#macro(client) <= 255)
        assert.is_true(select(2, macro(client):gsub("@", "")) >= 8)
    end)

    it("does nothing without the spell or with the module off, and is no button of another class", function()
        local client = login({ known = { 19740 } }, { EVE })
        assert.is_nil(macro(client))
        client = login(nil, { EVE })
        client.Addon:SetModuleOn("Rescues", false)
        assert.is_nil(macro(client))
        client = login({ class = "WARRIOR", known = {} }, { EVE })
        assert.is_nil(client.Addon:GetModule("Rescues").intervene)
        assert.is_true(page().order.hidden())
    end)

    it("has a key in the options", function()
        local client = login(nil, { EVE })
        local module = client.Addon:GetModule("Rescues")
        page().intervene.set({}, "CTRL-I")
        assert.are.equal("CTRL-I", GetBindingKey(module.INTERVENE_COMMAND))
        assert.are.equal(client.Addon.L.RESCUES_INTERVENE, _G["BINDING_NAME_" .. module.INTERVENE_COMMAND])
    end)
end)

describe("settings of the life savers", function()
    it("wait while the module was never on", function()
        local client, module = login({ saved = nil })
        client.Addon:SetModuleOn("Rescues", false)
        module.frame = nil
        module:QueueUpdate()
        assert.is_nil(module.frame)
    end)
end)
