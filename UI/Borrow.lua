local _, ns = ...

-- The scroll wheel or the jump key casts what is needed most, if you choose so. The key is borrowed
-- only while something is needed and you could cast it, and given back for a moment after each press.
-- Zooming is free for addons, so the wheel zooms as well; jumping is not, so that press only casts.

---@type Addon
local Addon = ns
local modes = Addon.borrowModes

-- Seconds without the key after a press: the global cooldown, and time for the buff to show.
local PAUSE = 2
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

---@return boolean
local function AtMeal()
    for _, id in ipairs(MEALS) do
        local name = C_Spell.GetSpellName(id)
        if name and C_UnitAuras.GetAuraDataBySpellName("player", name) then return true end
    end
    return false
end

---Gives the keys back to the game. Not in combat, but just before it is in time.
function Addon.GiveKeysBack()
    if not borrowed then return end
    borrowed = nil
    ClearOverrideBindings(button)
end

---Borrows the keys of the chosen mode while there is something to cast, or gives them back.
---Out of combat only.
---@param spell string? what is needed most
---@param unit string?
function Addon:BorrowKeys(spell, unit)
    local mode = self.db.profile.borrow --[[@as string]]
    if borrowed ~= mode then self.GiveKeysBack() end
    if mode == modes.never or not spell or paused or not self:Afield(self.db.profile.borrowInTown) or AtMeal() then
        self.GiveKeysBack()
        return
    end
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

function Addon:SetupBorrow()
    button = CreateFrame("Button", self.Global("Borrow"), UIParent, "SecureActionButtonTemplate") --[[@as Button]]
    button:SetAttribute("type", "spell")
    -- A turn of the wheel has no release worth waiting for.
    button:SetAttribute("useOnKeyDown", true)
    button:RegisterForClicks("AnyDown")
    ---@param _ Button
    ---@param click string
    button:SetScript("PostClick", function(_, click)
        for _, borrow in ipairs(BORROWS[self.db.profile.borrow]) do
            if borrow.click == click and borrow.Also then borrow.Also(1) end
        end
        if InCombatLockdown() then return end
        paused = true
        self.GiveKeysBack()
        C_Timer.After(PAUSE, function()
            paused = false
            self:QueueRefresh()
        end)
    end)
    self:RegisterEvent("PLAYER_MOUNT_DISPLAY_CHANGED", "QueueRefresh")
end
