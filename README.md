# Lightwork

A paladin's addon for WoW: Forever and Classic Era, in three parts:

- **In a group:** who gives which blessing, who has it and who still misses it, together with PallyPower users.
- **In a fight** (Forever): your seal, procs and stacks as arcs around your character, and what to press next.
- **For the raid, whatever class you play:** who has no flask, food, boss mod or whole gear.

Use what you like: each part is a module with a switch of its own. Only want the Combat Tracker? Switch *Blessings* off,
and PallyPower can stay.

[![Lightwork's logo and name, with the arcs of the Combat Tracker around a character: the seal and Judgement on the left, the Echo and Vengeance with their stacks on the right](media/gallery/lightwork.jpg)](https://langmans.github.io/Lightwork/)

## In a fight

![Retribution in a fight, as a loop: the seal of Command runs down on the left, outside, and Judgement inside it. On the right the Echo gains three stacks along its rim, and Vengeance five inside it. Then the seal changes to Righteousness, and with the next hit the Echo bursts](media/tracker/retribution.svg)

- **[Combat Tracker](docs/modules/combat-tracker.md):** your seal, your talents' buffs and your Judgement run out with the
  time, around your character. It lays itself out by your talents, for Retribution, Protection, Holy or a mix.
- **[Textures that move](docs/modules/combat-tracker.md#how-they-move):** lightning over Righteousness, blows of fire
  over Command. In [four looks](docs/modules/combat-tracker.md#the-four-looks), still if you like, or with a bar texture
  of your own.
- **[You hear it](docs/modules/spell-sounds.md)** when your seal is about to run out.
- **[What to press next](docs/modules/what-to-press-next.md):** the first spell of your rotation that is ready, with its
  key, and a glow on its button on your own action bars and in the Cooldown Manager. In your own order, or as Hekili
  Forever, MaxDps or the game says. Off at first.
- **[Dispels](docs/modules/dispels.md):** a square per player that shows a debuff you can take off. A click casts Cleanse
  or Purify on them, and your target stays. Off at first.

These are for Forever only.

## The blessings

By **coverage**: which class has which blessing, from whom, and who still misses it. It speaks PallyPower's
protocol, so you see the assignments of PallyPower and Benediction users and they see yours.

![The window with a row per class and a column per blessing: the paladin who gives it and how many have it or the time left, in green, yellow or red, with the druids folded out; the bar with the same cells as small squares, yours with a gold border and the most urgent one glowing; and that square's tooltip with the two mages who miss Wisdom](media/coverage.svg)

- **[The window](docs/01-blessings.md)** (`/lightwork`): a row per class, a column per blessing. Who gives it, how many
  have it, when the first runs out. Click, drag or let Auto-assign hand everything out.
- **[The bar](docs/02-bar.md)** in three looks: one large button for who is next, PallyPower's wide buttons, or the
  whole matrix as small squares. One key casts what is needed most. The first two are after ideas of DaddyPower,
  Benedictio and PallyPower: [which is whose](docs/02-bar.md).

  ![The three looks of the bar: Slim, PallyPower and Complete](media/bar-looks.svg)

- **[On your own](docs/01-blessings.md)** it needs no click: your row fills itself in, in a battleground too.
- **[Setups](docs/01-blessings.md):** save who gives what under a name and put it back with one click.
- **[Seals](docs/01-blessings.md):** who keeps which Judgement on the boss, shared with players of Sealed & Blessed.
- **[Paladins without an addon](docs/01-blessings.md)** get a place too, and a whisper with their part.
- **[Life savers](docs/modules/life-savers.md):** which paladin has Lay on Hands and Divine Intervention ready, from
  PallyPower too. And one key for a wipe: Divine Intervention on who can resurrect.
- **[Helping hands](docs/modules/helping-hands.md):** macros for Lay on Hands, Blessing of Protection and others that know
  your tank and healer.
- **[Reminders](docs/03-reminders.md)** as a toast: your aura, Righteous Fury, who misses a blessing, and what won't
  last the pull.

## In pictures

| | |
|---|---|
| ![Who gives what: the window with a row per class and a column per blessing, and the bar that casts](media/gallery/blessings.jpg) | ![One key: the hint with the wheel, the jump key or your own key, the blessing and whom it is for](media/gallery/one-key.jpg) |
| ![Combat Tracker, in the game: a golden arc runs down on the left of the character](media/gallery/combat-tracker.jpg) | ![Your look: the arcs as thin crescents, bold crescents, bands and bars](media/gallery/looks.jpg) |
| ![Dispels and what to press next: a square per player, two with a debuff; and the next spell with its key](media/gallery/dispels.jpg) | ![Ready to pull: who has no flask, food, boss mod or whole gear](media/gallery/group-check.jpg) |
| ![Your bar: one large button for who is next, PallyPower's wide buttons, or everything](media/gallery/bar.jpg) | |
| ![Only what you use: the options with a page and a switch per module](media/gallery/options.jpg) | ![Hear your seal: the waves of the sound of each seal, when you cast it and when you judge with it, in the colours of its own material](media/gallery/sounds.jpg) |

## Modules

All of them, on the *Modules* page of the options. Off, a module does nothing at all. Only Passers-by and Cast key
need another, the blessings: they cast with their bar and key.

| Module | For whom | What it does |
|---|---|---|
| [Combat Tracker](docs/modules/combat-tracker.md) | paladins, Forever | your seal, procs and stacks as arcs around your character |
| [Spell sounds](docs/modules/spell-sounds.md) | paladins, Forever | each seal and its Judgement sound like themselves, and so do Lay on Hands and Divine Shield; a warning before a seal runs out and when it is gone; beats that count the copies of Unsealed Wrath |
| [What to press next](docs/modules/what-to-press-next.md) | paladins, Forever, off at first | the next spell of your rotation, and a taunt first when your target attacks somebody who does not tank |
| [Cooldowns](docs/modules/cooldowns.md) | paladins, Forever, off at first | your spells slide along a line until they are ready, or stand in a row; which ones goes by your build |
| [Which seal](docs/modules/which-seal.md) | paladins, Forever | on the tooltip of a weapon: what Seal of Command, Righteousness and Fury each do with it, the best first |
| [Hammer of Wrath](docs/modules/hammer-of-wrath.md) | paladins, Forever, off at first | a hammer flies in when you can cast Hammer of Wrath, and flies on when you do |
| [Dispels](docs/modules/dispels.md) | paladins, Forever, off at first | who has something you can take off; a click casts it on them |
| [Blessings](docs/01-blessings.md) | every class | who gives which blessing, a bar that casts, PallyPower |
| [Group check](docs/modules/group-check.md) | every class | who misses other classes' buffs, a flask or food, a boss mod or whole gear |
| [Passers-by](docs/modules/passers-by.md) | paladins | blessings for who isn't in your group |
| [Cast key and hint](docs/modules/cast-key.md) | paladins | the scroll wheel or the jump key casts; a hint says what the next press casts |
| [Symbols of Kings](docs/modules/symbols-of-kings.md) | paladins | how many you carry, a toast when there are few, buying them; a toast too when you have none for Divine Intervention |
| [Blessing ledger](docs/modules/blessing-ledger.md) | paladins | how many blessings you gave, to whom, and the Symbols of Kings they took; a toast at a round number |
| [Life savers](docs/modules/life-savers.md) | every class, the keys for who has the spells | which paladin has Lay on Hands and Divine Intervention ready; a key for Divine Intervention at a wipe, one that resurrects whoever is next, and one for Divine Shield and then Hearthstone |
| [Helping hands](docs/modules/helping-hands.md) | paladins | a macro for each spell that helps somebody in need: on whom the mouse is on, else on your target, else on your tank or a healer |

## Getting started

- **New here:** the first time the window opens it asks whether you want a tour. An arrow then points at
  what to click, from the window to the bar and your key, and goes on once you did it. Then it shows an
  example of the Combat Tracker, and where to switch each part on or off. Who would rather
  read gets the guide: pages on who gets what, the window, the bar, the auras, other paladins and the modules. Both are
  in the options and behind `/lightwork tutorial` and `/lightwork guide`; the `?` in the window opens the
  guide. They come from [LibShowMe](https://github.com/Langmans/LibShowMe-1.0).
- **ElvUI:** with ElvUI loaded, everything takes ElvUI's look; an option switches that off.
- **EllesmereUI:** with EllesmereUI loaded, the window, the bar and the toasts take its font and its borders;
  an option switches that off. With both, ElvUI's look goes first.

## Read more

| | |
|---|---|
| [Handing out blessings](docs/01-blessings.md) | the window, auto-assign, setups, single players, other paladins, who may change what |
| [The bar and the key](docs/02-bar.md) | its three looks, what the squares cast, your own row, the key, placing the bar |
| [Reminders and the ready check](docs/03-reminders.md) | the toasts and when they come |
| [Options](docs/04-options.md) | the pages, with pictures |
| [How it works](docs/05-how-it-works.md) | for developers: the files, the protocol, messages for other addons |
| [Development](docs/06-development.md) | tests, translations, renaming |
| [Paintings](docs/07-paintings.md) | every texture of the Combat Tracker with its AI prompt |

> [!NOTE]
> **Inspiration** for the blessings: PallyPower. I looked at PallyPower, Benediction, PP Forever, Forever Blessings
> and PallyBuffs, then made my own window on top of PallyPower's protocol, around one question:
> who still misses which blessing?

## With other paladin addons

Run one paladin addon at a time: with PallyPower or PP Forever next to Lightwork both tell the group your
assignments, and they may differ. When another one is on, a popup at login asks a paladin which to keep;
the other is switched off for that character, until you put it on again in the game's AddOns list. *Both*
keeps them both and does not ask again. It knows PallyPower, PP Forever, Benediction, Forever Blessings,
PallyBuffs, HolyOrders, Lightsworn and Dalorrian's Blessings & Buffs.

Others in your raid may have WhoDoesWhat: when it follows a plan of its own, the window [says so](docs/01-blessings.md).
Next to Lightwork on your own paladin it too tells the group a row for you, so rather leave it off there.

## Commands

`/lightwork`, or `/lw`:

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

MIT. The libraries it brings keep [their own](Licenses/README.md). Most sounds are made from CC0 ones on Freesound: [who made them](Sounds/CREDITS.md).
