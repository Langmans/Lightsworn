# Lightsworn

A paladin's addon for WoW: Forever and Classic Era. At its heart are the blessings, by **coverage**: which class has
which blessing, from whom, and who still misses it. Around them are modules you switch on or off: a tracker for your
seal and procs, what to press next, a check of the whole group, and more.

It speaks PallyPower's protocol, so it shares a group with
PallyPower and Benediction users: you see their assignments and they see yours.

> [!NOTE]
> **Inspiration:** PallyPower. I looked at PallyPower, Benediction, PP Forever, Forever Blessings
> and PallyBuffs, then made my own window on top of PallyPower's protocol, around one question:
> who still misses which blessing?

![The window with a row per class and a column per blessing: the paladin who gives it and how many have it or the time left, in green, yellow or red, with the druids folded out; the bar with the same cells as small squares, yours with a gold border and the most urgent one glowing; and that square's tooltip with the two mages who miss Wisdom](media/coverage.svg)

- **The window** (`/lightsworn`): a row per class, a column per blessing. Who gives it, how many have it, when the first
  runs out. Click, drag or let Auto-assign hand everything out.
- **The bar:** the same matrix as small squares that cast. The most urgent one glows, and one key casts what is needed most.
- **On your own** it needs no click: your row fills itself in, in a battleground too.
- **Setups:** save who gives what under a name and put it back with one click.
- **Paladins without an addon** get a place too, and a whisper with their part.
- **Reminders** as a toast: your aura, Righteous Fury, who misses a blessing, and what won't last the pull.
- **For a raid leader of any class:** every blessing, the other buffs, flasks, food, boss mods and repairs in one place.
- **New here:** the first time the window opens it asks whether you want a tour. An arrow then points at
  what to click, from the window to the bar and your key, and goes on once you did it. Who would rather
  read gets the guide: pages on who gets what, the window, the bar, the auras and other paladins. Both are
  in the options and behind `/lightsworn tutorial` and `/lightsworn guide`; the `?` in the window opens the
  guide. They come from [LibShowMe](https://github.com/Langmans/LibShowMe-1.0).
- **ElvUI:** with ElvUI loaded, everything takes ElvUI's look; an option switches that off.
- **EllesmereUI:** with EllesmereUI loaded, the window, the bar and the toasts take its font and its borders;
  an option switches that off. With both, ElvUI's look goes first.

## Read more

| | |
|---|---|
| [Handing out blessings](docs/01-blessings.md) | the window, auto-assign, setups, single players, other paladins, who may change what |
| [The bar and the key](docs/02-bar.md) | what the squares cast, your own row, the key, placing the bar |
| [Reminders and the ready check](docs/03-reminders.md) | the toasts and when they come |
| [Options](docs/04-options.md) | the pages, with pictures |
| [How it works](docs/05-how-it-works.md) | for developers: the files, the protocol, messages for other addons |
| [Development](docs/06-development.md) | tests, translations, renaming |

## Modules

A module is a part with a switch and options of its own, on the *Modules* page. Off, it does nothing at all. None needs another; where two work together, only the option
that joins them is grey while the other is off.

| Module | For whom | What it does |
|---|---|---|
| [Group check](docs/modules/group-check.md) | every class | who misses other classes' buffs, a flask or food, a boss mod or whole gear |
| [Passers-by](docs/modules/passers-by.md) | paladins | blessings for who isn't in your group |
| [Cast key and hint](docs/modules/cast-key.md) | paladins | the scroll wheel or the jump key casts; a hint says what the next press casts |
| [Symbols of Kings](docs/modules/symbols-of-kings.md) | paladins | how many you carry, a toast when there are few, buying them |
| [Combat Tracker](docs/modules/combat-tracker.md) | paladins, Forever | your buffs in a fight as arcs around your character |
| [What to press next](docs/modules/what-to-press-next.md) | paladins, Forever, off at first | the next spell of your rotation |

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

## License

MIT. Libraries keep their own.
