local _, ns = ...

-- The page of "What to press next" in the options.

---@type Addon
local Addon = ns
local M = Addon:GetModule("Priority") --[[@as AddonPriority]]
local Tracker = Addon:GetModule("CombatTracker") --[[@as AddonCombatTracker]]
local L = Addon.L

---@param option table
---@return table
local function Setting(option)
    return Addon.ModuleSetting(M, option)
end

---The spells you have in their order, each with a switch and a step up and down.
---@return table
local function ListOptions()
    ---@type AddonPrioritySpell[]
    local list = {}
    for _, key in ipairs(M:Order()) do
        local spell = M.SPELLS[key]
        if M:Have(spell) then list[#list + 1] = spell end
    end
    local args = {
        desc = { type = "description", name = L.PRIORITY_LIST_DESC, order = 0 },
        automatic = {
            type = "execute",
            name = L.PRIORITY_AUTOMATIC,
            desc = L.PRIORITY_AUTOMATIC_DESC,
            order = 100,
            ---@return boolean
            disabled = function()
                return not M.db.char.order[1] and not next(M.db.char.off)
            end,
            func = function()
                M:Automatic()
            end,
        },
    }
    for index, spell in ipairs(list) do
        local key, id = spell.key, M:Have(spell) --[[@as number]]
        local name = key == "seal" and L.TRACKER_SEAL or C_Spell.GetSpellName(id) or key
        args[key] = {
            type = "toggle",
            name = index .. ". " .. Addon.WithIcon(C_Spell.GetSpellTexture(id), name),
            order = index * 3,
            width = 1.4,
            ---@return boolean
            get = function()
                return not M.db.char.off[key]
            end,
            ---@param _ table AceConfig's info
            ---@param on boolean
            set = function(_, on)
                M.db.char.off[key] = not on or nil
                M:QueueUpdate()
            end,
        }
        args[key .. "Up"] = {
            type = "execute",
            name = L.PRIORITY_UP,
            order = index * 3 + 1,
            width = 0.7,
            disabled = index == 1,
            func = function()
                M:Move(key, -1)
            end,
        }
        args[key .. "Down"] = {
            type = "execute",
            name = L.PRIORITY_DOWN,
            order = index * 3 + 2,
            width = 0.7,
            disabled = index == #list,
            func = function()
                M:Move(key, 1)
            end,
        }
    end
    return args
end

---The page; the core adds its type, name and place.
---@return table
function M:GetOptions()
    ---@type table<string, string>
    local modes = {}
    for _, mode in ipairs(Tracker.SHOW_MODE_ORDER) do
        modes[mode] = L["TRACKER_SHOW_" .. mode:upper()]
    end
    return {
        args = {
            preview = {
                type = "toggle",
                name = L.TRACKER_PREVIEW,
                desc = L.PRIORITY_PREVIEW_DESC,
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
            show = Setting({
                type = "select",
                name = L.TRACKER_SHOW,
                order = 2,
                width = "double",
                values = modes,
                sorting = Tracker.SHOW_MODE_ORDER,
            }),
            list = Setting({
                type = "toggle",
                name = L.PRIORITY_LIST,
                desc = L.PRIORITY_LIST_SMALL,
                order = 3,
                width = "full",
            }),
            scale = Setting({ type = "range", name = L.TRACKER_SCALE, order = 4, min = 0.5, max = 2, step = 0.05 }),
            x = Setting({ type = "range", name = L.TRACKER_X, order = 5, min = -600, max = 600, step = 1 }),
            y = Setting({ type = "range", name = L.TRACKER_Y, order = 6, min = -400, max = 400, step = 1 }),
            listBox = { type = "group", inline = true, name = L.PRIORITY_ORDER, order = 7, args = ListOptions() },
        },
    }
end
