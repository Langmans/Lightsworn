local addonName, ns = ...

-- The options, in the game's own AddOns settings and in a window of their own (`options` of the
-- slash command): the general page, the bar, the reminders, what Auto-assign hands out, then Profiles and
-- About. Who is no paladin doesn't see what is only for one.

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

local AUTO = "auto" -- a dropdown's entry for what Auto-assign would put first itself

-- What the first page and that of the reminders have for the blessings alone.
local BLESSING_GENERAL = {
    "freeMode",
    "single",
    "answer",
    "tellChanges",
    "tellDelay",
    "autoWhisper",
    "whisperDelay",
}
local BLESSING_TOASTS = {
    "desc",
    "remindAura",
    "remindFury",
    "remindBless",
    "remindTanks",
    "remindDoubled",
    "remindSalvation",
    "remindChanges",
    "remindOwnPlans",
    "remindPaladins",
    "remindLast",
    "blessLow",
}
-- What the page of the reminders has about toasts alone; the key and the bar go by the rest too.
local TOASTS_ONLY = {
    "remindAura",
    "remindFury",
    "remindBless",
    "remindTanks",
    "remindDoubled",
    "remindSalvation",
    "remindChanges",
    "remindOwnPlans",
    "remindPaladins",
    "remindLast",
    "remindStop",
    "look",
    "test",
    "place",
    "lookOptions",
}

-- The options' own window: the size it opens at and the least it can be dragged to. AceGUI's
-- frames are shared between addons, so its own least size comes back when the window closes.
local WINDOW_WIDTH, WINDOW_HEIGHT = 640, 480
local MIN_WIDTH, MIN_HEIGHT = 460, 340
local TREE_WIDTH = 170 -- the list of modules, which can be dragged wider
local ACEGUI_MIN_WIDTH, ACEGUI_MIN_HEIGHT = 400, 200

-- The AceGUI frames the window has been on, each hooked once.
---@type table<Frame, true>
local hookedFrames = {}

---Ends what a module shows only while you set it up, or while the tour is there.
function Addon:EndPreviews()
    for _, module in ipairs(self.orderedModules) do
        if module.previewing and module.SetPreview then module:SetPreview(false) end
    end
end

---The options' window closed: gives its frame back AceGUI's own least size.
---@param frame Frame
local function OnWindowClosed(frame)
    frame:SetResizeBounds(ACEGUI_MIN_WIDTH, ACEGUI_MIN_HEIGHT)
    Addon:EndPreviews()
end

---Whether you are no paladin: hides what is only for one.
---@return boolean
local function NoPaladin()
    return not Addon.IsPaladin()
end

---Whether the blessings are off: hides what is only about them.
---@return boolean
local function NoBlessings()
    return not Addon:Blesses()
end

---Hides options, whatever else hides them, while the blessings are off.
---@param args table<string, table>
---@param keys string[]
local function WithBlessings(args, keys)
    for _, key in ipairs(keys) do
        local Hidden = args[key].hidden --[[@as (fun(): boolean)?]]
        ---@return boolean
        args[key].hidden = function()
            return NoBlessings() or Hidden ~= nil and Hidden()
        end
    end
end

---Whether no toast comes at all: greys out what is about toasts alone.
---@return boolean
local function NoToasts()
    return not Addon.db.profile.remindOn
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

---A Setting that is a dropdown of modes.
---@param modes string[] in their order
---@param prefix string of their texts: L.<prefix>_<MODE>
---@param option table an AceConfig option without type, values, get and set
---@return table
local function Choice(modes, prefix, option)
    option.type, option.values, option.sorting = "select", Addon.ModeTexts(modes, prefix), modes
    return Setting(option)
end

---A button that shows how things work. The options' own window makes room for it.
---@param name string
---@param order number
---@param method "StartTutorial"|"OpenGuide"
---@return table
local function HelpButton(name, order, method)
    return {
        type = "execute",
        name = name,
        order = order,
        func = function()
            LibStub("AceConfigDialog-3.0"):Close(addonName)
            Addon[method](Addon)
        end,
    }
