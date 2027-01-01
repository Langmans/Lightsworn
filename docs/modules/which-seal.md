# Which seal

For paladins on Forever. Hold your mouse over a weapon, in your bags, at a vendor or in a link: below its text stands what
Seal of Command, Seal of Righteousness and Seal of Fury each do per second with it, the best first. Only the seals you know.

![The tooltip of a two-handed mace, with below it three seals and their damage per second: Seal of Command 48.4 in green, Seal of Righteousness 40.4, Seal of Fury 21.4](../../media/modules/which-seal.svg)

- **It counts** the weapon's damage and speed, one hand or two, and your attack power, spell power, haste, level, ranks and
  talents as they are now. What the weapon itself would add to those is not in it.
- **On a seal too:** an option puts the same on the tooltip of the three seals, for the weapon in your hand and for the best
  of the other kind in your bags. It is off at first, as SpellCoda has numbers there too.
- **In the tooltip:** a line per seal, all on one line with pictures and numbers, or the best alone. The short ones leave
  room, and go without the explanation.
- **Other talents:** pick one under *Compare with*, and a second number stands in brackets, with the points of both below.
  You can pick the talents of your other specialization, when you have two, or the set for Holy, Shockadin, Protection or Retribution.
- **Talent sets of:** whose sets those are. Lightwork's own four can be changed. Choose another addon that you have, and its
  builds come in their place:
  - [Talents Forever](https://www.curseforge.com/wow/addons/talents-forever): the plan that is open, and your saved builds.
  - [Forever Talents](https://www.curseforge.com/wow/addons/forever-talents): your saved builds and plans.
  - [Talent Tree Viewer](https://www.curseforge.com/wow/addons/talenttree-viewer): the build that is open in it, as it
    saves none.
  - [DeltaSim](https://github.com/Maxilyas/DeltaSim): its builds.
- **The calculation** is a window with every step of the numbers: a tab for your own talents, and one for each of the
  others. The sets start as what [most paladins at level 60 have](https://thott.bot), by its count of 31 December 2026;
  Shockadin is the build of [WoWSims Forever](https://github.com/wowsims/forever).
  Change their points there, or paste a build: a code from the game or from
  [Talent Tree Viewer](https://www.curseforge.com/wow/addons/talenttree-viewer), or a link of Wowhead, Icy Veins or
  [talentsforever.com](https://talentsforever.com).
- **With a shield** Seal of Fury also absorbs as much as it hits for. The absorb comes on top of the damage, and is the most
  it can be: a shield that is not used up is replaced by the next.
- **Tanking:** Righteous Fury raises the threat of Holy damage, and all three do Holy damage, so what does more here also
  holds better. What Seal of Fury absorbs, and the taunt of its Judgement, are for you to weigh.
- **With Unsealed Wrath** a line more says what switching does: three swings with one seal, then one with another. Each hit
  leaves a copy and the other seal sets the copies off, so every hit counts twice. It picks the two seals that do most.

![The options of Lightwork: Which seal](../../media/options/which-seal.svg)

## When which one wins

| Seal | Gains from | So it is at its best with |
|---|---|---|
| Seal of Command | the weapon's damage, strength and attack power; a little from spell power | a slow two-hander |
| Seal of Righteousness | the weapon's speed, a two-hander, spell power; nothing from strength | a weaker weapon, or a one-hander |
| Seal of Fury | every hit is the same, so a fast weapon; spell power | a fast one-hander and a shield |

## How it is worked out

Per landed swing, before talents:

| Seal | Damage |
|---|---|
| Seal of Command | a chance of 7 a minute on the weapon's own speed × 70% of (weapon damage + 29% of spell power) |
| Seal of Righteousness, two-hander | rank × speed × 1.2 + 12% of spell power |
| Seal of Righteousness, one-hander | rank × speed × 0.85 + 10% of spell power; under a speed of 2.0 the 0.85 gets smaller |
| Seal of Fury | rank + 8.2% of spell power |

To that comes the seal's Judgement, each time it is ready. Switching with Unsealed Wrath: 2 × (3 × the hits of the one + the
hits of the other) / 4 + the Judgement of the one. That is with no swing missed; what the seals cost in mana and time is not
in it. Improved Seals and Improved Judgement count with the points you
have in them.

Left out: crits, misses, resists, and Two-Handed Weapon Specialization on the Holy damage. They would change all three about as
much, but for one: a hit of Seal of Command can miss or be dodged after it came, so with little hit it does somewhat less.

**Not certain:** the 7 a minute of Seal of Command. WoWSims Forever
[takes it from its Classic sim](https://github.com/wowsims/forever/blob/v1.0.181/sim/paladin/seal_of_command.go), and nobody
has measured it on Forever that we know of.

## Where the numbers come from

- Unsealed Wrath: the talent's own text, in [Blizzard's notes of 2 November 2026](https://us.forums.blizzard.com/en/wow/t/wow-forever-beta-development-notes-%E2%80%93-updated-november-2/2360696/9):
  three copies at most, each with the seal's normal chance.
- The hand factors and the spell power of Seal of Righteousness: measured by
  [WoWSims Forever, EV-0059](https://github.com/wowsims/forever/blob/v1.0.181/docs/evidence/EV-0059-seal-of-righteousness-level-20-beta.md).
- Spell power within the 70% of Seal of Command:
  [EV-0061](https://github.com/wowsims/forever/blob/v1.0.181/docs/evidence/EV-0061-seal-of-command-spell-power-beta.md).
- Seal of Fury and its Judgement:
  [EV-0262](https://github.com/wowsims/forever/blob/v1.0.181/docs/evidence/EV-0262-seal-of-fury-judgement-and-holy-shield-damage.md).
- The numbers per rank are the game's own, as listed in [DeltaSim](https://github.com/Maxilyas/DeltaSim) (MIT), which has
  them from WoWSims Forever (MIT).

[SpellCoda](https://www.curseforge.com/wow/addons/spellcoda) shows more about each spell by itself, crits and hit included.
Lightwork needs neither it nor any other addon for this.
