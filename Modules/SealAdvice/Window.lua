local _, ns = ...

-- The window that shows how the seal advice comes to its numbers, a tab for your own talents and one per set, and the
-- module's page in the options.

---@type Addon
local Addon = ns
local M = Addon:GetModule("SealAdvice") --[[@as AddonSealAdvice]]
local L = Addon.L

local NAME = Addon.NAME .. "SealAdvice" -- of the window, for AceConfig
local WIDTH, HEIGHT = 620, 560
local JUDGEMENT = 20271

---The steps of one seal with one weapon.
---@param seal AddonSealStrength
---@param weapon AddonSealWeapon
---@param power number
---@param set string?
---@param best boolean
---@return string
local function SealText(seal, weapon, power, set, best)
    local steps = M.Work(seal, weapon, power, set) --[[@as AddonSealSteps]]
    local lines = {
        ("|cff%s%s: %.1f|r"):format(best and "1aff1a" or "ffffff", C_Spell.GetSpellName(steps.spell) or "", steps.all),
        L.SEALADVICE_STEP_HIT:format(seal.Explain(steps.base, weapon, power), steps.hit),
        L.SEALADVICE_STEP_SWINGS:format(steps.hit, weapon.swings, steps.improved, steps.hits),
        ("%s: (%.1f + %.1f%% × %d) × %.2f / %d = %.1f"):format(
            C_Spell.GetSpellName(JUDGEMENT) or "",
            steps.judgementBase,
            100 * seal.judgementPower,
            power,
            steps.improved,
            steps.cooldown,
            steps.judgement
        ),
    }
    if seal.absorbs and weapon.shield then lines[#lines + 1] = L.SEALADVICE_STEP_ABSORBS:format(steps.hits) end
    return table.concat(lines, "\n    ")
end

---The steps of switching seals with Unsealed Wrath.
---@param echo AddonSealEcho
---@return string
local function EchoText(echo)
    return ("|cffffffff%s: %.1f|r\n    %s\n    2 × (%d × %.1f + %.1f) / %d + %.1f = %.1f"):format(
        M.EchoName(echo),
        echo.all,
        L.SEALADVICE_ECHO:format(C_Spell.GetSpellName(Addon.UNSEALED_WRATH)),
        Addon.MOST_COPIES,
        echo.mainHits,
        echo.otherHits,
        Addon.MOST_COPIES + 1,
        echo.judgement,
        echo.all
    )
end

---All that a tab works out.
---@param set string?
---@return string
local function Details(set)
    local weapons, power = M.Weapons()
    if #weapons == 0 then return L.SEALADVICE_NOTHING end
    local parts = { M.TalentText(set) }
    for _, weapon in ipairs(weapons) do
        parts[#parts + 1] = ("|cffffd200%s|r\n%s"):format(
            M.WeaponTitle(weapon),
            L.SEALADVICE_WEAPON:format(weapon.damage, weapon.speed, weapon.swings, power)
        )
        for index, seal in ipairs(M.Compare(weapon, power, set)) do
            parts[#parts + 1] = SealText(seal, weapon, power, set, index == 1)
        end
        local echo = M.Echo(weapon, power, set)
        if echo then parts[#parts + 1] = EchoText(echo) end
    end
    return table.concat(parts, "\n\n")
end

---A talent of a set.
---@param set string
---@param key string
---@param option table an AceConfig option without get and set
---@return table
local function Talent(set, key, option)
    ---@return GameValue
    option.get = function()
        local talents = M.db.profile.sets[set] --[[@as table<string, GameValue>]]
        return talents[key]
    end
    ---@param _ table AceConfig's info
    ---@param value GameValue
    option.set = function(_, value)
        local talents = M.db.profile.sets[set] --[[@as table<string, GameValue>]]
        talents[key] = value
        talents.trees = "" -- whoever moves one, leaves that build
    end
    return option
end

---Takes over a talent code from a planner.
---@param set string
---@return table
local function Code(set)
    return {
        type = "input",
        name = L.SEALADVICE_CODE,
        desc = L.SEALADVICE_CODE_DESC,
        order = 4,
        width = "full",
        ---@return string
        get = function()
            return ""
        end,
        ---@param _ table AceConfig's info
        ---@param text string
        ---@return string|true
        validate = function(_, text)
            return M.ReadBuild(text) and true or L.SEALADVICE_CODE_WRONG
        end,
        ---@param _ table AceConfig's info
        ---@param text string
        set = function(_, text)
            local talents = M.ReadBuild(text)
            if talents then M.Take(M.db.profile.sets[set], talents) end
        end,
    }
end

---A tab: the talents of a set, which you can change, and what comes of them.
---@param set string? without one your own talents, as they are
---@param order number
---@return table
local function Tab(set, order)
    local args = {
        details = {
            type = "description",
            order = 10,
            fontSize = "medium",
            ---@return string
            name = function()
                return Details(set)
            end,
        },
    }
    if set and tContains(M.SETS, set) then
        args.code = Code(set)
        args.command = Talent(set, "command", {
            type = "toggle",
            name = C_Spell.GetSpellName(M.COMMAND) or "",
            order = 1,
        })
        args.wrath = Talent(set, "wrath", {
            type = "toggle",
            name = C_Spell.GetSpellName(Addon.UNSEALED_WRATH) or "",
            order = 1.5,
        })
        args.seals = Talent(set, "seals", {
            type = "range",
            name = C_Spell.GetSpellName(M.IMPROVED_SEALS) or "",
            order = 2,
            min = 0,
            max = 5,
            step = 1,
        })
        args.judgement = Talent(set, "judgement", {
            type = "range",
            name = C_Spell.GetSpellName(M.IMPROVED_JUDGEMENT) or "",
            order = 3,
            min = 0,
            max = 2,
            step = 1,
        })
    end
    return { type = "group", name = set and M.SetName(set) or L.SEALADVICE_YOURS, order = order, args = args }
end

---@return table
local function WindowOptions()
    local tabs = { yours = Tab(nil, 1) }
    for index, set in ipairs(M.Sets()) do
        tabs[set] = Tab(set, index + 2)
    end
    if M.ReadOther() then tabs.other = Tab("other", 2) end
    return { type = "group", name = Addon.NAME .. ": " .. L.SEALADVICE, childGroups = "tab", args = tabs }
end

---Opens the window, or closes it when it is open.
function M.ToggleWindow()
    local dialog = LibStub("AceConfigDialog-3.0")
    if dialog.OpenFrames[NAME] then
        dialog:Close(NAME)
        return
    end
    LibStub("AceConfig-3.0"):RegisterOptionsTable(NAME, WindowOptions)
    dialog:SetDefaultSize(NAME, WIDTH, HEIGHT)
    dialog:Open(NAME)
end

---Works the open window out again.
function M.RefreshWindow()
    if not LibStub("AceConfigDialog-3.0").OpenFrames[NAME] then return end
    LibStub("AceConfigRegistry-3.0"):NotifyChange(NAME)
end

---The page; the core adds its type, name, switch and place.
---@return table
function M:GetOptions()
    ---@return boolean
    local function NotOnSeal()
        return not self.db.profile.onSeal
    end
    ---@type table<string, string>
    local sets, sorting = { none = L.SEALADVICE_COMPARE_NONE }, { "none" }
    if M.ReadOther() then
        sets.other, sorting[2] = M.SetName("other"), "other"
    end
    for _, set in ipairs(M.Sets()) do
        sets[set], sorting[#sorting + 1] = M.SetName(set), set
    end
    return {
        args = {
            onWeapon = Addon.ModuleSetting(self, { type = "toggle", name = L.SEALADVICE_ONWEAPON, order = 1 }),
            onSeal = Addon.ModuleSetting(self, {
                type = "toggle",
                name = L.SEALADVICE_ONSEAL,
                desc = L.SEALADVICE_ONSEAL_DESC,
                order = 2,
            }),
            twoHand = Addon.ModuleSetting(self, {
                type = "toggle",
                name = L.SEALADVICE_TWOHAND,
                desc = L.SEALADVICE_KIND_DESC,
                order = 3,
                hidden = NotOnSeal,
            }),
            oneHand = Addon.ModuleSetting(self, {
                type = "toggle",
                name = L.SEALADVICE_ONEHAND,
                desc = L.SEALADVICE_KIND_DESC,
                order = 4,
                hidden = NotOnSeal,
            }),
            source = M.sources:Dropdown({
                name = L.SEALADVICE_SOURCE,
                desc = L.SEALADVICE_SOURCE_DESC,
                order = 5,
                none = Addon.NAME,
                missing = L.SEALADVICE_SOURCE_MISSING,
                onChange = function()
                    self.db.profile.compare = "none" -- the sets are others now
                end,
            }),
            compare = Addon.ModuleSetting(self, {
                type = "select",
                name = L.SEALADVICE_COMPARE,
                desc = L.SEALADVICE_COMPARE_DESC,
                order = 6,
                values = sets,
                sorting = sorting,
            }),
            layout = Addon.ModuleSetting(self, {
                type = "select",
                name = L.SEALADVICE_LAYOUT,
                desc = L.SEALADVICE_LAYOUT_DESC,
                order = 2.5,
                values = Addon.ModeTexts(M.LAYOUTS, "SEALADVICE_LAYOUT"),
                sorting = M.LAYOUTS,
            }),
            window = {
                type = "execute",
                name = L.SEALADVICE_WINDOW,
                desc = L.SEALADVICE_WINDOW_DESC,
                order = 7,
                func = M.ToggleWindow,
            },
        },
    }
end
