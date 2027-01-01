-- For the pictures of the options: as a new player sees them, with the modules that are off at first on.
local client = ... ---@type table
-- The bar as a new player has it.
client.Addon.db.profile.barLook = client.Addon.db.defaults.profile.barLook
client.Addon:SetModuleOn("Priority", true)
client.Addon:SetModuleOn("Cooldowns", true)
for _, id in ipairs({ 20271, 1310994, 679, 26573, 879, 24275, 853, 642, 633 }) do
    client.known[id] = true
end
client.Addon:SetModuleOn("Hammer", true)
client.Addon:SetModuleOn("Dispels", true)
client.traits = { client.Addon.UNSEALED_WRATH }
client.known[1311649] = true -- Seal of Fury, for the taunt
client:fire("TRAIT_CONFIG_UPDATED", 1):advance(1)
-- A ledger with something in it.
client.Addon:GetModule("Ledger").db.char.ledger = {
    count = 1284,
    symbols = 96,
    kinds = { might = 611, wisdom = 402, kings = 271 },
    people = {
        Bryn = { count = 143, class = "WARRIOR" },
        Cass = { count = 118, class = "PRIEST" },
        Dorn = { count = 77, class = "HUNTER" },
    },
}
client.known[1020] = true -- Divine Shield, for the way home
client.items[6948] = 1
for _, id in ipairs({ 1022, 1044, 6940, 4987, 19752 }) do -- the helping hands, and Divine Intervention
    client.known[id] = true
end
client:group({
    { name = "Bryn", class = "WARRIOR", role = "TANK" },
    { name = "Cass", class = "PRIEST", role = "HEALER" },
})
client.Addon:GetModule("SealAdvice").db.profile.onSeal = true
client:advance(6)
