# What to press next

For paladins on Forever, off until you switch it on. One icon below your character: the first spell of your rotation
that is ready. Below it, in small, the whole list with its cooldowns.

![Thirty seconds of a Retribution fight, as a loop: one large icon with its key shows the next spell, and changes as you press it. Below it the whole list in small, in which the cooldowns turn; Hammer of Wrath is grey until the target is low](../../media/modules/what-to-press-next.svg)

- **The order follows your build,** after the rotations of [WoWSims Forever](https://github.com/wowsims/forever):

  | Build | Order |
  |---|---|
  | Retribution | Judgement, Hammer of Wrath, Holy Strike, seal, Consecration, Exorcism |
  | With Holy Shock | Judgement, Consecration, seal, Holy Strike, Holy Shock, Hammer of Wrath, Exorcism |
  | With Holy Shield | Judgement, Swift Judgement, seal, Consecration, Holy Shock, Holy Shield, Holy Strike, Exorcism |

- **Or your own:** move a spell up or down, or leave it out. Per character.
- **Only what you can cast:** Judgement with a seal on, Exorcism on undead and demons, Hammer of Wrath when the game
  allows it, and nothing you lack the mana for.
- **The key to press** is on the big icon, an option that is on at first. It comes from the game's own action bars, or
  from ElvUI's or Bartender's. A spell in a macro counts too: with `/cast [mod:shift] Exorcism; Judgement` on 3,
  Exorcism shows S3.
- **Your seal** comes up two seconds before it runs out: the one you cast last. Is it purged, then at once.
- The list is not a simulation: it does not weigh your stacks, your mana or how many enemies there are.
- **Or let another addon say what is next:** [Hekili Forever](https://github.com/zmsl/hekili),
  [MaxDps](https://www.curseforge.com/wow/addons/maxdps-rotation-helper) with its paladin module, or the game's own
  helper when it has an answer for you. You choose in the options, which list only what you have. Its answer shows in
  the same place and look; while it has none, the list does.
- **One display, not two:** its own icons are hidden while you use them here, and come back when you choose another
  or switch the module off. A glow on your action buttons is that addon's own setting.

## For rotation addons

A rotation addon can offer itself as a source for what to press next:

```lua
local lightsworn = LibStub("AceAddon-3.0"):GetAddon("Lightsworn", true)
local priority = lightsworn and lightsworn:GetModule("Priority", true) -- only on Forever
if priority then
    priority:RegisterProvider({
        key = "myrotation",
        name = "My Rotation",
        frame = "MyRotationFrame", -- optional: the global name of your display, which the player can hide
        IsAvailable = function() return true end, -- whether it can be chosen
        IsReady = function() return MyRotation.enabled end, -- false: Lightsworn's own list shows
        GetIcon = function(place) -- 1 is now, 2 to 4 come after it
            -- The texture; optional: when its time is (GetTime), and its spell ID for the key.
            return MyRotation:Texture(place), MyRotation:ReadyAt(place), MyRotation:Spell(place)
        end,
        Start = function() end, -- optional, when chosen
        Stop = function() end, -- optional, when no longer
    })
end
```

When one of these gives an error, Lightsworn's own list shows, and the error is in the log of _DebugLog.

## Options

![The options of Lightsworn: What to press next: Switched on; Preview; Show it; All spells in small below it; Show the key; Scale; Left or right; Down or up; Automatic; Reset](../../media/options/what-to-press-next.svg)
