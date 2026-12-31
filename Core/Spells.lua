local _, ns = ...

-- What you can give yourself: the ranks you know, the talents that improve them, and the spell to
-- cast on a player. Also sets up the plan with your own saved part in it.

---@type Addon
local Addon = ns

-- A rank learned at level N works on players of level N - 10 and up.
local LEVELS_BELOW = 10

---Talent name -> points spent, filled for each read.
---@type table<string, number>
local points = {}
---Talent points spent by tab.
---@type number[]
local spent = {}
---Spell ID -> what to hand the cast: "Blessing of Might(Rank 3)".
---@type table<number, string>
local castNames = {}

---Reads the talent points by the talents' names. Only Era has talents that improve a blessing or
---aura, and only there are these functions.
local function ReadTalents()
    wipe(points)
    if not Addon.isEra then return end
    for tab = 1, GetNumTalentTabs() do ---@diagnostic disable-line: wrong-flavor-api
        spent[tab] = 0
        for index = 1, GetNumTalents(tab) do ---@diagnostic disable-line: wrong-flavor-api
            -- Without its third argument it answers for yourself and the specialization you are in.
            local name, _, _, _, rank = GetTalentInfo(tab, index) ---@diagnostic disable-line: missing-parameter
            if name then
                points[name] = rank
                spent[tab] = spent[tab] + rank
            end
        end
    end
    Addon:ReadTanking(spent)
end

---@param defs table<string, AddonGift>
---@return table<string, AddonKnown>
local function Known(defs)
    ---@type table<string, AddonKnown>
    local known = {}
    for key, def in pairs(defs) do
        for rank = #def.ranks, 1, -1 do
            if C_SpellBook.IsSpellKnown(def.ranks[rank]) then
                local talent = def.talent and points[C_Spell.GetSpellName(def.talent) or ""]
                known[key] = { rank = rank, talent = talent or 0 }
                break
            end
        end
    end
    return known
end

---Reads your spells, when you are a paladin.
function Addon:ReadSpells()
    if not self.me then return end
    ReadTalents()
    self.me.known, self.me.auras = Known(self.blessingDefs), Known(self.auraDefs)
    self:ReadSeals()
end

function Addon:OnSpellsChanged()
    self:ReadSpells()
    self:FillPart()
    self:AnnounceChanges()
    self:QueueRefresh()
end

---@return boolean
function Addon.IsPaladin()
    local _, class = UnitClass("player")
    return class == "PALADIN"
end

---The plan, with you in it when you are a paladin. Your assignments are the saved tables themselves.
function Addon:SetupPlan()
    self.player = self.FullName("player") or UNKNOWNOBJECT
    self.plan = self.Plan.New(self.player)
    if not self.IsPaladin() then return end
    local saved = self.db.char
    local me = self.plan:Paladin(self.player)
    me.assign, me.overrides, me.aura, me.seal = saved.assign, saved.overrides, saved.aura, saved.seal
    self.me = me
    self:ReadSpells()
end

---A spell as the cast wants it, with its rank when it has one.
---@param id number
---@return string?
function Addon.CastName(id)
    if not castNames[id] then
        local name, rank = C_Spell.GetSpellName(id), C_Spell.GetSpellSubtext(id)
        castNames[id] = name and rank and rank ~= "" and ("%s(%s)"):format(name, rank) or name
    end
    return castNames[id]
end

---Whether a class should get a blessing of yours as the greater one, which goes to all of it: not
---what only one player gets, not on a pet, as every warrior would get it too, and not for a class
---smaller than the settings say is worth the symbol.
---@param class string
---@param key string
---@return boolean
function Addon:WantsGreater(class, key)
    local me, row = self.me, self.coverage.byClass[class]
    if not me or not row or class == self.PET or me.assign[class] ~= key then return false end
    return row.count >= self.db.profile.greaterFrom
end

---What to cast to give a player a blessing: the highest rank their level allows, or with `greater`
---the greater blessing, when you can pay for it. nil when you can't.
---@param key string
---@param member AddonMember|AddonStranger
---@param greater boolean?
---@return string? spell
---@return number? spellID
function Addon:CastFor(key, member, greater)
    local def = self.blessingDefs[key]
    local ids = greater and def.greater or def.ranks
    local levels = greater and def.greaterLevels or def.levels --[[@as number[] ]]
    if greater and not self:CanPayGreater() then return nil end
    for rank = #ids, 1, -1 do
        -- A level the client doesn't show is below 1.
        local allowed = member.level < 1 or member.level >= levels[rank] - LEVELS_BELOW
        if allowed and C_SpellBook.IsSpellKnown(ids[rank]) then return self.CastName(ids[rank]), ids[rank] end
    end
    return nil
end

---The highest rank you know, as that is the one you cast.
---@param ranks number[] from low to high
---@return number? id
function Addon.HighestKnown(ranks)
    for rank = #ranks, 1, -1 do
        if C_SpellBook.IsSpellKnown(ranks[rank]) then return ranks[rank] end
    end
end
