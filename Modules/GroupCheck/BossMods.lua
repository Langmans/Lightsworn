local _, ns = ...

-- Who in a raid has a boss mod on. BigWigs and DBM tell the group their version, and answer whoever asks;
-- so you need neither yourself. Their whole raid answers at once, so it is asked as seldom as will do: both
-- ask for both themselves when they join a group, and everybody hears the answers.

---@type Addon
local Addon = ns
local M = Addon:GetModule("GroupCheck") --[[@as AddonGroupCheck]]

local ANSWER_TIME = 10 -- seconds: they wait three themselves, and longer while others ask too
local ASK_AGAIN = 30 -- seconds between two times
local JUST_ASKED = 12 -- seconds a question by anybody does for who is here now
local OTHERS_FIRST = 4 -- seconds for your own boss mod to ask, once you are in a raid

-- By the prefix of their messages: the name; how it is asked, BigWigs by a version 0; the messages that ask;
-- those that tell a version, of which BigWigs also sends its question; and when anybody last asked.
---@type table<string, { name: string, ask: string, asks: string, told: string, askedAt: number }>
local mods = {
    BigWigs = { name = "BigWigs", ask = "Q^0^", asks = "^Q%^", told = "^[VQ]%^0*[1-9]", askedAt = -ASK_AGAIN },
    D5 = {
        name = "DBM",
        ask = "\t1\tH\t",
        asks = "^[^\t]*\t%d+\tH",
        told = "^[^\t]*\t%d+\tV\t",
        askedAt = -ASK_AGAIN,
    },
}
Addon.BOSS_MOD_ORDER = { "BigWigs", "DBM" }

-- What a player has in the shape of Addon.buffs, for the same counting.
local HAS, HAS_NOT = { bossMod = 0 }, {}

-- Player -> the name of their boss mod, and -> when they were first asked.
---@type table<string, string>, table<string, number>
local modOf, askedAt = {}, {}
-- Since when it is wanted here.
---@type number?
local wantedSince

---Whether the settings want it here.
---@return boolean
function M:WantsBossMods()
    return M.db.profile.bossMods --[[@as boolean]] and Addon.InOwnRaid()
end

---A player's boss mod, and the same for the counting: nil while they may still answer.
---@param name string
---@return string? mod
---@return table<string, number>? buffs
function M.BossModOf(name)
    if modOf[name] then return modOf[name], HAS end
    local at = askedAt[name]
    return nil, at and GetTime() - at >= ANSWER_TIME and HAS_NOT or nil
end

---Whether a player is here to answer and hasn't yet.
---@param member AddonMember
---@return boolean
local function IsUnheard(member)
    return member.online and not member.owner and not modOf[member.name]
end

---Asks the group what nobody else just asked, when there is somebody to hear from.
---@param again boolean? also for who was asked before and never answered
function M:AskBossMods(again)
    local now, needed, due = GetTime(), false, false
    wantedSince = M:WantsBossMods() and (wantedSince or now) or nil
    if not wantedSince then return end
    for _, member in ipairs(Addon.members) do
        needed = needed or IsUnheard(member) and (again or not askedAt[member.name])
    end
    if not needed then return end
    for _, mod in pairs(mods) do
        local ago = now - mod.askedAt
        if ago > JUST_ASKED and ago < ASK_AGAIN then return end
        due = due or ago >= ASK_AGAIN
    end
    if due and (Addon.ChatClosed() or now - wantedSince < OTHERS_FIRST) then return end
    for prefix, mod in pairs(mods) do
        if now - mod.askedAt >= ASK_AGAIN then
            mod.askedAt = now
            ChatThrottleLib:SendAddonMessage("NORMAL", prefix, mod.ask, Addon.Channel() --[[@as string]])
        end
    end
    for _, member in ipairs(Addon.members) do
        if IsUnheard(member) then askedAt[member.name] = askedAt[member.name] or now end
    end
end

---You left the group.
function M.ForgetBossMods()
    wipe(modOf)
    wipe(askedAt)
    wantedSince = nil
    for _, mod in pairs(mods) do
        mod.askedAt = -ASK_AGAIN
    end
end

---An addon's message: notes who asks for boss mods, and whose told its version.
---@param _ string the event
---@param prefix string
---@param text string
---@param _channel string
---@param sender string
function M:HearBossMod(_, prefix, text, _channel, sender)
    local mod = mods[prefix]
    if not mod or not Addon.Readable(text) or not Addon.Readable(sender) then return end
    local name = Addon.SenderName(sender)
    if not name then return end
    if text:find(mod.asks) then mod.askedAt = GetTime() end
    -- BigWigs can answer as DBM as well: then it is BigWigs.
    if not text:find(mod.told) or modOf[name] == mod.name or modOf[name] == mods.BigWigs.name then return end
    modOf[name] = mod.name
    Addon:QueueRefresh()
end

function M.StartBossMods()
    for prefix in pairs(mods) do
        C_ChatInfo.RegisterAddonMessagePrefix(prefix)
    end
end