end

---Puts the settings into effect, after a change or another profile.
function Addon:ApplySettings()
    if self:UpdateFree() then self:SendStatus() end
    self.AutoAssign.wishes = self.db.profile.wishes
    self:FillPart()
    self:PlaceWindow()
    self.bar.moverStale, self.ownBar.stale = true, true
    self:BarMoved()
    self:ApplyMinimapButton()
    -- Whether food is enough (Modules\GroupCheck) was settled when it was read.
    self:ReadAllBuffs()
    self:UpdateMatrix()
    self:Remind()
    self:FollowErrors()
end

local BLESS_MACRO = Addon.NewMacro({
    name = "Bless",
    ---@return number
    icon = function()
        return C_Spell.GetSpellTexture(20217) -- Blessing of Kings
    end,
    ---@return string
    Text = function()
        return Addon.ClickLines(Addon.Global("Bless"))
    end,
})

---The key of one of the buttons: the same one as in the game's Key Bindings.
---@param command string
---@param name string
---@param desc string
---@param order number
---@return table
function Addon.KeyOption(command, name, desc, order)
    return {
        type = "keybinding",
        name = name,
        desc = desc,
        order = order,
        width = "double",
        disabled = InCombatLockdown,
        ---@return string?
        get = function()
            return (GetBindingKey(command))
        end,
        ---Asks first when the key does something else.
        ---@param _ table AceConfig's info
        ---@param key string
        ---@return string|false
        confirm = function(_, key)
            local taken = key ~= "" and GetBindingAction(key) or ""
            if taken == "" or taken == command then return false end
            return L.KEY_TAKEN:format(GetBindingText(key), GetBindingName(taken))
        end,
        ---@param _ table AceConfig's info
        ---@param key string "" to have none
        set = function(_, key)
            -- It may have begun while the question was up.
            if InCombatLockdown() then return end
            for _, old in ipairs({ GetBindingKey(command) }) do
                SetBinding(old)
            end
            if key ~= "" then SetBinding(key, command) end
            SaveBindings(GetCurrentBindingSet())
        end,
    }
end

---A box of options with a title.
---@param name string
---@param order number
---@param args table<string, table>
---@return table
local function Box(name, order, args)
    return { type = "group", inline = true, name = name, order = order, args = args }
end

---Whether the bar has another look than the complete one: hides what is only for that.
---@return boolean
local function NotComplete()
    return Addon.db.profile.barLook ~= Addon.barLooks.complete
end

---Whether the bar has the slim look, which fades by a setting of its own.
---@return boolean
local function IsSlim()
    return Addon.db.profile.barLook == Addon.barLooks.slim
end

