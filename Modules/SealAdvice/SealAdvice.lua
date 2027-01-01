local _, ns = ...

-- Which seal does most with a weapon, on the tooltip of that weapon, and of the seals if you want. How it is worked out, and where the
-- numbers come from: docs/modules/which-seal.md. The window that shows each step is in Window.lua.

---@type Addon
local Addon = ns
local L = Addon.L

---@type AddonSealAdvice
local M = Addon:NewModule("SealAdvice")
M.title, M.description = L.SEALADVICE, L.SEALADVICE_DESC
M.paladinOnly = true
M.defaults = {
    profile = {
        onWeapon = true, -- on the tooltip of a weapon
        onSeal = false, -- on that of a seal
        layout = "full", -- M.LAYOUTS: a line per seal, all on one line, or the best alone
        twoHand = true, -- shows what they do with a two-hander, in your hand or in your bags
        oneHand = true, -- and with a one-hander
        source = "none", -- whose sets: our own, or the key of an adapter in Builds.lua
        compare = "none", -- also with the talents of one of the sets
        -- What most at level 60 have, by thott.bot's count of 2026-12-31: whether you have Seal of Command, and the
        -- points in Improved Seals, in Improved Judgement and in each tree; wrath: Unsealed Wrath. Shock is the build of WoWSims Forever.
        sets = {
            holy = { command = false, seals = 0, judgement = 0, wrath = false, trees = "31/7/13" },
            shock = { command = true, seals = 5, judgement = 2, wrath = false, trees = "23/0/28" },
            protection = { command = false, seals = 0, judgement = 2, wrath = false, trees = "0/35/16" },
            retribution = { command = true, seals = 5, judgement = 2, wrath = true, trees = "12/8/31" },
        },
    },
}

M.COMMAND = 20375
M.SETS = { "holy", "shock", "protection", "retribution" }
M.LAYOUTS = { "full", "line", "best" }

local JUDGEMENT_COOLDOWN = 10 -- seconds
M.IMPROVED_JUDGEMENT = 25956 -- a second less per point
M.IMPROVED_SEALS = 20224
local IMPROVED_SEALS_SHARE = 0.03 -- per point
local ATTACK_POWER = 14 -- for a point of damage per second
local HOLY = 2 -- the school, for GetSpellBonusDamage

local COMMAND_PER_MINUTE = 7 -- what the sims and other addons go by; nobody measured it on Forever yet
local COMMAND_SHARE, COMMAND_POWER = 0.7, 0.29 -- of the weapon's damage; of your spell power, before that share

---The share of Seal of Righteousness that a one-hander gives, less for a fast one.
---@param weapon AddonSealWeapon
---@return number
local function OneHand(weapon)
    return 0.85 - 0.17 * math.max(0, 2 - weapon.speed)
end

---The chance of Seal of Command, per swing.
---@param weapon AddonSealWeapon
---@return number
local function CommandChance(weapon)
    return math.min(1, weapon.speed * COMMAND_PER_MINUTE / 60)
end

