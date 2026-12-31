local _, ns = ...

-- The page of the life savers in the options.

---@type Addon
local Addon = ns
local M = Addon:GetModule("Rescues") --[[@as AddonRescues]]
local L = Addon.L

---The page; the core adds its type, name and place.
---@return table
function M:GetOptions()
    ---@param option table
    ---@return table
    local function Slider(option)
        option.type = "range"
        return Addon.ModuleSetting(self, option)
    end
    ---@return boolean
    local function NoButton()
        return not Addon.IsPaladin()
    end
    local key = Addon.KeyOption(self.INTERVENE_COMMAND, L.RESCUES_INTERVENE, L.RESCUES_INTERVENE_DESC, 6)
    key.hidden = NoButton
    ---@return boolean
    local function NoSpell()
        return not self.CanResurrect()
    end
    local resurrect = Addon.KeyOption(self.RESURRECT_COMMAND, L.RESURRECT, L.RESURRECT_DESC, 8)
    resurrect.hidden = NoSpell
    ---@return boolean
    local function NoShield()
        return not self.CanEscape()
    end
    local escape = Addon.KeyOption(self.ESCAPE_COMMAND, L.ESCAPE, L.ESCAPE_DESC, 10)
    escape.hidden = NoShield
    return {
        args = {
            escape = escape,
            escapeMacro = Addon.MacroOption(self.escapeMacro, escape),
            home = { type = "description", order = 11, hidden = NoShield, name = self.HomeText },
            intervene = key,
            interveneMacro = Addon.MacroOption(self.interveneMacro, key),
            order = {
                type = "description",
                order = 7,
                hidden = NoButton,
                ---@return string
                name = function()
                    local names = self:Raisers()
                    if #names == 0 then return L.RESCUES_NOBODY end
                    return L.RESCUES_FIRST:format(table.concat(names, ", "))
                end,
            },
            resurrect = resurrect,
            resurrectMacro = Addon.MacroOption(self.resurrectMacro, resurrect),
            readyToast = Addon.ModuleSetting(self, {
                type = "toggle",
                name = L.READY_TOAST,
                order = 5.5,
                width = "full",
                hidden = NoButton,
            }),
            announce = Addon.ModuleSetting(self, {
                type = "toggle",
                name = L.RESURRECT_ANNOUNCE,
                order = 9,
                width = "full",
                hidden = NoSpell,
            }),
            preview = {
                type = "toggle",
                name = L.TRACKER_PREVIEW,
                desc = L.RESCUES_PREVIEW_DESC,
                order = 1,
                ---@return boolean
                disabled = function()
                    return InCombatLockdown() or not self:IsEnabled()
                end,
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
            show = Addon.ModuleChoice(self, self.SHOW_ORDER, "RESCUES_SHOW", { name = L.TRACKER_SHOW, order = 2 }),
            scale = Slider({ name = L.TRACKER_SCALE, order = 3, min = 0.5, max = 2, step = 0.05, isPercent = true }),
            x = Slider({ name = L.TRACKER_X, order = 4, min = -900, max = 900, step = 1 }),
            y = Slider({ name = L.TRACKER_Y, order = 5, min = -500, max = 500, step = 1 }),
        },
    }
end
