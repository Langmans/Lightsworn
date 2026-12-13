local _, ns = ...

-- Who could not be blessed because something stood in between. The game has no way to ask beforehand, so
-- it is learned from the error a cast gives; for a while the others go first.

---@type Addon
local Addon = ns

local HIDE_TIME = 10 -- seconds until they count as in sight again
local CAST_TIME = 1 -- seconds after a click in which an error is about it

-- Until when somebody counts as out of sight, by name.
---@type table<string, number>
local hidden = {}
-- Whom the last click was for, and when.
---@type string?, number
local aimed, aimedAt = nil, 0

---Whether a unit was out of sight a moment ago.
---@param unit string
---@return boolean
function Addon.OutOfSight(unit)
    local name = Addon.FullName(unit)
    local till = name and hidden[name]
    return till ~= nil and till > GetTime()
end

---Remembers whom a button that casts is about to bless. For its PreClick: the error may come before
---the click is over.
---@param button Button
function Addon.NoteAim(button)
    local unit = button:GetAttribute("unit") or button:GetAttribute("unit1") --[[@as string?]]
    aimed, aimedAt = unit and Addon.FullName(unit), GetTime()
end

---@param _ string the event
---@param _kind number
---@param message string
function Addon:OnGameError(_, _kind, message)
    if not self.Readable(message) or message ~= SPELL_FAILED_LINE_OF_SIGHT then return end
    if not aimed or GetTime() - aimedAt > CAST_TIME then return end
    hidden[aimed] = GetTime() + HIDE_TIME
    aimed = nil
    self:QueueRefresh()
end

function Addon:SetupSight()
    self:RegisterEvent("UI_ERROR_MESSAGE", "OnGameError")
end
