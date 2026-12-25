local _, ns = ...

-- The tutorial: a tour that points at what to click in the window and on the bar, and goes on once you
-- did it. LibShowMe draws it. The first time the window opens it asks whether you want it.

---@type Addon
local Addon = ns
local L = Addon.L

-- The steps. What is done is told with Addon.tour:Did, where it happens.
local steps = Addon.SelfKeyed({ "ask", "class", "give", "auto", "cast", "drag", "key" })
Addon.tourSteps = steps

---The first square of the window where you may hand out something.
---@return Frame?
local function FirstGiveable()
    local row = Addon.window.rows[1]
    for _, cell in ipairs(row and row.cells or {}) do
        if #Addon:PaladinsFor(cell.key) > 0 then return cell.frame end
    end
end

---The bar's first square that casts.
---@return Frame?
local function FirstCasting()
    for _, row in ipairs(Addon.bar.rows) do
        for _, square in ipairs(row.cells) do
            if square.frame:IsVisible() and square.frame:GetAttribute("spell1") then return square.frame end
        end
    end
end

---Opens the window without asking for a tour: one is up.
local function OpenWindow()
    Addon.window.frame:Show()
    Addon:UpdateMatrix()
end

---Shows the bar with its handle, also outside a group, and closes the window that may lie over it. Not
---for who never wants the bar.
local function ShowBar()
    if not Addon.me or Addon.db.profile.bar == Addon.barModes.never then return end
    Addon.window.frame:Hide()
    Addon:TourBar(true)
end

---The tour is over: the bar is as the settings say again.
local function OnStop()
    Addon:TourBar(false)
    local slash = Addon.NAME:lower()
    Addon:Print(L.TOUR_AGAIN:format(slash, slash))
end

---Casting a blessing is a step.
---@param _ string the event
---@param unit string
---@param _cast string
---@param spellID number
function Addon:OnSpellCast(_, unit, _cast, spellID)
    if unit ~= "player" or not self.Readable(spellID) or not self.blessingBySpell[spellID] then return end
    self.tour:Did(steps.cast)
end

function Addon:SetupTutorial()
    self:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED", "OnSpellCast")
    local blessing = self.blessingDefs.kings
    self.tour = LibStub("LibShowMe-1.0"):NewTour({
        title = self.NAME,
        plain = self.Skin.plain,
        OnStop = OnStop,
        steps = {
            {
                key = steps.ask,
                title = L.TOUR_ASK_TITLE,
                icon = self.GiftIcon(blessing),
                text = L.TOUR_ASK,
                yes = L.TOUR_YES,
                no = L.TOUR_NO,
                No = function()
                    self:OpenGuide()
                end,
            },
            {
                key = steps.class,
                title = L.WINDOW,
                icon = self.ICONS.window,
                text = L.TOUR_CLASS,
                Enter = OpenWindow,
                Target = function()
                    local row = self.window.rows[1]
                    return row and row.frame
                end,
            },
            {
                key = steps.give,
                title = L.TOUR_GIVE_TITLE,
                icon = self.GiftIcon(self.blessingDefs.might),
                text = L.TOUR_GIVE,
                Target = FirstGiveable,
            },
            {
                key = steps.auto,
                title = L.AUTO,
                icon = self.ICONS.group,
                text = L.TOUR_AUTO,
                Target = function()
                    return FirstGiveable() and self.window.buttons.auto
                end,
            },
            {
                key = steps.cast,
                title = L.BAR,
                icon = self.GiftIcon(blessing),
                text = L.TOUR_CAST,
                Enter = ShowBar,
                Target = FirstCasting,
            },
            {
                key = steps.drag,
                title = L.GUIDE_PLACE,
                icon = self.ICONS.place,
                text = L.TOUR_DRAG:format(self.NAME:lower()),
                Target = function()
                    return self.bar.touring and not self.BarHasMover() and self.bar.handle or nil
                end,
            },
            {
                key = steps.key,
                title = L.TOUR_KEY_TITLE,
                icon = self.ICONS.key,
                text = L.TOUR_KEY:format(L.BAR, L.BINDING_BLESS),
                Target = function()
                    return self.bar.touring and not self.BlessKey() and self.bar.frame or nil
                end,
            },
        },
    }) --[[@as LibShowMeTour]]
    self:RegisterEvent("UPDATE_BINDINGS", function()
        if self.BlessKey() then self.tour:Did(steps.key) end
    end)
end

---The window opened: the first time ever, the tour asks whether you want it.
function Addon:OfferTutorial()
    if self.db.global.toured then return end
    self.db.global.toured = true
    self.tour:Start()
end

---Starts the tour without asking.
function Addon:StartTutorial()
    if not self:Blesses() then
        self:TellOff()
        return
    end
    self.db.global.toured = true
    self.tour:Start(steps.class)
end
