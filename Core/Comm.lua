local _, ns = ...

-- Talking with the group's PallyPower, Benediction and Lightwork users: PallyPower's messages as raw
-- addon messages, sent by LibPallyPowerSync through ChatThrottleLib. Forever can shut addons out of the
-- chat for a while; what there was to say waits until it opens.

---@type Addon
local Addon = ns
local Wire = Addon.Wire

local ANSWER_DELAY = 1 -- seconds to gather several questions, or changes of your own, into one answer

-- Texts waiting for the chat to open, each with its prefix.
---@type { text: string, prefix: string? }[]
local waiting = {}
-- Your spells and assignments as last told.
local toldSelf, toldAuras = "", ""
-- Announce once the chat opens: by then the time left of a cooldown is another.
local announceLate = false

---The group's channel, nil when alone.
---@return string?
function Addon.Channel()
    if IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then return "INSTANCE_CHAT" end
    if IsInRaid() then return "RAID" end
    return IsInGroup() and "PARTY" or nil
end

---Whether you are in a raid, and not in a battleground's.
---@return boolean
function Addon.InOwnRaid()
    local _, place = IsInInstance()
    return IsInRaid() and place ~= "pvp"
end

---Whether the game keeps addons out of the chat now.
---@return boolean
function Addon.ChatClosed()
    return C_ChatInfo.InChatMessagingLockdown ~= nil and C_ChatInfo.InChatMessagingLockdown()
end

---Sends a text to the group, if there is one.
---@param text string
---@param prefix string? not PallyPower's
function Addon:Send(text, prefix)
    local channel = self:Blesses() and self.Channel()
    if not channel then return end
    if self.ChatClosed() then
        waiting[#waiting + 1] = { text = text, prefix = prefix }
        self.Log("out", text, "waits")
        return
    end
    if prefix then
        self.Log("out", text)
        ChatThrottleLib:SendAddonMessage("NORMAL", prefix, text, channel)
        return
    end
    -- Another addon on LibPallyPowerSync may have just said the same: the library sends it once.
    self.Log("out", text, not self.Sync:Send(text, channel) and "sent already" or nil)
end

---The chat may have opened: says what was waiting.
function Addon:SendWaiting()
    if self.ChatClosed() then return end
    for _, one in ipairs(waiting) do
        self:Send(one.text, one.prefix)
    end
    wipe(waiting)
    if announceLate then self:Announce() end
    self:QueueRefresh()
end

---Sends a paladin's overrides for players of the group.
---@param name string
---@param overrides table<string, string|false> player -> blessing, false to take it away
function Addon:SendOverrides(name, overrides)
    ---@type AddonOverride[]
    local list = {}
    for player, key in pairs(overrides) do
        local member = self.memberByName[player]
        if member then list[#list + 1] = { player = player, class = member.class, key = key or nil } end
    end
    for _, text in ipairs(Wire.Overrides(name, list)) do
        self:Send(text)
    end
end

---Puts free assign on or off, as the settings say for the group you are in. Not in a party the game
---made: those in it are strangers.
---@return boolean changed
function Addon:UpdateFree()
    local me = self.me
    if not me then return false end
    ---@type string
    local mode = self.db.profile.freeMode
    local party = IsInGroup() and not IsInRaid() and not IsInGroup(LE_PARTY_CATEGORY_INSTANCE)
    local free = mode == self.freeModes.always or mode == self.freeModes.party and party
    if free == me.free then return false end
    me.free = free
    return true
end

---Tells the group whether your free assign is on, and your symbols.
function Addon:SendStatus()
    local me = self.me --[[@as AddonPaladin]]
    self:Send(Wire.Status(me.free, me.symbols, self:RescuesToTell()))
end

---As leader or assistant, tells the group what the paladins without an addon were given: nobody else
---will. Not in a group the game made, where nobody gives them anything.
function Addon:SendSilent()
    if not self.IsLead(self.player) or IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then return end
    for name, paladin in pairs(self.plan.paladins) do
        if not paladin.heard then
            if next(paladin.assign) then self:Send(Wire.Row(name, paladin.assign)) end
            if paladin.aura then self:Send(Wire.Aura(name, paladin.aura)) end
            self:SendOverrides(name, paladin.overrides)
        end
    end
end

---Tells the group what you can give and whom.
function Addon:Announce()
    announceLate = self.ChatClosed()
    if announceLate then return end
    self:SendSilent()
    local me = self.me
    if not me then return end
    toldSelf, toldAuras = Wire.Self(me.known, me.assign), Wire.Auras(me.auras, me.aura)
    self:Send(toldSelf)
    self:Send(toldAuras)
    self:SendStatus()
    self:SendOverrides(me.name, me.overrides)
end

---Announces when your spells are no longer what you told.
function Addon:AnnounceChanges()
    local me = self.me
    if not me then return end
    if Wire.Self(me.known, me.assign) ~= toldSelf or Wire.Auras(me.auras, me.aura) ~= toldAuras then
        self:Soon("Announce", ANSWER_DELAY)
    end
    self:AnnounceSealChanges()
    self:CheckRescues()
end

---Just joined: says who you are and asks the same.
function Addon:Greet()
    self:Announce()
    self:Send(Wire.REQ)
    self:GreetSeals()
end

---@param _ string the event
---@param prefix string
---@param text string
---@param _channel string
---@param sender string
function Addon:OnAddonMessage(_, prefix, text, _channel, sender)
    local ofSeals = self.IsSealPrefix(prefix)
    if
        prefix ~= Wire.PREFIX and not ofSeals
        or not self:Blesses()
        or not self.Readable(text)
        or not self.Readable(sender)
    then
        return
    end
    local name = self.SenderName(sender)
    if name == self.player then return end
    local line = sender .. ": " .. text
    if not name then
        self.Log("in", line, "not in the group")
        return
    end
    if ofSeals then
        self.Log("in", line, not self:HearSeals(name, text) and "not understood or not allowed" or nil)
        return
    end
    local message = Wire.Decode(text)
    if not message then
        self.Log("in", line, "not understood")
        return
    end
    self:WatchChange(name, message)
    if message.kind == Wire.kinds.req then
        self:Soon("Announce", ANSWER_DELAY)
    elseif self.plan:Apply(name, message, self.IsLead) then
        -- A leader's message can name someone who has just left.
        self:PrunePlan()
        local paladin = self.plan.paladins[name]
        if paladin then self:GuessSeals(paladin, self.memberByName[name].level) end
        self:PlanChanged(true)
        self:FillShared()
    else
        self.Log("in", line, "not allowed")
        return
    end
    self.Log("in", line)
end

function Addon:SetupComm()
    C_ChatInfo.RegisterAddonMessagePrefix(Wire.PREFIX)
    self.SetupSeals()
    self:RegisterEvent("CHAT_MSG_ADDON", "OnAddonMessage")
    if C_EventUtils.IsEventValid("ADDON_RESTRICTION_STATE_CHANGED") then
        self:RegisterEvent("ADDON_RESTRICTION_STATE_CHANGED", "SendWaiting")
    end
end