-- A seal's ranks, the first one first. A rank: its spell, the level that teaches it, the last level that adds to it, its
-- hit and what a level adds to that, its Judgement and what a level adds to that. The hit of Seal of Righteousness is
-- for each second of the weapon's speed; Seal of Command's goes by the weapon alone.
---@type AddonSealStrength[]
local SEALS = {
    {
        key = "righteousness",
        perSecond = 0,
        otherwise = 0,
        absorbed = 0,
        judgementPower = 0.429,
        ranks = {
            { 20154, 1, 7, 1.08, 0.18, 15, 1.8 },
            { 21084, 1, 7, 1.08, 0.18, 15, 1.8 },
            { 20287, 10, 16, 2.16, 0.17, 26, 1.9 },
            { 20288, 18, 24, 3.52, 0.23, 41, 2.4 },
            { 20289, 26, 32, 5.41, 0.31, 60, 2.8 },
            { 20290, 34, 40, 7.85, 0.37, 82, 3.1 },
            { 20291, 42, 48, 10.82, 0.41, 107, 3.8 },
            { 20292, 50, 56, 14.07, 0.47, 137, 4.1 },
            { 20293, 58, 64, 17.86, 0.47, 170, 4.1 },
        },
        ---@param hit number
        ---@param weapon AddonSealWeapon
        ---@param power number
        ---@return number
        Hit = function(hit, weapon, power)
            if weapon.twoHand then return hit * weapon.speed * 1.2 + 0.12 * power end
            return hit * weapon.speed * OneHand(weapon) + 0.1 * power
        end,
        ---@param hit number
        ---@param weapon AddonSealWeapon
        ---@param power number
        ---@return string
        Explain = function(hit, weapon, power)
            local hand, share = weapon.twoHand and 1.2 or OneHand(weapon), weapon.twoHand and 12 or 10
            return ("%.2f × %.2f × %.2f + %d%% × %d"):format(hit, weapon.speed, hand, share, power)
        end,
    },
    {
        key = "command",
        perSecond = 0,
        otherwise = 0,
        absorbed = 0,
        judgementPower = 0.2145, -- half of it, as of the damage: the whole is for a stunned target
        ranks = {
            { 20375, 20, 28, 0, 0, 48.5, 2.8 },
            { 20915, 30, 38, 0, 0, 76.5, 3.05 },
            { 20918, 40, 48, 0, 0, 107, 2.8 },
            { 20919, 50, 58, 0, 0, 137, 3.05 },
            { 20920, 60, 68, 0, 0, 178, 3.05 },
        },
        ---@param _ number
        ---@param weapon AddonSealWeapon
        ---@param power number
        ---@return number
        Hit = function(_, weapon, power)
            return CommandChance(weapon) * COMMAND_SHARE * (weapon.damage + COMMAND_POWER * power)
        end,
        ---@param _ number
        ---@param weapon AddonSealWeapon
        ---@param power number
        ---@return string
        Explain = function(_, weapon, power)
            return ("%.1f%% × %.0f%% × (%.1f + %.0f%% × %d)"):format(
                100 * CommandChance(weapon),
                100 * COMMAND_SHARE,
                weapon.damage,
                100 * COMMAND_POWER,
                power
            )
        end,
    },
    {
        key = "fury",
        perSecond = 0,
        otherwise = 0,
        absorbed = 0,
        judgementPower = 0.352,
        absorbs = true,
        ranks = {
            { 1311649, 10, 16, 5, 0, 19, 1.4 },
            { 1311656, 18, 24, 7, 0, 30, 1.77 },
            { 20163, 26, 31, 11, 0, 44, 2.07 },
            { 20419, 34, 40, 16, 0, 61, 2.29 },
            { 20421, 42, 48, 21, 0, 79, 2.8 },
            { 20422, 50, 56, 26, 0, 101, 3.03 },
            { 20423, 58, 64, 29, 0, 125, 3.03 },
        },
        ---@param hit number
        ---@param _ AddonSealWeapon
        ---@param power number
        ---@return number
        Hit = function(hit, _, power)
            return hit + 0.082 * power
        end,
        ---@param hit number
        ---@param _ AddonSealWeapon
        ---@param power number
        ---@return string
        Explain = function(hit, _, power)
            return ("%.1f + 8.2%% × %d"):format(hit, power)
        end,
    },
}
---@type table<string, boolean>
local isAdvised = {}
for _, seal in ipairs(SEALS) do
    isAdvised[seal.key] = true
end

-- The weapon in your hand, and the best of the other kind in your bags: a two-hander or a one-hander.
---@type AddonSealWeapon, AddonSealWeapon
local worn, spare =
    { item = 0, damage = 0, speed = 0, swings = 0, twoHand = false, shield = false },
    { item = 0, damage = 0, speed = 0, swings = 0, twoHand = false, shield = false }
local shield = false -- whether you carry one, on you or in your bags

