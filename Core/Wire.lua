local _, ns = ...

-- PallyPower's messages (prefix PLPWR): texts to send, and received texts as tables. Pure: it knows
-- the format, not who may do what (Core\Plan.lua). README > Protocol describes the format.

---@type Addon
local Addon = ns

local Wire = {}
Addon.Wire = Wire
Wire.PREFIX = "PLPWR"
Wire.REQ = "REQ"
Wire.CLEAR = "CLEAR"
Wire.kinds = Addon.SelfKeyed({
    "self",
    "auras",
    "assign",
    "passign",
    "massign",
    "aassign",
    "nassign",
    "status",
    "req",
    "clear",
    "leader",
})
local kinds = Wire.kinds

local MAX_LENGTH = 255
local MAX_OVERRIDES = 5 -- to one message, as PallyPower does
local BLESSING_SLOTS, AURA_SLOTS = 6, 7

-- Between the keys and their numbers on the wire.
---@type table<string, number>
local classNumber = {}
for number, class in ipairs(Addon.CLASS_ORDER) do
    classNumber[class] = number
end

---@param defs table<string, AddonGift>
---@return table<number, string>
local function ByNumber(defs)
    ---@type table<number, string>
    local out = {}
    for key, def in pairs(defs) do
        out[def.wire] = key
    end
    return out
end
local blessingByNumber = ByNumber(Addon.blessingDefs)
local auraByNumber = ByNumber(Addon.auraDefs)

---The number of a blessing or aura, 0 for none.
---@param defs table<string, AddonGift>
---@param key string?
---@return number
local function Number(defs, key)
    return key and defs[key].wire or 0
end

-- NASSIGN splits its fields on spaces, so a name's own space goes as an underscore, which no name has.
---@param name string
---@return string
local function Packed(name)
    return (name:gsub(" ", "_"))
end

---@param name string
---@return string
local function Unpacked(name)
    return (name:gsub("_", " "))
end

---Rank and talent points per slot, a hex digit each, "nn" for a spell they don't know.
---@param known table<string, AddonKnown>
---@param byNumber table<number, string>
---@param slots number
---@return string
local function Pairs(known, byNumber, slots)
    ---@type string[]
    local out = {}
    for slot = 1, slots do
        local spell = known[byNumber[slot] or ""]
        out[slot] = spell and ("%x%x"):format(spell.rank, spell.talent) or "nn"
    end
    return table.concat(out)
end

---@param text string
---@param byNumber table<number, string>
---@return table<string, AddonKnown>
local function ReadPairs(text, byNumber)
    ---@type table<string, AddonKnown>
    local known = {}
    local slot = 0
    for pair in text:gmatch("..") do
        slot = slot + 1
        local key, rank = byNumber[slot], tonumber(pair:sub(1, 1), 16)
        if key and rank then known[key] = { rank = rank, talent = tonumber(pair:sub(2), 16) or 0 } end
    end
    return known
end

---A blessing per class, a digit each, "n" for none.
---@param assign table<string, string>
---@return string
local function Digits(assign)
    ---@type string[]
    local out = {}
    for number, class in ipairs(Addon.CLASS_ORDER) do
        local key = assign[class]
        out[number] = key and tostring(Number(Addon.blessingDefs, key)) or "n"
    end
    return table.concat(out)
end

---@param text string
---@return table<string, string>
local function ReadDigits(text)
    ---@type table<string, string>
    local assign = {}
    for number, class in ipairs(Addon.CLASS_ORDER) do
        assign[class] = blessingByNumber[tonumber(text:sub(number, number)) or 0]
    end
    return assign
end

---What a paladin can bless and whom they are assigned.
---@param known table<string, AddonKnown>
---@param assign table<string, string>
---@return string
function Wire.Self(known, assign)
    return "SELF " .. Pairs(known, blessingByNumber, BLESSING_SLOTS) .. "@" .. Digits(assign)
end

---@param known table<string, AddonKnown>
---@param aura string? the one held
---@return string
function Wire.Auras(known, aura)
    return "ASELF " .. Pairs(known, auraByNumber, AURA_SLOTS) .. "@" .. Number(Addon.auraDefs, aura)
end

---@param name string
---@param class string
---@param key string? nil for none
---@return string
function Wire.Assign(name, class, key)
    return ("ASSIGN %s %d %d"):format(name, classNumber[class], Number(Addon.blessingDefs, key))
end

---A paladin's blessing for every class at once.
---@param name string
---@param assign table<string, string>
---@return string
function Wire.Row(name, assign)
    return "PASSIGN " .. name .. "@" .. Digits(assign)
end

---@param name string
---@param aura string? nil for none
---@return string
function Wire.Aura(name, aura)
    return ("AASSIGN %s %d"):format(name, Number(Addon.auraDefs, aura))
end

