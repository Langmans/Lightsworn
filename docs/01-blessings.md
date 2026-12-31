# Handing out blessings

What Lightwork does in a group. For your own seal and procs in a fight there is the
[Combat Tracker](modules/combat-tracker.md); the [README](../README.md#modules) lists all modules.

The blessings are a module too: switched off, the window, the bar, its key and their toasts are gone, and Lightwork
tells the group nothing and hears nothing. The Combat Tracker goes on, also beside PallyPower. In a group the window
then shows what the [Group check](modules/group-check.md) finds.

- **The window** (`/lightwork`): a row per class, a column per blessing. A cell shows the paladin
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
- **Undo:** the first entry under Setups takes back your last Auto-assign, Clear or loaded setup, with the blessings,
  auras and seals as they were; once more does it again. Also as `/lightwork undo`, until you join or leave a group.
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
- **Seals:** the icon at the end of each paladin says whose Judgement stays on the boss: Wisdom, Light, the Crusader or
  Justice. Click or wheel for another; the same one twice turns red. With two or more paladins Auto-assign hands them out,
  first Wisdom, then Light, or the one you pick in the options. Yours is on the bar: a click casts the seal, and with
  Judgement you put it on the boss. Whether it is still there you have to see for yourself: Lightwork doesn't watch
  that, as Forever hides a boss's debuffs in a fight. The idea, and the messages for it, are of
  [Sealed & Blessed](https://www.curseforge.com/wow/addons/sealed-blessed): its players see your seals and you theirs.
  PallyPower doesn't show them, so its players get theirs as a whisper, with the button that is also for paladins without
  an addon. *Hand out seals too* on the Auto-assign page switches it off.
- **Paladins without an addon:** who stays silent for some ten seconds gets a place too, with "no addon"
  under their name and what their level gives them (a talent's blessing once somebody has it). Assign
  them like the others; Auto-assign does, and gives you another aura than the one they run when they are not
  yours to assign. As leader or assistant you then get a **Whisper** button: one
  click tells each of them their part, and it comes back only when there is something new.
  An option has it go by itself, ten seconds after your last change (to set); the button counts down meanwhile.
- **Paladins with WhoDoesWhat:** a raid with [WhoDoesWhat](https://github.com/WallHackJack/WhoDoesWhat) follows that
  addon's own plan until somebody sets it to PallyPower, so its paladins may not give what is handed out here. They have
  "own plan" under their name, and a toast names them. What helps: a leader or assistant with WhoDoesWhat presses
  *Fix All* there, which sends its plan here, or sets *Source of Truth* to PallyPower. What the raid chose is only told
  when somebody changes something, so "own plan" is a guess until then.
- **!bless:** a paladin of the group who says this, in a whisper to you or in the group's chat, gets
  their part whispered back. In the group's chat one of you answers: of the paladins with an addon the
  leader, else an assistant, else the first by name. The options can switch it off.
- **!stop:** who whispers you this gets no more whispers from your Lightwork, today or later; the first one of a session
  says so. Your chat tells who did, and the General page has a list to end it. They still get an answer to !bless.
- **To chat:** tells the party or raid who gives what, a line per paladin, of everyone or only of those
  without an addon. A raid's leader and assistants can make it a raid warning.
- **Who misses what:** `/lightwork missing`, or the last entry under To chat, says it in your own chat only: a line per
  paladin with the players they still have to bless. `/lightwork whisper`, or the entry above it, whispers each
  paladin their own part of it, also when you are no paladin yourself.
- **For a raid leader of any class:** you need no paladin for this. The window shows every blessing, the other
  buffs, flasks, food, boss mods and repairs in one place, and the toasts at a ready check come to you too. As leader or assistant
  you also hand out the blessings. The bar and the options only a paladin has any use for stay away.

## Who may change what

You may change your own assignments; the group's leader and assistants everyone's; and anyone those
of a paladin with *free assign* on. Yours is on in a party, whose leader often has no paladin addon, and
off in a raid; the options can set it always or never. In a battleground or finder group you change only
your own.

When somebody else changes your part, a [toast](03-reminders.md) and a line in your own chat say who and what is new,
after two seconds without a change: *Bo changed your part: Kings to Rogue; Devotion Aura*. Options set how long it
waits, and have the chat tell the changes to everybody's part too, or none.

## On Classic Era

On Classic Era there is more to give, and pets to give it to:

![The same window and bar on Classic Era: columns for Might, Wisdom, Kings, Salvation and Light, the paladins' talents under their names, and a row for the pets](../media/coverage-era.svg)

A cell in pale green with `+1` is a blessing somebody has though nobody is assigned to it, from a
paladin outside the group for instance.