---@type AddonSealWeapon[]
local weapons = {}
---@type AddonSealTalents
local own = { command = false, seals = 0, judgement = 0, wrath = false, trees = "" }
---@type AddonSealTalents
local other = { command = false, seals = 0, judgement = 0, wrath = false, trees = "" } -- of your other specialization
---@type AddonSealSteps
local steps = {
    spell = 0,
    base = 0,
    hit = 0,
    improved = 1,
    hits = 0,
    judgementBase = 0,
    cooldown = JUDGEMENT_COOLDOWN,
    judgement = 0,
    all = 0,
}

---A number of the character sheet; nil when the game hides it.
---@param value GameValue
---@return number?
local function Number(value)
    return Addon.Readable(value) and value --[[@as number]] or nil
end

---Reads the weapon in your hand.
---@return boolean known false without one, or when the game hides its numbers
local function ReadWorn()
    local item = GetInventoryItemID("player", INVSLOT_MAINHAND)
    local low, high = UnitDamage("player")
    local least, most = Number(low), Number(high)
    local swing, haste = Number(UnitAttackSpeed("player")), Number(GetMeleeHaste())
    if not item or not least or not most or not haste or not swing or swing <= 0 then return false end
    -- What a swing does goes by the weapon's own speed; how often it comes by that with haste.
    worn.damage, worn.speed, worn.swings = (least + most) / 2, swing * (1 + haste / 100), 1 / swing
    worn.item = item
    worn.twoHand = select(4, C_Item.GetItemInfoInstant(item)) == "INVTYPE_2HWEAPON"
    return true
end

-- The weapons a paladin can hold, by subclass: whether it takes two hands.
---@type table<number, boolean>
local WEAPONS = {
    [Enum.ItemWeaponSubclass.Axe1H] = false,
    [Enum.ItemWeaponSubclass.Mace1H] = false,
    [Enum.ItemWeaponSubclass.Sword1H] = false,
    [Enum.ItemWeaponSubclass.Axe2H] = true,
    [Enum.ItemWeaponSubclass.Mace2H] = true,
    [Enum.ItemWeaponSubclass.Polearm] = true,
    [Enum.ItemWeaponSubclass.Sword2H] = true,
}

-- The best of each kind in your bags, by whether it takes two hands; read again only after the bags changed.
---@type table<boolean, AddonSealItem>
local carried = {}
local bagsStale = true

---The damage and speed of a weapon as its tooltip has them: one line says "150 - 225 Damage" at the left and "Speed 3.50"
---at the right.
---@param lines { leftText?: GameValue, rightText?: GameValue }[]
---@return number? dps
---@return number? speed
local function ReadLines(lines)
    for _, line in ipairs(lines) do
        local left, right = line.leftText, line.rightText
        if Addon.Readable(left) and Addon.Readable(right) then
            local low, high = tostring(left):match("^(%d+)%D+(%d+)")
            local whole, part = tostring(right):match("(%d+)[.,](%d+)")
            if low and whole then
                local speed = tonumber(whole .. "." .. part) --[[@as number]]
                return (tonumber(low) + tonumber(high)) / 2 / speed, speed
            end
        end
    end
end

---Keeps a weapon of the bags when it is the best of its kind.
---@param bag number
---@param slot number
---@param item number
---@param twoHand boolean
local function Keep(bag, slot, item, twoHand)
    local needs = select(5, C_Item.GetItemInfo(item))
    if (needs or 0) > UnitLevel("player") then return end
    local tip = C_TooltipInfo.GetBagItem(bag, slot) ---@diagnostic disable-line: wrong-flavor-api
    local dps, speed = ReadLines(tip and tip.lines --[[@as table[] ]] or {})
    if dps and speed and (not carried[twoHand] or dps > carried[twoHand].dps) then
        carried[twoHand] = { item = item, dps = dps, speed = speed }
    end
end

local function ReadBags()
    bagsStale = false
    wipe(carried)
    local held = GetInventoryItemID("player", INVSLOT_OFFHAND)
    shield = held ~= nil and select(4, C_Item.GetItemInfoInstant(held)) == "INVTYPE_SHIELD"
    for bag = 0, NUM_BAG_SLOTS do
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            local item = C_Container.GetContainerItemID(bag, slot)
            if item then
                local _, _, _, place, _, class, subclass = C_Item.GetItemInfoInstant(item)
                shield = shield or place == "INVTYPE_SHIELD"
                local twoHand = WEAPONS[subclass]
                if class == Enum.ItemClass.Weapon and twoHand ~= nil then Keep(bag, slot, item, twoHand) end
            end
        end
    end
