local _, ns = ...

-- Named setups: who gives what, saved for the whole account and put back with one click. A part goes to
-- the paladin it was saved for; those of paladins who are not here go to the others, the best first.

---@type Addon
local Addon = ns
local L = Addon.L

-- A blessing or aura a paladin knows counts for more than any rank and talent of another.
local KNOWN = 1000

---The saved setups: name -> paladin -> their part.
---@return table<string, table<string, AddonPart>>
local function Setups()
    return Addon.db.global.setups
end

---A typed name as it is kept: without the bars the game reads as a code.
---@param name string
---@return string
local function Clean(name)
    return strtrim((name:gsub("|", "")))
end

---@param one string
---@param other string
---@return boolean
local function Before(one, other)
    return one:lower() < other:lower()
end

---The setups' names in alphabetical order.
---@return string[]
function Addon:SetupNames()
    ---@type string[]
    local names = {}
    for name in pairs(Setups()) do
        names[#names + 1] = name
    end
    table.sort(names, Before)
    return names
end

---The name a setup has, however it is typed; nil when there is none.
---@param typed string
---@return string?
local function Find(typed)
    for name in pairs(Setups()) do
        if name:lower() == typed:lower() then return name end
    end
    return nil
end

---Who gives what now.
---@return table<string, AddonPart>
local function Parts()
    ---@type table<string, AddonPart>
    local parts = {}
    for name, paladin in pairs(Addon.plan.paladins) do
        parts[name] = {
            assign = CopyTable(paladin.assign),
            overrides = CopyTable(paladin.overrides),
            aura = paladin.aura,
            seal = paladin.seal,
        }
    end
    return parts
end

---Saves who gives what now, over a setup with that name.
---@param typed string
function Addon:SaveSetup(typed)
    local name = Clean(typed)
    if name == "" then return end
    if #self.plan:Names() == 0 then
        self:Print(L.NO_PALADINS)
        return
    end
    local parts = Parts()
    local old = Find(name)
    if old then Setups()[old] = nil end
    Setups()[name] = parts
    self.lastSetup = name
    self:Print(L.SETUP_SAVED:format(name))
end

---@param name string
---@param typed string
function Addon:RenameSetup(name, typed)
    local new = Clean(typed)
    if new == "" then return end
    local taken = Find(new)
    if taken and taken ~= name then
        self:Print(L.SETUP_TAKEN:format(taken))
        return
    end
    local parts = Setups()[name]
    Setups()[name] = nil
    Setups()[new] = parts
    self.lastSetup = new
end

---@param name string
function Addon:DeleteSetup(name)
    Setups()[name] = nil
    if self.lastSetup == name then self.lastSetup = nil end
end

---A setup as text, to copy.
---@param name string
---@return string
function Addon:SetupAsText(name)
    return self.SetupText.Write(name, Setups()[name])
end

---Saves a setup that came as text, beside one that has its name.
---@param text string
function Addon:AddSetupText(text)
    local typed, parts = self.SetupText.Read(text)
    local wanted = Clean(typed or "")
    if wanted == "" then
        self:Print(L.SETUP_NO_TEXT)
        return
    end
    local name, count = wanted, 1
    while Find(name) do
        count = count + 1
        name = ("%s (%d)"):format(wanted, count)
    end
    Setups()[name] = parts
    self:Print(L.SETUP_SAVED:format(name))
end

---@param spell AddonKnown?
---@return number
local function Worth(spell)
    return spell and KNOWN + spell.rank * 16 + spell.talent or 0
end

---How well a paladin can do a part; 0 when they can do nothing of it.
---@param paladin AddonPaladin
---@param part AddonPart
---@return number
local function Fit(paladin, part)
    local score = Worth(paladin.auras[part.aura or ""]) + Worth(paladin.seals[part.seal or ""])
    for _, key in pairs(part.assign) do
        score = score + Worth(paladin.known[key])
    end
    for _, key in pairs(part.overrides) do
        score = score + Worth(paladin.known[key])
    end
    return score
end

---Gives the paladins without a part those that are left, the best fit first. Who and what is handed out
---leaves the lists.
---@param parts table<string, AddonPart>
---@param free string[] paladins
---@param left string[] whose parts
---@param given table<string, AddonPart> filled in: paladin -> part
local function HandOut(parts, free, left, given)
    while true do
        ---@type number?, number?, number
        local who, what, most = nil, nil, 0
        for index, name in ipairs(free) do
            for place, owner in ipairs(left) do
                local score = Fit(Addon.plan.paladins[name], parts[owner])
                if score > most then
                    who, what, most = index, place, score
                end
            end
        end
        if not who or not what then return end
        given[table.remove(free, who)] = parts[table.remove(left, what)]
    end
end

---Splits what a paladin is to give in what they know and what they don't.
---@param from table<string, string> class or player -> blessing
---@param known table<string, AddonKnown>
---@return table<string, string> can
---@return table<string, string> cannot
local function Split(from, known)
    ---@type table<string, string>
    local can = {}
    ---@type table<string, string>
    local cannot = {}
    for target, key in pairs(from) do
        local into = known[key] and can or cannot
        into[target] = key
    end
    return can, cannot
end

---Says what stays undone of a part, for the classes and players who are here.
---@param part AddonPart
---@param start string
local function PrintPart(part, start)
    for _, line in ipairs(Addon:PartLines(part, start)) do
        Addon:Print(line)
    end
end

---Gives a paladin their part as far as they can, and says what they can't.
---@param name string
---@param part AddonPart
local function Give(name, part)
    local paladin = Addon.plan.paladins[name]
    local assign, noAssign = Split(part.assign, paladin.known)
    local overrides, noOverrides = Split(part.overrides, paladin.known)
    local aura = part.aura
    local knows = aura ~= nil and paladin.auras[aura] ~= nil
    local seal = part.seal
    local judges = seal ~= nil and paladin.seals[seal] ~= nil
    Addon:SetPart(name, assign, overrides, knows and aura or nil, judges and seal or nil)
    local rest = {
        assign = noAssign,
        overrides = noOverrides,
        aura = not knows and aura or nil,
        seal = not judges and seal or nil,
    }
    PrintPart(rest, L.SETUP_CANT:format(name))
end

---@param one table<string, string>
---@param other table<string, string>
---@return boolean
local function IsSame(one, other)
    for target, key in pairs(one) do
        if other[target] ~= key then return false end
    end
    for target in pairs(other) do
        if not one[target] then return false end
    end
    return true
end

---The plan as it is, to go back to.
---@return AddonSnapshot
function Addon:Snapshot()
    return { parts = Parts(), picks = CopyTable(self.db.char.picks) }
end

---Makes what was just done one to undo, if it changed anything.
---@param before AddonSnapshot
---@param label string what was done
function Addon:KeepUndo(before, label)
    for name, part in pairs(before.parts) do
        local now = self.plan.paladins[name]
        if
            now.aura ~= part.aura
            or now.seal ~= part.seal
            or not IsSame(now.assign, part.assign)
            or not IsSame(now.overrides, part.overrides)
        then
            self.undo = { before = before, label = label, redo = false }
            return
        end
    end
end

---Goes back to before the last Auto-assign, Clear or setup, for the paladins still here whom you may change.
---The next time it does that again.
function Addon:Undo()
    local undo = self.undo
    if not undo then
        self:Print(L.UNDO_NOTHING)
        return
    end
    local now = self:Snapshot()
    self:Print((undo.redo and L.REDONE or L.UNDONE):format(undo.label))
    for _, name in ipairs(self.plan:Names()) do
        local part = undo.before.parts[name]
        if part and self:CanEdit(name) then Give(name, part) end
    end
    self:PlanChanged()
    -- What you had chosen yourself, which going back would count as chosen now.
    self.db.char.picks = undo.before.picks
    undo.before, undo.redo = now, not undo.redo
end

---Puts parts back, for the paladins you may change. Who gets none gives nothing any more.
---@param parts table<string, AddonPart>
---@param label string what they are called
---@return boolean done false when you may change nobody
local function PutBack(parts, label)
    local self = Addon
    ---@type table<string, AddonPart>
    local given = {}
    ---@type string[]
    local free = {}
    for _, paladin in ipairs(self.plan:Names()) do
        if self:CanEdit(paladin) then
            given[paladin] = parts[paladin]
            if not parts[paladin] then free[#free + 1] = paladin end
        end
    end
    if not next(given) and #free == 0 then
        self:Print(L.NOTHING_TO_ASSIGN)
        return false
    end
    ---@type string[]
    local left = {}
    for owner in pairs(parts) do
        if not self.plan.paladins[owner] then left[#left + 1] = owner end
    end
    table.sort(left)
    HandOut(parts, free, left, given)
    local before = self:Snapshot()

    self:Print(L.SETUP_LOADED:format(label))
    for _, paladin in ipairs(self.plan:Names()) do
        if given[paladin] then Give(paladin, given[paladin]) end
    end
    for _, paladin in ipairs(free) do
        self:SetPart(paladin, {}, {})
    end
    if #free > 0 then self:Print(L.SETUP_SPARE:format(table.concat(free, ", "))) end
    for _, owner in ipairs(left) do
        PrintPart(parts[owner], L.SETUP_LEFT:format(owner))
    end
    self:PlanChanged()
    self:KeepUndo(before, label)
    return true
end

---Puts a setup back.
---@param typed string
function Addon:LoadSetup(typed)
    local name = Find(Clean(typed))
    if not name then
        self:Print(L.SETUP_UNKNOWN:format(Clean(typed)))
        return
    end
    if PutBack(Setups()[name], name) then self.lastSetup = name end
end

---Keeps who gives what for after a reload or the group's end: what you gave a paladin without an addon is
---nowhere else. Only when somebody besides you has a part.
function Addon:KeepLastGroup()
    for name, paladin in pairs(self.plan.paladins) do
        local hasPart = next(paladin.assign) or next(paladin.overrides) or paladin.aura or paladin.seal
        if name ~= self.player and hasPart then
            self.db.char.last = Parts()
            return
        end
    end
end

---Whether there is a last group to put back, and another paladin here for it.
---@return boolean
function Addon:HasLastGroup()
    if not self.db.char.last then return false end
    for name in pairs(self.plan.paladins) do
        if name ~= self.player then return true end
    end
    return false
end

---Puts back who gave what in the last group.
function Addon:LoadLastGroup()
    local last = self.db.char.last
    if last then PutBack(last, L.SETUP_LAST) end
end
