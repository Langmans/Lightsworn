local _, ns = ...

-- What the bar's looks are made of: buttons that cast, squares, their tooltips, and how the bar notices the mouse.
-- A look is a file of its own (BarComplete, BarSlim, BarPally) that adds itself to Parts.looks. The game allows no
-- change to a casting button in combat, so then only colours and texts follow.

---@type Addon
local Addon = ns
local L = Addon.L
local Skin = Addon.Skin
local status = Addon.status

local Parts = {
    GAP = 2,
    HANDLE = 14,
    looks = {},
    MOVER_WAYS = { "elvui", "ellesmere" }, ---@type LibPutItThereWay[]
}
Addon.BarParts = Parts

local DARK = 0.4 -- an icon whose square casts nothing, as dark as an unusable one on an action bar

---Whether the bar itself has one of yours: "aura", "fury", "seal" or "symbols". BarOwn.lua has the rest.
---@param key string
---@return boolean
function Parts.HasOwn(key)
    return not Addon.ownBar.IsApart() and Addon.ownBar.Wants(key)
end

---Opens the tooltip of the square under the mouse; nil when it is on none.
---@type fun()?
local ShowHovered

---Opens the tooltip under the mouse again, with what it says now.
function Parts.UpdateTooltip()
    if ShowHovered then ShowHovered() end
end

---Lets the bar fade out while nothing on it asks for you, and has it back at once when something does.
---@param over boolean the mouse is on it, or it is held
function Parts.UpdateFade(over)
    local bar, profile = Addon.bar, Addon.db.profile
    local setting = bar.look == Addon.barLooks.slim and "slimFade" or "barFade"
    local calm = bar.calm and not over and not Addon.stranger and not (Parts.HasOwn("fury") and Addon:HasFuryExtra())
    local faded = profile[setting] and calm and bar.frame:IsVisible() --[[@as boolean]]
    if faded == bar.faded then return end
    bar.faded = faded
    if faded then
        bar.fade:Play()
    else
        bar.fade:Stop()
        bar.frame:SetAlpha(1)
    end
end

---Lets the handle at the bar's corner be seen while the mouse is on either, out of combat and unless
---locked. Unseen it is still there, or it would not notice the mouse, but clicks go through it. It stays
---while it is held: the mouse may leave it before the game calls that a drag. The tour shows it without a
---mouse, also while locked.
function Parts.UpdateHandle()
    local bar = Addon.bar
    local unlocked = bar.touring or not Addon.db.profile.barLocked
    local usable = unlocked and not InCombatLockdown()
    local held = bar.touring or bar.held or bar.moving
    local over = held or bar.frame:IsMouseOver() or bar.handle:IsMouseOver()
    local seen = usable and over
    bar.handle:SetShown(usable)
    bar.handle:SetAlpha(seen and 1 or 0)
    bar.handle:SetMouseClickEnabled(seen)
    -- What folds out lies beside the bar.
    Parts.UpdateFade(over or ShowHovered ~= nil)
    Addon.ownBar.UpdateHandle()
end

---The mouse left a part of the bar.
function Parts.OnLeave()
    ShowHovered = nil
    Addon.CloseTooltip()
    Parts.UpdateHandle()
end

---Gives a part of the bar its tooltip. Hooked, as a button that folds something out has the game's own scripts.
---@param frame Frame
---@param ShowTooltip fun()
local function Watch(frame, ShowTooltip)
    frame:HookScript("OnEnter", function()
        ShowHovered = ShowTooltip
        ShowTooltip()
        Parts.UpdateHandle()
    end)
    frame:HookScript("OnLeave", Parts.OnLeave)
end

---A handle to drag a bar by. With a mover, a click turns its move mode on and off instead of opening the window.
---@param parent Frame
---@param Mover fun(): LibPutItTherePlace?
---@param title string
---@return Button
function Parts.NewHandle(parent, Mover, title)
    local handle = CreateFrame("Button", nil, parent, "BackdropTemplate") --[[@as Button]]
    Skin.Panel(handle)
    handle:SetSize(Parts.HANDLE, Parts.HANDLE)
    handle:Hide()
    handle:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    ---@return LibPutItTherePlace?
    local function Working()
        local mover = Mover()
        return mover and mover.way and mover or nil
    end
    ---@param _ Frame
    ---@param button string
    handle:SetScript("OnClick", function(_, button)
        local mover = Working()
        if mover and button == "LeftButton" then
            mover:Toggle()
        else
            Addon:Launch(button)
        end
    end)
    handle:SetScript("OnEnter", function()
        Addon.OpenTooltip(handle, title)
        Addon.AddHint(Working() and L.BAR_HANDLE_MOVER:format(Addon.BarMover()) or L.BAR_HANDLE)
        GameTooltip:Show()
        Parts.UpdateHandle()
    end)
    handle:SetScript("OnLeave", Parts.OnLeave)
    return handle
