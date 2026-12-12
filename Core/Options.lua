local addonName, ns = ...

-- The options, in the game's own AddOns settings and in a window of their own (`options` of the
-- slash command): the general page, then Profiles and About.

---@type Addon
local Addon = ns
local L = Addon.L

-- The entries of AceDBOptions' own Profiles page. AceDBOptions hands every addon the same args
-- table, and other addons write into it, so only these are copied.
local PROFILE_OPTIONS = {
    "desc",
    "descreset",
    "reset",
    "current",
    "choosedesc",
    "new",
    "choose",
    "copydesc",
    "copyfrom",
    "deldesc",
    "delete",
}

-- The options' own window: the size it opens at and the least it can be dragged to. AceGUI's
-- frames are shared between addons, so its own least size comes back when the window closes.
local WINDOW_WIDTH, WINDOW_HEIGHT = 560, 440
local MIN_WIDTH, MIN_HEIGHT = 460, 340
local ACEGUI_MIN_WIDTH, ACEGUI_MIN_HEIGHT = 400, 200

-- The AceGUI frames the window has been on, each hooked once.
---@type table<Frame, true>
local hookedFrames = {}

---Gives a frame the window closed on back AceGUI's own least size.
---@param frame Frame
local function ResetBounds(frame)
    frame:SetResizeBounds(ACEGUI_MIN_WIDTH, ACEGUI_MIN_HEIGHT)
end

