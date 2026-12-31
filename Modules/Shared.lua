local _, ns = ...

-- What more than one module of Forever goes by, so none of them needs another: the seals, and when something
-- on your screen shows.

---@type Addon
local Addon = ns

-- Every seal with its ranks. None runs together with another.
---@type AddonTrackerVariant[]
Addon.SEALS = {
    { key = "righteousness", spells = { 20154, 21084, 20287, 20288, 20289, 20290, 20291, 20292, 20293 } },
    { key = "crusader", spells = { 21082, 20162, 20305, 20306, 20307, 20308 } },
    { key = "command", spells = { 20375, 20915, 20918, 20919, 20920 } },
    { key = "fury", spells = { 1311649, 1311656, 20163, 20419, 20421, 20422, 20423 } },
    { key = "light", spells = { 20165, 20347, 20348, 20349 } },
    { key = "wisdom", spells = { 20166, 20356, 20357 } },
    { key = "justice", spells = { 20164 } },
}

-- Seconds, every seal. On Forever a Judgement leaves the seal on, so only the time ends it, or a purge (SealWatch.lua).
Addon.SEAL_LASTS = 30

---@type table<number, AddonTrackerVariant>
Addon.sealBySpell = {}
for _, seal in ipairs(Addon.SEALS) do
    for _, spell in ipairs(seal.spells) do
        Addon.sealBySpell[spell] = seal
    end
end

---The player's own seal of a spell.
---@param unit string
---@param spell number
---@return AddonTrackerVariant?
function Addon.OwnSeal(unit, spell)
    if unit == "player" and Addon.Readable(spell) then return Addon.sealBySpell[spell] end
end

---The highest rank you know, as that is the one you cast.
---@param ranks number[] from low to high
---@return number? id
function Addon.HighestKnown(ranks)
    for rank = #ranks, 1, -1 do
        if C_SpellBook.IsSpellKnown(ranks[rank]) then return ranks[rank] end
    end
end

---What turns the time left of a cooldown, which the game keeps secret in combat, into something to draw by.
---@param kind number a LuaCurveType
---@param points number[][] seconds left and the value there
---@return LuaCurveObject
function Addon.NewCurve(kind, points)
    local curve = C_CurveUtil.CreateCurve()
    curve:SetType(kind)
    for _, point in ipairs(points) do
        curve:AddPoint(point[1], point[2])
    end
    return curve
end

-- When it shows: always, with an enemy targeted and in combat, or only in combat.
Addon.SHOW_MODE_ORDER = { "always", "target", "combat" }
Addon.showModes = Addon.SelfKeyed(Addon.SHOW_MODE_ORDER)

---Whether something with this way of showing shows now.
---@param mode string a showModes value
---@param fighting boolean?
---@return boolean
function Addon.ShowsNow(mode, fighting)
    if fighting or mode == Addon.showModes.always then return true end
    return mode == Addon.showModes.target and Addon.Yes(UnitCanAttack("player", "target"))
end
