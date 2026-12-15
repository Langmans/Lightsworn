local _, ns = ...

-- Who could not be blessed because something stood in between. The game has no way to ask beforehand, so
-- it is learned from the error a cast gives; for a while the others go first. An option puts a message of
-- its own in place of the game's, naming who and what.

---@type Addon
local Addon = ns

local HIDE_TIME = 10 -- seconds until they count as in sight again
local CAST_TIME = 1 -- seconds after a click in which an error is about it

-- Until when somebody counts as out of sight, by name.
---@type table<string, number>
local hidden = {}
-- Whom the last click was for, and when: their name, class, and the spell.
---@type { name: string?, class: string?, spell: string?, at: number }
local aim = { at = 0 }
-- Whether the game's frame for errors gets them from here, which then passes on all others.
local taken = false

---Whether a unit was out of sight a moment ago.
---@param unit string
---@return boolean
function Addon.OutOfSight(unit)
    local name = Addon.FullName(unit)
    local till = name and hidden[name]
    return till ~= nil and till > GetTime()
end

---Remembers whom a button that casts is about to bless. For its PreClick: the error may come before
---the click is over. A macro is only ever for who is outside the group.
---@param button Button
function Addon.NoteAim(button)
    local unit = button:GetAttribute("unit") or button:GetAttribute("unit1") --[[@as string?]]
    aim.spell = button:GetAttribute("spell") or button:GetAttribute("spell1") --[[@as string?]]
    aim.at = GetTime()
    local stranger = Addon.stranger
    if unit then
        aim.name, aim.class = Addon.FullName(unit), select(2, UnitClass(unit))
    elseif stranger and (button:GetAttribute("macrotext") or button:GetAttribute("macrotext1")) then
        aim.name, aim.class = stranger.name, stranger.class
    else
        aim.name = nil
    end
end

---The message for a blessing of yours that did not reach somebody: their class icon and name in its
---colour, the blessing's icon and name, and the game's own reason.
---@param reason string
---@return string
local function Message(reason)
    local spell = (aim.spell --[[@as string]]):gsub("%(.*%)$", "")
    local name = (aim.name --[[@as string]]):match("^[^-]+")
    return ("%s  %s: %s"):format(
        Addon.ClassTag(aim.class --[[@as string]], name),
        Addon.WithIcon(C_Spell.GetSpellTexture(spell), spell),
        reason
    )
end

---@param event string
---@param kind number
---@param message string
function Addon:OnGameError(event, kind, message)
    local sight = message == SPELL_FAILED_LINE_OF_SIGHT
    local ours = self.Readable(message)
        and (sight or message == ERR_SPELL_OUT_OF_RANGE)
        and aim.name ~= nil
        and aim.spell ~= nil
        and GetTime() - aim.at <= CAST_TIME
    if taken and ours then
        UIErrorsFrame:AddMessage(Message(message), 1, 0.1, 0.1, 1)
    elseif taken then
        UIErrorsFrame:GetScript("OnEvent")(UIErrorsFrame, event, kind, message)
    end
    if not ours then return end
    if sight then
        hidden[aim.name] = GetTime() + HIDE_TIME
        self:QueueRefresh()
    end
    aim.name = nil
end

---Takes the game's errors over while the option wants a message of its own, or gives them back.
function Addon:FollowErrors()
    local own = self.db.profile.ownErrors == true
    if own == taken then return end
    taken = own
    if own then
        UIErrorsFrame:UnregisterEvent("UI_ERROR_MESSAGE")
    else
        UIErrorsFrame:RegisterEvent("UI_ERROR_MESSAGE")
    end
end

function Addon:SetupSight()
    self:RegisterEvent("UI_ERROR_MESSAGE", "OnGameError")
    self:FollowErrors()
end
