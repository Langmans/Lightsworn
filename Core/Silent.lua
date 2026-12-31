local _, ns = ...

-- Paladins without an addon, and those whose addon knows no seals: who stays silent on PallyPower's channel is in
-- the plan with what their level lets them give, and is told their part by whisper, at the press of a button or by
-- itself.

---@type Addon
local Addon = ns
local L = Addon.L

local SILENCE = 8 -- seconds seen online without a word; an addon speaks within three of joining
local MOMENT = 0.05 -- seconds a timer may come early

-- Since when each silent paladin has been online.
---@type table<string, number>
local since = {}
-- What each was last whispered.
---@type table<string, string>
local told = {}
-- What they gave before a reload, until they are in the plan again.
---@type table<string, AddonKeptPart>
local returning = {}
-- When the whisper goes out by itself; nil while it doesn't.
---@type number?
local whisperAt

---Fills in the highest rank a level allows of every spell. One that takes a talent stays out, unless
---it is there already: somebody has it from them.
---@param known table<string, AddonKnown>
---@param defs table<string, AddonGift>
---@param level number below 1 when the client doesn't show it
---@return boolean changed
local function Guess(known, defs, level)
    local changed = false
    for key, def in pairs(defs) do
        local spell = known[key]
        local rank = (spell or not def.talented) and #def.levels or 0
        while rank > 0 and level >= 1 and level < def.levels[rank] do
            rank = rank - 1
        end
        if rank > (spell and spell.rank or 0) then
            known[key] = { rank = rank, talent = 0 }
            changed = true
        end
    end
    return changed
end

---Whether a group member is a paladin whose addon, if any, has not spoken.
---@param member AddonMember
---@return boolean
local function IsSilent(member)
    if member.class ~= "PALADIN" or member.name == Addon.player then return false end
    local paladin = Addon.plan.paladins[member.name]
    return not (paladin and paladin.heard)
end

---Forgets what is kept of players who left.
---@param byName table<string, string|number>
local function Prune(byName)
    for name in pairs(byName) do
        if not Addon.memberByName[name] then byName[name] = nil end
    end
end

---Whether a paladin was given anything, a seal aside: their own addon may tell that one.
---@param paladin AddonPaladin
---@return boolean
local function HasPart(paladin)
    return next(paladin.assign) ~= nil or next(paladin.overrides) ~= nil or paladin.aura ~= nil
end

---Keeps the parts of paladins without an addon through a reload, and the seal of who has one without: nobody else
---tells them again.
function Addon:KeepForReload()
    ---@type table<string, AddonKeptPart>
    local kept = {}
    for name, part in pairs(returning) do
        if self.memberByName[name] and not self.plan.paladins[name] then kept[name] = part end
    end
    for name, paladin in pairs(self.plan.paladins) do
        if not paladin.heard and HasPart(paladin) or not paladin.sealsHeard and paladin.seal then
            kept[name] = {
                assign = CopyTable(paladin.assign),
                overrides = CopyTable(paladin.overrides),
                aura = paladin.aura,
                seal = paladin.seal,
                told = told[name],
            }
        end
    end
    self.db.char.reload = kept
end

---Takes what was kept, when this was a reload.
---@param isReload boolean?
function Addon:TakeFromReload(isReload)
    local kept = self.db.char.reload
    self.db.char.reload = nil
    if isReload and kept then returning = kept end
end

---Gives nobody their part of before the reload any more.
function Addon:ForgetReload()
    wipe(returning)
end

---@param known table<string, AddonKnown>
---@param key string
local function Learn(known, key)
    known[key] = known[key] or { rank = 1, talent = 0 }
end

---Gives a paladin who has just come in the plan their part of before the reload. They can give what is in it,
---talent or not.
---@param paladin AddonPaladin
local function GiveBack(paladin)
    local name = paladin.name
    local part = returning[name]
    returning[name] = nil
    if not part or HasPart(paladin) or not Addon:CanEdit(name) then return end
    for _, key in pairs(part.assign) do
        Learn(paladin.known, key)
    end
    for _, key in pairs(part.overrides) do
        Learn(paladin.known, key)
    end
    if part.aura then Learn(paladin.auras, part.aura) end
    local seal = paladin.seal
    if part.seal and not paladin.sealsHeard then
        seal = part.seal
        Learn(paladin.seals, seal)
    end
    Addon:SetPart(name, part.assign, part.overrides, part.aura, seal)
    told[name] = part.told
end

---Does what goes by level for the seals of a paladin whose addon says nothing of them, and gives back the one of
---before the reload.
---@param member AddonMember
---@return boolean changed
local function FindSeals(member)
    local name = member.name
    local paladin = Addon.plan.paladins[name]
    if not paladin or name == Addon.player or paladin.sealsHeard then return false end
    local changed = Addon:GuessSeals(paladin, member.level)
    local part = paladin.heard and returning[name]
    if not part then return changed end
    returning[name] = nil
    if part.seal and not paladin.seal and Addon:CanEdit(name) then
        Addon:SetPart(name, CopyTable(paladin.assign), CopyTable(paladin.overrides), paladin.aura, part.seal)
        told[name] = part.told
    end
    return true
end

---Takes the paladins who have been silent for long enough into the plan. Silence says nothing while
---the game keeps addons out of the chat, and in a group it made itself nobody assigns anybody.
function Addon:FindSilent()
    Prune(since)
    Prune(told)
    if self.ChatClosed() or IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then
        wipe(since)
        return
    end
    local now, changed = GetTime(), false
    for _, member in ipairs(self.members) do
        local name = member.name
        if not member.online or not IsSilent(member) then
            since[name] = nil
        else
            since[name] = since[name] or now
            if now - since[name] >= SILENCE then
                local paladin = self.plan:Paladin(name)
                GiveBack(paladin)
                local blessings = Guess(paladin.known, self.blessingDefs, member.level)
                local auras = Guess(paladin.auras, self.auraDefs, member.level)
                changed = changed or blessings or auras
            end
        end
        changed = FindSeals(member) or changed
    end
    if not changed then return end
    self:PlanChanged()
    -- What they gave before may show a talent.
    for _, member in ipairs(self.members) do
        self:BuffsChanged(member)
    end
