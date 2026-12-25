# Lightsworn

Paladin blessings by **coverage**: which class has which blessing, from whom, and who still misses
it. For WoW: Forever and Classic Era. It speaks PallyPower's protocol, so it shares a group with
PallyPower and Benediction users: you see their assignments and they see yours.

> [!NOTE]
> **Inspiration:** PallyPower. I looked at PallyPower, Benediction, PP Forever, Forever Blessings
> and PallyBuffs, then made my own window on top of PallyPower's protocol, around one question:
> who still misses which blessing?

![The window with a row per class and a column per blessing: the paladin who gives it and how many have it or the time left, in green, yellow or red, with the druids folded out; the bar with the same cells as small squares, yours with a gold border and the most urgent one glowing; and that square's tooltip with the two mages who miss Wisdom](media/coverage.svg)

- **The window** (`/lightsworn`): a row per class, a column per blessing. A cell shows the paladin
  who gives it, how many have it (`4/5`) or when the first runs out (`12m`), in green, yellow or red.
- **Assign** by clicking a cell, by dragging a paladin onto it, or with the mouse wheel. When a
  paladin takes another's cell the two swap. **Auto-assign** hands everything out, each blessing to
  the paladin with the best rank and talents.
- **What one player always gets:** fold a class out and click a player's name, for the warrior who wants Wisdom or
  the druid who asks for Kings. It is remembered by name, in every later group: Auto-assign gives it, and so does your
  row where it fills itself in, from the paladin whose blessing that player misses least. Its icon is at their name.
- **Share a setup:** Setups > "Copy as text" gives a text for another account or paladin, over Discord for one; with
  "Paste a text..." they have the setup too. One with the same name stays.
- **In your own bar:** ElvUI's datatexts, Titan Panel and other LibDataBroker displays can show how many blessings are
  missing, or that all are there. The tooltip, also the minimap button's, names which class misses what and who gives it.
- **Last group:** Setups > "Last group" gives everybody the part they had before a reload, a logout or the end of the
  group. It is there once another paladin is with you. After a reload, what you gave paladins without an addon comes
  back by itself, some ten seconds later.
- **Undo:** the first entry under Setups takes back your last Auto-assign, Clear or loaded setup, with the blessings
  and auras as they were; once more does it again. Also as `/lightsworn undo`, until you join or leave a group.
- **The only paladin of a group** needs no click at all: every class gets its best by itself, and your
  aura is the one that is on. What you choose yourself there stays, in the next group too; what you empty
  stays empty until you leave. Auto-assign starts over. The options can switch it off.
- **In a battleground or finder group** nobody assigns anybody, so your own row fills itself in there too:
  each class gets the best no other paladin gives, and it moves along when one comes, goes or changes. It
  takes some seconds, so two paladins don't keep taking the same one. What you choose yourself stays until
  you leave. A paladin without an addon counts by the blessings and aura seen from them, as far as the game shows
  buffs there.
- **Setups:** save who gives what under a name, such as one for the raid and one per boss that needs a
  resistance aura, and put it back with one click, for all your characters. Each paladin gets their own
  part again, players apart and aura included; the part of one who is not here goes to whoever does it
  best. It changes only the paladins you may change, and chat says what nobody can give.
- **One player something else:** click a class (the plus) to see its players, then a player's cell. A blue corner
  on the class's cell says somebody differs. It is always the plain blessing, which lasts only five minutes
  on Classic Era, so there this is off until you switch on "Blessings for single players" in the options.
  Off, the players still fold out to see who misses what, and what others set still shows; a right-click
  takes it away.
- **Auras:** each paladin above the matrix shows the aura they hold; click or wheel for another. Two
  paladins in reach with the same aura turn red.
- **Paladins without an addon:** who stays silent for some ten seconds gets a place too, with "no addon"
  under their name and what their level gives them (a talent's blessing once somebody has it). Assign
  them like the others; Auto-assign does, and gives you another aura than the one they run when they are not
  yours to assign. As leader or assistant you then get a **Whisper** button: one
  click tells each of them their part, and it comes back only when there is something new.
  An option has it go by itself, ten seconds after your last change (to set); the button counts down meanwhile.
- **!bless:** a paladin of the group who says this, in a whisper to you or in the group's chat, gets
  their part whispered back. In the group's chat one of you answers: of the paladins with an addon the
  leader, else an assistant, else the first by name. The options can switch it off.
- **!stop:** who whispers you this gets no more whispers from your Lightsworn, today or later; the first one of a session
  says so. Your chat tells who did, and the General page has a list to end it. They still get an answer to !bless.
- **To chat:** tells the party or raid who gives what, a line per paladin, of everyone or only of those
  without an addon. A raid's leader and assistants can make it a raid warning.
- **Who misses what:** `/lightsworn missing`, or the last entry under To chat, says it in your own chat only: a line per
  paladin with the players they still have to bless. `/lightsworn whisper`, or the entry above it, whispers each
  paladin their own part of it, also when you are no paladin yourself.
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
- **Flask and food on it:** an option adds two squares after the classes, in the colour of how the group does. The
  mouse on one says who hasn't any, a click tells the group. They show in a raid, or always, as *Flasks and food* says.
- **A letter to the other paladins:** the option *Whisper what is missing* adds a letter in that last row while other
  paladins are in the group. It is red while they still have a blessing to give. A click whispers each of them their own
  part of what is missing: "Might to Warrior" where a greater blessing does it, the player's name for a single one. Who
  has no addon is told the first time why they get it. The same paladin hears it again after a minute at the
  earliest. The mouse on it shows what it will say, and a right-click tells only you.
- **Yourself:** the bar's first row is the aura assigned to you and Righteous Fury with its time left.
  Red is off: click to cast. Right-click takes Righteous Fury off; it is yellow when it is on while
  you don't tank. It counts as missing only while you tank, always, or never, as the options say. You
  tank in a tank specialization on Forever, and with most of your talent points in Protection on Era.
- **Outside your group:** a square at the right of that row offers a blessing to who just buffed you, for
  a minute, and to your target, your focus and who those two target. Left-click casts it, right-click
  passes them over for five minutes. It gives the first blessing of their class they don't have, never
  Salvation, and nothing to who has one of yours. A dark square casts nothing: the one you look at is
  flagged for PvP, and blessing them would flag you too. Out of combat only, not in
  an instance or on a mount. The options can limit it to who buffed you, switch it off, or widen it to
  everyone near in range, which works only with friendly nameplates on. In a crowd (more players with a
  nameplate than an option, 20 at first) the wheel and jump key leave everyone near to the bar's square
  until it has been quiet for half a minute; who buffed you and your target they still bless. Your group always goes first. Hidden outside a group, the bar
  still comes up for who buffed you. On Classic Era the game tells who that was only if you have them
  targeted or see their nameplate.
- **A key** for what is needed most, your own aura and Righteous Fury (missing, or under five minutes)
  before the blessings: set it in the options, or in the game's own Key Bindings.
  Who turns out to be behind a wall waits ten seconds, while the others go first. The game's red message then
  names them, with their class icon and colour and the blessing; out of range too (an option). With nothing left for the
  group, it blesses who the square for outside the group offers, also in a crowd.
  A macro does the same. Only one of its lines casts: the first when the game casts on key press, the second on release.

  ```
  /click LightswornBless LeftButton 1
  /click LightswornBless LeftButton 0
  ```

  If you choose so, the scroll wheel or the jump key casts it too, out of combat and only while something is
  needed: not on a mount or while you eat or drink, and in a town or inn only with an option of its own. The
  wheel zooms as well; the jump key casts first and jumps on the next press. Another option has
  them bless who is offered one outside your group too, after your own. A hint near the middle of the
  screen can say what the next press casts and on whom, with a drawn wheel turning or key being pressed beside it, in the class colour of who it blesses, or your
  own, or a colour you pick (gold at first, and for yourself); you
  drag it to its place from the options.

  ![The hint under the middle of the screen, three times: a mouse whose wheel turns beside "Scroll: Blessing of Might" for Ann, level 55; the space key being pressed beside "Jump: Blessing of Kings" for Moss outside the group; and the F key beside "F: Devotion Aura" for yourself](media/hint.svg)

- **Reminders:** a toast when your aura or Righteous Fury is off, or when players miss a blessing of yours
  (or have less than a minute left), with their names and your key. It comes where the bar is shown, out
  of combat, and not in a town, on a mount or on a flight: once for each thing, again after five minutes,
  at a ready check and when you are alive again. Each has a switch. Drag a toast to move it, right-click to close it; the
  options change its look, such as ElvUI's, big text, or through LibSink floating text or chat. The toasts come from
  [LibCheers](https://github.com/Langmans/LibCheers-1.0).
- **Ready check:** what would not last the pull is needed too, for two minutes or until the fight starts:
  Righteous Fury and your blessings with less than ten minutes left (an option; on Classic Era of the
  blessings only the greater ones). The toasts say it, and the key casts it. A toast also names the other
  paladins who tank with Righteous Fury off or running out; a click on it whispers them. Who tanks is who
  has the tank role or is a main tank, and on Forever who is in a tank specialization, if their addons
  share that.
- **Salvation on a tank** (Classic Era): a tank with Salvation loses the boss, so a toast names them, with the
  paladin whose plan gives it, and says so when you tank yourself. With blessings for single players on,
  Auto-assign gives a tank whose class gets Salvation a blessing of their own instead, from the same paladin: the
  next of the class's order that the class has from nobody.
- **Your aura twice:** another paladin runs the aura you do, so a toast names it and who, until one of you
  changes. It reads the aura each paladin cast on themselves, so it works without their addon.
- **Camp Benefits** (Forever): who has only the camp's lesser Might, Wisdom or Kings still needs yours, and a
  cell's tooltip says *camp only*. The camp's tooltip is read in English; other languages show *missing*.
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

  ![The line of other buffs under the matrix in a raid of five: Fortitude and Mark of the Wild in green, Arcane Intellect in red, Flask 4/5, Food 2/5, Boss mod 4/5 and Repairs 3/5 in yellow; and the tooltip of Food: Bo has not eaten, Wyn's is weak with Stamina of level 15, Ana's is the wrong kind with Fishing, yours is Stamina of level 45](media/supplies.svg)

- **Boss mods:** in a raid, *Boss mod* on that line counts who has BigWigs or DBM on. The tooltip names who has
  neither and says how many have which; a ready check's toast names them too, and a click in the window tells the
  group. You need neither yourself: Lightsworn asks, unless somebody's boss mod just did, and who hasn't answered
  after some ten seconds counts as having none. Grey means it isn't known yet. Not in a battleground, and an option switches it off.
- **Repairs:** in a raid, *Repairs* counts whose gear is in good shape. The tooltip and a ready check's toast name
  who is under 30% or has something broken, as in *Wyn (12%, 1 broken)*; the tooltip gives yours too. An option sets
  the limit or switches it off. It goes by LibDurability, which comes with Lightsworn, BigWigs and DBM. Of who has
  none of those it isn't known, and that isn't counted as bad.
- **For a raid leader of any class:** you need no paladin for this. The window shows every blessing, the other
  buffs, flasks, food, boss mods and repairs in one place, and the toasts at a ready check come to you too. As leader or assistant
  you also hand out the blessings. The bar and the options only a paladin has any use for stay away.
- **Symbols of Kings:** once you know a greater blessing, your own row on the bar counts them, red when you have
  fewer than 20 (an option). In a town or inn a toast says so too. Switch on "Buy them at a vendor" and it
  fills you up to the number you set whenever you open a vendor who sells them, as far as your gold goes,
  with a line in the chat; it is off at first. A click on the toast, or a left-click on the count, shows
  the way to the nearest vendor of your faction, in the route or waypoint addon you have
  ([LibGoThere](https://github.com/Langmans/LibGoThere-1.0) knows Shortest Path Forever, Polestar, TomTom
  and others; without one the game's own pin, or on Classic Era the zone and coordinates in the chat). With Forever's Legacy talent Reagent Economy you need none:
  the count and the toast stay away, and the bar casts greater blessings without them.
- **Combat Tracker** (Forever): the buffs you fight by as arcs around your character that run out with the
  time. More under [Modules](#modules).
- **New here:** the first time the window opens it asks whether you want a tour. An arrow then points at
  what to click, from the window to the bar and your key, and goes on once you did it. Who would rather
  read gets the guide: pages on who gets what, the window, the bar, the auras and other paladins. Both are
  in the options and behind `/lightsworn tutorial` and `/lightsworn guide`; the `?` in the window opens the
  guide. They come from [LibShowMe](https://github.com/Langmans/LibShowMe-1.0).
- **ElvUI:** with ElvUI loaded, everything takes ElvUI's look; an option switches that off.
- **EllesmereUI:** with EllesmereUI loaded, the window, the bar and the toasts take its font and its borders;
  an option switches that off. With both, ElvUI's look goes first.

You may change your own assignments; the group's leader and assistants everyone's; and anyone those
of a paladin with *free assign* on. Yours is on in a party, whose leader often has no paladin addon, and
off in a raid; the options can set it always or never. In a battleground or finder group you change only
your own.

When somebody else changes your part, a line in your own chat says who and what is new, after two seconds
without a change: *Bo changed your part: Kings to Rogue; Devotion Aura*. Options set how long it waits, and tell
the changes to everybody's part too, or none.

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

On Classic Era there is more to give, and pets to give it to:

![The same window and bar on Classic Era: columns for Might, Wisdom, Kings, Salvation and Light, the paladins' talents under their names, and a row for the pets](media/coverage-era.svg)

A cell in pale green with `+1` is a blessing somebody has though nobody is assigned to it, from a
paladin outside the group for instance.

## Options

`/lightsworn options`, a right-click on the minimap button or on the bar's square, or Options > AddOns:

![The options window on its General page: when free assign is on; blessings for single players; answering !bless; whose changes the chat tells, and after how long; whispering paladins without an addon by itself; the window's scale and the minimap button; the tour and the guide](media/options.svg)

**Bar** says when it shows, what it casts and how it looks:

![The options window on its Bar page: when the bar shows and which way it grows, showing only your own blessings, fading out and the lock; the key that casts what is needed most, the glow, from how many players the greater blessing is cast, when Righteous Fury counts as missing; the background, button size and scale](media/options-bar.svg)

**Reminders** has a switch for each toast, and their look:

![The options window on its Reminders page: a switch for your aura, Righteous Fury, your blessings and other tanks' Righteous Fury; the minutes left at a ready check; the look, an example and the place of the toasts](media/options-remind.svg)

**Auto-assign** bends what is handed out, by its button and where your row fills itself in: which
blessing a class gets first, which aura comes first, and which blessings never to hand out, such as
Salvation on Classic Era. That last one can also be set for one class, so that only the warriors go without.
With more paladins a class's other blessings follow in their usual order. A player who hits things still gets
Might where their class would get Wisdom. Once you chose what a player always gets, a list of those is here too;
pick one to end it.

![The options window on its Auto-assign page: filling in your own row by itself; a dropdown per class for its first blessing; the first aura; the blessings never to hand out; a dropdown per class for those it never gets](media/options-auto.svg)

**Modules** has a list at the left: each module with its switch and its own options. One that is off is grey.

![The options window on its Modules page: at the left the six modules, What to press next in grey; at the right Group check with its switch, other classes' buffs, boss mods and repairs in a raid, flasks and food, and showing them on the bar](media/options-modules.svg)

**Profiles** keeps different settings per character or shares them.

## Modules

A module is a part with a switch and options of its own, on the *Modules* page. Off, it does nothing at all. None needs another; where two work together, only the option
that joins them is grey while the other is off.

| Module | For whom | What it does |
|---|---|---|
| Group check | every class | who misses other classes' buffs, a flask or food, a boss mod or whole gear |
| Passers-by | paladins | blessings for who isn't in your group |
| Cast key and hint | paladins | the scroll wheel or the jump key casts; a hint says what the next press casts |
| Symbols of Kings | paladins | how many you carry, a toast when there are few, buying them |
| Combat Tracker | paladins, Forever | your buffs in a fight as arcs around your character |
| What to press next | paladins, Forever, off at first | the next spell of your rotation |

### Combat Tracker

For paladins on Forever. Arcs left and right of your character, each on a dark band, run out with the time of
a buff; the pieces along the rim count its stacks. The spell's icon and the time in numbers are at the lower end.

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

### What to press next

For paladins on Forever, off until you switch it on. One icon below your character: the first spell of your rotation
that is ready. Below it, in small, the whole list with its cooldowns.

- **The order follows your build,** after the rotations of [WoWSims Forever](https://github.com/wowsims/forever):

  | Build | Order |
  |---|---|
  | Retribution | Judgement, Hammer of Wrath, Holy Strike, seal, Consecration, Exorcism |
  | With Holy Shock | Judgement, Consecration, seal, Holy Strike, Holy Shock, Hammer of Wrath, Exorcism |
  | With Holy Shield | Judgement, Swift Judgement, seal, Consecration, Holy Shock, Holy Shield, Holy Strike, Exorcism |

- **Or your own:** move a spell up or down, or leave it out. Per character.
- **Only what you can cast:** Judgement with a seal on, Exorcism on undead and demons, Hammer of Wrath when the game
  allows it, and nothing you lack the mana for.
- **The key to press** is on the big icon, an option that is on at first. It comes from the game's own action bars, or
  from ElvUI's or Bartender's. A spell in a macro counts too: with `/cast [mod:shift] Exorcism; Judgement` on 3,
  Exorcism shows S3.
- **Your seal** comes up two seconds before it runs out: the one you cast last.
- The list is not a simulation: it does not weigh your stacks, your mana or how many enemies there are.
- **Or let another addon say what is next:** [Hekili Forever](https://github.com/zmsl/hekili),
  [MaxDps](https://www.curseforge.com/wow/addons/maxdps-rotation-helper) with its paladin module, or the game's own
  helper when it has an answer for you. You choose in the options, which list only what you have. Its answer shows in
  the same place and look; while it has none, the list does.
- **One display, not two:** its own icons are hidden while you use them here, and come back when you choose another
  or switch the module off. A glow on your action buttons is that addon's own setting.

## With other paladin addons

Run one paladin addon at a time: with PallyPower or PP Forever next to Lightsworn both tell the group your
assignments, and they may differ. When another one is on, a popup at login asks a paladin which to keep;
the other is switched off for that character, until you put it on again in the game's AddOns list. *Both*
keeps them both and does not ask again. It knows PallyPower, PP Forever, Benediction, Forever Blessings,
PallyBuffs, HolyOrders and Dalorrian's Blessings & Buffs.

## Commands

`/lightsworn`, or `/lsw`:

| Command | Does |
|---|---|
| (nothing) | opens or closes the window |
| `auto` | hands out the blessings and auras |
| `clear` | takes away every assignment |
| `undo` | takes back the last `auto`, `clear` or `load`, or does it again |
| `missing` | says who misses which blessing, only to you |
| `whisper` | whispers the other paladins what they still have to give |
| `load <name>` | puts a setup back |
| `save <name>` | saves who gives what as a setup |
| `bar always\|group\|never` | when the bar shows |
| `options` | opens the options |
| `tutorial` | points at what to click, step by step |
| `guide` | opens the guide |

## Limits of the game

- In combat no addon may change what a button casts or on whom: the bar's colours keep up, its casts
  are those from before the fight.
- Forever hides buffs from addons at times. The last ones read stand until the game shows them again,
  and still run out on time.
- In combat Forever hides your own buffs from addons too, so the Combat Tracker's arcs are filled by the game
  itself. The addon never knows what they show, and a change of talents or options in a fight waits for its end.
- It hides cooldowns as well, so for what to press next the game itself lights the icons that are ready. After a
  reload in a fight your seal is unknown until you cast one.
- Forever also shuts addons out of the chat at times. What there was to say is sent when it opens.

## How it works

Everything turns around three tables: the **plan** (who gives what), the **members** with their
**buffs**, and the **coverage** computed from them. A change in the first two asks for a refresh; a
burst of them gives one. The window and the bar only draw the coverage.

| File | Does |
|---|---|
| `Core\Addon.lua` | the addon object, saved data, events, the refresh |
| `Core\Modules.lua` | the modules' switches and saved settings, and what the rest asks them |
| `Core\Debug.lua` | lines for the _DebugLog addon, when installed: messages in and out, what the buttons cast |
| `Core\Data.lua` | blessings, auras, classes and priorities of this client |
| `Core\Wire.lua` | PallyPower's messages, through LibPallyPowerSync |
| `Core\Plan.lua` | the plan, and who may change whom |
| `Core\Coverage.lua` | the matrix's data |
| `Core\AutoAssign.lua` | the automatic assignment |
| `Core\Roster.lua`, `Buffs.lua`, `Spells.lua` | the group, its blessings, your own spells |
| `Core\Symbols.lua` | how many Symbols of Kings you carry |
| `Data\<client>\SymbolVendors.lua` | who sells them, and where |
| `Core\Own.lua` | your own aura and Righteous Fury: on, wanted, due; whether you tank |
| `Core\Comm.lua` | talking to the group |
| `Core\Edit.lua` | changes made here: checked, made, sent |
| `Core\Report.lua` | the plan in words, for the chat |
| `Core\Solo.lua` | your own row filled in by itself, but for your own choices: as the only paladin, and in a group the game made |
| `Core\Setups.lua`, `SetupText.lua`, `UI\SetupMenu.lua` | named setups: saving, loading, as text, their menu |
| `Core\Silent.lua` | paladins without an addon: found, guessed at, whispered |
| `Core\Changes.lua` | the line in your chat when somebody else changed the assignments |
| `Core\Ask.lua` | the answer to `!bless` |
| `Core\Quiet.lua` | who whispered `!stop`: no more whispers for them |
| `Core\Rivals.lua` | another paladin addon that is on: which one to keep |
| `Core\Sight.lua` | who was out of sight: the others go first |
| `Core\ReadyCheck.lua` | a ready check: what must last longer, tanks without Righteous Fury |
| `Core\Remind.lua` | the toasts: what is needed, when to say it |
| `Core\Broker.lua`, `Commands.lua`, `Options.lua` | minimap button, slash command, options |
| `UI\Skin.lua` | the look, plain or ElvUI's |
| `UI\Common.lua` | names, colours and tooltips both frames use |
| `UI\Matrix.lua`, `UI\Bar.lua` | the window; the bar and the key |
| `UI\Tutorial.lua`, `UI\Guide.lua` | the tour that points at what to click; the pages to read |
| `Modules\Symbols\` | the Symbols of Kings: whether there are few, the way to a vendor, buying them |
| `Modules\GroupCheck\GroupCheck.lua` | the module: when it looks, its toast and options |
| `Modules\GroupCheck\Others.lua`, `Supplies.lua` | who misses other classes' buffs, a flask or food; which flask and food is worth it |
| `Modules\GroupCheck\BossMods.lua` | who in a raid has BigWigs or DBM: asking them, hearing their versions |
| `Modules\GroupCheck\Repairs.lua` | whose gear in a raid is worn down or broken |
| `Modules\PassersBy\` | who outside the group to bless next |
| `Modules\CastKey\Borrow.lua`, `Hint.lua` | the scroll wheel or the jump key that casts; the hint of what a press casts |
| `Modules\Shared.lua` | what both modules below go by: the seals, and when something shows |
| `Modules\CombatTracker\CombatTracker.lua` | the module: its settings, when it shows |
| `Modules\CombatTracker\Buffs.lua`, `Layout.lua` | the buffs, their spell IDs and colours; which goes where |
| `Modules\CombatTracker\Draw.lua` | the arcs and rings, which the game fills; the preview |
| `Modules\CombatTracker\AuraBars.lua`, `Options.lua` | ElvUI's aura bars; the page in the options |
| `Modules\Priority\Priority.lua`, `Options.lua` | what to press next: spells, orders per build, icons; its page |
| `Modules\Priority\Keys.lua` | which key casts a spell, from the action bars and macros |
| `Modules\Priority\Providers.lua` | the other addons that can say what is next, and hiding their icons |

A module is `Addon:NewModule(name)` in a folder under `Modules\`, listed in `Modules\Modules.xml`, or for Forever
alone in `Modules\Modules_Forever.xml`, with a `title`, a
`description`, `defaults` for a namespace of its own in the saved data (`module.db`) and `GetOptions()`;
`paladinOnly` leaves it out for other classes. The core starts and stops it. A module uses the core, never the
other way round, nor another module: what the rest wants to know from one it asks the addon object. The module puts
its functions for that in `module.answers`, and `Core\Modules.lua` holds the answer without it. `node tools/arcs.mjs` draws the
tracker's textures.

A rotation addon can offer itself as a source for what to press next:

```lua
local lightsworn = LibStub("AceAddon-3.0"):GetAddon("Lightsworn", true)
local priority = lightsworn and lightsworn:GetModule("Priority", true) -- only on Forever
if priority then
    priority:RegisterProvider({
        key = "myrotation",
        name = "My Rotation",
        frame = "MyRotationFrame", -- optional: the global name of your display, which the player can hide
        IsAvailable = function() return true end, -- whether it can be chosen
        IsReady = function() return MyRotation.enabled end, -- false: Lightsworn's own list shows
        GetIcon = function(place) -- 1 is now, 2 to 4 come after it
            -- The texture; optional: when its time is (GetTime), and its spell ID for the key.
            return MyRotation:Texture(place), MyRotation:ReadyAt(place), MyRotation:Spell(place)
        end,
        Start = function() end, -- optional, when chosen
        Stop = function() end, -- optional, when no longer
    })
end
```

`Data`, `Wire`, `Plan`, `Coverage` and `AutoAssign` make no game calls.

### Protocol

PallyPower's, prefix `PLPWR`, raw text on the group's channel. Writing, reading and sending it is
[LibPallyPowerSync-1.0](https://github.com/Langmans/LibPallyPowerSync-1.0), whose README describes the
messages; `Core\Wire.lua` sets it up for the client's classes, blessings and auras. Another addon that
embeds the library and sends the same at the same moment, sends it once with Lightsworn.

### Messages for other addons

Through AceEvent: `LIGHTSWORN_PLAN_CHANGED` (an assignment, override or aura changed, here or by the
group) and `LIGHTSWORN_COVERAGE_CHANGED` (the coverage was computed again). The addon object is
`LibStub("AceAddon-3.0"):GetAddon("Lightsworn")`, with `plan` and `coverage` to read.

## Development

`tests\check.lua` runs StyLua, WoW Lua LS and the busted specs, with 100% line and type coverage;
`tests\setup-lua.ps1` builds the Lua it needs. `tests\wow.lua` is a simulated client, Forever or Era.
In the game, `InGame\Tests.lua` checks with [WoWUnit](https://github.com/Jaliborc/WoWUnit) what that
client only assumes.

A copy straight from the repository has a *Dev screenshots* switch in its options: the first time each
kind of moment happens it says so in chat and takes one screenshot.

### Translations

A file per language in `Locales/`: German, French, Spanish, Russian and Korean, and English for the rest. No native
speaker went over them yet, so corrections are welcome. `enUS.lua` says above each string where it shows and what its placeholders hold. `tests/locales_spec.lua` checks that a translation has every string, with the same
placeholders in the same order. For another language: copy `deDE.lua`, change the language in its `NewLocale`, and add it
to both `.toc` files and to the list in the spec. What other players read in the chat is in the language of who sends it.

### Renaming

Every name the game or another addon sees comes from the folder's name. A rename is: the folder, the two
`.toc` files (their names and `SavedVariables`), `Bindings.xml`, the rockspec, `.wowluarc.json` and
the texts here. `tests\names_spec.lua` guards it.

## License

MIT. Libraries keep their own.
