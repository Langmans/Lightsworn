# Group check

For every class: who misses other classes' buffs, a flask or food, a boss mod or whole gear.

- **Buffs of other classes:** while there is a priest, druid or mage, a line under the matrix says who has
  Fortitude, Mark of the Wild or Arcane Intellect, in the same colours, and Divine Spirit and Shadow Protection
  once somebody has them. Intellect and Spirit count only for who has mana. A tooltip names who misses it, and
  a click whispers that to the one who gives it. A ready check names them in a toast too, and then also who has
  it for less than the minutes you set.
- **Flasks and food:** in a raid the same line says who has no flask and who has not eaten, and so does the toast
  at a ready check. A click in the window tells the group. The options can show it always or never.
  Food far below somebody's level doesn't count: at 60 it takes food of level 35 or more, and an option sets how
  many levels below is fine. Who had less is named with *(weak)*, and the tooltip says what they had, such as
  *Stamina, level 15*, and what yours is. A flask or food that does nothing for a class doesn't count either, such
  as Supreme Power on a warrior, or what only helps you fish: that is *(wrong kind)*. It goes by somebody's
  specialization too, when an addon of theirs tells it: spell damage is wrong for a healer, healing for a Shadow priest. On Forever that is
  Lightsworn, or another with LibSpecialization. On Classic Era you both need an addon with LibClassicInspector,
  such as TacoTip. For others everything their class may want counts. What each flask and food is worth comes from
  [LibWellFed](https://github.com/Langmans/LibWellFed-1.0).
  Elixirs are left out: which ones somebody needs is theirs to say.

  ![The line of other buffs under the matrix in a raid of five: Fortitude and Mark of the Wild in green, Arcane Intellect in red, Flask 4/5, Food 2/5, Boss mod 4/5 and Repairs 3/5 in yellow; and the tooltip of Food: Bo has not eaten, Wyn's is weak with Stamina of level 15, Ana's is the wrong kind with Fishing, yours is Stamina of level 45](../../media/supplies.svg)

- **Boss mods:** in a raid, *Boss mod* on that line counts who has BigWigs or DBM on. The tooltip names who has
  neither and says how many have which; a ready check's toast names them too, and a click in the window tells the
  group. You need neither yourself: Lightsworn asks, unless somebody's boss mod just did, and who hasn't answered
  after some ten seconds counts as having none. Grey means it isn't known yet. Not in a battleground, and an option switches it off.
- **Repairs:** in a raid, *Repairs* counts whose gear is in good shape. The tooltip and a ready check's toast name
  who is under 30% or has something broken, as in *Wyn (12%, 1 broken)*; the tooltip gives yours too. An option sets
  the limit or switches it off. It goes by LibDurability, which comes with Lightsworn, BigWigs and DBM. Of who has
  none of those it isn't known, and that isn't counted as bad.
- **Flask and food on it:** an option adds two squares after the classes, in the colour of how the group does. The
  mouse on one says who hasn't any, a click tells the group. They show in a raid, or always, as *Flasks and food* says.

## Options

![The options of Lightsworn: Group check: Switched on; Buffs of other classes; Boss mods in a raid; Repairs in a raid; Durability under (%); Flasks and food; Levels food may be below; Flask and food on the bar; Reset](../../media/options/group-check.svg)
