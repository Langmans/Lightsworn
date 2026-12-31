-- Spell sounds (Modules/SpellSounds): what plays when you cast a seal, when it is about to run out and when it is gone.

local JUDGEMENT = 20271

---Logs in as a paladin who knows Judgement.
local function login(opts)
    opts = opts or {}
    opts.known = opts.known or { 19740, JUDGEMENT }
    local client = NewClient(opts)
    client:login()
    return client, client.Addon:GetModule("SpellSounds")
end

---The page of a module.
local function options(module)
    local all = LibStub("AceConfigRegistry-3.0"):GetOptionsTable("Lightwork", "dialog", "test-1")
    return all.args.modules.args[module or "SpellSounds"].args
end

---Sets an option of the page by its path.
local function set(client, path, ...)
    local node, info = nil, {}
    local args = options()
    for index, key in ipairs(path) do
        node = assert(args[key], "no option " .. key)
        args, info[index] = node.args, key
    end
    node.set(info, ...)
    client:advance(1)
end

describe("the sounds of your spells", function()
    ---@param file string in Sounds
    local function played(file)
        return "Interface\\AddOns\\Lightwork\\Sounds\\" .. file .. ".ogg Master"
    end
    local SOON, GONE = played("command-soon-1"), played("command-gone-1")
    local GAME = { [567953] = true, [568511] = true, [569015] = true } -- the game's own, one for every seal
    local function cast(client, spell, unit)
        client:fire("UNIT_SPELLCAST_SUCCEEDED", unit or "player", "cast", spell)
    end
    ---@return table client where a cast sounds as in the game, so that only the warnings are heard
    local function quiet(opts)
        local client, module = login(opts)
        set(client, { "sealCast" }, "game")
        set(client, { "judgement" }, "game")
        return client, module
    end

    it("are all on from the start, with no question", function()
        local client = login()
        for _, setting in ipairs({ "sealCast", "judgement", "sealSoon", "sealGone" }) do
            assert.are.equal("each", options()[setting].get({ setting }))
        end
        assert.is_true(options().sealWeapon.get({ "sealWeapon" }))
        cast(client, 20375)
        cast(client, JUDGEMENT)
        assert.is_truthy(client.played[1]:find("command%-cast%-[123]%.ogg"))
        assert.is_truthy(client.played[2]:find("command%-judge%-[123]%.ogg"))
        assert.is_nil(client.popup)
    end)

    it("have one of their own for the cast, in place of the game's", function()
        local client = login()
        client:fire("UNIT_SPELLCAST_SENT", "player", nil, "cast", 20375)
        assert.are.same(GAME, client.muted)
        assert.are.same({}, client.played)
        cast(client, 20375)
        assert.are.equal(1, #client.played)
        assert.is_truthy(client.played[1]:find("command%-cast%-[123]%.ogg"))
        client:advance(2)
        client:fire("UNIT_SPELLCAST_SENT", "player", nil, "cast", 20166)
        client:advance(2)
        assert.are.same(GAME, client.muted, "the last cast counts")
        client:advance(2)
        assert.are.same({}, client.muted, "others may be heard again")
    end)

    it("leave the game's when you want that, and for other spells", function()
        local client = quiet()
        client:fire("UNIT_SPELLCAST_SENT", "player", nil, "cast", JUDGEMENT)
        client:fire("UNIT_SPELLCAST_SENT", "player", nil, "cast", SECRET)
        assert.are.same({}, client.muted)
        client:fire("UNIT_SPELLCAST_SENT", "player", nil, "cast", 20375)
        cast(client, 20375)
        assert.are.same({}, client.muted)
        assert.are.same({}, client.played)
    end)

    it("do not need the Combat Tracker: it can be off, or not show your seal", function()
        for name, without in pairs({
            off = function(client)
                client.Addon:SetModuleOn("CombatTracker", false)
            end,
            ["not showing it"] = function(client)
                local tracker = client.Addon:GetModule("CombatTracker")
                tracker.db.char.places.seal = "never"
                tracker:UpdateTracker()
            end,
        }) do
            local client = login()
            without(client)
            client:combat(true)
            client:fire("UNIT_SPELLCAST_SENT", "player", nil, "cast", 20375)
            assert.are.same(GAME, client.muted, name)
            cast(client, 20375)
            client:advance(31)
            assert.are.equal(3, #client.played, name)
            assert.are.equal(SOON, client.played[2], name)
            assert.are.equal(GONE, client.played[3], name)
            assert.are.same({}, client.errors)
        end
    end)

    it("keep what was set while they were part of the Combat Tracker", function()
        local client, module = login({
            saved = {
                namespaces = {
                    CombatTracker = {
                        profiles = {
                            Default = {
                                sealCast = "each",
                                sealWeapon = false,
                                sealSounds = { command = { sealGone = "Lightwork: Shimmer" } },
                                band = 0.5,
                            },
                        },
                    },
                },
            },
        })
        local profile = module.db.profile
        assert.are.equal("each", profile.sealCast)
        assert.is_false(profile.sealWeapon)
        assert.are.equal("Lightwork: Shimmer", profile.sealSounds.command.sealGone)
        assert.are.equal("Lightwork: Seal of Command, fading 1", profile.sealSounds.command.sealSoon)
        local tracker = client.Addon:GetModule("CombatTracker").db.profile
        assert.are.equal(0.5, tracker.band)
        assert.is_nil(tracker.sealCast)
    end)

    it("have a page of their own, and none in the Combat Tracker's", function()
        login()
        assert.are.equal("each", options().sealGone.get({ "sealGone" }))
        assert.are.equal("each", options().sealSoon.get({ "sealSoon" }))
        assert.are.equal("Each seal its own", options().sealSoon.values().each)
        assert.are.same({ "each", "none" }, { unpack(options().sealSoon.sorting(), 1, 2) })
        assert.are.same({ "each", "game", "none" }, { unpack(options().sealCast.sorting(), 1, 3) })
        local tracker = options("CombatTracker").soundsBox.args
        assert.is_table(tracker.soundGain)
        assert.is_nil(tracker.sealCast)
    end)

    describe("for Judgement", function()
        -- What nearly every holy spell sounds like when it is cast, and the blow it shares with Consecration.
        local CAST, BLOW = 569763, 569768

        local function judge(client)
            client:fire("UNIT_SPELLCAST_SENT", "player", nil, "cast", JUDGEMENT)
            cast(client, JUDGEMENT)
        end
        ---@return table client with a seal of Command on, and nothing heard yet
        local function sealed()
            local client, module = login()
            cast(client, 20375)
            client:advance(4)
            client.played = {}
            return client, module
        end

        it("are those of the seal it judges, with the game's off for as short as can be", function()
            local client = sealed()
            client:fire("UNIT_SPELLCAST_SENT", "player", nil, "cast", JUDGEMENT)
            assert.are.same({ [CAST] = true, [BLOW] = true }, client.muted)
            assert.are.same({}, client.played)
            cast(client, JUDGEMENT)
            assert.are.equal(1, #client.played)
            assert.is_truthy(client.played[1]:find("command%-judge%-[123]%.ogg"))
            client:advance(1.6)
            assert.are.same({ [BLOW] = true }, client.muted, "your next spell is heard")
            client:advance(1)
            assert.are.same({}, client.muted)
            cast(client, 20166)
            judge(client)
            assert.is_truthy(client.played[3]:find("wisdom%-judge%-[123]%.ogg"))
            assert.are.same({}, client.errors)
        end)

        it("are the game's when no seal of yours is known, and for one that keeps it", function()
            local client = login()
            judge(client)
            assert.are.same({}, client.muted)
            assert.are.same({}, client.played)
            client = sealed()
            client:advance(30)
            client.played = {}
            judge(client)
            assert.are.same({}, client.played, "the seal ran out")
            client = sealed()
            set(client, { "eachBox", "seal" }, "command")
            assert.are.equal("No custom sound", options().eachBox.args.judgement.values().game)
            set(client, { "eachBox", "judgement" }, "game")
            judge(client)
            assert.are.same({}, client.muted)
            assert.are.same({}, client.played)
        end)

        it("can be one for all, without the weapon", function()
            local client = sealed()
            client.weapon, client.kits = { 19364, Enum.ItemWeaponSubclass.Sword2H }, {}
            set(client, { "judgement" }, "Lightwork: Quake")
            client.played = {}
            judge(client)
            assert.are.same({ played("quake") }, client.played)
            assert.are.same({}, client.kits)
        end)

        it("give the game's back with the module off", function()
            local client, module = sealed()
            client:fire("UNIT_SPELLCAST_SENT", "player", nil, "cast", JUDGEMENT)
            module:Disable()
            assert.are.same({}, client.muted)
        end)
    end)

    describe("for what saves a life", function()
        local HANDS, SHIELD, PROTECTION = 10310, 1020, 498
        local HUM = 569763 -- what nearly every holy spell sounds like when it is cast
        local function use(client, spell)
            client:fire("UNIT_SPELLCAST_SENT", "player", nil, "cast", spell)
            cast(client, spell)
        end

        it("are one for Lay on Hands, and one that Divine Shield and Divine Protection share", function()
            local client = login()
            client.weapon, client.kits = { 19364, Enum.ItemWeaponSubclass.Sword2H }, {}
            use(client, HANDS)
            assert.are.same({ [HUM] = true, [568145] = true }, client.muted)
            client:advance(4)
            assert.are.same({}, client.muted)
            use(client, SHIELD)
            assert.are.same({ [HUM] = true, [569738] = true }, client.muted)
            use(client, PROTECTION)
            assert.are.equal(3, #client.played)
            assert.is_truthy(client.played[1]:find("lay%-on%-hands%-[123]%.ogg"))
            assert.is_truthy(client.played[2]:find("divine%-shield%-[123]%.ogg"))
            assert.is_truthy(client.played[3]:find("divine%-shield%-[123]%.ogg"))
            assert.are_not.equal(client.played[2], client.played[3], "another one each time")
            assert.are.same({}, client.kits, "without the weapon")
        end)

        it("are only for your own cast, and leave the seal as it is", function()
            local client = quiet()
            client:combat(true)
            cast(client, 20375)
            cast(client, HANDS, "party1")
            assert.are.same({}, client.played)
            use(client, HANDS)
            client:advance(26)
            assert.are.equal(SOON, client.played[2])
        end)

        it("can be the game's, one you pick, or none", function()
            local client = login()
            local hands = options().layOnHands
            assert.are.equal("varied", hands.get({ "layOnHands" }))
            assert.are.equal("Lay on Hands", hands.name)
            assert.are.equal("Divine Shield, Divine Protection", options().divineShield.name)
            assert.are.same({ "varied", "game", "none" }, { unpack(hands.sorting(), 1, 3) })
            set(client, { "layOnHands" }, "game")
            use(client, HANDS)
            assert.are.same({}, client.muted)
            assert.are.same({}, client.played)
            set(client, { "layOnHands" }, "Lightwork: Quake")
            assert.are.same({ played("quake") }, client.played, "picking plays it")
            use(client, HANDS)
            assert.are.same({ played("quake"), played("quake") }, client.played)
            set(client, { "divineShield" }, "none")
            use(client, SHIELD)
            assert.are.equal(2, #client.played)
            assert.is_true(client.muted[569738])
            set(client, { "divineShield" }, "varied")
            assert.is_truthy(client.played[3]:find("divine%-shield%-[123]%.ogg"))
        end)

        it("give the game's back with the module off", function()
            local client, module = login()
            client:fire("UNIT_SPELLCAST_SENT", "player", nil, "cast", SHIELD)
            module:Disable()
            assert.are.same({}, client.muted)
        end)
    end)

    it("can stay the game's for one seal, while another has its own", function()
        local client = login()
        client.weapon, client.kits = { 19364, Enum.ItemWeaponSubclass.Sword2H }, {}
        set(client, { "eachBox", "seal" }, "command")
        local box = options().eachBox.args
        assert.are.equal("No custom sound", box.sealCast.values().game)
        assert.is_nil(box.sealSoon.values().game, "the game has no sound for that")
        set(client, { "eachBox", "sealCast" }, "game")
        client.played, client.kits = {}, {}
        client:fire("UNIT_SPELLCAST_SENT", "player", nil, "cast", 20166)
        assert.are.same(GAME, client.muted)
        client:fire("UNIT_SPELLCAST_SENT", "player", nil, "cast", 20375)
        assert.are.same({}, client.muted, "right after another seal too")
        cast(client, 20375)
        client:advance(1)
        assert.are.same({}, client.played)
        assert.are.same({}, client.kits)
    end)

    it("vary with every cast, never the same twice in a row, or are the one you pick", function()
        local client = login()
        local box = function()
            return options().eachBox.args
        end
        for _ = 1, 40 do
            cast(client, 20375)
        end
        local heard, last = {}, nil
        for _, file in ipairs(client.played) do
            assert.are_not.equal(last, file)
            heard[file], last = true, file
        end
        assert.are.same({
            [played("command-cast-1")] = true,
            [played("command-cast-2")] = true,
            [played("command-cast-3")] = true,
        }, heard)
        set(client, { "eachBox", "seal" }, "command")
        assert.are.equal("varied", box().sealCast.get())
        assert.are.equal("A different one each time", box().sealCast.values().varied)
        assert.are.equal("Lightwork: Seal of Command, fading 1", box().sealSoon.get(), "a warning is always the same")
        set(client, { "eachBox", "sealCast" }, "Lightwork: Seal of Command, cast 2")
        client.played = {}
        cast(client, 20375)
        cast(client, 20375)
        assert.are.same({ played("command-cast-2"), played("command-cast-2") }, client.played)
        client.played = {}
        set(client, { "eachBox", "sealGone" }, "varied")
        assert.is_truthy(client.played[1]:find("command%-gone%-[123]%.ogg"), "picking plays one")
    end)

    it("have the weapon in your hand in the cast: its swing, and then its blow", function()
        local client = login()
        local SUBCLASS = Enum.ItemWeaponSubclass
        for name, case in pairs({
            ["a wooden two-handed mace"] = { 6953, SUBCLASS.Mace2H, 237, 953 },
            ["a metal one"] = { 17182, SUBCLASS.Mace2H, 237, 981 },
            ["a two-handed axe"] = { 12784, SUBCLASS.Axe2H, 237, 159 },
            ["a two-handed sword"] = { 19364, SUBCLASS.Sword2H, 237, 131 },
            ["a one-handed sword"] = { 1, SUBCLASS.Sword1H, 235, 145 },
            ["a one-handed axe"] = { 1, SUBCLASS.Axe1H, 235, 173 },
            ["a one-handed mace"] = { 1, SUBCLASS.Mace1H, 235, 939 },
            ["a polearm"] = { 1, SUBCLASS.Polearm, 237, 131 },
        }) do
            client.weapon, client.kits = { case[1], case[2] }, {}
            cast(client, 20375)
            assert.are.same({ case[3] .. " Master" }, client.kits, name)
            client:advance(0.5)
            assert.are.same({ case[3] .. " Master", case[4] .. " Master" }, client.kits, name)
        end
    end)

    it("leave the weapon out when you want that, without one, and with the game's sound", function()
        local client = login()
        client.kits = {}
        cast(client, 20375)
        client.weapon = { 1, 10 } -- a staff
        cast(client, 20375)
        client.weapon = { 19364, Enum.ItemWeaponSubclass.Sword2H }
        assert.is_true(options().sealWeapon.get({ "sealWeapon" }))
        set(client, { "sealWeapon" }, false)
        cast(client, 20375)
        set(client, { "sealWeapon" }, true)
        for _, sound in ipairs({ "game", "none" }) do
            set(client, { "sealCast" }, sound)
            assert.is_true(options().sealWeapon.hidden())
            cast(client, 20375)
        end
        client:advance(1)
        assert.are.same({}, client.kits)
    end)

    it("leave the weapon out for a seal that has no sound of its own", function()
        local client = login()
        client.weapon, client.kits = { 19364, Enum.ItemWeaponSubclass.Sword2H }, {}
        set(client, { "eachBox", "seal" }, "command")
        set(client, { "eachBox", "sealCast" }, "none")
        client.kits = {}
        cast(client, 20375)
        client:advance(1)
        assert.are.same({}, client.kits)
    end)

    it("can be cast in silence", function()
        local client = login()
        set(client, { "sealCast" }, "none")
        client:fire("UNIT_SPELLCAST_SENT", "player", nil, "cast", 20375)
        cast(client, 20375)
        assert.are.same(GAME, client.muted)
        assert.are.same({}, client.played)
    end)

    it("give the game's back with the module off, and after a reload in between", function()
        local client, module = login()
        client:fire("UNIT_SPELLCAST_SENT", "player", nil, "cast", 20375)
        module:Disable()
        assert.are.same({}, client.muted)
        client.muted = { [567953] = true }
        module:Enable()
        assert.are.same({}, client.muted)
    end)

    it("warn before it runs out and when it has, in a fight", function()
        local client = quiet()
        client:combat(true)
        cast(client, 20375)
        client:advance(24.5)
        assert.are.same({}, client.played)
        client:advance(1)
        assert.are.same({ SOON }, client.played)
        client:advance(5)
        assert.are.same({ SOON, GONE }, client.played)
    end)

    describe("when it is purged", function()
        ---Judgement can be cast only with a seal on you.
        local function usable(client, state)
            client.unusable[JUDGEMENT] = not state
            client:fire("SPELL_UPDATE_USABLE")
        end
        ---@return table client in a fight with a seal on
        local function sealed(opts)
            local client = quiet(opts)
            client:combat(true)
            cast(client, 20375)
            client:advance(1)
            client.lost = {}
            LibStub("AceEvent-3.0"):Embed(client.lost)
            client.lost:RegisterMessage("LIGHTWORK_SEAL_LOST", function(_, seal)
                table.insert(client.lost, seal)
            end)
            return client
        end

        it("sound at once, and then not again when its time is over", function()
            local client = sealed()
            usable(client, false)
            client:advance(0.5)
            assert.are.same({ GONE }, client.played)
            assert.are.same({ "command" }, { unpack(client.lost) })
            usable(client, false)
            client:advance(31)
            assert.are.same({ GONE }, client.played)
            usable(client, true)
            cast(client, 20375)
            client:advance(1)
            usable(client, false)
            client:advance(0.5)
            assert.are.same({ GONE, GONE }, client.played)
        end)

        it("sound once when it simply runs out", function()
            local client = sealed()
            client:advance(28.9)
            usable(client, false)
            client:advance(2)
            assert.are.same({ SOON, GONE }, client.played)
            assert.are.same({ "command" }, { unpack(client.lost) })
        end)

        it("are quiet when you change seals, or do not have the mana", function()
            local client = sealed()
            usable(client, false)
            cast(client, 21082)
            client:advance(0.1)
            usable(client, true)
            client:advance(1)
            client.unusable[JUDGEMENT] = "mana"
            client:fire("SPELL_UPDATE_USABLE"):advance(1)
            assert.are.same({}, client.played)
            assert.are.same({}, { unpack(client.lost) })
        end)

        it("are quiet when you die, out of a fight, and when the game will not say", function()
            local client = sealed()
            client.units.player.dead = true
            usable(client, false)
            client:advance(1)
            assert.are.same({}, client.played)
            client = sealed()
            client.unusable[JUDGEMENT] = SECRET
            client:fire("SPELL_UPDATE_USABLE"):advance(1)
            assert.are.same({}, client.played)
            client:combat(false)
            usable(client, false)
            client:advance(1)
            assert.are.same({}, client.played)
            assert.are.same({ "command" }, { unpack(client.lost) })
        end)

        it("go by the clock alone before you have Judgement", function()
            local client = sealed({ known = { 19740, 20375 } })
            client:fire("SPELL_UPDATE_USABLE"):advance(30)
            assert.are.same({ SOON, GONE }, client.played)
        end)

        it("say in the log once per cast what the game tells", function()
            local lines = {}
            _G.DLAPI = {
                DebugLog = function(_, _, text)
                    lines[#lines + 1] = text
                end,
            }
            local client = sealed()
            usable(client, true)
            client:advance(1)
            client.unusable[JUDGEMENT] = SECRET
            client:fire("SPELL_UPDATE_USABLE"):advance(1)
            client:fire("SPELL_UPDATE_USABLE"):advance(1)
            usable(client, false)
            client:advance(1)
            _G.DLAPI = nil
            local said = {}
            for _, line in ipairs(lines) do
                if line:find("seal", 1, true) then said[#said + 1] = line end
            end
            assert.are.same({
                "seal~command: seen",
                "WARN~seal~hidden by the game: command",
                "seal~command: lost",
            }, said)
        end)
    end)

    it("start again with every seal cast, of the player's own", function()
        local client = quiet()
        client:combat(true)
        cast(client, 20375)
        client:advance(20)
        cast(client, 21082)
        client:advance(20)
        assert.are.same({}, client.played)
        cast(client, 20375, "party1")
        cast(client, JUDGEMENT)
        cast(client, SECRET)
        client:advance(6)
        assert.are.same({ played("crusader-soon-1") }, client.played)
    end)

    it("are silent out of a fight, and with the module off", function()
        local client, module = quiet()
        cast(client, 20375)
        client:advance(31)
        assert.are.same({}, client.played)
        client:combat(true)
        cast(client, 20375)
        module:Disable()
        client:advance(31)
        assert.are.same({}, client.played)
    end)

    it("come as many seconds before as you set, or not at all", function()
        local client = quiet()
        set(client, { "soonSeconds" }, 10)
        client:combat(true)
        cast(client, 20375)
        client:advance(20.5)
        assert.are.same({ SOON }, client.played)
        client:combat(false)
        set(client, { "sealSoon" }, "none")
        set(client, { "sealGone" }, "none")
        client:combat(true)
        cast(client, 20375)
        client:advance(31)
        assert.are.same({ SOON }, client.played)
    end)

    it("are each seal's own, which you can change, or one for all", function()
        local client = quiet()
        local box = function()
            return options()
        end
        assert.are.equal("righteousness", box().eachBox.args.seal.get())
        set(client, { "eachBox", "seal" }, "command")
        assert.are.equal("Lightwork: Seal of Command, gone 1", box().eachBox.args.sealGone.get())
        set(client, { "eachBox", "sealGone" }, "Lightwork: Shimmer")
        assert.are.same({ played("shimmer") }, client.played, "picking plays it")
        set(client, { "eachBox", "sealSoon" }, "none")
        client.played = {}
        client:combat(true)
        cast(client, 20375)
        client:advance(31)
        assert.are.same({ played("shimmer") }, client.played)
        cast(client, 20166)
        client:advance(31)
        assert.are.same({ played("shimmer"), played("wisdom-soon-1"), played("wisdom-gone-1") }, client.played)
        client:combat(false)
        assert.are.equal("No custom sound", box().sealCast.values().game)
        assert.is_true(box().eachBox.args.sealCast.hidden())
        assert.is_false(box().eachBox.hidden())
        set(client, { "sealGone" }, "Lightwork: Low bell")
        assert.is_true(box().eachBox.args.sealGone.hidden())
        assert.is_false(box().eachBox.args.sealSoon.hidden())
        set(client, { "sealSoon" }, "none")
        assert.is_true(box().eachBox.hidden())
        client.played = {}
        client:combat(true)
        cast(client, 20166)
        client:advance(31)
        assert.are.same({ played("low-bell") }, client.played)
    end)
end)
