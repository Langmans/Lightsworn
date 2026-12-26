local _, ns = ...

-- The sources that come with the addon: other rotation addons, and the game's own helper.

---@type Addon
local Addon = ns
local M = Addon:GetModule("Priority") --[[@as AddonPriority]]

---The texture of a spell another addon names, which can be hidden, or no spell at all.
---@param spell GameValue
---@return number?
local function SpellIcon(spell)
    if not Addon.Readable(spell) or type(spell) ~= "number" or spell <= 0 then return nil end
    return (C_Spell.GetSpellTexture(spell))
end

-- Hekili Forever: its own door for other addons, which keeps the display counting while it is not shown.
do
    ---@type table<number, string|number>
    local textures = {}
    ---@type table<number, number>
    local times = {}
    ---@type table<number, number>
    local spells = {}

    ---@param _ string the display
    ---@param payload AddonHekiliPick[]
    local function Listen(_, payload)
        for place = 1, M.PLACES do
            local pick = payload[place]
            textures[place] = pick and pick.texture or nil
            times[place] = pick and pick.exact_time or nil
            spells[place] = pick and pick.actionID or nil
        end
    end

    ---@return AddonHekili?
    local function Theirs()
        return _G.Hekili --[[@as AddonHekili?]]
    end

    M:RegisterProvider({
        key = "hekili",
        name = "Hekili",
        frame = "HekiliDisplayPrimary",
        IsAvailable = function()
            local hekili = Theirs()
            return hekili ~= nil and hekili.RegisterRecommendationListener ~= nil
        end,
        IsReady = function()
            local hekili = Theirs()
            return textures[1] ~= nil and hekili ~= nil and hekili.DB.profile.enabled
        end,
        GetIcon = function(place)
            return textures[place], times[place], spells[place]
        end,
        Start = function()
            local hekili = Theirs()
            if hekili then hekili:RegisterRecommendationListener(Listen, "Primary") end
        end,
        Stop = function()
            local hekili = Theirs()
            if hekili then hekili:UnregisterRecommendationListener(Listen) end
            wipe(textures)
        end,
    })
end

-- MaxDps: the spell is in the open; none of them is "nothing now".
do
    ---@return AddonMaxDps?
    local function Theirs()
        return _G.MaxDps --[[@as AddonMaxDps?]]
    end

    M:RegisterProvider({
        key = "maxdps",
        name = "MaxDps",
        frame = "MaxDpsSpellFrame",
        IsAvailable = function()
            return Theirs() ~= nil
        end,
        IsReady = function()
            local maxDps = Theirs()
            return maxDps ~= nil and maxDps.rotationEnabled == true
        end,
        GetIcon = function(place)
            local maxDps = place == 1 and Theirs()
            if maxDps then return SpellIcon(maxDps.Spell), nil, maxDps.Spell end
        end,
    })
end

-- The game's own helper.
do
    ---@return number? texture
    ---@return nil
    ---@return number? spell
    local function Icon()
        local spell = C_AssistedCombat.GetNextCastSpell(false)
        return SpellIcon(spell), nil, spell
    end

    M:RegisterProvider({
        key = "blizzard",
        name = Addon.L.PRIORITY_BLIZZARD,
        IsAvailable = function()
            return (C_AssistedCombat.IsAvailable())
        end,
        IsReady = function()
            return Icon() ~= nil
        end,
        GetIcon = function(place)
            if place == 1 then return Icon() end
        end,
    })
end
