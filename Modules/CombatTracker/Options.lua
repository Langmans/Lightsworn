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

---What a buff, a variant, a colour or a group of colours is called, its icon first.
---@param key string
---@return string
local function Label(key)
    if key == "holyStrike" then return Label("shieldsworn") .. " / " .. Label("ironCreed") end
    local own = OWN_NAMES[key]
    if own then return Addon.WithIcon(C_Spell.GetSpellTexture(M.NAMED_AFTER[own[2]]), own[1]) end
    local spell = M.NAMED_AFTER[key]
    return Addon.WithIcon(C_Spell.GetSpellTexture(spell), C_Spell.GetSpellName(spell) or key)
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

local Alive = LibStub("LibComeAlive-1.0") --[[@as LibComeAlive]]
local LSM = LibStub("LibSharedMedia-3.0") --[[@as LibSharedMedia-3.0]]
-- Dropdowns of LibTakeYourPick, which stay quick with hundreds of sounds and show what they list.
local SOUND_PICKER, BAR_PICKER = "TakeYourPick-Sound", "TakeYourPick-Statusbar"

---The bar textures of LibSharedMedia, by name.
---@return table<string, string>
local function MediaNames()
    ---@type table<string, string>
    local names = {}
    for name in pairs(LSM:HashTable("statusbar")) do
        names[name] = name
    end
    return names
end

---The dropdown of how a buff comes in, with "at once" on top.
---@param order number
---@param own boolean? for one bar: also "as the others"
---@return table
local function AppearOption(order, own)
    local values = Alive:Entrances()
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
            return M.db.profile.fill ~= M.fills.media
        end,
        dialogControl = BAR_PICKER,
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

local SHARED_SILENCE = "None" -- LibSharedMedia's own "no sound"; the dropdowns have one already

