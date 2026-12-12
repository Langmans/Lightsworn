---@meta
-- The libraries and addons that ship no types, as far as this addon uses them: LibEditMode,
-- LibSpecialization, LibButtonGlow, LibAboutPanel, ElvUI, WoWUnit and _DebugLog.

---@class LibEditModeSetting
---@field kind number a LibEditMode.SettingType value
---@field name string
---@field default number
---@field get fun(layoutName: string): number
---@field set fun(layoutName: string, value: number)
---@field minValue? number
---@field maxValue? number
---@field valueStep? number

---@class LibEditMode
---@field SettingType { Slider: number }
local LibEditMode = {}

---Hands a frame to Edit Mode. `callback` runs after the player moved it, with the layout's name
---and the new point and offsets from UIParent.
---@param frame Frame
---@param callback fun(frame: Frame, layoutName: string, point: string, x: number, y: number)
---@param default { point: string, x: number, y: number }
---@param name string? the name Edit Mode shows
function LibEditMode:AddFrame(frame, callback, default, name) end

---The settings in the frame's Edit Mode dialog.
---@param frame Frame
---@param settings LibEditModeSetting[]
function LibEditMode:AddFrameSettings(frame, settings) end

---"layout": a layout was loaded (its name); "enter"/"exit": Edit Mode opened or closed.
---@param event "layout"|"enter"|"exit"
---@param callback fun(layoutName: string?)
function LibEditMode:RegisterCallback(event, callback) end

---LibSpecialization; nil on Era, which does not load it.
---@class AddonLibSpecialization
---@field RegisterGroup fun(owner: table, callback: fun(specID: number, role: string, position: string, player: string, talents: string?))

---@class AddonLibButtonGlow
---@field ShowOverlayGlow fun(frame: Frame)
---@field HideOverlayGlow fun(frame: Frame)

---ElvUI's Toolkit puts these on every frame, texture and font string.
---@class ElvUIFrame: Frame
---@field SetTemplate fun(self: ElvUIFrame, template: "Default"|"Transparent"?)

---@class ElvUITexture: Texture
---@field SetTexCoords fun(self: ElvUITexture) ElvUI's icon crop

---@class ElvUIFontString: FontString
---@field FontTemplate fun(self: ElvUIFontString, font: string?, size: number?, style: string?)

---ElvUI's engine (E), ElvUI[1].
---@class ElvUIEngine
---@field media { bordercolor: number[] }
---@field GetModule fun(self: ElvUIEngine, name: string): ElvUISkins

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
