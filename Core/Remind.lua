local _, ns = ...

-- Toasts (LibCheers) for what is yours to cast and is missing or runs out: your aura, Righteous Fury,
-- your blessings; and at a ready check, whatever your class, for other paladins who tank without Righteous Fury. A
-- toast says it and names the key; casting stays yours. Looked at on every refresh, so it makes no tables
-- until there is something to say.

---@type Addon
local Addon = ns
local L = Addon.L

local PREFIX = "remind:" -- of the toasts' keys
local AGAIN = 300 -- seconds until a toast for the same thing comes again
local AGAIN_SOLVED = 60 -- the same once it was solved in between: people come and go

-- The toasts, with the settings kept in the profile.
local cheers = LibStub("LibCheers-1.0") --[[@as LibCheers]]
---@return LibCheersSettings
local function Settings()
    return Addon.db.profile.toast --[[@as LibCheersSettings]]
end
local toasts = cheers:NewToaster(Addon.NAME, Settings, { accent = { 0.96, 0.55, 0.73 } })
Addon.toasts = toasts

-- Who needs a blessing of yours, as last looked at.
---@type string[]
local needy = {}
-- The blessing the first of them needs.
---@type string?
local needed

---The blessing of yours a player needs now; nil when they have it, or you can't give it.
---@param member AddonMember
---@return string?
local function Needs(member)
    if not member.online or member.dead or not member.visible then return nil end
    local key = Addon.plan.BlessingFor(Addon.me --[[@as AddonPaladin]], member)
    local buffs = Addon.buffs[member.name]
    if not key or not buffs then return nil end
    if Addon.Coverage.Has(buffs, key, GetTime() + Addon:BlessingLasting(member, key)) then return nil end
    return Addon:CastFor(key, member) and key
end

-- The tanks who have Salvation, as last looked at.
---@type AddonMember[]
local salved = {}

