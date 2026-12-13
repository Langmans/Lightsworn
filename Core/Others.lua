local _, ns = ...

-- What isn't a blessing: what another class gives everybody, while somebody here can cast it, and the flask
-- and food everybody brings. The window shows who misses it under the matrix, and a ready check in a toast.
-- A click whispers who can cast it, or tells the group. Looked at on every refresh, so its tables are used
-- again.

---@type Addon
local Addon = ns
local L = Addon.L

---@type table<string, AddonGap>
local pool = {}
-- The last answer of Gaps.
---@type AddonGap[]
local gaps = {}

---The gap of one buff, counted anew.
---@param key string
---@return AddonGap
local function Reset(key)
    local gap = pool[key]
    if not gap then
        gap = { key = key, missing = {}, extra = 0 } --[[@as AddonGap]]
        pool[key] = gap
    end
    wipe(gap.missing)
    gap.have, gap.total, gap.unknown, gap.expires, gap.giver = 0, 0, 0, nil, nil
    return gap
end

---Counts one player, who may also be one who gives it: rather another than yourself.
---@param gap AddonGap
---@param member AddonMember
---@param now number
local function Count(gap, member, now)
    local def = Addon.otherDefs[gap.key]
    if member.class == def.class and (not gap.giver or gap.giver == Addon.player) then gap.giver = member.name end
    if def.mana and Addon.NO_MANA[member.class] then return end
    gap.total = gap.total + 1
    local buffs = Addon.buffs[member.name]
    local has = Addon.Coverage.Has(buffs, gap.key, now + (def.brief and 0 or Addon:Lasting(0)))
    if has == nil then
        gap.unknown = gap.unknown + 1
    elseif has then
        gap.have = gap.have + 1
        local expires = buffs[gap.key]
        if expires > 0 and (not gap.expires or expires < gap.expires) then gap.expires = expires end
    else
        local name = Addon.ShortName(member.name)
        if def.weak and Addon.Coverage.Has(buffs, def.weak, now) then name = L.GAP_WEAK:format(name) end
        gap.missing[#gap.missing + 1] = name
    end
end

---Whether the settings want it here.
---@param def AddonOther
---@return boolean
local function Wanted(def)
    local profile, modes = Addon.db.profile, Addon.supplyModes
    if def.class then
        return profile.others --[[@as boolean]]
    end
    return profile.supplies == modes.always or profile.supplies == modes.raid and IsInRaid()
end

---How the group does with each of them that the settings want and that can be had here. The next call uses the
---tables again.
---@return AddonGap[]
function Addon:Gaps()
    wipe(gaps)
    local now = GetTime()
    for _, key in ipairs(self.OTHER_ORDER) do
        local def = self.otherDefs[key]
        if Wanted(def) then
            local gap = Reset(key)
            for _, member in ipairs(self.members) do
                if member.online and not member.dead and not member.owner then Count(gap, member, now) end
            end
            if (gap.giver or not def.class) and (gap.have > 0 or not def.rare) then
                gap.status = self.Coverage.StatusOf(gap)
                gaps[#gaps + 1] = gap
            end
        end
    end
    return gaps
end

---The full name: the spell's, or what flasks and food are called here.
---@param key string
---@return string
function Addon.OtherName(key)
    local def = Addon.otherDefs[key]
    return def.class and C_Spell.GetSpellName(def.ranks[1]) or Addon.OtherLabel(key)
end

---Whether a click can tell who misses it: to who gives it, or to the group.
---@param gap AddonGap
---@return boolean
function Addon:CanTellGap(gap)
    if #gap.missing == 0 or self.ChatClosed() then return false end
    if gap.giver then return gap.giver ~= self.player end
    return self.Channel() ~= nil
end

---Tells who misses it: whispers who gives it, or says it to the group.
---@param gap AddonGap
function Addon:TellGap(gap)
    if not self:CanTellGap(gap) then return end
    local line = L.GAP_WHISPER:format(self.NAME, self.OtherName(gap.key), self.SomeNames(gap.missing))
    self:Say(line, gap.giver and "WHISPER" or self.Channel() --[[@as string]], gap.giver)
end
