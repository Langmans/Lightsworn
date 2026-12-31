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
- **A taunt first,** when you tank and your target attacks somebody who does not: Seal of Fury if another seal is on,
  then Judgement, which taunts with that seal, and Swift Judgement if you have it. Above the icon stands whom the target
  attacks. It is not for a target another tank has, or one that is stunned or a sheep. You tank by your specialization, or
  with Righteous Fury on. An option, on at first.
  - It looks at your target only. To see every loose enemy, use one of the
    [threat addons](https://www.curseforge.com/wow/search?search=threat); they go well together.
  - This is part of Lightwork's own list. With another addon as the source, such as Hekili, that one decides.
- **The key to press** is on the big icon, an option that is on at first. It comes from the game's own action bars, or
  from ElvUI's or Bartender's. A spell in a macro counts too: with `/cast [mod:shift] Exorcism; Judgement` on 3,
  Exorcism shows S3.
- **A glow on your own action bars,** on every button that casts the next spell: the game's bars, ElvUI's or
  Bartender's, macros too. In the options you choose its colour, and whether it is for the next spell or only for the
  chances: Exorcism on undead and demons and Hammer of Wrath on a low target, whatever comes first. It fades along with a
  bar that fades. The chances are after an idea of
  [Exorcism Glow](https://www.curseforge.com/wow/addons/exorcism-glow).

  ![An action bar with six buttons, as a loop: the button of the next spell glows gold, and the glow moves to another button as you press it](../../media/modules/action-bar-glow.svg)
- **And in the Cooldown Manager** of the game: the same glow on the icon of that spell, in both of its groups with
  cooldowns. A spell you did not put there has none. The bars and the Cooldown Manager each have a switch.
- **The icons can go,** when you want only the glow.
- **Your seal** comes up two seconds before it runs out: the one you cast last. Is it purged, then at once.
- The list is not a simulation: it does not weigh your stacks, your mana or how many enemies there are.
- **Or let another addon say what is next:** [Hekili Forever](https://github.com/zmsl/hekili),
  [MaxDps](https://www.curseforge.com/wow/addons/maxdps-rotation-helper) with its paladin module, or the game's own
  helper when it has an answer for you. You choose in the options, which list only what you have. Its answer shows in
  the same place and look; while it has none, the list does.
- **One display, not two:** its own icons are hidden while you use them here, and come back when you choose another
  or switch the module off. A glow it puts on your action buttons is
  that addon's own setting: switch it off there when you see two.

## For rotation addons

A rotation addon can offer itself as a source for what to press next:

```lua
local lightwork = LibStub("AceAddon-3.0"):GetAddon("Lightwork", true)
local priority = lightwork and lightwork:GetModule("Priority", true) -- only on Forever
if priority then
    priority:RegisterProvider({
        key = "myrotation",
        name = "My Rotation",
        frame = "MyRotationFrame", -- optional: the global name of your display, which the player can hide
        IsAvailable = function() return true end, -- whether it can be chosen
        IsReady = function() return MyRotation.enabled end, -- false: Lightwork's own list shows
        GetIcon = function(place) -- 1 is now, 2 to 4 come after it
            -- The texture; optional: when its time is (GetTime), and its spell ID for the key.
            return MyRotation:Texture(place), MyRotation:ReadyAt(place), MyRotation:Spell(place)
        end,
        Start = function() end, -- optional, when chosen
        Stop = function() end, -- optional, when no longer
    })
end
```

When one of these gives an error, Lightwork's own list shows, and the error is in the log of _DebugLog.

## Options

![The options of Lightwork: What to press next: Switched on; Preview; Show it; Show the icons; Taunt first; All spells in small below it; Show the key; What glows; The glow on your action bars; The glow in the Cooldown Manager; Colour of the glow; Scale; Left or right; Down or up; Automatic; Reset](../../media/options/what-to-press-next.svg)
