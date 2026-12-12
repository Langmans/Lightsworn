local _, ns = ...

-- The slash command: /lightsworn, or /lsw.

---@type Addon
local Addon = ns
local L = Addon.L

---Every command with the line help says about it, in help's order.
---@type { word: string, help: string, run: fun(argument: string) }[]
local commands = {
    {
        word = "",
        help = L.HELP_TOGGLE,
        run = function()
            Addon:ToggleWindow()
        end,
    },
    {
        word = "auto",
        help = L.HELP_AUTO,
        run = function()
            Addon:AutoAssignAll()
        end,
    },
    {
        word = "clear",
        help = L.HELP_CLEAR,
        run = function()
            Addon:ClearAll()
        end,
    },
    {
        word = "bar",
        help = L.HELP_BAR,
        run = function(argument)
            if not Addon.barModes[argument] then
                Addon:ShowHelp()
                return
            end
            Addon.db.profile.bar = argument
            Addon:UpdateBar()
        end,
    },
    {
        word = "options",
        help = L.HELP_OPTIONS,
        run = function()
            Addon:OpenOptions()
        end,
    },
}

function Addon:ShowHelp()
    local slash = "/" .. self.NAME:lower()
    for _, command in ipairs(commands) do
        local text = command.word == "" and slash or slash .. " " .. command.word
        if command.word == "bar" then text = text .. " " .. table.concat(self.BAR_MODE_ORDER, "||") end
        self:Print(("|cffffd200%s|r %s"):format(text, command.help))
    end
end

---@param input string
function Addon:OnSlash(input)
    local word, argument = input:lower():match("^%s*(%S*)%s*(%S*)")
    for _, command in ipairs(commands) do
        if command.word == word then
            command.run(argument or "")
            return
        end
    end
    self:ShowHelp()
end

function Addon:SetupCommands()
    self:RegisterChatCommand(self.NAME:lower(), "OnSlash")
    self:RegisterChatCommand(self.SLASH_ALIAS, "OnSlash")
end
