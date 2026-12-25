-- The only paladin of a group gives everything without a click (Core/Solo.lua).

local ME = "Aldo Dawn"
local MIGHT, WISDOM, KINGS, DEVOTION, RETRIBUTION = 19740, 19742, 20217, 465, 7294
local FERAL, RESTORATION = 11347, 1

describe("the only paladin", function()
    local client, Addon

    local function player(name, class)
        return { name = name, surname = "Far", class = class }
    end
    local function bo()
        return { name = "Bo", surname = "Lee", class = "PALADIN" }
    end
    local function start(opts)
        client = NewClient(opts or { known = { MIGHT, WISDOM, KINGS, DEVOTION, RETRIBUTION } }):login()
        Addon = client.Addon
    end
    ---What you give these classes, "-" for nothing.
    local function given(...)
        local out = {}
        for index, class in ipairs({ ... }) do
            out[index] = Addon.me.assign[class] or "-"
        end
        return table.concat(out, " ")
    end

    before_each(function()
        start()
    end)

    it("gives every class its best and an aura, and tells the group", function()
        assert.are.equal("-", given("WARRIOR"), "nothing while alone")
        client:group({ player("Wyn", "WARRIOR"), player("Pia", "PRIEST") })
        assert.are.equal("kings wisdom might", given("WARRIOR", "PRIEST", "ROGUE"))
        assert.are.equal("devotion", Addon.me.aura)
        assert.is_true(#client:takeSent() > 0)
        client:group({ player("Wyn", "WARRIOR"), player("Pia", "PRIEST"), player("Moe", "MAGE") })
        assert.are.same({}, client:takeSent(), "nothing new to tell")
        assert.are.same({}, client.errors)
    end)

    it("does nothing with another paladin, until they leave", function()
        client:group({ bo(), player("Wyn", "WARRIOR") })
        assert.are.equal("-", given("WARRIOR"))
        Addon:SetBlessing(ME, "WARRIOR", "might")
        client:group({ player("Wyn", "WARRIOR") })
        assert.are.equal("kings", given("WARRIOR"), "might was for the two of you")
    end)

    it("does nothing for who is no paladin, or knows no blessing yet", function()
        start({ class = "MAGE" })
        client:group({ player("Wyn", "WARRIOR") })
        assert.are.same({}, client.errors)
        start({ known = {} })
        Addon.me.assign.WARRIOR = "might"
        client:group({ player("Wyn", "WARRIOR") })
        assert.are.equal("might", given("WARRIOR"))
    end)

    it("keeps what you chose, in the next group and after a restart too", function()
        client:group({ player("Wyn", "WARRIOR") })
        Addon:SetBlessing(ME, "WARRIOR", "might")
        Addon:SetAura(ME, "retribution")
        client:group({ player("Wyn", "WARRIOR"), player("Pia", "PRIEST") })
        assert.are.equal("might wisdom", given("WARRIOR", "PRIEST"))
        client:group({})
        client:group({ player("Wyn", "WARRIOR") })
        assert.are.equal("might", given("WARRIOR"))
        client:logout()
        client = NewClient({ saved = Saved(), known = { MIGHT, WISDOM, KINGS, DEVOTION, RETRIBUTION } }):login()
        Addon = client.Addon
        client:group({ player("Wyn", "WARRIOR") })
        assert.are.equal("might", given("WARRIOR"))
        assert.are.equal("retribution", Addon.me.aura)
    end)

    it("gives what you chose only while you know it", function()
        client:group({ player("Wyn", "WARRIOR") })
        Addon:SetBlessing(ME, "WARRIOR", "might")
        Addon:SetAura(ME, "retribution")
        client.known[MIGHT], client.known[RETRIBUTION] = nil, nil
        client:fire("SPELLS_CHANGED"):advance(2)
        assert.are.equal("kings", given("WARRIOR"))
        assert.are.equal("devotion", Addon.me.aura)
    end)

    it("leaves empty what you emptied, for as long as you are in that group", function()
        client:group({ player("Wyn", "WARRIOR") })
        Addon:SetBlessing(ME, "WARRIOR", nil)
        Addon:SetAura(ME, nil)
        client:group({ player("Wyn", "WARRIOR"), player("Pia", "PRIEST") })
        assert.are.equal("- wisdom", given("WARRIOR", "PRIEST"))
        assert.is_nil(Addon.me.aura)
        client:group({})
        client:group({ player("Wyn", "WARRIOR") })
        assert.are.equal("kings", given("WARRIOR"))
        assert.are.equal("devotion", Addon.me.aura)
    end)

    it("takes what you emptied while alone for nothing", function()
        Addon:SetBlessing(ME, "WARRIOR", "might")
        Addon:SetBlessing(ME, "PRIEST", "kings")
        Addon:SetBlessing(ME, "WARRIOR", nil)
        client:group({ player("Wyn", "WARRIOR") })
        assert.are.equal("kings kings", given("WARRIOR", "PRIEST"))
    end)

    it("starts over at Auto-assign", function()
        client:group({ player("Wyn", "WARRIOR") })
        Addon:SetBlessing(ME, "WARRIOR", "might")
        Addon:AutoAssignAll()
        client:group({ player("Wyn", "WARRIOR"), player("Pia", "PRIEST") })
        assert.are.equal("kings", given("WARRIOR"))
    end)

    it("leaves a loaded setup as it is", function()
        client:group({ player("Wyn", "WARRIOR") })
        Addon:SetBlessing(ME, "WARRIOR", "might")
        Addon:SaveSetup("Raid")
        Addon:AutoAssignAll()
        Addon:LoadSetup("Raid")
        client:group({ player("Wyn", "WARRIOR"), player("Pia", "PRIEST") })
        assert.are.equal("might", given("WARRIOR"))
    end)

    it("leaves what the group's leader gave you", function()
        client.units.player.leader = false
        client:group({ { name = "Wyn", surname = "Far", class = "WARRIOR", leader = true } })
        client:receive("Wyn Far", "ASSIGN Aldo Dawn 1 2")
        local told = given("WARRIOR")
        assert.are_not.equal("kings", told)
        client:group({ { name = "Wyn", surname = "Far", class = "WARRIOR", leader = true }, player("Pia", "PRIEST") })
        assert.are.equal(told, given("WARRIOR"))
        client:receive("Wyn Far", "AASSIGN Aldo Dawn 2"):group({})
        client:group({ player("Wyn", "WARRIOR") })
        assert.are.equal("kings", given("WARRIOR"), "that was for their group")
    end)

    it("waits until the client knows the whole group", function()
        Addon:SetBlessing(ME, "WARRIOR", "might")
        local count = GetNumGroupMembers
        client:group({ bo(), player("Wyn", "WARRIOR") })
        Addon:SetBlessing(ME, "PRIEST", "kings")
        local paladin = client.units.party1
        client.units.party1 = nil
        _G.GetNumGroupMembers = function()
            return 3
        end
        client:fire("GROUP_ROSTER_UPDATE"):advance(0.5)
        assert.are.equal("kings", given("PRIEST"))
        client.units.party1, _G.GetNumGroupMembers = paladin, count
        client:advance(2)
        assert.are.equal("kings", given("PRIEST"))
        assert.is_not_nil(Addon.memberByName["Bo Lee"], "looked again by itself")
    end)

    it("keeps the aura that is on", function()
        client:buff("player", RETRIBUTION, 0):advance(1)
        client:group({ player("Wyn", "WARRIOR") })
        assert.are.equal("retribution", Addon.me.aura)
    end)

    it("keeps the aura that is on at Auto-assign too, but for the one in the options", function()
        client:buff("player", RETRIBUTION, 0):advance(1)
        Addon:ClearAll()
        Addon:AutoAssignAll()
        assert.are.equal("retribution", Addon.me.aura, "alone")
        client:group({ player("Wyn", "WARRIOR") })
        Addon:AutoAssignAll()
        assert.are.equal("retribution", Addon.me.aura, "in a group")
        Addon.db.profile.wishes.aura = "devotion"
        Addon:AutoAssignAll()
        assert.are.equal("devotion", Addon.me.aura, "the options")
        Addon.db.profile.wishes.aura = nil
        client:group({ bo(), player("Wyn", "WARRIOR") })
        Addon:AutoAssignAll()
        assert.are.equal("devotion", Addon.me.aura, "shared out with another paladin")
        assert.are.same({}, client.errors)
    end)

    it("gives nobody a blessing of their own without that option, and takes back what it gave", function()
        client:group({ player("Dee", "DRUID"), player("Dan", "DRUID") })
        client:spec("Dee Far", FERAL)
        Addon:SetOverride(ME, Addon.memberByName["Dan Far"], "kings")
        Addon.db.profile.wishes.single = false
        Addon:ApplySettings()
        assert.are.same({ ["Dan Far"] = "kings" }, Addon.me.overrides, "yours stay")
        Addon.db.profile.wishes.single = true
        Addon:ApplySettings()
        assert.are.same({ ["Dan Far"] = "kings", ["Dee Far"] = "might" }, Addon.me.overrides)
    end)

    it("gives a player what they always get at once, in the next group too, also over your own choice", function()
        client:group({ player("Wyn", "WARRIOR") })
        Addon:SetOverride(ME, Addon.memberByName["Wyn Far"], "wisdom")
        local best = given("WARRIOR")
        Addon:SetWish("Wyn Far", best ~= "kings" and "kings" or "might")
        local wish = Addon.db.profile.wishes.players["Wyn Far"]
        assert.are.same({ ["Wyn Far"] = wish }, Addon.me.overrides)
        client:group({})
        client:group({ player("Wyn", "WARRIOR"), player("Ann", "WARRIOR") })
        assert.are.same({ ["Wyn Far"] = wish }, Addon.me.overrides)
        Addon:SetWish("Wyn Far", nil)
        assert.are.same({}, Addon.me.overrides)
        assert.are.same({}, client.errors)
    end)

    it("keeps what you gave a player by hand while there was another paladin", function()
        client:group({ player("Dee", "DRUID"), player("Dot", "DRUID") })
        client:spec("Dee Far", FERAL)
        assert.are.same({ ["Dee Far"] = "might" }, Addon.me.overrides, "filled in by itself")
        client:group({ bo(), player("Dee", "DRUID"), player("Dot", "DRUID") })
        Addon:SetOverride(ME, Addon.memberByName["Dee Far"], "kings")
        client:group({ player("Dee", "DRUID"), player("Dot", "DRUID") })
        assert.are.same({ ["Dee Far"] = "kings" }, Addon.me.overrides)
    end)

    it("gives who hits things Might, until you say otherwise", function()
        client:group({ player("Dee", "DRUID"), player("Dot", "DRUID"), player("Dan", "DRUID") })
        client:spec("Dee Far", FERAL)
        assert.are.equal("wisdom", given("DRUID"))
        assert.are.same({ ["Dee Far"] = "might" }, Addon.me.overrides)
        client:spec("Dee Far", RESTORATION):spec("Dot Far", FERAL)
        assert.are.same({ ["Dot Far"] = "might" }, Addon.me.overrides)
        Addon:SetOverride(ME, Addon.memberByName["Dot Far"], nil)
        Addon:SetOverride(ME, Addon.memberByName["Dan Far"], "kings")
        client:spec("Dan Far", FERAL)
        assert.are.same({ ["Dan Far"] = "kings" }, Addon.me.overrides)
        client:group({})
        client:group({ player("Dot", "DRUID"), player("Dan", "DRUID"), player("Dee", "DRUID") })
        assert.are.same({ ["Dan Far"] = "kings", ["Dot Far"] = "might" }, Addon.me.overrides)
    end)

    it("does it by hand with the option off", function()
        Addon.db.profile.soloAssign = false
        client:group({ player("Wyn", "WARRIOR") })
        assert.are.equal("-", given("WARRIOR"))
        Addon.db.profile.soloAssign = true
        Addon:ApplySettings()
        assert.are.equal("kings", given("WARRIOR"))
    end)

    describe("in a group the game made, with other paladins", function()
        local BO = "Bo Lee"
        local WAIT = 8 -- longer than your turn takes to come

        local function wyn()
            return player("Wyn", "WARRIOR")
        end
        before_each(function()
            client.instanceGroup = true
            client:group({ bo(), wyn(), player("Pia", "PRIEST") }, true)
        end)

        it("gives each class the best nobody else gives, once the others have spoken", function()
            client:receive(BO, "SELF 707070nnnnnn@3nnnnnnnn")
            assert.are.equal("-", given("WARRIOR"), "not yet")
            client:advance(WAIT)
            assert.are.equal("might wisdom", given("WARRIOR", "PRIEST"))
            assert.are.equal("kings", Addon.plan.paladins[BO].assign.WARRIOR, "theirs is theirs")
            client:takeSent()
            client:advance(WAIT)
            assert.are.same({}, client:takeSent(), "nothing new to tell")
            assert.are.same({}, client.errors)
        end)

        it("moves along when somebody else takes it, stops, or leaves", function()
            client:advance(WAIT)
            assert.are.equal("kings", given("WARRIOR"))
            client:receive(BO, "SELF 707070nnnnnn@3nnnnnnnn"):advance(WAIT)
            assert.are.equal("might", given("WARRIOR"))
            client:receive(BO, "SELF 707070nnnnnn@2nnnnnnnn"):advance(WAIT)
            assert.are.equal("kings", given("WARRIOR"))
            client:receive(BO, "SELF 707070nnnnnn@3nnnnnnnn"):advance(WAIT)
            client:group({ wyn() }, true)
            assert.are.equal("kings", given("WARRIOR"), "at once as the only one")
        end)

        it("keeps what you choose here, also before your turn, but not for the next group", function()
            Addon:SetBlessing(ME, "WARRIOR", "might")
            client:receive(BO, "SELF 707070nnnnnn@2nnnnnnnn"):advance(WAIT)
            assert.are.equal("might", given("WARRIOR"))
            Addon:SetBlessing(ME, "PRIEST", nil)
            client:group({ bo(), wyn(), player("Pia", "PRIEST"), player("Moe", "MAGE") }, true):advance(WAIT)
            assert.are.equal("might -", given("WARRIOR", "PRIEST"))
            client.instanceGroup = false
            client:group({ wyn() })
            assert.are.equal("kings wisdom", given("WARRIOR", "PRIEST"))
        end)

        it("gives what you chose as the only paladin, unless somebody else does", function()
            client.instanceGroup = false
            client:group({ wyn() })
            Addon:SetBlessing(ME, "WARRIOR", "might")
            client.instanceGroup = true
            client:group({ bo(), wyn() }, true):advance(WAIT)
            assert.are.equal("might", given("WARRIOR"))
            client:receive(BO, "SELF 707070nnnnnn@2nnnnnnnn"):advance(WAIT)
            assert.are.equal("kings", given("WARRIOR"))
        end)

        it("takes another aura than who is in your raid group", function()
            client:receive(BO, "ASELF 1010nnnnnnnnnn@1"):advance(WAIT)
            assert.are.equal("retribution", Addon.me.aura)
            Addon:SetAura(ME, "devotion")
            client:advance(WAIT)
            assert.are.equal("devotion", Addon.me.aura, "your choice")
        end)

        it("takes another aura than a paladin without an addon runs, and moves along", function()
            client.units.raid3.sources = { [KINGS] = "raid2" }
            client:buff("raid3", KINGS, 600):advance(WAIT)
            assert.are.equal("devotion", Addon.me.aura)
            client.units.raid2.sources = { [DEVOTION] = "raid2", [RETRIBUTION] = "raid2" }
            client:buff("raid2", DEVOTION, 0):advance(WAIT)
            assert.are.equal("retribution", Addon.me.aura)
            client:buff("raid2", DEVOTION, nil):buff("raid2", RETRIBUTION, 0):advance(WAIT)
            assert.are.equal("devotion", Addon.me.aura)
        end)

        it("goes by the buffs seen from a paladin without an addon", function()
            client:advance(WAIT)
            client.units.raid3.sources = { [KINGS] = "raid2", [MIGHT] = "raid2" }
            client:buff("raid3", KINGS, 600):advance(WAIT)
            assert.are.equal("might", given("WARRIOR"))
            local wes = player("Wes", "WARRIOR")
            wes.sources = { [MIGHT] = "raid2" }
            client:group({ bo(), client.units.raid3, wes }, true)
            client:buff("raid4", MIGHT, 600):advance(WAIT)
            assert.are.equal("kings", Addon.plan.paladins[BO].assign.WARRIOR, "one of them got something else")
            client:buff("raid3", KINGS, nil):buff("raid3", MIGHT, 600):advance(WAIT)
            assert.are.equal("might", Addon.plan.paladins[BO].assign.WARRIOR, "all of them now")
            assert.are.equal("kings", given("WARRIOR"))
            client:receive(BO, "SELF 707070nnnnnn@2nnnnnnnn"):advance(WAIT)
            assert.are.equal("kings", given("WARRIOR"), "their addon knows better")
        end)

        it("sees at once that a paladin without an addon gives the only one something else", function()
            client.units.raid3.sources = { [KINGS] = "raid2", [MIGHT] = "raid2" }
            client:buff("raid3", KINGS, 600)
            assert.are.equal("kings", Addon.plan.paladins[BO].assign.WARRIOR)
            client.units.raid3.buffs[KINGS] = nil
            client:buff("raid3", MIGHT, 600)
            assert.are.equal("might", Addon.plan.paladins[BO].assign.WARRIOR)
        end)

        it("doesn't tell the others what a paladin without an addon was seen to give", function()
            client.units.raid3.sources = { [KINGS] = "raid2" }
            client:buff("raid3", KINGS, 600):takeSent()
            assert.are.equal("kings", Addon.plan.paladins[BO].assign.WARRIOR)
            client:receive(BO, "REQ")
            for _, text in ipairs(client:takeSent()) do
                assert.is_nil(text:find(BO, 1, true), text)
            end
        end)

        it("leaves it to you with the option off, and in a raid of your own", function()
            Addon.db.profile.soloAssign = false
            Addon:ApplySettings()
            client:advance(WAIT)
            assert.are.equal("-", given("WARRIOR"))
            Addon.db.profile.soloAssign = true
            client.instanceGroup = false
            client:group({ bo(), wyn() }, true):advance(WAIT)
            assert.are.equal("-", given("WARRIOR"))
        end)
    end)

    it("is a switch in the options", function()
        local options = LibStub("AceConfigRegistry-3.0"):GetOptionsTable("Lightsworn", "dialog", "test-1")
        assert.are.equal("toggle", options.args.auto.args.soloAssign.type)
    end)
end)
