-- The Combat Tracker (Modules/CombatTracker): which buff goes where for a build, what the game's aura
-- containers are asked to draw, the preview, and ElvUI's aura bars.

local HOLY_SHIELD, UNSEALED, VENGEANCE, REDOUBT, RECKONING = 20925, 1310735, 20049, 20127, 20177
local INFUSION, FAVOR, IRON_CREED, JUDGEMENT = 426065, 20216, 1311034, 20271

---Logs in, with the buffs that are off at first on, unless `fresh`.
local function login(opts)
    opts = opts or {}
    opts.known = opts.known or { 19740, JUDGEMENT }
    local client = NewClient(opts)
    local module = client.Addon:GetModule("CombatTracker")
    if not opts.fresh then
        local places = module.defaults.char.places
        places.vengeance, places.judgement = "auto", "auto"
    end
    client:login()
    return client, module
end

---Where everything is: buff -> place.
local function places(module)
    local found = {}
    for _, placed in ipairs(module.layout) do
        found[placed.buff.key] = placed.place
    end
    return found
end

---The containers in use, by unit; without those of the wild lights (react_spec.lua).
local function live(client)
    local found = {}
    local build = client.Addon:GetModule("CombatTracker").build
    for _, container in ipairs(client.containers) do
        if container.on and container.parent == build then
            assert.is_nil(found[container.unit], "one container per unit")
            found[container.unit] = container
        end
    end
    return found
end

-- The tabs of the page, and the boxes whose settings go by their own key, unlike those of one bar.
local TABS = { "generalTab", "lookTab", "moveTab", "buffsTab" }
local BOXES = { "lookBox", "stacksBox", "motionBox", "appearBox", "placeBox" }

---The page's options by key, whatever box they are in.
local function options()
    local args =
        LibStub("AceConfigRegistry-3.0"):GetOptionsTable("Lightsworn", "dialog", "test-1").args.modules.args.CombatTracker.args
    return setmetatable({}, {
        __index = function(_, key)
            if args[key] then return args[key] end
            for _, tab in ipairs(TABS) do
                local found = args[tab].args
                if found[key] then return found[key] end
                for _, box in ipairs(BOXES) do
                    if found[box] and found[box].args[key] then return found[box].args[key] end
                end
            end
        end,
    })
end

---Sets an option at a path under the tracker's page, and lets it take effect.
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

describe("the tracker's layout", function()
    local BUILDS = {
        ["for retribution"] = {
            { UNSEALED, VENGEANCE },
            { seal = "leftOuter", judgement = "leftInner", echo = "rightOuter", vengeance = "rightInner" },
        },
        ["for protection"] = {
            { HOLY_SHIELD, REDOUBT, RECKONING, IRON_CREED },
            {
                seal = "leftOuter",
                holyStrike = "leftInner",
                holyShield = "rightOuter",
                redoubt = "rightInner",
                reckoning = "center",
            },
        },
        ["for holy"] = {
            { INFUSION, FAVOR },
            { seal = "leftOuter", judgement = "leftInner", infusion = "rightOuter", divineFavor = "center" },
        },
        ["for Reckoning without Holy Shield"] = {
            { REDOUBT, RECKONING },
            { seal = "leftOuter", judgement = "leftInner", redoubt = "rightOuter", reckoning = "center" },
        },
        ["for a shockadin"] = {
            { INFUSION, FAVOR, VENGEANCE },
            {
                seal = "leftOuter",
                infusion = "leftInner",
                vengeance = "rightOuter",
                judgement = "rightInner",
                divineFavor = "center",
            },
        },
        ["without talents"] = { {}, { seal = "leftOuter", judgement = "leftInner" } },
    }
    for name, build in pairs(BUILDS) do
        it("comes from the talents " .. name, function()
            local client, module = login({ traits = build[1] })
            assert.are.same(build[2], places(module))
            assert.are.same({}, client.errors)
        end)
    end

    it("takes a talent that is a spell in the book too", function()
        local _, module = login({ known = { HOLY_SHIELD } })
        assert.are.same({ seal = "leftOuter", holyShield = "rightOuter" }, places(module))
    end)

    it("puts a buff where you want it, and the others around it", function()
        local client, module = login({ traits = { UNSEALED, VENGEANCE } })
        set(client, { "placesBox", "vengeance" }, "rightOuter")
        assert.are.same({ seal = "leftOuter", judgement = "leftInner", vengeance = "rightOuter" }, places(module))
        set(client, { "placesBox", "echo" }, "rightInner")
        assert.are.equal("rightInner", places(module).echo)
        set(client, { "placesBox", "judgement" }, "never")
        assert.is_nil(places(module).judgement)
        assert.are.same({}, client.errors)
    end)

    it("sends who was on an arc you give away back to automatic; the middle has room for all", function()
        local client, module = login({ traits = { UNSEALED, VENGEANCE, RECKONING } })
        set(client, { "placesBox", "vengeance" }, "rightOuter")
        set(client, { "placesBox", "echo" }, "rightOuter")
        assert.are.equal("auto", module.db.char.places.vengeance)
        assert.are.equal("rightOuter", places(module).echo)
        assert.are.equal("rightInner", places(module).vengeance)
        set(client, { "placesBox", "echo" }, "center")
        set(client, { "placesBox", "vengeance" }, "center")
        local found = places(module)
        assert.are.same({ "center", "center", "center" }, { found.echo, found.vengeance, found.reckoning })
    end)

    it("keeps the place of a buff you don't have now; with both, the first one listed has the arc", function()
        local client, module = login({ traits = { VENGEANCE } })
        set(client, { "placesBox", "vengeance" }, "rightOuter")
        client.traits = { HOLY_SHIELD }
        client:fire("TRAIT_CONFIG_UPDATED"):advance(1)
        set(client, { "placesBox", "holyShield" }, "rightOuter")
        assert.are.equal("rightOuter", module.db.char.places.vengeance)
        client.traits = { HOLY_SHIELD, VENGEANCE }
        client:fire("TRAIT_CONFIG_UPDATED"):advance(1)
        assert.are.equal("rightOuter", places(module).holyShield)
        assert.are.equal("rightInner", places(module).vengeance)
    end)

    it("leaves out Vengeance and Judgement until you want them", function()
        local client, module = login({ fresh = true, traits = { UNSEALED, VENGEANCE } })
        assert.are.same({ seal = "leftOuter", echo = "rightOuter" }, places(module))
        set(client, { "placesBox", "vengeance" }, "auto")
        assert.are.equal("rightInner", places(module).vengeance)
    end)

    it("shows the defensive spells only when asked", function()
        local client, module = login({ known = { 642 } })
        assert.is_nil(places(module).defensive)
        set(client, { "placesBox", "defensive" }, "center")
        assert.are.equal("center", places(module).defensive)
    end)

    it("changes with the talents, once the fight is over", function()
        local client, module = login()
        client.traits = { VENGEANCE }
        client:combat(true):fire("TRAIT_CONFIG_UPDATED"):advance(1)
        assert.is_nil(places(module).vengeance)
        client:combat(false):advance(1)
        assert.are.equal("rightOuter", places(module).vengeance)
        client.traits = false
        client:fire("SPELLS_CHANGED"):advance(1)
        assert.are.equal("rightOuter", places(module).vengeance, "the client is loading")
        assert.are.same({}, client.errors)
    end)
end)

