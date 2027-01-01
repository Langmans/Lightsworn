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

---The points of a build that DeltaSim writes as a digit per talent, tree by tree: "050050002-503-0523".
---@param code string
---@param trees AddonDeltaSimTree[]
---@return AddonTalents
local function ReadDigits(code, trees)
    ---@type AddonTalents
    local talents = { points = {}, trees = "" }
    ---@type string[]
    local spent, tree = {}, 0
    for digits in (code .. "-"):gmatch("(%d*)%-") do
        tree = tree + 1
        local sum = 0
        for at = 1, #digits do
            local rank = tonumber(digits:sub(at, at)) --[[@as number]]
            if rank > 0 then talents.points[trees[tree].talents[at].spell] = rank end
            sum = sum + rank
        end
        spent[tree] = tostring(sum)
    end
    for missing = tree + 1, #trees do
        spent[missing] = "0"
    end
    talents.trees = table.concat(spent, "/")
    return talents
end

M.sources:Add({
    key = "deltasim",
    name = "DeltaSim",
    ---@return AddonDeltaSim?
    Get = function()
        local class = DeltaSimClasses and DeltaSimClasses.active --[[@as { builds?: { name: string, code: string }[] }?]]
        local builds = class and class.builds
        local trees = DeltaSimData and DeltaSimData.talentTrees --[[@as AddonDeltaSimTree[]?]]
        if not builds or not trees then return end
        return { builds = builds, trees = trees }
    end,
    ---@param api AddonDeltaSim
    ---@return AddonSealBuild[]
    Builds = function(api)
        ---@type AddonSealBuild[], table<string, boolean>
        local builds, seen = {}, {}
        for _, build in ipairs(api.builds) do
            -- One build is there once per set of gear.
            if not seen[build.code] then
                seen[build.code] = true
                builds[#builds + 1] = {
                    key = build.name,
                    name = DeltaSim.text("build." .. build.name),
                    talents = ReadDigits(build.code, api.trees),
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
        borrowed[key] = { command = false, seals = 0, judgement = 0, trees = "" }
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
