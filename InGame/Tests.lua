--@debug@
local _, ns = ...

-- Tests that run in the game, through WoWUnit (an addon of its own: install it to run them). They
-- check what only the real client can say and the busted specs' test client assumes: that the calls
-- exist, what they return, and that the spell IDs in Core\Data.lua are this client's.
-- tests/ingame_spec.lua runs the same tests on the test client.

local Unit = WoWUnit
if not Unit then return end

---@type Addon
local Addon = ns
local AreEqual, IsTrue, Exists = Unit.AreEqual, Unit.IsTrue, Unit.Exists
local Tests = Unit(Addon.NAME, "PLAYER_LOGIN")

function Tests:CallsExist()
    Exists(C_UnitAuras.GetAuraDataByIndex)
    Exists(C_Spell.IsSpellInRange)
    Exists(C_SpellBook.IsSpellKnown)
    Exists(UnitGroupRolesAssigned)
    Exists(GetPartyAssignment)
    Exists(C_ChatInfo.RegisterAddonMessagePrefix)
    Exists(MenuUtil.CreateContextMenu)
    Exists(UnitHasIncomingResurrection)
    Exists(UnitSpellTargetName) -- for LibResInfo
    Exists(CLASS_ICON_TCOORDS)
    Exists(PETS)
end

function Tests:APopupHasAnEditBox()
    Exists(StaticPopup1.GetEditBox or StaticPopup1.editBox)
end

function Tests:EverySpellIsKnownToTheClient()
    for _, defs in ipairs({ Addon.blessingDefs, Addon.auraDefs }) do
        for _, def in pairs(defs) do
            for _, id in ipairs(def.ranks) do
                Exists(C_Spell.GetSpellName(id))
            end
            Exists(C_Spell.GetSpellTexture(def.ranks[1]))
        end
    end
end

function Tests:YourOwnBuffsCanBeAskedFor()
    Exists(C_Spell.GetSpellName(Addon.RIGHTEOUS_FURY))
    -- The game may refuse it while it hides buffs, as in combat; Core\Buffs.lua then keeps the last ones.
    local told = pcall(C_UnitAuras.GetAuraDataByIndex, "player", 1, "HELPFUL|PLAYER")
    IsTrue(told or C_Secrets and C_Secrets.ShouldAurasBeSecret())
end

function Tests:TheRanksOfABlessingShareItsName()
    local might = Addon.blessingDefs.might.ranks
    AreEqual(C_Spell.GetSpellName(might[1]), C_Spell.GetSpellName(might[#might]))
end

function Tests:YouAreInTheGroup()
    Exists(Addon.memberByName[Addon.player])
end

function Tests:YourOwnNameIsWhole()
    local first, second = UnitName("player")
    local whole = not Addon.isEra and second and second ~= "" and first .. " " .. second or first
    AreEqual(whole, Addon.player)
end

function Tests:ASecureButtonTakesACast()
    local button = CreateFrame("Button", nil, UIParent, "SecureActionButtonTemplate")
    button:SetAttribute("spell1", "test")
    AreEqual("test", button:GetAttribute("spell1"))
    button:Hide()
end

function Tests:TheSelfMessageReadsBack()
    local text = Addon.Wire.Self({ might = { rank = 7, talent = 5 } }, { WARRIOR = "might" })
    local message = Addon.Wire.Decode(text) --[[@as AddonMessage]]
    AreEqual(5, message.known.might.talent)
    IsTrue(message.assign.WARRIOR == "might")
end

local Tracker = Addon:GetModule("CombatTracker", true) --[[@as AddonCombatTracker?]]
if not Tracker then return end

function Tests:TheGameCanDrawBuffsForTheTracker()
    local container = CreateFrame("AuraContainer", nil, UIParent, "CustomAuraContainerTemplate") --[[@as AddonAuraContainer]]
    Exists(container.SetUnit)
    Exists(container.SetEditModePreviewEnabled)
    Exists(container.UpdateAllAuras)
    container:SetUnit("player")
    local made = false
    container:AddAuraSlot("test", "HELPFUL", {
        candidateFilters = { includeSpellIDs = { [20154] = true } },
        ---@param button AddonAuraButton
        initializeFrame = function(button)
            made = true
            Exists(button.SetIcon)
            Exists(button.SetDurationText)
            Exists(button.SetDurationBar)
            Exists(button.SetApplicationBar)
            Exists(button.AddDispelTypeTexture)
        end,
    })
    IsTrue(made)
    Exists(Enum.CustomAuraButtonDispelTypeTextureStyle.PreserveAsset)
    Exists(Enum.StatusBarRenderMode.Radial)
    Exists(Enum.StatusBarTimerDirection.RemainingTime)
    container:Hide()
end

function Tests:TheTrackersSpellsHaveNames()
    for _, id in pairs(Tracker.NAMED_AFTER) do
        Exists(C_Spell.GetSpellName(id))
    end
end

local Cooldowns = Addon:GetModule("Cooldowns", true) --[[@as AddonCooldowns?]]
if not Cooldowns then return end

function Tests:TheCooldownsSpellsHaveNames()
    for _, spell in ipairs(Cooldowns.SPELLS) do
        for _, id in ipairs(spell.ranks) do
            Exists(C_Spell.GetSpellName(id))
        end
    end
end

function Tests:ACurveGoesFromPointToPoint()
    local duration = C_DurationUtil.CreateDuration()
    duration:SetTimeFromStart(GetTime(), 5)
    local curve = Addon.NewCurve(Enum.LuaCurveType.Linear, { { 0, 0 }, { 10, 1 } })
    local half = duration:EvaluateRemainingDuration(curve) --[[@as number]]
    IsTrue(half > 0.4 and half <= 0.5)
end
--@end-debug@
