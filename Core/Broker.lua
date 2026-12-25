local _, ns = ...

-- What LibDataBroker's displays get: the minimap button (LibDBIcon), Titan Panel, ElvUI's datatexts. Its text
-- says how many blessings are missing; a click opens the window, a right-click the options.

---@type Addon
local Addon = ns
local L = Addon.L

local ICON = C_AddOns.GetAddOnMetadata(Addon.NAME, "IconTexture") --[[@as string]]
local MISSING, GOOD = "|cffff5040%s|r", "|cff40d050%s|r"

---@type LibDataBroker.DataDisplay
local broker

---How many of those who should have a cell's blessing are known to lack it.
---@param cell AddonCell
---@return number
local function Missing(cell)
    return cell.total - cell.have - cell.unknown
end

---Says in the text how the blessings are doing; the addon's name while there is nothing to tell.
function Addon:UpdateBroker()
    local missing, have = 0, 0
    for _, row in ipairs(self.coverage.rows) do
        for _, key in ipairs(self.coverage.columns) do
            local cell = row.cells[key]
            missing, have = missing + Missing(cell), have + cell.have
        end
    end
    local text = self.NAME
    if not self:Blesses() then
        broker.text = text
        return
    end
    if missing > 0 then
        text = MISSING:format(L.BROKER_MISSING:format(missing))
    elseif have > 0 then
        text = GOOD:format(L.BROKER_GOOD)
    end
    broker.text = text
end

---A line per blessing of a class that somebody misses: who gives it, and how many have it.
---@param tooltip GameTooltip
local function AddMissing(tooltip)
    for _, row in ipairs(Addon.coverage.rows) do
        for _, key in ipairs(Addon.coverage.columns) do
            local cell = row.cells[key]
            if Missing(cell) > 0 then
                local giver = cell.paladins[1] or cell.giver --[[@as string]]
                local title = L.CELL_TITLE:format(Addon.BlessingName(key), Addon.ClassName(row.class))
                local count = ("%s  %d/%d"):format(Addon.ShortName(giver), cell.have, cell.total)
                tooltip:AddDoubleLine(title, count, 1, 1, 1, 1, 0.5, 0.4)
            end
        end
    end
end

---Shows or hides the minimap button, as the setting says. LibDBIcon keeps its place in the same table.
function Addon:ApplyMinimapButton()
    LibStub("LibDBIcon-1.0"):Refresh(self.NAME, self.db.profile.minimap)
end

---A click on the launcher or on the bar's handle.
---@param button string
function Addon:Launch(button)
    if button == "RightButton" then
        self:OpenOptions()
    else
        self:ToggleWindow()
    end
end

function Addon:SetupBroker()
    broker = LibStub("LibDataBroker-1.1"):NewDataObject(self.NAME, {
        type = "data source",
        label = self.NAME,
        text = self.NAME,
        icon = ICON,
        ---@param _ Frame the display's frame
        ---@param button string
        OnClick = function(_, button)
            self:Launch(button)
        end,
        ---@param tooltip GameTooltip
        OnTooltipShow = function(tooltip)
            tooltip:AddLine(self.NAME)
            if self:Blesses() then AddMissing(tooltip) end
            tooltip:AddLine(L.BROKER_HINT, 0.6, 0.6, 0.6)
        end,
    }) --[[@as LibDataBroker.DataDisplay]]
    LibStub("LibDBIcon-1.0"):Register(self.NAME, broker, self.db.profile.minimap)
end
