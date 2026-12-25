local _, ns = ...

-- What the window and the bar share: names, icons and colours for what is in the plan, how a player
-- does in a cell, and the cells' tooltip.

---@type Addon
local Addon = ns
local L = Addon.L
local status = Addon.status

-- A cell's fill by how it is doing.
---@type table<string, number[]>
Addon.STATUS_COLORS = {
    [status.none] = { 0, 0, 0, 0 },
    [status.extra] = { 0.15, 0.65, 0.2, 0.2 },
    [status.unknown] = { 0.45, 0.45, 0.45, 0.55 },
    [status.missing] = { 0.8, 0.15, 0.1, 0.65 },
    [status.some] = { 0.85, 0.65, 0.1, 0.6 },
    [status.good] = { 0.15, 0.65, 0.2, 0.55 },
}

-- The paladins' colours, by their place in the alphabet, so everyone sees the same ones.
local PALADIN_COLORS = {
    { 0.96, 0.55, 0.73 },
    { 0.4, 0.78, 1 },
    { 1, 0.82, 0.3 },
    { 0.55, 0.9, 0.55 },
    { 0.78, 0.62, 1 },
    { 1, 0.6, 0.35 },
    { 0.45, 0.9, 0.85 },
    { 0.85, 0.85, 0.85 },
}

-- The icons, in the tutorial and the guide, of what has no spell of its own.
Addon.ICONS = {
    window = "Interface\\Icons\\INV_Misc_Book_09",
    group = "Interface\\Icons\\INV_Misc_GroupLooking",
    key = "Interface\\Icons\\INV_Misc_Key_03",
    chat = "Interface\\Icons\\INV_Misc_Note_01",
    place = "Interface\\Icons\\INV_Misc_Map_01",
    letter = "Interface\\Icons\\INV_Letter_15",
}

local CLASS_ICONS = "Interface\\TargetingFrame\\UI-Classes-Circles"
local PET_ICON = "Interface\\Icons\\Ability_Hunter_BeastCall"
local GREY = { 0.6, 0.6, 0.6 }
local MOST_NAMES = 5 -- in one line

-- A key's name made short as ElvUI's action bars do it, in this order: CTRL-ALT-SHIFT-BUTTON4 is CASM4.
local SHORT_KEYS = {
    { "SHIFT%-", "S" },
    { "ALT%-", "A" },
    { "CTRL%-", "C" },
    { "META%-", "M" },
    { "BUTTON", "M" },
    { "MOUSEWHEELUP", "MwU" },
    { "MOUSEWHEELDOWN", "MwD" },
    { "NUMPAD", "N" },
    { "PAGEUP", "PU" },
    { "PAGEDOWN", "PD" },
    { "SPACE", "SpB" },
    { "INSERT", "Ins" },
    { "HOME", "Hm" },
    { "DELETE", "Del" },
    { "NDIVIDE", "N/" },
    { "NMULTIPLY", "N*" },
    { "NMINUS", "N-" },
    { "NPLUS", "N+" },
    { "NEQUALS", "N=" },
}

---A bound key's name, short enough for a key's cap or an icon.
---@param key string? as GetBindingKey gives it
---@return string
function Addon.ShortKey(key)
    key = key or ""
    for _, short in ipairs(SHORT_KEYS) do
        key = key:gsub(short[1], short[2])
    end
    return key
end

---@param class string
---@return string
function Addon.ClassName(class)
    return class == Addon.PET and PETS or LOCALIZED_CLASS_NAMES_MALE[class] --[[@as string]]
end

---Puts a class's icon in a texture.
---@param texture Texture
---@param class string
function Addon.SetClassIcon(texture, class)
    local coords = CLASS_ICON_TCOORDS[class] --[[@as number[]?]]
    texture:SetTexture(coords and CLASS_ICONS or PET_ICON)
    if coords then
        texture:SetTexCoord(coords[1], coords[2], coords[3], coords[4])
    else
        Addon.Skin.Crop(texture)
    end
end

---A blessing's name without its "Blessing of".
---@param key string
---@return string
function Addon.BlessingName(key)
    return L["BLESSING_" .. key:upper()]