---Finds the tanks who have Salvation, which loses them the boss. Classic Era only, where it is.
---@return number
local function SalvedTanks()
    wipe(salved)
    if not Addon.blessings.salvation then return 0 end
    local now = GetTime()
    for _, member in ipairs(Addon.members) do
        if Addon.Coverage.Has(Addon.buffs[member.name], "salvation", now) and Addon.Tanks(member) then
            salved[#salved + 1] = member
        end
    end
    return #salved
end

---The paladin whose plan gives a player Salvation; nil when it is nobody's.
---@param member AddonMember
---@return string?
local function SalvationGiver(member)
    local plan = Addon.plan
    for _, name in ipairs(plan:Names()) do
        if plan.BlessingFor(plan.paladins[name], member) == "salvation" then return name end
    end
    return nil
end

-- The other paladins who run the aura you do, and that aura, as last looked at.
---@type string[]
local doubled = {}
---@type string?
local doubledKey

---Finds the aura you run that another paladin runs too, which only one of you need do.
---@return boolean
local function Doubled()
    wipe(doubled)
    doubledKey = nil
    local buffs, now = Addon.ownBuffs, GetTime()
    for _, key in ipairs(Addon.AURA_ORDER) do
        if buffs and Addon.Coverage.Has(buffs, key, now) then
            for _, member in ipairs(Addon.members) do
                if member.name ~= Addon.player and Addon.running[member.name] == key then
                    doubled[#doubled + 1] = Addon.ShortName(member.name)
                end
            end
            if #doubled > 0 then
                doubledKey = key
                return true
            end
        end
    end
    return false
end

-- The paladins who follow WhoDoesWhat's own plan, as last looked at.
---@type string[]
local ownPlanned = {}

---Finds those, for who gives blessings or hands them out.
---@return boolean
local function FindOwnPlans()
    wipe(ownPlanned)
    if not Addon.me and not Addon.HandsOut(Addon.player) then return false end
    for _, member in ipairs(Addon.members) do
        if Addon.plan.paladins[member.name] and Addon:FollowsOwnPlan(member.name) then
            ownPlanned[#ownPlanned + 1] = Addon.ShortName(member.name)
        end
    end
    return #ownPlanned > 0
end

---A click on a toast about the plan.
local function OpenWindow()
    local window = Addon.window
    if not window or not window.frame:IsShown() then Addon:ToggleWindow() end
end

-- In the order the key casts them.
---@type AddonReminder[]
local reminders = {
    {
        key = PREFIX .. "aura",
        setting = "remindAura",
        solved = true,
        Due = function()
            local me = Addon.me --[[@as AddonPaladin]]
            return Addon:OwnAuraSpell() ~= nil and Addon:OwnDue(me.aura, true)
        end,
        ---@param toast LibCheersToast
        Fill = function(toast)
            local me = Addon.me --[[@as AddonPaladin]]
            local key = me.aura --[[@as string]]
            toast.title = L.REMIND_OFF:format(Addon.AuraName(key))
            toast.icon = Addon.GiftIcon(Addon.auraDefs[key])
        end,
    },
    {
        key = PREFIX .. "fury",
        setting = "remindFury",
        solved = true,
        Due = function()
            return Addon:FurySpell() ~= nil and Addon:OwnDue("fury", Addon:WantsFury())
        end,
        ---@param toast LibCheersToast
        Fill = function(toast)
            local name = C_Spell.GetSpellName(Addon.RIGHTEOUS_FURY) or ""
            local _, expires = Addon:OwnStatus("fury", true)
            toast.title = expires and L.REMIND_LOW:format(name, Addon.TimeLeft(expires)) or L.REMIND_OFF:format(name)
            toast.icon = C_Spell.GetSpellTexture(Addon.RIGHTEOUS_FURY)
        end,
    },
    {
        key = PREFIX .. "bless",
        setting = "remindBless",
        solved = true,
        Due = function()
            wipe(needy)
            needed = nil
            for _, member in ipairs(Addon.members) do
                local key = Needs(member)
                if key then
                    needy[#needy + 1] = Addon.ShortName(member.name)
                    needed = needed or key
                end
            end
            return needed ~= nil
        end,
        ---@param toast LibCheersToast
        Fill = function(toast)
            toast.title = L.REMIND_BLESS
            toast.text = Addon.SomeNames(needy)
            toast.icon = Addon.GiftIcon(Addon.blessingDefs[needed])
        end,
    },
    {
        key = PREFIX .. "tanks",
        setting = "remindTanks",
        solved = true,
        forGroup = true,
        Due = function()
            for _, member in ipairs(Addon.members) do
                if Addon:TankWithoutFury(member) then return true end
            end
            return false
        end,
        ---@param toast LibCheersToast
        Fill = function(toast)
            ---@type string[]
            local lines = {}
            for _, member in ipairs(Addon.members) do
                local expires = Addon:TankWithoutFury(member)
                if expires then
                    local state = expires > 0 and Addon.TimeLeft(expires) or L.REMIND_TANK_OFF
                    lines[#lines + 1] = ("%s: %s"):format(Addon.ShortName(member.name), state)
                end
            end
            toast.title = L.REMIND_TANKS:format(C_Spell.GetSpellName(Addon.RIGHTEOUS_FURY) or "")
            toast.text = table.concat(lines, ", ")
            toast.icon = C_Spell.GetSpellTexture(Addon.RIGHTEOUS_FURY)
            toast.hint = nil
            if Addon.ChatClosed() then return end
            toast.hint = L.REMIND_TANKS_HINT
            toast.OnClick = function()
                Addon:WhisperTanks()
            end
        end,
    },
    {
        key = PREFIX .. "salvation",
        setting = "remindSalvation",
        solved = true,
        forGroup = true,
        Due = function()
            return SalvedTanks() > 0
        end,
        ---@param toast LibCheersToast
        Fill = function(toast)
            ---@type string[]
            local lines = {}
            local mine = false
            for _, member in ipairs(salved) do
                if member.name == Addon.player then
                    mine = true
                else
                    local giver = SalvationGiver(member)
                    local name = Addon.ShortName(member.name)
                    lines[#lines + 1] = giver and L.REMIND_SALVATION_FROM:format(name, Addon.ShortName(giver)) or name
                end
            end
            toast.title = mine and L.REMIND_SALVATION_YOU or L.REMIND_SALVATION
            toast.text = #lines > 0 and table.concat(lines, ", ") or nil
            toast.icon = Addon.GiftIcon(Addon.blessingDefs.salvation)
            toast.hint = nil
        end,
    },
    {
        key = PREFIX .. "doubled",
        setting = "remindDoubled",
        solved = true,
        forGroup = true,
        Due = Doubled,
        ---@param toast LibCheersToast
        Fill = function(toast)
            local key = doubledKey --[[@as string]]
            toast.title = L.REMIND_DOUBLED:format(Addon.AuraName(key))
            toast.text = L.REMIND_DOUBLED_FROM:format(table.concat(doubled, ", "))
            toast.icon = Addon.GiftIcon(Addon.auraDefs[key])
            toast.hint = nil
        end,
    },
    {
        key = PREFIX .. "ownplans",
        setting = "remindOwnPlans",
        solved = true,
        forGroup = true,
        again = 3600, -- it stays so until somebody else does something
        Due = FindOwnPlans,
        ---@param toast LibCheersToast
        Fill = function(toast)
            toast.title = L.REMIND_OWN_PLANS
            toast.text = L.REMIND_OWN_PLANS_WHO:format(table.concat(ownPlanned, ", "))
            toast.icon = C_Item.GetItemIconByID(Addon.SYMBOL_OF_KINGS)
            toast.hint = L.REMIND_OPEN
            toast.OnClick = OpenWindow
        end,
    },
}

---Adds a module's toast.
---@param reminder AddonReminder
function Addon:AddReminder(reminder)
    reminders[#reminders + 1] = reminder
end

-- What the game calls the click on the key's button.
Addon.BLESS_COMMAND = "CLICK " .. Addon.Global("Bless") .. ":LeftButton"

---The key that casts what is needed most, as the game writes it; nil without one.
---@return string?
function Addon.BlessKey()
    local bound = GetBindingKey(Addon.BLESS_COMMAND)
    return bound and GetBindingText(bound) or nil
end

---Shows a reminder's toast, with the key that casts, or where to click without one.
---@param reminder AddonReminder
local function Show(reminder)
    local key = Addon.BlessKey()
    local hint = key and L.REMIND_KEY:format(key) or L.REMIND_CLICK
    local toast = { key = reminder.key, source = Addon.NAME, hint = hint } --[[@as LibCheersToast]]
    reminder.Fill(toast)
    toasts:Show(toast)
end

---Whether you can do nothing now: in combat, dead, or on a flight.
---@return boolean
local function IsBusy()
    return InCombatLockdown() or UnitIsDeadOrGhost("player") or UnitOnTaxi("player")
end

---Whether you are out there and could cast: not busy, in a town or on a mount.
---@param town boolean? a town is fine too
---@return boolean
function Addon:Afield(town)
    return not IsBusy() and (town or not IsResting()) and not IsMounted()
end

---Shows what is needed and takes away what no longer is. What you cast is said where you could cast
---it, whether the bar shows or not; what you buy in a town or inn, and what the group needs anywhere.
function Addon:Remind()
    local now = GetTime()
    local busy = IsBusy()
    local inTown = not busy and IsResting()
    local afield = self:Afield() and self.me ~= nil
    local blesses, profile = self:Blesses(), self.db.profile
    for _, reminder in ipairs(reminders) do
        local awake = afield
        if not profile.remindOn then
            awake = false
        elseif reminder.forGroup then
            awake = not busy
        elseif reminder.inTown then
            awake = inTown
        end
        local setting, On = reminder.setting, reminder.On
        -- With a setting in the profile it is one of the blessings' own; a module's has none.
        if not awake or setting and not (blesses and profile[setting]) or On and not On() then
            toasts:Drop(reminder.key)
        elseif not reminder.Due() then
            reminder.solved = true
            toasts:Drop(reminder.key)
        elseif
            not reminder.at or now - reminder.at >= (reminder.solved and AGAIN_SOLVED or reminder.again or AGAIN)
        then
            reminder.at, reminder.solved = now, false
            Show(reminder)
        end
    end
end

---Says what somebody else changed in your part. Not in combat: the chat has it too.
---@param by string
---@param text string
function Addon:ToastChange(by, text)
    local profile = self.db.profile
    if not (profile.remindOn and profile.remindChanges) or IsBusy() then return end
    local key = PREFIX .. "change"
    toasts:Drop(key) -- a later change says more than the one that is still up
    toasts:Show({
        key = key,
        title = L.REMIND_CHANGE:format(by),
        text = text,
        hint = L.REMIND_OPEN,
        source = self.NAME,
        icon = C_Item.GetItemIconByID(self.SYMBOL_OF_KINGS),
        OnClick = OpenWindow,
    })
end

---Has everything that is needed said again: at a ready check, and when you are alive again.
function Addon:RemindAgain()
    for _, reminder in ipairs(reminders) do
        reminder.at = nil
    end
    self:QueueRefresh()
end

---A toast to see the look by, and to drag to its place.
function Addon.ShowExampleToast()
    toasts:Hide()
    toasts:Show({
        key = "example",
        title = L.REMIND_OFF:format(Addon.AuraName("devotion")),
        text = L.REMIND_EXAMPLE,
        hint = L.REMIND_EXAMPLE_HINT,
        source = Addon.NAME,
        icon = Addon.GiftIcon(Addon.auraDefs.devotion),
    })
end

function Addon:SetupRemind()
    for _, event in ipairs({ "PLAYER_ALIVE", "PLAYER_UNGHOST" }) do
        self:RegisterEvent(event, "RemindAgain")
    end
end