end

---A click on your symbols: the way to a vendor, or the window.
---@param _ Frame
---@param button string
function Parts.OnSymbolsClick(_, button)
    if button == "LeftButton" then
        Addon:GoToSymbols()
    else
        Addon:ToggleWindow()
    end
end

---A button that casts, on press or release as the game's own setting says.
---@param name string?
---@param parent Frame
---@param template string
---@return Button
function Parts.NewCaster(name, parent, template)
    local button = CreateFrame("Button", name, parent, template) --[[@as Button]]
    button:RegisterForClicks("AnyUp", "AnyDown")
    button:SetScript("PreClick", Addon.NoteAim)
    return button
end

---Makes a square or a row this large.
---@param part AddonSquare|AddonRowFrame
---@param width number
---@param height number
---@return boolean changed its place has to follow
function Parts.Resize(part, width, height)
    if part.width == width and part.height == height then return false end
    part.width, part.height = width, height
    part.frame:SetSize(width, height)
    return true
end

---Makes a square this large, its icon cropped to it.
---@param square AddonSquare
---@param width number
---@param height number
---@return boolean changed its place has to follow
function Parts.ResizeSquare(square, width, height)
    if not Parts.Resize(square, width, height) then return false end
    Skin.CropTo(square.icon, width, height)
    return true
end

---Lets a texture fill a frame up to its border.
---@param texture Texture
local function Inside(texture)
    texture:SetPoint("TOPLEFT", 1, -1)
    texture:SetPoint("BOTTOMRIGHT", -1, 1)
end

---A square without a size yet.
---@param parent Frame
---@param ShowTooltip fun()
---@param plain boolean? it casts nothing
---@return AddonSquare
function Parts.NewSquare(parent, ShowTooltip, plain)
    local frame = plain and CreateFrame("Button", nil, parent, "BackdropTemplate") --[[@as Button]]
        or Parts.NewCaster(nil, parent, "SecureActionButtonTemplate,BackdropTemplate")
    Skin.Box(frame)
    local square = { frame = frame } --[[@as AddonSquare]]
    square.icon = frame:CreateTexture(nil, "ARTWORK")
    Inside(square.icon)
    -- The colour lies over the icon.
    square.fill = frame:CreateTexture(nil, "ARTWORK", nil, 1)
    Inside(square.fill)
    Watch(frame, ShowTooltip)
    return square
end

---A wide button with a colour behind an icon and a name. The glow goes round the icon alone.
---@param parent Frame
---@param ShowTooltip fun()
---@param icon number the icon's size
---@param template string? besides those of a button that casts
---@return AddonWideButton
function Parts.NewWide(parent, ShowTooltip, icon, template)
    local frame = Parts.NewCaster(nil, parent, "SecureActionButtonTemplate,BackdropTemplate" .. (template or ""))
    Skin.Box(frame)
    local wide = { frame = frame } --[[@as AddonWideButton]]
    wide.fill = frame:CreateTexture(nil, "BORDER")
    Inside(wide.fill)
    wide.spot = CreateFrame("Frame", nil, frame)
    wide.spot:SetSize(icon, icon)
    wide.icon = Skin.Icon(wide.spot, icon)
    wide.icon:SetPoint("CENTER")
    Watch(frame, ShowTooltip)
    return wide
end

---What a mouse button casts; nil for nothing.
---@param frame Button
---@param suffix string "1", "2", or "" for any
---@param spell string?
---@param unit string?
function Parts.SetCast(frame, suffix, spell, unit)
    if frame:GetAttribute("spell" .. suffix) == spell and frame:GetAttribute("unit" .. suffix) == unit then return end
    if spell then Addon.Log("cast", ("%s on %s"):format(spell, unit)) end
    frame:SetAttribute("type" .. suffix, spell and "spell" or nil)
    frame:SetAttribute("spell" .. suffix, spell)
    frame:SetAttribute("unit" .. suffix, unit)
    frame:SetAttribute("macrotext" .. suffix, nil)
end

---Has the left button cast one spell and the right one another, both on the same player.
---@param frame Button
---@param left string?
---@param right string?
---@param unit string?
function Parts.SetCasts(frame, left, right, unit)
    Parts.SetCast(frame, "1", left, left and unit)
    Parts.SetCast(frame, "2", right, right and unit)
end

---Sets a button to bless somebody outside the group: on their unit, or by a macro that targets them by
---name. Nothing for who would get you flagged for PvP.
---@param frame Button
---@param suffix string
---@param stranger AddonStranger?
function Parts.SetStrangerCast(frame, suffix, stranger)
    local casts = stranger and not stranger.flags
    frame:SetAttribute("type" .. suffix, casts and (stranger.unit and "spell" or "macro") or nil)
    frame:SetAttribute("spell" .. suffix, casts and stranger.spell or nil)
    frame:SetAttribute("unit" .. suffix, casts and stranger.unit or nil)
    frame:SetAttribute("macrotext" .. suffix, casts and not stranger.unit and Addon.StrangerMacro(stranger) or nil)
