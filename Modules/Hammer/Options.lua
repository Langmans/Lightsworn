local _, ns = ...

-- The page of the hammer in the options.

---@type Addon
local Addon = ns
local M = Addon:GetModule("Hammer") --[[@as AddonHammer]]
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
    return {
        args = {
            preview = {
                type = "toggle",
                name = L.TRACKER_PREVIEW,
                desc = L.HAMMER_PREVIEW_DESC,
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
            move = Addon.ModuleSetting(self, {
                type = "toggle",
                name = L.HAMMER_MOVE,
                desc = L.HAMMER_MOVE_DESC,
                order = 2,
            }),
            sound = Addon.PlayPicked(Addon.ModuleSetting(self, Addon.SoundOption(L.HAMMER_SOUND, 3))),
            scale = Slider({ name = L.TRACKER_SCALE, order = 4, min = 0.5, max = 2, step = 0.05 }),
            x = Slider({ name = L.TRACKER_X, order = 5, min = -900, max = 900, step = 1 }),
            y = Slider({ name = L.TRACKER_Y, order = 6, min = -500, max = 500, step = 1 }),
        },
    }
end
