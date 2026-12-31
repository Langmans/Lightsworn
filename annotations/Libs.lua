---@meta
-- The libraries and addons that ship no types, as far as this addon uses them: LibSpecialization,
-- LibDurability, LibResInfo, LibDeflate, LibSerialize, LibClassicInspector, LibButtonGlow, LibAboutPanel, ElvUI, WoWUnit and _DebugLog.

---LibSpecialization; nil on Era, which does not load it.
---@class AddonLibSpecialization
---@field RegisterGroup fun(owner: table, callback: fun(specID: number, role: string, position: string, player: string, talents: string?))
---@field RegisterPlayerSpecChange fun(owner: table, callback: fun())
---@field MySpecialization fun(): (specID: number?, role: string?, position: string?, talents: string?)

---@class AddonLibDurability
---@field Register fun(self: AddonLibDurability, owner: table, callback: fun(percent: number, broken: number, sender: string, channel: string?))
---@field Unregister fun(self: AddonLibDurability, owner: table)
---@field RequestDurability fun(self: AddonLibDurability, channel: string?)
---@field GetDurability fun(): (percent: number, broken: number) your own

---@class AddonLibResInfo
---@field RegisterCallback fun(owner: table, event: "ResCast_Started", method: string) the method gets the event, the caster's GUID and the GUID of whom they cast on, or "UNKNOWN"
---@field UnitHasResWaiting fun(self: AddonLibResInfo, unit: string): (waiting: boolean, left: number?) somebody resurrected them, and they didn't accept yet

---LibClassicInspector, which another addon on Era may bring (TacoTip).
---@class AddonLibClassicInspector
---@field RegisterCallback fun(owner: table, event: "TALENTS_READY", callback: fun())
---@field GetSpecialization fun(self: AddonLibClassicInspector, unit: string): (tree: number?, points: number)

---@class AddonLibButtonGlow
---@field ShowOverlayGlow fun(frame: Frame)
---@field HideOverlayGlow fun(frame: Frame)

---ElvUI's Toolkit puts these on every frame, texture and font string.
---@class ElvUIFrame: Frame
---@field SetTemplate fun(self: ElvUIFrame, template: "Default"|"Transparent"|"NoBackdrop"?, glossTex: boolean?, ignoreUpdates: boolean?)
---@field customBackdropAlpha? number instead of the template's

---@class ElvUITexture: Texture
---@field SetTexCoords fun(self: ElvUITexture) ElvUI's icon crop

---@class ElvUIFontString: FontString
---@field FontTemplate fun(self: ElvUIFontString, font: string?, size: number?, style: string?)

---ElvUI's engine (E), ElvUI[1].
---@class ElvUIEngine
---@field media { bordercolor: number[], rgbvaluecolor: number[], backdropfadecolor: number[] }
---@field Media { Textures: { PlusButton: string, MinusButton: string } }
---@field GetModule fun(self: ElvUIEngine, name: string): ElvUISkins
---@field RegisterCooldown? fun(self: ElvUIEngine, cooldown: Cooldown, which: string)
---@field RegisteredCooldowns table<Cooldown, ElvUICooldown>

---@class ElvUICooldown
---@field formatters? { text: NumericRuleFormatter }

---ElvUI's Skins module (E:GetModule("Skins")).
---@class ElvUISkins
---@field HandleCloseButton fun(self: ElvUISkins, button: Button)
---@field HandleButton fun(self: ElvUISkins, button: Button)

---ElvUI's global: its engine in [1]; nil when it is not loaded.
---@type ElvUIEngine[]?
ElvUI = nil

---A group of in-game tests: each function set on it is a test.
---@class WoWUnitGroup: { [string]: fun(self: WoWUnitGroup) }

---@class WoWUnitLibrary
---@overload fun(name: string, ...: string): WoWUnitGroup
---@field AreEqual fun(expected: GameValue, actual: GameValue)
---@field IsTrue fun(value: GameValue)
---@field IsFalse fun(value: GameValue)
---@field Exists fun(value: GameValue|function)

---WoWUnit (github.com/Jaliborc/WoWUnit); nil when it is not loaded.
---@type WoWUnitLibrary?
WoWUnit = nil

---@class DebugLogApi
---@field DebugLog fun(tab: string, format: string, ...: string) adds a line to the tab, made on first use

---_DebugLog; nil when it is not loaded.
---@type DebugLogApi?
DLAPI = nil

---@class AddonLibDeflate
---@field DecodeForWoWAddonChannel fun(self: AddonLibDeflate, text: string): string?
---@field DecompressDeflate fun(self: AddonLibDeflate, text: string): string?

---@class AddonLibSerialize
---@field Deserialize fun(self: AddonLibSerialize, text: string): boolean, table|string|number|boolean|nil
