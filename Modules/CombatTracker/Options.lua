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

local AS_ALL = "" -- in the dropdowns of one bar: no value of its own

---The names that are no spell's, and the spell whose icon is before each.
local OWN_NAMES = {
    seal = { L.TRACKER_SEAL, "righteousness" },
    defensive = { L.TRACKER_DEFENSIVE, "defensive" },
    seals = { L.TRACKER_COLORS_SEALS, "righteousness" },
    buffs = { L.TRACKER_COLORS_BUFFS, "holyShield" },
}

---What a buff, a variant, a colour or a group of colours is called, its icon first. "vengeance3" is Vengeance, 3.
---@param key string
---@return string
local function Label(key)
    if key == "holyStrike" then return Label("shieldsworn") .. " / " .. Label("ironCreed") end
    local own = OWN_NAMES[key]
    if own then return Addon.WithIcon(C_Spell.GetSpellTexture(M.NAMED_AFTER[own[2]]), own[1]) end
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
    return Addon.ModuleSetting(M, option)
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

-- Dropdowns for LibSharedMedia, of AceGUI-3.0-SharedMediaWidgets, which many addons bring. They make their
-- list only when opened: an ordinary dropdown makes a row for each of hundreds of sounds whenever the page is drawn.
local SOUND_PICKER, BAR_PICKER = "LSM30_Sound", "LSM30_Statusbar"

---@param widget string
---@return string? widget nil when no addon brings it
local function Picker(widget)
    return LibStub("AceGUI-3.0"):GetWidgetVersion(widget) and M:SharedMedia() and widget or nil
end

---The bar textures of LibSharedMedia, by name.
---@return table<string, string>
local function MediaNames()
    ---@type table<string, string>
    local names = {}
    local library = M:SharedMedia()
    for name in pairs(library and library:HashTable("statusbar") or {}) do
        names[name] = name
    end
    return names
end

---The dropdown of how a buff comes in, with "at once" on top.
---@param order number
---@param own boolean? for one bar: also "as the others"
---@return table
local function AppearOption(order, own)
    local values = M:AppearNames()
    ---@type string[]
    local sorting = {}
    for name in pairs(values) do
        sorting[#sorting + 1] = name
    end
    table.sort(sorting)
    table.insert(sorting, 1, M.NO_ANIMATION)
    values[M.NO_ANIMATION] = L.TRACKER_APPEAR_NONE
    if own then
        table.insert(sorting, 1, AS_ALL)
        values[AS_ALL] = L.TRACKER_OWN_NONE
    end
    return {
        type = "select",
        name = L.TRACKER_APPEAR,
        desc = L.TRACKER_APPEAR_DESC,
        order = order,
        values = values,
        sorting = sorting,
    }
end

---Leaves the bar textures of LibSharedMedia out of a dropdown of fills while no addon brings that library.
---@param option table
---@return table
local function WithMedia(option)
    local names = option.values --[[@as table<string, string>]]
    local all = option.sorting --[[@as string[] ]]
    ---@return string[]
    option.sorting = function()
        ---@type string[]
        local order = {}
        for _, fill in ipairs(all) do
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
        order = 4,
        ---@return boolean
        hidden = function()
            return M.db.profile.fill ~= M.fills.media or not M:SharedMedia()
        end,
        dialogControl = Picker(BAR_PICKER),
        values = MediaNames,
    })
end

---The buff whose own settings are shown.
---@return AddonTrackerBuff?
local function OwnBuff()
    for _, buff in ipairs(M.buffs) do
        if buff.key == M.ownBuff then return buff end
    end
end

