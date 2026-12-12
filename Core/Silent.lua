local _, ns = ...

-- Paladins without an addon: who stays silent on PallyPower's channel is in the plan with what their
-- level lets them give, and is told their part by whisper, at the press of a button.

---@type Addon
local Addon = ns
local L = Addon.L

local SILENCE = 8 -- seconds seen online without a word; an addon speaks within three of joining
local MAX_LENGTH = 255 -- bytes in a chat line

-- Since when each silent paladin has been online.
---@type table<string, number>
local since = {}
-- What each was last whispered.
---@type table<string, string>
local told = {}
-- The chat lines being made.
---@type string[]
local lines = {}

---Fills in the highest rank a level allows of every spell. One that takes a talent stays out, unless
---it is there already: somebody has it from them.
---@param known table<string, AddonKnown>
---@param defs table<string, AddonGift>
---@param level number below 1 when the client doesn't show it
---@return boolean changed
local function Guess(known, defs, level)
    local changed = false
    for key, def in pairs(defs) do
        local spell = known[key]
        local rank = (spell or not def.talented) and #def.levels or 0
        while rank > 0 and level >= 1 and level < def.levels[rank] do
            rank = rank - 1
        end
        if rank > (spell and spell.rank or 0) then
            known[key] = { rank = rank, talent = 0 }
            changed = true
        end
    end
    return changed
end

---Whether a group member is a paladin whose addon, if any, has not spoken.
---@param member AddonMember
---@return boolean
local function IsSilent(member)
    if member.class ~= "PALADIN" or member.name == Addon.player then return false end
    local paladin = Addon.plan.paladins[member.name]
    return not (paladin and paladin.heard)
end

---Forgets what is kept of players who left.
---@param byName table<string, string|number>
local function Prune(byName)
    for name in pairs(byName) do
        if not Addon.memberByName[name] then byName[name] = nil end
    end
end

---Takes the paladins who have been silent for long enough into the plan. Silence says nothing while
---the game keeps addons out of the chat, and in a group it made itself nobody assigns anybody.
function Addon:FindSilent()
    Prune(since)
    Prune(told)
    if self.ChatClosed() or IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then
        wipe(since)
        return
    end
    local now, changed = GetTime(), false
    for _, member in ipairs(self.members) do
        local name = member.name
        if not member.online or not IsSilent(member) then
            since[name] = nil
        else
            since[name] = since[name] or now
            if now - since[name] >= SILENCE then
                local paladin = self.plan:Paladin(name)
                local blessings = Guess(paladin.known, self.blessingDefs, member.level)
                local auras = Guess(paladin.auras, self.auraDefs, member.level)
                changed = changed or blessings or auras
            end
        end
    end
    if not changed then return end
    self:PlanChanged()
    -- What they gave before may show a talent.
    for _, member in ipairs(self.members) do
        self:BuffsChanged(member)
    end
end

---Somebody has a blessing from this unit: a silent paladin can give it then, talent or not.
---@param unit string
---@param key string
function Addon:SeenFrom(unit, key)
    local paladin = self.plan.paladins[self.FullName(unit) or ""]
    if not paladin or paladin.heard or paladin.known[key] then return end
    paladin.known[key] = { rank = 1, talent = 0 }
    self:PlanChanged()
end

---Adds to the last line, or begins another where that has no room.
---@param start string what every line begins with
---@param separator string
---@param text string
---@param whole string the text as it reads at the beginning of a line
local function Append(start, separator, text, whole)
    local last = lines[#lines]
    local longer = last and last .. separator .. text
    if longer and #longer <= MAX_LENGTH then
        lines[#lines] = longer
    else
        lines[#lines + 1] = start .. whole
    end
end

---Adds who gets a blessing.
---@param start string
---@param key string
---@param first boolean the first who gets this one
---@param target string
local function AddTarget(start, key, first, target)
    local whole = L.PART_GIVES:format(Addon.BlessingName(key), target)
    if first then
        Append(start, "; ", whole, whole)
    else
        Append(start, ", ", target, whole)
    end
end

---A paladin's part as chat lines: "Might to Warrior, Rogue; Wisdom to Priest; Devotion Aura", for the
---classes and players who are here. The table is used again by the next call.
---@param name string
---@param start string what every line begins with
---@return string[]
function Addon:PartLines(name, start)
    wipe(lines)
    local paladin = self.plan.paladins[name]
    for _, key in ipairs(self.BLESSING_ORDER) do
        local first = true
        for _, row in ipairs(self.coverage.rows) do
            if paladin.assign[row.class] == key then
                AddTarget(start, key, first, self.ClassName(row.class))
                first = false
            end
        end
        for _, member in ipairs(self.members) do
            if paladin.overrides[member.name] == key then
                AddTarget(start, key, first, self.ShortName(member.name))
                first = false
            end
        end
    end
    if paladin.aura then
        local aura = self.AuraName(paladin.aura)
        Append(start, "; ", aura, aura)
    end
    return lines
end

---What a paladin without an addon should hear from you now; nil when there is nothing new, or it is
---not yours to say.
---@param name string
---@return string[]?
function Addon:News(name)
    local member = self.memberByName[name]
    if not member or not member.online or self.ChatClosed() then return nil end
    if self.plan.paladins[name].heard or not self:CanEdit(name) then return nil end
    local part = self:PartLines(name, L.WHISPER_START:format(self.NAME))
    if #part == 0 or table.concat(part, "\n") == told[name] then return nil end
    return part
end

---@return boolean
function Addon:HasNews()
    for _, name in ipairs(self.plan:Names()) do
        if self:News(name) then return true end
    end
    return false
end

---Whispers every paladin without an addon what is new in their part.
function Addon:WhisperNews()
    for _, name in ipairs(self.plan:Names()) do
        local part = self:News(name)
        if part then
            told[name] = table.concat(part, "\n")
            for _, line in ipairs(part) do
                self.Log("out", line, "whispered to " .. name)
                ChatThrottleLib:SendChatMessage("NORMAL", self.Wire.PREFIX, line, "WHISPER", nil, name)
            end
        end
    end
    self:UpdateMatrix()
end
