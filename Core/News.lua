local _, ns = ...

-- Toasts for what just happened, once each, where the reminders (Remind.lua) are for what is so until you do something.
-- News of a fight waits for its end. Here is what the core has to tell; a module tells its own by Addon:ToastNews.

---@type Addon
local Addon = ns
local L = Addon.L

local PREFIX = "remind:" -- of the toasts' keys, as those of the reminders
local SETTLE = 5 -- seconds until a change of paladins is looked at: people come and go, and their addons say what they give
local LOOKS = 6 -- times the last group is looked for after a change, as who has no addon is known later

-- What waits until you can do something again, by its key.
---@type table<string, LibCheersToast>
local waiting = {}
-- The paladins of the group besides you: as they are, and as you last heard. The second is nil until the first look.
---@type table<string, boolean>, table<string, boolean>?
local present, known = {}, nil
local started = false -- whether the group was read before
local offered = true -- whether the last group was told of, or is not to be, in this one
local looks = 0

---Shows a toast for something that happened. A later one with the same key takes its place.
---@param toast LibCheersToast
function Addon:ToastNews(toast)
    if not self.db.profile.remindOn then return end
    toast.key, toast.source = PREFIX .. toast.key, self.NAME
    waiting[toast.key] = toast
    self:ShowWaiting()
end

---Shows what waited, once you are not busy any more.
function Addon:ShowWaiting()
    if not next(waiting) or self.IsBusy() then return end
    for _, toast in pairs(waiting) do
        self.toasts:Drop(toast.key)
        self.toasts:Show(toast)
    end
    wipe(waiting)
end

---Says what somebody else changed in your part. Not in combat: the chat has it too.
---@param by string
---@param text string
function Addon:ToastChange(by, text)
    if not self.db.profile.remindChanges or self.IsBusy() then return end
    self:ToastNews({
        key = "change",
        title = L.REMIND_CHANGE:format(by),
        text = text,
        hint = L.REMIND_OPEN,
        icon = C_Item.GetItemIconByID(self.SYMBOL_OF_KINGS),
        OnClick = self.OpenWindow,
    })
end

---Says that somebody whispered !stop.
---@param name string
function Addon:ToastStop(name)
    if not self.db.profile.remindStop then return end
    self:ToastNews({
        key = "stop",
        title = L.NEWS_STOP:format(self.ShortName(name)),
        text = L.NEWS_STOP_TEXT:format(self.NAME),
        icon = "Interface\\Icons\\Spell_Holy_Silence",
    })
end

---@param one table<string, string>
---@param other table<string, string>
---@return boolean
local function IsSame(one, other)
    for key, blessing in pairs(one) do
        if other[key] ~= blessing then return false end
    end
    for key in pairs(other) do
        if one[key] == nil then return false end
    end
    return true
end

---Whether two paladins' parts give the same blessings.
---@param a AddonPart
---@param b AddonPart
---@return boolean
local function GivesSame(a, b)
    return IsSame(a.assign, b.assign) and IsSame(a.overrides, b.overrides)
end

---The paladins of the last group, when all of them are here and putting it back changes something.
---@return string[]?
local function LastGroup()
    local last, paladins = Addon.db.char.last, Addon.plan.paladins
    if not last then return nil end
    ---@type string[]
    local names = {}
    local differs = false
    for name, part in pairs(last) do
        local paladin = paladins[name]
        if not paladin then return nil end
        if name ~= Addon.player then names[#names + 1] = Addon.ShortName(name) end
        differs = differs or Addon:CanEdit(name) and not GivesSame(part, paladin)
    end
    table.sort(names)
    return differs and #names > 0 and names or nil
end

---Offers to put back who gave what in the last group; looks a few times.
---@return boolean told
function Addon:OfferLastGroup()
    if offered or not self.db.profile.remindLast then return false end
    local names = LastGroup()
    if not names then
        looks = looks + 1
        if looks < LOOKS then self:Soon("OfferLastGroup", SETTLE) end
        return false
    end
    offered = true
    self:ToastNews({
        key = "paladins",
        title = L.NEWS_LAST,
        text = table.concat(names, ", "),
        hint = L.NEWS_LAST_HINT,
        icon = C_Item.GetItemIconByID(self.SYMBOL_OF_KINGS),
        OnClick = function()
            Addon:LoadLastGroup()
        end,
    })
    return true
end

---The names in one list that are not in the other, as "New: Ana, Bo".
---@param text string
---@param names table<string, boolean>
---@param others table<string, boolean>
---@return string?
local function Missing(text, names, others)
    ---@type string[]
    local found = {}
    for name in pairs(names) do
        if not others[name] then found[#found + 1] = Addon.ShortName(name) end
    end
    table.sort(found)
    return #found > 0 and text:format(table.concat(found, ", ")) or nil
end

---Says which paladins came and left since the last time.
function Addon:CheckPaladins()
    if not known or not self:Blesses() then return end
    local came, left = Missing(L.NEWS_CAME, present, known), Missing(L.NEWS_LEFT, known, present)
    known = CopyTable(present)
    if self:OfferLastGroup() or not came and not left or not self.db.profile.remindPaladins then return end
    local handsOut = self.HandsOut(self.player)
    if not handsOut and not self.me or IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then return end
    self:ToastNews({
        key = "paladins",
        title = L.NEWS_PALADINS,
        text = came and left and came .. "; " .. left or came or left,
        hint = handsOut and L.NEWS_PALADINS_HINT or L.REMIND_OPEN,
        icon = C_Item.GetItemIconByID(self.SYMBOL_OF_KINGS),
        OnClick = handsOut and function()
            Addon:AutoAssignAll()
        end or self.OpenWindow,
    })
end

---The group was read, and everybody in it is known.
function Addon:PaladinsRead()
    wipe(present)
    if not IsInGroup() then
        known, offered, started = nil, false, true
        return
    end
    for _, member in ipairs(self.members) do
        if member.class == "PALADIN" and member.name ~= self.player then present[member.name] = true end
    end
    if not known then
        known = CopyTable(present)
        -- After a reload the group is the same, and so is what it gives.
        offered = not started
        started = true
    end
    looks = 0
    self:Soon("CheckPaladins", SETTLE)
end
