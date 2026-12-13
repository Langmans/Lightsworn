-- The translations (Locales/): each has every string, and fits where the English one does.

local sh = dofile("tests/sh.lua")

local LANGUAGES = { "deDE", "esES", "frFR", "koKR", "ruRU" }
-- "Kings" in each, and in Mexico's Spanish, which is the same file as Spain's.
local KINGS = { deDE = "Könige", esES = "Reyes", esMX = "Reyes", frFR = "Rois", koKR = "왕", ruRU = "Короли" }

---The strings of a locale file by key, and the keys in their order.
local function read(locale)
    local strings, order = {}, {}
    local text = sh.read("Locales/" .. locale .. ".lua")
    for key, value in text:gmatch('\nL%.([%u%d_]+)%s*=%s*("[^\n]*")') do
        assert.is_nil(strings[key], locale .. " has " .. key .. " twice")
        strings[key], order[#order + 1] = assert(loadstring("return " .. value))(), key
    end
    return strings, order
end

---What has to be the same in a translation, in its order: %s and its like, and the colours.
local function marks(text)
    local found = {}
    for mark in text:gmatch("%%[%d%.]*[%a%%]") do
        found[#found + 1] = mark
    end
    for colour in text:gmatch("|c%x%x%x%x%x%x%x%x") do
        found[#found + 1] = colour
    end
    local _, ends = text:gsub("|r", "")
    found[#found + 1] = ends .. " ends"
    return found
end

describe("a translation", function()
    local english, order = read("enUS")

    it("has every string and no others, with the same placeholders and colours in the same order", function()
        assert.is_true(#order > 350)
        for _, locale in ipairs(LANGUAGES) do
            local strings = read(locale)
            for _, key in ipairs(order) do
                assert.is_string(strings[key], locale .. " lacks " .. key)
                assert.are.same(marks(english[key]), marks(strings[key]), locale .. " " .. key)
            end
            for key in pairs(strings) do
                assert.is_string(english[key], locale .. " has " .. key .. ", which is gone")
            end
        end
    end)

    it("is what the addon speaks on a client in that language, and English on any other", function()
        for locale, kings in pairs(KINGS) do
            for _, era in ipairs({ false, true }) do
                local client = NewClient({ locale = locale, era = era }):login()
                assert.are.equal(kings, client.Addon.BlessingName("kings"), locale)
                client:group({ { name = "Wyn", class = "WARRIOR" } }):slash("")
                assert.is_true(client.Addon.window.frame.shown)
                assert.are.same({}, client.errors)
            end
        end
        assert.are.equal("Kings", NewClient({ locale = "itIT" }):login().Addon.BlessingName("kings"))
        assert.are.equal("Kings", NewClient():login().Addon.BlessingName("kings"))
    end)
end)
