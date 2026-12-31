# Combat Tracker

For paladins on Forever. Arcs left and right of your character, each on a dark band, run out with the time of
a buff; the pieces along the rim count its stacks. The spell's icon and the time in numbers are at the lower end.

Thirty seconds of a fight per build, in the bold crescents. The links under it show the other looks and other ways to come in and to move; the addon starts out with *Calm* and *Zoom in*.

<details name="build" open>
<summary>Retribution</summary>

![Retribution in a fight, as a loop: the seal of Command runs down on the left, outside, and Judgement inside it. On the right the Echo gains three stacks along its rim, and Vengeance five inside it. Then the seal changes to Righteousness, and with the next hit the Echo bursts](../../media/tracker/retribution.svg)

Look: [Calm](../../media/tracker/retribution-calm.svg) · [Crescents](../../media/tracker/retribution.svg) · [Bands](../../media/tracker/retribution-band.svg) · [Bars](../../media/tracker/retribution-bar.svg)

How a buff comes in: [Zoom in](../../media/tracker/retribution.svg#zoomIn) · [Fade in](../../media/tracker/retribution.svg#fadeIn) · [Bounce in](../../media/tracker/retribution.svg#bounceIn) · [Slide in left](../../media/tracker/retribution.svg#slideInLeft) · [Fade in up](../../media/tracker/retribution.svg#fadeInUp) · [Heart beat](../../media/tracker/retribution.svg#heartBeat)

What the texture does: [Flows](../../media/tracker/retribution.svg#flow) · [Comes alive](../../media/tracker/retribution.svg#alive) · [Stands still](../../media/tracker/retribution.svg#still)

</details>
<details name="build">
<summary>Protection</summary>

![Protection in a fight, as a loop: the seal of Righteousness and Holy Strike on the left; on the right Holy Shield loses its four charges and Redoubt its five as you block, and Reckoning gathers four stacks in a ring below](../../media/tracker/protection.svg)

Look: [Calm](../../media/tracker/protection-calm.svg) · [Crescents](../../media/tracker/protection.svg) · [Bands](../../media/tracker/protection-band.svg) · [Bars](../../media/tracker/protection-bar.svg)

How a buff comes in: [Zoom in](../../media/tracker/protection.svg#zoomIn) · [Fade in](../../media/tracker/protection.svg#fadeIn) · [Bounce in](../../media/tracker/protection.svg#bounceIn) · [Slide in left](../../media/tracker/protection.svg#slideInLeft) · [Fade in up](../../media/tracker/protection.svg#fadeInUp) · [Heart beat](../../media/tracker/protection.svg#heartBeat)

What the texture does: [Flows](../../media/tracker/protection.svg#flow) · [Comes alive](../../media/tracker/protection.svg#alive) · [Stands still](../../media/tracker/protection.svg#still)

</details>
<details name="build">
<summary>Holy</summary>

![Holy in a fight, as a loop: the seal of Wisdom and the Judgement on the left, Infusion of Light on the right each time a heal crits, until the next heal uses it, Light's Vigil beside it until Holy Shock uses that, and Divine Favor in a ring below](../../media/tracker/holy.svg)

Look: [Calm](../../media/tracker/holy-calm.svg) · [Crescents](../../media/tracker/holy.svg) · [Bands](../../media/tracker/holy-band.svg) · [Bars](../../media/tracker/holy-bar.svg)

How a buff comes in: [Zoom in](../../media/tracker/holy.svg#zoomIn) · [Fade in](../../media/tracker/holy.svg#fadeIn) · [Bounce in](../../media/tracker/holy.svg#bounceIn) · [Slide in left](../../media/tracker/holy.svg#slideInLeft) · [Fade in up](../../media/tracker/holy.svg#fadeInUp) · [Heart beat](../../media/tracker/holy.svg#heartBeat)

What the texture does: [Flows](../../media/tracker/holy.svg#flow) · [Comes alive](../../media/tracker/holy.svg#alive) · [Stands still](../../media/tracker/holy.svg#still)

</details>
<details name="build">
<summary>Shockadin</summary>

![A Shockadin in a fight, as a loop: the seal of Righteousness and Infusion of Light on the left; on the right Vengeance, which gains five stacks along its rim, and the Judgement inside it; Divine Favor in a ring below](../../media/tracker/shockadin.svg)

Look: [Calm](../../media/tracker/shockadin-calm.svg) · [Crescents](../../media/tracker/shockadin.svg) · [Bands](../../media/tracker/shockadin-band.svg) · [Bars](../../media/tracker/shockadin-bar.svg)

How a buff comes in: [Zoom in](../../media/tracker/shockadin.svg#zoomIn) · [Fade in](../../media/tracker/shockadin.svg#fadeIn) · [Bounce in](../../media/tracker/shockadin.svg#bounceIn) · [Slide in left](../../media/tracker/shockadin.svg#slideInLeft) · [Fade in up](../../media/tracker/shockadin.svg#fadeInUp) · [Heart beat](../../media/tracker/shockadin.svg#heartBeat)

What the texture does: [Flows](../../media/tracker/shockadin.svg#flow) · [Comes alive](../../media/tracker/shockadin.svg#alive) · [Stands still](../../media/tracker/shockadin.svg#still)

</details>

- **It follows your talents.** Your seal is on the left, in a colour per seal, and the rest falls into place:

  | Build | Left, inner | Right, outer | Right, inner | Below |
  |---|---|---|---|---|
  | Retribution | Judgement on the target | the Echo of Unsealed Wrath | Vengeance | |
  | Protection | what Holy Strike leaves on you | Holy Shield | Redoubt | Reckoning |
  | Holy | Judgement | Infusion of Light | Light's Vigil | Divine Favor |
  | Shockadin | Infusion of Light | Vengeance | Judgement | Divine Favor |

  Vengeance and the Judgement are off at first: set them to automatic under *What shows where* to have them as above.
  A mixed build works the same way: each buff you have the talent for takes the first of its places that is free.
- **Or put it where you want it.** Each buff has a dropdown: automatic, never, one of the four arcs, or below the
  character. Per character. Divine Shield, Divine Protection and Templar's Bulwark share one place and show once you give it to them;
  the Bulwark has a texture of its own. How much it still absorbs is for an addon such as
  [Soakbar](https://github.com/Langmans/Soakbar).
- **Forbearance, in the place of Divine Shield.** Those three and Blessing of Protection leave it on you, and until it is
  gone none of them can be cast on you. First your shield runs out, then the same bar shows how long Forbearance still
  lasts. Switch that off and it can have a place of its own. Give it a sound for when it goes, and you hear
  that you can be saved again. The game doesn't say in a fight when a shield ends, so the tracker goes by your cast: take
  your shield off early, and Forbearance still shows when the shield would have ended.
- **Light's Vigil** is the one you have on your target: how long you still have for the Holy Shock on them that has no
  cooldown. The game doesn't tell in a fight who else has it.
- **Blessing of Protection and Blessing of Freedom** on you, in one place for the two, also when another paladin gives them.
  Protection looks as Divine Shield does. Off until you give them a place. Of two paladins you can have both at once; then
  they lie over each other.
- **A texture per buff,** in the mood of its icon: lightning on steel for Righteousness, sunfire for the Crusader, water
  for Wisdom. Or a solid colour per buff, which you can set.
- **The textures move:** they flow up along the arcs and round the rings. Let them come alive and each has a light of its
  own over it, or keep them still; for all bars or for one. See [how they move](#how-they-move).
- **They react to the fight:** a texture that is alive gets wilder by your swings, your crits, your blocks, whatever suits
  that bar. See [what they react to](#what-they-react-to).
- **Or any bar texture of SharedMedia,** cut to the shape of the arc and in the colour of the buff. You see
  each in the list, and those of your other addons are in it too. A texture pack is a small addon that registers its own:
  `LibStub("LibSharedMedia-3.0"):Register("statusbar", "My texture", [[Interface\AddOns\MyPack\MyTexture]])`.
- **Four looks:** see [the four looks](#the-four-looks). The dark background fades away inwards or is even, as dark as you
  like.
- **Rings or lying bars below the character:** bars with the upright bars, rings with the other looks, or the one you pick.
- **Stacks your way:** pieces along the border while the fill is the time, pieces on top of the fill, or the other way
  round: the fill is the stacks and the border the time. In the texture of the buff: an Echo has that of its seal. The
  stacks you do not have yet can be shown in grey.
- **Sounds** for when a buff comes, stacks or goes, off at first, for all of them or for one. Every sound in the list has a
  speaker, to hear it before you pick it. Those of your seals are a module of their own, [Spell sounds](spell-sounds.md).
- **A buff comes in with an animation,** one of the 46 of
  [LibAnimate](https://www.curseforge.com/wow/addons/libanimate): fading and growing at first, or bouncing, sliding,
  a heartbeat, or at once. As long as you like, and one bar can have another one. See [how a buff comes in](#how-a-buff-comes-in).
- **A light runs over the piece of a new stack,** of Vengeance, Reckoning, Redoubt, Holy Shield and the Echo.
- **The Echo bursts when it goes off.** With Unsealed Wrath the first hit with another seal sets off the copies you
  stored: the bar of the Echo grows and fades in a flash. It can have a sound too, off at first; the copies as they add up have theirs in [Spell sounds](spell-sounds.md). Each has a switch. See
  [when the Echo goes off](#when-the-echo-goes-off).
- **Change seals and the old one fades out** where it was, while the new one comes in.
- **Nothing jumps.** Renew a buff and its bar glides back to full, as ElvUI's health bars do; lose a stack and its piece
  runs empty. Each has a switch.
- **A swing timer,** when you switch it on: a line along the border of your seal, empty when your weapon hits again.
- **As see-through as you like,** all of it, or a single bar.
- **Round icons, square ones with the upright bars,** or always the one you pick. The shadow behind them is as
  [Eltruism](https://www.curseforge.com/wow/addons/elvui-eltruism) or WindTools has it round everything else, a soft
  black one without those, or none.
- **One bar different:** give a single buff its own look, fill, texture, place for its stacks, animation, opacity or sounds.
- **Every buff has the colours of its icon,** and the pieces along its rim say how many stacks you have.
- **When it shows:** in combat or with an enemy targeted at first; or always, or only in combat.
- **With ElvUI's look on** the time has ElvUI's font, colours and decimals, the icons its border and crop, and the bands its backdrop colour.
- **More or less space** between two arcs or bars, beside the character, and between the rings or lying bars below it.
- **Preview** shows an example of everything while you set the place, the scale, the background and how an arc
  runs out: straight down or along the circle. It plays a fight for the bars that react to one, and ends when you
  close the options.
- **Reset** puts everything of the tracker back to how it was at first.
- **ElvUI's aura bars** of your own unit frame can leave out what the tracker shows, with every rank, and follow your
  talents in that. The filter lists you have stay as they are; switched off, the bars get theirs back. Per ElvUI profile.

## The four looks

The same buffs in each, with the end of an arc enlarged:

![The four looks with the same buffs, each with the end of an arc enlarged: calm is thin with small icons, crescents are bold and run to a point, bands are bold and end square, bars stand upright and are all as high](../../media/tracker/looks.svg)

## How a buff comes in

Six of the 46 animations, slower here than the 0.4 seconds at first:

![Six ways a buff can come in, over and over: zooming in from the character as it does at first, fading in, bouncing in, sliding in from the left, fading in from below, and beating like a heart](../../media/tracker/entrances.svg)

## Options

![The options of Lightwork: Combat Tracker: Switched on; Preview; Show it; Scale; Left or right; Down or up; Space between two arcs; Space beside the character; Space between the rings; Look; Below the character; How the arcs run out; What the arcs are filled with; Background; Dark background; Icons; Shadow behind the icons; Opacity; Stacks; Show empty stacks; Time in numbers; Swing timer; What the texture does; Speed; When a buff comes; Seconds it takes; Light over a new stack; Smooth time; Lost stacks run empty; The Echo bursts; A buff comes; Another stack; A buff goes; The Echo goes off; Your seal; Unsealed Wrath; Holy Shield; Vengeance; Shieldsworn /  Iron Creed; Infusion of Light; Redoubt; Judgement; Light's Vigil; Reckoning; Divine Favor; Blessings of Protection and Freedom; Divine Shield and the like; Forbearance; Bar; Reset](../../media/options/combat-tracker.svg)

## The textures

Twenty of them, here as crescents, each in the colours of its icon. And three others to pick: calm embers for Blessing of Freedom, and lighter ones for Redoubt and
Vengeance.

![The twenty-three textures as crescents: Righteousness is lightning on steel, Crusader sunfire, Command flame, Fury lava, Light honey-gold, Wisdom water, Justice hammered gold with red, Holy Shield golden fire, Redoubt steel plates with bronze, Shieldsworn ice crystal, Iron Creed turquoise light behind glass plates, Infusion of Light gold ribbons, Divine Favor amber smoke, Divine Shield rose crystal, Templar's Bulwark blue enamel shields with gold rims, Forbearance violet and red with a gold cord wound round it, Vengeance dark blue stone with teal cracks, Reckoning slashes, Light's Vigil yellow sunbeams, Blessing of Freedom glowing runes and next to it calm embers; Redoubt and Vengeance have a pale one next to theirs](../../media/modules/tracker-textures.webp)

**Any bar can have any of them.** Under *One bar different* pick the bar, fill it with *Bar texture (SharedMedia)* and
choose one that begins with *Lightwork:*, such as *Lightwork: Vengeance (Pale marble)*. It is bent to the shape and moves
as the bar's own texture does. The pieces along the rim are painted too when the texture has as many as the buff stacks;
both pale ones have five, as Redoubt and Vengeance do. Else they have the buff's colour. Other addons with a list of bar
textures have them in it as well.

### How they move

*What the texture does*, on the options' Animation tab, has three choices. Here they are for Seal of Righteousness, and
the last one once more with a swing every 2.4 seconds:

![Seal of Righteousness four times next to each other: standing still, flowing upwards, flowing with lightning that flickers over it, and the same in a fight, where each swing makes the lightning fiercer until the swings stop and it calms down](../../media/modules/tracker-modes.webp)

| Choice | What you see |
|---|---|
| **Nothing** | the painting stands still; only the time runs out |
| **Flow** (at first) | the painting moves on along the arc, slowly |
| **Flow, and come alive** | the painting is a little darker, and a light over it moves at its own speed and rhythm |
| the same, with **React to the fight** | what you do makes that light fiercer; it calms down by itself |

*Speed* sets how fast all of that goes, from a quarter to three times.

All twenty, alive, each with a light and a rhythm of its own:

![The twenty textures flowing upwards, each with a light over it: lightning flickers over Righteousness, Command lights up in blows, sunfire races over the Crusader, Fury beats like a heart, water runs over Wisdom, a gleam slides along Justice, sparks twinkle over Divine Favor and Infusion of Light](../../media/modules/tracker-motion.webp)

What stays still: the pieces for the stacks, and
an arc or ring that runs out along the circle.

### What they react to

A texture that is alive has a second, wilder light: brighter and more than half as fast again. What happens in the fight
adds energy to it, and it sinks back by itself. One swing makes the bar flare up; swing faster, by your weapon or a haste
buff, and it does not get the time to calm down.

| Bar | Reacts to |
|---|---|
| Righteousness | your swings; it takes longest to calm down, so a run of them becomes a storm |
| Crusader, Wisdom, Justice | your swings |
| Command | crits and holy hits on your target, and your swings a little |
| Light | your swings, and healing you receive |
| Fury | hits you take |
| Vengeance | crits on your target |
| Reckoning | your swings, and crits on your target |
| Holy Shield, Redoubt | your blocks |
| Shieldsworn, Iron Creed, Templar's Bulwark | hits you take |
| Infusion of Light, Divine Favor, Light's Vigil | the spell you begin to cast, and critical heals |
| Divine Shield, Divine Protection and Blessing of Protection | hits that do nothing to you |
| Forbearance, Blessing of Freedom | nothing |

An Echo and a Judgement react as their seal does. *React to the fight*, among the options, switches it off. The preview plays a
fight, so you can see it without one.

**Whose hit is it?** The game does not tell addons. Alone it is nearly always yours. In a group
[LibWasThatMe-1.0](https://github.com/Langmans/LibWasThatMe-1.0), a library made for this, goes by what it does know, your
own swings and spells:

- A swing's hit lands a while after the swing: often half a second, in some sessions nearly a whole one. It learns
  that from your hits, quickest when you fight alone, and only a hit near that moment counts.
- A spell's hit comes at once with the cast, and what a seal adds comes with the swing or with its hit.
- What comes at a time of its own, such as a spell that flies or damage over time, it knows by the game's Combat Log: with
  the filter on *My actions*, as it is at first, a line that comes is of something you did. With a filter that shows
  others too it goes by the swings and spells alone.
- A hit of another school than physical or holy is never a paladin's, and one on a friend is never yours.

Somebody who hits at the very same moment with the same kind of damage can still slip through. Your swings, your blocks and
the hits you take are always yours. *Also in a group* switches the reactions off while you are in one.

### When the Echo goes off

The game takes the Echo away at the moment its copies go off, and in a fight tells no addon. So the tracker works it out:

- A swing of yours that lands stores a copy of the seal you swung with. Copies stay 15 seconds.
- The first swing that lands with another seal sets them off. A dodge, a parry or a miss does not.
- Whether a swing landed shows by its hit on your target, in a group too, as above. A seal's own holy hit comes at once
  with the swing; without one the burst waits for the hit of the weapon, about half a second later.

It does not know how many copies there were, so the burst is the same for one as for three. A holy hit of something else
right after a swing that missed, such as a tick of Consecration, can set it off too early.

<details>
<summary>How they come alive</summary>

![Seal of Righteousness in five steps: the painting of lightning on steel bent into a full wheel, the shape of the two arcs, what shows of the wheel behind that shape, a second wheel with only the lightning in white, and both together, bright](../../media/modules/tracker-alive.webp)

The obvious way, a film of separate frames, does not work here: an AI model paints every frame a little differently, so it
would flicker, and twenty films make a large download. So nothing is painted twice. One still painting moves.

1. **An arc is a piece of a circle.** The left and right edges of each painting match, so it goes round a full wheel three
   times without a seam. A third of a turn later the picture is the same again, and the loop does not show.
2. **The shape stands still, the wheel turns behind it.** A mask lets through only the arc. On the right the wheel turns
   one way and on the left the other, so both flow up. An upright bar has a straight strip that slides instead.
3. **The light is taken from the paintings.** The lightning is what is teal in Righteousness, without the steel; the
   sunfire is the brightest part of the Crusader, the water that of Wisdom. The gleam and the sparks are drawn by a script.
4. **It turns on a second wheel,** added on top, at a speed of its own: the two never line up the same way for long. The
   painting under it is dimmed to 60%, or bright ones such as Wisdom would leave the light no room.
5. **Each has a rhythm.** That is what makes them differ most:

   | | Light | Rhythm |
   |---|---|---|
   | Righteousness | teal lightning | flickers, then a pause |
   | Command | fire | a blow like a hammer's, that glows on |
   | Crusader | sunfire | races and swells, for a seal about speed |
   | Fury | lava | two beats and a rest, like a heart |
   | Light | honey-gold | breathes slowly |
   | Wisdom | water | runs on without a pause |
   | Justice | a gleam | slides along it, as on a blade |
   | Vengeance | lightning | beats like a heart |
   | Reckoning | lightning | flickers, then a pause |

**Your frame rate:** the addon does nothing per frame. In a fight it may not even touch a buff's bar on Forever, so it hands
the game each bar with its animations beforehand, and the game turns the wheels while the buff is there.

**Growing and turning are one animation.** As two, side by side, the game loses count: from the moment the bar grows it adds
up the angle every frame, and the wheel spins faster and faster.

**So how can it react?** The wild light is not in the bar. It has a place of its own in a frame of the addon's, and that
one it may touch. The game says whether the buff is there, the addon how much of the frame shows. When something happens the
addon sets how bright it is and for how long, and the game plays the fading. What each bar reacts to is a table in
[`React.lua`](../../Modules/CombatTracker/React.lua).

The light, its colour and its rhythm per buff are a table in
[`Motion.lua`](../../Modules/CombatTracker/Motion.lua), and the wheels come from [`tools/bend.mjs`](../../tools/bend.mjs).

</details>

### How the textures were made

![A straight painting of lightning on steel, and what it becomes: an arc in each of the four looks and a ring. Below it the same for Redoubt, steel plates with bronze edges](../../media/modules/tracker-making.webp)

<details>
<summary>From a painting to an arc, step by step</summary>

1. **Painted by an AI model at home.** [Z-Image Turbo](https://huggingface.co/Tongyi-MAI/Z-Image-Turbo) paints a straight
   strip per buff, made on an ordinary computer, through
   [stable-diffusion.cpp](https://github.com/leejet/stable-diffusion.cpp). No art from the game or from another addon
   went in.
2. **In the mood of the icon.** Every prompt is the same text about a painted surface with large shapes and strong
   contrast, plus one line per buff. For Righteousness: *polished silver steel with crackling teal lightning and faint
   violet glow*. For Wisdom: *bright azure blue energy flowing like water, with white crests and deep navy between them*.
3. **Bent by a script.** It takes the middle of the painting, wraps it round the arc in each look and round a ring, and
   cuts the pieces for the stacks. An arc is only some 20 pixels thick on your screen, so what is small in the painting
   disappears. To move, each painting also goes all the way round a wheel, three times, without a seam.
4. **The game does the rest.** It lets the arc run empty with the time, from the top down or along the circle, and adds
   a piece along the rim for each stack.

**See all the paintings with their prompts** on [a page of their own](../07-paintings.md). The list is in
[`tools/prompts.mjs`](../../tools/prompts.mjs), the paintings with how to make them again in
[`tools/materials/`](../../tools/materials/README.md), and the bending is in [`tools/bend.mjs`](../../tools/bend.mjs).

</details>
