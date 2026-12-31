local _, ns = ...

-- Who is in the group: name, class, level, raid group, and whether a blessing can reach them now. On
-- Era the pets too. The members' tables are reused between reads.

---@type Addon
local Addon = ns
local Yes = Addon.Yes
local WellFed = LibStub("LibWellFed-1.0") --[[@as LibWellFed]]

local JOIN_DELAY = 2 -- seconds after joining before talking, as PallyPower waits
local RETRY_DELAY = 1 -- seconds until a newcomer the client doesn't know yet is looked at again

---The group in unit order, and the same members by name and by unit.
---@type AddonMember[]
Addon.members = {}
---@type table<string, AddonMember>
Addon.memberByName = {}
---@type table<string, AddonMember>
Addon.memberByUnit = {}

-- Every member ever made, by name.
---@type table<string, AddonMember>
local pool = {}
-- The specialization a player's addon says they are (LibSpecialization), by name.
---@type table<string, number>
local specs = {}
-- The role that goes with it: "TANK", "HEALER" or "DAMAGER".
---@type table<string, string>
local roles = {}
-- Era: the talent trees of who has LibClassicInspector too. nil while no addon brought it.
---@type AddonLibClassicInspector?
local inspector
local inGroup, incomplete = false, false

---The two parts the game gives a name in as one: "First Last" on Forever, where the second is the
---surname; "Name-Realm" on Era for a player from another realm. nil while the client doesn't know it.
---@param name string?
---@param second string?
---@return string?
function Addon.WholeName(name, second)
    if not Addon.Readable(name) or name == UNKNOWNOBJECT then return nil end
    if not Addon.Readable(second) or second == "" then return name end
    return (name .. (Addon.isEra and "-" or " ") .. second) --[[@as string]]
end

---A unit's whole name.
---@param unit string
---@return string?
function Addon.FullName(unit)
    ---@type string?, string?
    local name, second = UnitName(unit) --[[@as string]]
    return Addon.WholeName(name, second)
end

---Puts in a member what is known of their specialization: what their addon said, or on Era the one of the talent
---tree with most points.
---@param member AddonMember
local function ReadSpec(member)
    local spec = specs[member.name]
    if inspector then spec = WellFed:GetSpecOfTree(member.class, (inspector:GetSpecialization(member.unit))) end
    member.spec, member.melee = spec, Addon.MELEE_SPECS[spec or 0] or false
    member.role = roles[member.name]
end

---What changes without a roster event.
---@param member AddonMember
local function ReadState(member)
    local unit = member.unit
    member.online = Yes(UnitIsConnected(member.owner or unit))
    local dead, visible = Yes(UnitIsDeadOrGhost(unit)), Yes(UnitIsVisible(unit))
    -- Back in sight or back to life: what was read before says nothing any more.
    if visible and (not member.visible or dead ~= member.dead) then Addon:BuffsChanged(member) end
    member.dead, member.visible = dead, visible
    member.level = UnitLevel(unit)
end

---@param unit string
---@param name string
---@param class string
---@param subgroup number
---@param owner string? a pet's owner's unit
local function Add(unit, name, class, subgroup, owner)
    local member = pool[name]
    if not member then
        member = { name = name } --[[@as AddonMember]]
        pool[name] = member
    end
    member.unit, member.class, member.subgroup, member.owner = unit, class, subgroup, owner
    ReadSpec(member)
    member.visible = false
    table.insert(Addon.members, member)
    Addon.memberByName[name] = member
    Addon.memberByUnit[unit] = member
    ReadState(member)
end

---Adds a unit, and on Era its pet. A pet's name has its owner's behind it: two can be called Cat.
---@param unit string
---@param pet string its pet's unit
---@param subgroup number
local function AddUnit(unit, pet, subgroup)
    if not UnitExists(unit) then return end
    local name, _, class = Addon.FullName(unit), UnitClass(unit)
    if not name or not class then
        incomplete = true
        return
    end
    Add(unit, name, class, subgroup)
    local petName = Addon.isEra and UnitExists(pet) and Addon.FullName(pet)
    if petName then Add(pet, ("%s (%s)"):format(petName, name), Addon.PET, subgroup, unit) end
end

---@param name string
---@return boolean
local function IsMember(name)
    return Addon.memberByName[name] ~= nil
end

---Whether you are the one paladin here, with or without addons; false while somebody is not known yet.
---@return boolean
function Addon:IsOnlyPaladin()
    for _, member in ipairs(self.members) do
        if member.class == "PALADIN" and member.name ~= self.player then return false end
    end
    return not incomplete
end

