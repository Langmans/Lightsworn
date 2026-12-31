local _, ns = ...

-- The automatic assignment: each class's blessings in order of priority (Core\Data.lua), each to the
-- paladin who does it best; the auras the same way per raid group. It reads only who tanks from the
-- game, and says who should give what; Core\Edit.lua makes it so.

---@type Addon
local Addon = ns

local AutoAssign = {}
Addon.AutoAssign = AutoAssign

-- What the player wants otherwise: the profile's, once there is one.
---@type AddonWishes
AutoAssign.wishes = { skip = {}, players = {}, first = {}, never = {} }

---Whether a class never gets a blessing: nobody does, or only they don't.
---@param class string
---@param key string
---@return boolean
function AutoAssign.IsNever(class, key)
    local wishes = AutoAssign.wishes
    local skipped = wishes.skip[class]
    return wishes.never[key] or skipped ~= nil and skipped[key] or false
end

---An order of priority with the one wished for in front, and without those the class never gets.
---@param keys string[]
---@param first string?
---@param class string? none for the auras
---@return string[]
local function Order(keys, first, class)
    ---@type string[]
    local order = {}
    ---@param key string
    local function Add(key)
        if not class or not AutoAssign.IsNever(class, key) then order[#order + 1] = key end
    end
    if first then Add(first) end
    for _, key in ipairs(keys) do
        if key ~= first then Add(key) end
    end
    return order
end

---@param known table<string, AddonKnown>
---@return number
local function Size(known)
    local n = 0
    for _ in pairs(known) do
        n = n + 1
    end
    return n
end

---How little a paladin is to be preferred among equals: the more they can do else the less, and one
---without an addon, of whom it is a guess, last.
---@param paladin AddonPaladin
---@param known table<string, AddonKnown>
---@return number
local function Reserve(paladin, known)
    return paladin.heard and Size(known) or math.huge
end

---The paladin of `free` who gives `key` best: the higher rank, then more talent points, then the one
---with the least in reserve. Names come in order, so the first of equals wins.
---@param plan AddonPlan
---@param free string[]
---@param key string
---@param field "known"|"auras"|"seals"
---@return number? index in free
local function Best(plan, free, key, field)
    local best, bestRank, bestTalent, bestReserve = nil, 0, 0, 0
    for index, name in ipairs(free) do
        local paladin = plan.paladins[name]
        ---@type table<string, AddonKnown>
        local known = paladin[field]
        local spell = known[key]
        if spell then
            local rank, talent, reserve = spell.rank, spell.talent, Reserve(paladin, known)
            local better = not best or rank > bestRank
            if not better and rank == bestRank then
                better = talent > bestTalent or (talent == bestTalent and reserve < bestReserve)
            end
            if better then
                best, bestRank, bestTalent, bestReserve = index, rank, talent, reserve
            end
        end
    end
    return best
end

---How well a paladin gives `key`: the rank counts first, then the talent points.
---@param plan AddonPlan
---@param name string
---@param key string
---@param field "known"|"auras"|"seals"
---@return number score -math.huge when they can't
local function Score(plan, name, key, field)
    ---@type table<string, AddonKnown>
    local known = plan.paladins[name][field]
    local spell = known[key]
    return spell and spell.rank * 16 + spell.talent or -math.huge
end

---Hands `keys` out in order, one per paladin, each to the best of who is left. Then two trade as
---long as that makes them better together: who has the talent for Might gives it, though Kings came
---first.
---@param plan AddonPlan
---@param free string[] emptied of who gets one
---@param keys string[]
---@param field "known"|"auras"|"seals"
---@return table<string, string> given name -> key
local function HandOut(plan, free, keys, field)
    ---@type table<string, string>
    local given = {}
    ---@type string[]
    local givers = {}
    for _, key in ipairs(keys) do
        local best = Best(plan, free, key, field)
        if best then
            local name = table.remove(free, best)
            given[name] = key
            givers[#givers + 1] = name
        end
    end
    local traded
    repeat
        traded = false
        for index, one in ipairs(givers) do
            for other = index + 1, #givers do
                local two = givers[other]
                local mine, theirs = given[one], given[two]
                local now = Score(plan, one, mine, field) + Score(plan, two, theirs, field)
                if Score(plan, one, theirs, field) + Score(plan, two, mine, field) > now then
                    given[one], given[two] = theirs, mine
                    traded = true
                end
            end
        end
    until not traded
    return given
end

---Whether everyone of a class who is here hits things.
---@param class string
---@param members AddonMember[]
---@return boolean
local function AllMelee(class, members)
    local melee = false
    for _, member in ipairs(members) do
        if member.class == class then
            if not member.melee then return false end
            melee = true
        end
    end
    return melee
end

---The order a class wants its blessings in. Who hits things has no use for a wish for Wisdom.
---@param class string
---@param members AddonMember[]
---@return string[]
local function Priorities(class, members)
    ---@type string?
    local first = AutoAssign.wishes.first[class]
    if not AllMelee(class, members) then return Order(Addon.PRIORITIES[class], first, class) end
    return Order(Addon.MELEE_PRIORITY, first ~= "wisdom" and first or nil, class)
end

---A blessing per class for every paladin you may change, around those of the ones you may not.
---@param plan AddonPlan
---@param classes string[]
---@param members AddonMember[]
---@param canEdit fun(name: string): boolean
---@return table<string, table<string, string>> rows name -> class -> blessing
function AutoAssign.Blessings(plan, classes, members, canEdit)
    ---@type table<string, table<string, string>>
    local rows = {}
    local names = plan:Names()
    for _, name in ipairs(names) do
        if canEdit(name) then rows[name] = {} end
    end
    for _, class in ipairs(classes) do
        ---@type string[]
        local free = {}
        ---@type table<string, boolean>
        local taken = {}
        for _, name in ipairs(names) do
            if rows[name] then
                free[#free + 1] = name
            else
                taken[plan.paladins[name].assign[class] or ""] = true
            end
        end
        ---@type string[]
        local keys = {}
        for _, key in ipairs(Priorities(class, members)) do
            if not taken[key] then keys[#keys + 1] = key end
        end
        for name, key in pairs(HandOut(plan, free, keys, "known")) do
            rows[name][class] = key
        end
    end
    return rows
end

---What a player gets from a paladin with what is handed out so far.
---@param plan AddonPlan
---@param rows table<string, table<string, string>>
---@param overrides table<string, table<string, string>>
---@param name string
---@param member AddonMember
---@return string?
local function Gets(plan, rows, overrides, name, member)
    if not rows[name] then return plan.BlessingFor(plan.paladins[name], member) end
    return overrides[name][member.name] or rows[name][member.class]
end

---What a player always gets, when nobody gives it yet: from the paladin whose blessing they miss least for it.
---@param plan AddonPlan
---@param rows table<string, table<string, string>>
---@param overrides table<string, table<string, string>>
---@param member AddonMember
---@param members AddonMember[]
local function GrantWish(plan, rows, overrides, member, members)
    ---@type string?
    local wish = AutoAssign.wishes.players[member.name]
    if not wish then return end
    ---@type table<string, number>
    local place = {}
    for index, key in ipairs(Priorities(member.class, members)) do
        place[key] = index
    end
    ---@type string?
    local giver
    local least = 0
    for _, name in ipairs(plan:Names()) do
        local key = Gets(plan, rows, overrides, name, member)
        if key == wish then return end
        local missed = place[key or ""] or math.huge
        if rows[name] and plan.paladins[name].known[wish] and missed > least then
            giver, least = name, missed
        end
    end
    if giver then overrides[giver][member.name] = wish end
end

---A tank's own blessing instead of their class's Salvation, which would lose them the boss: the first of
---their class's order the class has from nobody and their giver knows. Not for a tank who always gets it.
---@param plan AddonPlan
---@param rows table<string, table<string, string>>
---@param overrides table<string, table<string, string>>
---@param member AddonMember
---@param members AddonMember[]
local function SpareTank(plan, rows, overrides, member, members)
    if AutoAssign.wishes.players[member.name] == "salvation" then return end
    ---@type string?
    local giver
    for _, name in ipairs(plan:Names()) do
        if rows[name] and Gets(plan, rows, overrides, name, member) == "salvation" then giver = name end
    end
    if not giver then return end
    for _, key in ipairs(Priorities(member.class, members)) do
        local given = key == "salvation" or not plan.paladins[giver].known[key]
        for _, name in ipairs(plan:Names()) do
            given = given or Gets(plan, rows, overrides, name, member) == key
        end
        if not given then
            overrides[giver][member.name] = key
            return
        end
    end
end

---The exceptions to those rows: what a player always gets; a tank whose class gets Salvation gets a blessing
---of their own from who gives it; a player of a mana class who hits things gets Might from the paladin who
---gives their class Wisdom, unless the class has Might already.
---@param plan AddonPlan
---@param rows table<string, table<string, string>> from Blessings
---@param members AddonMember[]
---@return table<string, table<string, string>> overrides name -> player -> blessing
function AutoAssign.Overrides(plan, rows, members)
    ---@type table<string, table<string, string>>
    local overrides = {}
    for name in pairs(rows) do
        overrides[name] = {}
    end
    if not AutoAssign.wishes.single then return overrides end
    for _, member in ipairs(members) do
        GrantWish(plan, rows, overrides, member, members)
        if Addon.Tanks(member) then SpareTank(plan, rows, overrides, member, members) end
    end
    for _, member in ipairs(members) do
        local asks = AutoAssign.wishes.players[member.name] == "wisdom"
        if member.melee and not asks and not AutoAssign.IsNever(member.class, "might") then
            ---@type string?
            local giver
            local hasMight = false
            for _, name in ipairs(plan:Names()) do
                local key = Gets(plan, rows, overrides, name, member)
                hasMight = hasMight or key == "might"
                if key == "wisdom" and rows[name] and plan.paladins[name].known.might then giver = name end
            end
            if giver and not hasMight then overrides[giver][member.name] = "might" end
        end
    end
    return overrides
end

---Where an aura counts once: the raid, or the paladin's own group.
---@param key string
---@param group number
---@return string
function AutoAssign.Place(key, group)
    return Addon.auraDefs[key].raidWide and key or key .. group
end
local Place = AutoAssign.Place

---The aura to expect from a paladin you don't assign: the one in the plan, but from one without an
---addon rather the one they run.
---@param plan AddonPlan
---@param name string
---@return string?
function AutoAssign.AuraOf(plan, name)
    local paladin = plan.paladins[name]
    return not paladin.heard and Addon.running[name] or paladin.aura
end
local AuraOf = AutoAssign.AuraOf

---A seal for every paladin you may change, as long as there are any: no two the same.
---@param plan AddonPlan
---@param canEdit fun(name: string): boolean
---@return table<string, string> seals name -> seal
function AutoAssign.Seals(plan, canEdit)
    ---@type string[], string[]
    local free, keys = {}, {}
    ---@type table<string, boolean>
    local given = {}
    for _, name in ipairs(plan:Names()) do
        local seal = plan.paladins[name].seal
        if canEdit(name) then
            free[#free + 1] = name
        elseif seal then
            given[seal] = true
        end
    end
    for _, key in ipairs(Order(Addon.SEAL_ORDER, AutoAssign.wishes.seal)) do
        if not given[key] then keys[#keys + 1] = key end
    end
    return HandOut(plan, free, keys, "seals")
end

---An aura for every paladin you may change: no two the same where both reach.
---@param plan AddonPlan
---@param groupOf fun(name: string): number?
---@param canEdit fun(name: string): boolean
---@return table<string, string> auras name -> aura
function AutoAssign.Auras(plan, groupOf, canEdit)
    ---@type table<string, string>
    local auras = {}
    ---@type table<string, boolean>
    local given = {}
    ---@type table<number, string[]>
    local groups = {}
    ---@type number[]
    local order = {}
    for _, name in ipairs(plan:Names()) do
        local group = groupOf(name) or 1
        local aura = AuraOf(plan, name)
        if canEdit(name) then
            if not groups[group] then
                groups[group] = {}
                order[#order + 1] = group
            end
            table.insert(groups[group], name)
        elseif aura then
            given[Place(aura, group)] = true
        end
    end
    table.sort(order)
    local priority = Order(Addon.AURA_PRIORITY, AutoAssign.wishes.aura)
    for _, group in ipairs(order) do
        ---@type string[]
        local keys = {}
        for _, key in ipairs(priority) do
            if Addon.auras[key] and not given[Place(key, group)] then keys[#keys + 1] = key end
        end
        for name, key in pairs(HandOut(plan, groups[group], keys, "auras")) do
            auras[name] = key
            given[Place(key, group)] = true
        end
    end
    return auras
end