end

---Takes a weapon as if you held it. Your attack power and spell power stay those of now.
---@param weapon AddonSealWeapon what it writes to
---@param item number
---@param twoHand boolean
---@param dps number
---@param speed number
---@return boolean known false when the game hides your attack power
local function Imagine(weapon, item, twoHand, dps, speed)
    local base, plus, minus = UnitAttackPower("player")
    local power, more, less = Number(base), Number(plus), Number(minus)
    local haste = Number(GetMeleeHaste())
    if not power or not more or not less or not haste then return false end
    weapon.item, weapon.twoHand, weapon.speed = item, twoHand, speed
    weapon.swings = (1 + haste / 100) / speed
    weapon.damage = speed * (dps + (power + more + less) / ATTACK_POWER)
    return true
end

---Reads the best weapon in your bags of the kind you do not hold.
---@return boolean known
local function ReadSpare()
    local other = carried[not worn.twoHand]
    return other ~= nil and Imagine(spare, other.item, not worn.twoHand, other.dps, other.speed)
end

---Your best rank of a seal.
---@param seal AddonSealStrength
---@return number[]?
local function Rank(seal)
    for index = #seal.ranks, 1, -1 do
        if C_SpellBook.IsSpellKnown(seal.ranks[index][1]) then return seal.ranks[index] end
    end
end

---The rank of a seal that somebody of your level has.
---@param seal AddonSealStrength
---@return number[]?
local function RankAtLevel(seal)
    for index = #seal.ranks, 1, -1 do
        if seal.ranks[index][2] <= UnitLevel("player") then return seal.ranks[index] end
    end
end

---Takes over what counts for the seals.
---@param into AddonSealTalents
---@param talents AddonTalents
function M.Take(into, talents)
    into.command = talents.points[M.COMMAND] ~= nil
    into.seals, into.judgement = talents.points[M.IMPROVED_SEALS] or 0, talents.points[M.IMPROVED_JUDGEMENT] or 0
    into.wrath, into.trees = talents.points[Addon.UNSEALED_WRATH] ~= nil, talents.trees
end

---Your own talents, those of your other specialization, or those of a set of the options.
---@param set string?
---@return AddonSealTalents
local function Talents(set)
    if set == "other" then return other end
    if set then return M.Borrowed(set) or M.db.profile.sets[set] end
    return own
end

---What a seal does with a weapon, without crits, misses and resists. The steps are in the table it gives, which the next
---call writes over.
---@param seal AddonSealStrength
---@param weapon AddonSealWeapon
---@param power number your spell power
---@param set string? of the options; without one your own talents
---@return AddonSealSteps? steps nil when you would not have the seal
local function Work(seal, weapon, power, set)
    local talents = Talents(set)
    local rank = Rank(seal)
    if set and seal.key == "command" then rank = talents.command and (rank or RankAtLevel(seal)) or nil end
    if not rank then return end
    local spell, from, to, hit, hitPerLevel, judgement, judgementPerLevel = unpack(rank)
    local levels = math.max(0, math.min(UnitLevel("player"), to) - from)
    steps.spell, steps.base = spell, hit + hitPerLevel * levels
    steps.hit = seal.Hit(steps.base, weapon, power)
    steps.improved = 1 + IMPROVED_SEALS_SHARE * talents.seals
    steps.hits = steps.improved * weapon.swings * steps.hit
    steps.judgementBase = judgement + judgementPerLevel * levels
    steps.cooldown = JUDGEMENT_COOLDOWN - talents.judgement
    steps.judgement = steps.improved * (steps.judgementBase + seal.judgementPower * power) / steps.cooldown
    steps.all = steps.hits + steps.judgement
    return steps
end
M.Work = Work

