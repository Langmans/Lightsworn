# Combat Tracker

For paladins on Forever. Arcs left and right of your character, each on a dark band, run out with the time of
a buff; the pieces along the rim count its stacks. The spell's icon and the time in numbers are at the lower end.

![Arcs around your character for a Retribution paladin: the seal and the Judgement on the left, the Echo with three stacks and Vengeance with five on the right, each with its icon and time](../../media/modules/combat-tracker.svg)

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
- **Or any bar texture of SharedMedia,** cut to the shape of the arc and in the colour of the buff, once one of your
  addons brings that library (ElvUI and Details do). A texture pack is a small addon that registers its own:
  `LibStub("LibSharedMedia-3.0"):Register("statusbar", "My texture", [[Interface\AddOns\MyPack\MyTexture]])`.
- **Four looks:** calm, with thin crescents and small icons; bold crescents; bold bands with square ends; or upright
  bars. The dark
  background fades away inwards or is even, as dark as you like.
- **Stacks your way:** pieces along the border while the fill is the time, pieces on top of the fill, or the other way
  round: the fill is the stacks and the border the time. In the texture of the buff: an Echo has that of its seal. The
  stacks you do not have yet can be shown in grey.
- **Sounds.** In a fight you hear when your seal is about to run out, as many seconds before as you set, and when it
  has. For the other buffs there can be one when it comes, stacks or goes; those are off at first. Five sounds come
  with the addon, and it takes any your addons share through SharedMedia.
- **A swing timer,** when you switch it on: a line along the border of your seal, empty when your weapon hits again.
- **One bar different:** give a single buff its own look, fill, texture, place for its stacks or sounds.
- **Vengeance and Reckoning change colour with every stack,** and so does each piece of their rim, in colours you can set.
- **When it shows:** in combat or with an enemy targeted at first; or always, or only in combat.
- **With ElvUI's look on** the time has ElvUI's font, the icons its border and crop, and the bands its backdrop colour.
- **Preview** shows an example of everything while you set the place, the scale, the background and how an arc
  runs out: straight down or along the circle.
- **ElvUI's aura bars** of your own unit frame can leave out what the tracker shows, with every rank, and follow your
  talents in that. The filter lists you have stay as they are; switched off, the bars get theirs back. Per ElvUI profile.
