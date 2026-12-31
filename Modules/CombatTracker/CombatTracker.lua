local _, ns = ...

-- The buffs a paladin fights by, as arcs around the character that run out with the time: the seal, what
-- the talents give, and the Judgement on the target. On WoW: Forever, which hides buffs from addons in
-- combat, so the game itself draws them (Slots.lua). Buffs.lua lists them, Layout.lua says which goes
-- where, AuraBars.lua keeps them off ElvUI's aura bars.

---@type Addon
local Addon = ns
local L = Addon.L

---@type AddonCombatTracker
local M = Addon:NewModule("CombatTracker")
M.title = L.TRACKER
M.description = L.TRACKER_DESC
M.paladinOnly = true

-- When it shows: always, in combat or with an enemy targeted, or only in combat.

-- How an arc runs out: from its top straight down, or along the circle.
M.STYLE_ORDER = { "straight", "round" }
M.styles = Addon.SelfKeyed(M.STYLE_ORDER)

-- What an arc is filled with: a texture in the mood of the buff's icon, or a solid colour.
M.FILL_ORDER = { "texture", "media", "solid" }
M.fills = Addon.SelfKeyed(M.FILL_ORDER)

-- What a texture does: nothing, flow on, or that with a light of its own over it.
M.MOTION_ORDER = { "still", "flow", "alive" }
M.motions = Addon.SelfKeyed(M.MOTION_ORDER)

-- The shape of it all: thin crescents with small icons, bold crescents, bold bands with square
-- ends, or upright bars.
M.LOOK_ORDER = { "calm", "crescent", "band", "bar" }
M.looks = Addon.SelfKeyed(M.LOOK_ORDER)

-- What is below the character: as the look has it, a ring, or a lying bar.
M.BELOW_ORDER = { "look", "ring", "bar" }
M.belows = Addon.SelfKeyed(M.BELOW_ORDER)

-- The shape of the icons: as the look has it, always round, or always square.
M.ICON_ORDER = { "look", "round", "square" }
M.icons = Addon.SelfKeyed(M.ICON_ORDER)

-- What stacks: pieces along the border, or lying over the fill; or the fill in pieces, and the time along the border.
M.STACK_ORDER = { "rim", "over", "fill" }
M.stacks = Addon.SelfKeyed(M.STACK_ORDER)

M.NO_ANIMATION = "none"
M.NO_SOUND = "none"
M.EACH_SEAL = "each" -- in place of a sound: every seal has its own, in sealSounds
M.VARIED = "varied" -- in place of a sound of one seal: any of its tries, another one each time
M.GAME_SOUND = "game" -- in place of a sound: what the game plays itself

-- The dark background: fading away inwards, or even.
M.BACK_ORDER = { "faded", "even" }
M.backs = Addon.SelfKeyed(M.BACK_ORDER)

-- Where a buff can be: an arc left or right of the character, or below it. Or where its own first
-- choice is, or nowhere.
M.PLACE_ORDER = { "leftOuter", "leftInner", "rightOuter", "rightInner", "center" }
M.places = Addon.SelfKeyed(M.PLACE_ORDER)
M.AUTO, M.NEVER = "auto", "never"
-- What there is to draw, until the first update reads it.
M.layout = {}

M.defaults = {
    profile = {
        show = Addon.showModes.target,
        style = M.styles.straight,
        fill = M.fills.texture,
        media = "Blizzard", -- the name of a bar texture in LibSharedMedia
        motion = M.motions.flow,
        react = true, -- one that is alive reacts to the fight (React.lua)
        reactGroup = true, -- in a group too
        burst = true, -- the Echo bursts when its copies go off (Release.lua)
        speed = 1, -- of the textures and their lights
        look = M.looks.calm,
        below = M.belows.look,
        back = M.backs.faded,
        stacks = M.stacks.rim,
        appear = "zoomIn", -- how a buff comes in: an animation of LibAnimate, or NO_ANIMATION
        appearTime = 0.4, -- how many seconds that takes
        flash = true, -- a light over the piece of a new stack
        smooth = true, -- a buff that is renewed glides back to full
        drain = true, -- the piece of a lost stack runs empty
        time = true,
        icons = M.icons.look,
        shadow = true, -- behind the icons
        empty = false,
        swing = false,
        scale = 1,
        -- In pixels before the scale, more or less than by itself.
        arcGap = 0, -- between two arcs or bars beside each other
        middleGap = 0, -- on both sides of the middle
        belowGap = 0, -- between the rings or lying bars below the character
        opacity = 1,
        opacities = {}, -- buff -> its own opacity
        x = 0,
        y = 0,
        band = 0.6,
        sealCast = M.GAME_SOUND, -- until the player says otherwise (AskSound.lua): EACH_SEAL, or a name as below
        castAsked = false, -- whether that was asked
        sealWeapon = true, -- the weapon in your hand sounds with a cast
        sealSoon = M.EACH_SEAL, -- or a name in LibSharedMedia (Sounds.lua), as those below
        soonSeconds = 5, -- how long before the seal runs out that one sounds
        sealGone = M.EACH_SEAL,
        sealSounds = {}, -- seal -> its own sealCast, sealSoon and sealGone, filled by Sounds.lua
        soundGain = M.NO_SOUND,
        soundStack = M.NO_SOUND,
        soundLost = M.NO_SOUND,
        soundBurst = M.NO_SOUND, -- when the copies of the Echo go off
        own = { ["*"] = {} }, -- buff -> its own look, fill, media, motion, stacks, entrance and sounds, in place of those for all
        colors = {}, -- by colour key, filled by Buffs.lua
    },
    char = { places = {} }, -- buff -> place, filled by Buffs.lua
    -- ElvUI profile -> what its aura bars had before (AuraBars.lua).
    global = { auraBars = {} },
}

