local _, ns = ...

-- The plan in words, for the chat: a paladin's part as lines that fit, and all the parts told to the
-- group.

---@type Addon
local Addon = ns
local L = Addon.L

local MAX_LENGTH = 255 -- bytes in a chat line
local REMIND_AGAIN = 60 -- seconds before a paladin is whispered again what is missing

-- The chat lines being made.
---@type string[]
local lines = {}
-- What the first of them begins with, when that is something else.
---@type string?
local opening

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
        lines[#lines + 1] = (#lines == 0 and opening or start) .. whole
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

---A paladin's part as chat lines: "Might to Warrior, Rogue; Wisdom to Priest; Devotion Aura;
---Judgement of Light on the boss", for the
---classes and players who are here. The table is used again by the next call.
---@param part AddonPart
---@param start string what every line begins with
---@param first string? what the first line begins with instead
---@return string[]
function Addon:PartLines(part, start, first)
    wipe(lines)
    opening = first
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
    if part.seal and self.db.profile.seals then
        local task = self.SealTask(part.seal)
        Append(start, "; ", task, task)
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

-- What every paladin still has to give, and whose buffs the game hides. Used again by the next look.
---@type table<string, AddonPart>
local due = {}
---@type string[]
local hidden = {}
-- When each paladin was last whispered what is missing.
---@type table<string, number>
local reminded = {}

---Names a class in place of its players where two or more miss what the paladin gives that class: one
---greater blessing does them all. Pets take only the plain one.
---@param name string the paladin
---@param part AddonPart
local function ByClass(name, part)
    for class, key in pairs(Addon.plan.paladins[name].assign) do
        local count = 0
        for _, member in ipairs(Addon.members) do
            if member.class == class and part.overrides[member.name] == key then count = count + 1 end
        end
        if count > 1 and class ~= Addon.PET then
            part.assign[class] = key
            for _, member in ipairs(Addon.members) do
                if member.class == class and part.overrides[member.name] == key then
                    part.overrides[member.name] = nil
                end
            end
        end
    end
end

---Looks who misses what.
---@return boolean expected whether anybody should have a blessing at all
local function FindMissing()
    local expected = false
    wipe(hidden)
    for _, part in pairs(due) do
        wipe(part.assign)
        wipe(part.overrides)
    end
    for _, member in ipairs(Addon.members) do
        local unread = false
        for _, key in ipairs(Addon.BLESSING_ORDER) do
            local giver = Addon.Giver(member, key)
            local state = Addon.MemberStatus(member, key, giver)
            expected = expected or giver ~= nil
            unread = unread or state == Addon.status.unknown
            if giver and state == Addon.status.missing then
                due[giver] = due[giver] or { assign = {}, overrides = {} }
                due[giver].overrides[member.name] = key
            end
        end
        if unread then hidden[#hidden + 1] = Addon.ShortName(member.name) end
    end
    for name, part in pairs(due) do
        if next(part.overrides) then ByClass(name, part) end
    end
    return expected
end

---What a paladin still has to give, as FindMissing saw it; nil for nothing.
---@param name string
---@return AddonPart?
local function DueOf(name)
    local part = due[name]
    return part and (next(part.assign) or next(part.overrides)) and part or nil
end

---Says only to you who misses what: a line per paladin with what they still have to give, then the players
---whose buffs the game hides.
function Addon:PrintMissing()
    if not FindMissing() then
        self:Print(L.NOTHING_TO_REPORT)
        return
    end
    local found = false
    for _, name in ipairs(self.plan:Names()) do
        local part = DueOf(name)
        if part then
            if not found then self:Print(L.MISSING_TITLE) end
            found = true
            for _, line in ipairs(self:PartLines(part, name .. ": ")) do
                self:Print(line)
            end
        end
    end
    if #hidden > 0 then
        self:Print(L.MISSING_HIDDEN:format(table.concat(hidden, ", ")))
    elseif not found then
        self:Print(L.MISSING_NONE)
    end
end

---What another paladin who is online still has to give; nil for nothing.
---@param name string
---@return AddonPart?
local function OthersDue(name)
    local member = Addon.memberByName[name]
    return name ~= Addon.player and member and member.online and DueOf(name) or nil
end

---Whether a paladin can be whispered what is missing: they don't mind, and it was not only just now.
---@param name string
---@return boolean
local function MayRemind(name)
    return not Addon.IsQuiet(name) and (not reminded[name] or GetTime() - reminded[name] >= REMIND_AGAIN)
end

---How the group does for the blessings of the other paladins.
---@return string state an Addon.status
---@return boolean ready whether there is somebody to whisper now
function Addon:OthersMissing()
    FindMissing()
    local state = #hidden > 0 and self.status.unknown or self.status.good
    local ready = false
    for _, name in ipairs(self.plan:Names()) do
        if OthersDue(name) then
            state = self.status.missing
            ready = ready or MayRemind(name)
        end
    end
    return state, ready and not self.ChatClosed()
end

---Whispers every other paladin what they still have to give, each at most once in a while. Who has no addon
---is told so the first time: they wonder where it comes from.
function Addon:RemindOthers()
    if self.ChatClosed() then return end
    FindMissing()
    for _, name in ipairs(self.plan:Names()) do
        local part = OthersDue(name)
        if part and MayRemind(name) then
            local explain = not reminded[name] and not self.plan.paladins[name].heard
            local first = explain and L.MISSING_START_SILENT:format(self.NAME) or nil
            reminded[name] = GetTime()
            for _, line in ipairs(self:PartLines(part, L.MISSING_START:format(self.NAME), first)) do
                self:Say(line, "WHISPER", name)
            end
            self:OfferStop(name)
            self:Soon("UpdateBar", REMIND_AGAIN + 0.1)
        end
    end
    self:UpdateBar()
end

---The same without the bar, for who leads and is no paladin too. Says so when there is nobody to whisper:
---nothing is missing, or they heard it just now.
function Addon:WhisperMissing()
    local _, ready = self:OthersMissing()
    if ready then
        self:RemindOthers()
    else
        self:Print(L.MISSING_NOBODY)
    end
end

---The tooltip of the bar's letter: what a click whispers to whom.
---@param owner Frame
function Addon:ShowLetterTooltip(owner)
    FindMissing()
    self.OpenTooltip(owner, L.LETTER)
    local found, quiet = false, false
    for _, name in ipairs(self.plan:Names()) do
        local part = OthersDue(name)
        if part then
            local light = self.IsQuiet(name) and 0.6 or 1
            quiet = quiet or light < 1
            for _, line in ipairs(self:PartLines(part, name .. ": ")) do
                GameTooltip:AddLine(line, light, light, light, true)
            end
            found = true
        end
    end
    if quiet then GameTooltip:AddLine(L.LETTER_QUIET, 0.6, 0.6, 0.6, true) end
    if #hidden > 0 then
        GameTooltip:AddLine(L.MISSING_HIDDEN:format(table.concat(hidden, ", ")), 0.6, 0.6, 0.6, true)
    elseif not found then
        GameTooltip:AddLine(L.LETTER_NONE, 1, 1, 1, true)
    end
    self.AddHint(L.LETTER_HINT)
    GameTooltip:Show()
end
