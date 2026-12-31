local _, ns = ...

-- Says in your own chat, and of your own part in a toast, what somebody else changed in the assignments: one line per
-- paladin once it is quiet, with only what is new. A leader at work sends a message per click.

---@type Addon
local Addon = ns
local L = Addon.L

local JOINING = 10 -- seconds in which a new group tells you what it already had

-- Paladin -> their part as it was before the changes, and who changes it.
---@type table<string, AddonChange>
local kept = {}
local changedAt, joinedAt = 0, -JOINING

---You joined a group.
function Addon.NoteJoined()
    joinedAt = GetTime()
end

---Whether the settings want changes to a paladin told. Not of others in a group the game made, where
---everybody fills in their own.
---@param name string
---@return boolean
local function Wanted(name)
    ---@type string, boolean
    local mode, toasted = Addon.db.profile.tellChanges, Addon.db.profile.remindChanges
    local modes = Addon.tellModes
    if name == Addon.player then return mode ~= modes.never or toasted end
    return mode == modes.all and GetTime() - joinedAt >= JOINING and not IsInGroup(LE_PARTY_CATEGORY_INSTANCE)
end

---Whether a message changes a paladin's part. What they say about themselves is no change.
---@param message AddonMessage
---@param name string
---@return boolean
local function Concerns(message, name)
    if message.kind == Addon.Wire.kinds.clear or message.name == name then return true end
    for _, entry in ipairs(message.entries or {}) do
        if entry.name == name then return true end
    end
    return false
end

---A message is about to be applied: keeps the parts it changes as they are now.
---@param sender string
---@param message AddonMessage
function Addon:WatchChange(sender, message)
    for name, paladin in pairs(self.plan.paladins) do
        if Concerns(message, name) and Wanted(name) then
            local change = kept[name]
            if not change then
                change = { assign = CopyTable(paladin.assign), overrides = CopyTable(paladin.overrides) } --[[@as AddonChange]]
                change.aura, change.seal, kept[name] = paladin.aura, paladin.seal, change
            end
            change.by, changedAt = sender, GetTime()
            self:Soon("TellChanges", self.db.profile.tellDelay)
        end
    end
end

---What is different in a paladin's part, for the classes and players who are here; "" for nothing.
---@param was AddonPart
---@param is AddonPart
---@return string
local function Difference(was, is)
    ---@type AddonPart
    local new = {
        assign = {},
        overrides = {},
        aura = is.aura ~= was.aura and is.aura or nil,
        seal = is.seal ~= was.seal and is.seal or nil,
    }
    ---@type string[], string[]
    local none, back = {}, {}
    for _, row in ipairs(Addon.coverage.rows) do
        local key = is.assign[row.class]
        if key ~= was.assign[row.class] then
            new.assign[row.class] = key
            if not key then none[#none + 1] = Addon.ClassName(row.class) end
        end
    end
    for _, member in ipairs(Addon.members) do
        local key = is.overrides[member.name]
        if key ~= was.overrides[member.name] then
            new.overrides[member.name] = key
            if not key then back[#back + 1] = Addon.ShortName(member.name) end
        end
    end
    local parts = { unpack(Addon:PartLines(new, "")) }
    if #none > 0 then parts[#parts + 1] = L.CHANGE_NONE:format(table.concat(none, ", ")) end
    if #back > 0 then parts[#parts + 1] = L.CHANGE_BACK:format(table.concat(back, ", ")) end
    if was.aura and not is.aura then parts[#parts + 1] = L.CHANGE_NO_AURA end
    if was.seal and not is.seal and Addon.db.profile.seals then parts[#parts + 1] = L.CHANGE_NO_SEAL end
    return table.concat(parts, "; ")
end

---Tells what changed, once it is quiet.
function Addon:TellChanges()
    local left = self.db.profile.tellDelay - (GetTime() - changedAt)
    if left > 0.05 then
        self:Soon("TellChanges", left)
        return
    end
    for _, name in ipairs(self.plan:Names()) do
        local change = kept[name]
        local text = change and Difference(change, self.plan.paladins[name]) or ""
        if text ~= "" then
            local by = self.ShortName(change.by)
            if name == self.player then
                if self.db.profile.tellChanges ~= self.tellModes.never then
                    self:Print(L.CHANGE_YOURS:format(by, text))
                end
                self:ToastChange(by, text)
            elseif name == change.by then
                self:Print(L.CHANGE_OWN:format(by, text))
            else
                self:Print(L.CHANGE_OTHER:format(by, self.ShortName(name), text))
            end
        end
    end
    wipe(kept)
end
