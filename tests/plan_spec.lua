-- Who gives what (Core/Plan.lua), how it hangs together with the group and its buffs
-- (Core/Coverage.lua), and the automatic assignment (Core/AutoAssign.lua). All without the game.

local function rank(n, talent)
    return { rank = n, talent = talent or 0 }
end

describe("the plan", function()
    local Addon, Wire, plan, leads
    local function isLead(name)
        return leads[name] == true
    end
    local function apply(sender, text)
        return plan:Apply(sender, Wire.Decode(text), isLead)
    end
    before_each(function()
        Addon = NewClient().Addon
        Wire = Addon.Wire
        plan = Addon.Plan.New("Me")
        leads = { Lead = true }
    end)

    it("learns a paladin from SELF, ASELF and the status line", function()
        assert.is_true(apply("Bo", "SELF 607010nnnnnn@3nnnnnnnn"))
        assert.is_true(apply("Bo", "ASELF 70nnnnnnnnnnnn@1"))
        assert.is_true(apply("Bo", "FREEASSIGN YES | SYMCOUNT 4 | COOLDOWNS:n:n:n:n"))
        local bo = plan.paladins.Bo
        assert.are.equal(7, bo.known.might.rank)
        assert.are.equal("kings", bo.assign.WARRIOR)
        assert.are.equal("devotion", bo.aura)
        assert.is_true(bo.free)
        assert.are.equal(4, bo.symbols)
    end)

    it("a new SELF replaces the row but keeps the overrides", function()
        apply("Bo", "SELF 607010nnnnnn@3nnnnnnnn")
        apply("Bo", "NASSIGN Bo 1 Al_Bee 2")
        apply("Bo", "SELF 607010nnnnnn@n2nnnnnnn")
        assert.are.same({ ROGUE = "might" }, plan.paladins.Bo.assign)
        assert.are.same({ ["Al Bee"] = "might" }, plan.paladins.Bo.overrides)
        apply("Bo", "NASSIGN Bo 1 Al_Bee 0")
        assert.are.same({}, plan.paladins.Bo.overrides)
    end)

    it("takes an edit from a leader, from the paladin, or for one with free assign", function()
        plan:Paladin("Me")
        assert.is_false(apply("Bo", "ASSIGN Me 1 3"))
        assert.is_false(apply("Bo", "PASSIGN Me@3nnnnnnnn"))
        assert.is_false(apply("Bo", "MASSIGN Me 3"))
        assert.is_false(apply("Bo", "AASSIGN Me 1"))
        assert.is_false(apply("Bo", "NASSIGN Me 1 Al 3"))
        assert.is_false(apply("Bo", "CLEAR"))
        assert.are.same({}, plan.paladins.Me.assign)
        local changed, me = apply("Lead", "ASSIGN Me 1 3")
        assert.is_true(changed and me)
        plan.paladins.Me.free = true
        assert.is_true(apply("Bo", "ASSIGN Me 2 2"))
        assert.are.same({ WARRIOR = "kings", ROGUE = "might" }, plan.paladins.Me.assign)
        changed, me = apply("Bo", "ASSIGN Bo 2 2")
        assert.is_true(changed)
        assert.is_false(me)
    end)

    it("reads a whole row, every class at once and an aura", function()
        apply("Lead", "PASSIGN Me@3nnnnnnnn")
        assert.are.same({ WARRIOR = "kings" }, plan.paladins.Me.assign)
        apply("Lead", "MASSIGN Me 2")
        assert.are.equal("might", plan.paladins.Me.assign.MAGE)
        apply("Lead", "AASSIGN Me 3")
        assert.are.equal("concentration", plan.paladins.Me.aura)
    end)

    it("CLEAR empties everyone the sender may change; SKIP keeps the auras", function()
        apply("Lead", "PASSIGN Me@3nnnnnnnn")
        apply("Lead", "AASSIGN Me 3")
        apply("Lead", "NASSIGN Me 1 Al 2")
        local changed, me = apply("Lead", "CLEAR SKIP")
        assert.is_true(changed and me)
        assert.are.same({}, plan.paladins.Me.assign)
        assert.are.same({}, plan.paladins.Me.overrides)
        assert.are.equal("concentration", plan.paladins.Me.aura)
        apply("Lead", "CLEAR")
        assert.is_nil(plan.paladins.Me.aura)
    end)

    it("changes nothing for REQ and PPLEADER", function()
        assert.is_false(apply("Bo", "REQ"))
        assert.is_false(apply("Bo", "PPLEADER Bo"))
    end)

    it("forgets paladins who left, never yourself, and names the rest in order", function()
        plan:Paladin("Zed")
        plan:Paladin("Me")
        plan:Paladin("Bo")
        assert.are.same({ "Bo", "Me", "Zed" }, plan:Names())
        plan:Prune(function(name)
            return name == "Zed"
        end)
        assert.are.same({ "Me", "Zed" }, plan:Names())
    end)
end)

