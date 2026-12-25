local _, ns = ...

-- The switch of the blessings: the window's table, the bar and its key, their toasts, and the talk with
-- PallyPower users. All of that is in the core, which asks `Blesses` before it shows, casts or says anything.

---@type Addon
local Addon = ns
local L = Addon.L

local GREET_DELAY = 1 -- seconds; at login the core's own greeting is already on its way, and it goes once
local offSince = 0

---@type AddonModule
local M = Addon:NewModule("Blessings")
M.title, M.description = L.BLESSINGS, L.BLESSINGS_DESC
M.defaults = { profile = {} }
M.answers = {}

---@return boolean
function M.answers.Blesses()
    return true
end

function M:OnEnable()
    self:StartAnswering()
    Addon:AskRival()
    -- What the group said meanwhile went unheard. Another profile only stops and starts every module at once.
    if IsInGroup() and GetTime() > offSince then Addon:Soon("Greet", GREET_DELAY) end
end

function M:OnDisable()
    offSince = GetTime()
    self:StopAnswering()
    Addon.tour:Stop()
    -- Ends a whisper that was to go out by itself.
    Addon:CountDown()
end

function M.GetOptions()
    return { args = {} }
end
