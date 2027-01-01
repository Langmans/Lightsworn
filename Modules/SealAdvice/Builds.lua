local _, ns = ...

-- Whose sets of talents to compare with: Lightwork's own three, or the builds of another addon, each behind an adapter.
-- To add one, give M.sources an adapter that answers Builds with a list of AddonSealBuild.

---@type Addon
local Addon = ns
local L = Addon.L
local M = Addon:GetModule("SealAdvice") --[[@as AddonSealAdvice]]

local AskAround = LibStub("LibAskAround-1.0") --[[@as LibAskAround]]

M.sources = AskAround:New({
    fallback = AskAround.NONE, -- our own sets
    ---@return string
    getChoice = function()
        return M.db.profile.source
    end,
    ---@param key string
    setChoice = function(key)
        M.db.profile.source = key
    end,
    onError = function(source, question, message)
        Addon.Log("seals", source.key .. " " .. question, message)
    end,
})

-- Planners and links write a build as a digit per talent, tree by tree and row by row: "050050002-503-0523". These are the
-- places in it of the talents that count here: the tree, the digit, and the most points.
---@type { tree: number, at: number, spell: number, most: number }[]
local PLACES = {
    { tree = 1, at = 5, spell = M.IMPROVED_SEALS, most = 5 },
    { tree = 3, at = 3, spell = M.IMPROVED_JUDGEMENT, most = 2 },
    { tree = 3, at = 8, spell = M.COMMAND, most = 1 },
    { tree = 3, at = 17, spell = Addon.UNSEALED_WRATH, most = 1 },
}
local TREES, TALENTS, POINTS = 3, 17, 51 -- trees, talents in each, points at level 60