---Forgets the paladins of the plan who are not in the group, once the client knows everyone's name.
function Addon:PrunePlan()
    if not incomplete then self.plan:Prune(IsMember) end
end

---The members read who are no pets: fewer than the group has while the client still learns of some.
---@return number
local function CountPlayers()
    local count = 0
    for _, member in ipairs(Addon.members) do
        if not member.owner then count = count + 1 end
    end
    return count
end

---Reads the group anew. Joining one starts the talking with the other paladins.
function Addon:ReadRoster()
    wipe(self.members)
    wipe(self.memberByName)
    wipe(self.memberByUnit)
    incomplete = false
    if IsInRaid() then
        for i = 1, GetNumGroupMembers() do
            local _, _, subgroup = GetRaidRosterInfo(i)
            AddUnit("raid" .. i, "raidpet" .. i, subgroup or 1)
        end
    else
        AddUnit("player", "pet", 1)
        for i = 1, 4 do
            AddUnit("party" .. i, "partypet" .. i, 1)
        end
    end
    incomplete = incomplete or CountPlayers() < GetNumGroupMembers()
    if incomplete then
        self:Soon("ReadRoster", RETRY_DELAY)
    else
        self:PaladinsRead()
    end
    -- Before the plan forgets those who left.
    if inGroup and not IsInGroup() then
        self:KeepLastGroup()
        self:ForgetReload()
    end
    self:PrunePlan()
    self:FillPart()
    self:QueueRefresh()

    local was = inGroup
    inGroup = IsInGroup()
    -- What was done in another group is not for this one.
    if inGroup ~= was then self.undo = nil end
    local freed = self:UpdateFree()
    if inGroup and not was then
        self.NoteJoined()
        self:Soon("Greet", JOIN_DELAY)
    elseif inGroup and freed then
        self:SendStatus()
    end
end

---Looks again at what changes without a roster event.
function Addon:ReadStates()
    for _, member in ipairs(self.members) do
        ReadState(member)
    end
end

---The raid group a player is in; the one and only outside a raid.
---@param name string
---@return number?
function Addon.GroupOf(name)
    local member = Addon.memberByName[name]
    return member and member.subgroup
end

---How much a player leads the group: 2 its leader, 1 an assistant, else 0.
---@param name string
---@return number
function Addon.Rank(name)
    local member = Addon.memberByName[name]
    if not member then return 0 end
    if Yes(UnitIsGroupLeader(member.unit)) then return 2 end
    return Yes(UnitIsGroupAssistant(member.unit)) and 1 or 0
end

---Whether a player may change everyone's assignments.
---@param name string
---@return boolean
function Addon.IsLead(name)
    return Addon.Rank(name) > 0
end

---Whether a player may hand out what others give, by the rule the group's addons go by: a leader or assistant, but not
---in a group the game made (battleground, group finder).
---@param name string
---@return boolean
function Addon.HandsOut(name)
    return Addon.IsLead(name) and not IsInGroup(LE_PARTY_CATEGORY_INSTANCE)
end

---The group member an addon message came from. The game may give the name with the realm on it, and
---on Forever perhaps only the first name; that will do when one member has it.
---@param sender string
---@return string? name
function Addon.SenderName(sender)
    local name = Ambiguate(sender, "none")
    if Addon.memberByName[name] then return name end
    ---@type string?
    local found
    for _, member in ipairs(Addon.members) do
        if member.name:match("^%S+") == name then
            if found then return nil end
            found = member.name
        end
    end
    return found
end

---A member's specialization is known, or is another one now.
---@param member AddonMember
local function SpecChanged(member)
    -- Their flask and food may be of the wrong kind now.
    Addon:BuffsChanged(member)
    Addon:FillPart()
end

---Listens to the specializations the group's players say they have: LibSpecialization, which only
---Forever's .toc loads. On Era it is LibClassicInspector, when another addon brings that.
function Addon:SetupSpecs()
    local library = LibStub("LibSpecialization", true) --[[@as AddonLibSpecialization?]]
    if library then
        self:FollowRole(library)
        library.RegisterGroup(self, function(specID, role, _, player)
            local name = self.SenderName(player)
            if not name then return end
            local member = self.memberByName[name]
            specs[name], roles[name] = specID, role
            ReadSpec(member)
            SpecChanged(member)
        end)
        return
    end
    inspector = LibStub("LibClassicInspector", true) --[[@as AddonLibClassicInspector?]]
    if not inspector then return end
    inspector.RegisterCallback(self, "TALENTS_READY", function()
        for _, member in ipairs(self.members) do
            local was = member.spec
            ReadSpec(member)
            if member.spec ~= was then SpecChanged(member) end
        end
    end)
end
