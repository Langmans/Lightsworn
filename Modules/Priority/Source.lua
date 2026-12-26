local _, ns = ...

-- What every source of what to press next has in common. An addon hands in a plain table with its functions
-- (RegisterProvider); a source asks those, so that one that breaks costs only its own answer: that goes to the log,
-- and the addon's own list shows.

---@type Addon
local Addon = ns
local M = Addon:GetModule("Priority") --[[@as AddonPriority]]

---@type AddonPrioritySource
local Source = {}
Source.__index = Source

---@param provider AddonPriorityProvider
---@return AddonPrioritySource
function M.NewSource(provider)
    return setmetatable({
        provider = provider,
        key = provider.key,
        name = provider.name,
        frame = provider.frame,
        broken = {},
    }, Source)
end

---@param source AddonPrioritySource
---@param name string
---@param ok boolean
---@param ... GameValue what the function gave, or the error
---@return boolean ok
---@return GameValue ...
local function Checked(source, name, ok, ...)
    if ok then
        source.broken[name] = nil
        ---@diagnostic disable-next-line: unknown-return-type
        return true, ...
    end
    -- It is asked many times a second: once in the log is enough.
    if not source.broken[name] then Addon.Log("priority", source.key .. " " .. name, tostring((...))) end
    source.broken[name] = true
    return false
end

---Asks one of the provider's functions.
---@param name string
---@param ... GameValue
---@return boolean ok false when it broke
---@return GameValue ... what the function gives
function Source:Ask(name, ...)
    local functions = self.provider --[[@as table<string, function>]]
    return Checked(self, name, pcall(functions[name], ...))
end

---Whether it can be chosen.
---@return boolean
function Source:IsAvailable()
    local _, answer = self:Ask("IsAvailable")
    return answer and true or false
end

---Whether it has an answer now.
---@return boolean
function Source:IsReady()
    local _, answer = self:Ask("IsReady")
    return answer and true or false
end

---@param place number
---@return boolean ok
---@return AddonPriorityTexture? texture
---@return number? readyAt
---@return number? spell
function Source:GetIcon(place)
    local ok, answer, at, id = self:Ask("GetIcon", place)
    local texture = answer --[[@as AddonPriorityTexture?]]
    local readyAt = at --[[@as number?]]
    local spell = id --[[@as number?]]
    return ok, texture, readyAt, spell
end

function Source:Start()
    if self.provider.Start then self:Ask("Start") end
end

function Source:Stop()
    if self.provider.Stop then self:Ask("Stop") end
end
