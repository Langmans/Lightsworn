local _, ns = ...

-- Macros for the action bar, one per key, made by a button in the options. One that clicks a button of the addon never
-- changes; one for a button with macro text, which a /click does not run, holds the line itself, kept up to date by
-- LibMacroManage.

---@type Addon
local Addon = ns
local LibMacroManage = LibStub("LibMacroManage-1.0") --[[@as LibMacroManage]]

---The lines that click a button: one casts when the game does so on press, the other on release.
---@param name string the button's
---@return string
function Addon.ClickLines(name)
    return ("/click %s LeftButton 1\n/click %s LeftButton 0"):format(name, name)
end

---A macro of the addon.
---@param options LibMacroManageOptions its name without that of the addon
---@return LibMacroManageMacro
function Addon.NewMacro(options)
    options.name = Addon.NAME .. " " .. options.name
    options.idle = "# " .. Addon.NAME .. ": not now"
    ---@return boolean
    options.general = function()
        return Addon.db.profile.macrosGeneral --[[@as boolean]]
    end
    return LibMacroManage:NewMacro(options)
end

---The button in the options that makes it, beside the option of its key.
---@param macro LibMacroManageMacro
---@param key table the key's option
---@return table
function Addon.MacroOption(macro, key)
    return macro:Option({
        order = key.order + 0.1,
        hidden = key.hidden,
        ---@param text string
        print = function(text)
            Addon:Print(text)
        end,
    })
end
