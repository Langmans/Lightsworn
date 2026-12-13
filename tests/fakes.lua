-- Stand-ins for the libraries that drive Blizzard frames the test client does not have: the same
-- calls, noting what was asked. By the library's folder in Libs/.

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
    -- client.wentTo: { owner, spots } of the last way asked for.
    ["LibGoThere-1.0"] = {
        name = "LibGoThere-1.0",
        make = function(client, lib)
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