describe("the coverage", function()
    local Addon, plan, members, buffs, coverage
    local function build(now)
        Addon.Coverage.Build(coverage, plan, members, buffs, now or 100)
        return coverage.byClass
    end
    local status
    before_each(function()
        Addon = NewClient().Addon
        status = Addon.status
        plan = Addon.Plan.New("Me")
        plan:Paladin("Me").known = { kings = rank(1), might = rank(7) }
        members = {
            { name = "Al", class = "WARRIOR", online = true, subgroup = 1 },
            { name = "Bea", class = "WARRIOR", online = true, subgroup = 2 },
            { name = "Me", class = "PALADIN", online = true, subgroup = 1 },
        }
        buffs = { Al = {}, Bea = {}, Me = {} }
        coverage = Addon.Coverage.New()
    end)

    it("has a row per class in the group and a column per blessing of the client", function()
        build()
        assert.are.same({ "might", "wisdom", "kings" }, coverage.columns)
        assert.are.equal(2, #coverage.rows)
        assert.are.equal("WARRIOR", coverage.rows[1].class)
        assert.are.equal(2, coverage.rows[1].count)
        assert.are.equal(status.none, coverage.rows[1].cells.might.status)
    end)

    it("counts who has the assigned blessing and when the first runs out", function()
        plan.paladins.Me.assign.WARRIOR = "kings"
        local cell = build().WARRIOR.cells.kings
        assert.are.equal(status.missing, cell.status)
        assert.are.same({ "Me" }, cell.paladins)
        assert.is_true(cell.mine)
        buffs.Al.kings = 400
        assert.are.equal(status.some, build().WARRIOR.cells.kings.status)
        buffs.Bea.kings = 300
        build()
        assert.are.equal(status.good, cell.status)
        assert.are.equal(2, cell.have)
        assert.are.equal(2, cell.total)
        assert.are.equal(300, cell.expires)
        build(350)
        assert.are.equal(1, cell.have, "one ran out")
    end)

    it("leaves players offline out, and players nobody can read undecided", function()
        plan.paladins.Me.assign.WARRIOR = "kings"
        members[2].online = false
        buffs.Al.kings = 400
        assert.are.equal(status.good, build().WARRIOR.cells.kings.status)
        assert.are.equal(1, coverage.byClass.WARRIOR.cells.kings.total)
        members[2].online, buffs.Bea = true, nil
        build()
        assert.are.equal(1, coverage.byClass.WARRIOR.cells.kings.unknown)
        assert.are.equal(status.good, coverage.byClass.WARRIOR.cells.kings.status)
        buffs.Al = nil
        assert.are.equal(status.unknown, build().WARRIOR.cells.kings.status)
    end)

    it("moves a player with an override to the other cell, and marks both", function()
        plan.paladins.Me.assign.WARRIOR = "kings"
        plan.paladins.Me.overrides.Bea = "might"
        buffs.Al.kings, buffs.Bea.might = 400, 400
        local cells = build().WARRIOR.cells
        assert.are.equal(1, cells.kings.total)
        assert.are.equal(1, cells.kings.exceptions)
        assert.are.equal(1, cells.might.total)
        assert.are.equal(1, cells.might.exceptions)
        assert.are.equal(status.good, cells.might.status)
        assert.is_true(cells.might.mine)
        assert.are.same({}, cells.might.paladins)
        assert.are.equal("Me", cells.might.giver)
        assert.is_nil(cells.kings.giver, "only for those who differ")
        plan:Paladin("Bo").overrides.Al = "might"
        assert.are.equal("Bo", build().WARRIOR.cells.might.giver, "the first of two")
    end)

    it("shows a blessing nobody is assigned to but someone has", function()
        buffs.Al.wisdom = 400
        local cell = build().WARRIOR.cells.wisdom
        assert.are.equal(status.extra, cell.status)
        assert.are.equal(1, cell.extra)
    end)

    it("keeps its rows and cells between builds", function()
        local row = build().WARRIOR
        members[1].class, members[2].class = "MAGE", "MAGE"
        build()
        assert.are.equal("MAGE", coverage.rows[2].class)
        assert.is_nil(coverage.byClass.WARRIOR)
        members[1].class = "WARRIOR"
        assert.are.equal(row, build().WARRIOR)
        assert.are.equal(1, row.count)
    end)

    it("two paladins on one aura conflict only where the aura reaches both", function()
        plan.paladins.Me.aura = "devotion"
        plan:Paladin("Bo").aura = "devotion"
        local function groups(a, b)
            return function(name)
                return name == "Me" and a or b
            end
        end
        assert.is_true(Addon.Coverage.AuraConflict(plan, "Me", groups(1, 1)))
        assert.is_false(Addon.Coverage.AuraConflict(plan, "Me", groups(1, 2)))
        plan.paladins.Me.aura, plan.paladins.Bo.aura = "fire", "fire"
        assert.is_true(Addon.Coverage.AuraConflict(plan, "Me", groups(1, 2)), "a resistance aura reaches the raid")
        plan.paladins.Bo.aura = nil
        assert.is_false(Addon.Coverage.AuraConflict(plan, "Me", groups(1, 1)))
        plan.paladins.Me.aura = nil
        assert.is_false(Addon.Coverage.AuraConflict(plan, "Me", groups(1, 1)))
    end)

    it("Era: the Sanctuary column is there once a paladin has it", function()
        Addon = NewClient({ era = true }).Addon
        plan, coverage = Addon.Plan.New("Me"), Addon.Coverage.New()
        plan:Paladin("Me")
        build()
        assert.are.same({ "might", "wisdom", "kings", "salvation", "light" }, coverage.columns)
        plan.paladins.Me.known.sanctuary = rank(1)
        build()
        assert.are.equal("sanctuary", coverage.columns[6])
        members[1].class = "PET"
        assert.are.equal(1, build().PET.count)
    end)
end)

describe("the automatic assignment", function()
    local Addon, AutoAssign, plan
    local all = { might = rank(7), wisdom = rank(6), kings = rank(1) }
    local function canEdit()
        return true
    end
    before_each(function()
        Addon = NewClient().Addon
        AutoAssign = Addon.AutoAssign
        plan = Addon.Plan.New("Me")
    end)

    it("gives each class its blessings in order of priority, one per paladin", function()
        plan:Paladin("Me").known = all
        plan:Paladin("Bo").known = all
        plan.paladins.Bo.heard = true
        local rows = AutoAssign.Blessings(plan, { "WARRIOR", "PRIEST" }, {}, canEdit)
        assert.are.same({ WARRIOR = "kings", PRIEST = "wisdom" }, rows.Bo)
        assert.are.same({ WARRIOR = "might", PRIEST = "kings" }, rows.Me)
        plan.paladins.Bo.heard = false
        rows = AutoAssign.Blessings(plan, { "WARRIOR", "PRIEST" }, {}, canEdit)
        assert.are.same({ WARRIOR = "kings", PRIEST = "wisdom" }, rows.Me, "first who has an addon")
    end)

    it("takes the better rank and talent, and keeps the paladin who can do more for later", function()
        plan:Paladin("Bo").known = { might = rank(7) }
        plan:Paladin("Me").known = { might = rank(7, 5) }
        assert.are.equal("might", AutoAssign.Blessings(plan, { "ROGUE" }, {}, canEdit).Me.ROGUE)
        plan.paladins.Bo.known = { might = rank(7), kings = rank(1) }
        plan.paladins.Me.known = { might = rank(7) }
        local rows = AutoAssign.Blessings(plan, { "ROGUE" }, {}, canEdit)
        assert.are.equal("might", rows.Me.ROGUE)
        assert.are.equal("kings", rows.Bo.ROGUE)
    end)

    it("keeps who has the better rank or talent of a later blessing for that one", function()
        local function known(might, wisdom)
            return { might = might, wisdom = wisdom, kings = rank(1) }
        end
        local function warriors()
            return AutoAssign.Blessings(plan, { "WARRIOR" }, {}, canEdit)
        end
        plan:Paladin("Bo").known = known(rank(7, 5), rank(6))
        plan:Paladin("Me").known = known(rank(7), rank(6, 2))
        assert.are.equal("might", warriors().Bo.WARRIOR)
        assert.are.equal("kings", warriors().Me.WARRIOR)
        plan.paladins.Bo.known.might, plan.paladins.Me.known.might = rank(7), rank(6)
        assert.are.equal("might", warriors().Bo.WARRIOR)
        plan:Paladin("Cy").known = known(rank(7, 3), rank(6))
        local rows = AutoAssign.Blessings(plan, { "DRUID" }, {}, canEdit)
        assert.are.equal("kings", rows.Bo.DRUID)
        assert.are.equal("might", rows.Cy.DRUID)
        assert.are.equal("wisdom", rows.Me.DRUID)
    end)

    it("does the same with the auras", function()
        plan:Paladin("Bo").auras = { devotion = rank(7), retribution = rank(5, 2) }
        plan:Paladin("Me").auras = { devotion = rank(7), retribution = rank(5) }
        local function sameGroup()
            return 1
        end
        assert.are.same({ Bo = "retribution", Me = "devotion" }, AutoAssign.Auras(plan, sameGroup, canEdit))
    end)

    it("works around a paladin it may not change", function()
        plan:Paladin("Me").known = all
        plan:Paladin("Bo").known = all
        plan.paladins.Bo.assign.WARRIOR = "kings"
        local rows = AutoAssign.Blessings(plan, { "WARRIOR" }, {}, function(name)
            return name == "Me"
        end)
        assert.is_nil(rows.Bo)
        assert.are.equal("might", rows.Me.WARRIOR)
    end)

    it("gives a class the blessing wished for first, the rest behind it", function()
        AutoAssign.wishes = { skip = {}, players = {}, first = { WARRIOR = "might", PRIEST = "salvation" }, never = {} }
        plan:Paladin("Me").known = all
        local rows = AutoAssign.Blessings(plan, { "WARRIOR", "PRIEST" }, {}, canEdit)
        assert.are.same({ WARRIOR = "might", PRIEST = "wisdom" }, rows.Me, "nobody knows Salvation")
        plan:Paladin("Bo").known = { might = rank(7), kings = rank(1) }
        rows = AutoAssign.Blessings(plan, { "WARRIOR" }, {}, canEdit)
        assert.are.same({ "kings", "might" }, { rows.Bo.WARRIOR, rows.Me.WARRIOR })
    end)

    it("never gives what is not to be given, not even as a first wish", function()
        AutoAssign.wishes =
            { skip = {}, players = {}, first = { WARRIOR = "kings" }, never = { kings = true, might = true } }
        plan:Paladin("Me").known = all
        local members = { { name = "Dee", class = "DRUID", melee = true }, { name = "Dot", class = "DRUID" } }
        local rows = AutoAssign.Blessings(plan, { "WARRIOR", "DRUID" }, members, canEdit)
        assert.are.same({ DRUID = "wisdom" }, rows.Me)
        assert.are.same({ Me = {} }, AutoAssign.Overrides(plan, rows, members))
    end)

    it("gives a tank of a class with Salvation the next blessing of its own, from who gives Salvation", function()
        local all6 = { might = rank(7), wisdom = rank(6), kings = rank(1), salvation = rank(1) }
        plan:Paladin("Me").known = all6
        local members = { { name = "Wyn", class = "WARRIOR", role = "TANK" }, { name = "Ann", class = "WARRIOR" } }
        AutoAssign.wishes = { skip = {}, players = {}, first = { WARRIOR = "salvation" }, never = {}, single = true }
        local rows = AutoAssign.Blessings(plan, { "WARRIOR" }, members, canEdit)
        assert.are.equal("salvation", rows.Me.WARRIOR)
        assert.are.same({ Me = { Wyn = "kings" } }, AutoAssign.Overrides(plan, rows, members), "not Ann")
        plan:Paladin("Bo").known = all6
        rows = AutoAssign.Blessings(plan, { "WARRIOR" }, members, canEdit)
        local giver = rows.Me.WARRIOR == "salvation" and "Me" or "Bo"
        local other = rows[giver == "Me" and "Bo" or "Me"].WARRIOR
        local overrides = AutoAssign.Overrides(plan, rows, members)
        assert.are_not.equal(other, overrides[giver].Wyn, "not what the class has already")
        assert.is_string(overrides[giver].Wyn)
        AutoAssign.wishes.single = false
        assert.are.same({ Bo = {}, Me = {} }, AutoAssign.Overrides(plan, rows, members), "without single blessings")
    end)

    it("gives who hits things Might, whatever mana their class wishes for", function()
        local members = { { name = "Dee", class = "DRUID", melee = true } }
        plan:Paladin("Me").known = all
        AutoAssign.wishes = { skip = {}, players = {}, first = { DRUID = "wisdom" }, never = {} }
        assert.are.equal("might", AutoAssign.Blessings(plan, { "DRUID" }, members, canEdit).Me.DRUID)
        AutoAssign.wishes.first.DRUID = "kings"
        assert.are.equal("kings", AutoAssign.Blessings(plan, { "DRUID" }, members, canEdit).Me.DRUID)
    end)

    it("never gives a class what is not for that class, not even as a first wish", function()
        AutoAssign.wishes = {
            players = {},
            first = { WARRIOR = "kings" },
            never = {},
            single = true,
            skip = { WARRIOR = { kings = true } },
        }
        plan:Paladin("Me").known = all
        local rows = AutoAssign.Blessings(plan, { "WARRIOR", "PALADIN" }, {}, canEdit)
        assert.are.equal("might", rows.Me.WARRIOR)
        AutoAssign.wishes.skip.PALADIN = { wisdom = true }
        rows = AutoAssign.Blessings(plan, { "WARRIOR", "PALADIN" }, {}, canEdit)
        assert.are.equal("kings", rows.Me.PALADIN, "Kings only not for warriors")
    end)

    it("gives who hits things no Might of their own when it is not for their class", function()
        plan:Paladin("Me").known = all
        local members = {
            { name = "Dee", class = "DRUID", melee = true },
            { name = "Dot", class = "DRUID" },
            { name = "Pam", class = "PALADIN", melee = true },
            { name = "Pat", class = "PALADIN" },
        }
        AutoAssign.wishes = { players = {}, first = {}, never = {}, single = true, skip = { DRUID = { might = true } } }
        local rows = AutoAssign.Blessings(plan, { "DRUID", "PALADIN" }, members, canEdit)
        assert.are.same({ Me = { Pam = "might" } }, AutoAssign.Overrides(plan, rows, members))
    end)

    describe("with a wish for one player", function()
        local members, everything
        before_each(function()
            everything = { might = rank(7), wisdom = rank(6), kings = rank(1), salvation = rank(1) }
            members = { { name = "Wyn", class = "WARRIOR" }, { name = "Ann", class = "WARRIOR" } }
            AutoAssign.wishes = { skip = {}, players = { Wyn = "wisdom" }, first = {}, never = {}, single = true }
        end)
        local function hand()
            local rows = AutoAssign.Blessings(plan, { "WARRIOR", "DRUID" }, members, canEdit)
            return AutoAssign.Overrides(plan, rows, members), rows
        end

        it("gives it to that player only", function()
            plan:Paladin("Me").known = everything
            assert.are.same({ Me = { Wyn = "wisdom" } }, (hand()))
            AutoAssign.wishes.single = false
            assert.are.same({ Me = {} }, (hand()), "without single blessings")
        end)

        it("changes nothing when the class has it, or nobody knows it", function()
            plan:Paladin("Me").known = { might = rank(7), kings = rank(1) }
            assert.are.same({ Me = {} }, (hand()))
            AutoAssign.wishes.players.Wyn = "might"
            AutoAssign.wishes.first.WARRIOR = "might"
            assert.are.same({ Me = {} }, (hand()))
        end)

        it("takes it from the paladin whose blessing the class needs least", function()
            plan:Paladin("Me").known, plan:Paladin("Bo").known = everything, everything
            local overrides, rows = hand()
            local order = Addon.PRIORITIES.WARRIOR
            local least = rows.Me.WARRIOR == order[1] and "Bo" or "Me"
            assert.are.same({ Wyn = "wisdom" }, overrides[least])
            assert.are.same({}, overrides[least == "Me" and "Bo" or "Me"])
        end)

        it("leaves it to a paladin you may not change who gives it already", function()
            plan:Paladin("Me").known, plan:Paladin("Bo").known = everything, everything
            plan.paladins.Bo.overrides.Wyn = "wisdom"
            local function onlyMe(name)
                return name == "Me"
            end
            local rows = AutoAssign.Blessings(plan, { "WARRIOR" }, members, onlyMe)
            assert.are.same({ Me = {} }, AutoAssign.Overrides(plan, rows, members))
        end)

        it("goes before what a tank and who hits things would get", function()
            plan:Paladin("Me").known = everything
            members[1].role = "TANK"
            AutoAssign.wishes.first.WARRIOR = "salvation"
            assert.are.same({ Me = { Wyn = "wisdom" } }, (hand()))
            AutoAssign.wishes.players.Wyn = "salvation"
            assert.are.same({ Me = {} }, (hand()), "a tank who asks for Salvation")
            members = { { name = "Dee", class = "DRUID", melee = true }, { name = "Dot", class = "DRUID" } }
            AutoAssign.wishes.players = { Dee = "kings" }
            assert.are.same({ Me = { Dee = "kings" } }, (hand()))
            AutoAssign.wishes.players = { Dee = "wisdom" }
            assert.are.same({ Me = {} }, (hand()))
        end)
    end)

    it("gives the aura wished for first", function()
        AutoAssign.wishes = { skip = {}, players = {}, first = {}, never = {}, aura = "concentration" }
        local auras = { devotion = rank(7), retribution = rank(5), concentration = rank(1) }
        plan:Paladin("Bo").auras, plan:Paladin("Me").auras = auras, { devotion = rank(7) }
        local function sameGroup()
            return 1
        end
        assert.are.same({ Bo = "concentration", Me = "devotion" }, AutoAssign.Auras(plan, sameGroup, canEdit))
    end)

    it("leaves the aura that a paladin without an addon runs, when it may not change them", function()
        local auras = { devotion = rank(7), retribution = rank(5) }
        plan:Paladin("Bo").auras, plan:Paladin("Me").auras = auras, auras
        local function sameGroup()
            return 1
        end
        local function onlyMe(name)
            return name == "Me"
        end
        assert.are.same({ Me = "devotion" }, AutoAssign.Auras(plan, sameGroup, onlyMe), "Bo runs none")
        Addon.running.Bo = "devotion"
        assert.are.same({ Me = "retribution" }, AutoAssign.Auras(plan, sameGroup, onlyMe))
        plan.paladins.Bo.aura = "retribution"
        assert.are.same({ Me = "retribution" }, AutoAssign.Auras(plan, sameGroup, onlyMe), "what they run counts")
        plan.paladins.Bo.heard = true
        assert.are.same({ Me = "devotion" }, AutoAssign.Auras(plan, sameGroup, onlyMe), "their addon knows better")
        plan.paladins.Bo.heard = false
        local both = AutoAssign.Auras(plan, sameGroup, canEdit)
        assert.are.same({ Bo = "retribution", Me = "devotion" }, both, "who you may change can switch")
    end)

    it("spreads the auras over each raid group", function()
        local auras = { devotion = rank(7), retribution = rank(5), concentration = rank(1) }
        local subgroup = { Al = 1, Bo = 1, Me = 2 }
        for name in pairs(subgroup) do
            plan:Paladin(name).auras = auras
        end
        local function groupOf(name)
            return subgroup[name]
        end
        assert.are.same(
            { Al = "devotion", Bo = "retribution", Me = "devotion" },
            AutoAssign.Auras(plan, groupOf, canEdit)
        )
        plan.paladins.Bo.aura = "devotion"
        assert.are.same(
            { Al = "retribution", Me = "devotion" },
            AutoAssign.Auras(plan, groupOf, function(name)
                return name ~= "Bo"
            end)
        )
    end)
end)