describe("what the game draws", function()
    it("is a slot per seal with all its ranks, in the seal's colour, running out with the time", function()
        local client, module = login()
        local slots = live(client).player.slots
        local command = slots["seal:command"]
        assert.are.equal("HELPFUL", command.filter)
        assert.is_true(command.spells[20375] and command.spells[20920])
        assert.is_nil(command.spells[21084])
        local bar = command.given.SetDurationBar
        assert.are.equal(1, bar.how.direction)
        assert.is_truthy(command.given.SetIcon and command.given.SetDurationText)
        assert.is_nil(command.given.SetApplicationBar)
        assert.are.equal(7, #module.buffs[1].variants)
        for _, variant in ipairs(module.buffs[1].variants) do
            assert.is_truthy(slots["seal:" .. variant.key])
        end
    end)

    it("looks for the buffs you already have once every slot is there", function()
        local client = login()
        for _, container in pairs(live(client)) do
            assert.are.equal(1, container.updates)
            assert.is_false(container.onBeforeSlots)
        end
    end)

    it("is your Judgement on the target, again for each target", function()
        local client = login()
        local target = live(client).target
        local wisdom = target.slots["judgement:wisdom"]
        assert.are.equal("HARMFUL|PLAYER", wisdom.filter)
        assert.is_true(wisdom.spells[20355])
        local before = target.updates
        client:target({ name = "Boar", npc = true, enemy = true })
        assert.are.equal(before + 1, target.updates)
    end)

    it("has the time in the first slot, and its piece alone for each other count", function()
        local client = login({ traits = { UNSEALED } })
        local slots = live(client).player.slots
        assert.is_truthy(slots["echo:fury"].given.SetDurationBar)
        assert.are.same({ [1311701] = true }, slots["echo:fury:3"].spells)
        assert.is_true(slots["echo:wisdom:3"].spells[1328206])
        assert.is_nil(slots["echo:fury:3"].given.SetDurationBar)
        assert.is_nil(slots["echo:fury:4"])
    end)

    it("is a full ring for what has no time", function()
        local client = login({ traits = { RECKONING, FAVOR } })
        local slots = live(client).player.slots
        assert.is_nil(slots["reckoning:reckoning"].given.SetDurationBar)
        assert.is_nil(slots["reckoning:reckoning"].given.SetDurationText)
        assert.is_truthy(slots["reckoning:reckoning"].given.SetIcon)
        assert.is_truthy(slots["reckoning:reckoning:4"].given.SetApplicationBar)
        assert.is_nil(slots["reckoning:reckoning:4"].given.SetDurationBar)
        assert.is_truthy(slots["divineFavor:divineFavor"])
    end)

    it("runs out straight down, or along the circle", function()
        local client = login({ traits = { VENGEANCE, RECKONING } })
        local function bar(key)
            return live(client).player.slots[key].given.SetDurationBar.region
        end
        assert.is_nil(rawget(bar("seal:fury"), "renderMode"))
        set(client, { "style" }, "round")
        assert.are.equal(1, bar("seal:fury").renderMode)
        assert.are.equal(1, bar("vengeance:vengeance").renderMode)
        assert.are.same({}, client.errors)
    end)

    it("has ElvUI's look with ElvUI: the font, a bordered and cropped icon, the backdrop's colour", function()
        local client = login({ elvui = true })
        set(client, { "icons" }, "square")
        local function look()
            local given = live(client).player.slots["seal:fury"].given
            local icon = given.SetIcon.region
            local bands = {}
            for _, texture in ipairs(client.textures) do
                if texture.alpha == 0.6 then bands[#bands + 1] = texture.vertexColor end
            end
            return icon, given.SetDurationText.region, bands[1]
        end
        local icon, text, band = look()
        assert.is_true(icon.elvCrop)
        assert.are.equal("Default", icon.parent.elvTemplate)
        assert.is_true(icon.parent.elvIgnoresUpdates, "the game closes it once the slot is made")
        assert.is_truthy(text.elvFont)
        assert.are.same({ 0.06, 0.07, 0.08 }, band)

        client = login()
        set(client, { "icons" }, "square")
        icon, text, band = look()
        assert.is_table(icon.parent.backdrop)
        assert.is_nil(rawget(text, "elvFont"))
        assert.are.same({ 0, 0, 0 }, band)
        assert.are.same({}, client.errors)
    end)

    it("has round icons, square ones with bars, or the ones you choose", function()
        for _, elvui in ipairs({ false, true }) do
            local client = login({ elvui = elvui })
            local function look()
                local icon = live(client).player.slots["seal:fury"].given.SetIcon.region
                return icon, icon.parent
            end
            local icon, box = look()
            assert.are.equal(1, #icon.masks)
            assert.is_truthy(icon.masks[1].texture:find("Mask"))
            assert.are.equal(icon:GetWidth(), icon.masks[1]:GetWidth())
            assert.is_nil(rawget(box, "backdrop"))
            assert.is_nil(rawget(box, "elvTemplate"))
            local near = math.abs(box.points[1][5])
            set(client, { "icons" }, "square")
            icon, box = look()
            assert.is_nil(rawget(icon, "masks"))
            assert.is_true(math.abs(box.points[1][5]) > near)
            set(client, { "icons" }, "look")
            set(client, { "look" }, "bar")
            assert.is_nil(rawget(look(), "masks"))
            set(client, { "icons" }, "round")
            assert.are.equal(1, #look().masks)
            assert.are.same({}, client.errors)
        end
    end)

    describe("has a shadow behind the icons", function()
        ---The shadow of the seal's icon, if there is one.
        local function shadow(client)
            local box = live(client).player.slots["seal:fury"].given.SetIcon.region.parent
            for _, texture in ipairs(client.textures) do
                if texture.parent == box and tostring(texture.texture):find("shadow%-") then return texture, box end
            end
        end

        it("in the shape of the icon, soft and black, unless you want none", function()
            local client = login()
            local round, box = shadow(client)
            assert.is_truthy(round.texture:find("shadow%-round$"))
            assert.are.same({ 0, 0, 0 }, { unpack(round.vertexColor, 1, 3) })
            assert.is_true(round:GetWidth() > box:GetWidth())
            set(client, { "icons" }, "square")
            assert.is_truthy(shadow(client).texture:find("shadow%-square$"))
            set(client, { "shadow" }, false)
            assert.is_nil(shadow(client))
            assert.are.same({}, client.errors)
        end)

        it("as Eltruism or WindTools has them, and none while those have them off", function()
            local client = login({ elvui = true, windtools = true })
            local round, box = shadow(client)
            assert.are.same({ 0.1, 0.2, 0.3, 0.6 }, round.vertexColor)
            assert.are.equal(box:GetWidth() + 2 * 5, round:GetWidth())
            ElvUI[1].private.WT.skins.shadow = false
            set(client, { "icons" }, "round")
            assert.is_nil(shadow(client))
            assert.are.same({}, client.errors)
        end)
    end)

    it("writes the time as ElvUI does its countdowns, while ElvUI's look and its countdowns are on", function()
        local function how(opts)
            return live((login(opts))).player.slots["seal:fury"].given.SetDurationText.how
        end
        local given = how({ elvui = true })
        assert.are.equal("auras", given.textFormatter.which)
        assert.is_nil(how({ elvui = true, elvuiNoCooldowns = true }))
        assert.is_nil(how({ elvui = true, saved = { profiles = { Default = { elvui = false } } } }))
        assert.is_nil(how())
    end)

    describe("comes in with an animation of LibAnimate", function()
        ---The steps the game plays on a slot, without what turns beside them.
        local function steps(client, key)
            for _, group in ipairs(live(client).player.slots[key].groups or {}) do
                local found = {}
                for _, animation in ipairs(group.animations) do
                    if animation.type ~= "Rotation" then found[#found + 1] = animation end
                end
                if found[1] and (not group.looping or #found < #group.animations) then return found end
            end
            return {}
        end
        local function ofType(client, key, type)
            local found = {}
            for _, animation in ipairs(steps(client, key)) do
                if animation.type == type then found[#found + 1] = animation end
            end
            return found
        end

        it("that fades and grows at first, each slot with all it has, a ring from its own middle", function()
            local client = login({ traits = { UNSEALED, RECKONING, FAVOR } })
            local grow = ofType(client, "seal:fury", "Scale")
            assert.are.same({ { 0.3, 0.3 }, { 1, 1 } }, { grow[1].scaleFrom, grow[1].scaleTo })
            assert.are.same({ "CENTER", 0, 0 }, grow[1].origin)
            assert.are.equal(0, ofType(client, "seal:fury", "Alpha")[1].fromAlpha)
            assert.is_truthy(ofType(client, "echo:fury:3", "Scale")[1], "with the pieces it comes with")
            local ring = ofType(client, "reckoning:reckoning", "Scale")[1].origin
            local other = ofType(client, "divineFavor:divineFavor", "Scale")[1].origin
            assert.are.same({ -34, 34 }, { ring[2], other[2] })
            assert.is_true(ring[3] < -100)
            assert.are.same({}, client.errors)
        end)

        it("whose steps end where the buff belongs, in the time you set", function()
            local client, module = login()
            set(client, { "appearTime" }, 0.8)
            local names = options().appear.values
            assert.are.equal("Bounce in down", names.bounceInDown)
            assert.is_nil(names.fadeOut)
            assert.is_truthy(names.heartBeat)
            for name in pairs(names) do
                if name ~= module.NO_ANIMATION then
                    set(client, { "appear" }, name)
                    local x, y, size, time, alpha = 0, 0, 1, 0, nil
                    for _, step in ipairs(steps(client, "seal:fury")) do
                        if step.type == "Translation" then
                            x, y = x + step.offset[1], y + step.offset[2]
                        elseif step.type == "Scale" then
                            size = size * step.scaleTo[1]
                        else
                            time, alpha = time + step.duration, step.toAlpha
                        end
                    end
                    for _, off in ipairs({ x, y, size - 1, time - 0.8, alpha - 1 }) do
                        assert.is_true(math.abs(off) < 0.001, name)
                    end
                end
            end
            assert.are.same({}, client.errors)
        end)

        it("eased as near as the game can, and never far away", function()
            local client = login()
            local function easing(name)
                set(client, { "appear" }, name)
                return steps(client, "seal:fury")[1].smoothing
            end
            assert.are.equal("IN_OUT", easing("pulse"))
            assert.are.equal("OUT", easing("bounceIn"))
            assert.are.equal("NONE", easing("fadeIn"))
            set(client, { "appear" }, "bounceInDown")
            assert.are.same({ 0, 60 }, steps(client, "seal:fury")[1].offset)
        end)

        it("or not at all, or another one for a bar", function()
            local client, module = login({ traits = { UNSEALED } })
            set(client, { "appear" }, module.NO_ANIMATION)
            assert.are.same({}, steps(client, "seal:fury"))
            set(client, { "ownBox", "buff" }, "seal")
            assert.are.equal("", options().ownBox.args.appear.sorting[1])
            set(client, { "ownBox", "appear" }, "fadeIn")
            assert.are.equal(1, #steps(client, "seal:fury"))
            assert.are.same({}, steps(client, "echo:fury"))
        end)
    end)

    it("is as see-through as you set, all of it or one bar, also once a buff has come in", function()
        local client, module = login({ traits = { UNSEALED } })
        ---How opaque the seal is: its dark band, what the game shows, and where its entrance ends.
        local function seal()
            local slot = live(client).player.slots["seal:fury"]
            local ends
            for _, animation in ipairs(slot.given.AddAuraAssignedAnimation.region.animations) do
                ends = animation.toAlpha or ends
            end
            local index
            for place, placed in ipairs(module.layout) do
                if placed.buff.key == "seal" then index = place end
            end
            local bands = {}
            for _, texture in ipairs(client.textures) do
                if texture.alpha == 0.9 then bands[#bands + 1] = texture end
            end
            return { bands[#bands - #module.layout + index].parent.alpha, slot.alpha, ends }
        end
        set(client, { "band" }, 0.9)
        set(client, { "appear" }, "fadeIn")
        assert.are.same({ 1, 1, 1 }, seal())
        set(client, { "opacity" }, 0.6)
        assert.are.same({ 0.6, 0.6, 0.6 }, seal())
        assert.are.equal(0.6, live(client).player.slots["echo:flash:2"].alpha)
        assert.is_true(options().ownBox.args.opacity.hidden(), "no bar picked yet")
        set(client, { "ownBox", "buff" }, "seal")
        local own = options().ownBox.args.opacity
        assert.are.equal(0.6, own.get())
        set(client, { "ownBox", "opacity" }, 0.3)
        assert.are.equal(0.3, own.get())
        assert.are.same({ 0.3, 0.3, 0.3 }, seal())
        assert.are.equal(0.6, live(client).player.slots["echo:fury"].alpha)
        set(client, { "ownBox", "opacity" }, 0.6)
        assert.are.same({}, module.db.profile.opacities, "the same as the others: follows them again")
        set(client, { "opacity" }, 1)
        assert.are.same({ 1, 1, 1 }, seal())
        assert.are.same({}, client.errors)
    end)

    it("has as much space between two arcs, in the middle and below the character as you set", function()
        local client, module = login({ traits = { UNSEALED, RECKONING, FAVOR } })
        module:SetPlace("seal", "leftOuter")
        module:SetPlace("echo", "leftInner")
        module:SetPlace("judgement", "rightOuter")
        client:advance(1)
        ---Where the middle of a buff's drawing is, and how large it is.
        local function at(key)
            for index, placed in ipairs(module.layout) do
                if placed.buff.key == key then
                    local shape = module.build.shapes[index]
                    local point = shape.frame.points[1]
                    return { point[4], point[5], shape.radius }
                end
            end
        end
        assert.are.same({ 0, 0, 150 }, at("seal"))
        assert.are.same({ 0, 0, 110 }, at("echo"))
        assert.are.same({ -34, -165, 24 }, at("reckoning"))
        local wide = module:PreviewArea():GetWidth()

        set(client, { "arcGap" }, 10)
        set(client, { "middleGap" }, 25)
        set(client, { "belowGap" }, 12)
        assert.are.same({ -25, 0, 150 }, at("seal"), "the outer one keeps its size")
        assert.are.same({ -25, 0, 100 }, at("echo"))
        assert.are.same({ 25, 0, 150 }, at("judgement"))
        assert.are.same({ -40, -165, 24 }, at("reckoning"))
        assert.are.same({ 40, -165, 24 }, at("divineFavor"))
        assert.are.equal(wide + 50, module:PreviewArea():GetWidth(), "the tour points at all of it")

        set(client, { "look" }, "bar")
        assert.are.same({ -25, 0, 150 }, at("seal"))
        assert.are.same({ 25, 0, 150 }, at("echo"), "50 beside the seal")
        assert.are.equal(-38 - 12, at("divineFavor")[2] - at("reckoning")[2], "one under the other")
        set(client, { "middleGap" }, -20)
        assert.are.equal(wide, module:PreviewArea():GetWidth())
        assert.are.same({}, client.errors)
    end)

    it("has a light run over the piece of each new stack, from a bar that glides to the count", function()
        local client = login({ traits = { UNSEALED, VENGEANCE } })
        local function slots()
            return live(client).player.slots
        end
        local flash = slots()["echo:flash:3"]
        assert.is_true(flash.spells[1311701] and flash.spells[1328206], "one for all the seals")
        local bar = flash.given.SetApplicationBar
        assert.are.same({ minApplications = 2, maxApplications = 3, interpolation = 1 }, bar.how)
        assert.is_nil(slots()["echo:flash:1"], "the first one comes with the buff")
        assert.is_nil(slots()["echo:flash:4"])
        assert.is_nil(slots()["seal:flash:2"])
        assert.is_truthy(slots()["vengeance:flash:5"])
        for _, stacks in ipairs({ "over", "fill" }) do
            set(client, { "stacks" }, stacks)
            assert.is_truthy(slots()["echo:flash:3"])
        end
        set(client, { "flash" }, false)
        assert.is_nil(slots()["echo:flash:3"])
        assert.is_truthy(slots()["echo:fury:3"])
        assert.are.same({}, client.errors)
    end)

    it("glides to full when a buff is renewed, unless you want it at once", function()
        local client = login({ traits = { UNSEALED } })
        local function how()
            return live(client).player.slots["seal:fury"].given.SetDurationBar.how
        end
        assert.are.same({ direction = 1, interpolation = 1 }, how())
        set(client, { "smooth" }, false)
        assert.are.same({ direction = 1 }, how())
        assert.are.same({}, client.errors)
    end)

    it("lets the piece of a lost stack run empty, unless you want it gone at once", function()
        local client = login({ traits = { UNSEALED, VENGEANCE } })
        local function gate(key)
            local slot = live(client).player.slots[key]
            return slot and slot.given.SetApplicationBar
        end
        local glides = { minApplications = 2, maxApplications = 3, interpolation = 1 }
        assert.are.same(glides, gate("echo:fury:3").how, "there one stack early, still empty")
        assert.is_nil(gate("echo:fury"), "the first piece goes with the buff")
        assert.are.same(glides, gate("vengeance:vengeance:3").how)
        assert.is_true(live(client).player.slots["vengeance:vengeance:5"].spells[20050])
        assert.is_nil(gate("vengeance:vengeance:6"))
        local at = { minApplications = 3, maxApplications = 3 }
        for _, stacks in ipairs({ "over", "fill" }) do
            set(client, { "stacks" }, stacks)
            assert.are.same(glides, gate("echo:fury:3").how)
            assert.are.same(glides, gate("vengeance:vengeance:3").how)
        end
        set(client, { "stacks" }, "rim")
        set(client, { "drain" }, false)
        assert.are.same(at, gate("echo:fury:3").how)
        assert.are.same(at, gate("vengeance:vengeance:3").how)
        assert.are.same({}, client.errors)
    end)

    it("has the pieces over the fill in the colour of their buff", function()
        local client, module = login({ traits = { VENGEANCE, 1310735 } })
        local function pieces(name)
            local made = #client.textures
            set(client, { "fill" }, name)
            local found = {}
            for index = made + 1, #client.textures do
                found[table.concat(client.textures[index].vertexColor or {}, " ")] = true
            end
            return found
        end
        set(client, { "stacks" }, "over")
        assert.is_true(pieces("solid")[table.concat(module:Color("fury"), " ")])
        assert.is_true(pieces("texture")[table.concat(module:Color("fury"), " ")], "over a painting too")
        assert.are.same({}, client.errors)
    end)

    it("has the buff's own texture, or a solid colour", function()
        local client, module = login({ traits = { VENGEANCE, FAVOR } })
        set(client, { "motion" }, "still")
        local function painted(from)
            local found = {}
            for index = from, #client.textures do
                local texture = client.textures[index]
                local name = tostring(texture.texture):match("materials\\(.+)$")
                if name then found[#found + 1] = { name, texture.vertexColor } end
            end
            return found
        end
        local function colorOf(list, name, nth)
            for _, entry in ipairs(list) do
                if entry[1] == name then
                    nth = nth - 1
                    if nth == 0 then return entry[2] end
                end
            end
        end
        local first = painted(1)
        assert.are.same({ 1, 1, 1 }, colorOf(first, "fury-arc-calm", 1))
        assert.are.same({ 1, 1, 1 }, colorOf(first, "divineFavor-ring-calm", 1))
        assert.are.same({ 1, 1, 1 }, colorOf(first, "vengeance-arc-calm", 1))
        for _, entry in ipairs(first) do
            local file = assert(io.open("Art/materials/" .. entry[1] .. ".tga", "rb"), entry[1])
            file:close()
        end
        assert.is_true(options().colorsBox.args.seals.hidden())

        local made = #client.textures
        set(client, { "style" }, "round")
        assert.is_true(#painted(made + 1) > 0)
        made = #client.textures
        set(client, { "fill" }, "solid")
        assert.is_true(#client.textures > made)
        assert.are.same({}, painted(made + 1))
        assert.is_false(options().colorsBox.args.seals.hidden())
        assert.are.same({}, client.errors)
    end)

    describe("has a texture that moves", function()
        ---What loops in a slot: of each animation its type, whose art it moves, and which way it turns.
        local function loops(slot)
            local found, rest = {}, {}
            for _, group in ipairs(slot.groups) do
                -- What turns is in the group it comes in with, if there is one.
                local moving = {}
                for _, animation in ipairs(group.animations) do
                    if animation.type == "Rotation" then moving[#moving + 1] = animation end
                end
                local into = moving[1] and found or rest
                if group.looping and not moving[1] then moving[1] = group.animations[1] end
                for _, first in ipairs(moving) do
                    assert.are.equal("REPEAT", group.looping)
                    local art = first.target.texture:match("materials\\(.+)$")
                    assert(io.open("Art/materials/" .. art .. ".tga", "rb"), art):close()
                    assert.is_true(#(first.target.masks or {}) <= 3, "the game takes no more")
                    local way = first.degrees and (first.degrees > 0 and " up right" or " up left") or ""
                    into[#into + 1] = first.type .. " " .. art .. way
                end
            end
            for _, other in ipairs(rest) do
                found[#found + 1] = other
            end
            return found
        end
        local function slots(client)
            return live(client).player.slots
        end

        it("round the arc at first, still if you like, or with an effect of its own per seal", function()
            local client, module = login({ traits = { UNSEALED, VENGEANCE } })
            assert.are.same({ "Rotation fury-wheel-calm up left" }, loops(slots(client)["seal:fury"]))
            assert.are.same({ "Rotation fury-wheel-calm up right" }, loops(slots(client)["echo:fury"]))
            assert.are.same({ "Rotation vengeance-wheel-calm up right" }, loops(slots(client)["vengeance:vengeance"]))
            set(client, { "motion" }, "alive")
            assert.are.same({
                "Rotation righteousness-wheel-calm up left",
                "Rotation lightning-wheel-calm up left",
                "Alpha lightning-wheel-calm",
            }, loops(slots(client)["seal:righteousness"]))
            assert.are.equal("Alpha flare-wheel-calm", loops(slots(client)["seal:crusader"])[3])
            local under
            for _, group in ipairs(slots(client)["seal:crusader"].groups) do
                for _, animation in ipairs(group.animations) do
                    local target = animation.target
                    if target and target.texture:find("crusader-wheel", 1, true) then under = target.vertexColor end
                end
            end
            assert.is_true(under[1] < 1, "darker, for the light to stand out")
            assert.are.same({
                "Rotation wisdom-wheel-calm up left",
                "Rotation glint-wheel-calm up left",
            }, loops(slots(client)["seal:wisdom"]))
            set(client, { "motion" }, "still")
            assert.are.same({}, loops(slots(client)["seal:righteousness"]))
            assert.are.same({}, client.errors)
        end)

        it("in the same animation as it grows, or the game turns it faster and faster", function()
            local client = login({ traits = { UNSEALED } })
            ---How many groups of a slot turn something, and how many move or grow it.
            local function groups(slot)
                local turning, growing, both = 0, 0, 0
                for _, group in ipairs(slot.groups) do
                    local kinds = {}
                    for _, animation in ipairs(group.animations) do
                        kinds[animation.type] = true
                    end
                    local grows = kinds.Scale or kinds.Translation
                    if kinds.Rotation then turning = turning + 1 end
                    if grows then growing = growing + 1 end
                    if kinds.Rotation and grows then both = both + 1 end
                end
                return { turning, growing, both }
            end
            set(client, { "motion" }, "alive")
            assert.are.same({ 1, 1, 1 }, groups(slots(client)["seal:righteousness"]))
            set(client, { "appear" }, "none")
            assert.are.same({ 2, 0, 0 }, groups(slots(client)["seal:righteousness"]))
            assert.are.same({}, client.errors)
        end)

        it("in every look: a bar's slides, a ring's turns", function()
            local client = login({ traits = { FAVOR } })
            set(client, { "motion" }, "alive")
            assert.are.same({
                "Rotation divineFavor-ring-calm up left",
                "Rotation sparks-ring-calm up left",
                "Alpha sparks-ring-calm",
            }, loops(slots(client)["divineFavor:divineFavor"]))
            set(client, { "look" }, "crescent")
            assert.are.equal("Rotation fury-wheel-bold up left", loops(slots(client)["seal:fury"])[1])
            set(client, { "look" }, "bar")
            assert.are.equal("TextureCoordTranslation fury-strip", loops(slots(client)["seal:fury"])[1])
            assert.are.same({ 0, 1 }, slots(client)["seal:fury"].groups[1].animations[1].offset)
            assert.are.same({}, client.errors)
        end)

        it("on an arc without a time too, but not when that runs out along the circle or has no texture", function()
            local client, module = login({ traits = { FAVOR } })
            module:SetPlace("divineFavor", "rightInner")
            client:advance(1)
            assert.are.same(
                { "Rotation divineFavor-wheel-calm up right" },
                loops(slots(client)["divineFavor:divineFavor"])
            )
            set(client, { "style" }, "round")
            assert.are.same({}, loops(slots(client)["seal:fury"]))
            set(client, { "style" }, "straight")
            set(client, { "fill" }, "solid")
            assert.are.same({}, loops(slots(client)["seal:fury"]))
            assert.is_true(options().motion.hidden())
            assert.are.same({}, client.errors)
        end)

        it("or not, for one bar; only where there is a painting to move", function()
            local client = login({ traits = { UNSEALED } })
            set(client, { "ownBox", "buff" }, "seal")
            assert.is_false(options().ownBox.args.motion.hidden())
            set(client, { "ownBox", "motion" }, "still")
            assert.are.same({}, loops(slots(client)["seal:fury"]))
            assert.are.equal(1, #loops(slots(client)["echo:fury"]))
            set(client, { "ownBox", "fill" }, "solid")
            assert.is_true(options().ownBox.args.motion.hidden())
            assert.are.same({}, client.errors)
        end)

        it("as fast as you like", function()
            local client = login()
            set(client, { "motion" }, "alive")
            ---Seconds for a third of a turn of each wheel, and for the first step of the light's rhythm.
            local function lengths()
                local found = {}
                for _, group in ipairs(slots(client)["seal:fury"].groups) do
                    local turns = false
                    for _, animation in ipairs(group.animations) do
                        if animation.type == "Rotation" then
                            turns = true
                            table.insert(found, 1, animation.duration * 120 / math.abs(animation.degrees))
                        end
                    end
                    if group.looping and not turns then found[#found + 1] = group.animations[1].duration end
                end
                assert.are.equal(3, #found)
                return found
            end
            assert.is_false(options().speed.hidden())
            local before = lengths()
            assert.is_true(before[1] >= 20, "calm at first")
            set(client, { "speed" }, 2)
            for index, seconds in ipairs(lengths()) do
                assert.near(before[index] / 2, seconds, 0.001)
            end
            assert.are.same({}, client.errors)
        end)

        it("in the preview as well", function()
            local client, module = login()
            set(client, { "motion" }, "still")
            module:SetPreview(true)
            local before = client.animated
            module:SetPreview(false)
            set(client, { "motion" }, "alive")
            local between = client.animated
            module:SetPreview(true)
            assert.is_true(client.animated - between > before)
            assert.are.same({}, client.errors)
        end)
    end)

    ---A function that gives the art drawn since it was last asked: name -> its textures.
    local function newArt(client)
        local seen = 0
        return function()
            local found = {}
            for index = seen + 1, #client.textures do
                local texture = client.textures[index]
                local name = tostring(texture.texture):match("Art\\(.+)$")
                if name then
                    found[name] = found[name] or {}
                    table.insert(found[name], texture)
                    assert(io.open("Art/" .. name:gsub("\\", "/") .. ".tga", "rb"), name):close()
                end
            end
            seen = #client.textures
            return found
        end
    end

    it("has the look you choose, in every style; a crescent and a band share their rings", function()
        local client = login({ traits = { VENGEANCE, RECKONING } })
        set(client, { "motion" }, "still")
        local drawn = newArt(client)
        local art = drawn()
        assert.is_truthy(art["tracker-arcs-calm"] and art["materials\\fury-arc-calm"])
        assert.is_truthy(art["tracker-rings-calm"] and art["materials\\reckoning-ring-calm"])
        set(client, { "look" }, "band")
        art = drawn()
        assert.is_truthy(art["tracker-arcs-band"] and art["materials\\fury-arc-band"])
        assert.is_truthy(art["tracker-rings-bold"] and art["materials\\reckoning-ring-bold"])
        assert.is_nil(art["tracker-arcs-calm"])
        set(client, { "style" }, "round")
        set(client, { "fill" }, "solid")
        drawn()
        set(client, { "look" }, "crescent")
        art = drawn()
        assert.is_truthy(art["tracker-round-arc-crescent"] and art["tracker-rings-bold"])
        assert.are.same({}, client.errors)
    end)

    it("has the pieces of a count in the buff's texture", function()
        local client, module = login({ traits = { UNSEALED, VENGEANCE, RECKONING } })
        local drawn = newArt(client)
        local art = drawn()
        assert.are.equal(3, #art["materials\\righteousness-arcrim-calm"])
        assert.are.same({ 1, 1, 1 }, art["materials\\righteousness-arcrim-calm"][1].vertexColor)
        assert.are.equal(5, #art["materials\\vengeance-arcrim-calm"])
        local ring = art["materials\\reckoning-ringrim-calm"][2]
        assert.are.same({ 0.125, 0.25, 0, 1 }, ring.crop)
        set(client, { "fill" }, "solid")
        assert.is_nil(drawn()["materials\\righteousness-arcrim-calm"])
        assert.are.same({}, client.errors)
    end)

    it("has a painting for every buff in every look, and for every one that stacks its rim", function()
        local _, module = login()
        local function assertArt(name)
            assert(io.open("Art/materials/" .. name .. ".tga", "rb"), name):close()
        end
        for _, buff in ipairs(module.buffs) do
            for _, variant in ipairs(buff.variants) do
                for _, kind in ipairs({ "wheel-calm", "wheel-bold", "strip" }) do
                    assertArt(variant.key .. "-" .. kind)
                end
                for _, kind in ipairs({ "arc-calm", "arc-crescent", "arc-band", "arc-bar", "ring-calm", "ring-bold" }) do
                    assertArt(variant.key .. "-" .. kind)
                    if buff.max then
                        assertArt(variant.key .. "-" .. kind:gsub("-", "rim-"))
                        if kind:find("ring") then assertArt(variant.key .. "-" .. kind:gsub("-", "fill-")) end
                    end
                end
            end
        end
    end)

    it("shows only the stacks you have, or the empty ones too, with room for them in the background", function()
        local client = login({ traits = { VENGEANCE } })
        local drawn = newArt(client)
        ---How many empty pieces there are, and how many backgrounds with room for a rim.
        local function counted()
            local empty, wide = 0, 0
            for _, texture in ipairs(drawn()["tracker-arcs-calm"]) do
                if texture.alpha == 0.45 then empty = empty + 1 end
                local column = math.min(texture.crop[1], texture.crop[2]) * 8
                if texture.alpha == 0.6 and column == 7 then wide = wide + 1 end
            end
            return empty, wide
        end
        assert.are.same({ 0, 0 }, { counted() })
        set(client, { "empty" }, true)
        assert.are.same({ 5, 1 }, { counted() })
        assert.are.same({}, client.errors)
    end)

    describe("with a bar texture of SharedMedia", function()
        local PATH = "Interface\\AddOns\\Pack\\Smooth"
        ---Another addon shares a texture.
        local function share()
            LibStub("LibSharedMedia-3.0"):Register("statusbar", "Smooth", PATH)
        end
        ---The textures made since number `from` that show the shared bar, or cut its shape out.
        local function made(client, from)
            local bars, cuts = {}, {}
            for index = from + 1, #client.textures do
                local texture = client.textures[index]
                if texture.texture == PATH then bars[#bars + 1] = texture end
                if tostring(texture.texture):find("tracker-round-", 1, true) then cuts[#cuts + 1] = texture end
            end
            return bars, cuts
        end

        it("cuts it to the shape, stands it up along an arc and gives it the buff's colour", function()
            local client, module = login({ traits = { VENGEANCE, FAVOR } })
            share()
            set(client, { "media" }, "Smooth")
            local before = #client.textures
            set(client, { "fill" }, "media")
            local bars, cuts = made(client, before)
            assert.is_true(#bars > 0)
            assert.are.equal(#bars, #cuts)
            assert.are.same(module:Color("righteousness"), bars[1].vertexColor)
            -- The bar's top is an arc's outer edge: the seal's is on the left, Vengeance's on the right.
            assert.are.same({ 1, 0, 0, 0, 1, 1, 0, 1 }, bars[1].crop)
            local turned = 0
            for _, bar in ipairs(bars) do
                if bar.crop and bar.crop[2] == 1 and bar.crop[6] == 0 then turned = turned + 1 end
            end
            assert.are.equal(1, turned)
            assert.are.equal("Interface\\AddOns\\Lightsworn\\Art\\tracker-round-arc-calm", cuts[1].texture)
            assert.are.equal("Interface\\AddOns\\Lightsworn\\Art\\tracker-round-ring-calm", cuts[#cuts].texture)
            assert.is_false(options().colorsBox.args.seals.hidden())

            before = #client.textures
            set(client, { "style" }, "round")
            bars, cuts = made(client, before)
            assert.is_true(#bars > 0)
            assert.are.equal(#bars, #cuts)
            assert.are.same({}, client.errors)
        end)

        it("is a solid colour when the texture is gone", function()
            local client = login()
            share()
            set(client, { "media" }, "Gone")
            local before = #client.textures
            set(client, { "fill" }, "media")
            assert.are.equal(0, #made(client, before))
            assert.is_true(#client.textures > before)
        end)

        it("is picked from a list that shows them, once that is the fill", function()
            local client = login()
            local media = options().media
            assert.are.equal("TakeYourPick-Statusbar", media.dialogControl)
            assert.is_truthy(LibStub("AceGUI-3.0"):GetWidgetVersion(media.dialogControl))
            share()
            assert.are.equal("Smooth", media.values().Smooth)
            assert.is_true(media.hidden())
            set(client, { "fill" }, "media")
            assert.is_false(media.hidden())
        end)
    end)

    it("has upright bars that are all as high, with the icon below and nothing to run out along a circle", function()
        local client = login({ traits = { UNSEALED, VENGEANCE } })
        local drawn = newArt(client)
        drawn()
        set(client, { "look" }, "bar")
        local art = drawn()
        local backs = {}
        for _, texture in ipairs(art["tracker-arcs-bar"]) do
            if texture.alpha == 0.6 then backs[#backs + 1] = texture:GetHeight() end
        end
        assert.are.same({ 270, 270, 270, 270 }, backs)
        assert.is_truthy(art["materials\\righteousness-arcrim-bar"] and art["tracker-rings-calm"] == nil)
        assert.is_true(options().style.disabled())
        set(client, { "style" }, "round")
        assert.is_nil(rawget(live(client).player.slots["seal:fury"].given.SetDurationBar.region, "renderMode"))
        set(client, { "look" }, "calm")
        assert.is_false(options().style.disabled())
        assert.are.equal(1, live(client).player.slots["seal:fury"].given.SetDurationBar.region.renderMode)
        assert.are.same({}, client.errors)
    end)

    describe("below the character", function()
        ---The frame of a buff's bar and the bar itself.
        local function lying(client, slot)
            local bar = live(client).player.slots[slot].given.SetDurationBar.region
            return bar, bar:GetWidth(), bar:GetHeight()
        end

        it("is a lying bar with upright bars, or whenever you want; else a ring", function()
            local client = login({ traits = { RECKONING } })
            set(client, { "motion" }, "still")
            local drawn = newArt(client)
            assert.is_truthy(drawn()["tracker-rings-calm"])
            set(client, { "look" }, "bar")
            local art = drawn()
            assert.is_nil(art["tracker-rings-calm"])
            assert.is_truthy(art["materials\\reckoning-strip"])
            set(client, { "below" }, "ring")
            assert.is_truthy(drawn()["tracker-rings-calm"])
            set(client, { "below" }, "bar")
            drawn()
            set(client, { "look" }, "calm")
            assert.is_nil(drawn()["tracker-rings-calm"])
            assert.are.same({}, client.errors)
        end)

        it("runs out from right to left, also along the border, with the icon at its left end", function()
            local client, module = login()
            module:SetPlace("seal", "center")
            set(client, { "below" }, "bar")
            local bar, width, height = lying(client, "seal:fury")
            assert.are.equal("HORIZONTAL", bar.orientation)
            assert.is_true(width > 5 * height)
            local icon = live(client).player.slots["seal:fury"].given.SetIcon.region.parent
            assert.is_true(icon.points[1][4] < -width / 2)
            set(client, { "swing" }, true)
            assert.is_true(module.build.swing:GetHeight() < height)
            assert.are.equal("HORIZONTAL", module.build.swing.orientation)
            -- Along the circle there is nothing to run.
            set(client, { "style" }, "round")
            assert.is_nil(rawget(lying(client, "seal:fury"), "renderMode"))
            assert.are.same({}, client.errors)
        end)

        it("has its stacks as pieces next to each other, in every way to show them", function()
            local client = login({ traits = { RECKONING } })
            set(client, { "below" }, "bar")
            set(client, { "empty" }, true)
            set(client, { "flash" }, false)
            for _, stacks in ipairs({ "rim", "over", "fill" }) do
                set(client, { "stacks" }, stacks)
                local slots = live(client).player.slots
                local before = -math.huge
                for count = 2, 4 do
                    local bar = slots["reckoning:reckoning:" .. count].given.SetApplicationBar.region
                    assert.are.equal("HORIZONTAL", bar.orientation)
                    local piece = bar.allPoints
                    local left = piece.points[1][4] - piece:GetWidth() / 2
                    assert.is_true(left > before)
                    before = left + piece:GetWidth()
                end
            end
            assert.are.same({}, client.errors)
        end)

        it("flows along the bar, and takes a shared texture as it is", function()
            local client = login({ traits = { FAVOR } })
            set(client, { "below" }, "bar")
            local slot = live(client).player.slots["divineFavor:divineFavor"]
            assert.are.equal("TextureCoordTranslation", slot.groups[1].animations[1].type)
            local drawn = newArt(client)
            drawn()
            set(client, { "back" }, "even")
            set(client, { "fill" }, "media")
            local shared ---@type table?
            for _, texture in ipairs(client.textures) do
                if texture.texture == LibStub("LibSharedMedia-3.0"):Fetch("statusbar", "Blizzard") then
                    shared = texture
                end
            end
            assert.is_truthy(shared)
            assert.is_nil(rawget(shared, "masks"))
            assert.are.same({}, client.errors)
        end)

        it("has one under the other, and under the rings when one bar has another look", function()
            local client, module = login({ traits = { FAVOR, RECKONING } })
            module:SetPlace("seal", "center")
            module.db.profile.own.divineFavor.look = "bar"
            set(client, { "scale" }, 1)
            set(client, { "look" }, "calm")
            module:QueueUpdate()
            client:advance(1)
            local y = {}
            for index, placed in ipairs(module.layout) do
                y[placed.buff.key] = module.build.shapes[index].y
            end
            assert.is_true(y.divineFavor < y.reckoning)
            set(client, { "below" }, "bar")
            local seen = {}
            for index, placed in ipairs(module.layout) do
                if placed.place == "center" then
                    local at = module.build.shapes[index].y
                    assert.is_nil(seen[at])
                    seen[at] = true
                end
            end
            assert.are.same({}, client.errors)
        end)
    end)

    it("lays the stacks over the fill with a dark edge, above the fill of every count", function()
        local client, module = login({ traits = { VENGEANCE, RECKONING } })
        local drawn = newArt(client)
        set(client, { "flash" }, false)
        drawn()
        set(client, { "stacks" }, "over")
        local art = drawn()
        assert.are.equal(5, #art["tracker-arcs-back-calm"])
        assert.are.equal(5, #art["tracker-arcs-over-calm"])
        assert.are.equal(4, #art["tracker-rings-over-calm"])
        assert.is_nil(art["materials\\vengeance-arcrim-calm"])
        assert.are.same(module:Color("vengeance"), art["tracker-arcs-over-calm"][2].vertexColor)
        local slots = live(client).player.slots
        local highest = slots["vengeance:vengeance"].given.SetDurationBar.region:GetFrameLevel()
        for _, piece in ipairs(art["tracker-arcs-over-calm"]) do
            assert.is_true(piece.parent:GetFrameLevel() > highest)
        end
        set(client, { "empty" }, true)
        art = drawn()
        assert.are.equal(10, #art["tracker-arcs-over-calm"])
        for _, piece in ipairs(art["tracker-arcs-over-calm"]) do
            assert.is_true(piece.parent:GetFrameLevel() > highest)
        end
        assert.are.same({}, client.errors)
    end)

    it("turns it round: the stacks are the fill, and the time runs along the border", function()
        local client, module = login({ traits = { UNSEALED, VENGEANCE, RECKONING } })
        set(client, { "motion" }, "still")
        local drawn = newArt(client)
        set(client, { "flash" }, false)
        drawn()
        set(client, { "stacks" }, "fill")
        local art = drawn()
        local pieces = art["materials\\righteousness-arc-calm"]
        table.remove(pieces, 1) -- the seal itself, whole
        assert.are.equal(3, #pieces)
        assert.is_true(pieces[2].crop[4] < pieces[1].crop[3], "a gap between two pieces, from the lower end up")
        assert.are.same({ 1, 1, 1 }, art["materials\\vengeance-arc-calm"][4].vertexColor)
        assert.are.equal(4, #art["materials\\reckoning-ringfill-calm"])
        assert.are.equal(5, #art["materials\\vengeance-arc-calm"])
        local slots = live(client).player.slots
        assert.is_truthy(slots["vengeance:vengeance"].given.SetDurationBar)
        assert.is_nil(slots["vengeance:vengeance:2"].given.SetDurationBar)
        assert.is_nil(slots["reckoning:reckoning"].given.SetDurationBar)
        -- What does not stack stays as it was.
        assert.is_truthy(art["materials\\fury-arc-calm"])
        local wide = 0
        for _, texture in ipairs(art["tracker-arcs-calm"]) do
            if texture.alpha == 0.6 and math.min(texture.crop[1], texture.crop[2]) * 8 == 7 then wide = wide + 1 end
        end
        assert.are.equal(2, wide, "room for the border behind the Echo and Vengeance")
        set(client, { "fill" }, "solid")
        art = drawn()
        -- The border of the time comes first, then a piece per count.
        assert.are.same({ 1, 1, 1 }, art["tracker-arcs-fill-calm"][1].vertexColor)
        assert.are.same(module:Color("righteousness"), art["tracker-arcs-fill-calm"][2].vertexColor)
        assert.are.same({}, client.errors)
    end)

    it("lets one bar have its own look, fill and stacks, and the rest follow the settings", function()
        local client, module = login({ traits = { UNSEALED, VENGEANCE } })
        set(client, { "motion" }, "still")
        local drawn = newArt(client)
        local box = { "ownBox" }
        local args = options().ownBox.args
        assert.is_true(args.look.hidden())
        assert.is_nil(args.buff.values()[""])
        assert.is_nil(args.buff.get())
        set(client, { box[1], "buff" }, "vengeance")
        args = options().ownBox.args
        assert.are.equal("vengeance", args.buff.get())
        assert.are.equal("", args.look.get({ "ownBox", "look" }))
        assert.is_false(args.stacks.hidden())
        drawn()
        set(client, { box[1], "look" }, "bar")
        local art = drawn()
        assert.is_truthy(art["materials\\vengeance-arc-bar"] and art["materials\\righteousness-arc-calm"])
        assert.is_nil(art["materials\\vengeance-arc-calm"])
        assert.is_false(options().style.disabled(), "the others still are arcs")
        set(client, { box[1], "stacks" }, "fill")
        art = drawn()
        assert.are.equal(5, #art["materials\\vengeance-arc-bar"])
        assert.is_truthy(art["tracker-arcs-fill-bar"] and art["materials\\righteousness-arcrim-calm"])
        assert.is_true(options().colorsBox.args.seals.hidden())
        set(client, { box[1], "fill" }, "solid")
        art = drawn()
        assert.is_truthy(art["tracker-arcs-fill-bar"] and art["materials\\righteousness-arc-calm"])
        assert.is_false(options().colorsBox.args.seals.hidden())
        set(client, { box[1], "look" }, "")
        assert.is_truthy(drawn()["tracker-arcs-fill-calm"])
        assert.are.equal("calm", module:Of(module.layout[1].buff, "look"))
        -- What does not stack has no choice for that.
        set(client, { box[1], "buff" }, "seal")
        assert.is_true(options().ownBox.args.stacks.hidden())
        assert.are.equal("", options().ownBox.args.fill.get({ "ownBox", "fill" }))
        assert.are.same({}, client.errors)
    end)

    it("lets one bar have its own shared texture", function()
        local client, module = login({ traits = { VENGEANCE } })
        set(client, { "ownBox", "buff" }, "vengeance")
        local library = LibStub("LibSharedMedia-3.0")
        local ROUGH = "Interface\\AddOns\\Pack\\Rough"
        library:Register("statusbar", "Rough", ROUGH)
        assert.are.equal("TakeYourPick-Statusbar", options().ownBox.args.media.dialogControl)
        assert.is_true(options().ownBox.args.media.hidden())
        set(client, { "ownBox", "fill" }, "media")
        assert.is_false(options().ownBox.args.media.hidden())
        assert.are.equal("Rough", options().ownBox.args.media.values().Rough)
        local before = #client.textures
        set(client, { "ownBox", "media" }, "Rough")
        local found = 0
        for index = before + 1, #client.textures do
            if client.textures[index].texture == ROUGH then found = found + 1 end
        end
        assert.are.equal(1, found)
        assert.are.equal("Blizzard", module.db.profile.media)
    end)

    it("has a background that fades inwards, or an even one", function()
        local client = login()
        local drawn = newArt(client)
        local function column()
            for _, texture in ipairs(drawn()["tracker-arcs-calm"]) do
                if texture.alpha == 0.6 then return math.min(texture.crop[1], texture.crop[2]) * 8 end
            end
        end
        assert.are.equal(6, column())
        set(client, { "back" }, "even")
        assert.are.equal(1, column())
    end)

    it("leaves the time out when you want none", function()
        local client = login()
        set(client, { "time" }, false)
        local slot = live(client).player.slots["seal:fury"]
        assert.is_nil(slot.given.SetDurationText)
        assert.is_truthy(slot.given.SetDurationBar)
    end)

    it("is made again only when something in it changed, and never in combat", function()
        local client = login()
        local made = #client.containers
        client:fire("SPELLS_CHANGED"):advance(1)
        set(client, { "scale" }, 1.5)
        assert.are.equal(made, #client.containers)
        set(client, { "colorsBox", "seals", "fury" }, 0.1, 0.2, 0.3)
        assert.are.equal(made + 2, #client.containers)
        assert.are.same({ 0.1, 0.2, 0.3 }, { options().colorsBox.args.seals.args.fury.get({ "fury" }) })
        client:combat(true)
        set(client, { "time" }, false)
        assert.are.equal(made + 2, #client.containers)
        client:combat(false):advance(1)
        assert.are.equal(made + 4, #client.containers)
        assert.are.same({}, client.errors)
    end)

    it("waits for the end of a fight that was on when the module started", function()
        local client, module = login()
        client.Addon:SetModuleOn("CombatTracker", false)
        client:combat(true)
        client.Addon:SetModuleOn("CombatTracker", true)
        client:advance(1)
        assert.are.same({}, live(client))
        assert.are.equal(1, module.frame.alpha)
        client:combat(false):advance(1)
        assert.is_truthy(live(client).player)
        assert.are.same({}, client.errors)
    end)

    it("stops with the module", function()
        local client = login()
        client.Addon:SetModuleOn("CombatTracker", false)
        assert.are.same({}, live(client))
        client.Addon:SetModuleOn("CombatTracker", true)
        client:advance(1)
        assert.is_truthy(live(client).player)
        assert.are.same({}, client.errors)
    end)

    it("says in the log when the game refuses it", function()
        local lines = {}
        _G.DLAPI = {
            DebugLog = function(_, _, text)
                lines[#lines + 1] = text
            end,
        }
        local client = NewClient({ known = {} })
        local create = _G.CreateFrame
        _G.CreateFrame = function(kind, ...)
            if kind == "AuraContainer" then error("no such frame") end
            return create(kind, ...)
        end
        client:login()
        _G.DLAPI = nil
        assert.are.same({}, client.errors)
        assert.is_truthy(table.concat(lines, "\n"):find("no such frame", 1, true))
    end)
end)

describe("when the tracker shows", function()
    local ENEMY = { name = "Boar", npc = true, enemy = true }

    it("is with an enemy targeted or in combat, unless you say else", function()
        local client, module = login()
        assert.are.equal(0, module.frame.alpha)
        client:target({ name = "Ana", class = "MAGE" })
        assert.are.equal(0, module.frame.alpha)
        client:target(ENEMY)
        assert.are.equal(1, module.frame.alpha)
        client:target(nil)
        client:combat(true)
        assert.are.equal(1, module.frame.alpha)
        client:combat(false)
        assert.are.equal(0, module.frame.alpha)
        set(client, { "show" }, "always")
        assert.are.equal(1, module.frame.alpha)
        set(client, { "show" }, "combat")
        client:target(ENEMY)
        assert.are.equal(0, module.frame.alpha)
        client:combat(true)
        assert.are.equal(1, module.frame.alpha)
    end)

    it("is where and as large as you set it", function()
        local client, module = login()
        set(client, { "scale" }, 2)
        set(client, { "x" }, 40)
        set(client, { "y" }, -60)
        assert.are.equal(2, module.frame.scale)
        assert.are.same({ "CENTER", UIParent, "CENTER", 20, -30 }, module.frame.points[1])
        assert.are.equal(1, #module.frame.points)
    end)
end)

describe("the preview", function()
    it("shows every place with an example, follows the options, and ends with a fight", function()
        local client, module = login({ traits = { VENGEANCE, RECKONING } })
        local containers = #client.containers
        set(client, { "preview" }, true)
        assert.is_true(options().preview.get())
        assert.are.equal(1, module.frame.alpha)
        assert.is_true(module.sample.shown)
        assert.is_false(module.build.shown)
        assert.are.equal(containers, #client.containers, "nothing of the game's")
        assert.is_true(client.animated > 0, "shows how a buff comes in")
        local sample = module.sample
        set(client, { "time" }, false)
        assert.are_not.equal(sample, module.sample)
        assert.is_true(module.sample.shown)
        client:combat(true)
        assert.is_false(options().preview.get())
        assert.is_false(module.sample.shown)
        assert.is_true(module.build.shown)
        assert.is_true(options().preview.disabled())
        assert.are.same({}, client.errors)
    end)

    it("ends with the options, in a window or in the game's own", function()
        local client, module = login()
        client.Addon:OpenOptions()
        set(client, { "preview" }, true)
        assert.is_true(module.previewing)
        client.Addon:OpenOptions()
        client:nextFrame()
        assert.is_false(module.previewing)
        SettingsPanel:Show()
        set(client, { "preview" }, true)
        SettingsPanel:Hide()
        assert.is_false(module.previewing)
        assert.is_false(module.sample.shown)
        assert.are.same({}, client.errors)
    end)

    it("ends when the module stops, and with its switch", function()
        local client, module = login()
        set(client, { "preview" }, true)
        set(client, { "preview" }, false)
        assert.is_false(module.sample.shown)
        assert.are.equal(0, module.frame.alpha)
        set(client, { "preview" }, true)
        client.Addon:SetModuleOn("CombatTracker", false)
        assert.is_false(module.previewing)
        assert.is_false(module.frame.shown)
    end)
end)

describe("the tracker's options", function()
    it("name each buff and say where automatic puts it", function()
        local client = login({ traits = { UNSEALED, VENGEANCE } })
        local box = options().placesBox.args
        assert.is_truthy(box.echo.name:find("Unsealed Wrath", 1, true))
        assert.are.equal("Automatic (Right, outer)", box.echo.values.auto)
        assert.are.equal("Automatic (Right, inner)", box.vengeance.values.auto)
        for key, name in pairs({ seal = "Your seal", defensive = "Divine Shield and the like" }) do
            assert.is_truthy(box[key].name:find("^|T%d+:.+|t " .. name .. "$"), "an icon before " .. name)
        end
        assert.are.equal("Automatic", box.defensive.values.auto)
        assert.are.equal("Automatic (not shown)", box.reckoning.values.auto)
        assert.are.equal("auto", box.echo.get({ "placesBox", "echo" }))
        local groups = options().colorsBox.args
        assert.is_truthy(groups.seals.args.righteousness.name:find("Seal of Righteousness", 1, true))
        assert.is_truthy(groups.buffs.args.holyShield)
        assert.is_truthy(groups.buffs.args.vengeance.name:find("Vengeance", 1, true))
        assert.is_truthy(groups.buffs.args.reckoning)
        assert.is_true(groups.seals.hidden(), "a texture has its own colours")
        set(client, { "stacks" }, "over")
        assert.is_false(options().colorsBox.args.seals.hidden(), "but not the pieces over it")
        set(client, { "stacks" }, "rim")
        set(client, { "fill" }, "solid")
        assert.is_false(options().colorsBox.args.seals.hidden())
    end)

    it("keep the places per character, the rest per profile", function()
        local client = login()
        set(client, { "placesBox", "judgement" }, "never")
        set(client, { "scale" }, 1.4)
        assert.are.equal(1.4, options().scale.get({ "CombatTracker", "scale" }))
        client:logout()
        client = NewClient({ saved = Saved(), known = { JUDGEMENT } }):login()
        local module = client.Addon:GetModule("CombatTracker")
        assert.are.equal("never", module.db.char.places.judgement)
        assert.are.equal(1.4, module.db.profile.scale)
        client.Addon.db:SetProfile("Other")
        client:advance(1)
        assert.are.equal("never", module.db.char.places.judgement)
        assert.are.equal(1, module.frame.scale)
        assert.are.same({}, client.errors)
    end)
end)

describe("a module's reset", function()
    it("puts its settings back, also those of the character, and leaves the rest", function()
        local client, module = login({ fresh = true })
        set(client, { "motion" }, "alive")
        set(client, { "placesBox", "seal" }, "center")
        client.Addon.db.profile.barSize = 40
        local reset = options().reset
        assert.is_truthy(reset.confirm)
        assert.is_false(reset.hidden())
        reset.func()
        client:advance(1)
        assert.are.equal("flow", module.db.profile.motion)
        assert.are.same({ seal = "leftOuter" }, places(module))
        assert.is_true(module:IsEnabled())
        assert.are.equal(40, client.Addon.db.profile.barSize)
        assert.are.same({}, client.errors)
    end)
end)

describe("a change of seal", function()
    local RIGHTEOUSNESS, COMMAND = 20154, 20375
    local function cast(client, spell)
        client:fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", spell)
    end

    it("fades the old one out where it was, under the new one", function()
        local client, module = login()
        cast(client, RIGHTEOUSNESS)
        assert.is_nil(module.build.ghosts.righteousness, "there was none")
        client:combat(true):advance(12)
        cast(client, COMMAND)
        local ghost = module.build.ghosts.righteousness
        assert.near(0.6, ghost.bar.value, 0.03)
        assert.is_true(ghost.frame.shown)
        local fade = ghost.fade.animations[1]
        assert.are.same({ 1, 0, 0.4 }, { fade.fromAlpha, fade.toAlpha, fade.duration })
        ghost.fade.scripts.OnFinished()
        assert.is_false(ghost.frame.shown)
        cast(client, RIGHTEOUSNESS)
        client:advance(3)
        cast(client, COMMAND)
        assert.are.equal(ghost, module.build.ghosts.righteousness, "made once")
        assert.near(0.9, ghost.bar.value, 0.01)
        assert.are.same({}, client.errors)
    end)

    it("does nothing for the same seal again, one that ran out, or without an animation", function()
        local client, module = login()
        cast(client, RIGHTEOUSNESS)
        cast(client, RIGHTEOUSNESS)
        client:advance(31)
        cast(client, COMMAND)
        assert.are.same({}, module.build.ghosts)
        set(client, { "appear" }, "none")
        cast(client, RIGHTEOUSNESS)
        assert.are.same({}, module.build.ghosts)
        module:SetPlace("seal", "never")
        set(client, { "appear" }, "zoomIn")
        cast(client, COMMAND)
        assert.are.same({}, module.build.ghosts)
        assert.are.same({}, client.errors)
    end)
end)

describe("ElvUI's aura bars", function()
    local function elv(client)
        local E = ElvUI[1]
        local groups = E.db.unitframe.units.player.aurabar.friendlyFilter.filterLists
        return E.global.unitframe.aurafilters, groups, client
    end

    it("hide what the tracker shows, on top of what they hid, and get their own list back", function()
        local client, module = login({ elvui = true, traits = { VENGEANCE } })
        local filters, groups = elv(client)
        groups.group1.useBlocklist = true
        filters.Blacklist.spells[111] = { enable = true, priority = 0 }
        filters.Blacklist.spells[222] = { enable = false, priority = 0 }
        assert.is_false(options().auraBars.hidden())
        assert.is_false(options().auraBars.get())
        set(client, { "auraBars" }, true)
        assert.is_true(options().auraBars.get())
        assert.are.equal("Shown elsewhere 1", groups.group1.blockList)
        local spells = filters["Shown elsewhere 1"].spells
        assert.is_true(spells[20289].enable and spells[20375].enable and spells[20050].enable and spells[111].enable)
        assert.is_nil(spells[222])
        assert.is_nil(spells[20355], "a debuff of the target")
        assert.is_nil(spells[1311701], "not in this build")
        assert.are.equal("Blacklist", groups.group2.blockList, "a group that is off")
        assert.is_nil(filters.Blacklist.spells[20289])
        assert.are.equal(1, client.elvUpdated)

        client.traits = { UNSEALED }
        client:fire("TRAIT_CONFIG_UPDATED"):advance(1)
        spells = filters["Shown elsewhere 1"].spells
        assert.is_true(spells[1311701].enable)
        assert.is_nil(spells[20050])
        assert.are.equal(2, client.elvUpdated)
        client:fire("SPELLS_CHANGED"):advance(1)
        assert.are.equal(2, client.elvUpdated, "nothing new")

        set(client, { "auraBars" }, false)
        assert.are.equal("Blacklist", groups.group1.blockList)
        assert.is_true(groups.group1.useBlocklist)
        assert.is_nil(filters["Shown elsewhere 1"])
        assert.are.same({}, client.errors)
        assert.is_truthy(module)
    end)

    it("show the buffs again while the tracker is off", function()
        local client = login({ elvui = true })
        local filters, groups = elv(client)
        set(client, { "auraBars" }, true)
        client.Addon:SetModuleOn("CombatTracker", false)
        assert.is_false(groups.group1.useBlocklist)
        assert.are.equal("Blacklist", groups.group1.blockList)
        client.Addon:SetModuleOn("CombatTracker", true)
        client:advance(1)
        assert.are.equal("Shown elsewhere 1", groups.group1.blockList)
        assert.is_truthy(filters["Shown elsewhere 1"])
    end)

    it("move from the list the tracker had before the library", function()
        local client = login({ elvui = true })
        local filters, groups = elv(client)
        client.Addon:GetModule("CombatTracker").db.global.auraBars.DPS =
            { group1 = { useBlocklist = false, blockList = "Blacklist" } }
        groups.group1.useBlocklist, groups.group1.blockList = true, "Lightsworn 1"
        filters["Lightsworn 1"] = { type = "Blacklist", spells = {} }
        client:fire("SPELLS_CHANGED"):advance(1)
        assert.are.equal("Shown elsewhere 1", groups.group1.blockList)
        assert.is_nil(filters["Lightsworn 1"])
        set(client, { "auraBars" }, false)
        assert.are.equal("Blacklist", groups.group1.blockList)
    end)

    it("are no option without ElvUI or its unit frames", function()
        login()
        assert.is_true(options().auraBars.hidden())
        login({ elvui = true })
        ElvUI[1].private.unitframe.enable = false
        assert.is_true(options().auraBars.hidden())
    end)
end)

describe("the tracker's sounds", function()
    local BELL, GONG = "Interface\\AddOns\\Pack\\Bell.ogg", "Interface\\AddOns\\Pack\\Gong.ogg"
    local FILES = { Bell = BELL, Gong = GONG }
    local ADDED, STACKED, REMOVED = 0, 1, 2

    local function share(files)
        for name, file in pairs(files or FILES) do
            LibStub("LibSharedMedia-3.0"):Register("sound", name, file)
        end
    end

    ---What is set to sound: "file trigger" -> the spells.
    local function sounding(client)
        local found = {}
        for _, sound in pairs(client.auraSounds) do
            assert.are.equal("player", sound.unit)
            local key = sound.file .. " " .. sound.trigger
            found[key] = found[key] or {}
            found[key][sound.spell] = true
        end
        return found
    end

    it("are off at first but for the seal, with sounds of the addon's own that others can use too", function()
        local client = login({ traits = { VENGEANCE } })
        assert.are.same({}, client.auraSounds)
        local box = options().soundsBox.args
        assert.are.equal("each", box.sealGone.get({ "soundsBox", "sealGone" }))
        assert.are.equal("each", box.sealSoon.get({ "soundsBox", "sealSoon" }))
        assert.are.equal("Each seal its own", box.sealSoon.values().each)
        assert.are.same({ "each", "none" }, { unpack(box.sealSoon.sorting(), 1, 2) })
        assert.are.same({
            "none",
            "Lightsworn: Bright blade",
            "Lightsworn: Daybreak",
            "Lightsworn: Doomgong",
            "Lightsworn: Fading light",
            "Lightsworn: Fervor",
            "Lightsworn: Holy chime",
            "Lightsworn: Icefall",
            "Lightsworn: Low bell",
            "Lightsworn: Mending",
            "Lightsworn: Quake",
            "Lightsworn: Rime",
            "Lightsworn: Seal of Command, cast 1",
            "Lightsworn: Seal of Command, cast 2",
            "Lightsworn: Seal of Command, cast 3",
            "Lightsworn: Seal of Command, fading 1",
            "Lightsworn: Seal of Command, fading 2",
            "Lightsworn: Seal of Command, fading 3",
            "Lightsworn: Seal of Command, gone 1",
            "Lightsworn: Seal of Command, gone 2",
            "Lightsworn: Seal of Command, gone 3",
            "Lightsworn: Seal of Fury, cast 1",
            "Lightsworn: Seal of Fury, cast 2",
            "Lightsworn: Seal of Fury, cast 3",
            "Lightsworn: Seal of Fury, fading 1",
            "Lightsworn: Seal of Fury, fading 2",
            "Lightsworn: Seal of Fury, fading 3",
            "Lightsworn: Seal of Fury, gone 1",
            "Lightsworn: Seal of Fury, gone 2",
            "Lightsworn: Seal of Fury, gone 3",
            "Lightsworn: Seal of Justice, cast 1",
            "Lightsworn: Seal of Justice, cast 2",
            "Lightsworn: Seal of Justice, cast 3",
            "Lightsworn: Seal of Justice, fading 1",
            "Lightsworn: Seal of Justice, fading 2",
            "Lightsworn: Seal of Justice, fading 3",
            "Lightsworn: Seal of Justice, gone 1",
            "Lightsworn: Seal of Justice, gone 2",
            "Lightsworn: Seal of Justice, gone 3",
            "Lightsworn: Seal of Light, cast 1",
            "Lightsworn: Seal of Light, cast 2",
            "Lightsworn: Seal of Light, cast 3",
            "Lightsworn: Seal of Light, fading 1",
            "Lightsworn: Seal of Light, fading 2",
            "Lightsworn: Seal of Light, fading 3",
            "Lightsworn: Seal of Light, gone 1",
            "Lightsworn: Seal of Light, gone 2",
            "Lightsworn: Seal of Light, gone 3",
            "Lightsworn: Seal of Righteousness, cast 1",
            "Lightsworn: Seal of Righteousness, cast 2",
            "Lightsworn: Seal of Righteousness, cast 3",
            "Lightsworn: Seal of Righteousness, fading 1",
            "Lightsworn: Seal of Righteousness, fading 2",
            "Lightsworn: Seal of Righteousness, fading 3",
            "Lightsworn: Seal of Righteousness, gone 1",
            "Lightsworn: Seal of Righteousness, gone 2",
            "Lightsworn: Seal of Righteousness, gone 3",
            "Lightsworn: Seal of Wisdom, cast 1",
            "Lightsworn: Seal of Wisdom, cast 2",
            "Lightsworn: Seal of Wisdom, cast 3",
            "Lightsworn: Seal of Wisdom, fading 1",
            "Lightsworn: Seal of Wisdom, fading 2",
            "Lightsworn: Seal of Wisdom, fading 3",
            "Lightsworn: Seal of Wisdom, gone 1",
            "Lightsworn: Seal of Wisdom, gone 2",
            "Lightsworn: Seal of Wisdom, gone 3",
            "Lightsworn: Seal of the Crusader, cast 1",
            "Lightsworn: Seal of the Crusader, cast 2",
            "Lightsworn: Seal of the Crusader, cast 3",
            "Lightsworn: Seal of the Crusader, fading 1",
            "Lightsworn: Seal of the Crusader, fading 2",
            "Lightsworn: Seal of the Crusader, fading 3",
            "Lightsworn: Seal of the Crusader, gone 1",
            "Lightsworn: Seal of the Crusader, gone 2",
            "Lightsworn: Seal of the Crusader, gone 3",
            "Lightsworn: Shimmer",
            "Lightsworn: Soft tick",
            "Lightsworn: Thunderhead",
            "Lightsworn: Volley",
            "Lightsworn: War drum",
        }, box.soundGain.sorting())
        local library = LibStub("LibSharedMedia-3.0")
        for index, name in ipairs(box.soundGain.sorting()) do
            local file = index > 1 and library:Fetch("sound", name, true):match("Sounds\\(.+)$")
            if file then assert(io.open("Sounds/" .. file, "rb"), name):close() end
        end
        set(client, { "soundsBox", "soundGain" }, "Lightsworn: Shimmer")
        assert.are.same({ "Interface\\AddOns\\Lightsworn\\Sounds\\shimmer.ogg Master" }, client.played)
        assert.is_truthy(next(client.auraSounds))
    end)

    describe("for the seal", function()
        ---@param file string in Sounds
        local function played(file)
            return "Interface\\AddOns\\Lightsworn\\Sounds\\" .. file .. ".ogg Master"
        end
        local SOON, GONE = played("command-soon-1"), played("command-gone-1")
        local GAME = { [567953] = true, [568511] = true, [569015] = true } -- the game's own, one for every seal
        local function cast(client, spell, unit)
            client:fire("UNIT_SPELLCAST_SUCCEEDED", unit or "player", "cast", spell)
        end
        ---@return table client where every seal has its own sound when it is cast
        local function voiced()
            local client, module = login()
            set(client, { "soundsBox", "sealCast" }, "each")
            return client, module
        end
        ---@return boolean whether the question is up
        local function asks(client)
            return client.popup ~= nil and client.popup.shown
        end

        it("sound as in the game until you say otherwise: it asks after the first one", function()
            local client = login()
            cast(client, JUDGEMENT)
            assert.is_false(asks(client))
            client:fire("UNIT_SPELLCAST_SENT", "player", nil, "cast", 20375)
            cast(client, 20375)
            assert.are.same({}, client.muted)
            assert.are.same({}, client.played)
            assert.is_true(asks(client))
            assert.is_truthy(client.popup.said:find("Lightsworn can give each seal its own", 1, true))
            assert.are.equal("Lightsworn's", client.popup.info.button1)
            client:choose(3)
            assert.is_truthy(client.played[1]:find("command%-cast%-[123]%.ogg"), "to hear it first")
            assert.is_true(asks(client), "and choose after")
            client:choose(1)
            assert.is_false(asks(client))
            assert.are.equal("each", options().soundsBox.args.sealCast.get({ "soundsBox", "sealCast" }))
            client.popup = nil
            cast(client, 20375)
            assert.is_false(asks(client))
        end)

        it("are asked about after the fight, and not again when you keep the game's", function()
            local client = login()
            client:combat(true)
            cast(client, 20375)
            assert.is_false(asks(client))
            client:combat(false)
            assert.is_true(asks(client))
            client:choose(2)
            client.popup = nil
            cast(client, 20375)
            client:combat(true)
            client:combat(false)
            assert.is_false(asks(client))
            assert.are.equal("game", options().soundsBox.args.sealCast.get({ "soundsBox", "sealCast" }))
        end)

        it("are not asked about when you chose already, or with the module off", function()
            local client = voiced()
            cast(client, 20375)
            assert.is_false(asks(client))
            local other, module = login()
            other:combat(true)
            cast(other, 20375)
            module:Disable()
            other:combat(false)
            assert.is_false(asks(other))
        end)

        it("have one of their own for the cast, in place of the game's", function()
            local client = voiced()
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

        it("leave the game's when you want that, for other spells, and for a seal that does not show", function()
            local client = login()
            client:fire("UNIT_SPELLCAST_SENT", "player", nil, "cast", JUDGEMENT)
            client:fire("UNIT_SPELLCAST_SENT", "player", nil, "cast", SECRET)
            assert.are.same({}, client.muted)
            client:fire("UNIT_SPELLCAST_SENT", "player", nil, "cast", 20375)
            cast(client, 20375)
            assert.are.same({}, client.muted)
            set(client, { "soundsBox", "sealCast" }, "each")
            set(client, { "placesBox", "seal" }, "never")
            client:fire("UNIT_SPELLCAST_SENT", "player", nil, "cast", 20375)
            cast(client, 20375)
            assert.are.same({}, client.muted)
            assert.are.same({}, client.played)
        end)

        it("can stay the game's for one seal, while another has its own", function()
            local client = voiced()
            client.weapon, client.kits = { 19364, Enum.ItemWeaponSubclass.Sword2H }, {}
            set(client, { "soundsBox", "eachBox", "seal" }, "command")
            local box = options().soundsBox.args.eachBox.args
            assert.are.equal("As in the game", box.sealCast.values().game)
            assert.is_nil(box.sealSoon.values().game, "the game has no sound for that")
            set(client, { "soundsBox", "eachBox", "sealCast" }, "game")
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
            local client = voiced()
            local box = function()
                return options().soundsBox.args.eachBox.args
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
            set(client, { "soundsBox", "eachBox", "seal" }, "command")
            assert.are.equal("varied", box().sealCast.get())
            assert.are.equal("A different one each time", box().sealCast.values().varied)
            assert.are.equal(
                "Lightsworn: Seal of Command, fading 1",
                box().sealSoon.get(),
                "a warning is always the same"
            )
            set(client, { "soundsBox", "eachBox", "sealCast" }, "Lightsworn: Seal of Command, cast 2")
            client.played = {}
            cast(client, 20375)
            cast(client, 20375)
            assert.are.same({ played("command-cast-2"), played("command-cast-2") }, client.played)
            client.played = {}
            set(client, { "soundsBox", "eachBox", "sealGone" }, "varied")
            assert.is_truthy(client.played[1]:find("command%-gone%-[123]%.ogg"), "picking plays one")
        end)

        it("have the weapon in your hand in the cast: its swing, and then its blow", function()
            local client = voiced()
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
            local client = voiced()
            client.kits = {}
            cast(client, 20375)
            client.weapon = { 1, 10 } -- a staff
            cast(client, 20375)
            client.weapon = { 19364, Enum.ItemWeaponSubclass.Sword2H }
            assert.is_true(options().soundsBox.args.sealWeapon.get({ "soundsBox", "sealWeapon" }))
            set(client, { "soundsBox", "sealWeapon" }, false)
            cast(client, 20375)
            set(client, { "soundsBox", "sealWeapon" }, true)
            for _, sound in ipairs({ "game", "none" }) do
                set(client, { "soundsBox", "sealCast" }, sound)
                assert.is_true(options().soundsBox.args.sealWeapon.hidden())
                cast(client, 20375)
            end
            client:advance(1)
            assert.are.same({}, client.kits)
        end)

        it("leave the weapon out for a seal that has no sound of its own", function()
            local client = voiced()
            client.weapon, client.kits = { 19364, Enum.ItemWeaponSubclass.Sword2H }, {}
            set(client, { "soundsBox", "eachBox", "seal" }, "command")
            set(client, { "soundsBox", "eachBox", "sealCast" }, "none")
            client.kits = {}
            cast(client, 20375)
            client:advance(1)
            assert.are.same({}, client.kits)
        end)

        it("have the weapon in what you listen to", function()
            local client = login()
            client.weapon = { 19364, Enum.ItemWeaponSubclass.Sword2H }
            cast(client, 20375)
            assert.are.same({}, client.kits)
            client:choose(3)
            assert.are.same({ "237 Master", "131 Master" }, client.kits)
        end)

        it("can be cast in silence", function()
            local client = login()
            set(client, { "soundsBox", "sealCast" }, "none")
            client:fire("UNIT_SPELLCAST_SENT", "player", nil, "cast", 20375)
            cast(client, 20375)
            assert.are.same(GAME, client.muted)
            assert.are.same({}, client.played)
        end)

        it("give the game's back with the module off, and after a reload in between", function()
            local client, module = voiced()
            client:fire("UNIT_SPELLCAST_SENT", "player", nil, "cast", 20375)
            module:Disable()
            assert.are.same({}, client.muted)
            client.muted = { [567953] = true }
            module:Enable()
            assert.are.same({}, client.muted)
        end)

        it("warn before it runs out and when it has, in a fight", function()
            local client = login()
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
                local client = login(opts)
                client:combat(true)
                cast(client, 20375)
                client:advance(1)
                client.lost = {}
                LibStub("AceEvent-3.0"):Embed(client.lost)
                client.lost:RegisterMessage("LIGHTSWORN_SEAL_LOST", function(_, seal)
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
            local client = login()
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

        it("are silent out of a fight, for a seal that does not show, and with the module off", function()
            local client, module = login()
            cast(client, 20375)
            client:advance(31)
            assert.are.same({}, client.played)
            set(client, { "placesBox", "seal" }, "never")
            client:combat(true)
            cast(client, 20375)
            client:advance(31)
            assert.are.same({}, client.played)
            client:combat(false)
            set(client, { "placesBox", "seal" }, "auto")
            client:combat(true)
            cast(client, 20375)
            module:Disable()
            client:advance(31)
            assert.are.same({}, client.played)
        end)

        it("come as many seconds before as you set, or not at all", function()
            local client = login()
            set(client, { "soundsBox", "soonSeconds" }, 10)
            client:combat(true)
            cast(client, 20375)
            client:advance(20.5)
            assert.are.same({ SOON }, client.played)
            client:combat(false)
            set(client, { "soundsBox", "sealSoon" }, "none")
            set(client, { "soundsBox", "sealGone" }, "none")
            client:combat(true)
            cast(client, 20375)
            client:advance(31)
            assert.are.same({ SOON }, client.played)
        end)

        it("are each seal's own, which you can change, or one for all", function()
            local client = login()
            local box = function()
                return options().soundsBox.args
            end
            assert.are.equal("righteousness", box().eachBox.args.seal.get())
            set(client, { "soundsBox", "eachBox", "seal" }, "command")
            assert.are.equal("Lightsworn: Seal of Command, gone 1", box().eachBox.args.sealGone.get())
            set(client, { "soundsBox", "eachBox", "sealGone" }, "Lightsworn: Shimmer")
            assert.are.same({ played("shimmer") }, client.played, "picking plays it")
            set(client, { "soundsBox", "eachBox", "sealSoon" }, "none")
            client.played = {}
            client:combat(true)
            cast(client, 20375)
            client:advance(31)
            assert.are.same({ played("shimmer") }, client.played)
            cast(client, 20166)
            client:advance(31)
            assert.are.same({ played("shimmer"), played("wisdom-soon-1"), played("wisdom-gone-1") }, client.played)
            client:combat(false)
            assert.are.equal("As in the game", box().sealCast.values().game)
            assert.is_true(box().eachBox.args.sealCast.hidden())
            assert.is_false(box().eachBox.hidden())
            set(client, { "soundsBox", "sealGone" }, "Lightsworn: Low bell")
            assert.is_true(box().eachBox.args.sealGone.hidden())
            assert.is_false(box().eachBox.args.sealSoon.hidden())
            set(client, { "soundsBox", "sealSoon" }, "none")
            assert.is_true(box().eachBox.hidden())
            client.played = {}
            client:combat(true)
            cast(client, 20166)
            client:advance(31)
            assert.are.same({ played("low-bell") }, client.played)
        end)
    end)

    it("are for all buffs that show, and let you hear what you pick", function()
        local client = login({ traits = { VENGEANCE, JUDGEMENT } })
        share()
        set(client, { "soundsBox", "soundGain" }, "Bell")
        assert.are.same({ BELL .. " Master" }, client.played)
        local found = sounding(client)[BELL .. " " .. ADDED]
        assert.is_true(found[20050] and found[20375])
        assert.is_nil(found[20184], "a judgement may be another paladin's")
        assert.is_nil(found[20925], "Holy Shield is not in this layout")
        set(client, { "soundsBox", "soundStack" }, "Gong")
        assert.are.same({ [20050] = true }, sounding(client)[GONG .. " " .. STACKED])
        set(client, { "soundsBox", "soundGain" }, "none")
        set(client, { "soundsBox", "soundStack" }, "none")
        assert.are.same({}, client.auraSounds)
        assert.are.equal(2, #client.played)
        assert.are.same({}, client.errors)
    end)

    it("are in a list with a speaker for each, and the log says when the game has no such file", function()
        local client, module = login()
        local control = options().soundsBox.args.soundGain.dialogControl
        assert.are.equal("TakeYourPick-Sound", control)
        assert.is_truthy(LibStub("AceGUI-3.0"):GetWidgetVersion(control))
        client.noFile = true
        local logged
        client.Addon.Log = function(_, ...)
            logged = table.concat({ ... }, " ")
        end
        module:PlaySound("Lightsworn: Shimmer")
        assert.is_truthy(logged:find("shimmer", 1, true))
        assert.are.same({}, client.errors)
    end)

    it("can be one that is shared as a file ID, and leave out the library's own silence", function()
        local client = login({ traits = { VENGEANCE } })
        share({ Horn = 567482 })
        assert.is_nil(options().soundsBox.args.soundGain.values().None)
        set(client, { "soundsBox", "soundGain" }, "Horn")
        local _, sound = next(client.auraSounds)
        assert.are.equal(567482, sound.id)
        assert.is_nil(sound.file)
        assert.are.same({ "567482 Master" }, client.played)
    end)

    it("can be another one for a bar, or none", function()
        local client = login({ traits = { VENGEANCE, HOLY_SHIELD } })
        share()
        set(client, { "soundsBox", "soundLost" }, "Bell")
        set(client, { "ownBox", "buff" }, "vengeance")
        local own = options().ownBox.args.soundLost
        assert.are.equal("", own.get({ "ownBox", "soundLost" }))
        assert.are.same({ "", "none", "Bell", "Gong", "Lightsworn: Bright blade" }, { unpack(own.sorting(), 1, 5) })
        assert.are.equal("Bell", own.values().Bell)
        set(client, { "ownBox", "soundLost" }, "Gong")
        assert.are.same({ [20050] = true }, sounding(client)[GONG .. " " .. REMOVED])
        assert.is_true(sounding(client)[BELL .. " " .. REMOVED][20925])
        assert.is_nil(sounding(client)[BELL .. " " .. REMOVED][20375], "the seal has a clock of its own")
        set(client, { "ownBox", "soundLost" }, "none")
        assert.is_nil(sounding(client)[GONG .. " " .. REMOVED])
        set(client, { "ownBox", "soundLost" }, "")
        assert.is_true(sounding(client)[BELL .. " " .. REMOVED][20050])
        set(client, { "ownBox", "buff" }, "seal")
        assert.is_true(options().ownBox.args.soundStack.hidden())
        assert.is_true(options().ownBox.args.soundLost.hidden())
        assert.is_false(options().ownBox.args.soundGain.hidden())
        set(client, { "ownBox", "buff" }, "judgement")
        assert.is_true(options().ownBox.args.soundGain.hidden())
    end)

    it("are set once, again when the game refused, and gone with the module", function()
        local client, module = login({ traits = { VENGEANCE } })
        share()
        client.noAuraSounds = true
        set(client, { "soundsBox", "soundGain" }, "Bell")
        assert.are.same({}, client.auraSounds)
        client.noAuraSounds = nil
        module:UpdateTracker()
        local first = next(client.auraSounds)
        assert.is_number(first)
        module:UpdateTracker()
        assert.is_truthy(client.auraSounds[first], "not made anew")
        module:Disable()
        assert.are.same({}, client.auraSounds)
        module:Enable()
        client:advance(1)
        assert.is_number(next(client.auraSounds))
    end)
end)
