--@debug@
local _, ns = ...

-- Screenshots for development: the first time each kind of moment from the in-game checks
-- happens (the window, a fold-out, the bar per kind of status, combat, a changed plan), a grey
-- chat line says which, then one screenshot. The whole file is a --@debug@ block, so only a copy
-- straight from the repository has it; off until switched on, English only.

---@type Addon
local Addon = ns

local SHOT_DELAY = 0.3 -- seconds for the game to draw what changed before the screenshot
local SHOT_GAP = 2 -- seconds at least between two screenshots
local FIGHT = 10 -- seconds into a fight for a screenshot of it
local lastShot = -SHOT_GAP
-- The kinds noticed in the moment being looked at, for one screenshot together.
---@type string[]
local pending = {}

---The saved development data, made on first use.
---@return AddonDevData
local function Dev()
    local global = Addon.db.global
    global.dev = global.dev or { on = false, shots = {} }
    return global.dev
end

---The screenshot itself. C_Timer.After takes only a Lua function, not the client's Screenshot.
local function TakeScreenshot()
    Screenshot()
end

---Notes a kind for this moment's screenshot, when switched on and not shot yet.
---@param kind string
local function Notice(kind)
    local dev = Dev()
    if not dev.on or dev.shots[kind] then return end
    for _, noticed in ipairs(pending) do
        if noticed == kind then return end
    end
    pending[#pending + 1] = kind
end

---One screenshot for the kinds noticed, each said in chat first. Within SHOT_GAP of the last one
---there is none, and the kinds stay unmarked, so they are shot the next time.
local function Flush()
    if #pending == 0 then return end
    if GetTime() - lastShot < SHOT_GAP then
        wipe(pending)
        return
    end
    local shots = Dev().shots
    for _, kind in ipairs(pending) do
        shots[kind] = date("%Y-%m-%d %H:%M:%S")
        print("|cff888888[" .. Addon.NAME .. " dev] " .. kind .. "|r")
        Addon.Log("dev", kind)
    end
    wipe(pending)
    lastShot = GetTime()
    C_Timer.After(SHOT_DELAY, TakeScreenshot)
end

---Notes how the cells of the matrix are doing, as drawn by the window or the bar.
---@param where string
local function NoticeCells(where)
    for _, row in ipairs(Addon.coverage.rows) do
        for _, cell in pairs(row.cells) do
            if cell.status ~= Addon.status.none then Notice(where .. ": a cell " .. cell.status) end
            if cell.exceptions > 0 then Notice(where .. ": a player with their own blessing") end
        end
    end
end

hooksecurefunc(Addon, "UpdateMatrix", function()
    if not Addon.window.frame:IsShown() then return end
    Notice(IsInRaid() and "window: in a raid" or IsInGroup() and "window: in a party" or "window: alone")
    for _, row in ipairs(Addon.window.rows) do
        if row.member and row.frame:IsShown() then Notice("window: a class folded out") end
    end
    for _, name in ipairs(Addon.plan:Names()) do
        if not Addon.plan.paladins[name].heard then Notice("window: a paladin without an addon") end
    end
    if Addon.window.buttons.whisper:IsShown() then Notice("window: the whisper button") end
    if Addon.window.othersLabel:IsShown() then Notice("window: what other classes give") end
    NoticeCells("window")
    Flush()
end)

hooksecurefunc(Addon, "UpdateBar", function()
    local bar = Addon.bar
    if not bar.frame:IsShown() then return end
    if bar.handle:IsShown() and bar.handle:GetAlpha() > 0 then Notice("bar: its handle") end
    local stranger = Addon.stranger
    if stranger then
        local how = stranger.flags and "flagged for PvP" or "by " .. (stranger.unit or "name")
        Notice("bar: somebody outside the group, " .. how)
    end
    if bar.glowing then Notice("bar: a square glows") end
    local aura = Addon.me and Addon.me.aura
    if aura then Notice("bar: your aura " .. Addon:OwnStatus(aura, true)) end
    if Addon.tanking then Notice("bar: Righteous Fury " .. Addon:OwnStatus("fury", Addon:WantsFury())) end
    if InCombatLockdown() then Notice("bar: in combat") end
    NoticeCells("bar")
    Flush()
end)

---@param _ LibCheersToaster
---@param toast LibCheersToast
hooksecurefunc(Addon.toasts, "Show", function(_, toast)
    Notice("toast " .. toast.key)
    Flush()
end)

hooksecurefunc(Addon, "OpenSetupMenu", function()
    Notice("setups: the menu")
    Flush()
end)

hooksecurefunc(Addon, "LoadSetup", function()
    Notice("setups: one loaded")
    Flush()
end)

hooksecurefunc(Addon, "ShowCellTooltip", function()
    Notice("tooltip of a cell")
    Flush()
end)

hooksecurefunc(Addon, "OpenOptions", function()
    if not LibStub("AceConfigDialog-3.0").OpenFrames[Addon.NAME] then return end
    Notice("options window")
    Flush()
end)

local tracker = Addon:GetModule("CombatTracker", true) --[[@as AddonCombatTracker?]]
if tracker then
    ---@param self AddonCombatTracker
    hooksecurefunc(tracker, "UpdateShown", function(self)
        if self.frame:GetAlpha() == 0 then return end
        if self.previewing then
            Notice("tracker: the preview, " .. self.db.profile.style)
        elseif self.fighting then
            Notice("tracker: in combat, " .. self.db.profile.style)
        end
        Flush()
    end)
end

-- The game draws the tracker and hides what is on you, so moments in a fight stand for the stacks.
if tracker then
    local fight = {}
    LibStub("AceEvent-3.0"):Embed(fight)
    fight:RegisterEvent("PLAYER_REGEN_DISABLED", function()
        C_Timer.After(FIGHT, function()
            if not InCombatLockdown() or not tracker.frame or tracker.frame:GetAlpha() == 0 then return end
            Notice("tracker: well into a fight, " .. tracker.db.profile.look)
            if tracker.db.profile.swing then Notice("tracker: the swing timer") end
            Flush()
        end)
    end)
end

local priority = Addon:GetModule("Priority", true) --[[@as AddonPriority?]]
if priority then
    ---@param self AddonPriority
    hooksecurefunc(priority, "UpdateShown", function(self)
        if self.frame:GetAlpha() == 0 then return end
        local provider = self:Provider()
        local from = provider and provider.key or self:Build()
        Notice("what to press next: " .. (self.previewing and "the preview" or from))
        Flush()
    end)
end

-- Another paladin's addon said something: theirs is in the plan.
local listener = {}
LibStub("AceEvent-3.0"):Embed(listener)
listener:RegisterMessage(Addon.messages.planChanged, function()
    if #Addon.plan:Names() < 2 or not Addon.window.frame:IsShown() then return end
    Notice("window: another paladin")
    Flush()
end)

---The switch and the forget button, a box on the general options page.
---@return table
function Addon:DevOptions()
    return {
        type = "group",
        inline = true,
        name = "Development",
        order = 100,
        args = {
            on = {
                type = "toggle",
                name = "Dev screenshots",
                desc = "A screenshot the first time each kind of moment from the in-game checks happens. Repository copies only.",
                order = 1,
                get = function()
                    return Dev().on
                end,
                ---@param _ table AceConfig's info
                ---@param value boolean
                set = function(_, value)
                    Dev().on = value
                end,
            },
            forget = {
                type = "execute",
                name = "Forget the screenshots taken",
                order = 2,
                width = 1.5,
                func = function()
                    wipe(Dev().shots)
                end,
            },
        },
    }
end
--@end-debug@
