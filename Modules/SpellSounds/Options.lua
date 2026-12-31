local _, ns = ...

-- The page of the seal sounds in the options.

---@type Addon
local Addon = ns
local M = Addon:GetModule("SpellSounds") --[[@as AddonSpellSounds]]
local L = Addon.L

local MOMENTS = { "sealCast", "judgement", "sealSoon", "sealGone" }
local IN_GAME = { sealCast = true, judgement = true } -- what the game has a sound for
local EACH_SEAL = { M.EACH_SEAL, L.SPELLSOUNDS_EACH }
local GAME_SOUND = { M.GAME_SOUND, L.SPELLSOUNDS_GAME }
local VARIED = { M.VARIED, L.SPELLSOUNDS_VARIED }

---@param setting string
---@return string
local function Name(setting)
    return L["SPELLSOUNDS_" .. setting:upper()]
end

---One sound for all seals, or each its own.
---@param setting string
---@param order number
---@param extra string[][] the choices above the sounds
---@return table
local function ForAll(setting, order, extra)
    return Addon.PlayPicked(Addon.ModuleSetting(M, Addon.SoundOption(Name(setting), order, extra)))
end

---A sound of the seal that is picked.
---@param setting string
---@param order number
---@return table
local function ForOne(setting, order)
    local extra = IN_GAME[setting] and { VARIED, GAME_SOUND } or { VARIED }
    local option = Addon.SoundOption(Name(setting), order, extra)
    ---@return string
    option.get = function()
        return M.db.profile.sealSounds[M.shownSeal][setting]
    end
    ---@param _ table AceConfig's info
    ---@param name string
    option.set = function(_, name)
        M.db.profile.sealSounds[M.shownSeal][setting] = name
        M:PlaySeal(M.shownSeal, setting)
    end
    ---@return boolean
    option.hidden = function()
        return M.db.profile[setting] ~= M.EACH_SEAL
    end
    return option
end

---The sounds each seal has of its own: first which seal, then its sounds. Only for what is not one sound for all.
---@param order number
---@return table
local function EachSealBox(order)
    ---@type table<string, string>
    local names = {}
    ---@type string[]
    local sorting = {}
    for index, seal in ipairs(Addon.SEALS) do
        local spell = seal.spells[1]
        names[seal.key] = Addon.WithIcon(C_Spell.GetSpellTexture(spell), C_Spell.GetSpellName(spell) or seal.key)
        sorting[index] = seal.key
    end
    local args = {
        seal = {
            type = "select",
            name = L.SPELLSOUNDS_SEAL,
            order = 1,
            values = names,
            sorting = sorting,
            ---@return string
            get = function()
                return M.shownSeal
            end,
            ---@param _ table AceConfig's info
            ---@param key string
            set = function(_, key)
                M.shownSeal = key
            end,
        },
    }
    for index, setting in ipairs(MOMENTS) do
        args[setting] = ForOne(setting, 1 + index)
    end
    return {
        type = "group",
        inline = true,
        name = L.SPELLSOUNDS_EACH,
        order = order,
        ---@return boolean
        hidden = function()
            for _, setting in ipairs(MOMENTS) do
                if M.db.profile[setting] == M.EACH_SEAL then return false end
            end
            return true
        end,
        args = args,
    }
end

---The sound of what saves a life, by the names the game has for it.
---@param ability { setting: string, names: number[] }
---@param order number
---@return table
local function ForAbility(ability, order)
    ---@type string[]
    local names = {}
    for index, spell in ipairs(ability.names) do
        names[index] = C_Spell.GetSpellName(spell)
    end
    local option = Addon.SoundOption(table.concat(names, ", "), order, { VARIED, GAME_SOUND })
    option = Addon.ModuleSetting(M, option)
    local Save = option.set --[[@as fun(info: table, name: string)]]
    ---@param info table AceConfig's info
    ---@param name string
    option.set = function(info, name)
        Save(info, name)
        M:PlayAbility(ability.setting)
    end
    return option
end

---The sounds of the copies that Unsealed Wrath keeps, for who has that talent.
---@param order number
---@return table
local function CopyBox(order)
    ---@type table<string, table>
    local args = {
        copyAgain = Addon.ModuleSetting(M, {
            type = "toggle",
            name = L.SPELLSOUNDS_COPYAGAIN,
            desc = L.SPELLSOUNDS_COPYAGAIN_DESC,
            order = 4,
            width = "full",
            ---@return boolean
            hidden = function()
                return M.db.profile.copyThird == Addon.NO_SOUND
            end,
        }),
    }
    for index, setting in ipairs(M.COPIES) do
        args[setting] = ForAll(setting, index, { EACH_SEAL })
    end
    return {
        type = "group",
        inline = true,
        name = C_Spell.GetSpellName(Addon.UNSEALED_WRATH),
        order = order,
        ---@return boolean
        hidden = function()
            return not Addon.HasLearned(Addon.UNSEALED_WRATH)
        end,
        args = args,
    }
end

---The page; the core adds its type, name and place.
---@return table
function M:GetOptions()
    local page = {
        args = {
            desc = { type = "description", name = L.SPELLSOUNDS_PAGE_DESC, order = 1 },
            sealCast = ForAll("sealCast", 2, { EACH_SEAL, GAME_SOUND }),
            sealWeapon = Addon.ModuleSetting(self, {
                type = "toggle",
                name = L.SPELLSOUNDS_WEAPON,
                desc = L.SPELLSOUNDS_WEAPON_DESC,
                order = 3,
                ---@return boolean
                hidden = function()
                    local sound = self.db.profile.sealCast
                    return sound == self.GAME_SOUND or sound == Addon.NO_SOUND
                end,
            }),
            judgement = ForAll("judgement", 3.5, { EACH_SEAL, GAME_SOUND }),
            sealSoon = ForAll("sealSoon", 4, { EACH_SEAL }),
            soonSeconds = Addon.ModuleSetting(
                self,
                { type = "range", name = L.SPELLSOUNDS_SECONDS, order = 5, min = 1, max = 15, step = 1 }
            ),
            sealGone = ForAll("sealGone", 6, { EACH_SEAL }),
            copyBox = CopyBox(7),
            eachBox = EachSealBox(8),
        },
    }
    for index, ability in ipairs(self.ABILITIES) do
        page.args[ability.setting] = ForAbility(ability, 6 + index / 10)
    end
    return page
end
