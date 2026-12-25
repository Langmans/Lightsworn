local _, ns = ...

-- What the tracker can show, with every rank's spell ID as the buff has it, and the colours it starts
-- with. A variant is one of several that never run together, such as the seals: each has its own colour.

---@type Addon
local Addon = ns
local M = Addon:GetModule("CombatTracker") --[[@as AddonCombatTracker]]

local SEALS = {
    { key = "righteousness", spells = { 20154, 21084, 20287, 20288, 20289, 20290, 20291, 20292, 20293 } },
    { key = "crusader", spells = { 21082, 20162, 20305, 20306, 20307, 20308 } },
    { key = "command", spells = { 20375, 20915, 20918, 20919, 20920 } },
    { key = "fury", spells = { 1311649, 1311656, 20163, 20419, 20421, 20422, 20423 } },
    { key = "light", spells = { 20165, 20347, 20348, 20349 } },
    { key = "wisdom", spells = { 20166, 20356, 20357 } },
    { key = "justice", spells = { 20164 } },
}

-- The buffs, in the order in which they pick a place for themselves (`auto`, the first that is free).
-- `needs`: the talents or spells of which you have one, or it has nothing to show. `max`: how often it
-- stacks. `steps`: every count has a colour of its own. `timeless`: it lasts until it is used. `onTarget`:
-- your debuff on the target. An Echo and a Judgement have the colour of their seal.
---@type AddonTrackerBuff[]
M.buffs = {
    { key = "seal", auto = { "leftOuter" }, variants = SEALS },
    {
        key = "echo", -- the seal Unsealed Wrath keeps
        needs = { 1310735 },
        auto = { "rightOuter" },
        max = 3,
        variants = {
            { key = "righteousness", spells = { 1311704 } },
            { key = "command", spells = { 1311703 } },
            { key = "fury", spells = { 1311701 } },
            { key = "light", spells = { 1328198 } },
            { key = "wisdom", spells = { 1328206 } },
            { key = "justice", spells = { 1311705 } },
        },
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
        steps = true,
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
        key = "reckoning",
        needs = { 20177 },
        auto = { "center" },
        max = 4,
        steps = true,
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
        key = "defensive", -- Divine Shield, Divine Protection and Templar's Bulwark
        needs = { 642, 498, 1311015 },
        auto = { "center" },
        variants = { { key = "defensive", spells = { 642, 1020, 498, 5573, 1311015 } } },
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
    reckoning = 1326084,
    divineFavor = 20216,
    righteousness = 20154,
    crusader = 21082,
    command = 20375,
    fury = 1311649,
    light = 20165,
    wisdom = 20166,
    justice = 20164,
}

-- The colours in the order of the options, and what each starts as. A buff with `steps` has one per count.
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
    "vengeance1",
    "vengeance2",
    "vengeance3",
    "vengeance4",
    "vengeance5",
    "reckoning1",
    "reckoning2",
    "reckoning3",
    "reckoning4",
}
M.defaults.profile.colors = {
    righteousness = { 0.94, 0.62, 0.15 },
    crusader = { 0.94, 0.6, 0.48 },
    command = { 0.89, 0.29, 0.29 },
    fury = { 0.83, 0.33, 0.49 },
    light = { 0.98, 0.93, 0.7 },
    wisdom = { 0.22, 0.54, 0.87 },
    justice = { 0.5, 0.47, 0.87 },
    holyShield = { 1, 0.84, 0.35 },
    redoubt = { 0.7, 0.75, 0.8 },
    shieldsworn = { 0.45, 0.8, 0.65 },
    ironCreed = { 0.6, 0.65, 0.95 },
    infusion = { 1, 0.95, 0.6 },
    divineFavor = { 1, 0.85, 0.3 },
    defensive = { 0.95, 0.95, 1 },
    vengeance1 = { 1, 0.95, 0.55 },
    vengeance2 = { 1, 0.75, 0.15 },
    vengeance3 = { 1, 0.5, 0.1 },
    vengeance4 = { 0.95, 0.2, 0.15 },
    vengeance5 = { 0.85, 0.2, 0.95 },
    reckoning1 = { 0.52, 0.72, 0.92 },
    reckoning2 = { 0.36, 0.79, 0.65 },
    reckoning3 = { 0.94, 0.62, 0.15 },
    reckoning4 = { 0.89, 0.29, 0.29 },
}

for _, buff in ipairs(M.buffs) do
    M.defaults.char.places[buff.key] = M.AUTO
end
M.defaults.char.places.defensive = M.NEVER

---A colour as set: red, green and blue.
---@param key string
---@return number[]
function M:Color(key)
    return self.db.profile.colors[key]
end
