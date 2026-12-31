local _, ns = ...

-- What there is to give: the classes, blessings and auras of this client, their spells, and the
-- order the automatic assignment hands them out in. `wire` is the number PallyPower's messages use.

---@type Addon
local Addon = ns
local isEra = Addon.isEra

-- The classes in PallyPower's order. Its ninth is the pets on Era, where no paladin ever groups with
-- a shaman, and the shamans on Forever, where pets can't be blessed.
Addon.PET = "PET"
---@type string
local ninth = isEra and Addon.PET or "SHAMAN"
Addon.CLASS_ORDER = {
    "WARRIOR",
    "ROGUE",
    "PRIEST",
    "DRUID",
    "PALADIN",
    "HUNTER",
    "MAGE",
    "WARLOCK",
    ninth,
}

-- Ranks from low to high with the level each is learned at. A rank works on a target at most ten
-- levels below that. The greater ones the same. talent: the first rank of the talent that improves it
-- (Era only). talented: it takes a talent to have it at all.
---@type table<string, AddonGift>
local allBlessings = {
    might = {
        wire = 2,
        ranks = { 19740, 19834, 19835, 19836, 19837, 19838, 25291 },
        levels = { 4, 12, 22, 32, 42, 52, 60 },
        greater = { 25782, 25916 },
        greaterLevels = { 52, 60 },
        talent = 20042,
    },
    wisdom = {
        wire = 1,
        ranks = { 19742, 19850, 19852, 19853, 19854, 25290 },
        levels = { 14, 24, 34, 44, 54, 60 },
        greater = { 25894, 25918 },
        greaterLevels = { 54, 60 },
        talent = 20244,
    },
    kings = {
        wire = 3,
        ranks = { 20217 },
        levels = { 20 },
        greater = { 25898 },
        greaterLevels = { 60 },
        talented = isEra,
    },
    salvation = {
        wire = 4,
        ranks = { 1038 },
        levels = { 26 },
        greater = { 25895 },
        greaterLevels = { 60 },
        eraOnly = true,
    },
    light = {
        wire = 5,
        ranks = { 19977, 19978, 19979 },
        levels = { 40, 50, 60 },
        greater = { 25890 },
        greaterLevels = { 60 },
        eraOnly = true,
    },
    -- Its column only shows once a paladin has it.
    sanctuary = {
        wire = 6,
        ranks = { 20911, 20912, 20913, 20914 },
        levels = { 30, 40, 50, 60 },
        greater = { 25899 },
        greaterLevels = { 60 },
        eraOnly = true,
        optional = true,
        talented = true,
    },
}

-- Auras reach the paladin's own party. On Forever the resistance auras reach the whole raid.
---@type table<string, AddonGift>
local allAuras = {
    devotion = {
        wire = 1,
        ranks = { 465, 10290, 643, 10291, 1032, 10292, 10293 },
        levels = { 1, 10, 20, 30, 40, 50, 60 },
        talent = 20138,
    },
    retribution = {
        wire = 2,
        ranks = { 7294, 10298, 10299, 10300, 10301 },
        levels = { 16, 26, 36, 46, 56 },
        talent = 20091,
    },
    concentration = { wire = 3, ranks = { 19746 }, levels = { 22 }, talent = 20254 },
    shadow = { wire = 4, ranks = { 19876, 19895, 19896 }, levels = { 28, 40, 52 }, raidWide = not isEra },
    frost = { wire = 5, ranks = { 19888, 19897, 19898 }, levels = { 32, 44, 56 }, raidWide = not isEra },
    fire = { wire = 6, ranks = { 19891, 19899, 19900 }, levels = { 36, 48, 60 }, raidWide = not isEra },
    sanctity = { wire = 7, ranks = { 20218 }, levels = { 30 }, eraOnly = true, talented = true },
}

-- The seals whose Judgement stays on the boss, each a paladin's to keep there, in the order they are handed out in.
Addon.SEAL_ORDER = { "wisdom", "light", "crusader", "justice" }
---@type table<string, AddonSeal>
Addon.sealDefs = {
    wisdom = { ranks = { 20166, 20356, 20357 }, levels = { 38, 48, 58 }, judgement = 20186 },
    light = { ranks = { 20165, 20347, 20348, 20349 }, levels = { 30, 40, 50, 60 }, judgement = 20185 },
    crusader = {
        ranks = { 21082, 20162, 20305, 20306, 20307, 20308 },
        levels = { 6, 12, 22, 32, 42, 52 },
        judgement = 21183,
    },
    justice = { ranks = { 20164 }, levels = { 22 }, judgement = 20184 },
}

