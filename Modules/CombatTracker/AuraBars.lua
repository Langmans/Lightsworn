local _, ns = ...

-- Keeps what the tracker shows off ElvUI's aura bars of the player. On Forever those have filter groups,
-- each with a list of spells to block. Every group that is on gets a list of the addon's own: what its
-- list had, plus the tracker's buffs. ElvUI's lists stay as they are, as other frames use them too, and
-- what a group had is kept to put back.

---@type Addon
local Addon = ns
local M = Addon:GetModule("CombatTracker") --[[@as AddonCombatTracker]]

local ELVUI_LIST = "Blacklist" -- the list a group has in a new ElvUI profile

---ElvUI's engine and the filter groups of the player's aura bars; nil without ElvUI's unit frames.
---@return ElvUIEngine?
---@return table<string, ElvUIFilterGroup>?
local function Groups()
    local E = type(ElvUI) == "table" and (ElvUI --[[@as ElvUIEngine[] ]])[1] or nil
    if not E or not E.filterMax or not E.private.unitframe.enable then return nil end
    return E, E.db.unitframe.units.player.aurabar.friendlyFilter.filterLists
end

---The name of the addon's list for a group, "group1" and so on.
---@param group string
---@return string
local function ListName(group)
    return Addon.NAME .. " " .. group:match("%d+")
end

---@return boolean
function M.HasAuraBars()
    return Groups() ~= nil
end

---Whether this ElvUI profile's aura bars leave out what the tracker shows.
---@return boolean
function M:HidesOnAuraBars()
    local E = Groups()
    return E ~= nil and self.db.global.auraBars[E.data:GetCurrentProfile()] ~= nil
end

---Has ElvUI draw the player's frame with the lists as they are now.
---@param E ElvUIEngine
local function Redraw(E)
    local frames = E:GetModule("UnitFrames") --[[@as ElvUIUnitFrames]]
    frames:CreateAndUpdateUF("player")
end

---Whether two lists block the same spells.
---@param a table<number|string, ElvUIFilterSpell>
---@param b table<number|string, ElvUIFilterSpell>
---@return boolean
local function Same(a, b)
    for id in pairs(a) do
        if not b[id] then return false end
    end
    for id in pairs(b) do
        if not a[id] then return false end
    end
    return true
end

---What a group should block: what it blocked before, and the tracker's buffs on yourself.
---@param before table<number|string, ElvUIFilterSpell>?
---@return table<number|string, ElvUIFilterSpell>
local function Spells(before)
    ---@type table<number|string, ElvUIFilterSpell>
    local spells = {}
    for id, spell in pairs(before or {}) do
        if spell.enable then spells[id] = { enable = true, priority = 0 } end
    end
    for _, placed in ipairs(M.layout) do
        for _, variant in ipairs(placed.buff.onTarget and {} or placed.buff.variants) do
            for _, id in ipairs(variant.spells) do
                spells[id] = { enable = true, priority = 0 }
            end
        end
    end
    return spells
end

---Brings the lists up to date with the layout, when the option is on.
function M:UpdateAuraBars()
    local E, groups = Groups()
    local saved = E and self.db.global.auraBars[E.data:GetCurrentProfile()]
    if not E or not groups or not saved then return end
    local filters, changed = E.global.unitframe.aurafilters, false
    for name, group in pairs(groups) do
        if group.enable and not saved[name] then
            -- A profile copied from one with the addon's list has that list already: then ElvUI's default.
            local ours = group.blockList == ListName(name)
            saved[name] = {
                useBlocklist = group.useBlocklist and not ours,
                blockList = ours and ELVUI_LIST or group.blockList,
            }
            group.useBlocklist, group.blockList = true, ListName(name)
            changed = true
        end
    end
    for name, before in pairs(saved) do
        local list = filters[before.blockList]
        local spells, mine = Spells(before.useBlocklist and list and list.spells or nil), filters[ListName(name)]
        if not mine or not Same(mine.spells, spells) then
            filters[ListName(name)] = { type = "Blacklist", spells = spells }
            changed = true
        end
    end
    if changed then Redraw(E) end
end

---Gives the groups back what they had, unless you picked another list since. The option stays on, for
---when the tracker is.
function M:RestoreAuraBars()
    local E, groups = Groups()
    local saved = E and self.db.global.auraBars[E.data:GetCurrentProfile()]
    if not E or not groups or not saved or not next(saved) or InCombatLockdown() then return end
    for name, before in pairs(saved) do
        local group = groups[name]
        if group.blockList == ListName(name) then
            group.useBlocklist, group.blockList = before.useBlocklist, before.blockList
        end
    end
    wipe(saved)
    Redraw(E)
end

---Switches the option, for the ElvUI profile in use.
---@param on boolean
function M:HideOnAuraBars(on)
    local E = Groups()
    if not E then return end
    local all = self.db.global.auraBars
    if on then
        all[E.data:GetCurrentProfile()] = {}
        self:UpdateAuraBars()
        return
    end
    self:RestoreAuraBars()
    all[E.data:GetCurrentProfile()] = nil
    -- Another profile may still use the lists.
    if next(all) then return end
    for index = 1, E.filterMax do
        E.global.unitframe.aurafilters[ListName("group" .. index)] = nil
    end
end
