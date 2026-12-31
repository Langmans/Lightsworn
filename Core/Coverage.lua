local _, ns = ...

-- The matrix's data: for each class in the group and each blessing who gives it, how many have it and
-- when the first runs out. Pure. Runs on every buff change, so its tables are made once and reused.

---@type Addon
local Addon = ns

-- How a cell is doing. none: nobody should have it. extra: nobody should, but someone does. unknown:
-- nobody's buffs can be read.
Addon.status = Addon.SelfKeyed({ "none", "extra", "unknown", "missing", "some", "good" })
local status = Addon.status

local Coverage = {}
Addon.Coverage = Coverage

---@return AddonCoverage
function Coverage.New()
    ---@type table<string, AddonRow>
    local pool = {}
    for _, class in ipairs(Addon.CLASS_ORDER) do
        ---@type table<string, AddonCell>
        local cells = {}
        for _, key in ipairs(Addon.BLESSING_ORDER) do
            cells[key] = { key = key, class = class, paladins = {} } --[[@as AddonCell]]
        end
        pool[class] = { class = class, count = 0, cells = cells, given = 0, due = 0 }
    end
    return { pool = pool, rows = {}, byClass = {}, columns = {} }
end

---@param cell AddonCell
local function Reset(cell)
    wipe(cell.paladins)
    cell.mine, cell.status, cell.expires, cell.giver = false, status.none, nil, nil
    cell.have, cell.total, cell.unknown, cell.exceptions, cell.extra = 0, 0, 0, 0, 0
end

---Whether a player has a blessing now; nil when their buffs can't be read.
---@param buffs table<string, number>? blessing -> when it runs out, 0 for never
---@param key string
---@param now number
---@return boolean?
function Coverage.Has(buffs, key, now)
    if not buffs then return nil end
    local expires = buffs[key]
    return expires ~= nil and (expires == 0 or expires > now)
end
local Has = Coverage.Has

---Adds one player who should have something to a count.
---@param count AddonCount
---@param buffs table<string, number>?
---@param key string
---@param till number until when it must last
---@return boolean? has nil when their buffs can't be read
function Coverage.Tally(count, buffs, key, till)
    local has = Has(buffs, key, till)
    count.total = count.total + 1
    if has == nil then
        count.unknown = count.unknown + 1
    elseif has then
        count.have = count.have + 1
        local expires = buffs and buffs[key] or 0
        if expires > 0 and (not count.expires or expires < count.expires) then count.expires = expires end
    end
    return has
end

---Counts one player in one cell.
---@param cell AddonCell
---@param plan AddonPlan
---@param member AddonMember
---@param buffs table<string, number>?
---@param now number
local function Count(cell, plan, member, buffs, now)
    local expected, exception = false, false
    for name, paladin in pairs(plan.paladins) do
        local byClass = paladin.assign[member.class] == cell.key
        local gives = plan.BlessingFor(paladin, member) == cell.key
        expected = expected or gives
        exception = exception or gives ~= byClass
        if gives and name == plan.me then cell.mine = true end
        if gives and not byClass and (not cell.giver or name < cell.giver) then cell.giver = name end
    end
    if exception then cell.exceptions = cell.exceptions + 1 end

    if expected then
        Coverage.Tally(cell, buffs, cell.key, now)
    elseif Has(buffs, cell.key, now) then
        cell.extra = cell.extra + 1
    end
end

---How a counted cell is doing.
---@param cell AddonCount
---@return string
function Coverage.StatusOf(cell)
    if cell.total == 0 then return cell.extra > 0 and status.extra or status.none end
    if cell.unknown == cell.total then return status.unknown end
    if cell.have + cell.unknown == cell.total then return status.good end
    return cell.have == 0 and status.missing or status.some
end

---Whether a column belongs in the matrix: always, but for a talent's only once a paladin has it.
---@param plan AddonPlan
---@param key string
---@return boolean
local function Needed(plan, key)
    if not Addon.blessingDefs[key].optional then return true end
    for _, paladin in pairs(plan.paladins) do
        if paladin.known[key] then return true end
    end
    return false
end

---Computes the coverage again. Players offline or dead are left out: nobody can bless them.
---@param coverage AddonCoverage
---@param plan AddonPlan
---@param members AddonMember[]
---@param buffs table<string, table<string, number>> player -> their blessings
---@param now number
function Coverage.Build(coverage, plan, members, buffs, now)
    for _, row in pairs(coverage.pool) do
        row.count = 0
        for _, cell in pairs(row.cells) do
            Reset(cell)
        end
    end
    for _, member in ipairs(members) do
        local row = coverage.pool[member.class]
        row.count = row.count + 1
        if member.online and not member.dead then
            for _, cell in pairs(row.cells) do
                Count(cell, plan, member, buffs[member.name], now)
            end
        end
    end

    wipe(coverage.rows)
    wipe(coverage.byClass)
    wipe(coverage.columns)
    local names = plan:Names()
    for _, class in ipairs(Addon.CLASS_ORDER) do
        local row = coverage.pool[class]
        if row.count > 0 then
            coverage.rows[#coverage.rows + 1] = row
            coverage.byClass[class] = row
            for _, cell in pairs(row.cells) do
                cell.status = Coverage.StatusOf(cell)
            end
            for _, name in ipairs(names) do
                local cell = row.cells[plan.paladins[name].assign[class] or ""]
                if cell then
                    cell.paladins[#cell.paladins + 1] = name
                    cell.mine = cell.mine or name == plan.me
                end
            end
        end
    end
    for _, key in ipairs(Addon.BLESSING_ORDER) do
        if Needed(plan, key) then coverage.columns[#coverage.columns + 1] = key end
    end
end

---Whether another paladin keeps the same Judgement on the boss.
---@param plan AddonPlan
---@param name string
---@return boolean
function Coverage.SealConflict(plan, name)
    local seal = plan.paladins[name].seal
    for other, paladin in pairs(plan.paladins) do
        if seal and other ~= name and paladin.seal == seal then return true end
    end
    return false
end

---Whether another paladin whose aura reaches the same players holds the same one.
---@param plan AddonPlan
---@param name string
---@param groupOf fun(name: string): number? the raid group a paladin is in
---@return boolean
function Coverage.AuraConflict(plan, name, groupOf)
    local aura = plan.paladins[name].aura
    if not aura then return false end
    local raidWide = Addon.auraDefs[aura].raidWide
    for other, paladin in pairs(plan.paladins) do
        if other ~= name and paladin.aura == aura and (raidWide or groupOf(other) == groupOf(name)) then return true end
    end
    return false
end
