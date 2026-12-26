local _, ns = ...

-- Who has something you can take off with Cleanse or Purify, on WoW: Forever. In combat the game hides debuffs from
-- addons and lets none change on whom a button casts. So every player has a square of their own, made before the
-- fight: the game draws a debuff of the right type on it, and a click casts on that player. The addon never knows
-- whether there is one. Whose square is there, and when they all show, the game follows by itself too.

---@type Addon
local Addon = ns
local L, Skin = Addon.L, Addon.Skin

---@type AddonDispels
local M = Addon:NewModule("Dispels")
M.title, M.description = L.DISPELS, L.DISPELS_DESC
M.paladinOnly = true

-- When the squares show: in a group, also on your own, or only in combat.
M.SHOW_ORDER = { "group", "always", "combat" }
M.showModes = Addon.SelfKeyed(M.SHOW_ORDER)
-- Whose there are in a raid: everyone's, those of your own raid group, or none.
M.RAID_ORDER = { "all", "own", "never" }
M.raidModes = Addon.SelfKeyed(M.RAID_ORDER)

M.defaults = {
    profile = {
        show = M.showModes.group,
        raid = M.raidModes.all,
        size = 34,
        perRow = 5,
        empty = true, -- whether a square shows without a debuff
        x = -350, -- beside your character, with room below for a whole raid
        y = 100,
    },
}

-- The best one first, with the types of debuff it takes off as the game calls them.
---@type AddonDispelSpell[]
local SPELLS = {
    { id = 4987, types = { Magic = true, Poison = true, Disease = true } }, -- Cleanse
    { id = 1152, types = { Poison = true, Disease = true } }, -- Purify
}
-- For the game to show them by, in the words of its macros.
---@type table<string, string>
local CONDITIONS = {
    [M.showModes.group] = "[group] show; hide",
    [M.showModes.always] = "show",
    [M.showModes.combat] = "[combat] show; hide",
}
local PARTY, RAID = { "player" }, {} ---@type string[], string[]
for index = 1, 4 do
    PARTY[index + 1] = "party" .. index
end
for index = 1, 40 do
    RAID[index] = "raid" .. index
end

local UPDATE_DELAY = 0.2 -- seconds to gather a burst of changes into one update
local GAP = 4
local NAME_FONT, NAME_HEIGHT = 10, 12
local BORDER = 2 -- in the colour of the debuff's type
local ABOVE = 3 -- frame levels, as ElvUI's border lies above its box
-- The preview's debuffs, on the first squares.
local EXAMPLES = { "Interface\\Icons\\Spell_Nature_CorrosiveBreath", "Interface\\Icons\\Spell_Shadow_ShadowWordPain" }

---@type AddonDispelSquare[]
M.shown = {}
---@type table<string, AddonDispelSquare>
M.squares = {}

---@return AddonDispelSpell?
local function Known()
    for _, spell in ipairs(SPELLS) do
        if C_SpellBook.IsSpellKnown(spell.id) then return spell end
    end
end

