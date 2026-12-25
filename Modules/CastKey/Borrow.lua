local _, ns = ...

-- The scroll wheel or the jump key casts what is needed most, if you choose so. The key is borrowed
-- only while something is needed and you could cast it, and given back for a moment after each press.
-- After your own it blesses, with an option, who is offered a blessing outside the group (Modules\PassersBy).
-- Zooming is free for addons, so the wheel zooms as well; jumping is not, so that press only casts.

---@type Addon
local Addon = ns
local M = Addon:GetModule("CastKey") --[[@as AddonCastKey]]
local modes = Addon.borrowModes

-- Seconds without the key after a press: the global cooldown, and time for the buff to show.
local PAUSE = 2
-- Seconds until the same stranger is tried again: a blessing that did not land may never.
local AGAIN = 30
-- Casting would end these: "Drink" and "Food", as auras named in the game's language.
local MEALS = { 430, 433 }

-- What to borrow: the game's command, the click its keys give, and what the press still has to do.
---@type table<string, AddonBorrow[]>
local BORROWS = {
    [modes.never] = {},
    [modes.wheel] = {
        { command = "CAMERAZOOMIN", click = "in", only = "MOUSEWHEEL", Also = CameraZoomIn },
        { command = "CAMERAZOOMOUT", click = "out", only = "MOUSEWHEEL", Also = CameraZoomOut },
    },
    [modes.jump] = { { command = "JUMP", click = "jump" } },
}

---@type Button
local button
-- The mode whose keys are borrowed now.
---@type string?
local borrowed
local paused = false
-- The stranger a press blesses now, and whom the last one was for and when.
---@type AddonStranger?
local offered
---@type string?, number
local tried, triedAt = nil, 0

---@return boolean
local function AtMeal()
    for _, id in ipairs(MEALS) do
        local name = C_Spell.GetSpellName(id)
        if name and C_UnitAuras.GetAuraDataBySpellName("player", name) then return true end
    end
    return false
end

---Gives the keys back to the game. Not in combat, but just before it is in time.
function M.answers.GiveKeysBack()
    if not borrowed then return end
    borrowed = nil
    ClearOverrideBindings(button)
end

---Who is offered a blessing outside the group, if you want that and the key can give it: in range as
---far as the game tells, not at the price of a PvP flag, not just tried, and not a passer-by in a crowd:
---those stay on the bar's square.
---@return AddonStranger?
local function Reachable()
    local stranger = Addon.stranger
    if not stranger or not M.db.profile.borrowSocial or stranger.flags or not Addon:BarWanted() then return nil end
    if stranger.near and Addon.crowded then return nil end
    if stranger.name == tried and GetTime() - triedAt < AGAIN then return nil end
    if stranger.unit and not Addon.Yes(C_Spell.IsSpellInRange(stranger.spell, stranger.unit)) then return nil end
    return stranger
end

---Borrows the keys of the chosen mode while there is something to cast, or gives them back.
---@param spell string? what is needed most
---@param unit string?
local function Borrow(spell, unit)
    if not Addon.me or unit and Addon.OutOfSight(unit) then spell = nil end
    offered = not spell and Reachable() or nil
    ---@type string?
    local macro
    if offered then
        spell, unit = offered.spell, offered.unit
        if not unit then macro = Addon.StrangerMacro(offered) end
    end
    local mode = M.db.profile.borrow --[[@as string]]
    if borrowed ~= mode then Addon.GiveKeysBack() end
    if mode == modes.never or not spell or paused or not Addon:Afield(M.db.profile.borrowInTown) or AtMeal() then
        Addon.GiveKeysBack()
        return
    end
    button:SetAttribute("type", macro and "macro" or "spell")
    button:SetAttribute("macrotext", macro)
    button:SetAttribute("spell", spell)
    button:SetAttribute("unit", unit)
    if borrowed then return end
    borrowed = mode
    for _, borrow in ipairs(BORROWS[mode]) do
        for _, key in ipairs({ GetBindingKey(borrow.command) }) do
            if not borrow.only or key:find(borrow.only, 1, true) then
                SetOverrideBindingClick(button, true, key, button:GetName(), borrow.click)
            end
        end
    end
end

---Borrows the keys while there is something to cast, and has the hint say what a press does.
---Out of combat only.
---@param spell string? what is needed most, which the key casts
---@param unit string?
function M.answers:BorrowKeys(spell, unit)
    Borrow(spell, unit)
    ---@type AddonPress?
    local wheel
    if borrowed then
        wheel = {
            mode = borrowed,
            spell = button:GetAttribute("spell") --[[@as string]],
            unit = button:GetAttribute("unit") --[[@as string?]],
            stranger = offered,
        }
    end
    M:ShowHint(wheel, spell and { spell = spell, unit = unit } or nil)
end

function M:SetupBorrow()
    button = CreateFrame("Button", Addon.Global("Borrow"), UIParent, "SecureActionButtonTemplate") --[[@as Button]]
    -- A turn of the wheel has no release worth waiting for.
    button:SetAttribute("useOnKeyDown", true)
    button:RegisterForClicks("AnyDown")
    button:SetScript("PreClick", Addon.NoteAim)
    ---@param _ Button
    ---@param click string
    button:SetScript("PostClick", function(_, click)
        for _, borrow in ipairs(BORROWS[M.db.profile.borrow]) do
            if borrow.click == click and borrow.Also then borrow.Also(1) end
        end
        if offered then
            tried, triedAt = offered.name, GetTime()
            Addon:StrangerClicked("LeftButton", true)
        end
        if InCombatLockdown() then return end
        paused = true
        Addon.GiveKeysBack()
        C_Timer.After(PAUSE, function()
            paused = false
            Addon:QueueRefresh()
        end)
    end)
end
