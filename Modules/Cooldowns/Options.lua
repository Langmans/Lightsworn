local _, ns = ...

-- The page of the cooldowns in the options.

---@type Addon
local Addon = ns
local M = Addon:GetModule("Cooldowns") --[[@as AddonCooldowns]]
local L = Addon.L

---@return boolean
local function IsLine()
    return M.db.profile.look == M.looks.line
end

---The spells you have, each with a switch.
---@return table
local function SpellOptions()
    local args = {
        desc = { type = "description", name = L.COOLDOWNS_SPELLS_DESC, order = 0 },
        automatic = {
            type = "execute",
            name = L.PRIORITY_AUTOMATIC,
            desc = L.COOLDOWNS_AUTOMATIC_DESC,
            order = 100,
            ---@return boolean
            disabled = function()
                return not next(M.db.char.spells)
            end,
            func = function()
                wipe(M.db.char.spells)
                M:QueueUpdate()
            end,
        },
    }
    for index, spell in ipairs(M.SPELLS) do
        local id = Addon.HighestKnown(spell.ranks)
        if id then
            args[spell.key] = {
                type = "toggle",
                name = Addon.WithIcon(C_Spell.GetSpellTexture(id), C_Spell.GetSpellName(id) or spell.key),
                order = index,
                ---@return boolean
                get = function()
                    return M:Shows(spell)
                end,
                ---@param _ table AceConfig's info
                ---@param on boolean
                set = function(_, on)
                    M.db.char.spells[spell.key] = on
                    M:QueueUpdate()
                end,
            }
        end
    end
    return args
end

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
    local function NoLine()
        return not IsLine()
    end
    return {
        args = {
            preview = {
                type = "toggle",
                name = L.TRACKER_PREVIEW,
                desc = L.COOLDOWNS_PREVIEW_DESC,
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
            show = Addon.ModuleChoice(self, Addon.SHOW_MODE_ORDER, "TRACKER_SHOW", {
                name = L.TRACKER_SHOW,
                order = 2,
                width = "double",
            }),
            look = Addon.ModuleChoice(self, self.LOOK_ORDER, "COOLDOWNS_LOOK", {
                name = L.COOLDOWNS_LOOK,
                desc = L.COOLDOWNS_LOOK_DESC,
                order = 3,
                width = "double",
            }),
            ready = Addon.ModuleSetting(self, {
                type = "toggle",
                name = L.COOLDOWNS_READY,
                desc = L.COOLDOWNS_READY_DESC,
                order = 4,
                width = "full",
                hidden = NoLine,
            }),
            length = Slider({ name = L.COOLDOWNS_LENGTH, order = 5, min = 120, max = 600, step = 10, hidden = NoLine }),
            scale = Slider({ name = L.TRACKER_SCALE, order = 6, min = 0.5, max = 2, step = 0.05 }),
            x = Slider({ name = L.TRACKER_X, order = 7, min = -900, max = 900, step = 1 }),
            y = Slider({ name = L.TRACKER_Y, order = 8, min = -500, max = 500, step = 1 }),
            build = {
                type = "select",
                name = L.COOLDOWNS_BUILD,
                desc = L.COOLDOWNS_BUILD_DESC,
                order = 9,
                values = Addon.ModeTexts(self.BUILD_ORDER, "COOLDOWNS_BUILD"),
                sorting = self.BUILD_ORDER,
                ---@return string
                get = function()
                    return self.db.char.build
                end,
                ---@param _ table AceConfig's info
                ---@param build string
                set = function(_, build)
                    self.db.char.build = build
                    self:QueueUpdate()
                end,
            },
            spells = { type = "group", inline = true, name = L.COOLDOWNS_SPELLS, order = 10, args = SpellOptions() },
        },
    }
end