---The bar's page: when and where it shows, what it casts, and its look.
---@return table
local function BarOptions()
    local key = Addon.KeyOption(Addon.BLESS_COMMAND, L.BINDING_BLESS, L.KEY_DESC, 1.5)
    local cast = {
        furyMode = Choice(Addon.FURY_MODE_ORDER, "FURY_MODE", {
            name = L.FURY_MODE,
            desc = L.FURY_MODE_DESC,
            order = 9,
        }),
        glow = Setting({ type = "toggle", name = L.GLOW, desc = L.GLOW_DESC, order = 2, width = "double" }),
        ownErrors = Setting({
            type = "toggle",
            name = L.OWN_ERRORS,
            desc = L.OWN_ERRORS_DESC,
            order = 2.1,
            width = "double",
        }),
        key = key,
        keyMacro = Addon.MacroOption(BLESS_MACRO, key),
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
    local show = {
        bar = Choice(Addon.BAR_MODE_ORDER, "BAR_MODE", { name = L.BAR_MODE, order = 1 }),
        barMine = Setting({
            type = "toggle",
            name = L.BAR_MINE,
            desc = L.BAR_MINE_DESC,
            order = 2.4,
            width = "double",
            hidden = NotComplete,
        }),
        barLetter = Setting({
            type = "toggle",
            name = L.LETTER,
            desc = L.LETTER_DESC,
            order = 2.45,
            width = "double",
            hidden = NotComplete,
        }),
        barGrow = Choice(
            Addon.GROW_MODE_ORDER,
            "GROW_MODE",
            { name = L.BAR_GROW, desc = L.BAR_GROW_DESC, order = 1.1 }
        ),
        barGrowSide = Choice(
            Addon.GROW_SIDE_ORDER,
            "GROW_SIDE",
            { name = L.BAR_GROW_SIDE, desc = L.BAR_GROW_SIDE_DESC, order = 1.15 }
        ),
        barFade = Setting({
            type = "toggle",
            name = L.BAR_FADE,
            desc = L.BAR_FADE_DESC,
            order = 2.5,
            width = "double",
            hidden = IsSlim,
        }),
        -- The slim look's own, as that one fades from the start.
        slimFade = Setting({
            type = "toggle",
            name = L.BAR_FADE,
            desc = L.BAR_FADE_DESC,
            order = 2.5,
            width = "double",
            ---@return boolean
            hidden = function()
                return not IsSlim()
            end,
        }),
        -- With a mover it only hides the paperclip: the mover still moves the bar.
        barLocked = Setting({
            type = "toggle",
            ---@return string
            name = function()
                return Addon.BarHasMover() and L.BAR_CLIP_HIDDEN or L.BAR_LOCKED
            end,
            ---@return string
            desc = function()
                return Addon.BarHasMover() and L.BAR_CLIP_HIDDEN_DESC:format(Addon.BarMover()) or L.BAR_LOCKED_DESC
            end,
            order = 3,
        }),
        barMover = {
            type = "execute",
            name = L.BAR_MOVE,
            ---@return string
            desc = function()
                return L.BAR_MOVER:format(Addon.BarMover())
            end,
            order = 3.1,
            func = function()
                Addon.bar.mover:Toggle()
            end,
            ---@return boolean
            hidden = function()
                return not Addon.BarHasMover()
            end,
        },
    }
    local look = {
        barLook = Choice(Addon.BAR_LOOK_ORDER, "BAR_LOOK", {
            name = L.BAR_LOOK,
            desc = L.BAR_LOOK_DESC,
            order = 1,
        }),
        barStyle = Choice(Addon.BAR_STYLE_ORDER, "BAR_STYLE", {
            name = L.BAR_STYLE,
            desc = L.BAR_STYLE_DESC,
            order = 2.6,
            hidden = NotComplete,
        }),
        barAlpha = Setting({
            type = "range",
            name = L.BAR_ALPHA,
            desc = L.BAR_ALPHA_DESC,
            order = 2.7,
            min = 0.05,
            max = 1,
            step = 0.05,
            isPercent = true,
            hidden = NotComplete,
            ---@return boolean
            disabled = function()
                return Addon.db.profile.barStyle ~= Addon.barStyles.translucent
            end,
        }),
        barKeepRatio = Setting({
            type = "toggle",
            name = L.BAR_KEEP_RATIO,
            desc = L.BAR_KEEP_RATIO_DESC,
            order = 4,
            hidden = NotComplete,
        }),
        barSize = Setting({
            type = "range",
            ---@return string
            name = function()
                return Addon.db.profile.barKeepRatio and L.BAR_SIZE or L.BAR_WIDTH
            end,
            desc = L.BAR_SIZE_DESC,
            order = 5,
            hidden = NotComplete,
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
                return NotComplete() or Addon.db.profile.barKeepRatio --[[@as boolean]]
            end,
        }),
        barScale = Setting({ type = "range", name = L.BAR_SCALE, order = 7, min = 0.5, max = 2, step = 0.05 }),
    }
    ---@return boolean
    local function NotApart()
        return not Addon.ownBar.IsApart()
    end
    local own = {
        ownBar = Choice(Addon.OWN_BAR_ORDER, "OWN_BAR", { name = L.OWN_BAR, desc = L.OWN_BAR_DESC, order = 1 }),
        ownShow = Choice(Addon.BAR_MODE_ORDER, "BAR_MODE", { name = L.OWN_SHOW, order = 2, hidden = NotApart }),
        ownAura = Setting({ type = "toggle", name = L.OWN_AURA, order = 3 }),
        ownFury = Setting({ type = "toggle", name = L.FURY_MODE, order = 4 }),
        ownSeal = Setting({ type = "toggle", name = L.OWN_SEAL_NAME, desc = L.OWN_SEAL_DESC, order = 5 }),
        ownSymbols = Setting({
            type = "toggle",
            name = L.SYMBOLS_BOX,
            order = 6,
            ---@return boolean
            hidden = function()
                return NotApart() and Addon.db.profile.barLook == Addon.barLooks.pallypower
            end,
        }),
    }
    return {
        type = "group",
        name = L.BAR,
        order = 2,
        hidden = NoPaladin,
        args = {
            showBox = Box(L.BAR_SHOW_BOX, 1, show),
            castBox = Box(L.BAR_CAST_BOX, 2, cast),
            lookBox = Box(L.LOOK, 3, look),
            ownBox = Box(L.OWN_BOX, 4, own),
        },
    }
end

---The page of the toasts.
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
        desc = { type = "description", name = L.REMIND_DESC, order = 1, hidden = NoPaladin },
        remindOn = Setting({
            type = "toggle",
            name = L.REMIND_ON,
            desc = L.REMIND_ON_DESC,
            order = 1.5,
            width = "full",
        }),
        remindAura = Setting({ type = "toggle", name = L.REMIND_AURA, order = 2, hidden = NoPaladin }),
        remindFury = Setting({ type = "toggle", name = L.FURY_MODE, order = 3, hidden = NoPaladin }),
        remindBless = Setting({ type = "toggle", name = L.REMIND_BLESSINGS, order = 4, hidden = NoPaladin }),
        remindTanks = Setting({ type = "toggle", name = L.TANKS_FURY, desc = L.TANKS_FURY_DESC, order = 4.1 }),
        remindDoubled = Setting({
            type = "toggle",
            name = L.AURA_DOUBLED,
            desc = L.AURA_DOUBLED_DESC,
            order = 4.16,
            hidden = NoPaladin,
        }),
        remindChanges = Setting({
            type = "toggle",
            name = L.CHANGES_TOAST,
            desc = L.CHANGES_TOAST_DESC,
            order = 4.17,
            hidden = NoPaladin,
        }),
        remindOwnPlans = Setting({ type = "toggle", name = L.OWN_PLANS, desc = L.OWN_PLANS_DESC, order = 4.18 }),
        remindPaladins = Setting({
            type = "toggle",
            name = L.PALADINS_TOAST,
            desc = L.PALADINS_TOAST_DESC,
            order = 4.181,
        }),
        remindLast = Setting({ type = "toggle", name = L.LAST_TOAST, desc = L.LAST_TOAST_DESC, order = 4.182 }),
        remindStop = Setting({ type = "toggle", name = L.STOP_TOAST, desc = L.STOP_TOAST_DESC, order = 4.183 }),
        remindSalvation = Setting({
            type = "toggle",
            name = L.TANKS_SALVATION,
            desc = L.TANKS_SALVATION_DESC,
            order = 4.15,
            ---@return boolean
            hidden = function()
                return not Addon.blessings.salvation
            end,
        }),
        blessLow = Setting({
            type = "range",
            name = L.BLESS_LOW,
            desc = L.BLESS_LOW_DESC,
            order = 4.19,
            width = "double",
            min = 0,
            -- Well under the five minutes of a plain blessing: what was just cast must do.
            max = 120,
            step = 5,
            hidden = NoPaladin,
        }),
        pullMinutes = Setting({
            type = "range",
            name = L.PULL_MINUTES,
            desc = L.PULL_MINUTES_DESC,
            order = 4.2,
            width = "double",
            min = 0,
            -- Under the fifteen of Era's greater blessings: what was just cast must do.
            max = 14,
            step = 1,
        }),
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
    for _, key in ipairs(TOASTS_ONLY) do
        if args[key] then args[key].disabled = NoToasts end
    end
    return { type = "group", name = L.REMINDERS, order = 3, args = args }
end

---The profile's wishes; asked each time, for the profile can change.
---@return AddonWishes
local function Wishes()
    return Addon.db.profile.wishes --[[@as AddonWishes]]
end

---Whether the frames take ElvUI's look, or EllesmereUI's. They keep the one they were made with, so a change
---reloads the interface.
---@param key "elvui"|"ellesmere" the setting, the toasts' skins of that UI starting with it too
---@param global string the UI's global, there when it is loaded
---@param order number
---@return table
local function LookOption(key, global, order)
    local prefix = key:upper()
    local option = Setting({
        type = "toggle",
        name = L[prefix],
        desc = L[prefix .. "_DESC"],
        order = order,
        width = "full",
        confirm = true,
        confirmText = L.ELVUI_RELOAD,
        ---@return boolean
        hidden = function()
            local ui = _G[global] --[[@as table?]]
            return type(ui) ~= "table"
        end,
        ---@return boolean
        disabled = function()
            return key == "ellesmere" and Addon.db.profile.elvui == true and type(ElvUI) == "table"
        end,
    })
    ---@param _ table AceConfig's info
    ---@param value boolean
    option.set = function(_, value)
        Addon.db.profile[key] = value
        -- The toasts have a choice of their own, which is this UI's while nobody made one.
        local toast = Addon.toasts.Settings()
        if value then
            if toast.skin == "card" then toast.skin = nil end
        elseif (toast.skin or key):find("^" .. key) then
            toast.skin = "card"
        end
        ReloadUI()
    end
    return option
end

---@return table<string, boolean>
local function Quiet()
    return Addon.db.global.quiet
end

---Who wants no whispers; picking one ends that.
---@return table
local function QuietOption()
    return {
        type = "select",
        name = L.QUIET,
        desc = L.QUIET_DESC,
        order = 3.05,
        width = "double",
        ---@return boolean
        hidden = function()
            return next(Quiet()) == nil
        end,
        ---@return table<string, string>
        values = function()
            ---@type table<string, string>
            local values = {}
            for player in pairs(Quiet()) do
                values[player] = player
            end
            return values
        end,
        get = function() end,
        ---@param _ table AceConfig's info
        ---@param player string
        set = function(_, player)
            Addon.SetQuiet(player, false)
        end,
    }
end

---@return table
local function GeneralOptions()
    return {
        type = "group",
        name = L.GENERAL,
        order = 1,
        args = {
            desc = { type = "description", name = L.GENERAL_DESC, order = 1 },
            freeMode = Choice(Addon.FREE_MODE_ORDER, "FREE_MODE", {
                name = L.FREE_ASSIGN,
                desc = L.FREE_ASSIGN_DESC,
                order = 2,
                hidden = NoPaladin,
            }),
            single = {
                type = "toggle",
                name = L.SINGLE,
                desc = L.SINGLE_DESC,
                order = 2.5,
                width = "full",
                ---@return boolean
                get = function()
                    return Wishes().single == true
                end,
                ---@param _ table AceConfig's info
                ---@param value boolean
                set = function(_, value)
                    Wishes().single = value
                    Addon:ApplySettings()
                end,
            },
            answer = Setting({
                type = "toggle",
                name = L.ANSWER,
                desc = L.ANSWER_DESC,
                order = 3,
                width = "full",
                hidden = NoPaladin,
            }),
            quiet = QuietOption(),
            tellChanges = Choice(Addon.TELL_MODE_ORDER, "TELL_MODE", {
                name = L.TELL_CHANGES,
                desc = L.TELL_CHANGES_DESC,
                order = 3.1,
            }),
            tellDelay = Setting({
                type = "range",
                name = L.TELL_DELAY,
                desc = L.TELL_DELAY_DESC,
                order = 3.15,
                min = 1,
                max = 30,
                step = 1,
                ---@return boolean
                disabled = function()
                    return Addon.db.profile.tellChanges == Addon.tellModes.never
                end,
            }),
            -- Wide enough to leave no room for a third beside its wait.
            autoWhisper = Setting({
                type = "toggle",
                name = L.AUTO_WHISPER,
                desc = L.AUTO_WHISPER_DESC,
                order = 3.16,
                width = 1.5,
            }),
            whisperDelay = Setting({
                type = "range",
                name = L.WHISPER_DELAY,
                desc = L.TELL_DELAY_DESC,
                order = 3.17,
                min = 5,
                max = 60,
                step = 5,
                ---@return boolean
                disabled = function()
                    return not Addon.db.profile.autoWhisper
                end,
            }),
            elvui = LookOption("elvui", "ElvUI", 3.5),
            ellesmere = LookOption("ellesmere", "EllesmereUI", 3.51),
            macrosGeneral = Setting(LibStub("LibMacroManage-1.0"):GeneralOption(5.9)),
            windowBox = Box(L.WINDOW, 6, {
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
            }),
            helpBox = Box(L.HELP, 7, {
                tour = HelpButton(L.TOUR_YES, 1, "StartTutorial"),
                guide = HelpButton(L.TOUR_NO, 2, "OpenGuide"),
            }),
            -- Only in a copy straight from the repository (Core\Dev.lua).
            dev = Addon.DevOptions and Addon:DevOptions() or nil,
        },
    }
end

---A dropdown of which of `keys` comes first, AUTO for none in particular.
---@param keys string[]
---@param Name fun(key: string): string
---@param usual string what comes first otherwise
---@param Get fun(): string?
---@param Set fun(key: string?)
---@return table option without its name and order
local function FirstChoice(keys, Name, usual, Get, Set)
    ---@type table<string, string>
    local values = { [AUTO] = L.FIRST_AUTO:format(Name(usual)) }
    local sorting = { AUTO }
    for _, key in ipairs(keys) do
        values[key] = Name(key)
        sorting[#sorting + 1] = key
    end
    return {
        type = "select",
        width = 0.9, -- three fit in a row
        values = values,
        sorting = sorting,
        ---@return string
        get = function()
            return Get() or AUTO
        end,
        ---@param _ table AceConfig's info
        ---@param key string
        set = function(_, key)
            Set(key ~= AUTO and key or nil)
            Addon:ApplySettings()
        end,
    }
end

---What a class gets first without a wish.
---@param class string
---@return string
local function Usual(class)
    local keys = Addon.PRIORITIES[class]
    local usual = keys[1]
    for index = #keys, 1, -1 do
        if not Addon.AutoAssign.IsNever(class, keys[index]) then usual = keys[index] end
    end
    return usual
end

---The choice for a class. It takes the place of one made in the window, as does the aura's.
---@param class string
---@param order number
---@return table
local function ClassChoice(class, order)
    local option = FirstChoice(Addon.BLESSING_ORDER, Addon.BlessingName, Usual(class), function()
        return Wishes().first[class]
    end, function(key)
        Wishes().first[class] = key
        Addon.db.char.picks.assign[class] = nil
    end)
    option.name, option.order = Addon.ClassName(class), order
    return option
end

---What a class never gets, as a dropdown to tick in.
---@param class string
---@param order number
---@param blessings table<string, string> key -> name
---@return table
local function SkipChoice(class, order, blessings)
    return {
        type = "multiselect",
        dialogControl = "Dropdown",
        name = Addon.ClassName(class),
        order = order,
        width = 0.9, -- as the first blessings above it
        values = blessings,
        ---@param _ table AceConfig's info
        ---@param key string
        ---@return boolean
        get = function(_, key)
            local skipped = Wishes().skip[class]
            return skipped ~= nil and skipped[key] or false
        end,
        ---@param _ table AceConfig's info
        ---@param key string
        ---@param value boolean
        set = function(_, key, value)
            local skip = Wishes().skip
            local skipped = skip[class] or {}
            skipped[key] = value or nil
            skip[class] = next(skipped) and skipped or nil
            Addon:ApplySettings()
        end,
    }
end

---Who always gets what, whether they are here or not; picking one ends that.
---@return table
local function WishedOption()
    return {
        type = "select",
        name = L.WISHED,
        desc = L.WISHED_DESC,
        order = 5,
        width = "double",
        ---@return boolean
        hidden = function()
            return next(Wishes().players) == nil
        end,
        ---@return table<string, string>
        values = function()
            ---@type table<string, string>
            local values = {}
            for player, key in pairs(Wishes().players) do
                values[player] = ("%s: %s"):format(player, Addon.BlessingName(key))
            end
            return values
        end,
        get = function() end,
        ---@param _ table AceConfig's info
        ---@param player string
        set = function(_, player)
            Addon:SetWish(player, nil)
        end,
    }
end

---The page that bends what Auto-assign hands out.
---@return table
local function AutoOptions()
    ---@type table<string, table>
    local classes = { desc = { type = "description", name = L.FIRST_DESC, order = 0 } }
    for order, class in ipairs(Addon.CLASS_ORDER) do
        classes[class] = ClassChoice(class, order)
    end
    local aura = FirstChoice(Addon.AURA_ORDER, Addon.AuraName, Addon.AURA_PRIORITY[1], function()
        return Wishes().aura
    end, function(key)
        Wishes().aura = key
        Addon.db.char.picks.aura = nil
    end)
    aura.name, aura.desc, aura.order, aura.width = L.FIRST_AURA, L.FIRST_AURA_DESC, 3, "double"
    local seal = FirstChoice(Addon.SEAL_ORDER, Addon.SealName, Addon.SEAL_ORDER[1], function()
        return Wishes().seal
    end, function(key)
        Wishes().seal = key
    end)
    seal.name, seal.order, seal.width = L.FIRST_SEAL, 3.2, "double"
    ---@return boolean
    seal.disabled = function()
        return not Addon.db.profile.seals
    end
    ---@type table<string, string>
    local blessings = {}
    for _, key in ipairs(Addon.BLESSING_ORDER) do
        blessings[key] = Addon.BlessingName(key)
    end
    ---@type table<string, table>
    local skips = { desc = { type = "description", name = L.SKIP_DESC, order = 0 } }
    for order, class in ipairs(Addon.CLASS_ORDER) do
        skips[class] = SkipChoice(class, order, blessings)
    end
    return {
        type = "group",
        name = L.AUTO,
        order = 4,
        args = {
            soloAssign = Setting({
                type = "toggle",
                name = L.SOLO_ASSIGN,
                desc = L.SOLO_ASSIGN_DESC,
                order = 1,
                width = "full",
            }),
            firstBox = Box(L.FIRST, 2, classes),
            skipBox = Box(L.SKIP, 6, skips),
            aura = aura,
            seals = Setting({
                type = "toggle",
                name = L.SEALS,
                desc = L.SEALS_DESC,
                order = 3.1,
                width = "full",
            }),
            seal = seal,
            wished = WishedOption(),
            never = {
                type = "multiselect",
                name = L.NEVER,
                desc = L.NEVER_DESC,
                order = 4,
                values = blessings,
                ---@param _ table AceConfig's info
                ---@param key string
                ---@return boolean
                get = function(_, key)
                    return Wishes().never[key] or false
                end,
                ---@param _ table AceConfig's info
                ---@param key string
                ---@param value boolean
                set = function(_, key, value)
                    Wishes().never[key] = value or nil
                    Addon:ApplySettings()
                end,
            },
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

---A module's page: what it is, its switch, and its own options while it is on.
---@param module AddonModule
---@param order number
---@return table
local function ModulePage(module, order)
    local name, page = module:GetName(), module:GetOptions()
    ---@return boolean
    local function Off()
        return not Addon:IsModuleOn(name)
    end
    local args = page.args --[[@as table<string, table>]]
    for _, option in pairs(args) do
        local Hidden = option.hidden --[[@as (fun(): boolean)?]]
        ---@return boolean
        option.hidden = function()
            return Off() or Hidden ~= nil and Hidden()
        end
    end
    ---Whether it waits for the blessings, whose bar and key it casts with.
    ---@return boolean
    local function Waits()
        return module.needsBlessings == true and NoBlessings()
    end
    args.about = {
        type = "description",
        order = 0,
        ---@return string
        name = function()
            if not Waits() then return module.description end
            return module.description .. "\n\n|cffff8040" .. L.NEEDS_BLESSINGS:format(L.BLESSINGS) .. "|r"
        end,
    }
    args.enabled = {
        type = "toggle",
        name = L.MODULE_ON,
        order = 0.5,
        width = "full",
        -- In a fight the game lets nothing be set up.
        disabled = InCombatLockdown,
        ---@return boolean
        get = function()
            return not Off()
        end,
        ---@param _ table AceConfig's info
        ---@param on boolean
        set = function(_, on)
            Addon:SetModuleOn(name, on)
        end,
    }
    args.reset = {
        type = "execute",
        name = L.MODULE_RESET,
        desc = L.MODULE_RESET_DESC,
        order = 1000,
        confirm = true,
        confirmText = L.MODULE_RESET_ASK:format(module.title),
        disabled = InCombatLockdown,
        ---@return boolean
        hidden = function()
            return Off() or next(module.defaults.profile) == nil
        end,
        func = function()
            Addon:ResetModule(module)
        end,
    }
    page.type, page.desc, page.order = "group", module.description, order
    ---@return string
    page.name = function()
        return (Off() or Waits()) and ("|cff808080%s|r"):format(module.title) or module.title
    end
    return page
end

---The Modules page: a list at the left, a page for each.
---@return table
local function ModuleOptions()
    ---@type table<string, table>
    local pages = {}
    for order, module in ipairs(Addon.orderedModules) do
        if Addon.IsModuleUsable(module) then pages[module:GetName()] = ModulePage(module, order) end
    end
    return { type = "group", name = L.MODULES, order = 10, childGroups = "tree", args = pages }
end

---@return table
function Addon.GetOptionsTable()
    local about = LibStub("LibAboutPanel-2.0"):AboutOptionsTable(addonName)
    about.order = 101
    local pages = {
        general = GeneralOptions(),
        bar = BarOptions(),
        remind = RemindOptions(),
        auto = AutoOptions(),
        modules = ModuleOptions(),
        profiles = ProfileOptions(),
        about = about,
    }
    WithBlessings(pages, { "bar", "auto" })
    WithBlessings(pages.general.args, BLESSING_GENERAL)
    WithBlessings(pages.remind.args, BLESSING_TOASTS)
    return { type = "group", name = addonName, childGroups = "tab", args = pages }
end

function Addon:SetupOptions()
    self.AutoAssign.wishes = self.db.profile.wishes
    LibStub("AceConfig-3.0"):RegisterOptionsTable(addonName, self.GetOptionsTable)
    local dialog = LibStub("AceConfigDialog-3.0")
    dialog:SetDefaultSize(addonName, WINDOW_WIDTH, WINDOW_HEIGHT)
    -- GetStatusTable is not among AceConfigDialog's published functions.
    local status = (dialog --[[@as table]]):GetStatusTable(addonName, { "modules" }) --[[@as table]]
    status.groups = { treewidth = TREE_WIDTH }
    dialog:AddToBlizOptions(addonName, addonName, nil, "general")
    local pages = self.GetOptionsTable().args --[[@as table<string, { name: string }>]]
    for _, page in ipairs({ "bar", "remind", "auto", "modules", "profiles", "about" }) do
        if page ~= "bar" or self.IsPaladin() then
            dialog:AddToBlizOptions(addonName, pages[page].name, addonName, page)
        end
    end
    if SettingsPanel then SettingsPanel:HookScript("OnHide", function()
        Addon:EndPreviews()
    end) end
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
        frame:HookScript("OnHide", OnWindowClosed)
    end
end
