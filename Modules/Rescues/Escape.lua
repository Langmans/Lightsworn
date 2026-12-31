local _, ns = ...

-- The button for the way home: Divine Shield, and with the next press Hearthstone. A macro made before the fight, as the
-- game lets nothing change in one. While Hearthstone is not to be used there is none, so that no shield is wasted.

---@type Addon
local Addon = ns
local M = Addon:GetModule("Rescues") --[[@as AddonRescues]]
local L = Addon.L

M.ESCAPE_COMMAND = "CLICK " .. Addon.Global("Escape") .. ":LeftButton"
_G["BINDING_NAME_" .. M.ESCAPE_COMMAND] = L.ESCAPE

local SHIELD = { 642, 1020 } -- 10 and 12 seconds
local HEARTHSTONE = 6948
local GLOBAL_COOLDOWN = 1.5
-- Seconds after a press until it begins with the shield again: as long as that lasts, and a bit.
local MACRO = "/castsequence reset=15 %s, item:" .. HEARTHSTONE

local readyAt = 0 -- when Hearthstone can be used, as last read

---Whether you have the shield at all.
---@return boolean
function M.CanEscape()
    return Addon.HighestKnown(SHIELD) ~= nil
end

---Why there is no way home now; nil when there is.
---@return string?
local function Obstacle()
    if C_Item.GetItemCount(HEARTHSTONE) == 0 then return L.ESCAPE_NO_STONE end
    local start, duration = C_Container.GetItemCooldown(HEARTHSTONE)
    -- In a fight the game may hide it: then what was read before it stays.
    if Addon.Readable(start) and Addon.Readable(duration) then
        readyAt = duration > GLOBAL_COOLDOWN and start + duration or 0
    end
    return readyAt > GetTime() and L.ESCAPE_WAIT:format(Addon.TimeLeft(readyAt)) or nil
end

---The line that casts, when it can be used.
---@return string?
local function Line()
    local spell = M:IsEnabled() and M.CanEscape() and not Obstacle() and C_Spell.GetSpellName(SHIELD[1])
    return spell and MACRO:format(spell) or nil
end

M.escapeMacro = Addon.NewMacro({
    name = "Home",
    head = "#showtooltip item:" .. HEARTHSTONE, -- so the action button shows its cooldown
    ---@param line string
    ---@return boolean
    Ours = function(line)
        return line:find("^/castsequence .*item:" .. HEARTHSTONE) ~= nil
    end,
    ---@return string|false|nil
    Text = function()
        -- Another character may share the macro, and have the shield.
        if not M.CanEscape() then return false end
        return Line()
    end,
})

---Shown, or the game would not click it, but without a size.
---@return Button
local function NewButton()
    local button = CreateFrame("Button", Addon.Global("Escape"), UIParent, "SecureActionButtonTemplate") --[[@as Button]]
    button:RegisterForClicks("AnyUp", "AnyDown")
    button:SetAttribute("type", "macro")
    ---@param _ Button
    ---@param _mouse string
    ---@param down boolean
    button:SetScript("PreClick", function(_, _mouse, down)
        M:AimEscape()
        local why = down and M:IsEnabled() and Obstacle()
        if why then Addon:Print(why) end
    end)
    return button
end

---Puts the macro in the button, or takes it out. In a fight it waits for the end.
function M:AimEscape()
    if InCombatLockdown() or not self.escape and not self.CanEscape() then return end
    self.escape = self.escape or NewButton()
    self.escape:SetAttribute("macrotext", Line())
    self.escapeMacro:Update()
end

---Where it takes you, and whether the shield lasts that long.
---@return string
function M.HomeText()
    local text = L.ESCAPE_HOME:format(GetBindLocation() or "?")
    if Addon.HighestKnown(SHIELD) == SHIELD[1] then text = text .. " " .. L.ESCAPE_SHORT end
    return text
end
