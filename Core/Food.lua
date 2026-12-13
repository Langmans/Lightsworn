local _, ns = ...

-- Which food is worth it. Nearly every buff of food is called "Well Fed", from a wolf steak of level 1 to a
-- raider's dinner, so it goes by the level the food itself asks for. Some buffs come from one kind of
-- food. The others, on Forever, come from food of all levels: how much they give tells which.

---@type Addon
local Addon = ns

-- How far below your own level the food may be: at 60 it is food of 35 and up.
local BEHIND = 25
-- The levels food comes in, and what a buff that comes in all of them gives at each.
local LEVELS = { 1, 5, 15, 25, 35, 45 }
local STAT = { 1, 3, 5, 10, 15, 20 }
local NEVER = 0 -- helps nobody fight

---Buff -> the level its food asks for, or what it gives at each of LEVELS.
---@type table<number, number|number[]>
local foods = {
    -- Stamina and Spirit
    [19705] = 1,
    [19706] = 5,
    [19708] = 15,
    [24870] = 15,
    [19709] = 25,
    [19710] = 35,
    [19711] = 45,
    -- Mana
    [25694] = 10,
    [25941] = 30,
    [18194] = 35, -- Nightfin Soup
    -- One stat
    [18191] = 35,
    [18192] = 35,
    [18193] = 35,
    [18222] = 35,
    [470367] = 35,
    [22730] = 45,
    [24799] = 45,
    [470361] = 45,
    [25661] = 55,
    -- Molten Core's and what came after
    [1225778] = 55,
    [1225779] = 55,
    [1225780] = 55,
    [1225782] = 55,
    -- Forever's
    [1248406] = STAT, -- Stamina
    [1248420] = STAT, -- Agility
    [1248421] = STAT, -- Intellect
    [1248422] = STAT, -- Strength
    [1302064] = STAT, -- Strength
    [1249926] = STAT, -- Spirit
    [1249519] = { 2, 6, 10, 20, 30, 40 }, -- Attack Power
    [1249520] = { 1, 4, 7, 14, 22, 28 }, -- Spell Damage
    [1249927] = { 2, 7, 11, 22, 33, 44 }, -- Healing Power
    [1249523] = 35, -- Critical Strike
    [1319310] = 35, -- Armor
    [1249521] = NEVER, -- Fishing
    [1249907] = NEVER, -- Herbalism
    [1248688] = NEVER, -- faster in Westfall
    [1294007] = NEVER, -- faster in Hyjal
    [1283082] = NEVER, -- full of boar meat
}
for id in pairs(foods) do
    Addon.buffBySpell[id] = "food"
end

---The level the food of a buff asks for; nil when the client doesn't say how much it gives.
---@param aura AuraData
---@return number?
local function LevelOf(aura)
    local food = foods[
        aura.spellId --[[@as number]]
    ]
    if type(food) == "number" then return food end
    local given = Addon.Readable(aura.points) and aura.points and aura.points[1]
    if not given or not Addon.Readable(given) then return nil end
    local level = LEVELS[1]
    for step, amount in ipairs(food) do
        if given >= amount then level = LEVELS[step] end
    end
    return level
end

---Whether the buff of somebody's food is too little for their level. Not while that is unknown.
---@param aura AuraData a buff whose key is "food"
---@param unit string
---@return boolean
function Addon.IsWeakFood(aura, unit)
    local level = LevelOf(aura)
    return level ~= nil and level < math.max(1, UnitLevel(unit) - BEHIND)
end
