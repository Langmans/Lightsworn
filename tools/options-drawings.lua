-- For the pictures of the options: the modules that are off at first are on.
local client = ... ---@type table
client.Addon:SetModuleOn("Priority", true)
client.Addon:SetModuleOn("Dispels", true)
client.traits = { client.Addon.UNSEALED_WRATH }
client:fire("TRAIT_CONFIG_UPDATED", 1):advance(1)
