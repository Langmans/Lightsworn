local _, ns = ...

-- The Combat Tracker's page in the options.

---@type Addon
local Addon = ns
local M = Addon:GetModule("CombatTracker") --[[@as AddonCombatTracker]]
local L = Addon.L

---Whether nothing can be set up now: in combat, or while the module is off.
---@return boolean
local function Locked()
    return InCombatLockdown() or not M:IsEnabled()
end

---What a buff, a variant or a colour is called, its icon first. "vengeance3" is Vengeance, 3.
---@param key string
---@return string
local function Label(key)
    if key == "seal" then return L.TRACKER_SEAL end
    if key == "holyStrike" then return Label("shieldsworn") .. " / " .. Label("ironCreed") end
    if key == "defensive" then return L.TRACKER_DEFENSIVE end
    local name, count = key:match("^(%a+)(%d*)$")
    local spell = M.NAMED_AFTER[name]
    local text = C_Spell.GetSpellName(spell) or name --[[@as string]]
    if count ~= "" then text = text .. ", " .. count end
    return Addon.WithIcon(C_Spell.GetSpellTexture(spell), text)
end

---A setting of the profile by its own key; an update follows.
---@param option table an AceConfig option without get and set
---@return table
local function Setting(option)
    ---@param info table AceConfig's info; its last entry is the option's key
    ---@return GameValue
    option.get = function(info)
        return M.db.profile[info[#info]] --[[@as GameValue]]
    end
    ---@param info table
    ---@param value GameValue
    option.set = function(info, value)
        M.db.profile[info[#info]] = value
        M:QueueUpdate()
    end
    return option
end

---A Setting that is a dropdown.
---@param order string[]
---@param prefix string of their texts: L.<prefix>_<VALUE>
---@param option table
---@return table
local function Choice(order, prefix, option)
    ---@type table<string, string>
    local values = {}
    for _, value in ipairs(order) do
        values[value] = L[prefix .. "_" .. value:upper()]
    end
    option.type, option.values, option.sorting = "select", values, order
    return Setting(option)
end

---LibSharedMedia, when another addon brings it.
---@return AddonLibSharedMedia?
function M:SharedMedia()
    return LibStub("LibSharedMedia-3.0", true) --[[@as AddonLibSharedMedia?]]
end

---What the arcs are filled with: a bar texture of LibSharedMedia is a choice only when that is there.
---@return table
local function FillOption()
    local option =
        Choice(M.FILL_ORDER, "TRACKER_FILL", { name = L.TRACKER_FILL, desc = L.TRACKER_FILL_DESC, order = 3.5 })
    local names = option.values --[[@as table<string, string>]]
    ---@return string[]
    option.sorting = function()
        ---@type string[]
        local order = {}
        for _, fill in ipairs(M.FILL_ORDER) do
            if fill ~= M.fills.media or M:SharedMedia() then order[#order + 1] = fill end
        end
        return order
    end
    ---@return table<string, string>
    option.values = function()
        ---@type table<string, string>
        local values = {}
        local order = option.sorting() --[[@as string[] ]]
        for _, fill in ipairs(order) do
            values[fill] = names[fill]
        end
        return values
    end
    return option
end

---Which bar texture of LibSharedMedia.
---@return table
local function MediaOption()
    return Setting({
        type = "select",
        name = L.TRACKER_MEDIA,
        desc = L.TRACKER_MEDIA_DESC,
        order = 3.6,
        ---@return boolean
        hidden = function()
            return M.db.profile.fill ~= M.fills.media or not M:SharedMedia()
        end,
        ---@return table<string, string>
        values = function()
            ---@type table<string, string>
            local names = {}
            local library = M:SharedMedia()
            for name in pairs(library and library:HashTable("statusbar") or {}) do
                names[name] = name
            end
            return names
        end,
    })
end

---A Setting that is a slider.
---@param name string
---@param order number
---@param min number
---@param max number
---@param step number
---@return table
local function Slider(name, order, min, max, step)
    return Setting({ type = "range", name = name, order = order, min = min, max = max, step = step })
end

---Where a buff goes; automatic says where that is now.
---@param buff AddonTrackerBuff
---@param order number
---@return table
local function PlaceOption(buff, order)
    local key = buff.key
    local now = L.TRACKER_NOWHERE
    for _, placed in ipairs(M.layout) do
        if placed.buff == buff then now = L["TRACKER_PLACE_" .. placed.place:upper()] end
    end
    local chosen = M.db.char.places[key]
    ---@type table<string, string>
    local values = {
        [M.AUTO] = chosen == M.AUTO and L.FIRST_AUTO:format(now) or L.TRACKER_AUTO,
        [M.NEVER] = L.TRACKER_NEVER,
    }
    local sorting = { M.AUTO, M.NEVER }
    for _, place in ipairs(M.PLACE_ORDER) do
        values[place] = L["TRACKER_PLACE_" .. place:upper()]
        sorting[#sorting + 1] = place
    end
    return {
        type = "select",
        name = Label(key),
        order = order,
        values = values,
        sorting = sorting,
        ---@return string
        get = function()
            return M.db.char.places[key]
        end,
        ---@param _ table AceConfig's info
        ---@param place string
        set = function(_, place)
            M:SetPlace(key, place)
        end,
    }
end

---@param key string
---@param order number
---@return table
local function ColorOption(key, order)
    return {
        type = "color",
        name = Label(key),
        order = order,
        -- A texture has its own colours; those per count lie over it.
        ---@return boolean
        hidden = function()
            return M.db.profile.fill == M.fills.texture and not key:find("%d")
        end,
        ---@return number, number, number
        get = function()
            local color = M:Color(key)
            return color[1], color[2], color[3]
        end,
        ---@param _ table AceConfig's info
        ---@param r number
        ---@param g number
        ---@param b number
        set = function(_, r, g, b)
            local color = M:Color(key)
            color[1], color[2], color[3] = r, g, b
            M:QueueUpdate()
        end,
    }
end

---The page; the core adds its type, name and place.
---@return table
function M:GetOptions()
    local places = { desc = { type = "description", name = L.TRACKER_PLACES_DESC, order = 0 } }
    for order, buff in ipairs(self.buffs) do
        places[buff.key] = PlaceOption(buff, order)
    end
    local colors = { desc = { type = "description", name = L.TRACKER_COLORS_DESC, order = 0 } }
    for order, key in ipairs(self.COLOR_ORDER) do
        colors[key] = ColorOption(key, order)
    end
    return {
        args = {
            preview = {
                type = "toggle",
                name = L.TRACKER_PREVIEW,
                desc = L.TRACKER_PREVIEW_DESC,
                order = 1,
                disabled = Locked,
                ---@return boolean
                get = function()
                    return self.previewing or false
                end,
                ---@param _ table AceConfig's info
                ---@param on boolean
                set = function(_, on)
                    self:SetPreview(on)
                end,
            },
            show = Choice(self.SHOW_MODE_ORDER, "TRACKER_SHOW", { name = L.TRACKER_SHOW, order = 2, width = "double" }),
            style = Choice(self.STYLE_ORDER, "TRACKER_STYLE", {
                name = L.TRACKER_STYLE,
                order = 3,
            }),
            look = Choice(self.LOOK_ORDER, "TRACKER_LOOK", { name = L.TRACKER_LOOK, order = 2.5 }),
            back = Choice(self.BACK_ORDER, "TRACKER_BACK", { name = L.TRACKER_BACK, order = 6.5 }),
            fill = FillOption(),
            media = MediaOption(),
            time = Setting({ type = "toggle", name = L.TRACKER_TIME, desc = L.TRACKER_TIME_DESC, order = 4 }),
            empty = Setting({ type = "toggle", name = L.TRACKER_EMPTY, desc = L.TRACKER_EMPTY_DESC, order = 4.5 }),
            auraBars = {
                type = "toggle",
                name = L.TRACKER_BARS,
                desc = L.TRACKER_BARS_DESC,
                order = 5,
                width = "full",
                ---@return boolean
                hidden = function()
                    return not self.HasAuraBars()
                end,
                disabled = Locked,
                ---@return boolean
                get = function()
                    return self:HidesOnAuraBars()
                end,
                ---@param _ table AceConfig's info
                ---@param on boolean
                set = function(_, on)
                    self:HideOnAuraBars(on)
                end,
            },
            scale = Slider(L.TRACKER_SCALE, 6, 0.5, 2, 0.05),
            band = Slider(L.TRACKER_BAND, 7, 0, 1, 0.05),
            x = Slider(L.TRACKER_X, 8, -600, 600, 1),
            y = Slider(L.TRACKER_Y, 9, -400, 400, 1),
            placesBox = { type = "group", inline = true, name = L.TRACKER_PLACES, order = 10, args = places },
            colorsBox = { type = "group", inline = true, name = L.TRACKER_COLORS, order = 11, args = colors },
        },
    }
end
