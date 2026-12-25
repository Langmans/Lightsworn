local _, ns = ...

-- Casting what is needed most with a key you already use, the scroll wheel or the jump key (Borrow.lua), and a
-- hint that says what the next press casts (Hint.lua), also that of the key you bound yourself. This file is
-- the module: its settings and options.

---@type Addon
local Addon = ns
local L = Addon.L

-- What casts what is needed most besides the key: nothing, the scroll wheel, or the jump key.
Addon.BORROW_MODE_ORDER = { "never", "wheel", "jump" }
Addon.borrowModes = Addon.SelfKeyed(Addon.BORROW_MODE_ORDER)

---@type AddonCastKey
local M = Addon:NewModule("CastKey")
M.title, M.description = L.CAST_KEY, L.CAST_KEY_DESC
M.paladinOnly = true
M.needsBlessings = true
M.defaults = {
    profile = {
        borrow = Addon.borrowModes.never,
        borrowInTown = false,
        borrowSocial = false,
        barHint = false,
        hintClass = true,
        hintOwnClass = false,
        hintColor = { r = 1, g = 0.82, b = 0 },
        hintPlace = {},
    },
}
M.moved = {
    "borrow",
    "borrowInTown",
    "borrowSocial",
    "barHint",
    "hintClass",
    "hintOwnClass",
    "hintColor",
    "hintPlace",
}
M.answers = {}

-- The button that borrows is made before any fight: in one the game lets nobody set it up.
function M:OnInitialize()
    if Addon.IsPaladin() then self.SetupBorrow() end
end

function M:OnEnable()
    if not Addon.hint then self.SetupHint() end
    self.PlaceHint()
    self:StartAnswering()
    self:RegisterEvent("PLAYER_MOUNT_DISPLAY_CHANGED", function()
        Addon:QueueRefresh()
    end)
end

function M:OnDisable()
    Addon.GiveKeysBack()
    Addon.HideHint()
    self:StopAnswering()
end

---Whether only the key casts what is needed most.
---@return boolean
local function BorrowsNothing()
    return M.db.profile.borrow == Addon.borrowModes.never
end

---Whether the hint is off, and its colour does not matter.
---@return boolean
local function HintOff()
    return not M.db.profile.barHint
end

function M:GetOptions()
    ---@param option table
    ---@return table
    local function Setting(option)
        return Addon.ModuleSetting(self, option)
    end
    return {
        args = {
            borrow = Addon.ModuleChoice(self, Addon.BORROW_MODE_ORDER, "BORROW_MODE", {
                name = L.BORROW_MODE,
                desc = L.BORROW_MODE_DESC,
                order = 1,
                width = "double",
            }),
            borrowInTown = Setting({
                type = "toggle",
                name = L.BORROW_IN_TOWN,
                desc = L.BORROW_IN_TOWN_DESC,
                order = 2,
                width = "double",
                disabled = BorrowsNothing,
            }),
            borrowSocial = Setting({
                type = "toggle",
                name = L.BORROW_SOCIAL,
                desc = L.BORROW_SOCIAL_DESC,
                order = 3,
                width = "double",
                ---@return boolean
                disabled = function()
                    return BorrowsNothing() or not Addon:OffersStrangers()
                end,
            }),
            barHint = Setting({ type = "toggle", name = L.HINT, desc = L.HINT_DESC, order = 4 }),
            hintPlace = {
                type = "execute",
                name = L.HINT_MOVE,
                desc = L.HINT_MOVE_DESC,
                order = 5,
                func = self.ShowHintToMove,
            },
            hintClass = Setting({
                type = "toggle",
                name = L.HINT_CLASS,
                desc = L.HINT_CLASS_DESC,
                order = 6,
                disabled = HintOff,
            }),
            hintOwnClass = Setting({
                type = "toggle",
                name = L.HINT_OWN_CLASS,
                desc = L.HINT_OWN_CLASS_DESC,
                order = 7,
                ---@return boolean
                disabled = function()
                    return HintOff() or not M.db.profile.hintClass
                end,
            }),
            hintColor = {
                type = "color",
                name = L.HINT_COLOR,
                desc = L.HINT_COLOR_DESC,
                order = 8,
                disabled = HintOff,
                ---@return number, number, number
                get = function()
                    local color = M.db.profile.hintColor --[[@as AddonColor]]
                    return color.r, color.g, color.b
                end,
                ---@param _ table
                ---@param r number
                ---@param g number
                ---@param b number
                set = function(_, r, g, b)
                    M.db.profile.hintColor = { r = r, g = g, b = b }
                    Addon:QueueRefresh()
                end,
            },
        },
    }
end