---A dropdown of the sounds addons share, ours among them; picking one plays it.
---@param setting string
---@param order number
---@param extra table<string, string>? choices above the sounds -> what they are called
---@return table
local function SoundOption(setting, order, extra)
    local option =
        { type = "select", name = L["TRACKER_" .. setting:upper()], order = order, dialogControl = SOUND_PICKER }
    ---@return string[]
    option.sorting = function()
        ---@type string[]
        local names = {}
        for name in pairs(LSM:HashTable("sound")) do
            if name ~= SHARED_SILENCE then names[#names + 1] = name end
        end
        table.sort(names)
        table.insert(names, 1, M.NO_SOUND)
        for _, key in ipairs({ M.GAME_SOUND, M.VARIED, M.EACH_SEAL, AS_ALL }) do
            if extra and extra[key] then table.insert(names, 1, key) end
        end
        return names
    end
    ---@return table<string, string>
    option.values = function()
        ---@type table<string, string>
        local values = { [M.NO_SOUND] = L.TRACKER_NO_SOUND }
        for key, name in pairs(extra or {}) do
            values[key] = name
        end
        for name in pairs(LSM:HashTable("sound")) do
            if name ~= SHARED_SILENCE then values[name] = name end
        end
        return values
    end
    if extra and extra[AS_ALL] then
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
    return option
end

local SEAL_SOUNDS = { "sealCast", "sealSoon", "sealGone" }

---The sounds each seal has of its own: first which seal, then its sounds. Only for what is not one sound for all.
---@param order number
---@return table
local function EachSealBox(order)
    ---@type table<string, string>
    local names = {}
    ---@type string[]
    local sorting = {}
    for index, seal in ipairs(Addon.SEALS) do
        names[seal.key], sorting[index] = Label(seal.key), seal.key
    end
    local args = {
        seal = {
            type = "select",
            name = L.TRACKER_SOUND_SEAL,
            order = 1,
            values = names,
            sorting = sorting,
            ---@return string
            get = function()
                return M.soundSeal
            end,
            ---@param _ table AceConfig's info
            ---@param key string
            set = function(_, key)
                M.soundSeal = key
            end,
        },
    }
    for index, setting in ipairs(SEAL_SOUNDS) do
        local extra = { [M.VARIED] = L.TRACKER_VARIED }
        if setting == "sealCast" then extra[M.GAME_SOUND] = L.TRACKER_GAME_SOUND end
        local option = SoundOption(setting, 1 + index, extra)
        ---@return string
        option.get = function()
            return M.db.profile.sealSounds[M.soundSeal][setting]
        end
        ---@param _ table AceConfig's info
        ---@param name string
        option.set = function(_, name)
            M.db.profile.sealSounds[M.soundSeal][setting] = name
            M:PlaySeal(M.soundSeal, setting)
        end
        ---@return boolean
        option.hidden = function()
            return M.db.profile[setting] ~= M.EACH_SEAL
        end
        args[setting] = option
    end
    return {
        type = "group",
        inline = true,
        name = L.TRACKER_EACH_SEAL,
        order = order,
        ---@return boolean
        hidden = function()
            for _, setting in ipairs(SEAL_SOUNDS) do
                if M.db.profile[setting] == M.EACH_SEAL then return false end
            end
            return true
        end,
        args = args,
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
        fill = OwnChoice(M.FILL_ORDER, "TRACKER_FILL", { name = L.TRACKER_FILL, order = 3 }),
        media = Own(
            {
                type = "select",
                name = L.TRACKER_MEDIA,
                desc = L.TRACKER_MEDIA_DESC,
                order = 4,
                dialogControl = BAR_PICKER,
                values = MediaNames,
            },
            ---@param buff AddonTrackerBuff
            ---@return boolean
            function(buff)
                return M.db.profile.own[buff.key].fill ~= M.fills.media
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
        args[setting] = SoundOption(setting, 5 + index, { [AS_ALL] = L.TRACKER_OWN_NONE })
    end
    return args
end

---Whether a buff that shows has this value of a setting.
---@param setting "look"|"fill"|"motion"|"stacks"
---@param value string
---@param is boolean false: whether one has another value
---@return boolean
local function AnyOf(setting, value, is)
    for _, placed in ipairs(M.layout) do
        if (M:Of(placed.buff, setting) == value) == is then return true end
    end
    return false
end

---Whether no buff that shows has a texture that is alive, so none reacts to the fight.
---@return boolean
local function NoneAlive()
    return not AnyOf("fill", M.fills.texture, true) or not AnyOf("motion", M.motions.alive, true)
end

---@return boolean
local function NoEcho()
    return not M:ShowsEcho()
end

---A Setting that is a slider.
---@param name string
---@param order number
---@param min number
---@param max number
---@param step number
---@param desc string?
---@return table
local function Slider(name, order, min, max, step, desc)
    return Setting({ type = "range", name = name, desc = desc, order = order, min = min, max = max, step = step })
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

---The colours: of the seals and of the other buffs.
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
        local which = isSeal[key] and "seals" or "buffs"
        local group = groups[which]
        if not group then
            group = {
                type = "group",
                inline = true,
                name = Label(which),
                order = order,
                -- A texture has its own colours; the pieces that lie over it have these.
                ---@return boolean
                hidden = function()
                    return not AnyOf("fill", M.fills.texture, false) and not AnyOf("stacks", M.stacks.over, true)
                end,
                args = {},
            }
            groups[which] = group
        end
        group.args[key] = ColorOption(key, order)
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
    sounds.sealCast = SoundOption(
        "sealCast",
        0.5,
        { [self.EACH_SEAL] = L.TRACKER_EACH_SEAL, [self.GAME_SOUND] = L.TRACKER_GAME_SOUND }
    )
    sounds.sealWeapon = Setting({
        type = "toggle",
        name = L.TRACKER_WEAPON,
        desc = L.TRACKER_WEAPON_DESC,
        order = 0.7,
        ---@return boolean
        hidden = function()
            local sound = self.db.profile.sealCast
            return sound == self.GAME_SOUND or sound == self.NO_SOUND
        end,
    })
    sounds.sealSoon = SoundOption("sealSoon", 1, { [self.EACH_SEAL] = L.TRACKER_EACH_SEAL })
    sounds.sealGone = SoundOption("sealGone", 3, { [self.EACH_SEAL] = L.TRACKER_EACH_SEAL })
    sounds.eachBox = EachSealBox(3.5)
    sounds.soonSeconds = Slider(L.TRACKER_SOONSECONDS, 2, 1, 15, 1)
    sounds.all = { type = "header", name = L.TRACKER_SOUNDS_ALL, order = 4 }
    for order, setting in ipairs(self.SOUND_ORDER) do
        sounds[setting] = SoundOption(setting, 4 + order)
    end
    sounds.soundBurst = SoundOption("soundBurst", 8)
    sounds.soundBurst.desc, sounds.soundBurst.hidden = L.TRACKER_SOUNDBURST_DESC, NoEcho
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
                        return not self.auraBars:IsThere()
                    end,
                    disabled = Locked,
                    ---@return boolean
                    get = function()
                        return self.auraBars:IsOn()
                    end,
                    ---@param _ table AceConfig's info
                    ---@param on boolean
                    set = function(_, on)
                        self.auraBars:Set(on)
                    end,
                },
                placeBox = Box(L.TRACKER_PLACE_BOX, 6, {
                    scale = Slider(L.TRACKER_SCALE, 1, 0.5, 2, 0.05),
                    x = Slider(L.TRACKER_X, 2, -600, 600, 1),
                    y = Slider(L.TRACKER_Y, 3, -400, 400, 1),
                    arcGap = Slider(L.TRACKER_ARCGAP, 4, -15, 30, 1, L.TRACKER_GAP_DESC),
                    middleGap = Slider(L.TRACKER_MIDDLEGAP, 5, -60, 200, 1, L.TRACKER_GAP_DESC),
                    belowGap = Slider(L.TRACKER_BELOWGAP, 6, -10, 60, 1, L.TRACKER_GAP_DESC),
                }),
            }),
            lookTab = Tab(L.TRACKER_LOOK, 11, {
                lookBox = Box(L.TRACKER_LOOK, 3, {
                    look = Choice(self.LOOK_ORDER, "TRACKER_LOOK", { name = L.TRACKER_LOOK, order = 1 }),
                    below = Choice(self.BELOW_ORDER, "TRACKER_BELOW", {
                        name = L.TRACKER_PLACE_CENTER,
                        desc = L.TRACKER_BELOW_DESC,
                        order = 1.5,
                    }),
                    style = Choice(self.STYLE_ORDER, "TRACKER_STYLE", {
                        name = L.TRACKER_STYLE,
                        order = 2,
                        -- A bar has no circle to run along.
                        ---@return boolean
                        disabled = function()
                            return not AnyOf("look", M.looks.bar, false)
                        end,
                    }),
                    fill = Choice(self.FILL_ORDER, "TRACKER_FILL", {
                        name = L.TRACKER_FILL,
                        desc = L.TRACKER_FILL_DESC,
                        order = 3,
                    }),
                    media = MediaOption(),
                    back = Choice(self.BACK_ORDER, "TRACKER_BACK", { name = L.TRACKER_BACK, order = 5 }),
                    band = Slider(L.TRACKER_BAND, 6, 0, 1, 0.05),
                    icons = Choice(self.ICON_ORDER, "TRACKER_ICONS", {
                        name = L.TRACKER_ICONS,
                        desc = L.TRACKER_ICONS_DESC,
                        order = 6.5,
                    }),
                    shadow = Setting({
                        type = "toggle",
                        name = L.TRACKER_SHADOW,
                        desc = L.TRACKER_SHADOW_DESC,
                        order = 6.6,
                    }),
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
                        hidden = NoneAlive,
                    }),
                    reactGroup = Setting({
                        type = "toggle",
                        name = L.TRACKER_REACT_GROUP,
                        desc = L.TRACKER_REACT_GROUP_DESC,
                        order = 4.65,
                        ---@return boolean
                        disabled = function()
                            return not M.db.profile.react
                        end,
                        hidden = NoneAlive,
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
                    burst = Setting({
                        type = "toggle",
                        name = L.TRACKER_BURST,
                        desc = L.TRACKER_BURST_DESC,
                        order = 6,
                        hidden = NoEcho,
                    }),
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
