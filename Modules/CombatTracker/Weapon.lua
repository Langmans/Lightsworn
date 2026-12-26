local _, ns = ...

-- The weapon in the sound of a cast: the game's own swing and blow of what is in the main hand, over the seal's sound.

---@type Addon
local Addon = ns

local M = Addon:GetModule("CombatTracker") --[[@as AddonCombatTracker]]

local CHANNEL = "Master"
local BLOW = 0.28 -- seconds after the swing

-- The game's sound kits, from its tables WeaponSwingSounds2 and WeaponImpactSounds.
local MEDIUM, HEAVY = 235, 237
local KINDS = Enum.ItemWeaponSubclass
-- Weapon subclass -> its swing, its blow, and that of one in ODD_WEAPONS when it differs.
---@type table<number, number[]>
local WEAPONS = {
    [KINDS.Axe1H] = { MEDIUM, 173 },
    [KINDS.Axe2H] = { HEAVY, 159 },
    [KINDS.Mace1H] = { MEDIUM, 939, 967 },
    [KINDS.Mace2H] = { HEAVY, 953, 981 },
    [KINDS.Polearm] = { HEAVY, 131, 953 },
    [KINDS.Sword1H] = { MEDIUM, 145 },
    [KINDS.Sword2H] = { HEAVY, 131 },
}

---@type table<number, boolean>
local odd = {}
for _, item in ipairs(Addon.ODD_WEAPONS) do
    odd[item] = true
end

---Plays the weapon in the main hand, when the player wants it in there.
function M:PlayWeapon()
    local item = self.db.profile.sealWeapon and GetInventoryItemID("player", INVSLOT_MAINHAND)
    if not item then return end
    local weapon = WEAPONS[select(7, C_Item.GetItemInfoInstant(item))]
    if not weapon then return end
    PlaySound(weapon[1], CHANNEL)
    local blow = odd[item] and weapon[3] or weapon[2]
    C_Timer.After(BLOW, function()
        PlaySound(blow, CHANNEL)
    end)
end