---@type AddonSealStrength[]
local found = {} -- the best first

---@param one AddonSealStrength
---@param other AddonSealStrength
---@return boolean
local function DoesMore(one, other)
    if one.perSecond == other.perSecond then return one.otherwise > other.otherwise end
    return one.perSecond > other.perSecond
end

---The seals with what each does with a weapon, the best first: `perSecond` with the talents of `set` and `otherwise` with
---those of `against`, 0 when you would not have it. The next call writes over it.
---@param weapon AddonSealWeapon
---@param power number
---@param set string? without one your own talents
---@param against string?
---@return AddonSealStrength[]
function M.Compare(weapon, power, set, against)
    wipe(found)
    for _, seal in ipairs(SEALS) do
        local now = Work(seal, weapon, power, set)
        seal.perSecond, seal.absorbed = now and now.all or 0, now and now.hits or 0
        local other = against and Work(seal, weapon, power, against)
        seal.otherwise = other and other.all or 0
        if seal.perSecond > 0 or seal.otherwise > 0 then found[#found + 1] = seal end
    end
    table.sort(found, DoesMore)
    return found
end

---@type AddonSealEcho
local echo = { main = 0, other = 0, mainHits = 0, otherHits = 0, judgement = 0, all = 0 }

---What switching seals does with Unsealed Wrath: each swing that lands leaves a copy of its seal, and the first with
---another seal sets them off, each with its normal chance. So with three swings of one seal and one of another, every hit
---counts twice. It takes the two seals that do most, and for Judgement the one of the three.
---@param weapon AddonSealWeapon
---@param power number
---@param set string?
---@return AddonSealEcho? echo nil without the talent or a second seal; the next call writes over it
function M.Echo(weapon, power, set)
    if not Talents(set).wrath then return end
    echo.all = 0
    for _, main in ipairs(SEALS) do
        local work = Work(main, weapon, power, set)
        local hits, judgement = work and work.hits or 0, work and work.judgement or 0
        for _, other in ipairs(SEALS) do
            local second = hits > 0 and other ~= main and Work(other, weapon, power, set)
            local all = second and 2 * (Addon.MOST_COPIES * hits + second.hits) / (Addon.MOST_COPIES + 1) + judgement
            if second and all and all > echo.all then
                echo.main, echo.other, echo.all = main.ranks[1][1], other.ranks[1][1], all
                echo.mainHits, echo.otherHits, echo.judgement = hits, second.hits, judgement
            end
        end
    end
    return echo.all > 0 and echo or nil
end

---The seals of a switch: "3 × Seal of Command, 1 × Seal of Righteousness".
---@param switch AddonSealEcho
---@return string
function M.EchoName(switch)
    return ("%d × %s, 1 × %s"):format(
        Addon.MOST_COPIES,
        C_Spell.GetSpellName(switch.main) or "",
        C_Spell.GetSpellName(switch.other) or ""
    )
end

---Reads what of you counts for every weapon: your talents and what is in your bags.
---@return number? power your spell power; nil when the game hides it
local function ReadYou()
    if bagsStale then ReadBags() end
    M.Take(own, Addon.Talents())
    return Number(GetSpellBonusDamage(HOLY))
end

---The weapons to compare with: the one in your hand, then the other kind from your bags, as the options want them.
---@return AddonSealWeapon[] weapons none when the game hides its numbers; the next call writes over it
---@return number power your spell power
function M.Weapons()
    wipe(weapons)
    local power, profile = ReadYou(), M.db.profile
    if not power or not ReadWorn() then return weapons, 0 end
    for _, weapon in ipairs({ worn, ReadSpare() and spare or nil }) do
        if weapon.twoHand and profile.twoHand or not weapon.twoHand and profile.oneHand then
            weapon.shield = shield and not weapon.twoHand
            weapons[#weapons + 1] = weapon
        end
    end
    return weapons, power
end

---The points per tree and the talents that count: "12/8/31, Seal of Command, Improved Seals 5, Improved Judgement 2".
---@param set string? without one your own
---@return string
function M.TalentText(set)
    local talents = Talents(set)
    local text = ("%s %d, %s %d"):format(
        C_Spell.GetSpellName(M.IMPROVED_SEALS),
        talents.seals,
        C_Spell.GetSpellName(M.IMPROVED_JUDGEMENT),
        talents.judgement
    )
    if talents.command then text = C_Spell.GetSpellName(M.COMMAND) .. ", " .. text end
    if talents.wrath then text = text .. ", " .. C_Spell.GetSpellName(Addon.UNSEALED_WRATH) end
    return talents.trees ~= "" and talents.trees .. ", " .. text or text
end

---@param set string
---@return string
function M.SetName(set)
    return set == "other" and L.SEALADVICE_OTHER or M.BorrowedName(set) or L["COOLDOWNS_BUILD_" .. set:upper()]
end

---The line above the numbers of a weapon.
---@param weapon AddonSealWeapon
---@return string
function M.WeaponTitle(weapon)
    local name = Addon.WithIcon(C_Item.GetItemIconByID(weapon.item), C_Item.GetItemNameByID(weapon.item) or "")
    return (weapon == worn and L.SEALADVICE_WORN or L.SEALADVICE_SPARE):format(name)
end

---Reads the talents of your other specialization.
---@return boolean known false when you have only one
function M.ReadOther()
    local talents = Addon.OtherTalents()
    if talents then M.Take(other, talents) end
    return talents ~= nil
end

---The set of talents to compare with.
---@return string? set
local function Against()
    local set = M.db.profile.compare
    if set == "other" then return M.ReadOther() and set or nil end
    -- Not one of another addon that is gone.
    return tContains(M.Sets(), set) and set or nil
end

---@param number number
---@return string
local function Shown(number)
    return number > 0 and ("%.1f"):format(number) or "-"
end

---@type AddonSealWeapon
local pointed = { item = 0, damage = 0, speed = 0, swings = 0, twoHand = false, shield = false } -- the one the mouse is on

---@param number number
---@param otherwise number
---@param against string?
---@return string
local function Numbers(number, otherwise, against)
    return against and ("%s (%s)"):format(Shown(number), Shown(otherwise)) or Shown(number)
end

---What Unsealed Wrath makes of it, when you or the set to compare with have that.
---@param weapon AddonSealWeapon
---@param power number
---@param against string?
---@return string? seals
---@return string? numbers
local function Switch(weapon, power, against)
    local now = M.Echo(weapon, power)
    local name, all = now and M.EchoName(now), now and now.all or 0
    local other = against and M.Echo(weapon, power, against)
    if not name and not other then return end
    return name or other and M.EchoName(other), Numbers(all, other and other.all or 0, against)
end

---Adds the seals with a weapon to a tooltip on one line: a picture and a number each, or the name of the best alone.
---@param tooltip GameTooltip
---@param weapon AddonSealWeapon
---@param power number
---@param seals AddonSealStrength[]
---@param against string?
local function AddLine(tooltip, weapon, power, seals, against)
    ---@type string[]
    local parts = {}
    if weapon ~= pointed then parts[1] = Addon.WithIcon(C_Item.GetItemIconByID(weapon.item), "") end
    for index, seal in ipairs(seals) do
        local spell, text = seal.ranks[1][1], Numbers(seal.perSecond, seal.otherwise, against)
        local best = M.db.profile.layout == "best"
        if best then text = (C_Spell.GetSpellName(spell) or "") .. " " .. text end
        if index == 1 then text = "|cff1aff1a" .. text .. "|r" end
        if index == 1 or not best then parts[#parts + 1] = Addon.WithIcon(C_Spell.GetSpellTexture(spell), text) end
    end
    local _, numbers = Switch(weapon, power, against)
    if numbers then parts[#parts + 1] = Addon.WithIcon(C_Spell.GetSpellTexture(Addon.UNSEALED_WRATH), numbers) end
    tooltip:AddLine(table.concat(parts, "  "), 1, 1, 1)
end

---Adds the seals with a weapon to a tooltip, when there is something to compare.
---@param tooltip GameTooltip
---@param weapon AddonSealWeapon
---@param power number
---@param title string
---@param against string?
---@return boolean added
local function AddWeapon(tooltip, weapon, power, title, against)
    local seals = M.Compare(weapon, power, nil, against)
    if #seals < 2 then return false end
    if M.db.profile.layout ~= "full" then
        AddLine(tooltip, weapon, power, seals, against)
        return true
    end
    tooltip:AddLine(" ")
    tooltip:AddLine(title)
    for index, seal in ipairs(seals) do
        local text = Numbers(seal.perSecond, seal.otherwise, against)
        if seal.absorbs and weapon.shield then text = L.SEALADVICE_ABSORBS:format(text, seal.absorbed) end
        local r, g, b = 1, 1, 1
        if index == 1 then
            r, g, b = 0.1, 1, 0.1
        end
        local spell = seal.ranks[1][1]
        local name = Addon.WithIcon(C_Spell.GetSpellTexture(spell), C_Spell.GetSpellName(spell) or "")
        tooltip:AddDoubleLine(name, text, r, g, b, r, g, b)
    end
    local name, numbers = Switch(weapon, power, against)
    if name and numbers then
        local icon = C_Spell.GetSpellTexture(Addon.UNSEALED_WRATH)
        tooltip:AddDoubleLine(Addon.WithIcon(icon, name), numbers, 1, 1, 1, 1, 1, 1)
    end
    return true
end

---Adds what the numbers are for: the talents, when there are two.
---@param tooltip GameTooltip
---@param against string?
local function AddNotes(tooltip, against)
    if M.db.profile.layout ~= "full" then return end
    if against then
        tooltip:AddLine(" ")
        tooltip:AddLine(L.SEALADVICE_OWN:format(M.TalentText()), 1, 1, 1, true)
        tooltip:AddLine(L.SEALADVICE_BRACKETS:format(M.SetName(against), M.TalentText(against)), 1, 1, 1, true)
    end
end

---@param tooltip GameTooltip
---@param data { id: GameValue }
local function OnSpellTooltip(tooltip, data)
    if not M:IsEnabled() or not M.db.profile.onSeal or not Addon.Readable(data.id) then return end
    local shown = Addon.sealBySpell[data.id]
    if not shown or not isAdvised[shown.key] then return end
    local any, against = false, Against()
    local list, power = M.Weapons()
    for _, weapon in ipairs(list) do
        any = AddWeapon(tooltip, weapon, power, M.WeaponTitle(weapon), against) or any
    end
    if any then AddNotes(tooltip, against) end
end

---@param tooltip GameTooltip
---@param data { id: GameValue, lines?: { leftText?: GameValue, rightText?: GameValue }[] }
local function OnItemTooltip(tooltip, data)
    if not M:IsEnabled() or not M.db.profile.onWeapon or not Addon.Readable(data.id) then return end
    local item = data.id --[[@as number]]
    local _, _, _, _, _, class, subclass = C_Item.GetItemInfoInstant(item)
    local twoHand = WEAPONS[subclass]
    if class ~= Enum.ItemClass.Weapon or twoHand == nil then return end
    local dps, speed = ReadLines(data.lines or {})
    local power = ReadYou()
    if not dps or not speed or not power or not Imagine(pointed, item, twoHand, dps, speed) then return end
    pointed.shield = shield and not twoHand
    local against = Against()
    if AddWeapon(tooltip, pointed, power, L.SEALADVICE_TITLE, against) then AddNotes(tooltip, against) end
end

TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Spell, OnSpellTooltip)
TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, OnItemTooltip)

function M:OnBags()
    bagsStale = true
    self:RefreshWindow()
end

function M:OnEnable()
    bagsStale = true
    self:RegisterEvent("BAG_UPDATE_DELAYED", "OnBags")
    self:RegisterEvent("PLAYER_EQUIPMENT_CHANGED", "OnBags")
    self:RegisterEvent("PLAYER_LEVEL_UP", "OnBags")
    self:RegisterEvent("TRAIT_CONFIG_UPDATED", "RefreshWindow")
end