---@param code string
---@return AddonTalents? talents nil when no paladin can have it
local function ReadDigits(code)
    ---@type string[], string[], number
    local trees, spent, all = {}, {}, 0
    for digits in (code .. "-"):gmatch("(%d*)%-") do
        local sum = 0
        for digit in digits:gmatch("%d") do
            sum = sum + tonumber(digit) --[[@as number]]
        end
        trees[#trees + 1], spent[#spent + 1], all = digits, tostring(sum), all + sum
        if #digits > TALENTS then return end
    end
    for missing = #trees + 1, TREES do
        trees[missing], spent[missing] = "", "0"
    end
    if #trees > TREES or all > POINTS then return end
    ---@type AddonTalents
    local talents = { points = {}, trees = table.concat(spent, "/") }
    for _, place in ipairs(PLACES) do
        local rank = tonumber(trees[place.tree]:sub(place.at, place.at)) or 0
        if rank > place.most then return end
        if rank > 0 then talents.points[place.spell] = rank end
    end
    return talents
end

-- Icy Veins gives each talent a letter, and writes one per point. These are a paladin's, in the same places as the digits.
local LETTERS = { "3O2748baAc96edPfg", "1ijkptsohqnl0wuvm", "xyzBDC5EFGHIQKJLN" }
local MOST = 5 -- points in one talent

---@param points string
---@return AddonTalents? talents nil with a letter that no talent has
local function ReadLetters(points)
    ---@type string[]
    local trees = {}
    local known = 0
    for tree, letters in ipairs(LETTERS) do
        trees[tree] = letters:gsub(".", function(letter)
            local _, rank = points:gsub(letter, "")
            known = known + rank
            return tostring(rank <= MOST and rank or "x")
        end)
    end
    local digits = table.concat(trees, "-")
    return known == #points and not digits:find("x", 1, true) and ReadDigits(digits) or nil
end

-- A code of Talents Forever ends in the number of the trees it was written for, and has none at first. Since this one a
-- paladin's talents are in the order of today.
local FOREVER_TREES = 10

---The talents in what somebody pastes: a code of the game, or a link of a planner on the web.
---@param text string
---@return AddonTalents? talents nil when it is neither, or of another class
function M.ReadBuild(text)
    text = text:gsub("%s", "")
    if text:find("^%d*%-[%d%-]*$") then return ReadDigits(text) end
    local letters = text:match("/paladin%-talent%-calculator#tc%-(%w+)")
    if letters then return ReadLetters(letters) end
    local link = text:lower():gsub("[?#].*", "")
    -- Wowhead: letters for the trees it was written for, the points, the level, and then the order of the points.
    local points = link:match("/talent%-calc/paladin/v%l+([%d%-]+)")
        or link:match("/talent%-calc/embed/paladin/v%l+([%d%-]+)")
    if points then return ReadDigits(points) end
    -- Talents Forever: the level, the points, what else there is (Legacy, the order), and the number of the trees.
    local digits, rest = link:match("paladin/%d+/(%d*%-%d*%-%d*)%-([%w%-]+)$")
    if digits then
        local trees = tonumber(rest:match("^%d+$") or rest:match("%-(%d+)$"))
        return trees and trees >= FOREVER_TREES and ReadDigits(digits) or nil
    end
    return Addon.ReadTalentCode(text)
end

M.sources:Add({
    key = "deltasim",
    name = "DeltaSim",
    ---@return AddonDeltaSim?
    Get = function()
        local class = DeltaSimClasses and DeltaSimClasses.active --[[@as { builds?: { name: string, code: string }[] }?]]
        return class and class.builds and { builds = class.builds } or nil
    end,
    ---@param api AddonDeltaSim
    ---@return AddonSealBuild[]
    Builds = function(api)
        ---@type AddonSealBuild[], table<string, boolean>
        local builds, seen = {}, {}
        for _, build in ipairs(api.builds) do
            -- One build is there once per set of gear.
            local talents = not seen[build.code] and ReadDigits(build.code)
            if talents then
                seen[build.code] = true
                builds[#builds + 1] = {
                    key = build.name,
                    name = DeltaSim.text("build." .. build.name),
                    talents = talents,
                }
            end
        end
        return builds
    end,
})

M.sources:Add({
    key = "talentsforever",
    name = "Talents Forever",
    ---@return AddonTalentsForever?
    Get = function()
        return TalentsForeverBook and TalentsForeverBook.db and TalentsForeverBook or nil
    end,
    ---The plan that is open there, then the saved ones.
    ---@param api AddonTalentsForever
    ---@return AddonSealBuild[]
    Builds = function(api)
        ---@type AddonSealBuild[]
        local builds = {}
        ---@param key string
        ---@param name string
        ---@param plan { ranks: number[][] }?
        local function Add(key, name, plan)
            if not plan then return end
            ---@type string[]
            local trees = {}
            for index, ranks in ipairs(plan.ranks) do
                trees[index] = table.concat(ranks)
            end
            local talents = ReadDigits(table.concat(trees, "-"))
            if talents then builds[#builds + 1] = { key = key, name = name, talents = talents } end
        end
        if api.plan and api.plan.cls == "PALADIN" then Add("plan", L.SEALADVICE_OPEN, api.plan) end
        for _, build in ipairs(api.db.builds) do
            -- Its own reader, which also knows the codes of before the talents changed.
            if build.cls == "PALADIN" then Add("build:" .. build.name, build.name, (api.Decode(build.code))) end
        end
        return builds
    end,
})

local PALADIN = 2 -- the class ID

M.sources:Add({
    key = "forevertalents",
    name = "Forever Talents",
    ---@return AddonForeverTalents?
    Get = function()
        return ForeverTalents and ForeverTalents.db and ForeverTalents or nil
    end,
    ---@param api AddonForeverTalents
    ---@return AddonSealBuild[]
    Builds = function(api)
        ---@type AddonSealBuild[]
        local builds = {}
        ---@param kind string
        ---@param plans { name: string, nodes: { id: number, ranks: number, entryID?: number }[] }[]?
        local function Add(kind, plans)
            for _, plan in ipairs(plans or {}) do
                local talents = Addon.ReadTalentNodes(plan.nodes)
                if talents then
                    builds[#builds + 1] = { key = kind .. ":" .. plan.name, name = plan.name, talents = talents }
                end
            end
        end
        for _, profile in pairs(api.db.profiles) do
            if profile.classID == PALADIN then
                Add("build", profile.builds)
                Add("plan", profile.previews)
            end
        end
        ---@param a AddonSealBuild
        ---@param b AddonSealBuild
        ---@return boolean
        local function ByKey(a, b)
            return a.key < b.key
        end
        table.sort(builds, ByKey)
        return builds
    end,
})

M.sources:Add({
    key = "talenttreeviewer",
    name = "Talent Tree Viewer",
    ---@return AddonTalentTreeViewer?
    Get = function()
        -- The viewer itself loads when it is first opened.
        return TalentViewerLoader and (
                TalentViewer or {} --[[@as AddonTalentTreeViewer]]
            ) or nil
    end,
    ---It keeps no builds: the one that is open in it.
    ---@param api AddonTalentTreeViewer
    ---@return AddonSealBuild[]
    Builds = function(api)
        local talents = api.treeId and Addon.ReadTalentCode(api:ExportLoadout())
        return talents and { { key = "open", name = L.SEALADVICE_OPEN, talents = talents } } or {}
    end,
})

-- What was read stays, so that a tab of a build that is deleted over there still has its talents.
---@type table<string, AddonSealTalents>
local borrowed = {}
---@type table<string, string>
local names = {}
---@type string[]
local keys = {}
---@type string?, number
local readFrom, readAt = nil, 0
local READ_AGAIN = 5 -- seconds: a build can change over there while you look at a weapon here

---The sets to compare with, in order; those of another addon once it is chosen and has any.
---@return string[]
function M.Sets()
    local source = M.sources:Current()
    if not source then
        readFrom = nil
        return M.SETS
    end
    if readFrom ~= source.key or GetTime() >= readAt + READ_AGAIN then
        readFrom, readAt = source.key, GetTime()
        wipe(keys)
        local ok, answer = M.sources:Call(source, "Builds")
        for index, build in
            ipairs(ok and answer --[[@as AddonSealBuild[] ]] or {})
        do
            local key = source.key .. ":" .. build.key
            borrowed[key] = borrowed[key] or { command = false, seals = 0, judgement = 0, wrath = false, trees = "" }
            M.Take(borrowed[key], build.talents)
            keys[index], names[key] = key, build.name
        end
    end
    return keys[1] and keys or M.SETS
end

---The talents of a set of another addon.
---@param set string
---@return AddonSealTalents?
function M.Borrowed(set)
    return borrowed[set]
end

---@param set string
---@return string?
function M.BorrowedName(set)
    return names[set]
end
