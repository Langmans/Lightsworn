local _, ns = ...

-- What saves a life or a raid: when each paladin has Lay on Hands and Divine Intervention ready. The others tell theirs
-- in PallyPower's status line, and a cast the game lets an addon see counts too, for who has no addon. Modules\Rescues
-- shows them.

---@type Addon
local Addon = ns

-- By the names LibPallyPowerSync gives them, in PallyPower's order; the highest rank first.
Addon.RESCUE_ORDER = Addon.Sync.COOLDOWNS
---@type table<string, number[]>
Addon.rescueSpells = { layOnHands = { 10310, 2800, 633 }, divineIntervention = { 19752 } }
---@type table<number, string>
local rescueBySpell = {}
for key, spells in pairs(Addon.rescueSpells) do
    for _, spell in ipairs(spells) do
        rescueBySpell[spell] = key
    end
end

local GLOBAL_COOLDOWN = 1.5
local READ_DELAY = 1 -- seconds after a cast until the game has its cooldown
local ANSWER_DELAY = 1 -- as for the rest that is told: several changes go out as one
local SAME = 5 -- seconds that two reports of one cooldown may differ

-- When each of yours is ready, as last told; without those you don't have.
---@type table<string, number>
local told = {}

---@param paladin AddonPaladin
---@param key string
---@param total number
---@param ends number
local function Note(paladin, key, total, ends)
    local rescue = paladin.rescues[key]
    if not rescue then
        rescue = {} --[[@as AddonRescue]]
        paladin.rescues[key] = rescue
    end
    rescue.total, rescue.ends = total, ends
end

---How long until a paladin has one ready.
---@param paladin AddonPaladin
---@param key string of RESCUE_ORDER
---@return number? seconds 0 when ready, nil when they don't have it or nobody knows
function Addon.RescueLeft(paladin, key)
    local rescue = paladin.rescues[key]
    return rescue and math.max(0, rescue.ends - GetTime())
end

---Takes what a paladin's addon says of theirs.
---@param paladin AddonPaladin
---@param cooldowns table<string, LibPallyPowerSyncCooldown>?
function Addon.TakeRescues(paladin, cooldowns)
    for key, cooldown in pairs(cooldowns or {}) do
        Note(paladin, key, cooldown.total, GetTime() + cooldown.left)
    end
end

---@param spells number[] the highest rank first
---@return number? spell
local function KnownRank(spells)
    for _, spell in ipairs(spells) do
        if C_SpellBook.IsSpellKnown(spell) then return spell end
    end
end

---Reads your own. In a fight Forever hides them: then what is known stays.
function Addon:ReadRescues()
    local me = self.me
    if not me then return end
    for key, spells in pairs(self.rescueSpells) do
        local known = KnownRank(spells)
        local info = known and C_Spell.GetSpellCooldown(known)
        local start = info and info.startTime --[[@as number]]
        local total = info and info.duration --[[@as number]]
        if not known then
            me.rescues[key] = nil
        elseif self.Readable(start) and self.Readable(total) then
            local runs = total > GLOBAL_COOLDOWN
            Note(me, key, runs and total or 0, runs and start + total or 0)
        end
    end
end

---Yours for the status line.
---@return table<string, LibPallyPowerSyncCooldown>
function Addon:RescuesToTell()
    local me = self.me --[[@as AddonPaladin]]
    local cooldowns = {} ---@type table<string, LibPallyPowerSyncCooldown>
    self:ReadRescues()
    wipe(told)
    for key, rescue in pairs(me.rescues) do
        local left = self.RescueLeft(me, key) --[[@as number]]
        cooldowns[key] = { total = left > 0 and rescue.total or 0, left = left }
        told[key] = rescue.ends
    end
    return cooldowns
end

---Whether the group knows better than what you told it.
---@param me AddonPaladin
---@return boolean
local function IsNews(me)
    local now = GetTime()
    for _, key in ipairs(Addon.RESCUE_ORDER) do
        local rescue, before = me.rescues[key], told[key]
        if (rescue == nil) ~= (before == nil) then return true end
        if rescue and math.abs(math.max(rescue.ends, now) - math.max(before, now)) > SAME then return true end
    end
    return false
end

---Reads yours again, and tells the group when they changed. All of it: PallyPower takes the cooldowns only once after
---each time you say who you are.
function Addon:CheckRescues()
    self:ReadRescues()
    if self.me and IsNews(self.me) then
        self:Soon("Announce", ANSWER_DELAY)
        self:QueueRefresh()
    end
end

---Somebody cast something: one of these goes on the spell's own cooldown. Of yours the game says better soon after.
---@param _ string the event
---@param unit string
---@param _cast string
---@param spell number
local function OnCast(_, unit, _cast, spell)
    local key = Addon.Readable(spell) and rescueBySpell[spell] or nil
    local name = key and Addon.FullName(unit)
    local paladin = name and Addon.plan.paladins[name]
    if not key or not paladin then return end
    local total = (GetSpellBaseCooldown(spell) or 0) / 1000
    if total > 0 then Note(paladin, key, total, GetTime() + total) end
    if paladin == Addon.me then Addon:Soon("CheckRescues", READ_DELAY) end
    Addon:QueueRefresh()
end

-- The addon object has its own handler for the end of a fight.
---@type AceEvent-3.0
local watch = {}
LibStub("AceEvent-3.0"):Embed(watch)

function Addon:SetupRescues()
    self:ReadRescues()
    watch:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED", OnCast)
    -- Also what a lost boss fight gives back.
    watch:RegisterEvent("PLAYER_REGEN_ENABLED", function()
        self:CheckRescues()
    end)
end