end

---The short name of what another class gives.
---@param key string
---@return string
function Addon.OtherLabel(key)
    return L["OTHER_" .. key:upper()]
end

---@param gift AddonGift|AddonOther
---@return string|number|nil
function Addon.GiftIcon(gift)
    return gift.icon or (C_Spell.GetSpellTexture(gift.ranks[1]))
end

---A class's icon and, in its colour, its name or the given text.
---@param class string
---@param text string?
---@return string
function Addon.ClassTag(class, text)
    local name = text or Addon.ClassName(class)
    local coords = CLASS_ICON_TCOORDS[class] --[[@as number[]?]]
    local color = RAID_CLASS_COLORS[class] --[[@as {r: number, g: number, b: number}?]]
    if not coords or not color then return name end
    local left, right, top, bottom = coords[1] * 256, coords[2] * 256, coords[3] * 256, coords[4] * 256
    return ("|T%s:18:18:0:-2:256:256:%d:%d:%d:%d|t |cff%02x%02x%02x%s|r"):format(
        CLASS_ICONS,
        left,
        right,
        top,
        bottom,
        color.r * 255,
        color.g * 255,
        color.b * 255,
        name
    )
end

---A text with an icon of its own height before it, a little lower than the game puts it: in line with the
---letters.
---@param icon string|number|nil
---@param text string
---@return string
function Addon.WithIcon(icon, text)
    return ("|T%s:14:14:0:-2:64:64:5:59:5:59|t %s"):format(icon or 134400, text)
end

---An aura's own name.
---@param key string
---@return string
function Addon.AuraName(key)
    return C_Spell.GetSpellName(Addon.auraDefs[key].ranks[1]) or key
end

---A name as short as the cells have room for: without the surname or realm.
---@param name string
---@return string
function Addon.ShortName(name)
    return name:match("^[^ %-]+") or name
end

