-- Loaded once by busted before the spec files (see .busted). Reads the addon's .toc the way the client
-- does, every .xml in it expanded to the Lua files it names, and defines NewClient (tests/wow.lua).
-- busted runs from the repository root, so paths are relative to it.

local sh = require("tests.sh")

---The Lua files an .xml loads, in order, following <Include>s. Comments are skipped.
---@param file string
---@return string[]
local function expandXml(file)
    local text = sh.read(file):gsub("<!%-%-.-%-%->", "")
    local dir = file:match("^(.*)/") or "."
    local files = {}
    for tag, path in text:gmatch("<(%a+)%s+file=[\"']([^\"']+)[\"']") do
        local target = dir .. "/" .. path:gsub("\\", "/")
        -- The game also runs a .lua named by <Include> (LibAboutPanel's lib.xml does that).
        if tag == "Include" and not target:match("%.lua$") then
            for _, f in ipairs(expandXml(target)) do
                files[#files + 1] = f
            end
        elseif tag == "Script" or tag == "Include" then
            files[#files + 1] = target
        end
    end
    return files
end

---A .toc's load order (every file it names, .xml files expanded) and its "## Key: value" lines. The
---files between its debug markers are in the order too: each is one --@debug@ block, which only a
---`dev` client runs.
---@param name string
---@return string[] files
---@return table<string, string> metadata
local function readToc(name)
    local files, metadata = {}, {}
    for line in sh.read(name):gmatch("[^\r\n]+") do
        line = line:match("^%s*(.-)%s*$"):gsub("\\", "/")
        local key, value = line:match("^## ([^:]+):%s*(.*)$")
        if key then
            metadata[key] = value
        elseif line:match("%.xml$") then
            for _, file in ipairs(expandXml(line)) do
                files[#files + 1] = file
            end
        elseif line ~= "" and not line:match("^#") then
            files[#files + 1] = line
        end
    end
    return files, metadata
end

-- Per client, as it picks a .toc by its name's ending. These are the endings BigWigsMods/packager knows too: it takes no
-- notice of a _Forever.toc, and CurseForge would not have the addon for Forever.
TOCS = {}
-- The addon's virtual animation groups, each with the one animation in it: name -> what the client makes of it.
TEMPLATES = {}
for name, looping, type, key, u, v in
    sh.read("Modules/CombatTracker/Slides.xml"):gmatch(
        '<AnimationGroup name="(%w+)" looping="(%a+)" virtual="true">%s*<(%a+) parentKey="(%a+)" duration="1" offsetU="(%-?%d)" offsetV="(%-?%d)"/>'
    )
do
    TEMPLATES[name] = { looping = looping, type = type, key = key, offset = { tonumber(u), tonumber(v) } }
end
for client, suffix in pairs({ forever = "Camelot", era = "Vanilla" }) do
    local files, metadata = readToc("Lightwork_" .. suffix .. ".toc")
    TOCS[client] = { files = files, metadata = metadata }
end
TOC_SAVED = TOCS.forever.metadata.SavedVariables

dofile("tests/wow.lua")
