local _, ns = ...

-- The slash command: /lightsworn, or /lsw.

---@type Addon
local Addon = ns
local L = Addon.L

---Every command with the line help says about it, in help's order. `usage`: what may follow the word.
---@type { word: string, usage?: string, help: string, run: fun(argument: string) }[]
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
        word = "load",
        usage = L.HELP_NAME,
        help = L.HELP_LOAD,
        run = function(argument)
            if argument == "" then
                Addon:ShowHelp()
                return
            end
            Addon:LoadSetup(argument)
        end,
    },
    {
        word = "save",
        usage = L.HELP_NAME,
        help = L.HELP_SAVE,
        run = function(argument)
            if argument == "" then
                Addon:ShowHelp()
                return
            end
            Addon:SaveSetup(argument)
        end,
    },
    {
        word = "bar",
        usage = table.concat(Addon.BAR_MODE_ORDER, "||"),
        help = L.HELP_BAR,
        ---@param argument string
        run = function(argument)
            local mode = argument:lower()
            if not Addon.barModes[mode] then
                Addon:ShowHelp()
                return
            end
            Addon.db.profile.bar = mode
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
        if command.usage then text = text .. " " .. command.usage end
        self:Print(("|cffffd200%s|r %s"):format(text, command.help))
    end
end

---@param input string
function Addon:OnSlash(input)
    -- A name that is nothing but the bars the game reads as a code is none.
    local word, argument = input:gsub("|", ""):match("^%s*(%S*)%s*(.-)%s*$")
    for _, command in ipairs(commands) do
        if command.word == (word or ""):lower() then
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
