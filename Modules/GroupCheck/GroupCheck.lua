local _, ns = ...

-- How the group does apart from the blessings, whatever your class: what other classes give, flasks and food,
-- boss mods and worn gear. This file is the module: its settings, when it looks, and its toast at a ready check.

---@type Addon
local Addon = ns
local L = Addon.L

-- When who has no flask or food shows: in a raid, always, or never.
Addon.SUPPLY_MODE_ORDER = { "raid", "always", "never" }
Addon.supplyModes = Addon.SelfKeyed(Addon.SUPPLY_MODE_ORDER)

---@type AddonGroupCheck
local M = Addon:NewModule("GroupCheck")
M.title, M.description = L.GROUP_CHECK, L.GROUP_CHECK_DESC
M.defaults = {
    profile = {
        others = true,
        supplies = Addon.supplyModes.raid,
        foodBehind = 25,
        barSupplies = false,
        bossMods = true,
        repairs = true,
        repairBelow = 30,
    },
}
M.moved = { "others", "supplies", "foodBehind", "barSupplies", "bossMods", "repairs", "repairBelow" }
M.answers = {}

local TICK = 5 -- seconds between two looks at whom to ask

---Whether the bar shows who has a flask and has eaten.
---@return boolean
function M.answers.SuppliesOnBar()
    return M.db.profile.barSupplies and Addon:GapOf("flask") ~= nil
end

Addon:AddReminder({
    key = "remind:others",
    solved = true,
    forGroup = true,
    ---@return boolean
    On = function()
        return M:IsEnabled()
    end,
    Due = function()
        if not Addon.AtReadyCheck() then return false end
        for _, gap in ipairs(Addon:Gaps()) do
            if #gap.missing > 0 then return true end
        end
        return false
    end,
    ---@param toast LibCheersToast
    Fill = function(toast)
        ---@type string[]
        local lines = {}
        local whispers = false
        toast.title, toast.hint = L.REMIND_OTHERS, nil
        for _, gap in ipairs(Addon:Gaps()) do
            if #gap.missing > 0 then
                lines[#lines + 1] = ("%s: %s"):format(Addon.OtherLabel(gap.key), Addon.SomeNames(gap.missing))
                toast.icon = toast.icon or Addon.GiftIcon(Addon.otherDefs[gap.key])
                whispers = whispers or gap.giver ~= nil and Addon:CanTellGap(gap)
            end
        end
        toast.text = table.concat(lines, "; ")
        if not whispers then return end
        toast.hint = L.REMIND_TANKS_HINT
        toast.OnClick = function()
            for _, gap in ipairs(Addon:Gaps()) do
                if gap.giver then Addon:TellGap(gap) end
            end
        end
    end,
})

function M:OnEnable()
    self:StartAnswering()
    self.StartBossMods()
    self:StartRepairs()
    self:RegisterEvent("CHAT_MSG_ADDON", "HearBossMod")
    self:RegisterEvent("READY_CHECK", function()
        self:AskBossMods(true)
    end)
    self:RegisterEvent("GROUP_ROSTER_UPDATE", function()
        if not IsInGroup() then self:Forget() end
    end)
    self.ticker = C_Timer.NewTicker(TICK, function()
        self:AskBossMods()
        self:AskRepairs()
    end)
    -- Flasks and food are judged as they are read.
    Addon:ReadAllBuffs()
end

function M:OnDisable()
    self:StopAnswering()
    self:StopRepairs()
    self.ticker:Cancel()
    self:Forget()
    Addon:ReadAllBuffs()
end

---Of the next group nothing is known yet.
function M:Forget()
    self.ForgetBossMods()
    self.ForgetRepairs()
end

function M:GetOptions()
    ---@param option table
    ---@return table
    local function Setting(option)
        return Addon.ModuleSetting(self, option)
    end
    return {
        args = {
            others = Setting({ type = "toggle", name = L.OTHERS, desc = L.OTHERS_DESC, order = 1, width = "full" }),
            bossMods = Setting({
                type = "toggle",
                name = L.BOSS_MODS,
                desc = L.BOSS_MODS_DESC,
                order = 2,
                width = "full",
            }),
            -- Wide enough to leave no room for a third beside its limit.
            repairs = Setting({
                type = "toggle",
                name = L.REPAIRS,
                desc = L.REPAIRS_DESC,
                order = 3,
                width = 1.5,
            }),
            repairBelow = Setting({
                type = "range",
                name = L.REPAIR_BELOW,
                desc = L.REPAIR_BELOW_DESC,
                order = 4,
                min = 5,
                max = 95,
                step = 5,
                ---@return boolean
                disabled = function()
                    return not M.db.profile.repairs
                end,
            }),
            supplies = Addon.ModuleChoice(self, Addon.SUPPLY_MODE_ORDER, "SUPPLY_MODE", {
                name = L.SUPPLIES,
                desc = L.SUPPLIES_DESC,
                order = 5,
            }),
            foodBehind = Setting({
                type = "range",
                name = L.FOOD_BEHIND,
                ---@return string
                desc = function()
                    local level = UnitLevel("player")
                    return L.FOOD_BEHIND_DESC:format(level, math.max(1, level - M.db.profile.foodBehind))
                end,
                order = 6,
                min = 5,
                max = 60,
                step = 5,
                ---@return boolean
                disabled = function()
                    return M.db.profile.supplies == Addon.supplyModes.never
                end,
            }),
            barSupplies = Setting({
                type = "toggle",
                name = L.BAR_SUPPLIES,
                desc = L.BAR_SUPPLIES_DESC,
                order = 7,
                width = "full",
                -- Only that look of the bar has room for them.
                ---@return boolean
                hidden = function()
                    return not Addon.IsPaladin() or Addon.db.profile.barLook ~= Addon.barLooks.complete
                end,
                ---@return boolean
                disabled = function()
                    return M.db.profile.supplies == Addon.supplyModes.never
                end,
            }),
        },
    }
end
