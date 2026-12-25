---@meta
-- The libraries and addons that ship no types, as far as this addon uses them: LibSpecialization,
-- LibDurability, LibClassicInspector, LibButtonGlow, LibAboutPanel, ElvUI, WoWUnit and _DebugLog.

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

---LibClassicInspector, which another addon on Era may bring (TacoTip).
---@class AddonLibClassicInspector
---@field RegisterCallback fun(owner: table, event: "TALENTS_READY", callback: fun())
---@field GetSpecialization fun(self: AddonLibClassicInspector, unit: string): (tree: number?, points: number)

---@class AddonLibAnimateKeyframe
---@field progress number from 0 to 1
---@field translateX? number a share of the distance
---@field translateY? number
---@field scale? number
---@field alpha? number
---@field easing? string|number[] a name, or the two points of a bezier curve

---@class AddonLibAnimateAnimation
---@field defaultDistance? number
---@field keyframes AddonLibAnimateKeyframe[]

---LibAnimate, as far as its animations are read.
---@class AddonLibAnimate
---@field GetEntranceAnimations fun(self: AddonLibAnimate): string[]
---@field GetAttentionAnimations fun(self: AddonLibAnimate): string[]
---@field GetAnimationInfo fun(self: AddonLibAnimate, name: string): AddonLibAnimateAnimation?

---LibSharedMedia-3.0, which other addons bring: the textures and sounds they share.
---@class AddonLibSharedMedia
---@field Fetch fun(self: AddonLibSharedMedia, kind: "statusbar"|"sound", name: string, noDefault: boolean): string? its path
---@field HashTable fun(self: AddonLibSharedMedia, kind: "statusbar"|"sound"): table<string, string> name -> path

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
---@field GetModule fun(self: ElvUIEngine, name: string): ElvUISkins|ElvUIUnitFrames
---@field RegisterCooldown? fun(self: ElvUIEngine, cooldown: Cooldown, which: string)
---@field RegisteredCooldowns table<Cooldown, ElvUICooldown>
---How many filter groups an aura bar has; nil on a client whose ElvUI filters another way (Era).
---@field filterMax? number
---@field data { GetCurrentProfile: fun(self: table): string }
---@field public private { unitframe: { enable: boolean } }
---@field db { unitframe: { units: table<string, { aurabar: { friendlyFilter: { filterLists: table<string, ElvUIFilterGroup> } } }> } }
---@field global { unitframe: { aurafilters: table<string, ElvUIFilter> } }

---@class ElvUICooldown
---@field formatters? { text: NumericRuleFormatter }

---@class ElvUIFilterGroup
---@field enable boolean
---@field useBlocklist boolean
---@field blockList string an aura filter's name

---@class ElvUIFilterSpell
---@field enable boolean
---@field priority number

---@class ElvUIFilter
---@field type "Blacklist"|"Whitelist"
---@field spells table<number|string, ElvUIFilterSpell>

---ElvUI's UnitFrames module (E:GetModule("UnitFrames")).
---@class ElvUIUnitFrames
---@field CreateAndUpdateUF fun(self: ElvUIUnitFrames, unit: string)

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
