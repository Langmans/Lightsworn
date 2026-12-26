local _, ns = ...

-- Keeps the buffs the tracker shows off ElvUI's aura bars of the player, by LibLeaveItOut.

---@type Addon
local Addon = ns
local M = Addon:GetModule("CombatTracker") --[[@as AddonCombatTracker]]

M.auraBars = (LibStub("LibLeaveItOut-1.0") --[[@as LibLeaveItOut]]):New({
    was = Addon.NAME, -- the lists had the addon's name before the library
    ---@return LibLeaveItOutSaved
    saved = function()
        return M.db.global.auraBars
    end,
    ---@param spells table<number, boolean>
    spells = function(spells)
        for _, placed in ipairs(M.layout) do
            for _, variant in ipairs(placed.buff.onTarget and {} or placed.buff.variants) do
                for _, id in ipairs(variant.spells) do
                    spells[id] = true
                end
            end
        end
    end,
})
