-- PallyPower's messages (Core/Wire.lua): LibPallyPowerSync's codec, set up for this client's classes,
-- blessings and auras. The format itself is the library's, and tested there.

describe("the PLPWR codec", function()
    it("Forever: the shamans ninth, and only the blessings and auras there", function()
        local Wire = NewClient().Addon.Wire
        assert.are.same({ SHAMAN = "might" }, Wire.Decode("SELF nnnnnnnnnnnn@n4nnnnnn2").assign)
        assert.are.equal("ASSIGN Bo 9 3", Wire.Assign("Bo", "SHAMAN", "kings"))
        assert.is_nil(Wire.Decode("AASSIGN Bo 7").aura)
    end)

    it("Era: Salvation, Light, Sanctuary, Sanctity and the pets' column", function()
        local Wire = NewClient({ era = true }).Addon.Wire
        assert.are.same({ ROGUE = "salvation", PET = "might" }, Wire.Decode("SELF nnnnnnnnnnnn@n4nnnnnn2").assign)
        assert.are.equal("sanctity", Wire.Decode("AASSIGN Bo 7").aura)
        assert.are.equal("AASSIGN Bo 7", Wire.Aura("Bo", "sanctity"))
    end)
end)
