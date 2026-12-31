local _, ns = ...

-- Which talents you have, read again only after they changed.

---@type Addon
local Addon = ns

-- What can change the talents or the spells.
---@type string[]
Addon.LEARNED = { "SPELLS_CHANGED", "TRAIT_CONFIG_UPDATED" }

-- The spell IDs of the talents you have.
---@type table<number, boolean>
local talents = {}
local stale = true

---Reads the talents; keeps what it had while the client has none to give, as during a loading screen.
local function ReadTalents()
    local config = C_ClassTalents.GetActiveConfigID() ---@diagnostic disable-line: wrong-flavor-api
    local info = config and C_Traits.GetConfigInfo(config)
    if not config or not info then return end
    stale = false
    wipe(talents)
    for _, tree in ipairs(info.treeIDs) do
        for _, node in ipairs(C_Traits.GetTreeNodes(tree)) do
            local learned = C_Traits.GetNodeInfo(config, node)
            if learned and learned.activeEntry and learned.activeRank > 0 then
                local entry = C_Traits.GetEntryInfo(config, learned.activeEntry.entryID)
                local definition = entry and entry.definitionID and C_Traits.GetDefinitionInfo(entry.definitionID)
                if definition and definition.spellID then talents[definition.spellID] = true end
            end
        end
    end
end

---Whether you have a talent or a spell.
---@param id number its spell ID
---@return boolean
function Addon.HasLearned(id)
    if stale then ReadTalents() end
    return talents[id] or C_SpellBook.IsSpellKnown(id)
end

local ears = CreateFrame("Frame")
for _, event in ipairs(Addon.LEARNED) do
    ears:RegisterEvent(event)
end
ears:SetScript("OnEvent", function()
    stale = true
end)
