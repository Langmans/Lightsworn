local _, ns = ...

-- Another paladin addon beside this one: both show the same, and both tell the group your
-- assignments. A popup at login asks which one to keep; the other goes off for this character.

---@type Addon
local Addon = ns
local L = Addon.L

local POPUP = Addon.NAME:upper() .. "_RIVAL"

-- The addons that hand out paladin blessings, by their folder.
local RIVALS = {
    "PallyPower",
    "PPForever",
    "Benediction",
    "ForeverBlessings",
    "PallyBuffs",
    "HolyOrders",
    "BlessingButton",
    "Lightsworn",
}

---@param name string the addon to switch off
local function SwitchOff(name)
    C_AddOns.DisableAddOn(name, UnitGUID("player"))
    ReloadUI()
end

-- Its data is the other addon's name. Button2 is that addon, not a cancel: the game calls OnCancel
-- when another popup takes its place too.
local popup = {
    text = L.RIVAL_TEXT,
    button1 = Addon.NAME,
    button3 = L.RIVAL_BOTH,
    timeout = 0,
    whileDead = true,
    selectCallbackByIndex = true,
    ---@param _ AddonDialog
    ---@param rival string
    OnButton1 = function(_, rival)
        SwitchOff(rival)
    end,
    OnButton2 = function()
        SwitchOff(Addon.NAME)
    end,
    ---@param _ AddonDialog
    ---@param rival string
    OnButton3 = function(_, rival)
        Addon.db.char.beside[rival] = true
    end,
}
StaticPopupDialogs[POPUP] = popup

---Asks about the first other addon that is on, unless you chose to keep both. Only for a paladin:
---others may have it for their own class.
function Addon:AskRival()
    if not self.me then return end
    for _, rival in ipairs(RIVALS) do
        local _, loaded = C_AddOns.IsAddOnLoaded(rival)
        if loaded and not self.db.char.beside[rival] then
            local title = C_AddOns.GetAddOnMetadata(rival, "Title") or rival
            popup.button2 = title
            StaticPopup_Show(POPUP, self.NAME, title, rival)
            return
        end
    end
end
