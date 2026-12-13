local _, ns = ...

-- Which flask and food is worth it, by the buff it leaves: whether it does anything for how somebody plays,
-- and for food whether it is not far below their level. Nearly every buff of food is called "Well Fed",
-- so that goes by the level the food itself asks for. Some buffs come from one kind of food. The others, on
-- Forever, come from food of all levels: how much they give tells which.

---@type Addon
local Addon = ns

-- How far below your own level the food may be: at 60 it is food of 35 and up.
local BEHIND = 25
-- The levels food comes in, and what a buff that comes in all of them gives at each.
local LEVELS = { 1, 5, 15, 25, 35, 45 }
local STAT = { 1, 3, 5, 10, 15, 20 }
local NEVER = 0 -- helps nobody fight

-- What does nothing for whom: classes, and the specializations of those that can go more than one way. For who
-- has no addon that tells theirs, as on Era, everything their class may want counts. Spell damage stays good
-- for who hits things with some spells in between: protection, retribution and enhancement.
local SPECS = Addon.SPECS
---@type table<string|number, boolean>
local PHYSICAL = {
    MAGE = true,
    PRIEST = true,
    WARLOCK = true,
    [SPECS.balance] = true,
    [SPECS.restorationDruid] = true,
    [SPECS.holyPaladin] = true,
    [SPECS.elemental] = true,
    [SPECS.restorationShaman] = true,
}
---@type table<string|number, boolean>
local SPELLS = { WARRIOR = true, ROGUE = true, HUNTER = true, [SPECS.feral] = true }
---@type table<string|number, boolean>
local DAMAGE = {
    [SPECS.restorationDruid] = true,
    [SPECS.holyPaladin] = true,
    [SPECS.discipline] = true,
    [SPECS.holyPriest] = true,
    [SPECS.restorationShaman] = true,
}
---@type table<string|number, boolean>
local HEALING = {
    MAGE = true,
    WARLOCK = true,
    [SPECS.balance] = true,
    [SPECS.protectionPaladin] = true,
    [SPECS.retribution] = true,
    [SPECS.shadow] = true,
    [SPECS.elemental] = true,
    [SPECS.enhancement] = true,
}
for who in pairs(SPELLS) do
    DAMAGE[who], HEALING[who] = true, true
end
local MANA = Addon.NO_MANA --[[@as table<string|number, boolean>]]

-- The flasks for everybody: health, resistance, or Stamina with something of Hyjal's.
local FLASKS = { 17626, 17629, 1213901, 1293740, 1293741, 1293742, 1293743 }
---The other flasks, and whom they do nothing for.
---@type table<number, table<string|number, boolean>>
local flasks = {
    [17627] = MANA, -- Distilled Wisdom
    [17628] = DAMAGE, -- Supreme Power
    [1213886] = SPELLS, -- Unyielding Sorrow
    [1213892] = DAMAGE, -- Ancient Knowledge
    [1213897] = PHYSICAL, -- Madness
}

---Buff -> the level its food asks for, or what it gives at each of LEVELS; and whom it does nothing for.
---@type table<number, AddonFood>
local foods = {
    -- Stamina and Spirit
    [19705] = { 1 },
    [19706] = { 5 },
    [19708] = { 15 },
    [24870] = { 15 },
    [19709] = { 25 },
    [19710] = { 35 },
    [19711] = { 45 },
    -- One stat
    [25694] = { 10, MANA }, -- Mana
    [25941] = { 30, MANA }, -- Mana
    [18194] = { 35, MANA }, -- Mana
    [18191] = { 35 }, -- Stamina
    [18192] = { 35, PHYSICAL }, -- Agility
    [18193] = { 35, MANA }, -- Spirit
    [18222] = { 35 }, -- health
    [470367] = { 35, HEALING }, -- Healing Power
    [22730] = { 45, MANA }, -- Intellect
    [24799] = { 45, PHYSICAL }, -- Strength
    [470361] = { 45, DAMAGE }, -- Spell Damage
    [25661] = { 55 }, -- Stamina
    -- Stamina and something else
    [1225778] = { 55, PHYSICAL }, -- Strength
    [1225779] = { 55, PHYSICAL }, -- Agility
    [1225780] = { 55, SPELLS }, -- Spell Damage and Healing Power
    [1225782] = { 55 }, -- all of it
    -- Forever's
    [1248406] = { STAT }, -- Stamina
    [1248420] = { STAT, PHYSICAL }, -- Agility
    [1248421] = { STAT, MANA }, -- Intellect
    [1248422] = { STAT, PHYSICAL }, -- Strength
    [1302064] = { STAT, PHYSICAL }, -- Strength
    [1249926] = { STAT, MANA }, -- Spirit
    [1249519] = { { 2, 6, 10, 20, 30, 40 }, PHYSICAL }, -- Attack Power
    [1249520] = { { 1, 4, 7, 14, 22, 28 }, DAMAGE }, -- Spell Damage
    [1249927] = { { 2, 7, 11, 22, 33, 44 }, HEALING }, -- Healing Power
    [1249523] = { 35 }, -- Critical Strike
    [1319310] = { 35 }, -- Armor
    [1249521] = { NEVER }, -- Fishing
    [1249907] = { NEVER }, -- Herbalism
    [1248688] = { NEVER }, -- faster in Westfall
    [1294007] = { NEVER }, -- faster in Hyjal
    [1283082] = { NEVER }, -- full of boar meat
}

for _, id in ipairs(FLASKS) do
    Addon.buffBySpell[id] = "flask"
end
for id in pairs(flasks) do
    Addon.buffBySpell[id] = "flask"
end
for id in pairs(foods) do
    Addon.buffBySpell[id] = "food"
end

-- What can be wrong with one.
Addon.flaws = Addon.SelfKeyed({ "wrong", "weak" })

---The level the food of a buff asks for; nil when the client doesn't say how much it gives.
---@param food AddonFood
---@param aura AuraData
---@return number?
local function LevelOf(food, aura)
    local steps = food[1]
    if type(steps) == "number" then return steps end
    local given = Addon.Readable(aura.points) and aura.points and aura.points[1]
    if not given or not Addon.Readable(given) then return nil end
    local level = LEVELS[1]
    for step, amount in ipairs(steps) do
        if given >= amount then level = LEVELS[step] end
    end
    return level
end

---What is wrong with a member's flask or food: it does nothing for how they play, or is too little for their
---level. nil when it is fine, when that is unknown, or for any other buff.
---@param aura AuraData
---@param unit string
---@return string? flaw an Addon.flaws value
function Addon.FlawOf(aura, unit)
    local id = aura.spellId --[[@as number]]
    local food = foods[id]
    local useless = food and food[2] or flasks[id]
    local member = Addon.memberByUnit[unit]
    if useless and member and (useless[member.class] or useless[member.spec or 0]) then return Addon.flaws.wrong end
    local level = food and LevelOf(food, aura)
    if level and level < math.max(1, UnitLevel(unit) - BEHIND) then return Addon.flaws.weak end
    return nil
end
