local _, ns = ...

-- The sounds that come with the addon, and what every module with sounds needs: playing one, and a list to pick from.

---@type Addon
local Addon = ns
local L = Addon.L

local CHANNEL = "Master"
local PICKER = "TakeYourPick-Sound" -- a dropdown of LibTakeYourPick, quick with hundreds of sounds, a speaker for each
local SHARED_SILENCE = "None" -- LibSharedMedia's own "no sound"; the lists have one already
local LSM = LibStub("LibSharedMedia-3.0") --[[@as LibSharedMedia-3.0]]

Addon.NO_SOUND = "none"

-- Shared with every addon that has a list of sounds. How they are made: tools/sounds/README.md.
---@type table<string, string>
local OWN = {
    ["holy-chime"] = "Holy chime",
    shimmer = "Shimmer",
    ["soft-tick"] = "Soft tick",
    ["fading-light"] = "Fading light",
    ["low-bell"] = "Low bell",
    ["bright-blade"] = "Bright blade",
    bulwark = "Bulwark",
    daybreak = "Daybreak",
    doomgong = "Doomgong",
    fervor = "Fervor",
    hallowed = "Hallowed",
    icefall = "Icefall",
    mending = "Mending",
    quake = "Quake",
    rampart = "Rampart",
    reverence = "Reverence",
    rime = "Rime",
    sanctuary = "Sanctuary",
    thunderhead = "Thunderhead",
    vespers = "Vespers",
    volley = "Volley",
    ["war-drum"] = "War drum",
}

-- What a seal sounds at -> the word in the file, and in the name.
local MOMENTS = {
    sealCast = { "cast", "cast" },
    judgement = { "judge", "judgement" },
    sealSoon = { "soon", "fading" },
    sealGone = { "gone", "gone" },
    copy = { "copy", "copy" }, -- not three tries but the first, the second and the third
}
local NO_COPIES = "crusader"
Addon.SOUND_TRIES = 3
-- What saves a life, in three tries each: a setting of the spell sounds -> the word in the file, and the name.
---@type table<string, string[]>
local ABILITIES = {
    layOnHands = { "lay-on-hands", "Lay on Hands" },
    divineShield = { "divine-shield", "Divine Shield" },
}
---@type table<string, string[]>
Addon.abilitySounds = {}
for setting, words in pairs(ABILITIES) do
    Addon.abilitySounds[setting] = {}
    for try = 1, Addon.SOUND_TRIES do
        local name = ("%s %d"):format(words[2], try)
        OWN[("%s-%d"):format(words[1], try)] = name
        Addon.abilitySounds[setting][try] = Addon.NAME .. ": " .. name
    end
end
---@type table<string, table<string, string[]>>
Addon.sealSounds = {}
for _, seal in ipairs(Addon.SEALS) do
    ---@type table<string, string[]>
    local own = {}
    -- Its name in English in every language, as SharedMedia and the settings go by it.
    local title = "Seal of " .. (seal.key == "crusader" and "the " or "") .. seal.key:gsub("^%l", string.upper)
    for setting, words in pairs(MOMENTS) do
        own[setting] = {}
        local tries = setting == "copy" and seal.key == NO_COPIES and 0 or Addon.SOUND_TRIES
        for try = 1, tries do
            local name = ("%s, %s %d"):format(title, words[2], try)
            OWN[("%s-%s-%d"):format(seal.key, words[1], try)] = name
            own[setting][try] = Addon.NAME .. ": " .. name
        end
    end
    Addon.sealSounds[seal.key] = own
end
for file, name in pairs(OWN) do
    local path = "Interface\\AddOns\\" .. Addon.NAME .. "\\Sounds\\" .. file .. ".ogg"
    LSM:Register("sound", Addon.NAME .. ": " .. name, path)
end

---The file of a sound; nil for none, or when its addon is gone.
---@param name string
---@return (string|number)? file its path, or its ID: LibSharedMedia has both
function Addon.SoundFile(name)
    return LSM:Fetch("sound", name, true) --[[@as (string|number)?]]
end

---Plays a sound now.
---@param name string
function Addon.PlaySound(name)
    local file = Addon.SoundFile(name)
    if file and not PlaySoundFile(file, CHANNEL) then Addon.Log("sound", tostring(file), "not played") end
end

---A dropdown of the sounds addons share, ours among them.
---@param name string
---@param order number
---@param extra string[][]? choices above the sounds: value and text of each
---@return table option without get and set
function Addon.SoundOption(name, order, extra)
    extra = extra or {}
    return {
        type = "select",
        name = name,
        order = order,
        dialogControl = PICKER,
        ---@return string[]
        sorting = function()
            ---@type string[]
            local names = {}
            for sound in pairs(LSM:HashTable("sound")) do
                if sound ~= SHARED_SILENCE then names[#names + 1] = sound end
            end
            table.sort(names)
            table.insert(names, 1, Addon.NO_SOUND)
            for index, choice in ipairs(extra) do
                table.insert(names, index, choice[1])
            end
            return names
        end,
        ---@return table<string, string>
        values = function()
            ---@type table<string, string>
            local values = { [Addon.NO_SOUND] = L.NO_SOUND }
            for _, choice in ipairs(extra) do
                values[choice[1]] = choice[2]
            end
            for sound in pairs(LSM:HashTable("sound")) do
                if sound ~= SHARED_SILENCE then values[sound] = sound end
            end
            return values
        end,
    }
end

---Lets you hear what you pick.
---@param option table with its get and set
---@return table option
function Addon.PlayPicked(option)
    local Save = option.set --[[@as fun(info: table, name: string)]]
    ---@param info table AceConfig's info
    ---@param name string
    option.set = function(info, name)
        Save(info, name)
        Addon.PlaySound(name)
    end
    return option
end
