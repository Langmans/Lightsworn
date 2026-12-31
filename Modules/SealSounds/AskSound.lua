local _, ns = ...

-- The game has one sound for every seal. Ours take its place only when the player wants that, so a popup asks, once,
-- after the first seal that is cast; in a fight it waits for the end.

---@type Addon
local Addon = ns
local L = Addon.L

local M = Addon:GetModule("SealSounds") --[[@as AddonSealSounds]]

local POPUP = Addon.NAME:upper() .. "_SEAL_SOUND"

---Keeps the answer.
---@param sound string for sealCast
local function Answer(sound)
    M.db.profile.sealCast, M.db.profile.castAsked = sound, true
end

-- Its data is the key of the seal that was cast. Closed without an answer, it comes back after the next login.
StaticPopupDialogs[POPUP] = {
    text = L.SEALSOUNDS_ASK,
    button1 = L.SEALSOUNDS_ASK_OWN:format(Addon.NAME),
    button2 = L.SEALSOUNDS_GAME,
    button3 = L.SEALSOUNDS_ASK_LISTEN,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    selectCallbackByIndex = true,
    OnButton1 = function()
        Answer(M.EACH_SEAL)
    end,
    OnButton2 = function()
        Answer(M.GAME_SOUND)
    end,
    ---@param _ AddonDialog
    ---@param seal string
    ---@return boolean open the popup stays
    OnButton3 = function(_, seal)
        Addon.PlaySound(M.OwnSound(seal, "sealCast"))
        M:PlayWeapon()
        return true
    end,
}

---Asks which sound a cast has, unless that is known.
---@param seal string? the key of the seal that was cast; nil after a fight, for the one in it
function M:AskSound(seal)
    self.askAbout = seal or self.askAbout
    local profile = self.db.profile
    if not self.askAbout or self.asked or InCombatLockdown() then return end
    if profile.castAsked or profile.sealCast ~= self.GAME_SOUND then return end
    self.asked = true
    StaticPopup_Show(POPUP, Addon.NAME, nil, self.askAbout)
end
