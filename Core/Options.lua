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

---Whether you are no paladin: hides what is only for one.
---@return boolean
local function NoPaladin()
    return not Addon.IsPaladin()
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
    ---@type table<string, string>
    local values = {}
    for _, mode in ipairs(modes) do
        values[mode] = L[prefix .. "_" .. mode:upper()]
    end
    option.type, option.values, option.sorting = "select", values, modes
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
    self:BarMoved()
    self:ApplyMinimapButton()
    -- Whether food is enough was settled when it was read.
    for _, member in ipairs(self.members) do
        self:BuffsChanged(member)
    end
    self:UpdateMatrix()
    self:Remind()
    self:FollowErrors()
end

---The key that casts what is needed most: the same one as in the game's Key Bindings.
---@return table
local function KeyOption()
    local command = Addon.BLESS_COMMAND
    return {
        type = "keybinding",
        name = L.BINDING_BLESS,
        desc = L.KEY_DESC,
        order = 1.5,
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

---Whether only the key casts what is needed most.
---@return boolean
local function BorrowsNothing()
    return Addon.db.profile.borrow == Addon.borrowModes.never
end

---Whether the hint is off, and its colour does not matter.
---@return boolean
local function HintOff()
    return not Addon.db.profile.barHint
end

---A box of options with a title.
---@param name string
---@param order number
---@param args table<string, table>
---@return table
local function Box(name, order, args)
    return { type = "group", inline = true, name = name, order = order, args = args }
end

---The bar's page: when and where it shows, what it casts, and its look.
---@return table
local function BarOptions()
    local cast = {
        social = Choice(Addon.SOCIAL_MODE_ORDER, "SOCIAL_MODE", {
            name = L.SOCIAL_MODE,
            desc = L.SOCIAL_MODE_DESC,
            order = 10,
            width = "double",
        }),
        crowd = Setting({
            type = "range",
            name = L.CROWD,
            desc = L.CROWD_DESC,
            order = 10.1,
            min = 0,
            max = 40,
            step = 1,
            ---@return boolean
            disabled = function()
                return Addon.db.profile.social ~= Addon.socialModes.nearby
            end,
        }),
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
        key = KeyOption(),
        borrow = Choice(Addon.BORROW_MODE_ORDER, "BORROW_MODE", {
            name = L.BORROW_MODE,
            desc = L.BORROW_MODE_DESC,
            order = 1.6,
            width = "double",
        }),
        borrowInTown = Setting({
            type = "toggle",
            name = L.BORROW_IN_TOWN,
            desc = L.BORROW_IN_TOWN_DESC,
            order = 1.7,
            width = "double",
            disabled = BorrowsNothing,
        }),
        borrowSocial = Setting({
            type = "toggle",
            name = L.BORROW_SOCIAL,
            desc = L.BORROW_SOCIAL_DESC,
            order = 1.8,
            width = "double",
            disabled = BorrowsNothing,
        }),
        barHint = Setting({ type = "toggle", name = L.HINT, desc = L.HINT_DESC, order = 1.85 }),
        hintPlace = {
            type = "execute",
            name = L.HINT_MOVE,
            desc = L.HINT_MOVE_DESC,
            order = 1.86,
            func = Addon.ShowHintToMove,
        },
        hintClass = Setting({
            type = "toggle",
            name = L.HINT_CLASS,
            desc = L.HINT_CLASS_DESC,
            order = 1.87,
            disabled = HintOff,
        }),
        hintOwnClass = Setting({
            type = "toggle",
            name = L.HINT_OWN_CLASS,
            desc = L.HINT_OWN_CLASS_DESC,
            order = 1.88,
            ---@return boolean
            disabled = function()
                return HintOff() or not Addon.db.profile.hintClass
            end,
        }),
        hintColor = {
            type = "color",
            name = L.HINT_COLOR,
            desc = L.HINT_COLOR_DESC,
            order = 1.89,
            disabled = HintOff,
            ---@return number, number, number
            get = function()
                local color = Addon.db.profile.hintColor --[[@as AddonColor]]
                return color.r, color.g, color.b
            end,
            ---@param _ table
            ---@param r number
            ---@param g number
            ---@param b number
            set = function(_, r, g, b)
                Addon.db.profile.hintColor = { r = r, g = g, b = b }
                Addon:QueueRefresh()
            end,
        },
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
        barMine = Setting({ type = "toggle", name = L.BAR_MINE, desc = L.BAR_MINE_DESC, order = 2.4, width = "double" }),
        barSupplies = Setting({
            type = "toggle",
            name = L.BAR_SUPPLIES,
            desc = L.BAR_SUPPLIES_DESC,
            order = 2.45,
            width = "double",
            ---@return boolean
            disabled = function()
                return Addon.db.profile.supplies == Addon.supplyModes.never
            end,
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
        barFade = Setting({ type = "toggle", name = L.BAR_FADE, desc = L.BAR_FADE_DESC, order = 2.5, width = "double" }),
        -- With ElvUI's mover it only hides the paperclip: the mover still moves the bar.
        barLocked = Setting({
            type = "toggle",
            ---@return string
            name = function()
                return Addon.BarHasMover() and L.BAR_CLIP_HIDDEN or L.BAR_LOCKED
            end,
            ---@return string
            desc = function()
                return Addon.BarHasMover() and L.BAR_CLIP_HIDDEN_DESC or L.BAR_LOCKED_DESC
            end,
            order = 3,
        }),
        barMover = {
            type = "execute",
            name = L.BAR_MOVE,
            desc = L.BAR_MOVER,
            order = 3.1,
            func = function()
                -- Shown only with ElvUI's mover, which brings it.
                assert(Addon.bar.ToggleMover)()
            end,
            ---@return boolean
            hidden = function()
                return not Addon.BarHasMover()
            end,
        },
    }
    local look = {
        barStyle = Choice(Addon.BAR_STYLE_ORDER, "BAR_STYLE", {
            name = L.BAR_STYLE,
            desc = L.BAR_STYLE_DESC,
            order = 2.6,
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
        },
    }
end

---@return table
local function SymbolOptions()
    local args = {
        remindSymbols = Setting({
            type = "toggle",
            name = L.REMIND_SYMBOLS,
            desc = L.REMIND_SYMBOLS_DESC,
            order = 1,
        }),
        symbolsLow = Setting({ type = "range", name = L.SYMBOLS_LOW, order = 2, min = 1, max = 100, step = 1 }),
        buySymbols = Setting({
            type = "toggle",
            name = L.BUY_SYMBOLS,
            desc = L.BUY_SYMBOLS_DESC,
            order = 3,
        }),
        symbolsTo = Setting({ type = "range", name = L.SYMBOLS_TO, order = 4, min = 1, max = 200, step = 1 }),
    }
    local box = Box(L.SYMBOLS_BOX, 30, args)
    box.hidden = NoPaladin
    return box
end

---The page of the toasts, with that of the Symbols of Kings.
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
        symbolsBox = SymbolOptions(),
    }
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
                name = L.TELL_DELAY,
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
            others = Setting({ type = "toggle", name = L.OTHERS, desc = L.OTHERS_DESC, order = 3.2, width = "full" }),
            bossMods = Setting({
                type = "toggle",
                name = L.BOSS_MODS,
                desc = L.BOSS_MODS_DESC,
                order = 3.25,
                width = "full",
            }),
            -- Wide enough to leave no room for a third beside its limit.
            repairs = Setting({
                type = "toggle",
                name = L.REPAIRS,
                desc = L.REPAIRS_DESC,
                order = 3.26,
                width = 1.5,
            }),
            repairBelow = Setting({
                type = "range",
                name = L.REPAIR_BELOW,
                desc = L.REPAIR_BELOW_DESC,
                order = 3.27,
                min = 5,
                max = 95,
                step = 5,
                ---@return boolean
                disabled = function()
                    return not Addon.db.profile.repairs
                end,
            }),
            supplies = Choice(Addon.SUPPLY_MODE_ORDER, "SUPPLY_MODE", {
                name = L.SUPPLIES,
                desc = L.SUPPLIES_DESC,
                order = 3.3,
            }),
            foodBehind = Setting({
                type = "range",
                name = L.FOOD_BEHIND,
                ---@return string
                desc = function()
                    local level = UnitLevel("player")
                    return L.FOOD_BEHIND_DESC:format(level, math.max(1, level - Addon.db.profile.foodBehind))
                end,
                order = 3.4,
                min = 5,
                max = 60,
                step = 5,
                ---@return boolean
                disabled = function()
                    return Addon.db.profile.supplies == Addon.supplyModes.never
                end,
            }),
            elvui = LookOption("elvui", "ElvUI", 3.5),
            ellesmere = LookOption("ellesmere", "EllesmereUI", 3.51),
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
        if not Wishes().never[keys[index]] then usual = keys[index] end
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
    ---@type table<string, string>
    local blessings = {}
    for _, key in ipairs(Addon.BLESSING_ORDER) do
        blessings[key] = Addon.BlessingName(key)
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
            aura = aura,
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

---The modules this character can use, in the order of Modules.xml.
---@return AddonModule[]
local function UsableModules()
    ---@type AddonModule[]
    local list = {}
    for _, module in ipairs(Addon.orderedModules) do
        if Addon.IsModuleUsable(module) then list[#list + 1] = module end
    end
    return list
end

---A module's switch. Not in combat, when the game lets nothing be set up.
---@param module AddonModule
---@param order number
---@return table
local function ModuleSwitch(module, order)
    local name = module:GetName()
    return {
        type = "toggle",
        name = module.title,
        desc = module.description,
        order = order,
        disabled = InCombatLockdown,
        ---@return boolean
        get = function()
            return Addon:IsModuleOn(name)
        end,
        ---@param _ table AceConfig's info
        ---@param on boolean
        set = function(_, on)
            Addon:SetModuleOn(name, on)
        end,
    }
end

---Adds the modules: a switch each on the general page, and a page of their own, grey while they are off.
---@param args table<string, table> the pages
local function AddModules(args)
    ---@type table<string, table>
    local switches = {}
    for order, module in ipairs(UsableModules()) do
        local name = module:GetName()
        switches[name] = ModuleSwitch(module, order)
        local page = module:GetOptions()
        page.type, page.name, page.desc, page.order = "group", module.title, module.description, 10 + order
        page.disabled = function()
            return not Addon:IsModuleOn(name)
        end
        args[name] = page
    end
    if next(switches) then args.general.args.modulesBox = Box(L.MODULES, 5, switches) end
end

---@return table
function Addon.GetOptionsTable()
    local about = LibStub("LibAboutPanel-2.0"):AboutOptionsTable(addonName)
    about.order = 101
    local args = {
        general = GeneralOptions(),
        bar = BarOptions(),
        remind = RemindOptions(),
        auto = AutoOptions(),
        profiles = ProfileOptions(),
        about = about,
    }
    AddModules(args)
    return { type = "group", name = addonName, childGroups = "tab", args = args }
end

function Addon:SetupOptions()
    self.AutoAssign.wishes = self.db.profile.wishes
    LibStub("AceConfig-3.0"):RegisterOptionsTable(addonName, self.GetOptionsTable)
    local dialog = LibStub("AceConfigDialog-3.0")
    dialog:SetDefaultSize(addonName, WINDOW_WIDTH, WINDOW_HEIGHT)
    dialog:AddToBlizOptions(addonName, addonName, nil, "general")
    local pages = self.GetOptionsTable().args --[[@as table<string, { name: string }>]]
    local order = { "bar", "remind", "auto" }
    for _, module in ipairs(UsableModules()) do
        order[#order + 1] = module:GetName()
    end
    order[#order + 1], order[#order + 2] = "profiles", "about"
    for _, page in ipairs(order) do
        if page ~= "bar" or self.IsPaladin() then
            dialog:AddToBlizOptions(addonName, pages[page].name, addonName, page)
        end
    end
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
