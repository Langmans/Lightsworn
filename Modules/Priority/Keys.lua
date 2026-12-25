local _, ns = ...

-- Which key casts a spell: from the buttons of LibActionButton (ElvUI, Bartender), else the game's own bars. A macro
-- counts for every spell in its text, with the modifier it asks for.

---@type Addon
local Addon = ns
local M = Addon:GetModule("Priority") --[[@as AddonPriority]]

local LIBRARIES = { "LibActionButton-1.0-ElvUI", "LibActionButton-1.0" }
local PER_PAGE, SLOTS = 12, 180
-- The bindings of the game's bars, by page. The main bar has the page that is on.
local MAIN = "ACTIONBUTTON"
local BINDINGS = {
    [3] = "MULTIACTIONBAR3BUTTON",
    [4] = "MULTIACTIONBAR4BUTTON",
    [5] = "MULTIACTIONBAR2BUTTON",
    [6] = "MULTIACTIONBAR1BUTTON",
    [13] = "MULTIACTIONBAR5BUTTON",
    [14] = "MULTIACTIONBAR6BUTTON",
    [15] = "MULTIACTIONBAR7BUTTON",
}
local MODIFIERS = { "shift", "ctrl", "alt" }
local KEYS_DELAY = 0.5 -- seconds to gather changes, as a macro's icon can change with every target

---@type table<number, string>
local slots = {} -- action slot -> its key
---@type table<string, string>
local keys = {} -- spell's name in lower case -> its key
---@type table<string, table<string, string>>
local texts = {} -- a macro's text -> the spells in it, each with the modifier's short name or ""
local queued = false

---@param spell GameValue a spell ID
---@return string?
local function NameOf(spell)
    if not Addon.Readable(spell) or type(spell) ~= "number" or spell <= 0 then return nil end
    local name = C_Spell.GetSpellName(spell)
    return name and name:lower()
end

---@param spell number?
---@return string? key short, as "S4"
function M:KeyOf(spell)
    local name = NameOf(spell)
    return name and keys[name]
end

---The modifier a macro's conditions ask for; none when it also goes without.
---@param conditions string "[mod:shift][harm]"
---@return string prefix
local function Modifier(conditions)
    local prefix = ""
    for block in conditions:gmatch("%[(.-)%]") do
        local asked = block:lower():match("%f[%a]mod%a*:(%a+)")
        if not asked then return "" end
        for _, modifier in ipairs(MODIFIERS) do
            if asked:find(modifier, 1, true) then prefix = Addon.ShortKey(modifier:upper() .. "-") end
        end
    end
    return prefix
end

---The spells in a macro's text. Whatever else is in there is no spell's name.
---@param text string
---@return table<string, string>
local function SpellsIn(text)
    if texts[text] then return texts[text] end
    ---@type table<string, string>
    local found = {}
    for line in text:gmatch("[^\r\n]+") do
        for choice in (line:match("^/%S+%s+(.+)") or ""):gmatch("[^;]+") do
            local conditions, rest = choice:match("^%s*(%[.*%])(.*)")
            local prefix = Modifier(conditions or "")
            for part in (rest or choice):gsub("reset=%S+", ""):gmatch("[^,]+") do
                local name = part:gsub("%b()", ""):gsub("^%s*!?", ""):gsub("%s+$", ""):lower()
                found[name] = found[name] or prefix
            end
        end
    end
    texts[text] = found
    return found
end

---Fills slots with the keys of LibActionButton's buttons.
---@return boolean found whether there are any
local function ReadButtons()
    local found = false
    for _, name in ipairs(LIBRARIES) do
        local library = LibStub(name, true) --[[@as AddonLibActionButton?]]
        for button in pairs(library and library:GetAllButtons() or {}) do
            local kind, slot = button:GetAction()
            if kind == "action" and button:IsVisible() then
                found = true
                slots[
                    slot --[[@as number]]
                ] = button:GetHotkey() or slots[slot]
            end
        end
    end
    return found
end

---Fills slots with the keys of the game's own bars.
local function ReadBars()
    local current = GetActionBarPage()
    for slot = 1, SLOTS do
        local page = math.ceil(slot / PER_PAGE)
        local binding = page == current and MAIN or BINDINGS[page]
        slots[slot] = binding and GetBindingKey(binding .. (slot - 1) % PER_PAGE + 1)
    end
end

---@param slot number
---@param key string
---@param kind string "spell" or "macro": what to look at
local function ReadSlot(slot, key, kind)
    local holds, id, subtype = GetActionInfo(slot)
    if holds ~= kind then return end
    -- A macro's slot tells the spell it casts now, or something else by which only the game knows it.
    local direct = kind == "spell" or subtype == "spell"
    local name = NameOf(direct and id or GetMacroSpell(id --[[@as number]]))
    if kind == "macro" then
        local macro = GetActionText(slot)
        local text = macro and GetMacroBody(macro)
        local spells = text and SpellsIn(text)
        -- Without the spell it casts now it is the text of another macro with the same name.
        if spells and (not name or spells[name]) then
            for spell, prefix in pairs(spells) do
                keys[spell] = keys[spell] or prefix .. key
            end
            return
        end
    end
    if name then keys[name] = keys[name] or key end
end

---Reads your bars and puts the keys on the icons.
function M:UpdateKeys()
    wipe(slots)
    wipe(keys)
    if self.db.profile.keys then
        if not ReadButtons() then ReadBars() end
        for _, kind in ipairs({ "spell", "macro" }) do
            for slot = 1, SLOTS do
                if slots[slot] then ReadSlot(slot, Addon.ShortKey(slots[slot]), kind) end
            end
        end
    end
    self:ShowKeys()
end

---Puts the keys on the list's icons; a provider's get theirs as they are drawn.
function M:ShowKeys()
    for _, shown in ipairs(self.shown) do
        shown.key:SetText(self:KeyOf(shown.id) or "")
    end
end

---Reads your bars a little later, once for all changes until then.
function M:QueueKeys()
    if queued then return end
    queued = true
    C_Timer.After(KEYS_DELAY, function()
        queued = false
        if self:IsEnabled() then self:UpdateKeys() end
    end)
end

---A macro's text is no longer what it was.
function M:OnMacros()
    wipe(texts)
    self:QueueKeys()
end