---A paladin's blessings for single players, in as many messages as it takes.
---@param name string
---@param list AddonOverride[]
---@return string[]
function Wire.Overrides(name, list)
    ---@type string[]
    local texts = {}
    local text, entries = "", 0
    for _, override in ipairs(list) do
        local entry = ("%s %d %s %d"):format(
            Packed(name),
            classNumber[override.class],
            Packed(override.player),
            Number(Addon.blessingDefs, override.key)
        )
        if entries == 0 or entries == MAX_OVERRIDES or #text + 1 + #entry > MAX_LENGTH then
            text, entries = "NASSIGN " .. entry, 0
            texts[#texts + 1] = text
        else
            text = text .. "@" .. entry
            texts[#texts] = text
        end
        entries = entries + 1
    end
    return texts
end

---@param free boolean whether anyone may change this paladin's assignments
---@param symbols number of Kings
---@return string
function Wire.Status(free, symbols)
    return ("FREEASSIGN %s | SYMCOUNT %d | COOLDOWNS:n:n:n:n"):format(free and "YES" or "NO", symbols)
end

---"<name> <number>": the name may have a space of its own, so the last word is the number.
---@param rest string
---@return string? name
---@return number number
local function NameAndNumber(rest)
    local name, number = rest:match("^(.+) (%d)$")
    return name, tonumber(number) or 0
end

-- Received texts: each reader gets what follows the message's word.
---@type table<string, fun(rest: string): table?>
local readers = {}

function readers.REQ()
    return { kind = kinds.req }
end

---@param rest string
---@return table?
function readers.CLEAR(rest)
    return { kind = kinds.clear, keepAuras = rest == "SKIP" }
end

---@param rest string
---@return table?
function readers.PPLEADER(rest)
    return { kind = kinds.leader, name = rest }
end

---@param rest string
---@return table?
function readers.SELF(rest)
    local known, assign = rest:match("^([%xn]+)@([%dn]*)$")
    if not known then return nil end
    return { kind = kinds.self, known = ReadPairs(known, blessingByNumber), assign = ReadDigits(assign or "") }
end

---@param rest string
---@return table?
function readers.ASELF(rest)
    local known, aura = rest:match("^([%xn]+)@(%d)$")
    if not known then return nil end
    return { kind = kinds.auras, known = ReadPairs(known, auraByNumber), aura = auraByNumber[tonumber(aura) or 0] }
end

---@param rest string
---@return table?
function readers.ASSIGN(rest)
    local front, number = NameAndNumber(rest)
    local name, class = NameAndNumber(front or "")
    if not name or not Addon.CLASS_ORDER[class] then return nil end
    return { kind = kinds.assign, name = name, class = Addon.CLASS_ORDER[class], key = blessingByNumber[number] }
end

---@param rest string
---@return table?
function readers.PASSIGN(rest)
    local name, assign = rest:match("^(.+)@([%dn]*)$")
    if not name then return nil end
    return { kind = kinds.passign, name = name, assign = ReadDigits(assign or "") }
end

---@param rest string
---@return table?
function readers.MASSIGN(rest)
    local name, number = NameAndNumber(rest)
    if not name then return nil end
    return { kind = kinds.massign, name = name, key = blessingByNumber[number] }
end

---@param rest string
---@return table?
function readers.AASSIGN(rest)
    local name, number = NameAndNumber(rest)
    if not name then return nil end
    return { kind = kinds.aassign, name = name, aura = auraByNumber[number] }
end

-- An entry for a blessing this client has not (Sacrifice, say) is left out: read as none, it would
-- take away the one there is.
---@param rest string
---@return table?
function readers.NASSIGN(rest)
    ---@type AddonOverride[]
    local entries = {}
    for entry in rest:gmatch("[^@]+") do
        local name, class, player, number = entry:match("^(%S+) (%d+) (%S+) (%d+)$")
        local className, id = Addon.CLASS_ORDER[tonumber(class) or 0], tonumber(number) or 0
        if name and player and className and (id == 0 or blessingByNumber[id]) then
            entries[#entries + 1] = {
                name = Unpacked(name),
                class = className,
                player = Unpacked(player),
                key = blessingByNumber[id],
            }
        end
    end
    return { kind = kinds.nassign, entries = entries }
end

---@param rest string
---@return table?
function readers.FREEASSIGN(rest)
    return { kind = kinds.status, free = rest:find("^YES") ~= nil, symbols = tonumber(rest:match("SYMCOUNT (%d+)")) }
end

---A received text as a table, or nil for one that is none of PallyPower's.
---@param text string
---@return AddonMessage?
function Wire.Decode(text)
    local word, rest = text:match("^(%u+) ?(.*)$")
    local reader = readers[word or ""]
    if not reader then return nil end
    return reader(rest or "") --[[@as AddonMessage?]]
end
