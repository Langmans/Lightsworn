-- Who says what to press next (Modules/Priority/Providers.lua): the addon's own list, or another rotation
-- addon through an adapter, whose own display can go.

local JUDGEMENT, STRIKE, CONSECRATION = 20271, 679, 26573
local ICON = 135000 -- the fake client's textures are this plus the spell ID

local client, module

local function options()
    return LibStub("AceConfigRegistry-3.0"):GetOptionsTable("Lightsworn", "dialog", "test-1").args.modules.args.Priority.args
end

local function login(setup)
    client = NewClient({ known = { 19740, JUDGEMENT, STRIKE, CONSECRATION } })
    if setup then setup(client) end
    client:login()
    module = client.Addon:GetModule("Priority")
    client.Addon:SetModuleOn("Priority", true)
    client:advance(1)
end

local function choose(key)
    options().source.set({ "source" }, key)
    client:advance(1)
end

---The textures that show, the big one first; nil while the own list does.
local function picks()
    if not module.picksFrame:IsShown() then return nil end
    local list = {}
    for place, pick in ipairs(module.picks) do
        if pick.box:IsShown() then list[place] = pick.icon.texture - ICON end
    end
    return list
end

local function maxDps()
    _G.MaxDpsSpellFrame = CreateFrame("Frame", "MaxDpsSpellFrame", UIParent)
    MaxDpsSpellFrame:SetFrameStrata("HIGH")
    _G.MaxDps = { rotationEnabled = true, Spell = STRIKE }
end

local function hekili(fake)
    _G.HekiliDisplayPrimary = CreateFrame("Frame", "HekiliDisplayPrimary", UIParent)
    _G.Hekili = { DB = { profile = { enabled = true } } }
    function _G.Hekili:RegisterRecommendationListener(fn, display)
        fake.hears, fake.display = fn, display
        return true
    end
    function _G.Hekili:UnregisterRecommendationListener(fn)
        if fake.hears == fn then fake.hears = nil end
    end
end

