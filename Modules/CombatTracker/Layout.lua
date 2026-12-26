local _, ns = ...

-- Which buff goes where. Every buff you have the talent or spell for takes the place you gave it, and
-- else the first of its own that is still free, so a mixed build gets a layout by itself.

---@type Addon
local Addon = ns
local M = Addon:GetModule("CombatTracker") --[[@as AddonCombatTracker]]

-- The spell IDs of the talents you have.
---@type table<number, boolean>
local talents = {}

---Reads the talents; keeps what it had while the client has none to give, as during a loading screen.
local function ReadTalents()
    local config = C_ClassTalents.GetActiveConfigID() ---@diagnostic disable-line: wrong-flavor-api
    local info = config and C_Traits.GetConfigInfo(config)
    if not config or not info then return end
    wipe(talents)
    for _, tree in ipairs(info.treeIDs) do
        for _, node in ipairs(C_Traits.GetTreeNodes(tree)) do
            local learned = C_Traits.GetNodeInfo(config, node)
            if learned and learned.activeEntry and learned.activeRank > 0 then
                local entry = C_Traits.GetEntryInfo(config, learned.activeEntry.entryID)
                local definition = entry and entry.definitionID and C_Traits.GetDefinitionInfo(entry.definitionID)
                if definition and definition.spellID then talents[definition.spellID] = true end
            end
        end
    end
end

---Whether you have what gives this buff.
---@param buff AddonTrackerBuff
---@return boolean
function M:Has(buff)
    if not buff.needs then return true end
    for _, id in ipairs(buff.needs) do
        if talents[id] or C_SpellBook.IsSpellKnown(id) then return true end
    end
    return false
end

---Reads what you have and gives each buff its place: M.layout, in the buffs' order.
function M:ReadLayout()
    ReadTalents()
    local chosen = self.db.char.places
    ---@type table<string, boolean>, table<string, string>
    local taken, where = {}, {}
    ---@param buff AddonTrackerBuff
    ---@param place string
    local function Take(buff, place)
        where[buff.key] = place
        -- The middle has room for all.
        taken[place] = place ~= self.places.center
    end
    for _, buff in ipairs(self.buffs) do
        local place = chosen[buff.key]
        if self.places[place] and not taken[place] and self:Has(buff) then Take(buff, place) end
    end
    -- Also one whose arc went to another: each was chosen while you did not have the other.
    for _, buff in ipairs(self.buffs) do
        if chosen[buff.key] ~= self.NEVER and not where[buff.key] and self:Has(buff) then
            for _, place in ipairs(buff.auto) do
                if not taken[place] then
                    Take(buff, place)
                    break
                end
            end
        end
    end
    self.layout = {}
    for _, buff in ipairs(self.buffs) do
        if where[buff.key] then self.layout[#self.layout + 1] = { buff = buff, place = where[buff.key] } end
    end
end

---Gives a buff a place, AUTO or NEVER. Another buff you have and had put on that arc finds its own again;
---one of another specialization keeps it for then.
---@param key string
---@param place string
function M:SetPlace(key, place)
    local chosen = self.db.char.places
    if self.places[place] and place ~= self.places.center then
        for _, buff in ipairs(self.buffs) do
            if chosen[buff.key] == place and self:Has(buff) then chosen[buff.key] = self.AUTO end
        end
    end
    chosen[key] = place
    -- At once, as the options say where automatic puts each.
    self:ReadLayout()
    self:QueueUpdate()
end