end

---Whether somebody else of a player's class has a blessing.
---@param player AddonMember
---@param key string
---@return boolean
local function ClassmateHas(player, key)
    for _, member in ipairs(Addon.members) do
        local other = member.class == player.class and member ~= player
        if other and Addon.Coverage.Has(Addon.buffs[member.name], key, GetTime()) then return true end
    end
    return false
end

---Somebody has a buff from this unit: when it is a blessing a silent paladin can give it then, talent or
---not. Where nobody assigns them, it is also what they give that class, once nobody else there has the one
---from before.
---@param unit string
---@param key string
---@param receiver string the unit that has it
function Addon:SeenFrom(unit, key, receiver)
    if not self.blessingDefs[key] then return end
    local giver = self.memberByName[self.FullName(unit) or ""]
    if not giver or not IsSilent(giver) then return end
    local byGame = IsInGroup(LE_PARTY_CATEGORY_INSTANCE)
    if not byGame and not self.plan.paladins[giver.name] then return end
    local paladin, changed = self.plan:Paladin(giver.name), false
    if not paladin.known[key] then
        paladin.known[key] = { rank = 1, talent = 0 }
        changed = true
    end
    local member = byGame and self.memberByUnit[receiver]
    if member then
        local class = member.class
        local before = paladin.assign[class]
        -- A new one takes the place of the old one on who got it.
        if before ~= key and not (before and ClassmateHas(member, before)) then
            paladin.assign[class] = key
            changed = true
        end
    end
    if not changed then return end
    self:PlanChanged()
    self:FillShared()
end

-- Only the seal of a paladin, for the whisper.
---@type AddonPart
local sealOnly = { assign = {}, overrides = {} }

---A paladin's part as whispers.
---@param part AddonPart
---@return string[]
local function Lines(part)
    return Addon:PartLines(part, L.WHISPER_START:format(Addon.NAME))
end

---What of a paladin's part their own addon doesn't show them: all of it without one, else the seal.
---@param paladin AddonPaladin
---@return AddonPart
local function Unseen(paladin)
    if not paladin.heard then return paladin end
    sealOnly.seal = not paladin.sealsHeard and paladin.seal or nil
    return sealOnly
end

---Whispers these lines to a paladin, and keeps what they know now.
---@param name string
---@param target string the name as the game takes it for a whisper
---@param lines string[]
local function Tell(name, target, lines)
    for _, line in ipairs(lines) do
        Addon:Say(line, "WHISPER", target)
    end
    told[name] = table.concat(Lines(Unseen(Addon.plan.paladins[name])), "\n")
    Addon:UpdateMatrix()
end

---Whispers a paladin their part, or that they have none yet.
---@param name string
---@param target string the name as the game takes it for a whisper
function Addon:TellPart(name, target)
    local part = self.plan.paladins[name] and Lines(self.plan.paladins[name])
    if not part or #part == 0 then
        self:Say(L.NO_PART:format(self.NAME), "WHISPER", target)
        return
    end
    Tell(name, target, part)
end

---What a paladin should hear from you now, as their own addon doesn't show it; nil when there is nothing new, or
---it is not yours to say.
---@param name string
---@return string[]?
function Addon:News(name)
    local member = self.memberByName[name]
    if not member or not member.online or self.IsQuiet(name) or self.ChatClosed() then return nil end
    if name == self.player or not self:CanEdit(name) then return nil end
    local part = Lines(Unseen(self.plan.paladins[name]))
    if #part == 0 or table.concat(part, "\n") == told[name] then return nil end
    return part
end

---@return boolean
function Addon:HasNews()
    for _, name in ipairs(self.plan:Names()) do
        if self:News(name) then return true end
    end
    return false
end

---Whispers every paladin what is new in their part and their own addon doesn't show.
function Addon:WhisperNews()
    whisperAt = nil
    for _, name in ipairs(self.plan:Names()) do
        local news = self:News(name)
        if news then
            Tell(name, name, news)
            self:OfferStop(name)
        end
    end
end

---Has the whisper go out by itself once nothing changed for a while, where the options say so. Somebody
---else's change only makes yours wait longer: of several assistants, who hands out tells.
---@param byGroup boolean? changed by somebody else's message
function Addon:DelayWhisper(byGroup)
    if not self.db.profile.autoWhisper or not self:Blesses() or (byGroup and not whisperAt) then return end
    whisperAt = GetTime() + self.db.profile.whisperDelay
    self:CountDown()
end

---The whole seconds until the whisper goes out by itself; nil when it doesn't.
---@return number?
function Addon.WhisperIn()
    return whisperAt and math.max(0, math.ceil(whisperAt - GetTime() - MOMENT))
end

---Counts down to the whisper, which waits while the chat is closed.
function Addon:CountDown()
    if not self.db.profile.autoWhisper or not self:Blesses() then whisperAt = nil end
    if whisperAt and whisperAt - GetTime() <= MOMENT and not self.ChatClosed() then self:WhisperNews() end
    self:UpdateWhisperButton()
    if not whisperAt then return end
    -- On the whole seconds, whenever it began.
    local left = whisperAt - GetTime()
    self:Soon("CountDown", left > MOMENT and (left - MOMENT) % 1 + MOMENT or 1)
end
