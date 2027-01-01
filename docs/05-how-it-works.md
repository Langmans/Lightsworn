# How it works

The addon has two halves. The **core** can hand out the blessings; the **modules** do the rest, such as the Combat Tracker, and
each stands on its own.

The switch of the blessings is a module as well, *Blessings*: it only answers `Addon:Blesses()`, and the core asks that
before it shows, casts, says or hears anything about them.

The core turns around three tables: the **plan** (who gives what), the **members** with their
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
| `Core\News.lua` | toasts for what just happened, held until the end of a fight: paladins who come and go, the last group back, `!stop`; modules tell theirs through it too |
| `Core\Rescues.lua` | when each paladin has Lay on Hands and Divine Intervention ready: yours read, theirs heard or seen cast |
| `Data\<client>\SymbolVendors.lua` | who sells them, and where |
| `Core\Own.lua` | your own aura and Righteous Fury: on, wanted, due; whether you tank |
| `Core\Comm.lua` | talking to the group |
| `Core\OwnPlans.lua` | paladins who follow WhoDoesWhat's own plan, heard from its messages; nothing is sent |
| `Core\Seals.lua` | who keeps which Judgement on the boss: the messages about it, setting one |
| `Core\Edit.lua` | changes made here: checked, made, sent |
| `Core\Report.lua` | the plan in words, for the chat |
| `Core\Solo.lua` | your own row filled in by itself, but for your own choices: as the only paladin, and in a group the game made |
| `Core\Setups.lua`, `SetupText.lua`, `UI\SetupMenu.lua` | named setups: saving, loading, as text, their menu |
| `Core\Silent.lua` | paladins without an addon: found, guessed at, whispered; a seal also to who has one that doesn't show it |
| `Core\Changes.lua` | the line in your chat and the toast when somebody else changed the assignments |
| `Core\Ask.lua` | the answer to `!bless` |
| `Core\Quiet.lua` | who whispered `!stop`: no more whispers for them |
| `Core\Rivals.lua` | another paladin addon that is on: which one to keep |
| `Core\Sight.lua` | who was out of sight: the others go first |
| `Core\ReadyCheck.lua` | a ready check: what must last longer, tanks without Righteous Fury |
| `Core\Remind.lua` | the toasts: what is needed, when to say it |
| `Core\Broker.lua`, `Commands.lua`, `Options.lua` | minimap button, slash command, options |
| `Core\Macros.lua` | the macros for the action bar, made from the options. A `/click` in a macro runs no macro text, so those hold the line itself, kept up to date by [LibMacroManage-1.0](https://github.com/Langmans/LibMacroManage-1.0) |
| `UI\Skin.lua` | the look, plain or ElvUI's |
| `UI\Common.lua` | names, colours and tooltips both frames use |
| `UI\Matrix.lua` | the window |
| `UI\Bar.lua` | the bar and the key: its place, when it shows, which look is on it |
| `UI\BarCasts.lua`, `BarParts.lua` | who is next and with what; the buttons and tooltips the looks share |
| `UI\BarSlim.lua`, `BarPally.lua`, `BarComplete.lua` | the looks |
| `UI\BarOwn.lua` | your aura, Righteous Fury, seal and symbols: the slim look's row, or a bar of their own |
| `UI\Tutorial.lua`, `UI\Guide.lua` | the tour that points at what to click, with a step for each module that has a `PreviewArea`; the pages to read |
| `Modules\Symbols\` | the Symbols of Kings: whether there are few, the way to a vendor, buying them |
| `Modules\Blessings\Blessings.lua` | the switch of the blessings |
| `Modules\GroupCheck\GroupCheck.lua` | the module: when it looks, its toast and options |
| `Modules\GroupCheck\Others.lua`, `Supplies.lua` | who misses other classes' buffs, a flask or food; which flask and food is worth it |
| `Modules\GroupCheck\BossMods.lua` | who in a raid has BigWigs or DBM: asking them, hearing their versions |
| `Modules\GroupCheck\Repairs.lua` | whose gear in a raid is worn down or broken |
| `Modules\PassersBy\` | who outside the group to bless next |
| `Modules\CastKey\Borrow.lua`, `Hint.lua` | the scroll wheel or the jump key that casts; the hint of what a press casts |
| `Modules\Shared.lua` | what the modules below go by: the seals, and when something shows |
| `Modules\Sounds.lua` | the sounds that come with the addon, playing one, and the dropdown to pick one from |
| `Modules\SealWatch.lua` | notices a purged seal: in a fight the game hides your buffs, but not whether Judgement, which needs a seal, can be cast |
| `Modules\Talents.lua` | which talents you have |
| `Modules\EchoWatch.lua` | counts the copies Unsealed Wrath keeps by your swings, and notices when they go off; tells the modules by a message |
| `Modules\CombatTracker\CombatTracker.lua` | the module: its settings, when it shows |
| `Modules\CombatTracker\Buffs.lua`, `Layout.lua` | the buffs, their spell IDs and colours; which goes where |
| `Modules\CombatTracker\Shape.lua` | the arcs and the rings: what they share, and what is each its own |
| `Modules\CombatTracker\Slots.lua` | what the game fills for a buff: the fill, the time, the stacks |
| `Modules\CombatTracker\Example.lua` | the preview, and the seal that fades out |
| `Modules\CombatTracker\Draw.lua` | puts those together, and again when a setting changes |
| `Modules\CombatTracker\Motion.lua` | how the textures move and which light each has; [LibComeAlive-1.0](https://github.com/Langmans/LibComeAlive-1.0) makes the animations, also how a buff comes in |
| `Modules\CombatTracker\React.lua` | what each bar reacts to in the fight, and how wild that makes it; [LibWasThatMe-1.0](https://github.com/Langmans/LibWasThatMe-1.0) says which hits are yours |
| `Modules\CombatTracker\Sounds.lua` | the sounds of the buffs: when one comes, stacks or goes |
| `Modules\CombatTracker\AuraBars.lua`, `Options.lua` | which buffs to leave out of ElvUI's aura bars, by [LibLeaveItOut-1.0](https://github.com/Langmans/LibLeaveItOut-1.0); the page in the options |
| `Modules\SpellSounds\SpellSounds.lua`, `Options.lua` | the sounds of a seal: cast, judged, its copies, about to run out, gone; muting the game's own; its page |
| `Modules\SpellSounds\Weapon.lua`, `WeaponData.lua` | the swing and the blow of your weapon with a cast; the maces and polearms of another material than most (made by `tools/weapons.mjs`) |
| `Modules\Priority\Priority.lua`, `Options.lua` | what to press next: spells, orders per build, icons; its page |
| `Modules\Priority\Taunt.lua` | the taunts that go before the list, and whom your target attacks. The game tells in combat which unit a mob is after ([UnitThreatSituation](https://warcraft.wiki.gg/wiki/API_UnitThreatSituation)), also of a boss, while the threat itself can be secret |
| `Modules\Priority\Keys.lua` | which key casts a spell and which buttons do, from the action bars and macros; which icon of the Cooldown Manager is of which spell, read again each time the game lays them out |
| `Modules\Priority\BarGlow.lua` | the glow on those buttons and icons. Which spell is ready is hidden in combat, so each spell's glow hangs in a frame that the game lights while the spell before it is not ready: only the first ready one comes through |
| `Modules\Priority\Providers.lua`, `OtherAddons.lua` | choosing another addon that can say what is next, drawing its answer and hiding its icons; those that come with the addon. [LibAskAround-1.0](https://github.com/Langmans/LibAskAround-1.0) asks them: one that breaks costs only its own answer |
| `Modules\Ledger\Ledger.lua` | the blessings you gave: whom you cast at comes from UNIT_SPELLCAST_SENT, the count from UNIT_SPELLCAST_SUCCEEDED; kept per character |
| `Modules\Rescues\Rescues.lua`, `Intervene.lua`, `Resurrect.lua`, `Escape.lua`, `Options.lua` | the list of life savers; the button that casts Divine Intervention, its macro made before the fight; the one that resurrects, aimed as you press it; their page |
| `Modules\Hands\Hands.lua` | the macros that help somebody: the mouse, your target, then the units of who tanks or heals, written in outside of fights |
| `Modules\Cooldowns\Cooldowns.lua`, `Options.lua` | your cooldowns on a line or in a row: the spells per build, and where each icon is. In combat the time left is secret, so it goes through curves the game reads: one fills an unseen bar with the icon at its end, one lights the icon that says ready; its page |
| `Modules\SealAdvice\SealAdvice.lua`, `Builds.lua`, `Window.lua` | what each seal does with a weapon, on its tooltip; whose talent sets to compare with; the window with each step, and its page; [how it is worked out](modules/which-seal.md) |
| `Modules\Hammer\Hammer.lua`, `Options.lua` | the hammer that flies in when Hammer of Wrath can be cast. The game tells whether a spell is usable, also in a fight; the 6 seconds after it go by your own cast. [LibAnimate](https://github.com/Xerrion/LibAnimate) moves it; its page |
| `Modules\Dispels\Dispels.lua`, `Options.lua` | a square per player on which the game draws what you can take off, and that casts; its page |

**Several of a kind share a base,** made with a metatable: the functions are in one table, and each object has only what
is its own.

- `Shape` in `Shape.lua` has what an arc and a ring both do, such as a bar that runs out. `Arc` and `Ring` look there
  for what they do not have, and add how each is drawn, cut in pieces and where its icon goes. So `Slots.lua` draws in a
  shape without asking which of the two it is.
- What every module can do is a prototype in `Core\Modules.lua`.

The metatable of a frame of the game is never replaced: the game finds its own functions with it.

A module is `Addon:NewModule(name)` in a folder under `Modules\`, listed in `Modules\Modules.xml`, or for Forever
alone in `Modules\Modules_Forever.xml`, with a `title`, a
`description`, `defaults` for a namespace of its own in the saved data (`module.db`) and `GetOptions()`;
`paladinOnly` leaves it out for other classes, and `needsBlessings` says it waits while those are off. The core starts and stops it. A module uses the core, never the
other way round, nor another module: what the rest wants to know from one it asks the addon object. The module puts
its functions for that in `module.answers`, and `Core\Modules.lua` holds the answer without it. `node tools/arcs.mjs` draws the
tracker's textures.

How a rotation addon offers itself is under [What to press next](modules/what-to-press-next.md).

`Data`, `Wire`, `Plan`, `Coverage` and `AutoAssign` make no game calls.

## Protocol

PallyPower's, prefix `PLPWR`, raw text on the group's channel. Writing, reading and sending it is
[LibPallyPowerSync-1.0](https://github.com/Langmans/LibPallyPowerSync-1.0), whose README describes the
messages; `Core\Wire.lua` sets it up for the client's classes, blessings and auras. Another addon that
embeds the library and sends the same at the same moment, sends it once with Lightwork.

PallyPower has nothing for seals. For those Lightwork speaks the messages of
[Sealed & Blessed](https://www.curseforge.com/wow/addons/sealed-blessed), prefix `BLESSED1`, on the same channel:

| Message | Says |
|---|---|
| `H;<version>;<specialization>;<seals known>;<seal>` | about the sender: the seals they know, with commas between, and the one they keep on the boss. The version is `Lightwork` here, the specialization `0` |
| `J;<paladin>;<seal>` | an assignment, by who may change that paladin |
| `R` | asks everybody for their `H` |

The seals are `wisdom`, `light`, `crusader` and `justice`, and `-` is none. As leader or assistant you also answer an `R`
with a `J` for each paladin whose addon doesn't say it. Until somebody's `H` comes, what they know goes by their level.
A setup as text begins with `SETUP2` when there is a seal in it, else with `SETUP1`, which older versions read as well.

## Messages for other addons

Through AceEvent: `LIGHTWORK_PLAN_CHANGED` (an assignment, override, aura or seal changed, here or by the
group) and `LIGHTWORK_COVERAGE_CHANGED` (the coverage was computed again).
On Forever also `LIGHTWORK_SEAL_LOST`, with the key of the seal ("command"): yours is gone before you cast another.
The addon object is
`LibStub("AceAddon-3.0"):GetAddon("Lightwork")`, with `plan` and `coverage` to read.
