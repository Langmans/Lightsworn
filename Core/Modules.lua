local _, ns = ...

-- The modules: parts of the addon with a switch of their own, each a folder under Modules\ (README >
-- Modules). The core owns the switch, profile.modules[name]; a module never enables or disables itself.
-- A module's OnDisable undoes its OnEnable: a profile change stops every module and starts those the new
-- profile has on.
-- A module may use the core, never the other way round, nor another module: what the rest wants to know from
-- one it asks the addon object, which has an answer of its own while no module gives a better one.

---@type Addon
local Addon = ns

local function Nothing() end
---@type AddonGap[]
local NO_GAPS = {}

-- What the rest asks, as it is without the module: name -> function.
---@type table<string, function>
local unanswered = {
    -- Modules\Blessings
    Blesses = Nothing,
    -- Modules\Symbols
    Symbols = Nothing,
    SymbolsLow = Nothing,
    GoToSymbols = Nothing,
    -- Modules\CastKey
    BorrowKeys = Nothing,
    GiveKeysBack = Nothing,
    HideHint = Nothing,
    -- Modules\PassersBy
    FindStranger = Nothing,
    StrangerClicked = Nothing,
    OffersStrangers = Nothing,
    -- Modules\GroupCheck
    ---@return AddonGap[]
    Gaps = function()
        return NO_GAPS
    end,
    GapOf = Nothing,
    FlawOf = Nothing,
    SupplyText = Nothing,
    SuppliesOnBar = Nothing,
}
for name, answer in pairs(unanswered) do
    Addon[name] = answer
end

-- Every module can register events and messages.
Addon:SetDefaultModuleLibraries("AceEvent-3.0")

---What every module starts from.
---@type AddonModule
local prototype = {}
Addon:SetDefaultModulePrototype(prototype)

---Has the module answer what is in its `answers`.
function prototype:StartAnswering()
    for name, answer in pairs(self.answers) do
        assert(unanswered[name], name)
        Addon[name] = answer
    end
    Addon:QueueRefresh()
end

---Leaves those questions to the addon again.
function prototype:StopAnswering()
    for name in pairs(self.answers) do
        Addon[name] = unanswered[name]
    end
    Addon:QueueRefresh()
end

---A setting changed. For a module that draws nothing itself: what shows it does it again.
function prototype:QueueUpdate()
    Addon:ApplySettings()
end

-- Waits for the end of a fight in which the profile changed.
---@type AceEvent-3.0
local waiting = {}
LibStub("AceEvent-3.0"):Embed(waiting)

---Whether there is anything to switch on for this character.
---@param module AddonModule
---@return boolean
function Addon.IsModuleUsable(module)
    return not module.paladinOnly or Addon.IsPaladin()
end

---Whether the profile has a module on; it is unless switched off.
---@param name string
---@return boolean
function Addon:IsModuleOn(name)
    local module = self:GetModule(name) --[[@as AddonModule]]
    return self.db.profile.modules[name] ~= false and self.IsModuleUsable(module)
end

---Switches a module on or off in the profile, and starts or stops it now.
---@param name string
---@param on boolean
function Addon:SetModuleOn(name, on)
    self.db.profile.modules[name] = on
    local module = self:GetModule(name) --[[@as AddonModule]]
    if self:IsModuleOn(name) then
        module:Enable()
    else
        module:Disable()
    end
end

---The texts of a dropdown of modes.
---@param modes string[]
---@param prefix string of their texts: L.<prefix>_<MODE>
---@return table<string, string>
function Addon.ModeTexts(modes, prefix)
    ---@type table<string, string>
    local names = {}
    for _, mode in ipairs(modes) do
        names[mode] = Addon.L[prefix .. "_" .. mode:upper()]
    end
    return names
end

---A setting of a module's profile by its own key in the options; an update of the module follows.
---@param module AddonModule
---@param option table an AceConfig option without get and set
---@return table
function Addon.ModuleSetting(module, option)
    ---@param info table AceConfig's info; its last entry is the option's key
    ---@return GameValue
    option.get = function(info)
        local profile = module.db.profile --[[@as table<string, GameValue>]]
        return profile[info[#info]]
    end
    ---@param info table
    ---@param value GameValue
    option.set = function(info, value)
        local profile = module.db.profile --[[@as table<string, GameValue>]]
        profile[info[#info]] = value
        module:QueueUpdate()
    end
    return option
end

---The same as a dropdown of modes.
---@param module AddonModule
---@param modes string[]
---@param prefix string of their texts: L.<prefix>_<MODE>
---@param option table an AceConfig option without type and values
---@return table
function Addon.ModuleChoice(module, modes, prefix, option)
    option.type, option.values, option.sorting = "select", Addon.ModeTexts(modes, prefix), modes
    return Addon.ModuleSetting(module, option)
end

---Moves the settings in a module's `moved` to its own profiles, all of them, from those of the module `movedFrom` or
---else the addon's.
---@param module AddonModule
local function TakeOver(module)
    local saved = Addon.db.sv --[[@as AddonSaved]]
    local from = module.movedFrom and (saved.namespaces or {})[module.movedFrom] or not module.movedFrom and saved
    for profile, old in pairs(from and from.profiles or {}) do
        for _, key in ipairs(module.moved or {}) do
            if old[key] ~= nil then
                local name = module:GetName()
                saved.namespaces = saved.namespaces or {}
                saved.namespaces[name] = saved.namespaces[name] or {}
                local own = saved.namespaces[name]
                own.profiles = own.profiles or {}
                own.profiles[profile] = own.profiles[profile] or {}
                own.profiles[profile][key], old[key] = old[key], nil
            end
        end
    end
end

---Gives every module its saved settings and its switch, before AceAddon starts those that are on.
function Addon:SetupModules()
    for _, module in ipairs(self.orderedModules) do
        local name = module:GetName()
        TakeOver(module)
        module.db = self.db:RegisterNamespace(name, module.defaults)
        module:SetEnabledState(self:IsModuleOn(name))
    end
    for _, change in ipairs({ "OnProfileChanged", "OnProfileCopied", "OnProfileReset" }) do
        self.db.RegisterCallback(self.modules, change, function()
            self:ApplyModuleStates()
        end)
    end
end

---Puts a module's settings back to how they start: those of the profile and of the character.
---@param module AddonModule
function Addon:ResetModule(module)
    -- Stopped first, so that it can put back what it changed elsewhere.
    module:Disable()
    module.db:ResetProfile()
    local char, defaults = module.db.char, module.defaults.char --[[@as table<string, table>?]]
    for key, value in pairs(defaults or {}) do
        char[key] = CopyTable(value)
    end
    if self:IsModuleOn(module:GetName()) then module:Enable() end
end

---After a profile change: stops every module, then starts those the new profile has on. Once a fight is
---over, as a module may have to put things back that the game locks in combat.
function Addon:ApplyModuleStates()
    if InCombatLockdown() then
        waiting:RegisterEvent("PLAYER_REGEN_ENABLED", function()
            self:ApplyModuleStates()
        end)
        return
    end
    waiting:UnregisterEvent("PLAYER_REGEN_ENABLED")
    for _, module in ipairs(self.orderedModules) do
        module:Disable()
    end
    for _, module in ipairs(self.orderedModules) do
        if self:IsModuleOn(module:GetName()) then module:Enable() end
    end
end
