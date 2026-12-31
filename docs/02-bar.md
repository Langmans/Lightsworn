# The bar and the key

- **The bar:** the same matrix as small squares that cast. Yours have a gold border: left-click
  blesses the class (the greater blessing when you know it and have a Symbol of Kings), right-click
  the one player who needs it most, at the highest rank their level allows. The most urgent one glows.
  A dark icon casts nothing: not yours to give, or nobody in reach. What you give one player apart, a
  pet, or a player too low for the greater blessing, is always the plain one. The
  options say how many players of a class the greater one is worth: from two on Forever, where both
  last as long, and from one on Era.
- **Out of the way:** the bar shows always, in a group, or never. Hidden, its key, wheel, jump key and toasts
  still work, also for yourself. With an option it fades out while nothing needs
  a cast, out of combat; the mouse at its place brings it back. Its background can be
  see-through, or left out: then only the squares and texts are there.
- **Only yours:** an option leaves out what others give, as PallyPower's bar does: a row for each class you bless,
  with just your blessing, and the bar no wider than that needs. The window keeps showing everything.
- **A letter to the other paladins:** the option *Whisper what is missing* adds a letter in that last row while other
  paladins are in the group. It is red while they still have a blessing to give. A click whispers each of them their own
  part of what is missing: "Might to Warrior" where a greater blessing does it, the player's name for a single one. Who
  has no addon is told the first time why they get it. The same paladin hears it again after a minute at the
  earliest. The mouse on it shows what it will say, and a right-click tells only you.
- **Yourself:** the bar's first row is the aura assigned to you and Righteous Fury with its time left.
  Red is off: click to cast. Right-click takes Righteous Fury off; it is yellow when it is on while
  you don't tank. It counts as missing only while you tank, always, or never, as the options say. You
  tank in a tank specialization on Forever, and with most of your talent points in Protection on Era.
- **A key** for what is needed most, your own aura and Righteous Fury (missing, or under five minutes)
  before the blessings: set it in the options, or in the game's own Key Bindings. A blessing counts from a
  minute before it runs out (an option under Reminders), after everyone who has none.
  Who turns out to be behind a wall waits ten seconds, while the others go first. The game's red message then
  names them, with their class icon and colour and the blessing; out of range too (an option). With nothing left for the
  group, it blesses who the square for outside the group offers, also in a crowd.
  A macro does the same. Only one of its lines casts: the first when the game casts on key press, the second on release.

  ```
  /click LightswornBless LeftButton 1
  /click LightswornBless LeftButton 0
  ```

The scroll wheel or the jump key can cast it too: see [Cast key and hint](modules/cast-key.md). The squares for
flasks and food are under [Group check](modules/group-check.md), the one for who isn't in your group under
[Passers-by](modules/passers-by.md).

## Placing it

The bar starts locked. Type `/lightsworn unlock` (or untick the lock in the options), put the mouse on the bar, out
of combat, and drag it by the small square with four dots that comes up at its corner: the bar hangs from it.
`/lightsworn lock` locks it again. With ElvUI the square holds a paperclip instead: a click turns ElvUI's move mode
on for the bar's mover alone, and off again; `/moveui` shows it among ElvUI's other frames. With EllesmereUI the
paperclip opens its Unlock Mode, where the bar has a mover too. A key can do the same
(Key Bindings > AddOns > Lightsworn > Move the bar): the mover on and off, or without one the lock. In the lower half of the screen it grows up, with your own row at the bottom, else down; in the right half
it grows wider to the left, else to the right. Two options settle either way. While you drag, the square stays on
the mouse and the bar turns over as it crosses the middle. A
click on the square opens the window, a right-click the options, which lock the bar, scale it and size
its buttons: square, or without *Keep size ratio* a width and a height. A right-click beside your aura
and Righteous Fury opens the window too.
