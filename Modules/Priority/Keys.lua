local _, ns = ...

-- Which key casts a spell, and which buttons do: from the buttons of LibActionButton (ElvUI, Bartender), else the
-- game's own bars. A macro counts for every spell in its text, with the modifier it asks for. The icons of the game's
-- Cooldown Manager count as buttons too, without a key.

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
-- The buttons of those bars, by page.
local MAIN_BUTTONS = "ActionButton"
local BUTTONS = {
    [3] = "MultiBarRightButton",
    [4] = "MultiBarLeftButton",
    [5] = "MultiBarBottomRightButton",
    [6] = "MultiBarBottomLeftButton",
    [13] = "MultiBar5Button",
    [14] = "MultiBar6Button",
    [15] = "MultiBar7Button",
}
local MODIFIERS = { "shift", "ctrl", "alt" }
local KINDS = { "spell", "macro" } -- a spell's own button goes before a macro
-- Those with an icon per spell; the others show buffs.
---@type string[]
local MANAGERS = { "EssentialCooldownViewer", "UtilityCooldownViewer" }
local KEYS_DELAY = 0.5 -- seconds to gather changes, as a macro's icon can change with every target

---@type table<number, string>
local slots = {} -- action slot -> its key
---@type table<number, AddonLibActionButtonButton>
local slotButtons = {} -- action slot -> the button that shows it
---@type table<string, string>
local keys = {} -- spell's name in lower case -> its key
---@type table<string, AddonLibActionButtonButton[]>
local buttons = {} -- the same -> the buttons that cast it
---@type table<string, table<string, string>>
local texts = {} -- a macro's text -> the spells in it, each with the modifier's short name or ""
---@type table<AddonLibActionButtonButton, boolean>
local icons = {} -- which of those buttons are the Cooldown Manager's
local queued, iconsQueued = false, false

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
    local name = self.db.profile.keys and NameOf(spell)
    return name and keys[name] or nil
end

---The buttons on your bars that cast a spell; the same table for the spell every time.
---@param spell GameValue a spell ID
---@return AddonLibActionButtonButton[]?
function M:ButtonsOf(spell)
    local name = NameOf(spell)
    return name and buttons[name]
end

---Keeps that a button casts a spell.
---@param name string
---@param button AddonLibActionButtonButton
local function KeepButton(name, button)
    buttons[name] = buttons[name] or {}
    table.insert(buttons[name], button)
end

---Keeps that a slot casts a spell, with the key and the button it has.
---@param name string
---@param slot number
---@param prefix string the modifier a macro asks for it
local function Keep(name, slot, prefix)
    local key, button = slots[slot], slotButtons[slot]
    if key and not keys[name] then keys[name] = prefix .. Addon.ShortKey(key) end
    if button and M.db.profile.glowBars then KeepButton(name, button) end
end

---Reads which spell each icon of the Cooldown Manager is of now.
local function ReadIcons()
    for _, list in pairs(buttons) do
        for index = #list, 1, -1 do
            if icons[list[index]] then table.remove(list, index) end
        end
    end
    wipe(icons)
    if not M.db.profile.glowCooldowns then return end
    for _, global in ipairs(MANAGERS) do
        local manager = _G[global] --[[@as AddonCooldownManager?]]
        if manager then
            for icon in manager.itemFramePool:EnumerateActive() do
                local name = NameOf(icon:GetBaseSpellID())
                if name then
                    KeepButton(name, icon)
                    icons[icon] = true
                end
            end
        end
    end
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

---Reads the keys of LibActionButton's buttons.
---@return boolean found whether there are any
local function ReadButtons()
    local found = false
    for _, name in ipairs(LIBRARIES) do
        local library = LibStub(name, true) --[[@as AddonLibActionButton?]]
        for button in pairs(library and library:GetAllButtons() or {}) do
            local kind, slot = button:GetAction()
            if kind == "action" and button:IsVisible() then
                found = true
                local number = slot --[[@as number]]
                slots[number] = button:GetHotkey() or slots[number]
                slotButtons[number] = button
            end
        end
    end
    return found
end

---Reads the keys of the game's own bars.
local function ReadBars()
    local current = GetActionBarPage()
    for slot = 1, SLOTS do
        local page = math.ceil(slot / PER_PAGE)
        local place = (slot - 1) % PER_PAGE + 1
        local binding = page == current and MAIN or BINDINGS[page]
        local button = page == current and MAIN_BUTTONS or BUTTONS[page]
        slots[slot] = binding and GetBindingKey(binding .. place)
        slotButtons[slot] = button and _G[button .. place] --[[@as AddonLibActionButtonButton?]]
    end
end

---@param slot number
---@param kind string "spell" or "macro": what to look at
local function ReadSlot(slot, kind)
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
                Keep(spell, slot, prefix)
            end
            return
        end
    end
    if name then Keep(name, slot, "") end
end

---Reads your bars, puts the keys on the icons and the glows on the buttons.
function M:UpdateKeys()
    wipe(slots)
    wipe(slotButtons)
    wipe(keys)
    for _, list in pairs(buttons) do
        wipe(list)
    end
    if not ReadButtons() then ReadBars() end
    for _, kind in ipairs(KINDS) do
        for slot = 1, SLOTS do
            if slots[slot] or slotButtons[slot] then ReadSlot(slot, kind) end
        end
    end
    ReadIcons()
    self:ShowKeys()
    self:LayGlows()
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

---Follows the Cooldown Manager's icons, once: the game hands them out again whenever it lays them out.
function M:WatchIcons()
    for _, global in ipairs(MANAGERS) do
        if _G[global] then
            hooksecurefunc(_G[global], "RefreshData", function()
                if iconsQueued then return end
                iconsQueued = true
                -- Not within the game's own code.
                C_Timer.After(0, function()
                    iconsQueued = false
                    if not self:IsEnabled() then return end
                    ReadIcons()
                    self:LayGlows()
                end)
            end)
        end
    end
end

---A macro's text is no longer what it was.
function M:OnMacros()
    wipe(texts)
    self:QueueKeys()
end
