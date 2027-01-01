local _, ns = ...

-- Which talents you have, read again only after they changed; those of your other specialization, and of a talent code.

---@type Addon
local Addon = ns

-- What can change the talents or the spells.
---@type string[]
Addon.LEARNED = { "SPELLS_CHANGED", "TRAIT_CONFIG_UPDATED" }

---@type AddonTalents
local mine = { points = {}, trees = "" }
local stale = true

---What a talent code says of one talent. How a code is put together: Blizzard_ClassTalentImportExport.lua.
---@param code table the stream of the game's own ExportUtil
---@param most number the points the talent can have
---@return number rank
---@return number choice which one of a talent with more than one to choose from
local function ReadNode(code, most)
    if code:ExtractValue(1) == 0 then return 0, 1 end
    if code:ExtractValue(1) == 0 then return 1, 1 end
    local rank = code:ExtractValue(1) == 1 and code:ExtractValue(6) or most
    local choice = code:ExtractValue(1) == 1 and code:ExtractValue(2) + 1 or 1
    return rank, choice
end

---Reads the talents of a configuration of the game's, or other points in the same talents.
---@param config number
---@param into AddonTalents
---@param Points? fun(node: number, learned: table): number, number? the points in a talent, and which entry of it
---@return boolean known false while the client has none to give, as during a loading screen
local function ReadConfig(config, into, Points)
    local info = C_Traits.GetConfigInfo(config)
    if not info then return false end
    wipe(into.points)
    ---@type number[], string[]
    local spent, trees = {}, {}
    for _, tree in ipairs(info.treeIDs) do
        for _, node in ipairs(C_Traits.GetTreeNodes(tree)) do
            local learned = C_Traits.GetNodeInfo(config, node)
            local rank, entryID = learned.activeRank, learned.activeEntry and learned.activeEntry.entryID
            if Points then
                rank, entryID = Points(node, learned)
            end
            if entryID and rank > 0 then
                local entry = C_Traits.GetEntryInfo(config, entryID)
                local definition = entry and entry.definitionID and C_Traits.GetDefinitionInfo(entry.definitionID)
                if definition and definition.spellID then into.points[definition.spellID] = rank end
                for _, group in ipairs(learned.groupIDs) do
                    spent[group] = (spent[group] or 0) + rank
                end
            end
        end
        ---@diagnostic disable-next-line: wrong-flavor-api
        local headers = C_Traits.GetGroupDisplayInfoByTreeID(tree) --[[@as { groupID: number }[] ]]
        for _, shown in ipairs(headers) do
            trees[#trees + 1] = tostring(spent[shown.groupID] or 0)
        end
    end
    into.trees = table.concat(trees, "/")
    return true
end

---Your talents; what it had while the client has none to give.
---@return AddonTalents
function Addon.Talents()
    if stale then
        local config = C_ClassTalents.GetActiveConfigID() ---@diagnostic disable-line: wrong-flavor-api
        stale = not (config and ReadConfig(config, mine))
    end
    return mine
end

---@type AddonTalents
local other = { points = {}, trees = "" }

---The talents of your other specialization, which is not in use.
---@return AddonTalents? talents nil when you have only one
function Addon.OtherTalents()
    if GetNumSpecGroups() < 2 then return end
    ---@diagnostic disable-next-line: wrong-flavor-api
    local config = C_SpecializationInfo.GetCombatConfigIDForSpecGroup(3 - C_SpecializationInfo.GetActiveSpecGroup())
    return config and ReadConfig(config, other) and other or nil
end

---@param text string
---@return AddonTalents?
local function ReadCode(text)
    local config = C_ClassTalents.GetActiveConfigID() ---@diagnostic disable-line: wrong-flavor-api
    local info = config and C_Traits.GetConfigInfo(config)
    if not config or not info then return end
    local code = ExportUtil.MakeImportDataStream(text)
    if code:ExtractValue(8) ~= C_Traits.GetLoadoutSerializationVersion() then return end
    local spec = code:ExtractValue(16) --[[@as number]]
    local tree = C_ClassTalents.GetTraitTreeForSpec(spec) ---@diagnostic disable-line: wrong-flavor-api
    if tree ~= info.treeIDs[1] then return end
    -- All zeroes, from a planner that does not know it, is as good as the same.
    local same, empty = true, true
    for _, part in ipairs(C_Traits.GetTreeHash(info.treeIDs[1])) do
        local value = code:ExtractValue(8)
        same, empty = same and value == part, empty and value == 0
    end
    if not same and not empty then return end
    ---@type AddonTalents
    local talents = { points = {}, trees = "" }
    ---@param _ number
    ---@param learned { maxRanks: number, entryIDs: number[] }
    ---@return number rank
    ---@return number? entryID
    local function Points(_, learned)
        local rank, choice = ReadNode(code, learned.maxRanks)
        return rank, learned.entryIDs[choice]
    end
    return ReadConfig(config, talents, Points) and talents or nil
end

---The talents of a build that another addon keeps by the game's own nodes.
---@param nodes { id: number, ranks: number, entryID?: number }[]
---@return AddonTalents? talents nil while the client has none to give
function Addon.ReadTalentNodes(nodes)
    local config = C_ClassTalents.GetActiveConfigID() ---@diagnostic disable-line: wrong-flavor-api
    ---@type table<number, { ranks: number, entryID?: number }>
    local spent = {}
    for _, node in ipairs(nodes) do
        spent[node.id] = node
    end
    ---@type AddonTalents
    local talents = { points = {}, trees = "" }
    ---@param id number
    ---@param learned { entryIDs: number[] }
    ---@return number rank
    ---@return number? entryID
    local function Points(id, learned)
        local node = spent[id]
        if not node then return 0 end
        return node.ranks, node.entryID or learned.entryIDs[1]
    end
    return config and ReadConfig(config, talents, Points) and talents or nil
end

---The talents in a code from the talent window or a planner, as the game makes them.
---@param text string
---@return AddonTalents? talents nil when it is no code of your class, or one of before the talents changed
function Addon.ReadTalentCode(text)
    -- The game's own reader raises an error on a code that stops halfway.
    local ok, talents = pcall(ReadCode, (text:gsub("%s", "")))
    return ok and talents or nil
end

---Whether you have a talent or a spell.
---@param id number its spell ID
---@return boolean
function Addon.HasLearned(id)
    return Addon.Talents().points[id] ~= nil or C_SpellBook.IsSpellKnown(id)
end

local ears = CreateFrame("Frame")
for _, event in ipairs(Addon.LEARNED) do
    ears:RegisterEvent(event)
end
ears:SetScript("OnEvent", function()
    stale = true
end)
