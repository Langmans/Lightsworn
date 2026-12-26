local _, ns = ...

-- The page of the dispels in the options.

---@type Addon
local Addon = ns
local M = Addon:GetModule("Dispels") --[[@as AddonDispels]]
local L = Addon.L

---@param option table
---@return table
local function Setting(option)
    return Addon.ModuleSetting(M, option)
end

---The page; the core adds its type, name and place.
---@return table
function M:GetOptions()
    return {
        args = {
            preview = {
                type = "toggle",
                name = L.TRACKER_PREVIEW,
                desc = L.DISPELS_PREVIEW_DESC,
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
            show = Addon.ModuleChoice(self, self.SHOW_ORDER, "DISPELS_SHOW", { name = L.TRACKER_SHOW, order = 2 }),
            raid = Addon.ModuleChoice(self, self.RAID_ORDER, "DISPELS_RAID", { name = L.DISPELS_RAID, order = 3 }),
            empty = Setting({
                type = "toggle",
                name = L.DISPELS_EMPTY,
                desc = L.DISPELS_EMPTY_DESC,
                order = 4,
                width = "full",
            }),
            size = Setting({ type = "range", name = L.DISPELS_SIZE, order = 5, min = 16, max = 64, step = 1 }),
            perRow = Setting({ type = "range", name = L.DISPELS_PER_ROW, order = 6, min = 1, max = 40, step = 1 }),
            x = Setting({ type = "range", name = L.TRACKER_X, order = 7, min = -900, max = 900, step = 1 }),
            y = Setting({ type = "range", name = L.TRACKER_Y, order = 8, min = -500, max = 500, step = 1 }),
        },
    }
end
