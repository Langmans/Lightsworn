local _, ns = ...

-- Who is next: for each class and blessing of yours who needs it most and what to cast on them, and of all of them,
-- your own aura and Righteous Fury included, what a press of the key casts. Every look of the bar goes by it.

---@type Addon
local Addon = ns
local status = Addon.status

local Casts = { SKIP_MINUTES = 5, calm = false }
Addon.BarCasts = Casts

local RUNNING_OUT = 100 -- how much less it counts that somebody's blessing runs out than that it is gone
local HIDDEN = 10000 -- the same for somebody out of sight: less than one in sight, however large the raid

---@type AddonNextCast
local nextCast = {}
-- Who was skipped, by name, and until when.
---@type table<string, number>
local skipped = {}

---Leaves a player for later: nothing offers them for a few minutes, but their own square.
---@param name string
function Casts.Skip(name)
    skipped[name] = GetTime() + Casts.SKIP_MINUTES * 60
    Addon:UpdateBar()
end

---@param member AddonMember
---@return boolean
local function IsSkipped(member)
    return (skipped[member.name] or 0) > GetTime()
end

---Whether a blessing of yours can reach a player now.
---@param member AddonMember
---@param spell string
---@return boolean
local function InReach(member, spell)
    if not member.online or member.dead or not member.visible then return false end
    local inRange = C_Spell.IsSpellInRange(spell, member.unit)
    -- The client may not say; then let the cast find out.
    return not Addon.Readable(inRange) or inRange == true
end

---What gives one player a blessing: with the left button and with the right. Nothing when it can't reach them.
---@param member AddonMember
---@param key string
---@return string? left the greater blessing when their class should get that
---@return string? plain
function Casts.For(member, key)
    local plain = Addon:CastFor(key, member)
    if not plain or not InReach(member, plain) then return end
    return Addon:WantsGreater(member.class, key) and Addon:CastFor(key, member, true) or plain, plain
end

---The player of a class who needs your blessing most: one without it, else the first to run out. Who was
---out of sight, or skipped, comes after all others who need it.
---@param class string
---@param key string
---@return AddonMember?
local function Neediest(class, key)
    ---@type AddonMember?, number
    local best, bestExpires = nil, math.huge
    local me = Addon.me --[[@as AddonPaladin]]
    for _, member in ipairs(Addon.members) do
        if member.class == class and Addon.plan.BlessingFor(me, member) == key then
            local spell = Addon:CastFor(key, member)
            if spell and InReach(member, spell) then
                local buffs = Addon.buffs[member.name]
                local has = Addon.Coverage.Has(buffs, key, GetTime())
                local expires = has and buffs[key] or 0
                -- Never runs out: last of all.
                if has and expires == 0 then expires = math.huge end
                if Addon.OutOfSight(member.unit) or IsSkipped(member) then
                    expires = math.max(expires, GetTime() + Addon:BlessingLasting(member, key))
                end
                if not best or expires < bestExpires then
                    best, bestExpires = member, expires
                end
            end
        end
    end
    return best
end

---Whether a player misses your blessing now, or has it for too short.
---@param member AddonMember
---@param key string
---@return boolean
local function IsDue(member, key)
    return not Addon.Coverage.Has(Addon.buffs[member.name], key, GetTime() + Addon:BlessingLasting(member, key))
end

---How many players need a blessing of yours: they miss it, or have it for too short.
---@param cell AddonCell
---@return number
local function Needing(cell)
    return cell.total - cell.have - cell.unknown + Addon:CountShort(cell.class, cell.key)
end

---How much less a class counts for whom its square would bless: behind every class with somebody without the
---blessing when they still have it, and behind every class with somebody in sight when they are not.
---@param member AddonMember
---@param key string
---@return number
local function Behind(member, key)
    local less = Addon.OutOfSight(member.unit) and HIDDEN or 1
    return Addon.Coverage.Has(Addon.buffs[member.name], key, GetTime()) and less * RUNNING_OUT or less
end

---Gives a cell who it would bless and with what. Returns how much it needs a cast now, 0 for not at all.
---@param cell AddonCell
---@return number
local function ReadCell(cell)
    cell.target, cell.left, cell.plain = nil, nil, nil
    if not cell.mine then return 0 end
    local needing = Needing(cell)
    if needing > 0 then Casts.calm = false end
    local member = Neediest(cell.class, cell.key)
    if not member then return 0 end
    cell.target = member
    cell.left, cell.plain = Casts.For(member, cell.key)
    -- Not for who has it already, when all who need it are out of reach.
    if IsSkipped(member) or not IsDue(member, cell.key) then return 0 end
    return needing / Behind(member, cell.key)
end

---Reads who is next, into the cells of the coverage and the answer, which is the same table each time. Per class it
---notes the cell of yours that needs a cast most, or else the one you give all of it: AddonRow.first.
---@return AddonNextCast
function Casts.Read()
    wipe(nextCast)
    local me = Addon.me
    local aura, fury = Addon:OwnAuraSpell(), Addon:FurySpell()
    local most = 0
    if aura and me and Addon:OwnDue(me.aura, true) then
        nextCast.own, nextCast.spell = "aura", aura
    elseif fury and Addon:OwnDue("fury", Addon:WantsFury()) then
        nextCast.own, nextCast.spell = "fury", fury
    end
    if nextCast.own then
        nextCast.unit, most = "player", math.huge
    end
    -- Nothing of yours is missing, also with who is out of reach now.
    Casts.calm = nextCast.own == nil
    for _, row in ipairs(Addon.coverage.rows) do
        row.first = nil
        local best = -1
        for _, key in ipairs(Addon.coverage.columns) do
            local cell = row.cells[key]
            local need = ReadCell(cell)
            local usual = me ~= nil and me.assign[row.class] == key
            if cell.mine and (need > best or need == best and usual) then
                row.first, best = cell, need
            end
            if need > most then
                most = need
                nextCast.cell, nextCast.member = cell, cell.target
                nextCast.spell, nextCast.unit = cell.left, cell.target and cell.target.unit
            end
        end
    end
    return nextCast
end

---How one player does with your blessing: also yellow when it lasts too short.
---@param member AddonMember? nil for who left
---@param key string
---@return string status
---@return number? expires
function Casts.StateOf(member, key)
    if not member then return status.none end
    local state, expires = Addon.MemberStatus(member, key, Addon.player)
    if state == status.good and IsDue(member, key) then state = status.some end
    return state, expires
end

---Counts who has your blessings, per class and in all: AddonRow.given, .due and .expires.
---@return number given how many you give one
---@return number due how many of them need it now
function Casts.Count()
    for _, row in pairs(Addon.coverage.pool) do
        row.given, row.due, row.expires = 0, 0, nil
    end
    local me = Addon.me
    local given, due = 0, 0
    if not me then return given, due end
    for _, member in ipairs(Addon.members) do
        local key = Addon.plan.BlessingFor(me, member)
        local state, expires
        if key then
            state, expires = Casts.StateOf(member, key)
        end
        -- None: offline or dead.
        if state and state ~= status.none then
            local row = Addon.coverage.pool[member.class]
            row.given, given = row.given + 1, given + 1
            if state == status.missing or state == status.some then
                row.due, due = row.due + 1, due + 1
            end
            if expires and (not row.expires or expires < row.expires) then row.expires = expires end
        end
    end
    return given, due
end

---How a class does with what you give it, by its count.
---@param row AddonRow
---@return string status
function Casts.RowState(row)
    if row.given == 0 then return status.none end
    if row.due == 0 then return status.good end
    return row.due == row.given and status.missing or status.some
end
