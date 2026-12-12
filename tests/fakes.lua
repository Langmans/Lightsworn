-- Stand-ins for the libraries that drive Blizzard frames the test client does not have: the same
-- calls, noting what was asked. By the library's folder in Libs/.

FAKE_LIBS = {
    -- client.spec(name, specID): a group member's LibSpecialization says what they are.
    ["LibSpecialization"] = {
        name = "LibSpecialization",
        make = function(client, lib)
            local callbacks = {}
            function lib.RegisterGroup(_, callback)
                callbacks[#callbacks + 1] = callback
            end
            function client:spec(name, specID)
                for _, callback in ipairs(callbacks) do
                    callback(specID, "DAMAGER", "MELEE", name)
                end
                return self:advance(0.5)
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
