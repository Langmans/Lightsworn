local _, ns = ...

-- The plan in words, for the chat: a paladin's part as lines that fit, and all the parts told to the
-- group.

---@type Addon
local Addon = ns
local L = Addon.L

local MAX_LENGTH = 255 -- bytes in a chat line

-- The chat lines being made.
---@type string[]
local lines = {}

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
---@param part AddonPart
---@param start string what every line begins with
---@return string[]
function Addon:PartLines(part, start)
    wipe(lines)
    for _, key in ipairs(self.BLESSING_ORDER) do
        local first = true
        for _, row in ipairs(self.coverage.rows) do
            if part.assign[row.class] == key then
                AddTarget(start, key, first, self.ClassName(row.class))
                first = false
            end
        end
        for _, member in ipairs(self.members) do
            if part.overrides[member.name] == key then
                AddTarget(start, key, first, self.ShortName(member.name))
                first = false
            end
        end
    end
    if part.aura then
        local aura = self.AuraName(part.aura)
        Append(start, "; ", aura, aura)
    end
    return lines
end

---Says a line in the chat, where players read it.
---@param line string
---@param channel string
---@param target string? who a whisper goes to
function Addon:Say(line, channel, target)
    self.Log("out", line, "to " .. (target or channel))
    ChatThrottleLib:SendChatMessage("NORMAL", self.Wire.PREFIX, line, channel, nil, target)
end

---Tells the group who gives what, a line per paladin who gives something.
---@param channel string
---@param silentOnly boolean only the paladins without an addon, who can't see it themselves
function Addon:Report(channel, silentOnly)
    local empty = true
    for _, name in ipairs(self.plan:Names()) do
        local paladin = self.plan.paladins[name]
        if not (silentOnly and paladin.heard) then
            for _, line in ipairs(self:PartLines(paladin, name .. ": ")) do
                self:Say(line, channel)
                empty = false
            end
        end
    end
    if empty then self:Print(L.NOTHING_TO_REPORT) end
end

---Says only to you who misses what: a line per paladin with what they still have to give, then the players
---whose buffs the game hides.
function Addon:PrintMissing()
    local expected, found = false, false
    ---@type string[]
    local hidden = {}
    ---@type table<string, table<string, string>>
    local due = {}
    for _, member in ipairs(self.members) do
        local unread = false
        for _, key in ipairs(self.BLESSING_ORDER) do
            local giver = self.Giver(member, key)
            local state = self.MemberStatus(member, key, giver)
            expected = expected or giver ~= nil
            unread = unread or state == self.status.unknown
            if giver and state == self.status.missing then
                due[giver] = due[giver] or {}
                due[giver][member.name] = key
                found = true
            end
        end
        if unread then hidden[#hidden + 1] = self.ShortName(member.name) end
    end
    if not expected then
        self:Print(L.NOTHING_TO_REPORT)
        return
    end
    if found then self:Print(L.MISSING_TITLE) end
    for _, name in ipairs(self.plan:Names()) do
        for _, line in ipairs(due[name] and self:PartLines({ assign = {}, overrides = due[name] }, name .. ": ") or {}) do
            self:Print(line)
        end
    end
    if #hidden > 0 then
        self:Print(L.MISSING_HIDDEN:format(table.concat(hidden, ", ")))
    elseif not found then
        self:Print(L.MISSING_NONE)
    end
end
