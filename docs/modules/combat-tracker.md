# Combat Tracker

For paladins on Forever. Arcs left and right of your character, each on a dark band, run out with the time of
a buff; the pieces along the rim count its stacks. The spell's icon and the time in numbers are at the lower end.

Thirty seconds of a fight per build, in the bold crescents:

<details name="build" open>
<summary>Retribution</summary>

![Retribution in a fight, as a loop: the seal of Command runs down on the left, outside, and Judgement inside it. On the right the Echo gains three stacks along its rim, and Vengeance goes from yellow to purple in five](../../media/tracker/retribution.svg)

</details>
<details name="build">
<summary>Protection</summary>

![Protection in a fight, as a loop: the seal of Righteousness and Holy Strike on the left; on the right Holy Shield loses its four charges and Redoubt its five as you block, and Reckoning gathers four stacks in a ring below](../../media/tracker/protection.svg)

</details>
<details name="build">
<summary>Holy</summary>

![Holy in a fight, as a loop: the seal of Wisdom and the Judgement on the left, Infusion of Light on the right each time a heal crits, until the next heal uses it, and Divine Favor in a ring below](../../media/tracker/holy.svg)

</details>
<details name="build">
<summary>Shockadin</summary>

![A Shockadin in a fight, as a loop: the seal of Righteousness and Infusion of Light on the left; on the right Vengeance, which changes colour with each of its five stacks, and the Judgement inside it; Divine Favor in a ring below](../../media/tracker/shockadin.svg)

</details>

- **It follows your talents.** Your seal is on the left, in a colour per seal, and the rest falls into place:

  | Build | Left, inner | Right, outer | Right, inner | Below |
  |---|---|---|---|---|
  | Retribution | Judgement on the target | the Echo of Unsealed Wrath | Vengeance | |
  | Protection | what Holy Strike leaves on you | Holy Shield | Redoubt | Reckoning |
  | Holy | Judgement | Infusion of Light | | Divine Favor |
  | Shockadin | Infusion of Light | Vengeance | Judgement | Divine Favor |

  A mixed build works the same way: each buff you have the talent for takes the first of its places that is free.
- **Or put it where you want it.** Each buff has a dropdown: automatic, never, one of the four arcs, or a ring below
  the character. Per character. Divine Shield, Divine Protection and Templar's Bulwark show once you give them a place.
- **A texture per buff,** in the mood of its icon: lightning on steel for Righteousness, sunfire for the Crusader, water
  for Wisdom. Or a solid colour per buff, which you can set.
