local _, ns = ...

-- What isn't a blessing: what another class gives everybody, while somebody here can cast it, and the flask,
-- food, boss mod and whole gear everybody brings. The window shows who misses it under the matrix, and a ready check in a
-- toast. A click whispers who can cast it, or tells the group. Looked at on every refresh, so its tables are
-- used again.

---@type Addon
local Addon = ns
local M = Addon:GetModule("GroupCheck") --[[@as AddonGroupCheck]]
local L = Addon.L

---@type table<string, string>
local NONE = {}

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
        gap = { key = key, missing = {}, instead = {}, mods = {}, extra = 0 } --[[@as AddonGap]]
        pool[key] = gap
    end
    wipe(gap.mods)
    wipe(gap.missing)
    wipe(gap.instead)
    gap.have, gap.total, gap.unknown = 0, 0, 0
    gap.seen, gap.expires, gap.giver, gap.yours = false, nil, nil, nil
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
    local Coverage, buffs = Addon.Coverage, Addon.buffs[member.name]
    ---@type string?, string?
    local mod, whole
    if gap.key == "bossMod" then
        mod, buffs = M.BossModOf(member.name)
        if mod then gap.mods[mod] = (gap.mods[mod] or 0) + 1 end
    elseif gap.key == "repairs" then
        whole, buffs = M.RepairsOf(member.name)
    end
    gap.seen = gap.seen or Coverage.Has(buffs, gap.key, now) == true
    local texts = Addon.supplies[member.name] or NONE
    if Coverage.Tally(gap, buffs, gap.key, now + (def.brief and 0 or Addon:Lasting(0))) ~= false then
        if member.name == Addon.player then gap.yours = whole or texts[gap.key] end
        return
    end
    local name = Addon.ShortName(member.name)
    if whole then name = ("%s (%s)"):format(name, whole) end
    ---@type string?
    local instead
    for flaw, key in pairs(def.flawed or NONE) do
        if Coverage.Has(buffs, key, now) then
            name, instead = L["GAP_" .. flaw:upper()]:format(name), texts[key]
        end
    end
    gap.missing[#gap.missing + 1] = name
    gap.instead[#gap.missing] = instead
end

---Whether the settings want it here.
---@param key string
---@param def AddonOther
---@return boolean
local function Wanted(key, def)
    local profile, modes = M.db.profile, Addon.supplyModes
    if key == "bossMod" then return M:WantsBossMods() end
    if key == "repairs" then return M:WantsRepairs() end
    if def.class then
        return profile.others --[[@as boolean]]
    end
    return profile.supplies == modes.always or profile.supplies == modes.raid and IsInRaid()
end

---How the group does with one of them; nil when the settings don't want it or it can't be had here. The next
---call for it uses the table again.
---@param key string
---@return AddonGap?
function M.answers:GapOf(key)
    local def = Addon.otherDefs[key]
    if not Wanted(key, def) then return nil end
    local gap, now = Reset(key), GetTime()
    for _, member in ipairs(Addon.members) do
        if member.online and not member.dead and not member.owner then Count(gap, member, now) end
    end
    if def.class and not gap.giver or def.rare and not gap.seen then return nil end
    gap.status = Addon.Coverage.StatusOf(gap)
    -- Who hasn't answered yet may well have none.
    if key == "bossMod" and gap.unknown > 0 and gap.status == Addon.status.good then
        gap.status = Addon.status.unknown
    end
    return gap
end

---How the group does with each of them that shows. The next call uses the table again.
---@return AddonGap[]
function M.answers:Gaps()
    wipe(gaps)
    for _, key in ipairs(Addon.OTHER_ORDER) do
        gaps[#gaps + 1] = Addon:GapOf(key)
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
    if #gap.missing == 0 or Addon.ChatClosed() then return false end
    if gap.giver then return gap.giver ~= Addon.player and not Addon.IsQuiet(gap.giver) end
    return Addon.Channel() ~= nil
end

---Tells who misses it: whispers who gives it, or says it to the group.
---@param gap AddonGap
function Addon:TellGap(gap)
    if not Addon:CanTellGap(gap) then return end
    local line = L.GAP_WHISPER:format(Addon.NAME, Addon.OtherName(gap.key), Addon.SomeNames(gap.missing))
    Addon:Say(line, gap.giver and "WHISPER" or Addon.Channel() --[[@as string]], gap.giver)
    if gap.giver then Addon:OfferStop(gap.giver) end
end
