local _, ns = ...

-- The page of "What to press next" in the options.

---@type Addon
local Addon = ns
local M = Addon:GetModule("Priority") --[[@as AddonPriority]]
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

---@return boolean
local function GlowsNot()
    return M.db.profile.glow == M.glowModes.off
end

---A switch for one of the places to glow in.
---@param text string its key in the texts
---@param order number
---@return table
local function GlowPlace(text, order)
    return Setting({
        type = "toggle",
        name = L[text],
        desc = L[text .. "_DESC"],
        order = order,
        width = "full",
        disabled = GlowsNot,
    })
end

---The page; the core adds its type, name and place.
---@return table
function M:GetOptions()
    local modes = Addon.ModeTexts(Addon.SHOW_MODE_ORDER, "TRACKER_SHOW")
    local source = Setting({
        type = "select",
        name = L.PRIORITY_SOURCE,
        desc = L.PRIORITY_SOURCE_DESC,
        order = 0.5,
        width = "double",
        ---The sources that are there now, the own list first.
        ---@return string[]
        sorting = function()
            local keys = { self.OWN }
            for _, source in ipairs(self.sources.list) do
                if self.sources:IsUsable(source) then keys[#keys + 1] = source.key end
            end
            return keys
        end,
        ---@return table<string, string>
        values = function()
            local names = { [self.OWN] = Addon.NAME }
            for _, source in ipairs(self.sources.list) do
                if self.sources:IsUsable(source) then names[source.key] = source.name end
            end
            return names
        end,
    })
    ---The choice, or the own list while that addon is gone.
    ---@return string
    source.get = function()
        local provider = self:Provider()
        return provider and provider.key or self.OWN
    end
    ---@return boolean
    source.hidden = function()
        return #source.sorting() == 1
    end
    return {
        args = {
            source = source,
            hideTheirs = Setting({
                type = "toggle",
                name = L.PRIORITY_HIDE,
                desc = L.PRIORITY_HIDE_DESC,
                order = 0.6,
                width = "full",
                ---@return boolean
                hidden = function()
                    local provider = self:Provider()
                    return not (provider and provider.frame)
                end,
            }),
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
                sorting = Addon.SHOW_MODE_ORDER,
            }),
            icons = Setting({
                type = "toggle",
                name = L.PRIORITY_ICONS,
                desc = L.PRIORITY_ICONS_DESC,
                order = 2.5,
                width = "full",
            }),
            glow = Addon.ModuleChoice(M, M.GLOW_MODE_ORDER, "PRIORITY_GLOW", {
                name = L.PRIORITY_GLOW,
                desc = L.PRIORITY_GLOW_DESC,
                order = 3.6,
                width = "double",
            }),
            glowBars = GlowPlace("PRIORITY_GLOW_BARS", 3.62),
            glowCooldowns = GlowPlace("PRIORITY_GLOW_COOLDOWNS", 3.64),
            glowColor = {
                type = "color",
                name = L.PRIORITY_GLOW_COLOR,
                order = 3.7,
                disabled = GlowsNot,
                ---@return number, number, number
                get = function()
                    local color = self.db.profile.glowColor
                    return color.r, color.g, color.b
                end,
                ---@param _ table AceConfig's info
                ---@param r number
                ---@param g number
                ---@param b number
                set = function(_, r, g, b)
                    self.db.profile.glowColor = { r = r, g = g, b = b }
                    self:QueueUpdate()
                end,
            },
            taunt = Setting({
                type = "toggle",
                name = L.PRIORITY_TAUNT,
                desc = L.PRIORITY_TAUNT_DESC:format(
                    C_Spell.GetSpellName(Addon.sealByKey.fury.spells[1]) or "",
                    C_Spell.GetSpellName(self.SPELLS.judgement.ranks[1]) or ""
                ),
                order = 2.7,
                width = "full",
                ---@return boolean
                hidden = function()
                    return not self:CanTaunt()
                end,
            }),
            keys = Setting({
                type = "toggle",
                name = L.PRIORITY_KEYS,
                desc = L.PRIORITY_KEYS_DESC,
                order = 3.5,
                width = "full",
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
