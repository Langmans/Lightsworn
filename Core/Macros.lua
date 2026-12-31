local _, ns = ...

-- Macros for the action bar, one per key, made by a button in the options. Two kinds: one that clicks a button of the
-- addon, and one that holds the line itself, as a /click in a macro runs no macro text. The second is kept up to date
-- outside of a fight: only the line of the addon in it, the player's own stay.

---@type Addon
local Addon = ns
local L = Addon.L

local MAX_BODY = 255 -- bytes the game takes
local ICON = 134400 -- the question mark: the game shows the icon of #showtooltip. A number: with a path there is none.
local LIMITS = Constants and Constants.MacroConsts or {}
local MAX_ACCOUNT, MAX_CHARACTER = LIMITS.MAX_ACCOUNT_MACROS or 120, LIMITS.MAX_CHARACTER_MACROS or 18
local IDLE = "# " .. Addon.NAME .. ": not now" -- in place of the line while there is nothing to cast

---The lines that click a button: one casts when the game does so on press, the other on release.
---@param name string the button's
---@return string
function Addon.ClickLines(name)
    return ("/click %s LeftButton 1\n/click %s LeftButton 0"):format(name, name)
end

---@param macro AddonMacro
---@return string
local function NewBody(macro)
    local head = macro.Shows and "#showtooltip " .. macro.Shows() .. "\n" or ""
    return head .. (macro.Line(MAX_BODY - #head) or IDLE)
end

---Puts the macro on the mouse, made when it is not there yet.
---@param macro AddonMacro
local function PickUp(macro)
    -- It may have begun with the options open.
    if InCombatLockdown() then return end
    if GetMacroIndexByName(macro.name) == 0 then
        local account, character = GetNumMacros()
        local own = character < MAX_CHARACTER
        if not own and account >= MAX_ACCOUNT then
            Addon:Print(L.MACRO_FULL)
            return
        end
        CreateMacro(macro.name, macro.Icon and macro.Icon() or ICON, NewBody(macro), own)
    end
    PickupMacro(macro.name)
    Addon:Print(L.MACRO_PICKED:format(macro.name))
end

---The button in the options that makes it, beside the option of its key.
---@param macro AddonMacro
---@param key table the key's option
---@return table
function Addon.MacroOption(macro, key)
    return {
        type = "execute",
        name = L.MACRO,
        desc = L.MACRO_DESC:format(macro.name),
        order = key.order + 0.1,
        hidden = key.hidden,
        disabled = InCombatLockdown,
        func = function()
            PickUp(macro)
        end,
    }
end

---@type string[]
local lines = {}

---Brings the addon's line in the player's macro up to date, if there is one. In a fight nothing can change.
---@param macro AddonMacro one with a pattern
function Addon.KeepMacro(macro)
    local index = GetMacroIndexByName(macro.name)
    if index == 0 or InCombatLockdown() then return end
    local _, _, body = GetMacroInfo(index)
    wipe(lines)
    ---@type number?
    local ours
    for line in (body .. "\n"):gmatch("(.-)\n") do
        lines[#lines + 1] = line
        if
            not ours and (
                line == IDLE or line:find(macro.pattern --[[@as string]])
            )
        then
            ours = #lines
        end
    end
    if not ours then return end
    lines[ours] = macro.Line(MAX_BODY - #body + #lines[ours]) or IDLE
    local new = table.concat(lines, "\n")
    if new ~= body then EditMacro(index, nil, nil, new) end
end
