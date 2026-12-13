-- The game side without the frames: the group and its buffs (Core/Roster.lua, Core/Buffs.lua), your
-- own spells (Core/Spells.lua), talking to PallyPower (Core/Comm.lua) and editing (Core/Edit.lua).

local ME = "Aldo Dawn"
local STATUS = "FREEASSIGN YES | SYMCOUNT 10 | COOLDOWNS:n:n:n:n"
local STATUS_NOT_FREE = "FREEASSIGN NO | SYMCOUNT 10 | COOLDOWNS:n:n:n:n"

local function bo(fields)
    local member = { name = "Bo", surname = "Lee", class = "PALADIN" }
    for key, value in pairs(fields or {}) do
        member[key] = value
    end
    return member
end

local function war(fields)
    local member = { name = "Wyn", class = "WARRIOR" }
    for key, value in pairs(fields or {}) do
        member[key] = value
    end
    return member
end

describe("talking to the group", function()
    local client, Addon
    before_each(function()
        client = NewClient():login()
        Addon = client.Addon
    end)

    it("registers the prefixes and says nothing while alone", function()
        assert.is_true(client.prefixes.PLPWR and client.prefixes.BigWigs and client.prefixes.D5)
        assert.are.same({}, client:takeSent())
    end)

    it("says what you can give and asks the rest, two seconds after joining", function()
        client:group({ bo() })
        assert.are.equal(0, #client.sent)
        assert.are.same({ "SELF 101010nnnnnn@nnnnnnnnn", "ASELF 10nnnnnnnnnnnn@0", STATUS, "REQ" }, client:takeSent())
        client:group({ bo(), war() })
        assert.are.same({}, client:takeSent(), "still the same group")
    end)

    it("has free assign on in a party, not in a raid or a group the game made, and says so", function()
        Addon.db.profile.soloAssign = false
        client:group({ bo() }):takeSent()
        client:receive("Bo Lee", "ASSIGN Aldo Dawn 1 2")
        assert.are.equal("might", Addon.me.assign.WARRIOR, "Bo is no leader")
        client:group({ bo() }, true):advance(1)
        assert.are.same({ STATUS_NOT_FREE }, client:takeSent())
        client:receive("Bo Lee", "ASSIGN Aldo Dawn 1 1")
        assert.are.equal("might", Addon.me.assign.WARRIOR)
        client:group({ bo() }):advance(1)
        assert.are.same({ STATUS }, client:takeSent())
        client.instanceGroup = true
        client:fire("GROUP_ROSTER_UPDATE"):advance(1)
        assert.are.same({ STATUS_NOT_FREE }, client:takeSent())
    end)

    it("has free assign on always, or never, when the settings say so", function()
        Addon.db.profile.freeMode = "always"
        client:group({ bo() }, true)
        assert.are.equal(STATUS, client:takeSent()[3])
        client = NewClient():login()
        client.Addon.db.profile.freeMode = "never"
        client:group({ bo() })
        assert.are.equal(STATUS_NOT_FREE, client:takeSent()[3])
    end)

    it("uses the group's own channel", function()
        client:group({ bo() })
        client:advance(3)
        assert.are.equal("PARTY", client.sent[1][3])
        client:group({ bo() }, true)
        client:takeSent()
        client:receive("Bo Lee", "REQ", "RAID")
        client:advance(3)
        assert.are.equal("RAID", client.sent[1][3])
        client:takeSent()
        client.instanceGroup = true
        client:receive("Bo Lee", "REQ", "INSTANCE_CHAT")
        client:advance(3)
        assert.are.equal("INSTANCE_CHAT", client.sent[1][3])
    end)

    it("answers a burst of questions once", function()
        client:group({ bo(), war() }):takeSent()
        client:receive("Bo Lee", "REQ"):receive("Wyn", "REQ")
        assert.are.equal(3, #client:takeSent())
    end)

    it("learns the others' rows, also by first name or with the realm on it", function()
        client:group({ bo() })
        client:receive("Bo Lee", "SELF 607010nnnnnn@3nnnnnnnn")
        assert.are.equal("kings", Addon.plan.paladins["Bo Lee"].assign.WARRIOR)
        client:receive("Bo", "SELF 607010nnnnnn@2nnnnnnnn")
        assert.are.equal("might", Addon.plan.paladins["Bo Lee"].assign.WARRIOR)
        client:receive("Bo Lee-Doomhowl", "SELF 607010nnnnnn@1nnnnnnnn")
        assert.are.equal("wisdom", Addon.plan.paladins["Bo Lee"].assign.WARRIOR)
    end)

    it("ignores strangers, itself, other prefixes, hidden texts and a paladin who isn't here", function()
        client:group({ bo({ leader = true }), bo({ surname = "Other" }) })
        client:receive("Zed", "SELF 607010nnnnnn@3nnnnnnnn")
        client:receive("Bo", "SELF 607010nnnnnn@3nnnnnnnn")
        client:receive(ME, "ASSIGN Aldo Dawn 1 3")
        client:receive("Bo Lee", "ASSIGN Aldo Dawn 1 3", "PARTY", "OTHER")
        client:receive("Bo Lee", SECRET)
        client:receive("Bo Lee", "hello")
        client:receive("Bo Lee", "ASSIGN Zed 1 3")
        assert.are.same({ ME }, Addon.plan:Names())
        assert.are.same({}, Addon.plan.paladins[ME].assign)
    end)

    it("takes an edit of your row from the leader and keeps it for the next session", function()
        Addon.db.profile.freeMode = "never"
        client.units.player.leader = false
        client:group({ bo({ leader = true }), war() })
        client:receive("Wyn", "ASSIGN Aldo Dawn 1 3")
        assert.is_nil(Addon.plan.paladins[ME].assign.WARRIOR)
        client:receive("Bo Lee", "ASSIGN Aldo Dawn 1 3")
        client:receive("Bo Lee", "AASSIGN Aldo Dawn 1")
        client:receive("Bo Lee", "NASSIGN Aldo_Dawn 1 Wyn 2")
        client:logout()
        client = NewClient({ saved = Saved() }):login()
        client:group({ bo(), war() })
        local sent = client:takeSent()
        assert.are.equal("SELF 101010nnnnnn@3nnnnnnnn", sent[1])
        assert.are.equal("ASELF 10nnnnnnnnnnnn@1", sent[2])
        assert.are.equal("NASSIGN Aldo_Dawn 1 Wyn 2", sent[4])
    end)

    it("holds its messages until the game lets them through again", function()
        client:group({ bo() }):takeSent()
        client.chatLocked = true
        Addon:SetBlessing(ME, "WARRIOR", "kings")
        assert.are.same({}, client:takeSent())
        client:fire("ADDON_RESTRICTION_STATE_CHANGED")
        assert.are.same({}, client:takeSent(), "not yet")
        client.chatLocked = false
        client:fire("ADDON_RESTRICTION_STATE_CHANGED")
        assert.are.same({ "ASSIGN Aldo Dawn 1 3" }, client:takeSent())
    end)

    it("fires the public messages", function()
        local seen = {}
        local listener = {}
        LibStub("AceEvent-3.0"):Embed(listener)
        for _, message in pairs(Addon.messages) do
            listener:RegisterMessage(message, function(name)
                seen[name] = true
            end)
        end
        Addon:SetBlessing(ME, "WARRIOR", "kings")
        client:advance(1)
        assert.are.same({ LIGHTSWORN_PLAN_CHANGED = true, LIGHTSWORN_COVERAGE_CHANGED = true }, seen)
    end)

    it("a player of another class only listens and asks", function()
        client = NewClient({ class = "MAGE" }):login()
        client:group({ bo() })
        assert.are.same({ "REQ" }, client:takeSent())
        client:receive("Bo Lee", "SELF 607010nnnnnn@3nnnnnnnn")
        assert.are.same({ "Bo Lee" }, client.Addon.plan:Names())
        client:receive("Bo Lee", "REQ")
        assert.are.same({}, client:takeSent())
    end)
end)

describe("the group and its buffs", function()
    local client, Addon
    before_each(function()
        client = NewClient():login()
        Addon = client.Addon
        Addon:SetBlessing(ME, "WARRIOR", "kings")
    end)
    local function cell()
        return Addon.coverage.byClass.WARRIOR.cells.kings
    end

    it("count who has the blessing", function()
        client:group({ war(), war({ name = "Xan", level = 20 }) })
        assert.are.equal("missing", cell().status)
        client:buff("party1", 20217, 600)
        assert.are.equal("some", cell().status)
        client:buff("party2", 25898, 0)
        assert.are.equal("good", cell().status)
    end)

    it("notice a buff running out and a death without an event", function()
        client:group({ war() }):buff("party1", 20217, 8)
        assert.are.equal(1, cell().have)
        client:advance(12)
        assert.are.equal(0, cell().have)
        client:buff("party1", 20217, 600)
        client.units.party1.dead = true
        client.units.party1.buffs = {}
        client:advance(6)
        assert.are.equal(0, cell().total)
        client.units.party1.dead = false
        client:advance(6)
        assert.are.equal("missing", cell().status)
    end)

    it("keep the last buffs they could read of one hidden or out of sight", function()
        client:group({ war() }):buff("party1", 20217, 600)
        client.units.party1.hidden = true
        client:fire("UNIT_AURA", "party1"):advance(0.5)
        assert.are.equal(1, cell().have)
        client.units.party1.hidden = false
        client.units.party1.away = true
        client.units.party1.buffs = {}
        client:fire("UNIT_AURA", "party1"):advance(6)
        assert.are.equal(1, cell().have)
        client.units.party1.away = false
        client:advance(6)
        assert.are.equal(0, cell().have, "read again once in sight")
    end)

    it("don't know the buffs of one never read", function()
        client:group({ war({ hidden = true, buffs = { [20217] = 0 } }) })
        assert.are.equal("unknown", cell().status)
        client:fire("UNIT_AURA", "nameplate1")
    end)

    it("read a newcomer again whose name or class the client doesn't have yet", function()
        client:group({ war({ name = "Unknown" }), { name = "Yro" } })
        assert.are.equal(1, #Addon.members)
        client.units.party1.name, client.units.party2.class = "Wyn", "MAGE"
        client:advance(2)
        assert.are.equal(3, #Addon.members)
    end)

    it("keep a paladin whose name the client forgot for a moment", function()
        client:group({ bo(), war() }):receive("Bo Lee", "SELF 607010nnnnnn@3nnnnnnnn")
        client.units.party1.name = "Unknown"
        client:fire("GROUP_ROSTER_UPDATE"):advance(0.5)
        client.units.party1.name = "Bo"
        client:advance(2)
        assert.are.equal("kings", Addon.plan.paladins["Bo Lee"].assign.WARRIOR)
    end)

    it("forget a paladin who left", function()
        client:group({ bo(), war() }):receive("Bo Lee", "SELF 607010nnnnnn@3nnnnnnnn")
        client:group({ war() })
        assert.are.same({ ME }, Addon.plan:Names())
    end)

    it("Era: pets have a row, players from elsewhere their realm", function()
        client = NewClient({ era = true }):login()
        client.units.partypet1 = nil
        client:group({ { name = "Hal", surname = "Pagle", class = "HUNTER" } })
        client.units.partypet1 = { name = "Cat", class = "WARRIOR", level = 60 }
        client.units.pet = { name = "Dog", class = "WARRIOR", level = 60 }
        client:fire("UNIT_PET", "party1"):advance(1)
        assert.are.equal(2, client.Addon.coverage.byClass.PET.count)
        assert.is_table(client.Addon.memberByName["Hal-Pagle"])
        assert.is_table(client.Addon.memberByName["Cat (Hal-Pagle)"])
        client:group({ { name = "Hal", class = "HUNTER" } }, true)
        client.units.raidpet2 = { name = "Cat", class = "WARRIOR", level = 60 }
        client:fire("UNIT_PET", "raid2"):advance(1)
        assert.is_table(client.Addon.memberByName["Cat (Hal)"])
    end)
end)

describe("your own spells", function()
    it("know the highest rank, and tell the group when it changes", function()
        local client = NewClient({ known = { 19740, 19834, 7294 } }):login()
        client:group({ bo() })
        assert.are.equal("SELF nn20nnnnnnnn@nnnnnnnnn", client:takeSent()[1])
        client:fire("SPELLS_CHANGED")
        assert.are.same({}, client:takeSent(), "nothing new")
        client.known[20217] = true
        client:fire("SPELLS_CHANGED")
        assert.are.equal("SELF nn2010nnnnnn@nnnnnnnnn", client:takeSent()[1])
    end)

    it("cast the highest rank the player's level allows, or the greater one with a symbol", function()
        local client = NewClient({ known = { 19740, 19834, 19835, 25782, 20217 } }):login()
        local Addon = client.Addon
        local might = Addon.blessings.might
        assert.are.equal("Blessing of Might(Rank 3)", Addon:CastFor(might, { level = 60 }))
        assert.are.equal("Blessing of Might(Rank 2)", Addon:CastFor(might, { level = 11 }))
        assert.are.equal("Blessing of Might(Rank 3)", Addon:CastFor(might, { level = -1 }), "level not shown")
        assert.are.equal("Blessing of Kings", Addon:CastFor(Addon.blessings.kings, { level = 60 }))
        assert.is_nil(Addon:CastFor(Addon.blessings.kings, { level = 5 }))
        assert.are.equal("Greater Blessing of Might(Rank 1)", Addon:CastFor(might, { level = 60 }, true))
        assert.is_truthy(Addon:CastFor(might, { level = 42 }, true))
        assert.is_truthy(Addon:CastFor(might, { level = -1 }, true))
        assert.is_nil(Addon:CastFor(might, { level = 41 }, true), "too low for it")
        assert.is_nil(Addon:CastFor(Addon.blessings.kings, { level = 60 }, true))
        client.symbols = 0
        client:fire("BAG_UPDATE_DELAYED")
        assert.is_nil(Addon:CastFor(might, { level = 60 }, true))
    end)

    it("Era: count the talents that improve them", function()
        local client = NewClient({ era = true }):login()
        client.talents = { ["Improved Blessing of Might"] = 5, ["Improved Devotion Aura"] = 2 }
        client:fire("CHARACTER_POINTS_CHANGED")
        local me = client.Addon.me
        assert.are.equal(5, me.known.might.talent)
        assert.are.equal(0, me.known.wisdom.talent)
        assert.are.equal(2, me.auras.devotion.talent)
    end)
end)

describe("editing", function()
    local client, Addon
    local BO = "Bo Lee"
    before_each(function()
        client = NewClient({ known = { 19740, 19742, 20217, 465, 7294 } }):login()
        Addon = client.Addon
        client:group({ bo(), war() })
        client:receive(BO, "SELF nn7010nnnnnn@nnnnnnnnn"):receive(BO, "ASELF 70nnnnnnnnnnnn@0")
        client:takeSent()
    end)
    local function demote()
        client.units.player.leader = false
        client:fire("PARTY_LEADER_CHANGED"):advance(1)
    end

    it("is allowed for yourself, for everyone as leader or assistant, and for free assign", function()
        assert.is_true(Addon:CanEdit(ME))
        assert.is_true(Addon:CanEdit(BO))
        demote()
        assert.is_true(Addon:CanEdit(ME))
        assert.is_false(Addon:CanEdit(BO))
        assert.is_false(Addon:SetBlessing(BO, "WARRIOR", "might"))
        client:receive(BO, "FREEASSIGN YES | SYMCOUNT 0 | COOLDOWNS:n:n:n:n")
        assert.is_true(Addon:CanEdit(BO))
        client:receive(BO, "FREEASSIGN NO | SYMCOUNT 0 | COOLDOWNS:n:n:n:n")
        client.units.player.assistant = true
        client:fire("GROUP_ROSTER_UPDATE"):advance(1)
        assert.is_true(Addon:CanEdit(BO))
        client.instanceGroup = true
        assert.is_false(Addon:CanEdit(BO), "a battleground or finder group")
    end)

    it("gives a blessing and tells the group; not one the paladin doesn't know", function()
        assert.is_true(Addon:SetBlessing(BO, "WARRIOR", "might"))
        assert.is_false(Addon:SetBlessing(BO, "WARRIOR", "wisdom"))
        assert.are.same({ "ASSIGN Bo Lee 1 2" }, client:takeSent())
    end)

    it("two paladins swap when one takes the other's cell", function()
        Addon:SetBlessing(ME, "WARRIOR", "kings")
        Addon:SetBlessing(BO, "WARRIOR", "might")
        Addon:SetBlessing(ME, "WARRIOR", "might")
        assert.are.equal("might", Addon.me.assign.WARRIOR)
        assert.are.equal("kings", Addon.plan.paladins[BO].assign.WARRIOR)
        Addon:SetBlessing(ME, "WARRIOR", "wisdom")
        Addon:SetBlessing(ME, "WARRIOR", "kings")
        assert.is_nil(Addon.plan.paladins[BO].assign.WARRIOR, "Bo can't give the Wisdom in return")
    end)

    it("the wheel goes through the paladins who can, and nobody", function()
        local function holder()
            return Addon.coverage.byClass.WARRIOR.cells.might.paladins[1]
        end
        local seen = {}
        for i = 1, 4 do
            Addon:CycleBlessing("WARRIOR", "might", 1)
            client:advance(0.5)
            seen[i] = holder() or "nobody"
        end
        assert.are.same({ ME, BO, "nobody", ME }, seen)
        Addon:CycleBlessing("WARRIOR", "might", -1)
        client:advance(0.5)
        assert.is_nil(holder())
        Addon:SetBlessing(BO, "WARRIOR", "might")
        Addon:ClearCell("WARRIOR", "might")
        assert.is_nil(Addon.plan.paladins[BO].assign.WARRIOR)
    end)

    it("gives one player something else, and takes it back", function()
        local wyn = Addon.memberByName.Wyn
        Addon:SetBlessing(ME, "WARRIOR", "kings")
        client:takeSent()
        assert.is_true(Addon:SetOverride(ME, wyn, "might"))
        assert.are.same({ "NASSIGN Aldo_Dawn 1 Wyn 2" }, client:takeSent())
        assert.are.equal("might", Addon.plan.BlessingFor(Addon.me, wyn))
        Addon:SetOverride(ME, wyn, "kings")
        assert.are.same({ "NASSIGN Aldo_Dawn 1 Wyn 0" }, client:takeSent(), "what the class gets is no exception")
        assert.is_false(Addon:SetOverride(BO, wyn, "wisdom"))
    end)

    it("picks an aura, and the wheel the next one they know", function()
        assert.is_true(Addon:SetAura(BO, "devotion"))
        assert.is_false(Addon:SetAura(BO, "fire"))
        Addon:CycleAura(ME, 1)
        assert.are.equal("devotion", Addon.me.aura)
        Addon:CycleAura(ME, 1)
        assert.are.equal("retribution", Addon.me.aura)
        Addon:CycleAura(ME, 1)
        assert.is_nil(Addon.me.aura)
        assert.are.equal("AASSIGN Bo Lee 1", client:takeSent()[1])
    end)

    it("hands everything out, and takes it all away", function()
        client:spec("Wyn", 11650)
        Addon:AutoAssignAll()
        local sent = client:takeSent()
        assert.are.equal("kings", Addon.me.assign.WARRIOR)
        assert.are.equal("might", Addon.plan.paladins[BO].assign.WARRIOR, "the higher rank")
        assert.are.equal("devotion", Addon.plan.paladins[BO].aura)
        assert.are.equal("retribution", Addon.me.aura)
        assert.are.equal(4, #sent)
        Addon:SetOverride(ME, Addon.memberByName.Wyn, "wisdom")
        client:takeSent()
        Addon:ClearAll()
        assert.are.same({}, Addon.me.assign)
        assert.are.same({}, Addon.me.overrides)
        assert.is_nil(Addon.me.aura)
        assert.are.equal(5, #client:takeSent())
    end)

    it("gives a feral druid Might when the group's addons say they are one", function()
        client:group({ { name = "Fay", class = "DRUID" }, { name = "Tre", class = "DRUID" } })
        client:spec("Fay", 11347):spec("Tre", 11340):spec("Zed", 11347)
        Addon:AutoAssignAll()
        assert.are.equal("wisdom", Addon.me.assign.DRUID)
        assert.are.same({ Fay = "might" }, Addon.me.overrides)
    end)

    it("gives the whole class Might when all of it hits things", function()
        client:group({ { name = "Fay", class = "DRUID" }, { name = "Tre", class = "DRUID" } })
        client:spec("Fay", 11347):spec("Tre", 11347)
        Addon:AutoAssignAll()
        assert.are.equal("might", Addon.me.assign.DRUID)
        assert.are.same({}, Addon.me.overrides)
        assert.are.equal("wisdom", Addon.me.assign.PRIEST)
    end)

    it("says so when there is nobody to assign", function()
        client = NewClient({ class = "MAGE" }):login()
        client.Addon:AutoAssignAll()
        assert.is_true(client:printedContains("no paladin"))
    end)
end)
