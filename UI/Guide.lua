local _, ns = ...

-- The guide: pages that say how everything works, for who wants no tour. LibShowMe draws the window;
-- the pages are put together when they open, so they fit this client, your key and your settings.

---@type Addon
local Addon = ns
local L = Addon.L

local ICONS = Addon.ICONS

---@param heading string
---@return LibShowMeLine
local function Heading(heading)
    return { heading = heading }
end

---@param text string
---@param icon string|number|nil
---@return LibShowMeLine
local function Line(text, icon)
    return { text = text, icon = icon }
end

---A class's row in the table: what the first and the second paladin give it, and all the others.
---@param class string
---@return LibShowMeLine
local function ClassRow(class)
    local cells = { Addon.ClassTag(class) }
    for _, key in ipairs(Addon.PRIORITIES[class]) do
        local def = Addon.blessingDefs[key]
        if def and not def.optional then
            local text = Addon.WithIcon(Addon.GiftIcon(def), Addon.BlessingName(key))
            if #cells < 4 then
                cells[#cells + 1] = text
            else
                cells[4] = cells[4] .. "  " .. text
            end
        end
    end
    return { cells = cells }
end

---@param key string
---@return string|number|nil
local function BlessingIcon(key)
    return Addon.GiftIcon(Addon.blessingDefs[key])
end

---Your key and what it does, or where to set one.
---@return LibShowMeLine
local function KeyLine()
    local key = Addon.BlessKey()
    return Line(key and L.GUIDE_KEY:format(key) or L.GUIDE_NO_KEY:format(L.BAR, L.BINDING_BLESS), ICONS.key)
end

---@return LibShowMeLine[]
local function StartLines()
    return {
        Heading(L.GUIDE_START_GROUP),
        Line(L.GUIDE_START_JOIN, ICONS.group),
        Line(L.GUIDE_START_ALONE, BlessingIcon("kings")),
        Line(L.GUIDE_START_MORE:format(Addon.NAME:lower(), L.AUTO), ICONS.window),
        Line(L.GUIDE_START_CAST, BlessingIcon("might")),
        KeyLine(),
        Heading(L.GUIDE_COLORS),
        Line(L.GUIDE_GREEN),
        Line(L.GUIDE_YELLOW),
        Line(L.GUIDE_RED),
        Line(L.GUIDE_GREY),
    }
end

---@return LibShowMeLine[]
local function ClassLines()
    local lines = {
        Line(L.GUIDE_CLASSES_INTRO:format(L.AUTO)),
        { cells = { "", L.GUIDE_FIRST, L.GUIDE_SECOND, L.GUIDE_OTHER } },
    }
    for _, class in ipairs(Addon.CLASS_ORDER) do
        lines[#lines + 1] = ClassRow(class)
    end
    lines[#lines + 1] = Line(Addon.isEra and L.GUIDE_NO_SALVATION or L.GUIDE_MELEE)
    lines[#lines + 1] = Line(L.GUIDE_CLASSES_CHANGE:format(L.AUTO))
    lines[#lines + 1] = Line(L.GUIDE_CLASSES_NEVER:format(L.AUTO, L.SKIP))
    return lines
end

---@return LibShowMeLine[]
local function WindowLines()
    local lines = {
        Heading(L.GUIDE_GIVING),
        Line(L.GUIDE_CLICK),
        Line(L.GUIDE_DRAG),
        Line(L.GUIDE_WHEEL),
        Line(L.GUIDE_RIGHT),
        Heading(L.GUIDE_PLAYERS),
        Line(L.GUIDE_FOLD),
        Line(L.GUIDE_SINGLE),
        Line(L.GUIDE_WISH),
    }
    if Addon.isEra then lines[#lines + 1] = Line(L.GUIDE_SINGLE_ERA:format(L.SINGLE)) end
    lines[#lines + 1] = Heading(L.SETUPS)
    lines[#lines + 1] = Line(L.GUIDE_SETUPS:format(L.SETUPS))
    lines[#lines + 1] = Line(L.GUIDE_LAST:format(L.SETUP_LAST))
    lines[#lines + 1] = Line(L.GUIDE_UNDO:format(L.AUTO, L.CLEAR))
    lines[#lines + 1] = Line(L.GUIDE_SHARE:format(L.SETUP_COPY, L.SETUP_PASTE))
    return lines
end

---@return LibShowMeLine[]
local function BarLines()
    local slim = Addon.db.profile.barLook == Addon.barLooks.slim
    return {
        Heading(L.GUIDE_CASTING),
        Line(L.GUIDE_BAR_LEFT, BlessingIcon("might")),
        Line(
            slim and L.GUIDE_BAR_SKIP:format(Addon.BarCasts.SKIP_MINUTES) or L.GUIDE_BAR_RIGHT,
            BlessingIcon("wisdom")
        ),
        Line(L.GUIDE_BAR_GLOW),
        Line(L.GUIDE_BAR_DARK),
        KeyLine(),
        Heading(L.GUIDE_TOP_ROW),
        Line(L.GUIDE_TOP_AURA, Addon.GiftIcon(Addon.auraDefs.devotion)),
        Line(L.GUIDE_TOP_FURY, C_Spell.GetSpellTexture(Addon.RIGHTEOUS_FURY)),
        Line(L.GUIDE_TOP_SYMBOLS, C_Item.GetItemIconByID(Addon.SYMBOL_OF_KINGS)),
        Line(L.GUIDE_TOP_STRANGER, BlessingIcon("kings")),
        Heading(L.GUIDE_PLACE),
        Line(L.GUIDE_BAR_MOVE),
        Line(L.GUIDE_BAR_COMBAT),
        Line(L.GUIDE_BROKER),
    }
end

---@return LibShowMeLine[]
local function AuraLines()
    local lines = { Line(L.GUIDE_AURAS_INTRO) }
    for _, key in ipairs(Addon.AURA_ORDER) do
        lines[#lines + 1] = Line(
            ("|cffffd200%s|r: %s"):format(Addon.AuraName(key), L["GUIDE_AURA_" .. key:upper()]),
            Addon.GiftIcon(Addon.auraDefs[key])
        )
    end
    lines[#lines + 1] = Line(Addon.isEra and L.GUIDE_AURA_PARTY or L.GUIDE_AURA_RAID)
    return lines
end

---@return LibShowMeLine[]
local function GroupLines()
    return {
        Heading(L.GUIDE_WHO),
        Line(L.GUIDE_WHO_LEADER),
        Line(L.GUIDE_WHO_FREE:format(L.FREE_ASSIGN)),
        Line(L.GUIDE_WHO_FINDER),
        Heading(L.GUIDE_OTHERS),
        Line(L.GUIDE_OTHER_ADDONS),
        Line(L.GUIDE_OTHER_NONE:format(L.WHISPER), ICONS.chat),
        Line(L.GUIDE_OTHER_ASK, ICONS.chat),
        Line(L.GUIDE_OTHER_CHAT:format(L.TO_CHAT), ICONS.chat),
        Line(L.GUIDE_LETTER:format(L.LETTER, L.TO_CHAT), ICONS.letter),
        Line(L.GUIDE_STOP, ICONS.letter),
    }
end

---What else the addon does: each module there is for you.
---@return LibShowMeLine[]
local function ModuleLines()
    local lines = { Line(L.GUIDE_MODULES:format(L.MODULES)) }
    for _, module in ipairs(Addon.orderedModules) do
        if Addon.IsModuleUsable(module) then
            lines[#lines + 1] = Heading(module.title)
            lines[#lines + 1] = Line(module.description)
        end
    end
    return lines
end

---@return LibShowMeLine[]
local function CommandLines()
    ---@type LibShowMeLine[]
    local lines = {}
    for _, command in ipairs(Addon:CommandHelp()) do
        lines[#lines + 1] = Line(command)
    end
    -- One line casts when the game does so on press, the other on release.
    local click = ("|cffffd200/click %s LeftButton %%d|r"):format(Addon.Global("Bless"))
    lines[#lines + 1] = Heading(L.GUIDE_MACRO)
    lines[#lines + 1] = Line(L.GUIDE_MACRO_WHAT)
    lines[#lines + 1] = Line(click:format(1) .. "\n" .. click:format(0))
    lines[#lines + 1] = Line(L.GUIDE_MACRO_LINES)
    lines[#lines + 1] = Line(L.GUIDE_MACRO_MADE)
    return lines
end

function Addon:SetupGuide()
    self.guide = LibStub("LibShowMe-1.0"):NewGuide({
        title = self.NAME,
        plain = self.Skin.plain,
        pages = {
            { key = "start", title = L.GUIDE_START, icon = BlessingIcon("kings"), Lines = StartLines },
            { key = "classes", title = L.GUIDE_CLASSES, icon = BlessingIcon("might"), Lines = ClassLines },
            { key = "window", title = L.WINDOW, icon = ICONS.window, Lines = WindowLines },
            { key = "bar", title = L.BAR, icon = BlessingIcon("wisdom"), Lines = BarLines },
            {
                key = "auras",
                title = L.GUIDE_AURAS,
                icon = self.GiftIcon(self.auraDefs.devotion),
                Lines = AuraLines,
            },
            { key = "group", title = L.GUIDE_GROUP, icon = ICONS.group, Lines = GroupLines },
            {
                key = "modules",
                title = L.MODULES,
                icon = self.GiftIcon(self.auraDefs.retribution),
                Lines = ModuleLines,
            },
            { key = "commands", title = L.GUIDE_COMMANDS, icon = ICONS.chat, Lines = CommandLines },
        },
    }) --[[@as LibShowMeGuide]]
end

function Addon:OpenGuide()
    self.guide:Open()
end
