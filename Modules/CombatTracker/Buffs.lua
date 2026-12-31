local _, ns = ...

-- What the tracker can show, with every rank's spell ID as the buff has it, and the colours it starts
-- with. A variant is one of several that never run together, such as the seals: each has its own colour.

---@type Addon
local Addon = ns
local M = Addon:GetModule("CombatTracker") --[[@as AddonCombatTracker]]

-- The buffs, in the order in which they pick a place for themselves (`auto`, the first that is free).
-- `needs`: the talents or spells of which you have one, or it has nothing to show. `max`: how often it
-- stacks. `timeless`: it lasts until it is used. `onTarget`: yours on the target: a debuff, or with `helps` a buff. `debuff`: one on
-- yourself, whoever gave it. `swings`: the swing timer runs along its border.
-- `follows`: it can show in the place of that one, the one before it (Follow.lua). An Echo and a Judgement have
-- the colour of their seal, Blessing of Protection that of Divine Shield.
---@type AddonTrackerBuff[]
M.buffs = {
    { key = "seal", auto = { "leftOuter" }, swings = true, variants = Addon.SEALS },
    {
        key = "echo", -- the seal Unsealed Wrath keeps
        needs = { Addon.UNSEALED_WRATH },
        auto = { "rightOuter" },
        max = Addon.MOST_COPIES,
        variants = Addon.ECHOES,
    },
    {
        key = "holyShield",
        needs = { 20925, 20927, 20928, 1239570 },
        auto = { "rightOuter" },
        max = 4,
        variants = { { key = "holyShield", spells = { 20925, 20927, 20928, 1239570 } } },
    },
    {
        key = "vengeance",
        needs = { 20049 },
        auto = { "rightOuter", "rightInner" },
        max = 5,
        variants = { { key = "vengeance", spells = { 20050 } } },
    },
    {
        key = "holyStrike", -- what Holy Strike leaves on you
        needs = { 1328544, 1311034 },
        auto = { "leftInner" },
        variants = { { key = "shieldsworn", spells = { 1328551 } }, { key = "ironCreed", spells = { 1311033 } } },
    },
    {
        key = "infusion",
        needs = { 426065 },
        auto = { "rightOuter", "leftInner" },
        variants = { { key = "infusion", spells = { 437063 } } },
    },
    {
        key = "redoubt",
        needs = { 20127 },
        auto = { "rightOuter", "rightInner" },
        max = 5,
        variants = { { key = "redoubt", spells = { 20128 } } },
    },
    {
        key = "judgement",
        needs = { 20271 },
        auto = { "leftInner", "rightInner" },
        onTarget = true,
        variants = {
            { key = "crusader", spells = { 21183, 20188, 20300, 20301, 20302, 20303 } },
            { key = "light", spells = { 20185, 20344, 20345, 20346 } },
            { key = "wisdom", spells = { 20186, 20354, 20355 } },
            { key = "justice", spells = { 20184 } },
        },
    },
    {
        key = "vigil", -- Light's Vigil on an ally, for a Holy Shock without a cooldown
        needs = { 1310911, 1311590, 1311595 },
        auto = { "rightInner", "leftInner" },
        onTarget = true,
        helps = true,
        variants = { { key = "vigil", spells = { 1310909, 1311593, 1311597 } } },
    },
    {
        key = "reckoning",
        needs = { 20177 },
        auto = { "center" },
        max = 4,
        timeless = true,
        variants = { { key = "reckoning", spells = { 1326084 } } },
    },
    {
        key = "divineFavor",
        needs = { 20216 },
        auto = { "center" },
        timeless = true,
        variants = { { key = "divineFavor", spells = { 20216 } } },
    },
    {
        key = "blessing", -- not in the place of a shield: from another paladin it runs next to Forbearance
        needs = { 1022, 1044 },
        auto = { "center" },
        variants = {
            { key = "defensive", spells = { 1022, 5599, 10278 } }, -- Blessing of Protection, as Divine Shield
            { key = "freedom", spells = { 1044 } },
        },
    },
    {
        key = "defensive", -- Divine Shield, Divine Protection and Templar's Bulwark
        needs = { 642, 498, 1311015 },
        auto = { "center" },
        variants = {
            { key = "defensive", spells = { 642, 1020, 498, 5573 } },
            { key = "bulwark", spells = { 1311015 } }, -- a shield that absorbs, where the others let nothing through
        },
    },
    {
        key = "forbearance", -- while you have it, neither those three nor Blessing of Protection can be cast on you
        needs = { 642, 498, 1311015, 1022 },
        auto = { "center" },
        debuff = true,
        follows = "defensive",
        variants = { { key = "forbearance", spells = { 25771 } } },
    },
}

-- What a buff is called: the spell with that ID.
M.NAMED_AFTER = {
    echo = 1310735,
    holyShield = 20925,
    vengeance = 20050,
    shieldsworn = 1328551,
    ironCreed = 1311033,
    infusion = 437063,
    redoubt = 20128,
    judgement = 20271,
    vigil = 1310909,
    reckoning = 1326084,
    divineFavor = 20216,
    defensive = 642,
    bulwark = 1311015,
    freedom = 1044,
    forbearance = 25771,
    righteousness = 20154,
    crusader = 21082,
    command = 20375,
    fury = 1311649,
    light = 20165,
    wisdom = 20166,
    justice = 20164,
}

-- The colours in the order of the options, and what each starts as.
M.COLOR_ORDER = {
    "righteousness",
    "crusader",
    "command",
    "fury",
    "light",
    "wisdom",
    "justice",
    "holyShield",
    "redoubt",
    "shieldsworn",
    "ironCreed",
    "infusion",
    "divineFavor",
    "defensive",
    "bulwark",
    "freedom",
    "forbearance",
    "vengeance",
    "reckoning",
    "vigil",
}
-- Those of the spell's own icon.
M.defaults.profile.colors = {
    righteousness = { 0.35, 0.85, 0.78 },
    crusader = { 1, 0.82, 0.45 },
    command = { 1, 0.42, 0.1 },
    fury = { 0.85, 0.24, 0.12 },
    light = { 0.93, 0.68, 0.28 },
    wisdom = { 0.25, 0.65, 1 },
    justice = { 0.8, 0.3, 0.65 },
    holyShield = { 1, 0.84, 0.35 },
    redoubt = { 0.66, 0.66, 0.68 },
    shieldsworn = { 0.45, 0.8, 0.65 },
    ironCreed = { 0.6, 0.65, 0.95 },
    infusion = { 1, 0.95, 0.6 },
    divineFavor = { 1, 0.85, 0.3 },
    defensive = { 0.95, 0.95, 1 },
    bulwark = { 0.3, 0.5, 1 },
    freedom = { 1, 0.5, 0.12 },
    forbearance = { 0.6, 0.35, 0.9 },
    vengeance = { 0.5, 0.92, 0.98 },
    reckoning = { 0.9, 0.3, 0.65 },
    vigil = { 1, 0.9, 0.2 },
}

for _, buff in ipairs(M.buffs) do
    M.defaults.char.places[buff.key] = M.AUTO
end
-- Until the player wants them.
for _, key in ipairs({ "vengeance", "judgement", "blessing", "defensive", "forbearance" }) do
    M.defaults.char.places[key] = M.NEVER
end

---A colour as set: red, green and blue.
---@param key string
---@return number[]
function M:Color(key)
    return self.db.profile.colors[key]
end
