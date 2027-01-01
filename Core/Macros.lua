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

---What the key for a blessing does. It clicks the key's button; that one runs a macro text for a passer-by nobody has
---targeted, so then the lines of it are here too. They stand down in a fight, where neither can change: the clicks don't.
Addon.blessMacro = Addon.NewMacro({
    name = "Bless",
    ---@return number
    icon = function()
        return C_Spell.GetSpellTexture(20217) -- Blessing of Kings
    end,
    ---@param line string
    ---@return boolean
    Ours = function(line)
        return line:find("^/click " .. Addon.Global("Bless") .. " ") ~= nil
            or line:find("^/target%a* %[nocombat%]") ~= nil
            or line:find("^/cleartarget %[nocombat%]") ~= nil
            or line:find("^/cast %[nocombat,help,nodead%]") ~= nil
    end,
    ---@param room number
    ---@return string
    Text = function(room)
        local clicks = Addon.ClickLines(Addon.Global("Bless"))
        local stranger = Addon.bar.bless:GetAttribute("macrotext") and Addon.stranger
        if not stranger then return clicks end
        local text = Addon.StrangerMacro(stranger, true) .. "\n" .. clicks
        return #text <= room and text or clicks
    end,
})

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