---Names in one line, the last of many as a number: "Ana, Bo, +2".
---@param names string[]
---@return string
function Addon.SomeNames(names)
    local text = table.concat(names, ", ", 1, math.min(#names, MOST_NAMES))
    return #names > MOST_NAMES and ("%s, +%d"):format(text, #names - MOST_NAMES) or text
end

---@param name string
---@return number[]
function Addon.PaladinColor(name)
    local place = 1
    for index, other in ipairs(Addon.plan:Names()) do
        if other == name then place = index end
    end
    return PALADIN_COLORS[(place - 1) % #PALADIN_COLORS + 1]
end

---Time left in one short word: "14m", "45s".
---@param expires number
---@return string
function Addon.TimeLeft(expires)
    local seconds = math.max(0, expires - GetTime())
    if seconds >= 60 then return ("%dm"):format(seconds / 60) end
    return ("%ds"):format(seconds)
end

---The short text of a cell: who is short, else the time until the first runs out; "+1" for who has it
---though nobody should.
---@param cell AddonCount
---@return string
function Addon.CellText(cell)
    if cell.status == status.extra then return ("+%d"):format(cell.extra) end
    if cell.total == 0 then return "" end
    if cell.status == status.good and cell.expires then return Addon.TimeLeft(cell.expires) end
    return ("%d/%d"):format(cell.have, cell.total)
end

---The paladin who should give a player this blessing.
---@param member AddonMember
---@param key string
---@return string? name
function Addon.Giver(member, key)
    for _, name in ipairs(Addon.plan:Names()) do
        if Addon.plan.BlessingFor(Addon.plan.paladins[name], member) == key then return name end
    end
    return nil
end

---How one player is doing with a blessing, as a cell does. none also when nobody can give it now.
---@param member AddonMember
---@param key string
---@param giver string?
---@return string status
---@return number? expires nil without an end
function Addon.MemberStatus(member, key, giver)
    if not member.online or member.dead then return status.none end
    local buffs = Addon.buffs[member.name]
    local has = Addon.Coverage.Has(buffs, key, GetTime())
    if not has then
        if not giver then return status.none end
        return has == nil and status.unknown or status.missing
    end
    local expires = buffs[key]
    return giver and status.good or status.extra, expires > 0 and expires or nil
end

---A player's state in words.
---@param member AddonMember
---@param key string
---@param giver string?
---@return string
local function StateText(member, key, giver)
    if not member.online then return L.STATE_OFFLINE end
    if member.dead then return L.STATE_DEAD end
    local state, expires = Addon.MemberStatus(member, key, giver)
    if state == status.unknown then return L.STATE_UNKNOWN end
    if state == status.missing then
        local camp = Addon.camp[member.name]
        return camp and camp[key] and L.STATE_CAMP or L.STATE_MISSING
    end
    return expires and Addon.TimeLeft(expires) or L.STATE_HAS
end

-- How wide a tooltip may come out, to tell whether it fits right of the window.
local TOOLTIP_ROOM = 320

---The window when a frame is in it.
---@param frame Frame?
---@return Frame?
local function InWindow(frame)
    local window = Addon.window and Addon.window.frame
    while frame and frame ~= window do
        frame = frame:GetParent()
    end
    return frame
end

---Opens the tooltip with a title: beside the window for what is in it, so it covers none of its squares,
---to its right unless that runs off the screen; beside the frame itself for anything else.
---@param owner Frame
---@param title string
function Addon.OpenTooltip(owner, title)
    local window = InWindow(owner)
    if window then
        GameTooltip:SetOwner(owner, "ANCHOR_NONE")
        GameTooltip:ClearAllPoints()
        if window:GetRight() + TOOLTIP_ROOM > UIParent:GetWidth() then
            GameTooltip:SetPoint("TOPRIGHT", window, "TOPLEFT", -4, 0)
        else
            GameTooltip:SetPoint("TOPLEFT", window, "TOPRIGHT", 4, 0)
        end
    else
        GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    end
    GameTooltip:AddLine(title)
end

---A grey line saying what the mouse does.
---@param text string
function Addon.AddHint(text)
    GameTooltip:AddLine(text, GREY[1], GREY[2], GREY[3], true)
end

function Addon.CloseTooltip()
    GameTooltip:Hide()
end

---How well a paladin knows a spell, in words.
---@param spell AddonKnown
---@return string
function Addon.RankText(spell)
    if spell.talent > 0 then return L.RANK_TALENT:format(spell.rank, spell.talent) end
    return L.RANK:format(spell.rank)
end

---A line for who gives a blessing, with their rank of it.
---@param name string
---@param key string
local function AddGiver(name, key)
    local paladin = Addon.plan.paladins[name]
    local spell = paladin and paladin.known[key]
    GameTooltip:AddDoubleLine(
        L.CELL_FROM:format(name),
        spell and Addon.RankText(spell) or "",
        1,
        1,
        1,
        GREY[1],
        GREY[2],
        GREY[3]
    )
end

---The tooltip of a class's or a player's cell: from whom, and how everyone is doing.
---@param owner Frame
---@param class string
---@param key string
---@param only AddonMember? one player's cell
---@param hint string?
function Addon:ShowCellTooltip(owner, class, key, only, hint)
    self.OpenTooltip(owner, L.CELL_TITLE:format(self.BlessingName(key), self.ClassName(class)))
    local row = self.coverage.byClass[class]
    local cell = row and row.cells[key]
    if cell and #cell.paladins > 0 then
        for _, name in ipairs(cell.paladins) do
            AddGiver(name, key)
        end
    elseif cell and cell.giver then
        AddGiver(cell.giver, key)
    else
        GameTooltip:AddLine(L.CELL_NOBODY, 1, 1, 1)
    end
    for _, member in ipairs(self.members) do
        if member == only or not only and member.class == class then
            local giver = self.Giver(member, key)
            -- Grey: they have it from somebody the plan doesn't know.
            if giver or self.MemberStatus(member, key) == status.extra then
                local color = giver and self.PaladinColor(giver) or GREY
                local text = StateText(member, key, giver)
                GameTooltip:AddDoubleLine(member.name, text, color[1], color[2], color[3], 1, 1, 1)
            end
        end
    end
    if hint then self.AddHint(hint) end
    GameTooltip:Show()
end
