local _, ns = ...

-- Who wants no whispers from you: they whispered !stop. The first whisper of a session tells them they can.
-- It counts for all the addon whispers in your name, but for the answer to !bless: that they ask for.

---@type Addon
local Addon = ns
local L = Addon.L

local COMMAND = "!stop"

-- Who heard of !stop this session.
---@type table<string, boolean>
local offered = {}

---@param name string
---@return boolean
function Addon.IsQuiet(name)
    return Addon.db.global.quiet[name] or false
end

---Has the addon whisper somebody no longer, or again.
---@param name string
---@param quiet boolean
function Addon.SetQuiet(name, quiet)
    Addon.db.global.quiet[name] = quiet or nil
    Addon:ApplySettings()
end

---Tells who was just whispered how to have no more of it, once a session.
---@param name string
function Addon:OfferStop(name)
    if offered[name] then return end
    offered[name] = true
    self:Say(L.QUIET_OFFER:format(self.NAME), "WHISPER", name)
end

---Somebody whispered you: heeds !stop, from the group or from who was whispered before leaving it.
---@param text string
---@param sender string
---@return boolean heard it was !stop
function Addon:HearStop(text, sender)
    if strtrim(text):lower() ~= COMMAND then return false end
    local name = self.SenderName(sender) or Ambiguate(sender, "none")
    if not self.memberByName[name] and not offered[name] or self.IsQuiet(name) then return true end
    self.SetQuiet(name, true)
    self:Print(L.QUIET_NOTE:format(name))
    self:ToastStop(name)
    if not self.ChatClosed() then self:Say(L.QUIET_DONE:format(self.NAME), "WHISPER", sender) end
    return true
end
