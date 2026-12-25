local _, ns = ...

-- A paladin of the group who says !bless, in a whisper to you or in the group's chat, gets their part
-- whispered back.

---@type Addon
local Addon = ns
local L = Addon.L

local COMMAND = "!bless"
local COOLDOWN = 5 -- seconds until the same player is answered again

-- When each player was last answered.
---@type table<string, number>
local answered = {}

---Whether it is you who answers the group's chat, so not everybody does: of the paladins with an
---addon the one who leads most, then the first by name. Without any of them, the leader.
---@return boolean
local function IsSpokesman()
    ---@type string?, number
    local first, most = nil, -1
    for _, name in ipairs(Addon.plan:Names()) do
        local rank = Addon.Rank(name)
        if Addon.plan.paladins[name].heard and rank > most then
            first, most = name, rank
        end
    end
    if first then return first == Addon.player end
    return Addon.Rank(Addon.player) == 2
end

---Somebody said something in a whisper or the group's chat.
---@param event string
---@param text string
---@param sender string
function Addon:OnChat(event, text, sender)
    if not self.Readable(text) or not self.Readable(sender) then return end
    if event == "CHAT_MSG_WHISPER" and self:HearStop(text, sender) then return end
    if not self.db.profile.answer or not self:Blesses() then return end
    if strtrim(text):lower() ~= COMMAND or self.ChatClosed() then return end
    local name = self.SenderName(sender)
    if not name or name == self.player or self.memberByName[name].class ~= "PALADIN" then return end
    if event ~= "CHAT_MSG_WHISPER" and not IsSpokesman() then return end
    local now = GetTime()
    if answered[name] and now - answered[name] < COOLDOWN then return end
    answered[name] = now
    self:TellPart(name, sender)
end

function Addon:SetupAsk()
    for _, event in ipairs({
        "CHAT_MSG_WHISPER",
        "CHAT_MSG_PARTY",
        "CHAT_MSG_PARTY_LEADER",
        "CHAT_MSG_RAID",
        "CHAT_MSG_RAID_LEADER",
        "CHAT_MSG_INSTANCE_CHAT",
        "CHAT_MSG_INSTANCE_CHAT_LEADER",
    }) do
        self:RegisterEvent(event, "OnChat")
    end
end
