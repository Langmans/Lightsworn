-- PallyPower's messages (Core/Wire.lua): what we send is what its ParseMessage reads, and what it
-- sends we read.

describe("the PLPWR messages", function()
    local Wire, kinds
    before_each(function()
        Wire = NewClient().Addon.Wire
        kinds = Wire.kinds
    end)

    it("SELF: ranks and talents in hex, then a blessing per class", function()
        local known = { might = { rank = 7, talent = 5 }, kings = { rank = 1, talent = 0 } }
        local text = Wire.Self(known, { WARRIOR = "kings", SHAMAN = "might" })
        assert.are.equal("SELF nn7510nnnnnn@3nnnnnnn2", text)
        local message = Wire.Decode(text)
        assert.are.equal(kinds.self, message.kind)
        assert.are.same(known, message.known)
        assert.are.same({ WARRIOR = "kings", SHAMAN = "might" }, message.assign)
    end)

    it("ASELF: the auras, and the one held", function()
        local known = { devotion = { rank = 7, talent = 0 }, fire = { rank = 3, talent = 0 } }
        local text = Wire.Auras(known, "fire")
        assert.are.equal("ASELF 70nnnnnnnn30nn@6", text)
        local message = Wire.Decode(text)
        assert.are.same(known, message.known)
        assert.are.equal("fire", message.aura)
        assert.is_nil(Wire.Decode("ASELF nnnnnnnnnnnnnn@0").aura)
    end)

    it("keep the last word and number apart from a name with a space", function()
        assert.are.equal("ASSIGN Aldo Dawn 1 3", Wire.Assign("Aldo Dawn", "WARRIOR", "kings"))
        assert.are.same(
            { kind = kinds.assign, name = "Aldo Dawn", class = "WARRIOR", key = "kings" },
            Wire.Decode("ASSIGN Aldo Dawn 1 3")
        )
        assert.are.same({ kind = kinds.assign, name = "Bo", class = "MAGE" }, Wire.Decode("ASSIGN Bo 7 0"))
        assert.are.same({ kind = kinds.massign, name = "Bo Lee", key = "might" }, Wire.Decode("MASSIGN Bo Lee 2"))
        assert.are.same({ kind = kinds.aassign, name = "Bo Lee", aura = "devotion" }, Wire.Decode("AASSIGN Bo Lee 1"))
        assert.are.equal("AASSIGN Bo Lee 1", Wire.Aura("Bo Lee", "devotion"))
        assert.are.equal("AASSIGN Bo Lee 0", Wire.Aura("Bo Lee", nil))
    end)

    it("PASSIGN: a whole row", function()
        assert.are.equal("PASSIGN Bo Lee@nn1nnnnnn", Wire.Row("Bo Lee", { PRIEST = "wisdom" }))
        assert.are.same(
            { kind = kinds.passign, name = "Bo Lee", assign = { PRIEST = "wisdom" } },
            Wire.Decode("PASSIGN Bo Lee@001nnnnnn")
        )
    end)

    it("NASSIGN: five to a message, spaces as underscores, never past 255 bytes", function()
        local list = {}
        for i = 1, 6 do
            list[i] = { player = "Player " .. i, class = "ROGUE", key = i == 6 and "kings" or nil }
        end
        local texts = Wire.Overrides("Bo Lee", list)
        assert.are.equal(2, #texts)
        assert.are.equal("NASSIGN Bo_Lee 2 Player_6 3", texts[2])
        local message = Wire.Decode(texts[1])
        assert.are.equal(5, #message.entries)
        assert.are.same({ name = "Bo Lee", class = "ROGUE", player = "Player 1" }, message.entries[1])
        for i = 1, 5 do
            list[i].player = ("Verylongname%d Verylongsurname"):format(i)
        end
        for _, text in ipairs(Wire.Overrides("Verylongname Verylongsurname", list)) do
            assert.is_true(#text <= 255)
        end
    end)

    it("skip an override for a blessing this client has not, instead of reading it as none", function()
        assert.are.same({}, Wire.Decode("NASSIGN Bo 2 Al 7").entries)
        assert.are.same({}, Wire.Decode("NASSIGN Bo 12 Al 1").entries)
    end)

    it("the status line: free assign and the symbols", function()
        assert.are.equal("FREEASSIGN YES | SYMCOUNT 12 | COOLDOWNS:n:n:n:n", Wire.Status(true, 12))
        assert.are.equal("FREEASSIGN NO | SYMCOUNT 0 | COOLDOWNS:n:n:n:n", Wire.Status(false, 0))
        assert.are.same({ kind = kinds.status, free = true, symbols = 12 }, Wire.Decode(Wire.Status(true, 12)))
    end)

    it("the short ones", function()
        assert.are.same({ kind = kinds.req }, Wire.Decode("REQ"))
        assert.are.same({ kind = kinds.clear, keepAuras = false }, Wire.Decode("CLEAR"))
        assert.are.same({ kind = kinds.clear, keepAuras = true }, Wire.Decode("CLEAR SKIP"))
        assert.are.same({ kind = kinds.leader, name = "Bo Lee" }, Wire.Decode("PPLEADER Bo Lee"))
    end)

    it("give nil for anything else", function()
        for _, text in ipairs({ "", "HELLO", "ASSIGN Bo 12 1", "ASSIGN Bo", "SELF", "SELF xx@1" }) do
            assert.is_nil(Wire.Decode(text), text)
        end
    end)

    it("Era: Salvation, Light, Sanctuary and the pets' column exist there only", function()
        local era = NewClient({ era = true }).Addon.Wire
        assert.are.same({ ROGUE = "salvation", PET = "might" }, era.Decode("SELF nnnnnnnnnnnn@n4nnnnnn2").assign)
        assert.are.equal("sanctity", era.Decode("AASSIGN Bo 7").aura)
        assert.are.same({ SHAMAN = "might" }, NewClient().Addon.Wire.Decode("SELF nnnnnnnnnnnn@n4nnnnnn2").assign)
    end)
end)
