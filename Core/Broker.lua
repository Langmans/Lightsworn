local _, ns = ...

-- A LibDataBroker launcher, for the minimap button (LibDBIcon) and for displays such as Titan Panel
-- and ElvUI's datatexts: a click opens the window, a right-click the options.

---@type Addon
local Addon = ns
local L = Addon.L

local ICON = "Interface\\Icons\\Spell_Holy_GreaterBlessingofKings"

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
    local launcher = LibStub("LibDataBroker-1.1"):NewDataObject(self.NAME, {
        type = "launcher",
        label = self.NAME,
        icon = ICON,
        ---@param _ Frame the display's frame
        ---@param button string
        OnClick = function(_, button)
            self:Launch(button)
        end,
        ---@param tooltip GameTooltip
        OnTooltipShow = function(tooltip)
            tooltip:AddLine(self.NAME)
            tooltip:AddLine(L.BROKER_HINT, 0.6, 0.6, 0.6)
        end,
    })
    LibStub("LibDBIcon-1.0"):Register(self.NAME, launcher, self.db.profile.minimap)
end
