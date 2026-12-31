local _, ns = ...

-- Paladins who follow a plan that is not the group's. In WhoDoesWhat the raid chooses between its own plan, at first,
-- and PallyPower's. Its own is worked out by each copy and is not in its messages, so this only hears who has the addon
-- and which of the two holds; the window says so. Its messages: a table by LibSerialize, compressed and made fit for the
-- chat by LibDeflate, sent by AceComm. Its parts are put together here: AceComm's own reader breaks on a text the game
-- hides from addons.

---@type Addon
local Addon = ns

local PREFIX = "WhoDoesWhat"
local STATE, PALLYPOWER = "STATE", "pallypower"
-- What AceComm begins a text with that is a part of one; one that is whole has none.
local FIRST, NEXT, LAST, WHOLE = "\001", "\002", "\003", "\004"

local Deflate = LibStub("LibDeflate") --[[@as AddonLibDeflate]]
local Serialize = LibStub("LibSerialize") --[[@as AddonLibSerialize]]

-- Who was heard with it in this group.
---@type table<string, true>
local users = {}
-- Whether the raid chose PallyPower's plan. Told only when somebody changes something: until then the addon's default.
local followsPallyPower = false

-- Sender -> what came of a message in parts.
---@type table<string, string>
local parts = {}

---Whether a paladin does not follow what is handed out here, as far as is known. In a group the game made nobody hands
---anything out.
---@param name string
---@return boolean
function Addon:FollowsOwnPlan(name)
    return users[name] == true and not followsPallyPower and not IsInGroup(LE_PARTY_CATEGORY_INSTANCE)
end

---What a text makes with those before it.
---@param sender string
---@param text string
---@return string? message nil while there is more to come
local function Join(sender, text)
    local control, rest = text:match("^([%z\001-\009])(.*)")
    if not control then return text end
    if control == WHOLE then return rest end
    local before = parts[sender]
    if control == FIRST then
        parts[sender] = rest
    elseif before and control == NEXT then
        parts[sender] = before .. rest
    elseif before and control == LAST then
        parts[sender] = nil
        return before .. rest
    end
    return nil
end

---@param text string
---@return AddonOwnPlanMessage? message nil when it can't be read
local function Decode(text)
    local packed = Deflate:DecodeForWoWAddonChannel(text)
    local plain = packed and Deflate:DecompressDeflate(packed)
    if not plain then return nil end
    local ok, message = Serialize:Deserialize(plain)
    return ok and type(message) == "table" and message --[[@as AddonOwnPlanMessage]] or nil
end

---@param _ string the event
---@param prefix string
---@param text string
---@param _channel string
---@param sender string
local function OnMessage(_, prefix, text, _channel, sender)
    if prefix ~= PREFIX or not (Addon:Blesses() and Addon.Readable(text) and Addon.Readable(sender)) then return end
    local name = Addon.SenderName(sender)
    if not name then return end
    local before = followsPallyPower
    local whole = Join(name, text)
    local message = whole and Decode(whole)
    if message and message.t == STATE and type(message.state) == "table" then
        followsPallyPower = message.state.pallyBuffSource == PALLYPOWER
    end
    -- Your own copy can change what the raid follows; you see what is handed out here.
    local known = users[name] or name == Addon.player
    if known and followsPallyPower == before then return end
    if not known then users[name] = true end
    Addon.Log("in", ("%s: %s, plan: %s"):format(sender, PREFIX, followsPallyPower and "PallyPower" or "its own"))
    Addon:QueueRefresh()
end

-- The addon object has its own handler for the group.
---@type AceEvent-3.0
local watch = {}
LibStub("AceEvent-3.0"):Embed(watch)

function Addon.SetupOwnPlans()
    C_ChatInfo.RegisterAddonMessagePrefix(PREFIX)
    watch:RegisterEvent("CHAT_MSG_ADDON", OnMessage)
    -- What the raid chose ends with the group.
    watch:RegisterEvent("GROUP_ROSTER_UPDATE", function()
        if IsInGroup() then return end
        wipe(users)
        wipe(parts)
        followsPallyPower = false
    end)
end