- **The textures move:** they flow up along the arcs and round the rings. Let them come alive and each has a light of its
  own over it, or keep them still; for all bars or for one. See [how they move](#how-they-move).
- **Or any bar texture of SharedMedia,** cut to the shape of the arc and in the colour of the buff, once one of your
  addons brings that library (ElvUI and Details do). A texture pack is a small addon that registers its own:
  `LibStub("LibSharedMedia-3.0"):Register("statusbar", "My texture", [[Interface\AddOns\MyPack\MyTexture]])`.
- **Four looks:** see [the four looks](#the-four-looks). The dark background fades away inwards or is even, as dark as you
  like.
- **Stacks your way:** pieces along the border while the fill is the time, pieces on top of the fill, or the other way
  round: the fill is the stacks and the border the time. In the texture of the buff: an Echo has that of its seal. The
  stacks you do not have yet can be shown in grey.
- **Sounds.** In a fight you hear when your seal is about to run out, as many seconds before as you set, and when it
  has. For the other buffs there can be one when it comes, stacks or goes; those are off at first. Five sounds come
  with the addon, and it takes any your addons share through SharedMedia.
- **A buff comes in with an animation,** one of the 46 of
  [LibAnimate](https://www.curseforge.com/wow/addons/libanimate): fading and growing at first, or bouncing, sliding,
  a heartbeat, or at once. As long as you like, and one bar can have another one. See [how a buff comes in](#how-a-buff-comes-in).
- **A light runs over the piece of a new stack,** of Vengeance, Reckoning, Redoubt, Holy Shield and the Echo.
- **Nothing jumps.** Renew a buff and its bar glides back to full, as ElvUI's health bars do; lose a stack and its piece
  runs empty. Each has a switch.
- **A swing timer,** when you switch it on: a line along the border of your seal, empty when your weapon hits again.
- **As see-through as you like,** all of it, or a single bar.
- **One bar different:** give a single buff its own look, fill, texture, place for its stacks, animation, opacity or sounds.
- **Vengeance and Reckoning change colour with every stack,** and so does each piece of their rim, in colours you can set.
- **When it shows:** in combat or with an enemy targeted at first; or always, or only in combat.
- **With ElvUI's look on** the time has ElvUI's font, colours and decimals, the icons its border and crop, and the bands its backdrop colour.
- **Preview** shows an example of everything while you set the place, the scale, the background and how an arc
  runs out: straight down or along the circle.
- **ElvUI's aura bars** of your own unit frame can leave out what the tracker shows, with every rank, and follow your
  talents in that. The filter lists you have stay as they are; switched off, the bars get theirs back. Per ElvUI profile.

## The four looks

The same buffs in each, with the end of an arc enlarged:

![The four looks with the same buffs, each with the end of an arc enlarged: calm is thin with small icons, crescents are bold and run to a point, bands are bold and end square, bars stand upright and are all as high](../../media/tracker/looks.svg)

## How a buff comes in

Six of the 46 animations, slower here than the 0.4 seconds at first:

![Six ways a buff can come in, over and over: zooming in from the character as it does at first, fading in, bouncing in, sliding in from the left, fading in from below, and beating like a heart](../../media/tracker/entrances.svg)

## Options

![The options of Lightsworn: Combat Tracker: Switched on; Preview; Show it; Look; How the arcs run out; What the arcs are filled with; What the texture does; Background; Dark background; Opacity; Stacks; Show empty stacks; Time in numbers; Swing timer; When a buff comes; Seconds it takes; Light over a new stack; Scale; Left or right; Down or up; The seal runs out soon; Seconds before; The seal ran out; A buff comes; Another stack; A buff goes; Your seal; Unsealed Wrath; Holy Shield; Vengeance; Shieldsworn /  Iron Creed; Infusion of Light; Redoubt; Judgement; Reckoning; Divine Favor; Divine Shield and the like; Bar; 1; 2; 3; 4; 5; 1; 2; 3; 4](../../media/options/combat-tracker.svg)

## The textures

Sixteen of them, here as crescents. Vengeance and Reckoning take the colour of the count.

![The sixteen textures as crescents: Righteousness is lightning on steel, Crusader sunfire, Command flame, Fury lava, Light honey-gold, Wisdom water, Justice hammered gold with red, Holy Shield golden fire, Redoubt blue steel, Shieldsworn ice crystal, Iron Creed turquoise, Infusion of Light gold ribbons, Divine Favor amber smoke, Divine Shield rose crystal, Vengeance cracked stone and Reckoning slashes](../../media/modules/tracker-textures.webp)

### How they move

*What the texture does*, among the options, has three choices: nothing, flow (at first), or flow and come alive. This is
the last one, each with a light and a rhythm of its own:

![The sixteen textures flowing upwards, each with a light over it: lightning flickers over Righteousness, Command lights up in blows, sunfire races over the Crusader, Fury beats like a heart, water runs over Wisdom, a gleam slides along Justice, sparks twinkle over Divine Favor and Infusion of Light](../../media/modules/tracker-motion.webp)

The lightning over Vengeance and Reckoning beats faster with every stack. What stays still: the pieces for the stacks, and
an arc or ring that runs out along the circle.

The game plays it all. In a fight an addon cannot touch a buff's bar, so every bar gets its animations beforehand: a
painting that goes all the way round turns behind a mask with the shape of the arc, and a light turns over it at a speed
of its own. The addon itself does nothing per frame.

<details>
<summary>How they were made</summary>

![A straight painting of lightning on steel, and what it becomes: an arc in each of the four looks and a ring. Below it Vengeance's grey stone, and the five colours the game lays over it](../../media/modules/tracker-making.webp)

1. **Painted by an AI model at home.** [Z-Image Turbo](https://huggingface.co/Tongyi-MAI/Z-Image-Turbo) paints a straight
   strip per buff, about 13 seconds each on an RTX 3070, through
   [stable-diffusion.cpp](https://github.com/leejet/stable-diffusion.cpp). No art from the game or from another addon
   went in.
2. **In the mood of the icon.** Every prompt is the same text about a painted surface with large shapes and strong
   contrast, plus one line per buff. For Righteousness: *polished silver steel with crackling teal lightning and faint
   violet glow*. For Wisdom: *bright azure blue energy flowing like water, with white crests and deep navy between them*.
3. **Bent by a script.** It takes the middle of the painting, wraps it round the arc in each look and round a ring, and
   cuts the pieces for the stacks. An arc is only some 20 pixels thick on your screen, so what is small in the painting
   disappears. To move, each painting also goes all the way round a wheel, three times, without a seam.
4. **Grey where the count gives the colour.** Vengeance and Reckoning lose theirs, so the game can lay one per stack
   over them.

All prompts are in [`tools/materials.mjs`](../../tools/materials.mjs), the paintings with how to make them again in
[`tools/materials/`](../../tools/materials/README.md), and the bending is in [`tools/bend.mjs`](../../tools/bend.mjs).

</details>
