# The bar and the key

The bar casts your blessings. It has three looks, under *Bar* in the options:

![The three looks of the bar. Slim: one large glowing button with Bram, who needs Might, and 3/5; below it a square per player in a party, or per class with its count in a raid; then a row with your aura, Righteous Fury in yellow with 24m, the Judgement for the boss and 45 Symbols of Kings. PallyPower: a wide button per class in red, yellow or green, with the warriors folded out beside theirs. Complete: the matrix as small squares, with the other paladins' blessings](../media/bar-looks.svg)

- **Slim,** the one you start with: a large button for who is next. A left-click blesses them, a right-click skips them
  for five minutes. The line along the bottom says how far the group is. Below it a square for each player you bless,
  in a raid for each class, and then a row of [what is yours](#yourself). With nothing left to do for the group it offers who is outside it, says *Done*, and
  fades out until something is needed (an option).
- **PallyPower,** for who is used to that: Righteous Fury, your aura and each class you bless as a wide button, with how
  many still need it and the time until the first runs out. The mouse on a class folds its players out beside it, in combat too.
- **Complete:** the whole matrix, also what the other paladins give. The background, the size of the squares, *only
  yours*, flasks and food, and the letter below are options of this one.

**Where the looks come from:** the large button of Slim, with who is next and a right-click to skip, is after the card of
[DaddyPower](https://www.curseforge.com/wow/addons/daddypower). Its squares, a player each in a party and a class
each in a raid, are after [Benedictio](https://www.curseforge.com/wow/addons/benedictio). The wide buttons that fold
out are [PallyPower](https://www.curseforge.com/wow/addons/pally-power)'s. The ideas are theirs, the code is our own.

On every look a left-click on a class blesses all of it, and a right-click one player, at that player's own button too
(except on the large one). In combat the game doesn't let a button change whom it blesses: colours and counts keep up,
the rest follows after the fight.

## The complete look

- **The squares:** the same matrix as the window. Yours have a gold border: left-click
  blesses the class (the greater blessing when you know it and have a Symbol of Kings), right-click
  the one player who needs it most, at the highest rank their level allows. The most urgent one glows.
  A dark icon casts nothing: not yours to give, or nobody in reach. What you give one player apart, a
  pet, or a player too low for the greater blessing, is always the plain one. The
  options say how many players of a class the greater one is worth: from two on Forever, where both
  last as long, and from one on Era.
- **A letter to the other paladins:** the option *Whisper what is missing* adds a letter in a row after the classes while other
  paladins are in the group. It is red while they still have a blessing to give. A click whispers each of them their own
  part of what is missing: "Might to Warrior" where a greater blessing does it, the player's name for a single one. Who
  has no addon is told the first time why they get it. The same paladin hears it again after a minute at the
  earliest. The mouse on it shows what it will say, and a right-click tells only you.
- **Only yours:** an option leaves out what others give, as PallyPower's bar does: a row for each class you bless,
  with just your blessing, and the bar no wider than that needs. The window keeps showing everything.

## Every look

- **Out of the way:** the bar shows always, in a group, or never. Hidden, its key, wheel, jump key and toasts
  still work, also for yourself. With an option it fades out while nothing needs
  a cast, out of combat; the mouse at its place brings it back. The complete look's background can be
  see-through, or left out: then only the squares and texts are there.
- **A key** for what is needed most, your own aura and Righteous Fury (missing, or under five minutes)
  before the blessings: set it in the options, or in the game's own Key Bindings. A blessing counts from a
  minute before it runs out (an option under Reminders), after everyone who has none.
  Who turns out to be behind a wall waits ten seconds, while the others go first. The game's red message then
  names them, with their class icon and colour and the blessing; out of range too (an option). With nothing left for the
  group, it blesses who the square for outside the group offers, also in a crowd.
  *For the action bar*, beside the key in the options, makes a macro that does the same, Lightwork Bless, and puts it on
  your mouse. [More about these macros](modules/life-savers.md#on-your-action-bar). Only one of its lines casts: the first when the game casts on key press, the second on release. For
  a [passer-by](modules/passers-by.md) you have not targeted it also holds the lines that bless them, as long as the key would; the two lines
  alone skip them.

  ```
  /click LightworkBless LeftButton 1
  /click LightworkBless LeftButton 0
  ```

The scroll wheel or the jump key can cast it too: see [Cast key and hint](modules/cast-key.md). The squares for
flasks and food are under [Group check](modules/group-check.md), the one for who isn't in your group under
[Passers-by](modules/passers-by.md).

## Yourself

What you keep on yourself is on the bar too, in every look. Each has a switch:

- **Your aura:** the one assigned to you. Red is off: click to cast.
- **Righteous Fury,** with its time left. Right-click takes it off; it is yellow when it is on while you don't tank, and
  the bar then doesn't fade out. It counts as missing only while you tank, always, or never, as the options say. You
  tank in a tank specialization on Forever, and with most of your talent points in Protection on Era.
- **The Judgement for the boss,** when one is yours to keep there: Judgement of the Crusader, for one. A click casts its
  seal. It never glows and the key leaves it alone.
- **Your Symbols of Kings,** once you know a greater blessing, red when there are few. Left-click shows the way to a
  vendor, right-click opens the window. PallyPower's look has no place for them on the bar itself.

The slim look has them in a row below its squares, and your aura and Righteous Fury on the large button as well when they
are due.

**On a bar of its own:** choose that under *Yourself* in the options, and the bar itself leaves them out. It goes where
you drag it, out of combat, by the square at its corner while the bars are unlocked. ElvUI and EllesmereUI get a
mover for it. It has its own setting for when it shows: always, in a group or never, also while the other bar is hidden. It
doesn't fade.

## Placing it

The bar starts locked. Type `/lightwork unlock` (or untick the lock in the options), put the mouse on the bar, out
of combat, and drag it by the small square with four dots that comes up at its corner: the bar hangs from it.
`/lightwork lock` locks it again. With ElvUI the square holds a paperclip instead: a click turns ElvUI's move mode
on for the bar's mover alone, and off again; `/moveui` shows it among ElvUI's other frames. With EllesmereUI the
paperclip opens its Unlock Mode, where the bar has a mover too. A key can do the same
(Key Bindings > AddOns > Lightwork > Move the bar): the mover on and off, or without one the lock. In the lower half of the screen it grows up, with your own row at the bottom, else down; in the right half
it grows wider to the left, else to the right. Two options settle either way. While you drag, the square stays on
the mouse and the bar turns over as it crosses the middle. A
click on the square opens the window, a right-click the options, which lock the bar, scale it and size
its buttons: square, or without *Keep size ratio* a width and a height. A right-click beside your aura
and Righteous Fury opens the window too.