local AREA = { width = 320, top = 135, bottom = -200 } -- around the arcs and what is below the character
local UPDATE_DELAY = 0.2 -- seconds to gather a burst of changes into one update
-- What can change the talents or the spells.
local LEARNED = { "SPELLS_CHANGED", "TRAIT_CONFIG_UPDATED" }

---Shows the tracker when the settings say, by its alpha: that is allowed in combat too.
function M:UpdateShown()
    self.frame:SetAlpha((self.previewing or Addon.ShowsNow(self.db.profile.show, self.fighting)) and 1 or 0)
end

---A setting for one buff: its own, or the one for all.
---@param buff AddonTrackerBuff
---@param setting string look, fill, media, motion, stacks, appear or one of SOUND_ORDER
---@return string
function M:Of(buff, setting)
    local profile = self.db.profile
    return profile.own[buff.key][setting] or profile[setting]
end

---How opaque a buff's bar is: its own, or as all of them.
---@param key string the buff's
---@return number
function M:Opacity(key)
    local profile = self.db.profile
    return profile.opacities[key] or profile.opacity
end

---Puts the tracker where the settings say.
local function Place()
    local profile = M.db.profile
    local scale = profile.scale
    M.frame:SetScale(scale)
    M.frame:ClearAllPoints()
    M.frame:SetPoint("CENTER", UIParent, "CENTER", profile.x / scale, profile.y / scale)
    M.area:SetSize(AREA.width + 2 * math.max(0, profile.middleGap), AREA.top - AREA.bottom)
end

---Brings everything in line with the talents and the settings. In combat nothing can be made: the end of
---the fight asks again.
function M:UpdateTracker()
    if InCombatLockdown() or not self:IsEnabled() then return end
    Place()
    self:ReadLayout()
    self:Draw()
    self.auraBars:Update()
    self:UpdateSounds()
    self:UpdateShown()
end

---An update a little later, once for all changes until then.
function M:QueueUpdate()
    Addon.Soon(self --[[@as Addon]], "UpdateTracker", UPDATE_DELAY)
end

---Shows an example of everything in place of the real thing, or no longer.
---@param on boolean
function M:SetPreview(on)
    self.previewing = on
    self:UpdateTracker()
end

---Where the tour points; nowhere while nothing has a place.
---@return Frame?
function M:PreviewArea()
    return #self.layout > 0 and self.area or nil
end

function M:OnEnable()
    if not self.frame then
        self.frame = CreateFrame("Frame", nil, UIParent)
        self.frame:SetSize(1, 1)
        self.frame:SetFrameStrata("LOW")
        self.area = CreateFrame("Frame", nil, self.frame)
        self.area:SetPoint("TOP", self.frame, "CENTER", 0, AREA.top)
    end
    self.frame:Show()
    self.fighting, self.previewing = InCombatLockdown(), false
    self:UpdateShown()
    for _, event in ipairs(LEARNED) do
        self:RegisterEvent(event, "QueueUpdate")
    end
    self:RegisterEvent("PLAYER_TARGET_CHANGED")
    self:RegisterEvent("PLAYER_REGEN_DISABLED")
    self:RegisterEvent("PLAYER_REGEN_ENABLED")
    self:RegisterEvent("UNIT_SPELLCAST_SENT", "OnSpellSent")
    self:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED", "OnSpellCast")
    self:RegisterMessage(Addon.messages.sealLost, "OnSealLost")
    self:UnmuteGame()
    self:RegisterEvent("PLAYER_SWING")
    self:QueueUpdate()
end

function M:OnDisable()
    self.previewing = false
    self:Clear()
    self:ClearSounds()
    self:UnmuteGame()
    self.askAbout = nil
    self.auraBars:Rest()
    self.frame:Hide()
end

function M:PLAYER_TARGET_CHANGED()
    self:FollowTarget()
    self:UpdateShown()
end

---Comes just before the lockdown.
function M:PLAYER_REGEN_DISABLED()
    self.fighting = true
    if self.previewing then self:SetPreview(false) end
    self:UpdateShown()
end

function M:PLAYER_REGEN_ENABLED()
    self.fighting = false
    self:UpdateShown()
    self:QueueUpdate()
    self:AskSound()
end
