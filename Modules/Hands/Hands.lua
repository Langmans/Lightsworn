local _, ns = ...

-- Helping hands: a macro per spell that helps somebody in need. It casts on whom the mouse is on, else on your friendly
-- target, else on whom you chose for that spell. The game lets nothing change in a fight, so who tanks and who heals is
-- written in before it.

---@type Addon
local Addon = ns
local L = Addon.L

---@type AddonHands
local M = Addon:NewModule("Hands")
M.title, M.description = L.HANDS, L.HANDS_DESC
M.paladinOnly = true

-- Who gets the spell when the mouse and your target are on nobody it can help.
local elseModes = { attacked = "attacked", tank = "tank", healer = "healer", self = "self", nobody = "nobody" }
local ELSE_ORDER = { elseModes.attacked, elseModes.tank, elseModes.healer, elseModes.self, elseModes.nobody }
-- The same for a spell you can't cast on yourself.
local OTHERS_ORDER = { elseModes.attacked, elseModes.tank, elseModes.healer, elseModes.nobody }

M.defaults = {
    profile = {
        layOnHands = elseModes.tank,
        protection = elseModes.healer,
        freedom = elseModes.tank,
        sacrifice = elseModes.tank,
        cleanse = elseModes.self,
    },
}

-- By the key of their setting; the best rank or spell last.
---@type AddonHand[]
local HANDS = {
    { key = "layOnHands", macro = "Lay", spells = Addon.rescueSpells.layOnHands },
    { key = "protection", macro = "BoP", spells = { 1022, 5599, 10278 } },
    { key = "freedom", macro = "BoF", spells = { 1044 } },
    { key = "sacrifice", macro = "Sac", spells = { 6940, 20729 }, others = true },
    { key = "cleanse", macro = "Dispel", spells = { 1152, 4987 } },
}

local FIRST = "/cast [@mouseover,help,nodead][help,nodead]"
local FIRST_PATTERN = "^" .. FIRST:gsub("%p", "%%%0")
local ATTACKED = { "targettarget" }
local SELF = { "player" }

---@type string[]
local units, names = {}, {} -- reused

---Whether a member is one a spell looks for. A healer is somebody else: you have a shield of your own.
---@param member AddonMember
---@param mode string
---@param others boolean? the spell can't be cast on you
---@return boolean
local function IsSought(member, mode, others)
    local isYou = member.name == Addon.player
    if mode == elseModes.healer then return not isYou and Addon.Heals(member) end
    return not (isYou and others) and Addon.Tanks(member)
end

---Whom a spell is cast on after the mouse and your target, in order.
---@param hand AddonHand
---@return string[] units reused
local function Fallback(hand)
    local mode = M.db.profile[hand.key]
    wipe(units)
    wipe(names)
    if mode == elseModes.attacked then return ATTACKED end
    if mode == elseModes.self then return SELF end
    if mode == elseModes.nobody then return units end
    for _, member in ipairs(Addon.members) do
        if member.online and IsSought(member, mode, hand.others) then
            units[#units + 1] = member.unit
            names[#names + 1] = Addon.ShortName(member.name)
        end
    end
    return units
end

---The name of the best of a hand's spells that you know.
---@param hand AddonHand
---@return string?
local function SpellName(hand)
    local spell = Addon.HighestKnown(hand.spells)
    return spell and C_Spell.GetSpellName(spell)
end

---The line that casts: as many of those who tank or heal as fit.
---@param hand AddonHand
---@param room number how many bytes there are
---@return string|false line false when you don't have the spell: another character may share the macro
local function Line(hand, room)
    local spell = SpellName(hand)
    if not spell then return false end
    local line = FIRST
    for _, unit in ipairs(Fallback(hand)) do
        local longer = ("%s[@%s,help,nodead]"):format(line, unit)
        if #longer + 1 + #spell > room then break end
        line = longer
    end
    return line .. " " .. spell
end

---@param line string
---@return boolean
local function IsOurs(line)
    return line:find(FIRST_PATTERN) ~= nil
end

for _, hand in ipairs(HANDS) do
    hand.made = Addon.NewMacro({
        name = hand.macro,
        ---@return string
        head = function()
            return "#showtooltip " .. (SpellName(hand) or "")
        end,
        Ours = IsOurs,
        ---@param room number
        ---@return string|false
        Text = function(room)
            return Line(hand, room)
        end,
    })
end

---Puts who tanks and who heals now in the macros the player has. LibMacroManage waits for the end of a fight.
function M:QueueUpdate()
    for _, hand in ipairs(HANDS) do
        hand.made:Update()
    end
end

function M:OnEnable()
    self:QueueUpdate()
    self:RegisterMessage(Addon.messages.coverageChanged, "QueueUpdate")
end

---Who that is now, in words.
---@param hand AddonHand
---@return string
local function Now(hand)
    Fallback(hand)
    local mode = M.db.profile[hand.key]
    if mode ~= elseModes.tank and mode ~= elseModes.healer then return " " end
    return #names > 0 and L.HANDS_NOW:format(table.concat(names, ", ")) or L.HANDS_NOW_NOBODY
end

---Adds a spell's choice, its macro and who gets it now.
---@param args table
---@param hand AddonHand
---@param order number
local function AddHand(args, hand, order)
    ---@return boolean
    local function Hidden()
        return SpellName(hand) == nil
    end
    local choice = Addon.ModuleChoice(M, hand.others and OTHERS_ORDER or ELSE_ORDER, "HANDS_ELSE", {
        ---@return string
        name = function()
            return SpellName(hand) or ""
        end,
        desc = L.HANDS_ELSE_DESC,
        order = order,
        hidden = Hidden,
    })
    args[hand.key] = choice
    args[hand.key .. "Macro"] = Addon.MacroOption(hand.made, choice)
    args[hand.key .. "Now"] = {
        type = "description",
        order = order + 0.2,
        hidden = Hidden,
        ---@return string
        name = function()
            return Now(hand)
        end,
    }
end

function M:GetOptions()
    local args = {
        how = { type = "description", order = 1, fontSize = "medium", name = L.HANDS_HOW .. "\n" },
    }
    for index, hand in ipairs(HANDS) do
        AddHand(args, hand, index + 1)
    end
    return { args = args }
end
