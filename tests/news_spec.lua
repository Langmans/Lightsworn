-- The toasts for what just happened (Core/News.lua), and those the modules give that way.

local ME, BO, CY = "Aldo Dawn", "Bo Lee", "Cy Moe"
local MIGHT, KINGS, FORTITUDE, LAY_ON_HANDS, SYMBOL = 19740, 20217, 1243, 633, 21177

local function paladin(name, surname, fields)
    local member = { name = name, surname = surname, class = "PALADIN" }
    for key, value in pairs(fields or {}) do
        member[key] = value
    end
    return member
end
local WYN = { name = "Wyn", surname = "Far", class = "WARRIOR" }

describe("a toast for news", function()
    local client, Addon, news

    local function start(opts)
        opts = opts or {}
        opts.known = opts.known or { MIGHT, KINGS, 25782 }
        client = NewClient(opts):login()
        Addon = client.Addon
        news = {}
        local Show = Addon.toasts.Show
        Addon.toasts.Show = function(toaster, info)
            news[#news + 1] = info
            return Show(toaster, info)
        end
    end
    ---The toasts with this key since the last look.
    local function told(key)
        local found = {}
        for _, info in ipairs(news) do
            if info.key == "remind:" .. key then found[#found + 1] = info end
        end
        news = {}
        return found
    end
    local function page(name)
        local config = LibStub("AceConfigRegistry-3.0"):GetOptionsTable("Lightwork", "dialog", "test-1")
        return name and config.args.modules.args[name].args or config.args.remind.args
    end

    describe("of who wants no more whispers", function()
        local function stop()
            client:group({ paladin("Bo", "Lee"), WYN })
            client:fire("CHAT_MSG_WHISPER", "!stop", BO)
            client:advance(0.5)
        end

        it("names them, once", function()
            start()
            stop()
            local toasts = told("stop")
            assert.are.equal(1, #toasts)
            assert.are.equal("Bo wants no more whispers", toasts[1].title)
            stop()
            assert.are.equal(0, #told("stop"))
        end)

        it("waits for the end of a fight", function()
            start()
            client:combat(true)
            stop()
            assert.are.equal(0, #told("stop"))
            client:combat(false)
            client:advance(6)
            assert.are.equal(1, #told("stop"))
            client:advance(20)
            assert.are.equal(0, #told("stop"))
        end)

        it("does not come when it is off, or all are", function()
            for _, key in ipairs({ "remindStop", "remindOn" }) do
                start()
                Addon.db.profile[key] = false
                stop()
                assert.are.equal(0, #told("stop"))
            end
            assert.is_true(page().remindStop.disabled())
        end)
    end)

    describe("of the paladins", function()
        local LEAD = { "Cy", "Moe" }
        local function join(...)
            client:group({ WYN, ... })
            client.units.player.leader = true
            client:advance(8)
        end

        it("names who came and who left; a click hands out anew", function()
            start()
            join()
            join(paladin("Bo", "Lee"))
            local toasts = told("paladins")
            assert.are.equal(1, #toasts)
            assert.are.equal("Other paladins than before", toasts[1].title)
            assert.are.equal("New: Bo", toasts[1].text)
            assert.are.equal("Click: hand out anew.", toasts[1].hint)
            toasts[1].OnClick()
            assert.is_truthy(next(Addon.plan.paladins[ME].assign))
            join(paladin(unpack(LEAD)))
            assert.are.equal("New: Cy; gone: Bo", told("paladins")[1].text)
            join(paladin(unpack(LEAD)))
            assert.are.equal(0, #told("paladins"))
            assert.are.same({}, client.errors)
        end)

        it("opens the window for who may not hand out", function()
            start()
            join()
            client:group({ WYN, paladin("Bo", "Lee", { leader = true }) })
            client.units.player.leader = false
            client:advance(8)
            local toast = told("paladins")[1]
            assert.are.equal("Click to open the window.", toast.hint)
            toast.OnClick()
            assert.is_true(Addon.window.frame:IsShown())
        end)

        it("is not for a group you just joined, one you left, or when it is off", function()
            start()
            join(paladin("Bo", "Lee"))
            client:group({}):advance(8)
            assert.are.equal(0, #told("paladins"))
            join()
            Addon.db.profile.remindPaladins = false
            join(paladin("Bo", "Lee"))
            assert.are.equal(0, #told("paladins"))
            Addon.db.profile.remindPaladins = true
            Addon:SetModuleOn("Blessings", false)
            join()
            assert.are.equal(0, #told("paladins"))
        end)

        it("counts nobody as gone who comes back at once", function()
            start()
            join(paladin("Bo", "Lee"))
            client:group({ WYN })
            join(paladin("Bo", "Lee"))
            assert.are.equal(0, #told("paladins"))
        end)
    end)

    describe("of your last group", function()
        local SELF = "SELF 101010nnnnnn@nnnnnnnnn"
        local function meet(...)
            client:group({ WYN, ... })
            client.units.player.leader = true
            client:receive(BO, SELF)
            client:advance(40)
        end
        local function part()
            meet(paladin("Bo", "Lee"))
            Addon:SetBlessing(BO, "WARRIOR", "might")
            client:advance(1)
            client:group({}):advance(8)
            told("paladins")
        end

        it("comes when its paladins are here again; a click puts back who gave what", function()
            start()
            part()
            meet(paladin("Bo", "Lee"))
            local toasts = told("paladins")
            assert.are.equal(1, #toasts)
            assert.are.equal("Your last group is here again", toasts[1].title)
            assert.are.equal("Bo", toasts[1].text)
            toasts[1].OnClick()
            assert.are.equal("might", Addon.plan.paladins[BO].assign.WARRIOR)
            client:advance(40)
            assert.are.equal(0, #told("paladins"))
            assert.are.same({}, client.errors)
        end)

        it("stays away for another group, when it is off, and when everybody gives that already", function()
            start()
            part()
            meet(paladin("Cy", "Moe"))
            assert.are.equal(0, #told("paladins"))
            start()
            part()
            Addon.db.profile.remindLast = false
            meet(paladin("Bo", "Lee"))
            assert.are.equal(0, #told("paladins"))
            start()
            part()
            client:group({ WYN, paladin("Bo", "Lee") })
            client.units.player.leader = true
            client:receive(BO, SELF)
            Addon:LoadLastGroup()
            client:advance(40)
            assert.are.equal(0, #told("paladins"))
        end)
    end)

    describe("of a gift", function()
        local function gift(spell)
            client.units.nameplate1 = { name = "Wyn", surname = "Far", class = "WARRIOR", level = 60 }
            client.units.player.sources = { [spell] = "nameplate1" }
            client:buff("player", spell, 1800)
        end

        it("says who gave you what, once a minute for each", function()
            start()
            gift(FORTITUDE)
            local toasts = told("gift")
            assert.are.equal(1, #toasts)
            assert.is_truthy(toasts[1].title:find("Wyn", 1, true))
            assert.are.equal(135000 + FORTITUDE, toasts[1].icon)
            gift(1126)
            assert.are.equal(0, #told("gift"))
        end)

        it("does not come when it is off, or in a dungeon", function()
            start()
            page("PassersBy").giftToast.set({ "giftToast" }, false)
            gift(FORTITUDE)
            assert.are.equal(0, #told("gift"))
            start()
            client.instance = "party"
            gift(FORTITUDE)
            assert.are.equal(0, #told("gift"))
            Addon:GetModule("PassersBy").db.profile.social = "never"
            assert.is_true(page("PassersBy").giftToast.disabled())
        end)
    end)

    it("says how many Symbols of Kings you bought", function()
        start()
        local profile = Addon:GetModule("Symbols").db.profile
        profile.buySymbols, client.symbols, client.money = true, 10, 1000000
        client:shop({ { id = SYMBOL, price = 3000 } })
        local toasts = told("bought")
        assert.are.equal("30 Symbols of Kings bought", toasts[1].title)
        assert.is_truthy(toasts[1].text)
        profile.boughtToast, client.symbols = false, 10
        client:shop({ { id = SYMBOL, price = 3000 } })
        assert.are.equal(0, #told("bought"))
    end)

    describe("of Lay on Hands", function()
        local function cast()
            client.cooldowns[LAY_ON_HANDS], client.cooldownTotals[LAY_ON_HANDS] = client.time + 60, 60
            client:fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", LAY_ON_HANDS)
            client:advance(10)
        end

        it("says once that it is ready again", function()
            start({ known = { MIGHT, LAY_ON_HANDS } })
            client:advance(10)
            assert.are.equal(0, #told("rescue"), "it was all along")
            cast()
            assert.are.equal(0, #told("rescue"))
            client:advance(60)
            assert.are.equal(1, #told("rescue"))
            client:advance(60)
            assert.are.equal(0, #told("rescue"))
        end)

        it("does not when it is off", function()
            start({ known = { MIGHT, LAY_ON_HANDS } })
            Addon:GetModule("Rescues").db.profile.readyToast = false
            cast()
            client:advance(60)
            assert.are.equal(0, #told("rescue"))
        end)
    end)
end)