---A setting bound to the profile field of its own key.
---@param option table an AceConfig option without get and set
---@return table
local function Setting(option)
    ---@param info table AceConfig's info; its last entry is the option's key
    ---@return GameValue
    option.get = function(info)
        return Addon.db.profile[info[#info]] --[[@as GameValue]]
    end
    ---@param info table
    ---@param value GameValue
    option.set = function(info, value)
        Addon.db.profile[info[#info]] = value
        Addon:ApplySettings()
    end
    return option
end

---Puts the settings into effect, after a change or another profile.
function Addon:ApplySettings()
    local me = self.me
    if me and me.free ~= self.db.profile.freeAssign then
        me.free = self.db.profile.freeAssign
        self:SendStatus()
    end
    self:FillPart()
    self:PlaceWindow()
    self:BarMoved()
    self:ApplyMinimapButton()
    self:Remind()
end

---@return table
local function BarOptions()
    ---@type table<string, string>
    local modes = {}
    for _, mode in ipairs(Addon.BAR_MODE_ORDER) do
        modes[mode] = L["BAR_MODE_" .. mode:upper()]
    end
    ---@type table<string, string>
    local furyModes = {}
    for _, mode in ipairs(Addon.FURY_MODE_ORDER) do
        furyModes[mode] = L["FURY_MODE_" .. mode:upper()]
    end
    ---@type table<string, string>
    local social = {}
    for _, mode in ipairs(Addon.SOCIAL_MODE_ORDER) do
        social[mode] = L["SOCIAL_MODE_" .. mode:upper()]
    end
    local args = {
        social = Setting({
            type = "select",
            name = L.SOCIAL_MODE,
            desc = L.SOCIAL_MODE_DESC,
            order = 10,
            width = "double",
            values = social,
            sorting = Addon.SOCIAL_MODE_ORDER,
        }),
        furyMode = Setting({
            type = "select",
            name = L.FURY_MODE,
            desc = L.FURY_MODE_DESC,
            order = 9,
            values = furyModes,
            sorting = Addon.FURY_MODE_ORDER,
        }),
        bar = Setting({
            type = "select",
            name = L.BAR_MODE,
            order = 1,
            values = modes,
            sorting = Addon.BAR_MODE_ORDER,
        }),
        glow = Setting({ type = "toggle", name = L.GLOW, desc = L.GLOW_DESC, order = 2, width = "double" }),
        barLocked = Setting({ type = "toggle", name = L.BAR_LOCKED, desc = L.BAR_LOCKED_DESC, order = 3 }),
        barKeepRatio = Setting({
            type = "toggle",
            name = L.BAR_KEEP_RATIO,
            desc = L.BAR_KEEP_RATIO_DESC,
            order = 4,
        }),
        barSize = Setting({
            type = "range",
            ---@return string
            name = function()
                return Addon.db.profile.barKeepRatio and L.BAR_SIZE or L.BAR_WIDTH
            end,
            desc = L.BAR_SIZE_DESC,
            order = 5,
            min = 12,
            max = 60,
            step = 1,
        }),
        barHeight = Setting({
            type = "range",
            name = L.BAR_HEIGHT,
            order = 6,
            min = 12,
            max = 60,
            step = 1,
            ---@return boolean
            hidden = function()
                return Addon.db.profile.barKeepRatio --[[@as boolean]]
            end,
        }),
        barScale = Setting({ type = "range", name = L.BAR_SCALE, order = 7, min = 0.5, max = 2, step = 0.05 }),
        greaterFrom = Setting({
            type = "range",
            name = L.GREATER_FROM,
            desc = L.GREATER_FROM_DESC,
            order = 8,
            min = 1,
            max = 10,
            step = 1,
        }),
    }
    return { type = "group", inline = true, name = L.BAR, order = 4, args = args }
end

---@return table
local function RemindOptions()
    local toasts = Addon.toasts
    local cheers = LibStub("LibCheers-1.0") --[[@as LibCheers]]
    local look = cheers.skins[toasts:SkinFor()]
    local lookOptions = look.GetOptions and look:GetOptions(toasts) or nil
    if lookOptions then
        lookOptions.inline, lookOptions.order = true, 20
    end
    local args = {
        desc = { type = "description", name = L.REMIND_DESC, order = 1 },
        remindAura = Setting({ type = "toggle", name = L.REMIND_AURA, order = 2 }),
        remindFury = Setting({ type = "toggle", name = L.FURY_MODE, order = 3 }),
        remindBless = Setting({ type = "toggle", name = L.REMIND_BLESSINGS, order = 4 }),
        look = {
            type = "select",
            name = L.LOOK,
            desc = L.LOOK_DESC,
            order = 5,
            width = "double",
            ---@return table<string, string>
            values = function()
                local names = cheers:SkinNames()
                names[""] = L.LOOK_AUTO:format(names[cheers:DefaultSkin()])
                return names
            end,
            ---@return string
            get = function()
                return toasts.Settings().skin or ""
            end,
            ---@param _ table? AceConfig's info
            ---@param value string
            set = function(_, value)
                toasts.Settings().skin = value ~= "" and value or nil
            end,
        },
        test = {
            type = "execute",
            name = L.REMIND_TEST,
            desc = L.REMIND_TEST_DESC,
            order = 6,
            func = Addon.ShowExampleToast,
        },
        place = {
            type = "execute",
            name = L.REMIND_PLACE,
            order = 7,
            func = function()
                toasts:ResetPosition()
                Addon.ShowExampleToast()
            end,
        },
        lookOptions = lookOptions,
    }
    return { type = "group", inline = true, name = L.REMINDERS, order = 5, args = args }
end

---@return table
local function GeneralOptions()
    return {
        type = "group",
        name = L.GENERAL,
        order = 1,
        args = {
            desc = { type = "description", name = L.GENERAL_DESC, order = 1 },
            soloAssign = Setting({
                type = "toggle",
                name = L.SOLO_ASSIGN,
                desc = L.SOLO_ASSIGN_DESC,
                order = 1.5,
                width = "full",
            }),
            freeAssign = Setting({
                type = "toggle",
                name = L.FREE_ASSIGN,
                desc = L.FREE_ASSIGN_DESC,
                order = 2,
                width = "full",
            }),
            answer = Setting({ type = "toggle", name = L.ANSWER, desc = L.ANSWER_DESC, order = 3, width = "full" }),
            barBox = BarOptions(),
            remindBox = RemindOptions(),
            windowBox = {
                type = "group",
                inline = true,
                name = L.WINDOW,
                order = 6,
                args = {
                    windowScale = Setting({
                        type = "range",
                        name = L.WINDOW_SCALE,
                        order = 1,
                        min = 0.5,
                        max = 2,
                        step = 0.05,
                    }),
                    minimap = {
                        type = "toggle",
                        name = L.MINIMAP,
                        order = 2,
                        ---@return boolean
                        get = function()
                            return not Addon.db.profile.minimap.hide
                        end,
                        ---@param _ table AceConfig's info
                        ---@param value boolean
                        set = function(_, value)
                            Addon.db.profile.minimap.hide = not value
                            Addon:ApplySettings()
                        end,
                    },
                },
            },
            -- Only in a copy straight from the repository (Core\Dev.lua).
            dev = Addon.DevOptions and Addon:DevOptions() or nil,
        },
    }
end

---The Profiles page: AceDBOptions' group with a copy of only its own entries.
---@return table
local function ProfileOptions()
    local shared = LibStub("AceDBOptions-3.0"):GetOptionsTable(Addon.db)
    -- GetOptionsTable always sets args.
    local sharedArgs = shared.args --[[@as table<string, AceConfig.OptionsTable>]]
    ---@type table<string, AceConfig.OptionsTable>
    local args = {}
    for _, key in ipairs(PROFILE_OPTIONS) do
        args[key] = sharedArgs[key]
    end
    return { type = "group", name = shared.name, desc = shared.desc, handler = shared.handler, order = 100, args = args }
end

---@return table
function Addon.GetOptionsTable()
    local about = LibStub("LibAboutPanel-2.0"):AboutOptionsTable(addonName)
    about.order = 101
    return {
        type = "group",
        name = addonName,
        childGroups = "tab",
        args = { general = GeneralOptions(), profiles = ProfileOptions(), about = about },
    }
end

function Addon:SetupOptions()
    LibStub("AceConfig-3.0"):RegisterOptionsTable(addonName, self.GetOptionsTable)
    local dialog = LibStub("AceConfigDialog-3.0")
    dialog:SetDefaultSize(addonName, WINDOW_WIDTH, WINDOW_HEIGHT)
    dialog:AddToBlizOptions(addonName, addonName, nil, "general")
    local pages = self.GetOptionsTable().args --[[@as table<string, { name: string }>]]
    dialog:AddToBlizOptions(addonName, pages.profiles.name, addonName, "profiles")
    dialog:AddToBlizOptions(addonName, pages.about.name, addonName, "about")
    for _, change in ipairs({ "OnProfileChanged", "OnProfileCopied", "OnProfileReset" }) do
        self.db.RegisterCallback(self, change, "ApplySettings")
    end
end

---Opens the options in their own window, which can be moved and resized, or closes it when open.
function Addon:OpenOptions()
    local dialog = LibStub("AceConfigDialog-3.0")
    if dialog.OpenFrames[addonName] then
        dialog:Close(addonName)
        return
    end
    dialog:Open(addonName)
    local frame = dialog.OpenFrames[addonName].frame --[[@as Frame]]
    frame:SetResizeBounds(MIN_WIDTH, MIN_HEIGHT)
    if not hookedFrames[frame] then
        hookedFrames[frame] = true
        frame:HookScript("OnHide", ResetBounds)
    end
end
