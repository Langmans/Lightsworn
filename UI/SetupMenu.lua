local _, ns = ...

-- The window's Setups button: a menu with the setups, a click loads one, and popups for their names.

---@type Addon
local Addon = ns
local L = Addon.L

local MAX_NAME = 255 -- what the slash command can carry

-- The popups, by the names the game knows them by.
local PREFIX = Addon.NAME:upper()
local SAVE, RENAME, DELETE = PREFIX .. "_SAVE_SETUP", PREFIX .. "_RENAME_SETUP", PREFIX .. "_DELETE_SETUP"
local COPY, PASTE = PREFIX .. "_COPY_SETUP", PREFIX .. "_PASTE_SETUP"

---A popup's edit box: a method of it, or a field on an older client.
---@param dialog AddonDialog
---@return EditBox
local function Box(dialog)
    return dialog.GetEditBox and dialog:GetEditBox() or dialog.editBox
end

---@param box EditBox
local function Close(box)
    local dialog = box:GetParent() --[[@as AddonDialog]]
    dialog:Hide()
end

---A popup that asks for a name. Its data is the setup it is about; the box starts with that, or with
---the one used last, to save over.
---@param text string
---@param Accept fun(name: string, old: string)
---@return table
local function NameDialog(text, Accept)
    return {
        text = text,
        button1 = ACCEPT,
        button2 = CANCEL,
        hasEditBox = true,
        maxLetters = MAX_NAME,
        timeout = 0,
        whileDead = true,
        hideOnEscape = true,
        ---@param dialog AddonDialog
        ---@param data string?
        OnShow = function(dialog, data)
            local box = Box(dialog)
            box:SetText(data or Addon.lastSetup or "")
            box:HighlightText()
            box:SetFocus()
        end,
        ---@param dialog AddonDialog
        ---@param data string
        OnAccept = function(dialog, data)
            Accept(Box(dialog):GetText(), data)
        end,
        ---@param box EditBox
        ---@param data string
        EditBoxOnEnterPressed = function(box, data)
            Accept(box:GetText(), data)
            Close(box)
        end,
        EditBoxOnEscapePressed = Close,
    }
end

StaticPopupDialogs[SAVE] = NameDialog(L.SETUP_SAVE_TEXT, function(name)
    Addon:SaveSetup(name)
end)

StaticPopupDialogs[RENAME] = NameDialog(L.SETUP_RENAME_TEXT, function(name, old)
    Addon:RenameSetup(old, name)
end)

---A popup for a setup's text, which may be of any length. Its data is what the box starts with.
---@param text string
---@param Accept fun(text: string)
---@return table
local function TextDialog(text, Accept)
    local dialog = NameDialog(text, Accept)
    dialog.maxLetters = 0
    dialog.editBoxWidth = 350
    return dialog
end

StaticPopupDialogs[COPY] = TextDialog(L.SETUP_COPY_TEXT, function() end)
StaticPopupDialogs[COPY].button1, StaticPopupDialogs[COPY].button2 = CLOSE, nil

StaticPopupDialogs[PASTE] = TextDialog(L.SETUP_PASTE_TEXT, function(text)
    Addon:AddSetupText(text)
end)

StaticPopupDialogs[DELETE] = {
    text = L.SETUP_DELETE_TEXT,
    button1 = YES,
    button2 = NO,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    ---@param _ AddonDialog
    ---@param name string
    OnAccept = function(_, name)
        Addon:DeleteSetup(name)
    end,
}

---Adds an entry whose submenu has every setup, each opening a popup about it.
---@param root RootMenuDescriptionProxy
---@param label string
---@param names string[]
---@param dialog string
local function AddSubmenu(root, label, names, dialog)
    local submenu = root:CreateButton(label)
    for _, name in ipairs(names) do
        submenu:CreateButton(name, function()
            StaticPopup_Show(dialog, name, nil, name)
        end)
    end
end

---@param button Button
function Addon:OpenSetupMenu(button)
    local names = self:SetupNames()
    MenuUtil.CreateContextMenu(button, function(_, root)
        root:CreateTitle(L.SETUPS)
        local undo = self.undo
        if undo then
            root:CreateButton((undo.redo and L.REDO or L.UNDO):format(undo.label), function()
                self:Undo()
            end)
            root:CreateDivider()
        end
        local hasLast = self:HasLastGroup()
        if hasLast then root:CreateButton(L.SETUP_LAST, function()
            self:LoadLastGroup()
        end) end
        for _, name in ipairs(names) do
            root:CreateButton(name, function()
                self:LoadSetup(name)
            end)
        end
        if hasLast or #names > 0 then root:CreateDivider() end
        root:CreateButton(L.SETUP_SAVE, function()
            StaticPopup_Show(SAVE)
        end)
        root:CreateButton(L.SETUP_PASTE, function()
            StaticPopup_Show(PASTE, nil, nil, "")
        end)
        if #names == 0 then return end
        local copies = root:CreateButton(L.SETUP_COPY)
        for _, name in ipairs(names) do
            copies:CreateButton(name, function()
                StaticPopup_Show(COPY, name, nil, self:SetupAsText(name))
            end)
        end
        AddSubmenu(root, L.SETUP_RENAME, names, RENAME)
        AddSubmenu(root, L.SETUP_DELETE, names, DELETE)
    end)
end
