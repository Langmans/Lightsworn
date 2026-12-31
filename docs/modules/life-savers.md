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
3. the others.

- **Among equals** the highest level goes first, then by a draw that each player makes, so that two who press at the same
  time rarely choose the same one.
- **It skips** who is being resurrected already, by anybody, with or without an addon.
- **For last** comes who was resurrected in the past minute: they may only have to accept. A cast that was broken off counts
  the same, as the game doesn't tell the difference.
- **Say in the group's chat whom you resurrect** is an option, off at first.
- It works outside of a fight, as the spells do. A macro can press it: `/click LightworkResurrect LeftButton 1` and the
  same line with `0`.

[SmartRes2](https://www.curseforge.com/wow/addons/smartres2) does more: bars for every cast, warnings when two choose the
same player. With it you don't need this key.

## Options

![The options of Lightwork: Life savers: Switched on; Preview; Show it; Scale; Left or right; Down or up; Divine Intervention for a wipe; Resurrect whoever is next; Say in the group's chat whom you resurrect; Reset](../../media/options/life-savers.svg)
