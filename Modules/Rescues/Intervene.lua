local _, ns = ...

-- The button that casts Divine Intervention on who can bring the group back. In a fight the game lets no addon change
-- whom a button casts on, so the choice is a macro made before it: the players who can resurrect, of whom the game
-- takes the first who is alive. A macro cannot ask who is in range.

---@type Addon
local Addon = ns
local M = Addon:GetModule("Rescues") --[[@as AddonRescues]]

M.INTERVENE_COMMAND = "CLICK " .. Addon.Global("Intervene") .. ":LeftButton"
_G["BINDING_NAME_" .. M.INTERVENE_COMMAND] = Addon.L.RESCUES_INTERVENE

local INTERVENTION = Addon.rescueSpells.divineIntervention[1]
local MAX_MACRO = 255 -- bytes the game takes
-- Who can resurrect: the best first, and from which level. On Era a druid only has Rebirth, once per half hour.
local RAISERS = {
    { class = "PRIEST", level = 10 },
    { class = "SHAMAN", level = 12 },
    { class = "PALADIN", level = 12 },
    { class = "DRUID", level = Addon.isEra and 20 or 12 },
}

---@type string[]
local units, names = {}, {}

---Where a player comes among who can resurrect: 1 is best.
---@param member AddonMember
---@return number? rank nil when they can't
function M.RaiserRank(member)
    for rank, raiser in ipairs(RAISERS) do
        if member.class == raiser.class and member.level >= raiser.level then return rank end
    end
end

---Finds who can resurrect, but for you and who is offline: their units and names, the best first.
local function FindRaisers()
    wipe(units)
    wipe(names)
    for rank in ipairs(RAISERS) do
        for _, member in ipairs(Addon.members) do
            if M.RaiserRank(member) == rank and member.online and member.name ~= Addon.player then
                units[#units + 1] = member.unit
                names[#names + 1] = Addon.ShortName(member.name)
            end
        end
    end
end

function M:Raisers()
    FindRaisers()
    return names
end

---The macro for those: as many as fit.
---@param room number how many bytes there are
---@return string? macro nil when there is nobody, or you don't have the spell
local function Macro(room)
    local spell = C_SpellBook.IsSpellKnown(INTERVENTION) and C_Spell.GetSpellName(INTERVENTION)
    if not spell or not units[1] then return nil end
    local macro = "/cast "
    for _, unit in ipairs(units) do
        local longer = ("%s[@%s,help,nodead]"):format(macro, unit)
        if #longer + 1 + #spell > room then break end
        macro = longer
    end
    return macro .. " " .. spell
end

M.interveneMacro = Addon.NewMacro({
    name = "DI",
    ---@return string
    head = function()
        return "#showtooltip " .. C_Spell.GetSpellName(INTERVENTION)
    end,
    ---@param line string
    ---@return boolean
    Ours = function(line)
        return line:find("^/cast %[@") ~= nil
    end,
    ---@param room number
    ---@return string|false|nil
    Text = function(room)
        -- Another character may share the macro, and have the spell.
        if not C_SpellBook.IsSpellKnown(INTERVENTION) then return false end
        FindRaisers()
        return Macro(room)
    end,
})

---Shown, or the game would not click it, but without a size.
---@return Button
local function NewButton()
    local button = CreateFrame("Button", Addon.Global("Intervene"), UIParent, "SecureActionButtonTemplate") --[[@as Button]]
    button:RegisterForClicks("AnyUp", "AnyDown")
    button:SetAttribute("type", "macro")
    return button
end

---Puts the players of now in the button. In a fight it waits for the end.
function M:AimIntervene()
    if InCombatLockdown() or not Addon.IsPaladin() then return end
    self.intervene = self.intervene or NewButton()
    FindRaisers()
    self.intervene:SetAttribute("macrotext", self:IsEnabled() and Macro(MAX_MACRO) or nil)
    self.interveneMacro:Update()
end
