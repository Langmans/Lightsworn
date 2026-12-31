local _, ns = ...

-- Who keeps which Judgement on the boss. PallyPower has no message for that, so these are the ones of Sealed &
-- Blessed, and the two addons see each other's seals:
--   H;version;specialization;seals known;seal    about the sender
--   J;paladin;seal                               an assignment
--   R                                            asks everyone for their H
-- "-" is no seal. What can't be read is ignored. Whether a Judgement is on the boss is not looked at: Forever hides the
-- boss's debuffs in a fight.

---@type Addon
local Addon = ns
local L = Addon.L

local PREFIX = "BLESSED1"
local ASK, NONE = "R", "-"
local ANSWER_DELAY = 1 -- seconds to gather several questions into one answer
-- What a rank would say doesn't count here: everybody who knows a seal knows it as well.
---@type AddonKnown
local KNOWN = { rank = 1, talent = 0 }

-- What you know and hold, as last told.
local told = ""

---What a paladin keeps on the boss: "Judgement of Light".
---@param key string
---@return string
function Addon.SealName(key)
    return C_Spell.GetSpellName(Addon.sealDefs[key].judgement) or key
end

---The same as it is told to others.
---@param key string
---@return string
function Addon.SealTask(key)
    return L.SEAL_TASK:format(Addon.SealName(key))
end

---Reads which seals you know.
function Addon:ReadSeals()
    local me = self.me --[[@as AddonPaladin]]
    local known = me.seals
    wipe(known)
    for key, def in pairs(self.sealDefs) do
        for _, id in ipairs(def.ranks) do
            if C_SpellBook.IsSpellKnown(id) then known[key] = KNOWN end
        end
    end
end

---The seal you are to keep on the boss, and the cast for it; nil without one, or when the settings want none.
---@return string? key
---@return string? spell
function Addon:SealToKeep()
    local me = self.me
    local key = me and me.seal
    if not me or not key or not self.db.profile.seals or not me.seals[key] then return nil end
    -- Without a rank the game casts the highest.
    return key, C_Spell.GetSpellName(self.sealDefs[key].ranks[1])
end

---Fills in what a paladin's level lets them know, until their own addon says it.
---@param paladin AddonPaladin
---@param level number below 1 when the client doesn't show it
---@return boolean changed
function Addon:GuessSeals(paladin, level)
    local changed = false
    if paladin.sealsHeard then return false end
    for key, def in pairs(self.sealDefs) do
        if not paladin.seals[key] and (level < 1 or level >= def.levels[1]) then
            paladin.seals[key], changed = KNOWN, true
        end
    end
    return changed
end

---@param name string
---@param seal string?
function Addon:SendSeal(name, seal)
    self:Send(("J;%s;%s"):format(name, seal or NONE), PREFIX)
end

---What you say about yourself.
---@param me AddonPaladin
---@return string
local function Hello(me)
    ---@type string[]
    local known = {}
    for _, key in ipairs(Addon.SEAL_ORDER) do
        if me.seals[key] then known[#known + 1] = key end
    end
    return ("H;%s;0;%s;%s"):format(Addon.NAME, table.concat(known, ","), me.seal or NONE)
end

---Tells the group your seals, and as leader or assistant what was given to who has no addon that says so. Not in a
---group the game made, where nobody gives them anything.
function Addon:AnnounceSeals()
    if self.IsLead(self.player) and not IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then
        for _, name in ipairs(self.plan:Names()) do
            local paladin = self.plan.paladins[name]
            if name ~= self.player and not paladin.sealsHeard and paladin.seal then
                self:SendSeal(name, paladin.seal)
            end
        end
    end
    if not self.me then return end
    told = Hello(self.me)
    self:Send(told, PREFIX)
end

---Announces when your seals are no longer what you told.
function Addon:AnnounceSealChanges()
    if self.me and Hello(self.me) ~= told then self:Soon("AnnounceSeals", ANSWER_DELAY) end
end

---Just joined: says your seals and asks for the others'.
function Addon:GreetSeals()
    self:AnnounceSeals()
    self:Send(ASK, PREFIX)
end

---A message about seals came in.
---@param name string the sender
---@param text string
---@return boolean understood
function Addon:HearSeals(name, text)
    local kind, first, second, third, fourth = strsplit(";", text)
    if kind == ASK then
        self:Soon("AnnounceSeals", ANSWER_DELAY)
        return true
    end
    local target, seal ---@type string?, string?
    if kind == "H" then
        target, seal = name, fourth
    elseif kind == "J" then
        target, seal = self.SenderName(first or ""), second
    end
    local member = target and self.memberByName[target]
    if not member or member.class ~= "PALADIN" or not (seal == NONE or self.sealDefs[seal or ""]) then return false end
    local new = seal ~= NONE and seal or nil
    if kind == "H" then
        local paladin = self.plan:Paladin(member.name)
        paladin.sealsHeard, paladin.seal = true, new
        wipe(paladin.seals)
        for key in (third or ""):gmatch("%a+") do
            if self.sealDefs[key] then paladin.seals[key] = KNOWN end
        end
    else
        if not self.plan.paladins[member.name] or not self.plan:MayChange(name, member.name, self.IsLead) then
            return false
        end
        self:WatchChange(name, { kind = kind, name = member.name } --[[@as AddonMessage]])
        self.plan.paladins[member.name].seal = new
    end
    self:PlanChanged(true)
    return true
end

---@param name string
---@param seal string? nil for none
---@return boolean
function Addon:SetSeal(name, seal)
    local paladin = self.plan.paladins[name]
    if not self:CanEdit(name) or (seal and not paladin.seals[seal]) then return false end
    paladin.seal = seal
    self:SendSeal(name, seal)
    self:PlanChanged()
    return true
end

---The next seal a paladin knows, then none, then the first again.
---@param name string
---@param step number 1 or -1
function Addon:CycleSeal(name, step)
    local paladin = self.plan.paladins[name]
    self:SetSeal(name, self.NextKnown(self.SEAL_ORDER, paladin.seals, paladin.seal, step))
end

---@param prefix string
---@return boolean
function Addon.IsSealPrefix(prefix)
    return prefix == PREFIX
end

function Addon.SetupSeals()
    C_ChatInfo.RegisterAddonMessagePrefix(PREFIX)
end
