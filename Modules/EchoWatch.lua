local _, ns = ...

-- Counts the copies Unsealed Wrath keeps of your seal, and notices when they go off. Each swing that lands keeps one of
-- the seal it was made with, three at most; the first that lands with another seal sets them all off. The game hides
-- the buff in a fight, so it is worked out from your seals and swings, and set right when the fight is over.

---@type Addon
local Addon = ns

Addon.UNSEALED_WRATH = 1310735
Addon.MOST_COPIES = 3
-- The seals that leave copies, with the buff that counts them.
---@type AddonTrackerVariant[]
Addon.ECHOES = {
    { key = "righteousness", spells = { 1311704 } },
    { key = "command", spells = { 1311703 } },
    { key = "fury", spells = { 1311701 } },
    { key = "light", spells = { 1328198 } },
    { key = "wisdom", spells = { 1328206 } },
    { key = "justice", spells = { 1311705 } },
}

local KEPT = 15 -- seconds a copy stays
-- Seconds. A copy comes with the swing, so your buffs change this close to it. A holy hit this soon after a swing is a
-- seal's. The hit itself is told later, about half a second.
local WITH_SWING = 0.25
local PHYSICAL, HOLY = 1, 2 -- schools

---@type table<string, boolean>
local leaves = {} -- the seals that leave copies
for _, echo in ipairs(Addon.ECHOES) do
    leaves[echo.key] = true
end

local watch = LibStub("AceEvent-3.0"):Embed({}) --[[@as AddonEchoWatch]]
Addon.echoWatch = watch

local seal, sealEnds ---@type string?, number
local swungWith, swungAt ---@type string?, number the seal of a swing nobody knows of yet whether it landed
local buffsAt = 0 -- when your buffs changed last
local stored, storedEnds ---@type string?, number the seal there are copies of
local count = 0 -- of those

---The last swing landed.
local function Land()
    local with, now = swungWith, GetTime()
    swungWith = nil
    if not with or not Addon.HasLearned(Addon.UNSEALED_WRATH) then return end
    local old = stored and now < storedEnds and stored or nil
    local full = old == with and count == Addon.MOST_COPIES
    count = old == with and math.min(count + 1, Addon.MOST_COPIES) or 1
    stored, storedEnds = leaves[with] and with or nil, now + KEPT
    if old and old ~= with then watch:SendMessage(Addon.messages.echoReleased, old) end
    if stored then watch:SendMessage(Addon.messages.echoStored, stored, count, full) end
end

---The copy of the last swing came, so it landed, when your buffs changed with it.
local function LookAtBuffs()
    if swungWith and buffsAt >= swungAt - WITH_SWING then Land() end
end

-- The game does not say whose a hit is; the library works that out.
local hits = (LibStub("LibWasThatMe-1.0") --[[@as LibWasThatMe]]):New(
    ---@param school number? nil: hidden
    function(school)
        if not swungWith then return end
        if school == PHYSICAL or school == HOLY and GetTime() - swungAt <= WITH_SWING then Land() end
    end
)

---After a fight the game shows how many copies there are.
local function ReadCopies()
    local before = stored and GetTime() < storedEnds and stored .. " " .. count or "none"
    ---@type string?, number, number
    local key, copies, ends = nil, 0, 0
    for _, echo in ipairs(Addon.ECHOES) do
        local aura = C_UnitAuras.GetPlayerAuraBySpellID(echo.spells[1])
        if aura then
            if not Addon.Readable(aura.applications) or not Addon.Readable(aura.expirationTime) then return end
            key, copies, ends = echo.key, aura.applications, aura.expirationTime
        end
    end
    stored, count, storedEnds = key, copies, ends
    swungWith = nil -- the copy of the swing that ended the fight is among them
    Addon.Log("echo", ("counted %s, there were %s"):format(before, key and key .. " " .. copies or "none"))
end

-- Hears of your units only: these events come for everyone around.
local ears = CreateFrame("Frame")
---@param _ Frame
---@param event string
---@param _unit string
---@param action string what UNIT_COMBAT tells, as the rest
---@param _flag string
---@param _amount number
---@param school number
ears:SetScript("OnEvent", function(_, event, _unit, action, _flag, _amount, school)
    if event == "UNIT_AURA" then
        buffsAt = GetTime()
    elseif event == "PLAYER_SWING" then
        LookAtBuffs() -- of the swing before this one, when they come that fast
        swungAt = GetTime()
        swungWith = seal and swungAt < sealEnds and seal or nil
        C_Timer.After(WITH_SWING, LookAtBuffs)
    elseif event == "PLAYER_REGEN_ENABLED" then
        ReadCopies()
    elseif Addon.Readable(action) and action == "WOUND" then
        hits:Hear("target", action, school, Addon.Readable(school) and school or nil)
    end
end)

---@type table<string, boolean>
local followers = {}
local following = false

---Counts while a module wants to know.
---@param who string the module's name
---@param wants boolean
function watch:Follow(who, wants)
    followers[who] = wants or nil
    if following == (next(followers) ~= nil) then return end
    following = not following
    if not following then
        ears:UnregisterAllEvents()
        hits:Stop()
        return
    end
    ears:RegisterEvent("PLAYER_SWING")
    ears:RegisterEvent("PLAYER_REGEN_ENABLED")
    ears:RegisterUnitEvent("UNIT_AURA", "player")
    ears:RegisterUnitEvent("UNIT_COMBAT", "target")
    hits:Start()
end

---@param _ string the event
---@param unit string
---@param _cast string
---@param spell number
function watch:OnSpellCast(_, unit, _cast, spell)
    local cast = Addon.OwnSeal(unit, spell)
    if cast then
        seal, sealEnds = cast.key, GetTime() + Addon.SEAL_LASTS
    end
end

watch:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED", "OnSpellCast")
watch:RegisterMessage(Addon.messages.sealLost, function()
    seal = nil
end)
