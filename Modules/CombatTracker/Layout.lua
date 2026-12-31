local _, ns = ...

-- Which buff goes where. Every buff you have the talent or spell for takes the place you gave it, and
-- else the first of its own that is still free, so a mixed build gets a layout by itself.

---@type Addon
local Addon = ns
local M = Addon:GetModule("CombatTracker") --[[@as AddonCombatTracker]]

---Whether you have what gives this buff.
---@param buff AddonTrackerBuff
---@return boolean
function M:Has(buff)
    if not buff.needs then return true end
    for _, id in ipairs(buff.needs) do
        if Addon.HasLearned(id) then return true end
    end
    return false
end

---Reads what you have and gives each buff its place: M.layout, in the buffs' order.
function M:ReadLayout()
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
    ---@param buff AddonTrackerBuff
    ---@return boolean
    local function Alone(buff)
        return self:Has(buff) and not self:Follows(buff)
    end
    for _, buff in ipairs(self.buffs) do
        local place = chosen[buff.key]
        if self.places[place] and not taken[place] and Alone(buff) then Take(buff, place) end
    end
    -- Also one whose arc went to another: each was chosen while you did not have the other.
    for _, buff in ipairs(self.buffs) do
        if chosen[buff.key] ~= self.NEVER and not where[buff.key] and Alone(buff) then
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
        local first = self:Follows(buff)
        local place = where[first and first.key or buff.key]
        if place then self.layout[#self.layout + 1] = { buff = buff, place = place, after = first ~= nil } end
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