---A dropdown for one buff's own value of a setting.
---@param option table a select with its values
---@param hidden (fun(buff: AddonTrackerBuff): boolean)?
---@return table
local function Own(option, hidden)
    ---@param info table AceConfig's info; its last entry is the setting
    ---@return string
    option.get = function(info)
        return M.db.profile.own[M.ownBuff][info[#info]] or AS_ALL
    end
    ---@param info table
    ---@param value string
    option.set = function(info, value)
        M.db.profile.own[M.ownBuff][info[#info]] = value ~= AS_ALL and value or nil
        M:QueueUpdate()
    end
    ---@return boolean
    option.hidden = function()
        local buff = OwnBuff()
        return not buff or hidden ~= nil and hidden(buff)
    end
    return option
end

---A choice for one buff, with "as the others" on top.
---@param order string[]
---@param prefix string of their texts
---@param option table
---@param hidden (fun(buff: AddonTrackerBuff): boolean)?
---@return table
local function OwnChoice(order, prefix, option, hidden)
    local sorting = { AS_ALL }
    for _, value in ipairs(order) do
        sorting[#sorting + 1] = value
    end
    Choice(order, prefix, option)
    option.values[AS_ALL], option.sorting = L.TRACKER_OWN_NONE, sorting
    return Own(option, hidden)
end

---How opaque one bar is. At what the others have it follows them.
---@return table
local function OwnOpacity()
    return {
        type = "range",
        name = L.TRACKER_OPACITY,
        desc = L.TRACKER_OPACITY_OWN_DESC,
        order = 5.6,
        min = 0.1,
        max = 1,
        step = 0.05,
        isPercent = true,
        ---@return boolean
        hidden = function()
            return not OwnBuff()
        end,
        ---@return number
        get = function()
            return M:Opacity(M.ownBuff --[[@as string]])
        end,
        ---@param _ table AceConfig's info
        ---@param opacity number
        set = function(_, opacity)
            local profile, key = M.db.profile, M.ownBuff --[[@as string]]
            profile.opacities[key] = opacity ~= profile.opacity and opacity or nil
            M:QueueUpdate()
        end,
    }
end

local SPEAKER = "|TInterface\\Common\\VoiceChat-Speaker:16|t"
local SHARED_SILENCE = "None" -- LibSharedMedia's own "no sound"; the dropdowns have one already

---What a sound is called in the dropdowns.
---@param name string
---@return string
local function SoundTitle(name)
    if name == AS_ALL then return L.TRACKER_OWN_NONE end
    if name == M.NO_SOUND then return L.TRACKER_NO_SOUND end
    local title = M.SOUNDS[name]
    return title and Addon.NAME .. ": " .. title or name
end

---The addon's own sounds and those of LibSharedMedia, in the order of a dropdown.
---@param own boolean? for one bar: also "as the others"
---@return string[]
local function SoundNames(own)
    ---@type string[]
    local names = {}
    local library = M:SharedMedia()
    for name in pairs(library and library:HashTable("sound") or {}) do
        if name ~= SHARED_SILENCE then names[#names + 1] = name end
    end
    for name in pairs(M.SOUNDS) do
        names[#names + 1] = name
    end
    table.sort(names)
    table.insert(names, 1, M.NO_SOUND)
    if own then table.insert(names, 1, AS_ALL) end
    return names
end

---Has a dropdown of sounds use the picker, which knows a sound by its title: that is its text and its value.
---@param option table
---@param own boolean?
local function WithPicker(option, own)
    option.dialogControl, option.sorting = SOUND_PICKER, nil
    ---@return table<string, string|number>
    option.values = function()
        ---@type table<string, string|number>
        local files = {}
        for _, name in ipairs(SoundNames(own)) do
            files[SoundTitle(name)] = M.SoundFile(name) or SoundTitle(name)
        end
        return files
    end
    local Get = option.get --[[@as fun(info: table): string]]
    local Set = option.set --[[@as fun(info: table, name: string)]]
    ---@param info table AceConfig's info
    ---@return string
    option.get = function(info)
        return SoundTitle(Get(info))
    end
    ---@param info table
    ---@param title string
    option.set = function(info, title)
        for _, name in ipairs(SoundNames(own)) do
            if SoundTitle(name) == title then
                Set(info, name)
                return
            end
        end
    end
end

---Adds a dropdown of sounds, and a speaker next to it unless the picker has one. Picking a sound plays it.
---@param args table<string, table>
---@param setting string
---@param order number
---@param own boolean? for one bar: also "as the others"
local function AddSound(args, setting, order, own)
    local picker = Picker(SOUND_PICKER) ~= nil
    local option = {
        type = "select",
        name = L["TRACKER_" .. setting:upper()],
        order = order,
        width = not picker and 0.75 or nil,
    }
    ---@return string[]
    option.sorting = function()
        return SoundNames(own)
    end
    ---@return table<string, string>
    option.values = function()
        ---@type table<string, string>
        local values = {}
        for _, name in ipairs(SoundNames(own)) do
            values[name] = SoundTitle(name)
        end
        return values
    end
    if own then
        ---@param buff AddonTrackerBuff
        ---@return boolean
        Own(option, function(buff)
            return not M:CanSound(buff, setting)
        end)
    else
        Setting(option)
    end
    local Save = option.set --[[@as fun(info: table, name: string)]]
    ---@param info table AceConfig's info
    ---@param name string
    option.set = function(info, name)
        Save(info, name)
        M:PlaySound(name)
    end
    if picker then WithPicker(option, own) end
    args[setting] = option
    if picker then return end
    ---@return string
    local function Chosen()
        local buff = own and OwnBuff()
        return buff and M:Of(buff, setting) or M.db.profile[setting] --[[@as string]]
    end
    args[setting .. "Play"] = {
        type = "execute",
        name = SPEAKER,
        desc = L.TRACKER_LISTEN,
        order = order + 0.5,
        width = 0.25,
        hidden = option.hidden,
        ---@return boolean
        disabled = function()
            return Chosen() == M.NO_SOUND
        end,
        func = function()
            M:PlaySound(Chosen())
        end,
    }
end

---The settings one bar has of its own: first which bar, then what is different there.
---@return table
local function OwnOptions()
    ---@type table<string, string>
    local names = {}
    ---@type string[]
    local order = {}
    for index, buff in ipairs(M.buffs) do
        names[buff.key], order[index] = Label(buff.key), buff.key
    end
    local args = {
        desc = { type = "description", name = L.TRACKER_OWN_DESC, order = 0 },
        buff = {
            type = "select",
            name = L.TRACKER_OWN_BUFF,
            order = 1,
            width = "double",
            ---@return table<string, string>
            values = function()
                return names
            end,
            sorting = order,
            ---@return string?
            get = function()
                return M.ownBuff
            end,
            ---@param _ table AceConfig's info
            ---@param key string
            set = function(_, key)
                M.ownBuff = key
            end,
        },
        look = OwnChoice(M.LOOK_ORDER, "TRACKER_LOOK", { name = L.TRACKER_LOOK, order = 2 }),
        fill = WithMedia(OwnChoice(M.FILL_ORDER, "TRACKER_FILL", { name = L.TRACKER_FILL, order = 3 })),
        media = Own(
            {
                type = "select",
                name = L.TRACKER_MEDIA,
                desc = L.TRACKER_MEDIA_DESC,
                order = 4,
                dialogControl = Picker(BAR_PICKER),
                values = MediaNames,
            },
            ---@param buff AddonTrackerBuff
            ---@return boolean
            function(buff)
                return M.db.profile.own[buff.key].fill ~= M.fills.media or not M:SharedMedia()
            end
        ),
        motion = OwnChoice(
            M.MOTION_ORDER,
            "TRACKER_MOTION",
            { name = L.TRACKER_MOTION, desc = L.TRACKER_MOTION_DESC, order = 4.5 },
            ---@param buff AddonTrackerBuff
            ---@return boolean
            function(buff)
                return M:Of(buff, "fill") ~= M.fills.texture
            end
        ),
        stacks = OwnChoice(
            M.STACK_ORDER,
            "TRACKER_STACKS",
            { name = L.TRACKER_STACKS, order = 5, width = "double" },
            ---@param buff AddonTrackerBuff
            ---@return boolean
            function(buff)
                return not buff.max
            end
        ),
    }
    args.appear = Own(AppearOption(5.5, true))
    args.opacity = OwnOpacity()
    for index, setting in ipairs(M.SOUND_ORDER) do
        AddSound(args, setting, 5 + index, true)
    end
    return args
end

---Whether a buff that shows has this value of a setting.
---@param setting "look"|"fill"|"motion"
---@param value string
---@param is boolean false: whether one has another value
---@return boolean
local function AnyOf(setting, value, is)
    for _, placed in ipairs(M.layout) do
        if (M:Of(placed.buff, setting) == value) == is then return true end
    end
    return false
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
---@param count string? which stack it is of
---@return table
local function ColorOption(key, order, count)
    return {
        type = "color",
        name = count or Label(key),
        order = order,
        width = count and "half" or nil,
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

---The colours: of the seals, of the other buffs, and of each buff that has one per stack.
---@return table<string, table>
local function ColorGroups()
    ---@type table<string, table>
    local groups = { desc = { type = "description", name = L.TRACKER_COLORS_DESC, order = 0 } }
    ---@type table<string, boolean>
    local isSeal = {}
    for _, seal in ipairs(Addon.SEALS) do
        isSeal[seal.key] = true
    end
    for order, key in ipairs(M.COLOR_ORDER) do
        local counted, count = key:match("^(%a+)(%d)$") --[[@as string?]]
        local which = counted or isSeal[key] and "seals" or "buffs"
        local group = groups[which]
        if not group then
            group = {
                type = "group",
                inline = true,
                name = Label(which),
                order = order,
                -- A texture has its own colours; those per count lie over it.
                ---@return boolean
                hidden = function()
                    return not counted and not AnyOf("fill", M.fills.texture, false)
                end,
                args = {},
            }
            groups[which] = group
        end
        group.args[key] = ColorOption(key, order, count)
    end
    return groups
end

---A box of settings on the page.
---@param name string
---@param order number
---@param args table<string, table>
---@return table
local function Box(name, order, args)
    return { type = "group", inline = true, name = name, order = order, args = args }
end

---A tab of the page. Only the one that is open is made, so the page stays quick.
---@param name string
---@param order number
---@param args table<string, table>
---@return table
local function Tab(name, order, args)
    return { type = "group", name = name, order = order, args = args }
end

---The page; the core adds its type, name and place.
---@return table
function M:GetOptions()
    local places = { desc = { type = "description", name = L.TRACKER_PLACES_DESC, order = 0 } }
    for order, buff in ipairs(self.buffs) do
        places[buff.key] = PlaceOption(buff, order)
    end
    local sounds = { desc = { type = "description", name = L.TRACKER_SOUNDS_DESC, order = 0 } }
    AddSound(sounds, "sealSoon", 1)
    AddSound(sounds, "sealGone", 3)
    sounds.soonSeconds = Slider(L.TRACKER_SOONSECONDS, 2, 1, 15, 1)
    sounds.all = { type = "header", name = L.TRACKER_SOUNDS_ALL, order = 4 }
    for order, setting in ipairs(self.SOUND_ORDER) do
        AddSound(sounds, setting, 4 + order)
    end
    return {
        childGroups = "tab",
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
            generalTab = Tab(L.GENERAL, 10, {
                show = Choice(
                    Addon.SHOW_MODE_ORDER,
                    "TRACKER_SHOW",
                    { name = L.TRACKER_SHOW, order = 2, width = "double" }
                ),
                auraBars = {
                    type = "toggle",
                    name = L.TRACKER_BARS,
                    desc = L.TRACKER_BARS_DESC,
                    order = 2.5,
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
                placeBox = Box(L.TRACKER_PLACE_BOX, 6, {
                    scale = Slider(L.TRACKER_SCALE, 1, 0.5, 2, 0.05),
                    x = Slider(L.TRACKER_X, 2, -600, 600, 1),
                    y = Slider(L.TRACKER_Y, 3, -400, 400, 1),
                }),
            }),
            lookTab = Tab(L.TRACKER_LOOK, 11, {
                lookBox = Box(L.TRACKER_LOOK, 3, {
                    look = Choice(self.LOOK_ORDER, "TRACKER_LOOK", { name = L.TRACKER_LOOK, order = 1 }),
                    style = Choice(self.STYLE_ORDER, "TRACKER_STYLE", {
                        name = L.TRACKER_STYLE,
                        order = 2,
                        -- An upright bar has no circle to run along.
                        ---@return boolean
                        disabled = function()
                            return not AnyOf("look", M.looks.bar, false)
                        end,
                    }),
                    fill = WithMedia(Choice(self.FILL_ORDER, "TRACKER_FILL", {
                        name = L.TRACKER_FILL,
                        desc = L.TRACKER_FILL_DESC,
                        order = 3,
                    })),
                    media = MediaOption(),
                    back = Choice(self.BACK_ORDER, "TRACKER_BACK", { name = L.TRACKER_BACK, order = 5 }),
                    band = Slider(L.TRACKER_BAND, 6, 0, 1, 0.05),
                    opacity = Setting({
                        type = "range",
                        name = L.TRACKER_OPACITY,
                        desc = L.TRACKER_OPACITY_DESC,
                        order = 7,
                        min = 0.1,
                        max = 1,
                        step = 0.05,
                        isPercent = true,
                    }),
                }),
                stacksBox = Box(L.TRACKER_STACKS_BOX, 4, {
                    stacks = Choice(self.STACK_ORDER, "TRACKER_STACKS", {
                        name = L.TRACKER_STACKS,
                        order = 1,
                        width = "double",
                    }),
                    empty = Setting({ type = "toggle", name = L.TRACKER_EMPTY, desc = L.TRACKER_EMPTY_DESC, order = 2 }),
                    time = Setting({ type = "toggle", name = L.TRACKER_TIME, desc = L.TRACKER_TIME_DESC, order = 3 }),
                    swing = Setting({ type = "toggle", name = L.TRACKER_SWING, desc = L.TRACKER_SWING_DESC, order = 4 }),
                }),
            }),
            moveTab = Tab(L.TRACKER_APPEAR_BOX, 12, {
                motionBox = Box(L.TRACKER_MOTION_BOX, 1, {
                    motion = Choice(self.MOTION_ORDER, "TRACKER_MOTION", {
                        name = L.TRACKER_MOTION,
                        desc = L.TRACKER_MOTION_DESC,
                        order = 4.5,
                        ---@return boolean
                        hidden = function()
                            return not AnyOf("fill", M.fills.texture, true)
                        end,
                    }),
                    react = Setting({
                        type = "toggle",
                        name = L.TRACKER_REACT,
                        desc = L.TRACKER_REACT_DESC,
                        order = 4.6,
                        ---@return boolean
                        hidden = function()
                            return not AnyOf("fill", M.fills.texture, true)
                                or not AnyOf("motion", M.motions.alive, true)
                        end,
                    }),
                    speed = Setting({
                        type = "range",
                        name = L.TRACKER_SPEED,
                        desc = L.TRACKER_SPEED_DESC,
                        order = 4.7,
                        min = 0.25,
                        max = 3,
                        step = 0.05,
                        isPercent = true,
                        ---@return boolean
                        hidden = function()
                            return not AnyOf("fill", M.fills.texture, true)
                                or not AnyOf("motion", M.motions.still, false)
                        end,
                    }),
                }),
                appearBox = Box(L.TRACKER_APPEAR_BOX, 5, {
                    appear = Setting(AppearOption(1)),
                    appearTime = Slider(L.TRACKER_APPEAR_TIME, 2, 0.1, 1.5, 0.05),
                    flash = Setting({ type = "toggle", name = L.TRACKER_FLASH, desc = L.TRACKER_FLASH_DESC, order = 3 }),
                    smooth = Setting({
                        type = "toggle",
                        name = L.TRACKER_SMOOTH,
                        desc = L.TRACKER_SMOOTH_DESC,
                        order = 4,
                    }),
                    drain = Setting({ type = "toggle", name = L.TRACKER_DRAIN, desc = L.TRACKER_DRAIN_DESC, order = 5 }),
                }),
            }),
            soundsBox = Tab(L.TRACKER_SOUNDS, 13, sounds),
            buffsTab = Tab(L.TRACKER_PLACES, 14, {
                placesBox = Box(L.TRACKER_PLACES, 1, places),
                ownBox = Box(L.TRACKER_OWN, 2, OwnOptions()),
            }),
            colorsBox = Tab(L.TRACKER_COLORS, 15, ColorGroups()),
        },
    }
end
