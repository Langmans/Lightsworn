# Life savers

Which paladin can still save somebody: Lay on Hands and Divine Intervention, ready or how long until they are. And a key
that casts Divine Intervention on who can bring the group back. After the wipe another key resurrects whoever is next.

## The list

![A list of four paladins with the icons of Lay on Hands and Divine Intervention: Aldor has both ready, Bryn's Lay on Hands takes 12 more minutes, Cass's Divine Intervention 48, and of Dorn nobody knows](../../media/modules/life-savers.svg)

- **Bright** is ready. **Grey with a time** is not yet. **Grey with a ?** is not known, or they don't have the spell.
- **When it shows:** in a raid with another paladin, unless you choose in any group, or always. For other classes too: a
  raid leader sees who can.
- **To move it** switch on the preview and drag it, or use the sliders.
- **Where it comes from:** paladins with Lightwork or [PallyPower](https://github.com/AznamirWoW/PallyPower) tell it to
  the group. Of the others it counts from the moment the game shows that they cast one, with the spell's usual cooldown.
- PallyPower only tells the group when one is cast, when somebody joins and when an addon asks. A cooldown that is over
  early shows once it tells again.
- With the module Blessings off, Lightwork tells and hears nothing.

In a fight Forever hides your cooldowns from addons. Lightwork then counts from your cast, reads them again after the
fight, and tells the group when they are different. During a boss fight the game can keep addons out of the chat: the list
then follows once it opens.

## Divine Intervention for a wipe

For paladins. Give it a key, on this page or in the game's Key Bindings. A macro can press it too:

```
/click LightworkIntervene LeftButton 1
/click LightworkIntervene LeftButton 0
```

One press casts Divine Intervention on the first who is alive of who can resurrect: priests, then shamans, paladins and
druids. The options show in which order. Without anybody it does nothing. Like the spell itself it takes a Symbol of
Divinity, and your life.

- **The order is from before the fight.** In one the game lets no addon change whom a button casts on. It does skip who is
  dead by then.
- **Out of range is not skipped:** a macro cannot ask for it. The game then says so, and nothing is cast.
- About eight players fit in it.

## Resurrecting after a wipe

For priests, shamans, paladins, and druids on Forever. Give *Resurrect whoever is next* a key, and press it until everybody
stands. Each press casts your resurrection on somebody dead in range, without a target:

1. who can resurrect too: priests, shamans, paladins, druids;
2. the tanks;
3. the others, by how much they have to do before the next pull:

| Class | Before the pull | Casting | Mana at level 60 |
|---|---|---|---|
| Mage | water and food, which everybody else's drinking waits for; Arcane Brilliance per raid group | 3 seconds per cast | 585 to 780 per cast; 3400 per group |
| Warlock | a demon, a soulstone, a healthstone per player, Demon Armor | 10 seconds, 3 + 3, 3 each | 80 to 100% of the base mana, 85%, 1120 each, 1580 |
| Hunter | revive the pet, then feed it | 10 seconds | 100% of the base mana |
| Rogue | poison on two weapons | 3 seconds each | |
| Warrior | nothing | | |

Who is resurrected by the highest rank stands up with 1000 mana from a priest or druid, and 800 from a paladin or shaman:
a mage and a warlock have to drink in between. The numbers are from the game's own tables, on
[wago.tools](https://wago.tools/db2/SpellPower).

- **Within a class, and among the tanks,** the highest level goes first, then by a draw that each player makes,
  so that two who press at the same time rarely choose the same one.
- **It skips** who is being resurrected already, by anybody, with or without an addon.
- **For last** comes who somebody resurrected in the past minute: they only have to accept. Whose resurrection was broken
  off is next again at once. [LibResInfo](https://www.curseforge.com/wow/addons/libresinfo-2-0) tells the one from the
  other; SmartRes2 uses it too.
- **Say in the group's chat whom you resurrect** is an option, off at first. With it on, [BattleCry](https://github.com/Langmans/BattleCry)
  leaves that to this addon.
- It works outside of a fight, as the spells do. A macro can press it: `/click LightworkResurrect LeftButton 1` and the
  same line with `0`.

[SmartRes2](https://www.curseforge.com/wow/addons/smartres2) does more: bars for every cast, warnings when two choose the
same player. With it you don't need this key.

## The way home

The oldest trick of the paladin, on one key: *Divine Shield, then Hearthstone*, for who knows Divine Shield. Press it once
for the shield and again for the stone, and stand still.

- **Your shield is not wasted:** while Hearthstone is on cooldown, or not in your bags, the key does nothing and the chat
  says why.
- **It is a close thing.** Hearthstone takes 10 seconds, and first comes the global cooldown of 1.5. Rank 2 of Divine
  Shield lasts 12 seconds, so press again at once; rank 1 lasts 10, so the end of the cast is without it. The options
  say so, and where the stone takes you. The numbers are from the game's own tables, on
  [wago.tools](https://wago.tools/db2/SpellMisc).
- **Use the key for both.** It begins with the shield, so with a shield you cast in another way, or with Forbearance on
  you, it waits for that. After 15 seconds without a press it begins again.
- The macro is made before the fight, as the game lets nothing change in one: a Hearthstone that gets ready during a fight
  counts after it.
- [BattleCry](https://github.com/Langmans/BattleCry) has lines for the occasion.

## Your own Lay on Hands

A toast says when it is ready again; in a fight it waits for the end. An option.

## Options

![The options of Lightwork: Life savers: Switched on; Preview; Show it; Scale; Left or right; Down or up; A toast when your Lay on Hands is ready again; Divine Intervention for a wipe; Resurrect whoever is next; Say in the group's chat whom you resurrect; Divine Shield, then Hearthstone; Reset](../../media/options/life-savers.svg)
