local _, ns = ...

-- The slash command: /lightsworn, or /lsw.

---@type Addon
local Addon = ns
local L = Addon.L

---Every command with the line help says about it, in help's order. `usage`: what may follow the word; `blesses`: it is
---about the blessings, which can be off.
---@type { word: string, usage?: string, blesses?: boolean, help: string, run: fun(argument: string) }[]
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
        blesses = true,
        help = L.HELP_AUTO,
        run = function()
            Addon:AutoAssignAll()
        end,
    },
    {
        word = "clear",
        blesses = true,
        help = L.HELP_CLEAR,
        run = function()
            Addon:ClearAll()
        end,
    },
    {
        word = "undo",
        blesses = true,
        help = L.HELP_UNDO,
        run = function()
            Addon:Undo()
        end,
    },
    {
        word = "missing",
        blesses = true,
        help = L.HELP_MISSING,
        run = function()
            Addon:PrintMissing()
        end,
    },
    {
        word = "whisper",
        blesses = true,
        help = L.HELP_WHISPER,
        run = function()
            Addon:WhisperMissing()
        end,
    },
    {
        word = "load",
        blesses = true,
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
        blesses = true,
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
        blesses = true,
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
        blesses = true,
        help = L.HELP_LOCK,
        run = function()
            Addon.db.profile.barLocked = true
            Addon:UpdateBar()
        end,
    },
    {
        word = "unlock",
        blesses = true,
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

---Says that the blessings are off, and where to switch them on.
function Addon:TellOff()
    self:Print(L.BLESSINGS_OFF:format(L.MODULES))
end

---@param input string
function Addon:OnSlash(input)
    -- A name that is nothing but the bars the game reads as a code is none.
    local word, argument = input:gsub("|", ""):match("^%s*(%S*)%s*(.-)%s*$")
    for _, command in ipairs(commands) do
        if command.word == (word or ""):lower() then
            if command.blesses and not self:Blesses() then
                self:TellOff()
            else
                command.run(argument or "")
            end
            return
        end
    end
    self:ShowHelp()
end

function Addon:SetupCommands()
    self:RegisterChatCommand(self.NAME:lower(), "OnSlash")
    self:RegisterChatCommand(self.SLASH_ALIAS, "OnSlash")
end