---The units with a square now, whether or not somebody is there: they may come in a fight.
---@return string[]
local function Units()
    if not IsInRaid() then return PARTY end
    if M.db.profile.raid ~= M.raidModes.own then return RAID end
    local _, _, own = GetRaidRosterInfo(UnitInRaid("player") --[[@as number]])
    ---@type string[]
    local units = {}
    for index, unit in ipairs(RAID) do
        local _, _, subgroup = GetRaidRosterInfo(index)
        if subgroup == own then units[#units + 1] = unit end
    end
    return units
end

---The game's container on a square: a debuff of these types, in a border of its type's colour.
---@param square AddonDispelSquare
---@param types table<string, boolean>
---@return AddonAuraContainer
local function Container(square, types)
    local button = square.button
    local container = CreateFrame("AuraContainer", nil, button, "CustomAuraContainerTemplate") --[[@as AddonAuraContainer]]
    container:SetAllPoints(button)
    container:SetFrameLevel(button:GetFrameLevel() + ABOVE)
    container:EnableMouse(false) -- the click is for the square
    container:SetEditModePreviewEnabled(false)
    container:SetUnit(square.unit)
    container:AddAuraSlot("dispel", "HARMFUL", {
        candidateFilters = { includeDispelTypes = types },
        ---@param aura AddonAuraButton
        initializeFrame = function(aura)
            aura:SetAllPoints(container)
            aura:EnableMouse(false)
            local border = aura:CreateTexture(nil, "BACKGROUND")
            border:SetAllPoints(aura)
            border:SetColorTexture(1, 1, 1, 1)
            aura:AddDispelTypeTexture(border, {
                style = Enum.CustomAuraButtonDispelTypeTextureStyle.PreserveAsset,
                showWhenHarmful = true,
            })
            local icon = aura:CreateTexture(nil, "ARTWORK")
            icon:SetPoint("TOPLEFT", BORDER, -BORDER)
            icon:SetPoint("BOTTOMRIGHT", -BORDER, BORDER)
            Skin.Crop(icon)
            aura:SetIcon(icon)
        end,
    })
    return container
end

---@param unit string
---@return AddonDispelSquare
local function NewSquare(unit)
    local button = CreateFrame("Button", nil, M.frame, "SecureActionButtonTemplate") --[[@as Button]]
    button:RegisterForClicks("AnyUp", "AnyDown") -- on press or release, as the game's own setting says
    button:SetAttribute("type", "spell")
    button:SetAttribute("unit", unit)
    local back = CreateFrame("Frame", nil, button, "BackdropTemplate")
    back:SetAllPoints(button)
    Skin.Box(back)
    local name = Skin.Text(back, NAME_FONT)
    name:SetPoint("TOP", back, "BOTTOM", 0, -1)
    local example = back:CreateTexture(nil, "ARTWORK")
    example:SetPoint("TOPLEFT", BORDER, -BORDER)
    example:SetPoint("BOTTOMRIGHT", -BORDER, BORDER)
    Skin.Crop(example)
    return { unit = unit, button = button, back = back, name = name, example = example }
end

---Has the game look for what this spell takes off. A slot can't be changed, so for other types there is another.
---@param square AddonDispelSquare
---@param spell AddonDispelSpell
local function Watch(square, spell)
    if square.spell ~= spell then
        if square.container then square.container:SetEnabled(false) end
        square.button:SetAttribute("spell", spell.id)
        -- What a patch changes about the containers must not take the rest of the addon along.
        local ok, made = pcall(Container, square, spell.types)
        if not ok then Addon.Log("dispels", tostring(made), "not drawn") end
        square.spell, square.container = spell, ok and made or nil
    end
    if square.container then
        square.container:SetEnabled(true)
        square.container:UpdateAllAuras()
    end
end

---Puts a square away: raid1 is no one's in a party, but party1 is still somebody in a raid.
---@param square AddonDispelSquare
local function Retire(square)
    UnregisterUnitWatch(square.button)
    square.button:Hide()
    if square.container then square.container:SetEnabled(false) end
end

---Writes under each square whose it is.
local function ShowNames()
    for _, square in ipairs(M.shown) do
        local name, _, class = Addon.FullName(square.unit), UnitClass(square.unit)
        ---@diagnostic disable-next-line: secret-table-key
        local color = Addon.Readable(class) and RAID_CLASS_COLORS[class] or HIGHLIGHT_FONT_COLOR
        square.name:SetText(name and Addon.ShortName(name) or "")
        square.name:SetTextColor(color.r, color.g, color.b)
    end
end

---What the game goes by to show all squares or none.
---@param spell AddonDispelSpell?
---@return string
local function Conditions(spell)
    if not spell or not M:IsEnabled() then return "hide" end
    if M.previewing then return "show" end
    local profile = M.db.profile
    local conditions = CONDITIONS[profile.show]
    return profile.raid == M.raidModes.never and "[group:raid] hide; " .. conditions or conditions
end

---Puts the squares in rows, the first ones on top.
local function LayOut()
    local profile, frame = M.db.profile, M.frame
    local size, columns = profile.size, math.min(profile.perRow, math.max(#M.shown, 1))
    local rows = math.ceil(#M.shown / columns)
    frame:SetSize(columns * (size + GAP) - GAP, math.max(rows, 1) * (size + NAME_HEIGHT + GAP) - GAP)
    frame:SetClampedToScreen(true)
    frame:ClearAllPoints()
    frame:SetPoint("TOP", UIParent, "CENTER", profile.x, profile.y)
    for index, square in ipairs(M.shown) do
        local column, row = (index - 1) % columns, math.floor((index - 1) / columns)
        local button = square.button
        button:SetSize(size, size)
        button:ClearAllPoints()
        button:SetPoint("TOPLEFT", frame, "TOPLEFT", column * (size + GAP), -row * (size + NAME_HEIGHT + GAP))
        square.name:SetWidth(size + GAP)
        square.back:SetShown(profile.empty or M.previewing)
        square.example:SetTexture(EXAMPLES[index])
        square.example:SetShown(M.previewing and EXAMPLES[index] ~= nil)
    end
end

---Brings the squares in line with your spells, the group and the settings. In a fight the game has them locked: then
---once it is over.
function M:Arrange()
    self.late = InCombatLockdown()
    if self.late then return end
    self.frame = self.frame or CreateFrame("Frame", nil, UIParent)
    local spell = self:IsEnabled() and Known() or nil
    for _, square in ipairs(self.shown) do
        Retire(square)
    end
    wipe(self.shown)
    for _, unit in ipairs(spell and Units() or {}) do
        local square = self.squares[unit] or NewSquare(unit)
        self.squares[unit] = square
        self.shown[#self.shown + 1] = square
        Watch(square, spell --[[@as AddonDispelSpell]])
        if self.previewing then
            square.button:Show()
        else
            RegisterUnitWatch(square.button)
        end
    end
    LayOut()
    ShowNames()
    RegisterStateDriver(self.frame, "visibility", Conditions(spell))
end

function M:QueueUpdate()
    Addon.Soon(self --[[@as Addon]], "Arrange", UPDATE_DELAY)
end

---@param on boolean
function M:SetPreview(on)
    self.previewing = on
    self:Arrange()
end

function M:OnEnable()
    self.previewing = false
    self:RegisterEvent("SPELLS_CHANGED", "QueueUpdate")
    self:RegisterEvent("PLAYER_REGEN_ENABLED", "OnPeace")
    self:RegisterEvent("PLAYER_REGEN_DISABLED", "OnFight")
    self:RegisterEvent("GROUP_ROSTER_UPDATE", "OnRoster")
    self:RegisterEvent("UNIT_NAME_UPDATE", ShowNames)
    self:Arrange()
end

function M:OnDisable()
    self.previewing = false
    self:Arrange()
end

---Just before the game locks the squares.
function M:OnFight()
    if self.previewing then self:SetPreview(false) end
end

function M:OnPeace()
    if self.late then self:Arrange() end
end

---Somebody else may be behind the same unit now, in a fight too.
function M:OnRoster()
    ShowNames()
    for _, square in ipairs(self.shown) do
        if square.container then square.container:UpdateAllAuras() end
    end
    self:QueueUpdate()
end
