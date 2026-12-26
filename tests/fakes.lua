-- Stand-ins for the libraries that drive Blizzard frames the test client does not have: the same
-- calls, noting what was asked.

---LibClassicInspector, which comes with another addon on Era (opts.inspector).
---client:tree(name, tree): a player has most points in that talent tree, and the library heard of it.
function FakeInspector(client, lib)
    local trees, callbacks = {}, {}
    function lib.RegisterCallback(_, event, callback)
        assert(event == "TALENTS_READY")
        callbacks[#callbacks + 1] = callback
    end
    function lib:GetSpecialization(unit)
        return trees[UnitGUID(unit)], 0
    end
    function client:tree(name, tree)
        local guid = "Player-1-" .. name
        trees[guid] = tree
        for _, callback in ipairs(callbacks) do
            callback("TALENTS_READY", guid, false, nil)
        end
        return self:advance(0.5)
    end
end

-- The parts of a frame an aura button draws in, and what the game calls their kind.
local DRAWN = {
    SetIcon = "Texture",
    SetDurationText = "FontString",
    SetDurationBar = "StatusBar",
    SetApplicationBar = "StatusBar",
    AddAuraAssignedAnimation = "AnimationGroup",
    AddDispelTypeTexture = "Texture",
}

---Forever's aura containers (CustomAuraContainerTemplate): client.containers lists them, each with its
---`unit`, `on`, `updates` and `slots`: key -> the button, which keeps its `filter`, its `spells` or `types` and what it
---was given to draw in by the method's name, and in `groups` every animation. As in the game a slot cannot be made twice or in combat's
---lockdown of the test, and its button is closed to the addon once AddAuraSlot is done.
function FakeAuraContainer(client, container)
    container.slots, container.updates, container.on, container.onBeforeSlots = {}, 0, false, false
    client.containers[#client.containers + 1] = container
    function container:SetUnit(unit)
        self.unit = unit
    end
    function container:SetEnabled(on)
        self.on = on
    end
    function container:UpdateAllAuras()
        self.updates = self.updates + 1
    end
    function container:AddAuraSlot(key, filter, options)
        assert(not client.inCombat, "slots are made out of combat")
        assert(not self.slots[key], "a slot twice: " .. key)
        self.onBeforeSlots = self.onBeforeSlots or self.on
        local button = CreateFrame("AuraButton", nil, self)
        button.filter, button.spells = filter, options.candidateFilters.includeSpellIDs
        button.types = options.candidateFilters.includeDispelTypes
        for method, kind in pairs(DRAWN) do
            button[method] = function(_, region, how)
                assert(not button.closed, method .. " after the slot was made")
                assert(region.kind == kind, method .. " takes a " .. kind)
                local up = region
                while up and up ~= button do
                    up = up.parent
                end
                assert(up, method .. ": not in the button")
                rawset(button, "given", rawget(button, "given") or {})
                button.given[method] = { region = region, how = how }
                if kind == "AnimationGroup" then
                    rawset(button, "groups", rawget(button, "groups") or {})
                    table.insert(button.groups, region)
                end
            end
        end
        options.initializeFrame(button)
        button.closed = true
        self.slots[key] = button
        return button
    end
end

-- The others, by the library's folder in Libs/.
FAKE_LIBS = {
    -- client:spec(name, specID, role?): a group member's LibSpecialization says what they are.
    -- client:respec(role): the player changes to a specialization with that role.
    ["LibSpecialization"] = {
        name = "LibSpecialization",
        make = function(client, lib)
            local callbacks, role, changed = {}, nil, nil
            function lib.RegisterPlayerSpecChange(_, callback)
                changed = callback
            end
            function lib.MySpecialization()
                if role then return 1, role, "MELEE" end
            end
            function client:respec(newRole)
                role = newRole
                changed()
                return self:advance(0.5)
            end
            function lib.RegisterGroup(_, callback)
                callbacks[#callbacks + 1] = callback
            end
            function client:spec(name, specID, theirRole)
                for _, callback in ipairs(callbacks) do
                    callback(specID, theirRole or "DAMAGER", "MELEE", name)
                end
                return self:advance(0.5)
            end
        end,
    },
    -- client.wentTo: { owner, spots } of the last way asked for. client.routeChoice(owner): the route
    -- addon chosen there.
    ["LibGoThere-1.0"] = {
        name = "LibGoThere-1.0",
        make = function(client, lib)
            local chosen = {}
            function client.routeChoice(owner)
                return chosen[owner]()
            end
            function lib:Prefer(owner, Get)
                chosen[owner] = Get
            end
            function lib:Option(owner, Set)
                return {
                    type = "select",
                    name = "Route addon",
                    values = { auto = "The best one I have", tomtom = "TomTom" },
                    get = chosen[owner],
                    set = function(_, id)
                        Set(id)
                    end,
                }
            end
            function lib:NavigateNearest(owner, points)
                client.wentTo = { owner, points }
                return "waypoint", 1
            end
        end,
    },
    -- client.minimap: the button's data object, and whether it is hidden.
    ["LibDBIcon-1.0"] = {
        name = "LibDBIcon-1.0",
        make = function(client, lib)
            function lib:Register(name, object, db)
                client.minimap = { name = name, object = object, hidden = db.hide == true }
            end
            function lib:Refresh(name, db)
                assert(name == client.minimap.name, "not registered")
                client.minimap.hidden = db.hide == true
            end
        end,
    },
    -- client.glowing: frame -> true.
    ["LibButtonGlow-1.0"] = {
        name = "LibButtonGlow-1.0",
        make = function(client, lib)
            client.glowing = {}
            function lib.ShowOverlayGlow(frame)
                client.glowing[frame] = true
            end
            function lib.HideOverlayGlow(frame)
                client.glowing[frame] = nil
            end
        end,
    },
}
