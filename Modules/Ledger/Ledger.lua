local _, ns = ...

-- What you gave: how many blessings, of which kind, to whom, and the Symbols of Kings they took. Per character. A toast
-- at a round number, a line for the group when you press the button.

---@type Addon
local Addon = ns
local L = Addon.L

---@type AddonLedgerModule
local M = Addon:NewModule("Ledger")
M.title, M.description = L.LEDGER, L.LEDGER_DESC
M.paladinOnly = true
M.defaults = { profile = { milestones = true } }

local MILESTONES = { 100, 250, 500, 1000, 2500, 5000 } -- and every so many as the last from there on
local MOST_KEPT = 200 -- players, when you log in: those with the most
local MOST_SHOWN, MOST_TOLD = 10, 3 -- names

---@type table<number, boolean>
local isGreater = {} -- by spell
for _, def in pairs(Addon.blessingDefs) do
    for _, spell in ipairs(def.greater) do
        isGreater[spell] = true
    end
end

local session = 0 -- blessings since you logged in or reloaded
---@type string?, number?
local sentTo, sentSpell -- your last cast: at whom, and which spell
---@type number?
local reached -- a round number that has no toast yet
---@type string[]
local names = {} -- those of Most, reused

---@return AddonLedger
local function NewLedger()
    return { count = 0, symbols = 0, kinds = {}, people = {} }
end

---What this character gave so far. Not among the defaults, or putting the settings back would throw it away.
---@return AddonLedger
function M:Ledger()
    local char = self.db.char
    char.ledger = char.ledger or NewLedger()
    return char.ledger
end

