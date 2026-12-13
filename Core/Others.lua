local _, ns = ...

-- What other classes give everybody: who misses Fortitude, Mark of the Wild or Arcane Intellect while
-- somebody here can cast it. The window shows it under the matrix, and a ready check in a toast. You can't
-- cast it, so a click whispers who can. Looked at on every refresh, so its tables are used again.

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
    local has = Addon.Coverage.Has(buffs, gap.key, now + Addon:Lasting(0))
    if has == nil then
        gap.unknown = gap.unknown + 1
    elseif has then
        gap.have = gap.have + 1
        local expires = buffs[gap.key]
        if expires > 0 and (not gap.expires or expires < gap.expires) then gap.expires = expires end
    else
        gap.missing[#gap.missing + 1] = Addon.ShortName(member.name)
    end
end

---How the group does with each buff that somebody here gives; none with the option off. The next call uses
---the tables again.
---@return AddonGap[]
function Addon:Gaps()
    wipe(gaps)
    if not self.db.profile.others then return gaps end
    local now = GetTime()
    for _, key in ipairs(self.OTHER_ORDER) do
        local gap = Reset(key)
        for _, member in ipairs(self.members) do
            if member.online and not member.dead and not member.owner then Count(gap, member, now) end
        end
        if gap.giver then
            gap.status = self.Coverage.StatusOf(gap)
            gaps[#gaps + 1] = gap
        end
    end
    return gaps
end

---A buff's own name.
---@param key string
---@return string
function Addon.OtherName(key)
    return C_Spell.GetSpellName(Addon.otherDefs[key].ranks[1]) or key
end

---Whether a click can whisper who gives it.
---@param gap AddonGap
---@return boolean
function Addon:CanWhisperGap(gap)
    return #gap.missing > 0 and gap.giver ~= self.player and not self.ChatClosed()
end

---Whispers who gives a buff who misses it.
---@param gap AddonGap
function Addon:WhisperGap(gap)
    if not self:CanWhisperGap(gap) then return end
    local line = L.GAP_WHISPER:format(self.NAME, self.OtherName(gap.key), self.SomeNames(gap.missing))
    self:Say(line, "WHISPER", gap.giver)
end