end

---Colours a square, its icon dark when it casts nothing.
---@param square AddonSquare|AddonWideButton
---@param state string
---@param casts boolean
function Parts.Paint(square, state, casts)
    local color = Addon.STATUS_COLORS[state]
    square.fill:SetColorTexture(color[1], color[2], color[3], color[4])
    local light = casts and 1 or DARK
    square.icon:SetVertexColor(light, light, light)
end

---Your aura's state, or Righteous Fury's, in the tooltip of its square.
---@param state string
---@param expires number?
local function AddOwnState(state, expires)
    local text = expires and Addon.TimeLeft(expires)
        or state == status.unknown and L.STATE_UNKNOWN
        or (state == status.good or state == status.some) and L.STATE_HAS
        or L.STATE_MISSING
    GameTooltip:AddLine(text, 1, 1, 1)
end

---The tooltip of your aura.
---@param owner Frame
function Parts.ShowAuraTooltip(owner)
    local key = Addon.me and Addon.me.aura
    Addon.OpenTooltip(owner, key and Addon.AuraName(key) or L.OWN_AURA_NONE)
    if key then
        AddOwnState(Addon:OwnStatus(key, true))
        Addon.AddHint(L.OWN_AURA_HINT)
    end
    GameTooltip:Show()
end

---The tooltip of your seal.
---@param owner Frame
function Parts.ShowSealTooltip(owner)
    local key = Addon:SealToKeep()
    if not key then return end
    Addon.OpenTooltip(owner, Addon.SealName(key))
    GameTooltip:AddLine(L.OWN_SEAL, 1, 1, 1, true)
    Addon.AddHint(L.OWN_SEAL_HINT)
    GameTooltip:Show()
end

---Gives the button of your seal its cast and icon, or hides it when you have none to keep on the boss. It says
---nothing of whether the Judgement is on the boss.
---@param button AddonSquare|AddonWideButton
---@return boolean shown
function Parts.DressSeal(button)
    local key, spell = Addon:SealToKeep()
    Parts.SetCast(button.frame, "1", spell, spell and "player")
    button.frame:SetShown(key ~= nil)
    if not key then return false end
    button.icon:SetTexture(Addon.GiftIcon(Addon.sealDefs[key]))
    Parts.Paint(button, status.none, true)
    return true
end

---The tooltip of Righteous Fury.
---@param owner Frame
---@param hint string?
function Parts.ShowFuryTooltip(owner, hint)
    local state, expires = Addon:OwnStatus("fury", Addon:WantsFury())
    Addon.OpenTooltip(owner, C_Spell.GetSpellName(Addon.RIGHTEOUS_FURY) or "")
    AddOwnState(state, expires)
    if state == status.some then GameTooltip:AddLine(L.OWN_FURY_EXTRA, 1, 0.8, 0.2, true) end
    if hint then Addon.AddHint(hint) end
    GameTooltip:Show()
end

---The tooltip of who is offered outside the group, when there still is somebody.
---@param owner Frame
function Parts.ShowStrangerTooltip(owner)
    local stranger = Addon.stranger
    if not stranger then return end
    Addon.OpenTooltip(owner, L.SOCIAL_TITLE:format(Addon.BlessingName(stranger.key), stranger.name))
    local why = stranger.flags and L.SOCIAL_FLAGS or stranger.till and L.SOCIAL_GIFT or L.SOCIAL_STRANGER
    GameTooltip:AddLine(why, 1, 1, 1)
    Addon.AddHint(stranger.flags and L.SOCIAL_FLAGS_HINT or L.SOCIAL_HINT)
    GameTooltip:Show()
end

---A player's name in the colour of their class, on a text.
---@param text FontString
---@param name string
---@param class string
function Parts.SetName(text, name, class)
    local color = RAID_CLASS_COLORS[class] --[[@as {r: number, g: number, b: number}?]]
    text:SetText(Addon.ShortName(name))
    text:SetTextColor(color and color.r or 1, color and color.g or 1, color and color.b or 1)
end

---Takes the glow off before what it is round changes size or goes: it keeps the size it was made at. On a hidden
---frame it goes at once, without fading.
---@param bar AddonBar
function Parts.DropGlow(bar)
    local frame = bar.glowing
    if not frame then return end
    frame:Hide()
    local glow = LibStub("LibButtonGlow-1.0") --[[@as AddonLibButtonGlow]]
    glow.HideOverlayGlow(frame)
    frame:Show()
    bar.glowing = nil
end
