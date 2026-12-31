local _, ns = ...

-- A setup as text, to copy to somebody else: "SETUP1;name;", then for each paladin
-- "their name;aura;class=blessing,...;player=blessing,...;", and "end;", which shows that nothing is cut off. With a
-- seal in it the text begins with SETUP2, and each paladin ends with "seal;".

---@type Addon
local Addon = ns

local HEAD, SEALS_HEAD, TAIL = "SETUP1", "SETUP2", "end"
-- How many fields a paladin has: name, aura, assign, overrides, and the seal.
---@type table<string, number>
local FIELDS = { [HEAD] = 4, [SEALS_HEAD] = 5 }

local SetupText = {}
Addon.SetupText = SetupText

---@param char string
---@return string
local function Escape(char)
    return ("%%%02X"):format(char:byte())
end

---@param code string
---@return string
local function Unescape(code)
    return string.char(tonumber(code, 16) or 0)
end

---A name without the signs that part the text.
---@param name string
---@return string
local function Encode(name)
    return (name:gsub("[%%;,=|%c]", Escape))
end

---The name again, without what the game would read as a code.
---@param text string
---@return string
local function Decode(text)
    return (text:gsub("%%(%x%x)", Unescape):gsub("[|%c]", ""))
end

---@param gifts table<string, string> class or player -> blessing
---@return string
local function Pairs(gifts)
    ---@type string[]
    local list = {}
    for target, key in pairs(gifts) do
        list[#list + 1] = Encode(target) .. "=" .. key
    end
    table.sort(list)
    return table.concat(list, ",")
end

---Reads those again, but for blessings this client doesn't have.
---@param text string
---@param known table<string, AddonRow>? the classes to keep; nil for players
---@return table<string, string>
local function ReadPairs(text, known)
    ---@type table<string, string>
    local gifts = {}
    for gift in text:gmatch("[^,]+") do
        local target, key = gift:match("^([^=]+)=([^=]+)$")
        local name = Decode(target or "")
        if key and Addon.blessingDefs[key] and (not known or known[name]) then gifts[name] = key end
    end
    return gifts
end

---@param name string
---@param parts table<string, AddonPart>
---@return string
function SetupText.Write(name, parts)
    local head = HEAD
    for _, part in pairs(parts) do
        if part.seal then head = SEALS_HEAD end
    end
    ---@type string[]
    local fields = { head, Encode(name) }
    for paladin, part in pairs(parts) do
        fields[#fields + 1] = Encode(paladin)
        fields[#fields + 1] = part.aura or ""
        fields[#fields + 1] = Pairs(part.assign)
        fields[#fields + 1] = Pairs(part.overrides)
        if head == SEALS_HEAD then fields[#fields + 1] = part.seal or "" end
    end
    fields[#fields + 1] = TAIL
    return table.concat(fields, ";") .. ";"
end

---@param text string
---@return string? name nil when it isn't a whole setup
---@return table<string, AddonPart> parts
function SetupText.Read(text)
    ---@type string[]
    local fields = {}
    ---@type table<string, AddonPart>
    local parts = {}
    for field in strtrim(text):gmatch("([^;]*);") do
        fields[#fields + 1] = field
    end
    local last = #fields
    local size = FIELDS[fields[1] or ""]
    if not size or last <= 3 or (last - 3) % size ~= 0 or fields[last] ~= TAIL then return nil, parts end
    for at = 3, last - 1, size do
        local aura, seal = fields[at + 1], size > FIELDS[HEAD] and fields[at + 4] or ""
        parts[Decode(fields[at])] = {
            aura = Addon.auraDefs[aura] and aura or nil,
            seal = Addon.sealDefs[seal] and seal or nil,
            assign = ReadPairs(fields[at + 2], Addon.coverage.pool),
            overrides = ReadPairs(fields[at + 3]),
        }
    end
    return Decode(fields[2]), parts
end
