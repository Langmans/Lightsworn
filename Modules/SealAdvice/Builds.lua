local _, ns = ...

-- Whose sets of talents to compare with: Lightwork's own three, or the builds of another addon, each behind an adapter.
-- To add one, give M.sources an adapter that answers Builds with a list of AddonSealBuild.

---@type Addon
local Addon = ns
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

---The talents in what somebody pastes: a code of the game, or a link of a planner on the web.
---@param text string
---@return AddonTalents? talents nil when it is neither, or of another class
function M.ReadBuild(text)
    text = text:gsub("%s", "")
    local link = text:lower():gsub("[?#].*", "")
    -- What follows an underscore is the order of the points.
    local digits = link:match("([%d%-]+)_?[^/]*/?$")
    if digits and digits:find("-", 1, true) and (link:find("/paladin/", 1, true) or digits == link) then
        return ReadDigits(digits)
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

---@type table<string, AddonSealTalents>
local borrowed = {}
---@type table<string, string>
local names = {}
---@type string[]
local keys = {}
---@type string?
local readFrom

---The sets to compare with, in order; those of another addon once it is chosen and there.
---@return string[]
function M.Sets()
    local source = M.sources:Current()
    if not source then
        readFrom = nil
        wipe(borrowed)
        return M.SETS
    end
    if readFrom == source.key then return keys end
    wipe(borrowed)
    wipe(keys)
    local ok, answer = M.sources:Call(source, "Builds")
    local builds = ok and answer --[[@as AddonSealBuild[]?]]
    if not builds then return M.SETS end
    readFrom = source.key
    for index, build in ipairs(builds) do
        local key = source.key .. ":" .. build.key
        borrowed[key] = { command = false, seals = 0, judgement = 0, wrath = false, trees = "" }
        M.Take(borrowed[key], build.talents)
        keys[index], names[key] = key, build.name
    end
    return keys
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
