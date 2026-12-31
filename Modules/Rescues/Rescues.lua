local _, ns = ...

-- A small list of the group's paladins: who has Lay on Hands and Divine Intervention ready, and how long until the
-- others do. What is known comes from Core\Rescues.lua. No click does anything on it, so the list may come, go and
-- change in a fight; the button that casts is apart, in Intervene.lua.

---@type Addon
local Addon = ns
local L, Skin = Addon.L, Addon.Skin

---@type AddonRescues
local M = Addon:NewModule("Rescues")
M.title, M.description = L.RESCUES, L.RESCUES_DESC

-- When it shows: in a raid or in any group, if there is another paladin, or always.
M.SHOW_ORDER = { "raid", "group", "always" }
M.showModes = Addon.SelfKeyed(M.SHOW_ORDER)
M.defaults = { profile = { show = M.showModes.raid, announce = false, readyToast = true, scale = 1, x = 500, y = 200 } }
M.rows = {}

local ICON, ROW, GAP, EDGE = 16, 18, 4, 5
local TIME_WIDTH, NAME_WIDTH = 28, 90
local WIDTH = 2 * EDGE + #Addon.RESCUE_ORDER * (ICON + GAP + TIME_WIDTH) + NAME_WIDTH
local UNKNOWN_ALPHA = 0.35
-- The preview's paladins, with the seconds left of each.
local EXAMPLES = { { name = "Aldo", 0, 0 }, { name = "Bryn", 740, 0 }, { name = "Cass", 0, 2900 } }

---@param index number
---@return AddonRescueRow
local function Row(index)
    local row = M.rows[index]
    if row then return row end
    row = CreateFrame("Frame", nil, M.frame) --[[@as AddonRescueRow]]
    row:SetSize(WIDTH - 2 * EDGE, ROW)
    row:SetPoint("TOPLEFT", EDGE, -EDGE - (index - 1) * ROW)
    row.cells = {}
    local x = 0
    for place, key in ipairs(Addon.RESCUE_ORDER) do
        local icon = row:CreateTexture(nil, "ARTWORK")
        icon:SetSize(ICON, ICON)
        icon:SetPoint("LEFT", x, 0)
        icon:SetTexture(C_Spell.GetSpellTexture(Addon.rescueSpells[key][1]))
        Skin.Crop(icon)
        local time = Skin.Text(row)
        time:SetPoint("LEFT", icon, "RIGHT", GAP, 0)
        row.cells[place] = { icon = icon, time = time }
        x = x + ICON + GAP + TIME_WIDTH
    end
    row.name = Skin.Text(row)
    row.name:SetPoint("LEFT", x, 0)
    row.name:SetWidth(NAME_WIDTH)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)
    M.rows[index] = row
    return row
end

---@param cell AddonRescueCell
---@param left number? seconds; nil when nobody knows
local function Fill(cell, left)
    cell.icon:SetDesaturated(left ~= 0)
    cell.icon:SetAlpha(left == 0 and 1 or UNKNOWN_ALPHA)
    cell.time:SetText(left == 0 and "" or left and Addon.TimeLeft(GetTime() + left) or "?")
end

---Writes the rows.
---@return number count
local function FillRows()
    if M.previewing then
        for index, example in ipairs(EXAMPLES) do
            local row = Row(index)
            row.name:SetText(example.name)
            for place, cell in ipairs(row.cells) do
                Fill(cell, example[place])
            end
        end
        return #EXAMPLES
    end
    local names = Addon.plan:Names()
    for index, name in ipairs(names) do
        local row, paladin = Row(index), Addon.plan.paladins[name]
        row.name:SetText(Addon.ShortName(name))
        for place, cell in ipairs(row.cells) do
            Fill(cell, Addon.RescueLeft(paladin, Addon.RESCUE_ORDER[place]))
        end
    end
    return #names
end

---Whether there is something to show now.
---@return boolean
local function Wanted()
    if M.previewing then return true end
    local names, show = Addon.plan:Names(), M.db.profile.show
    if show == M.showModes.always then return #names > 0 end
    if not IsInGroup() or show == M.showModes.raid and not IsInRaid() then return false end
    return #names > (Addon.me and 1 or 0)
end

---Puts the list where the settings say, by the middle of its upper edge: it grows down.
local function Place()
    local profile = M.db.profile
    local scale = profile.scale
    M.frame:SetScale(scale)
    M.frame:ClearAllPoints()
    M.frame:SetPoint("TOP", UIParent, "CENTER", profile.x / scale, profile.y / scale)
end

---Let go: the settings follow.
---@param frame Frame
local function Dropped(frame)
    frame:StopMovingOrSizing()
    local profile = M.db.profile
    local scale = profile.scale
    profile.x = (frame:GetLeft() + frame:GetRight()) / 2 * scale - UIParent:GetWidth() / 2
    profile.y = frame:GetTop() * scale - UIParent:GetHeight() / 2
    Place()
    LibStub("AceConfigRegistry-3.0"):NotifyChange(Addon.NAME)
end

---@return Frame
local function NewFrame()
    local frame = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    Skin.Panel(frame)
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", Dropped)
    return frame
end

---Shows who has what now.
function M:UpdateRescues()
    local shown = self:IsEnabled() and Wanted()
    self.frame:SetShown(shown)
    if not shown then return end
    local count = FillRows()
    for index, row in ipairs(self.rows) do
        row:SetShown(index <= count)
    end
    self.frame:SetSize(WIDTH, count * ROW + 2 * EDGE)
end

local runs = false -- whether your Lay on Hands was on cooldown at the last look

---Says that your Lay on Hands is ready again.
function M:CheckReady()
    local left = Addon.me and Addon.RescueLeft(Addon.me, "layOnHands")
    if not left then return end
    local spell = Addon.rescueSpells.layOnHands[1]
    if runs and left == 0 and self.db.profile.readyToast then
        Addon:ToastNews({
            key = "rescue",
            title = L.RESCUE_READY:format(C_Spell.GetSpellName(spell) or ""),
            icon = C_Spell.GetSpellTexture(spell),
        })
    end
    runs = left > 0
end

---A setting changed.
function M:QueueUpdate()
    if not self.frame then return end
    Place()
    self:UpdateRescues()
end

---@param on boolean
function M:SetPreview(on)
    self.previewing = on
    self.frame:EnableMouse(on)
    self:UpdateRescues()
end

function M:OnEnable()
    self.frame = self.frame or NewFrame()
    Place()
    self:SetPreview(false)
    self:AimIntervene()
    self:AimEscape()
    self:SetupResurrect()
    self:RegisterMessage(Addon.messages.coverageChanged, function()
        self:UpdateRescues()
        self:AimIntervene()
        self:AimEscape()
        self:CheckReady()
    end)
    self:RegisterEvent("PLAYER_REGEN_ENABLED", function()
        self:AimIntervene()
        self:AimEscape()
        self:SetupResurrect()
    end)
    self:RegisterEvent("PLAYER_REGEN_DISABLED", function()
        if self.previewing then self:SetPreview(false) end
        self:AimEscape()
    end)
    self.ticker = C_Timer.NewTicker(1, function()
        if self.frame:IsShown() then self:UpdateRescues() end
    end)
end

function M:OnDisable()
    self.ticker:Cancel()
    self:SetPreview(false)
    self:AimIntervene()
    self:AimEscape()
end
