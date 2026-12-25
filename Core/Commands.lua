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
        word = "undo",
        help = L.HELP_UNDO,
        run = function()
            Addon:Undo()
        end,
    },
    {
        word = "missing",
        help = L.HELP_MISSING,
        run = function()
            Addon:PrintMissing()
        end,
    },
    {
        word = "whisper",
        help = L.HELP_WHISPER,
        run = function()
            Addon:WhisperMissing()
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
        word = "lock",
        help = L.HELP_LOCK,
        run = function()
            Addon.db.profile.barLocked = true
            Addon:UpdateBar()
        end,
    },
    {
        word = "unlock",
        help = L.HELP_UNLOCK,
        run = function()
            Addon.db.profile.barLocked = false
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
    {
        word = "tutorial",
        help = L.HELP_TUTORIAL,
        run = function()
            Addon:StartTutorial()
        end,
    },
    {
        word = "guide",
        help = L.HELP_GUIDE,
        run = function()
            Addon:OpenGuide()
        end,
    },
}

---A line per command: how to type it and what it does.
---@return string[]
function Addon:CommandHelp()
    ---@type string[]
    local lines = {}
    local slash = "/" .. self.NAME:lower()
    for _, command in ipairs(commands) do
        local text = command.word == "" and slash or slash .. " " .. command.word
        if command.usage then text = text .. " " .. command.usage end
        lines[#lines + 1] = ("|cffffd200%s|r %s"):format(text, command.help)
    end
    return lines
end

function Addon:ShowHelp()
    for _, line in ipairs(self:CommandHelp()) do
        self:Print(line)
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