---The names of whom you blessed, the most first.
---@return string[] reused
function M:Most()
    local people = self:Ledger().people
    wipe(names)
    for name in pairs(people) do
        names[#names + 1] = name
    end
    ---@param a string
    ---@param b string
    ---@return boolean
    table.sort(names, function(a, b)
        if people[a].count ~= people[b].count then return people[a].count > people[b].count end
        return a < b
    end)
    return names
end

---The first round number above a count.
---@param count number
---@return number
local function NextMilestone(count)
    for _, milestone in ipairs(MILESTONES) do
        if milestone > count then return milestone end
    end
    local step = MILESTONES[#MILESTONES]
    return (math.floor(count / step) + 1) * step
end

---Puts one blessing under a player's name. Your own and a pet's count without one.
---@param ledger AddonLedger
---@param member AddonMember
local function PutDown(ledger, member)
    if member.owner or member.name == Addon.player then return end
    local person = ledger.people[member.name] or { count = 0 }
    person.count, person.class = person.count + 1, member.class
    ledger.people[member.name] = person
end

---Counts whom a cast reached: a greater blessing everybody of the class who is in sight.
---@param ledger AddonLedger
---@param member AddonMember? whom you cast it on; nil: somebody outside the group
---@param greater boolean
---@return number
local function CountReached(ledger, member, greater)
    if not member then return 1 end
    if not greater then
        PutDown(ledger, member)
        return 1
    end
    local count = 0
    for _, other in ipairs(Addon.members) do
        if other == member or other.class == member.class and other.visible and not other.dead then
            PutDown(ledger, other)
            count = count + 1
        end
    end
    return count
end

local function OpenPage()
    local dialog = LibStub("AceConfigDialog-3.0")
    if not dialog.OpenFrames[Addon.NAME] then Addon:OpenOptions() end
    dialog:SelectGroup(Addon.NAME, "modules", M:GetName())
end

---The toast for a round number, once you are out of a fight.
function M:TellMilestone()
    if not reached or InCombatLockdown() then return end
    if self.db.profile.milestones and Addon.db.profile.remindOn then
        Addon.toasts:Show({
            key = "ledger",
            title = L.LEDGER_MILESTONE:format(reached),
            text = self:Line(1),
            hint = L.LEDGER_HINT,
            source = Addon.NAME,
            icon = C_Item.GetItemIconByID(Addon.SYMBOL_OF_KINGS),
            OnClick = OpenPage,
        })
    end
    reached = nil
end

---@param _ string the event
---@param unit string
---@param target string? a name
---@param _cast string
---@param spell number
function M:OnSpellSent(_, unit, target, _cast, spell)
    if unit ~= "player" then return end
    sentTo = Addon.Readable(target) and target or nil
    sentSpell = Addon.Readable(spell) and spell or nil
end

---@param _ string the event
---@param unit string
---@param _cast string
---@param spell number
function M:OnSpellCast(_, unit, _cast, spell)
    local kind = unit == "player" and Addon.Readable(spell) and Addon.blessingBySpell[spell]
    if not kind then return end
    local ledger = self:Ledger()
    local greater = isGreater[spell] == true
    local name = sentSpell == spell and sentTo and Addon.SenderName(sentTo)
    local count = CountReached(ledger, name and Addon.memberByName[name] or nil, greater)
    local milestone = NextMilestone(ledger.count)
    session, ledger.count = session + count, ledger.count + count
    ledger.kinds[kind] = (ledger.kinds[kind] or 0) + count
    if greater and Addon:UsesSymbols() then ledger.symbols = ledger.symbols + 1 end
    if ledger.count >= milestone then reached = milestone end
    self:TellMilestone()
    LibStub("AceConfigRegistry-3.0"):NotifyChange(Addon.NAME)
end

---Whom you blessed most, in one line.
---@param most number how many names
---@return string
function M:Line(most)
    local ledger = self:Ledger()
    ---@type string[]
    local parts = {}
    for index, name in ipairs(self:Most()) do
        if index > most then break end
        parts[index] = ("%s (%d)"):format(Addon.ShortName(name), ledger.people[name].count)
    end
    return #parts > 0 and L.LEDGER_MOST:format(table.concat(parts, ", ")) or ""
end

---Tells the group, or you alone outside one.
function M:Tell()
    local ledger, channel = self:Ledger(), Addon.Channel()
    local line = strtrim(L.LEDGER_SAY:format(ledger.count, ledger.symbols) .. " " .. self:Line(MOST_TOLD))
    if channel then
        Addon:Say(line, channel)
    else
        Addon:Print(line)
    end
end

---The page of the ledger, as text.
---@return string
function M:Page()
    local ledger = self:Ledger()
    if ledger.count == 0 then return L.LEDGER_EMPTY end
    local lines = {
        L.LEDGER_COUNT:format(ledger.count),
        L.LEDGER_SESSION:format(session),
        L.LEDGER_SYMBOLS:format(ledger.symbols),
        "",
    }
    for _, kind in ipairs(Addon.BLESSING_ORDER) do
        local count = ledger.kinds[kind]
        if count then
            local icon = Addon.GiftIcon(Addon.blessingDefs[kind])
            lines[#lines + 1] = Addon.WithIcon(icon, ("%s: %d"):format(Addon.BlessingName(kind), count))
        end
    end
    lines[#lines + 1] = ""
    for index, name in ipairs(self:Most()) do
        if index > MOST_SHOWN then break end
        local person = ledger.people[name]
        local tag = Addon.ClassTag(person.class, Addon.ShortName(name))
        lines[#lines + 1] = ("%d. %s: %d"):format(index, tag, person.count)
    end
    return table.concat(lines, "\n")
end

---Forgets the players with the least, so that years of groups do not pile up.
function M:Trim()
    local people = self:Ledger().people
    for index, name in ipairs(self:Most()) do
        if index > MOST_KEPT then people[name] = nil end
    end
end

function M:OnEnable()
    self:Trim()
    self:RegisterEvent("UNIT_SPELLCAST_SENT", "OnSpellSent")
    self:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED", "OnSpellCast")
    self:RegisterEvent("PLAYER_REGEN_ENABLED", "TellMilestone")
end

function M:GetOptions()
    return {
        args = {
            milestones = Addon.ModuleSetting(self, {
                type = "toggle",
                name = L.LEDGER_MILESTONES,
                desc = L.LEDGER_MILESTONES_DESC,
                order = 1,
                width = "full",
                ---@return boolean
                disabled = function()
                    return not Addon.db.profile.remindOn
                end,
            }),
            book = {
                type = "description",
                fontSize = "medium",
                order = 2,
                ---@return string
                name = function()
                    return "\n" .. self:Page() .. "\n"
                end,
            },
            tell = {
                type = "execute",
                name = L.LEDGER_TELL,
                desc = L.LEDGER_TELL_DESC,
                order = 3,
                ---@return boolean
                disabled = function()
                    return self:Ledger().count == 0 or Addon.ChatClosed()
                end,
                func = function()
                    self:Tell()
                end,
            },
            clear = {
                type = "execute",
                name = L.LEDGER_CLEAR,
                order = 4,
                confirm = true,
                confirmText = L.LEDGER_CLEAR_ASK,
                func = function()
                    self.db.char.ledger, session = NewLedger(), 0
                end,
            },
        },
    }
end