---What of `order` this client has: the list, its definitions and the enum of its keys.
---@param order string[]
---@param all table<string, AddonGift>
---@return string[] kept
---@return table<string, AddonGift> defs
---@return table<string, string> enum
local function ForClient(order, all)
    ---@type string[]
    local kept = {}
    ---@type table<string, AddonGift>
    local defs = {}
    for _, key in ipairs(order) do
        if isEra or not all[key].eraOnly then
            kept[#kept + 1] = key
            defs[key] = all[key]
        end
    end
    return kept, defs, Addon.SelfKeyed(kept)
end

-- The blessings in the order of the matrix's columns, the auras in the order of their menu, and
-- both as enums (Addon.blessings.might).
Addon.BLESSING_ORDER, Addon.blessingDefs, Addon.blessings =
    ForClient({ "might", "wisdom", "kings", "salvation", "light", "sanctuary" }, allBlessings)
Addon.AURA_ORDER, Addon.auraDefs, Addon.auras =
    ForClient({ "devotion", "retribution", "concentration", "shadow", "frost", "fire", "sanctity" }, allAuras)

---Spell ID -> the blessing it is: every rank, and the greater ones.
---@type table<number, string>
Addon.blessingBySpell = {}
for key, def in pairs(Addon.blessingDefs) do
    for _, id in ipairs(def.ranks) do
        Addon.blessingBySpell[id] = key
    end
    for _, id in ipairs(def.greater) do
        Addon.blessingBySpell[id] = key
    end
end

-- What other classes give everybody, and without a class what everybody brings, in the order of the window;
-- the group's version counts as well. Modules\GroupCheck\Supplies.lua knows the other flasks and food.
---@type table<string, AddonOther>
Addon.otherDefs = {
    fortitude = {
        class = "PRIEST",
        ranks = { 1243, 1244, 1245, 2791, 10937, 10938 },
        greater = { 21562, 21564, 450086 },
    },
    wild = { class = "DRUID", ranks = { 1126, 5232, 6756, 5234, 8907, 9884, 9885 }, greater = { 21849, 21850 } },
    intellect = { class = "MAGE", ranks = { 1459, 1460, 1461, 10156, 10157 }, greater = { 23028 }, mana = true },
    spirit = {
        class = "PRIEST",
        ranks = { 14752, 14818, 14819, 27841 },
        greater = { 27681 },
        mana = true,
        rare = true,
    },
    shadow = { class = "PRIEST", ranks = { 976, 10957, 10958 }, greater = { 27683 }, rare = true, brief = true },
    flask = { ranks = { 17626 }, greater = {}, flawed = { wrong = "flaskWrong" } },
    food = { ranks = { 19705 }, greater = {}, brief = true, flawed = { wrong = "foodWrong", weak = "foodWeak" } },
    -- No buffs: Modules\GroupCheck\BossMods.lua and Repairs.lua know who has them.
    bossMod = { ranks = {}, greater = {}, brief = true, icon = "Interface\\Icons\\INV_Misc_Head_Dragon_01" },
    repairs = { ranks = {}, greater = {}, brief = true, icon = "Interface\\Icons\\Trade_BlackSmithing" },
}
Addon.OTHER_ORDER = { "fortitude", "wild", "intellect", "spirit", "shadow", "flask", "food", "bossMod", "repairs" }
---@type table<string, boolean>
Addon.NO_MANA = { WARRIOR = true, ROGUE = true }

---Spell ID -> the blessing it is, or the key in otherDefs.
---@type table<number, string>
Addon.buffBySpell = {}
for id, key in pairs(Addon.blessingBySpell) do
    Addon.buffBySpell[id] = key
end
for key, def in pairs(Addon.otherDefs) do
    for _, id in ipairs(def.ranks) do
        Addon.buffBySpell[id] = key
    end
    for _, id in ipairs(def.greater) do
        Addon.buffBySpell[id] = key
    end
end

-- Righteous Fury: more threat, for a paladin who tanks.
Addon.RIGHTEOUS_FURY = 25780

---Spell ID -> what you keep on yourself: an aura of the matrix, or "fury".
---@type table<number, string>
Addon.ownBySpell = { [Addon.RIGHTEOUS_FURY] = "fury" }
for key, def in pairs(Addon.auraDefs) do
    for _, id in ipairs(def.ranks) do
        Addon.ownBySpell[id] = key
    end
end

-- The item a greater blessing costs, and Forever's Legacy talent that makes it free.
Addon.SYMBOL_OF_KINGS = 21177
Addon.REAGENT_ECONOMY = 1225503

-- What each class gets first, second and so on from the automatic assignment. Warriors get no
-- Salvation: the tank would lose its threat.
---@type table<string, string[]>
Addon.PRIORITIES = {
    WARRIOR = { "kings", "might", "light", "sanctuary" },
    ROGUE = { "might", "kings", "salvation", "light" },
    PRIEST = { "wisdom", "kings", "salvation", "light" },
    DRUID = { "wisdom", "kings", "might", "light" },
    PALADIN = { "wisdom", "kings", "might", "light" },
    HUNTER = { "might", "kings", "wisdom", "salvation", "light" },
    MAGE = { "wisdom", "kings", "salvation", "light" },
    WARLOCK = { "wisdom", "kings", "salvation", "light" },
    SHAMAN = { "wisdom", "kings", "might" },
    PET = { "might", "kings" },
}
-- A mana class of which everyone in the group hits things.
Addon.MELEE_PRIORITY = { "might", "kings", "wisdom", "light" }
Addon.AURA_PRIORITY = { "devotion", "retribution", "concentration", "sanctity", "fire", "shadow", "frost" }

-- The specializations of mana classes that hit things, by LibSpecialization's Forever IDs: they want Might
-- where the rest of their class wants Wisdom.
---@type table<number, boolean>
Addon.MELEE_SPECS = {
    [11347] = true, -- Feral
    [11363] = true, -- Enhancement
    [11541] = true, -- Protection, the paladin's
    [11559] = true, -- Retribution
}