describe("who says what to press next", function()
    after_each(function()
        _G.MaxDps, _G.MaxDpsSpellFrame, _G.Hekili, _G.HekiliDisplayPrimary = nil, nil, nil, nil
    end)

    it("is Lightsworn itself, with no question asked while there is nobody else", function()
        login()
        assert.is_true(options().source.hidden())
        assert.is_true(options().hideTheirs.hidden())
        assert.are.equal("own", options().source.get({ "source" }))
        assert.are.same({ own = "Lightsworn" }, options().source.values())
        client:combat(true)
        assert.is_nil(picks())
        assert.is_true(module.listFrame:IsShown())
    end)

    it("can be MaxDps, whose own icon goes and comes back", function()
        login(maxDps)
        assert.is_false(options().source.hidden())
        assert.are.same({ own = "Lightsworn", maxdps = "MaxDps" }, options().source.values())
        assert.are.same({ "own", "maxdps" }, options().source.sorting())
        choose("maxdps")
        client:combat(true)
        assert.are.same({ STRIKE }, picks())
        assert.is_false(module.listFrame:IsShown())
        assert.is_false(MaxDpsSpellFrame:IsVisible())
        MaxDps.Spell = nil
        client:advance(0.2)
        assert.are.same({}, picks(), "nothing to press now")
        MaxDps.Spell = SECRET
        client:advance(0.2)
        assert.are.same({}, picks())

        assert.is_false(options().hideTheirs.hidden())
        options().hideTheirs.set({ "hideTheirs" }, false)
        client:advance(1)
        assert.is_true(MaxDpsSpellFrame:IsVisible())
        assert.are.equal("HIGH", MaxDpsSpellFrame:GetFrameStrata())
        options().hideTheirs.set({ "hideTheirs" }, true)
        client:advance(1)
        assert.is_false(MaxDpsSpellFrame:IsVisible())
        client:combat(false)
        client.Addon:SetModuleOn("Priority", false)
        assert.is_true(MaxDpsSpellFrame:IsVisible())
        assert.are.same({}, client.errors)
    end)

    it("hides a display that is made in the fight", function()
        login(maxDps)
        local late = MaxDpsSpellFrame
        _G.MaxDpsSpellFrame = nil
        choose("maxdps")
        client:combat(true)
        _G.MaxDpsSpellFrame = late
        client:advance(0.2)
        assert.is_false(late:IsVisible())
    end)

    it("falls back on the own list while the other has no answer", function()
        login(maxDps)
        choose("maxdps")
        MaxDps.rotationEnabled = false
        client:combat(true)
        client:advance(0.2)
        assert.is_nil(picks())
        assert.is_true(module.listFrame:IsShown())
        MaxDps.rotationEnabled = true
        client:advance(0.2)
        assert.are.same({ STRIKE }, picks())
    end)

    it("can be Hekili, with what comes after and grey while it is not time yet", function()
        local fake = {}
        login(function()
            hekili(fake)
        end)
        choose("hekili")
        assert.are.equal("Primary", fake.display)
        client:combat(true)
        assert.is_nil(picks(), "it has not spoken yet")
        fake.hears("Primary", {
            { texture = ICON + JUDGEMENT, exact_time = client.time + 3 },
            { texture = ICON + STRIKE, exact_time = client.time + 4 },
            {},
        })
        client:advance(0.2)
        assert.are.same({ JUDGEMENT, STRIKE }, picks())
        assert.is_true(module.picks[1].icon.desaturated)
        assert.is_false(HekiliDisplayPrimary:IsVisible())
        client:advance(2.7)
        assert.is_false(module.picks[1].icon.desaturated)

        options().list.set({ "list" }, false)
        client:advance(1)
        assert.are.same({ JUDGEMENT }, picks(), "only the big one")
        Hekili.DB.profile.enabled = false
        client:advance(0.2)
        assert.is_nil(picks())
        choose("own")
        assert.is_nil(fake.hears, "it need not work for us any more")
        assert.is_true(HekiliDisplayPrimary:IsVisible())
        assert.are.same({}, client.errors)
    end)

    it("can be the game's own helper, when it has something for you", function()
        login(function(fake)
            fake.assisted = {}
        end)
        assert.are.same({ "own", "blizzard" }, options().source.sorting())
        choose("blizzard")
        assert.is_true(options().hideTheirs.hidden(), "it has no icon to hide")
        client:combat(true)
        assert.is_nil(picks())
        client.assisted.spell = CONSECRATION
        client:advance(0.2)
        assert.are.same({ CONSECRATION }, picks())
    end)

    it("can be any addon that says so, and one that is gone leaves the own list", function()
        login()
        local provider = {
            key = "mine",
            name = "My rotation",
            IsAvailable = function()
                return true
            end,
            IsReady = function()
                return true
            end,
            GetIcon = function(place)
                if place == 1 then return ICON + STRIKE end
            end,
        }
        module:RegisterProvider(provider)
        choose("mine")
        client:combat(true)
        assert.are.same({ STRIKE }, picks())
        -- The same key again takes its place.
        module:RegisterProvider(setmetatable({
            IsAvailable = function()
                return false
            end,
        }, { __index = provider }))
        client:advance(1)
        assert.is_nil(picks())
        assert.are.equal("own", options().source.get({ "source" }))
        assert.are.equal("mine", module.db.profile.source, "the choice stays for when it is back")
    end)

    it("can fill in or replace a function after it registered", function()
        login()
        local function Yes()
            return true
        end
        local provider = { key = "mine", name = "My rotation", IsAvailable = Yes, IsReady = Yes }
        module:RegisterProvider(provider)
        choose("mine")
        client:combat(true)
        assert.is_nil(picks())
        for _, spell in ipairs({ STRIKE, CONSECRATION }) do
            provider.GetIcon = function(place)
                return place == 1 and ICON + spell or nil
            end
            client:advance(1)
            assert.are.same({ spell }, picks())
        end
    end)

    it("can have more in its table than what is asked", function()
        login()
        local asked = {}
        module:RegisterProvider({
            key = "mine",
            name = "My rotation",
            Get = error,
            IsUsable = error,
            IsAvailable = function()
                return true
            end,
            IsReady = function()
                return true
            end,
            GetIcon = function(...)
                asked[#asked + 1] = { ... }
                return ICON + STRIKE
            end,
        })
        choose("mine")
        client:combat(true)
        assert.are.equal(STRIKE, picks()[1])
        assert.are.same({ 1 }, asked[1], "the place and nothing before it")
    end)

    it("costs only the answer of an addon that breaks, and says so once in the log", function()
        login()
        local lines = {}
        _G.DLAPI = {
            DebugLog = function(_, _, line)
                lines[#lines + 1] = line
            end,
        }
        finally(function()
            _G.DLAPI = nil
        end)
        local broken = {}
        local function Part(name, answer)
            return function(place)
                if broken[name] then error(name .. " broke") end
                return place == nil and answer or place == 1 and answer or nil
            end
        end
        module:RegisterProvider({
            key = "mine",
            name = "My rotation",
            IsAvailable = Part("IsAvailable", true),
            IsReady = Part("IsReady", true),
            GetIcon = Part("GetIcon", ICON + STRIKE),
            Start = Part("Start"),
            Stop = Part("Stop"),
        })
        broken.Start, broken.Stop = true, true
        choose("mine")
        client:combat(true)
        assert.are.same({ STRIKE }, picks(), "all but its start works")
        for _, name in ipairs({ "GetIcon", "IsReady", "IsAvailable" }) do
            wipe(lines)
            broken[name] = true
            client:advance(1)
            module:QueueUpdate()
            client:advance(1)
            assert.is_nil(picks(), name)
            assert.is_true(module.listFrame:IsShown(), name)
            broken[name] = nil
            module:QueueUpdate()
            client:advance(1)
            assert.are.same({ STRIKE }, picks(), name .. " works again")
            broken[name] = true
            module:QueueUpdate()
            client:advance(1)
            broken[name] = nil
            module:QueueUpdate()
            client:advance(1)
            local said = 0
            for _, line in ipairs(lines) do
                if line:find("mine " .. name, 1, true) then said = said + 1 end
            end
            assert.are.equal(1, said, name .. ", which breaks now and then")
        end
        broken.IsAvailable = true
        assert.are.same({ own = "Lightsworn" }, options().source.values())
        choose("own")
        assert.are.same({}, client.errors)
    end)

    it("leaves a display alone that the game locks in combat", function()
        login(maxDps)
        MaxDpsSpellFrame.protected = true
        client:combat(true)
        choose("maxdps")
        assert.is_true(MaxDpsSpellFrame:IsVisible())
        client:combat(false)
        assert.is_false(MaxDpsSpellFrame:IsVisible())
        assert.are.same({}, client.errors)
    end)

    it("shows the own list as the example", function()
        login(maxDps)
        choose("maxdps")
        options().preview.set({}, true)
        assert.is_nil(picks())
        assert.is_true(module.listFrame:IsShown())
    end)
end)
