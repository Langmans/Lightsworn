# Lightwork — plan

A paladin blessing addon whose whole UI is one idea: a **coverage matrix**, classes as rows and
blessings as columns, each cell saying *which paladin* gives it and *how many players have it*.
It speaks PallyPower's protocol (`PLPWR`) so it sits in a group with PallyPower Forever,
Benediction and PP Forever. Targets: WoW: Forever (16001) and Classic Era.

This file is the design and the research behind it; `README.md` says how the addon works.

**Name**: Lightwork (free on CurseForge on 2026-12-31, when Lightsworn had been taken; it fits every part of the
addon). Every name the
game sees is built from the folder name, as in Huntsworn.

## 1. Why: what the existing addons show

| Addon | Assignment view | Play view | Weak spot for group blessings |
|---|---|---|---|
| PallyPower Forever 1.6.5 | Grid paladin × class, one blessing icon per cell | Bar of class buttons (colour = status), pop-out player buttons | You read *per paladin*; "does every Warrior have Kings?" means scanning a column across rows. Gaps (nobody gives Salv to Mages) are invisible: an empty cell looks like a choice. |
| Benediction 1.2.1 | Blessings page (same grid), Players page, Priorities | Bar: one cell per class with *your* greater blessing, flyout per player | Only your own part on the bar; the group's coverage is behind pages. Strong planner (spec-based, WeakAura parity). |
| PP Forever 1.0.135 | Raid assignments page | All-in-One button + class bars, glow colours | Built around "what do I cast next", not "what does the raid have". |
| Forever Blessings 3.0.0 (raemas, CurseForge `forever-blessings`) | Grid paladin × class (raid), paladin × spec bucket (dungeon), personal priority lists (prio mode) | Mini bar per class/player, aura slot | Same paladin-first grid as PallyPower. Spec buckets in dungeons are a good idea. |
| PallyBuffs 1.2.6 (Haldon, CurseForge `pallybuffs`) | Grid paladin × class, per-player overrides, Salvation ticks per class | Auto-buff button, buff bar | Paladin-first again. Not PallyPower-compatible (see §2). |
| HolyOrders 0.40.2 (CurseForge `holyorders`; TOC 20506 + 16001) | Class rows × paladin columns, classes fold out to members | Cast bar per duty, class fly-out in combat | Still per paladin. Good ideas: plans remembered per roster, per-player wishes remembered by name, pre-planning a paladin who hasn't joined, lane swap, a no-Salvation switch for one encounter. |

The common gap: nobody shows the **group's coverage per class per blessing** at a glance. The
matrix turns PallyPower's data on its side: same information, read the way a raid leader asks it.

## 2. The PLPWR protocol (PallyPower Forever, `PallyPower.lua:1545-2122`)

Prefix `PLPWR`, registered in `PallyPowerValues.lua:7-9`. Sent with ChatThrottleLib (`NORMAL`)
on `INSTANCE_CHAT` / `RAID` / `PARTY`, or `WHISPER` to one player. Plain space-separated text,
one message per addon message (≤255 bytes).

### Index tables (positions on the wire)

- **Classes** (Forever, Era without pets → see below): 1 WARRIOR, 2 ROGUE, 3 PRIEST, 4 DRUID,
  5 PALADIN, 6 HUNTER, 7 MAGE, 8 WARLOCK, 9 SHAMAN. Era/Vanilla build: 9 = PET (no Shaman
  column for Alliance there; Horde paladins don't exist on Era).
- **Blessings**: 0 none, 1 Wisdom, 2 Might, 3 Kings, 4 Salvation, 5 Light, 6 Sanctuary,
  7 Sacrifice (NASSIGN only). Sanctuary is a talent on Era and does not exist on Forever; neither do
  Salvation and Light (see "What a Forever paladin can learn"), so 4–6 are ignored there.
- **Auras**: 0 none, 1 Devotion, 2 Retribution, 3 Concentration, 4 Shadow, 5 Frost, 6 Fire,
  7 Sanctity (Era/Forever; Crusader is 7/8 on TBC/Wrath).

### Messages

| Message | Format | Meaning |
|---|---|---|
| `REQ` | — | "everyone send SELF". Answered by whisper, or to the group in an instance group. |
| `SELF` | `SELF <6× rank+talent hex pair or nn>@<9× blessing id or n>` | My castable blessings (rank, talent points) and my greater blessing per class. |
| `ASELF` | `ASELF <7× pair>@<aura id>` | My castable auras and the aura I hold. |
| `NASSIGN` | `NASSIGN pal class target id@pal class target id…` (≤5 per message) | Plain blessing for one player (override). Names: space → `_`. id 0 clears. |
| `ASSIGN` | `ASSIGN <pal> <class> <id>` | Set one class cell of a paladin. |
| `PASSIGN` | `PASSIGN <pal>@<9× id>` | Set a paladin's whole row. |
| `MASSIGN` | `MASSIGN <pal> <id>` | Same blessing for every class. |
| `AASSIGN` | `AASSIGN <pal> <aura id>` | Set a paladin's aura. |
| `CLEAR` / `CLEAR SKIP` | — | Wipe assignments (leader: everyone's; free-assign: own). SKIP keeps auras. |
| `PPLEADER <name>` | — | Sent before SELF by a raid leader running PP. |
| status | `FREEASSIGN YES\|NO \| SYMCOUNT <n> \| COOLDOWNS:d:r:d:r` | Anyone may edit me; Symbols of Kings; Lay on Hands / DI cooldowns (`n` = none). |

### Authority

A message that sets someone else's assignments is applied only when the sender is a leader /
assistant (`leaders[]`), or the target has Free Assign on, or sender = target
(`PallyPower.lua:1963`). In an instance group only self or free-assign count (`CanControl`,
`:2124`). We must apply the same rule, or our edits are silently dropped by their copies.

### Quirks to design around

- **No versioning, no checksum.** The latest message wins; a lost message just leaves a copy
  stale until the next `SELF`. We resend on group change, `REQ`, and after our own edits.
- **Names**: Forever players can be "First Last". Only `NASSIGN` encodes the space; `ASSIGN`,
  `PASSIGN`, `MASSIGN`, `AASSIGN` rely on a greedy `(.*)` and work by luck. Parse right-to-left.
- **`SendMessage` drops an identical message sent twice in a row** (`lastMsg`, `:1677`), and its
  local `type` shadows the parameter (`:1679`), so only the explicit WHISPER path differs.
  Re-sending the same `ASSIGN` to undo/redo needs another message in between.
- **No greater/normal distinction in SELF**: the rank pair is the normal blessing. Whether a
  paladin knows the *greater* one is inferred from level (Benediction: 52–60).
- Pets: removed from the Forever build. PallyPower's changelog (v10.01, re-read 2026-12-12): pets "can
  no longer receive buffs" on Forever. Benediction 1.3.0 still plans pets there; we follow PallyPower.
- The protocol is unchanged in PallyPower's newest source (v11.08, read 2026-12-12).
- Rank/talent hex pairs: on Forever talents are always 0 (no improved blessings).

### The other prefixes we can read (optional)

- `Benediction` (protocol 3): rich, versioned (revision + checksum, a "driver" copy plans). Benediction
  already bridges to PLPWR, so speaking PLPWR is enough to see its paladins.
- `DSPPB3` (PP Forever): GUID-keyed, spell IDs, `H|`, `A|guid|9 classes,aura`, `Q`. Also bridges to PLPWR.
- `NLPT` (Nyte Lyte's Paladin Toolkit). Benediction's `Core/Foreign.lua` documents all three.

- `FBLESS` (Forever Blessings): its own sync (modes, spec buckets). It also speaks PLPWR and DSPPB3.
- `PLPWR_SYNC` (PallyBuffs): **not** PallyPower's protocol despite the name. Colon-separated
  `STATE:rev:chunk:total:authority:payload`, `SET:`, `OVERRIDE:`, `CLEAR:`, `SYNCREQ`, with a
  revision number. Its own class order (Warrior, Rogue, Priest, Mage, Warlock, Hunter, Druid,
  Paladin, Shaman) and blessings (1 Might, 2 Wisdom, 3 Kings, 4 Light; Salvation is a separate
  per-class tick cast with right-click). The sender states its own authority (`authority=1`) and
  the receiver trusts it. A PallyBuffs paladin is invisible to PLPWR addons, and to Lightwork v1.
- `HolyOrders` (HolyOrders): its own versioned protocol. Toward PLPWR it only **sends** (its
  own `SELF` plus `PASSIGN`/`NASSIGN` for the rows it holds), never reads, and that is off by
  default (`legacyBroadcast`). So a HolyOrders group can drive PallyPower paladins, but sees
  nothing back.

Decision: **v1 speaks PLPWR only.** Benediction, PP Forever and Forever Blessings translate to
it already; PallyBuffs doesn't speak it, HolyOrders only sends it.

### PLPWR as Forever Blessings 3.0.0 speaks it (`Bridge.lua`, read 2026-11-15)

It's a partial dialect, so a paladin running it looks different from a PallyPower paladin:

- **Only Might, Wisdom, Kings.** Its blessing list has just those three (its own order Might,
  Wisdom, so wire 1↔2 swapped). PLPWR ids 4 (Salvation), 5 (Light) and 6 (Sanctuary) become
  "none" both ways: a PallyPower Salvation/Light cell for an FB paladin is lost, and FB never sends one.
  3.0.0 also dropped its Salvation/Revoke row ("removed from the game"); WhatsTraining's trainer
  table agrees (below).
- **Auras 1–6 only**, no Sanctity (7).
- **No `NASSIGN`**: per-player blessings neither read nor sent. No `PPLEADER`, no cooldowns.
- **Sends only in raid mode** (in a raid, or the mode forced); in a 5-man party it is silent on PLPWR.
- **Always `FREEASSIGN YES`**, `SYMCOUNT 0`, talent digit always 0.
- **Authority is looser**: any paladin in the group (or leader/assistant) may change anyone's row,
  but a change to *your own* row by someone else shows an accept popup first. Worth copying.
- `CLEAR` from an organizer wipes only greater blessings (ignores `SKIP`, keeps auras).

For Lightwork: mark FB paladins (blessings known = M/W/K only, no override support) so the
matrix doesn't offer them a per-player override they'll drop.

### What a Forever paladin can learn (WhatsTraining, `Classes/Camelot/Paladin.lua`)

WhatsTraining's Forever trainer table ("Camelot" is Forever's internal name) lists per level:

- Blessings: Might 19740 (4), Wisdom 19742 (14), **Kings 20217 (20, trained, not a talent)**,
  Greater Might 25782 (52), Greater Wisdom 25894 (54), Greater Kings 25898 (60).
- **Not on the Forever trainer**: Salvation, Light, Sanctuary, and their greater versions. The
  Vanilla table has Salvation at 26 and Light at 40. Sacrifice 6940 (46) is single-target, not a
  blessing to assign.
- Auras: Devotion, Retribution (16), Concentration (22), Shadow (28), Frost (32), Fire (36).
  No Sanctity, no Crusader.

Wowhead's ability lists (2026-11-15) agree: Forever `forever/spells/abilities/paladin/name:blessing`
has Might (ranks 1–7), Wisdom (1–6), Kings, Greater Might/Wisdom/Kings and no Salvation, Light or
Sanctuary; Classic `classic/spells/abilities/paladin/name:blessing` has Salvation (26), Light (40),
and Greater Salvation, Light, Kings and Sanctuary at 60. Ruben confirms Kings is trained on
Forever. Both clients' data also have Enhanced Blessings (435984: blessings last twice as long; no
engraving teaches it in the data), so durations are read from the aura, never assumed.

That agrees with Forever Blessings 3.0.0. On Forever the matrix has **three columns** (Might,
Wisdom, Kings); on Era up to six (Salvation, Light, and Sanctuary for a talented paladin).
Spell IDs come from a data table per client, never hard-coded in the UI.

## 3. The UI

Mockups were shown in the session (Dutch chat, 2026-11-15). Agreed with Ruben:

### 3.1 Matrix window (planning + status)

- Rows: the classes present in the group (with player count). Columns: the client's blessings —
  Forever: Might, Wisdom, Kings; Era: Might, Wisdom, Kings, Salvation, Light (Sanctuary if any
  paladin has it).
- A cell: the paladin's colour dot + name, `have/total`, time left on the first to expire.
  Background: green all / yellow some / red none. Empty (`—`) = deliberately nobody.
  Red with a reason ("tank, off") when a rule excludes it.
- **Exceptions**: a blue corner on a cell where a player has a plain-blessing override or
  misses it for a reason; a click on the class row folds out its players, each with their
  blessings and times (as Benediction's flyout, but inline).
- **Assigning**: paladin chips above the matrix (colour, name, the blessings they can cast);
  drag a chip onto a cell, or click a cell and pick a paladin; mouse wheel cycles, as PallyPower.
  Rule enforced in the UI: a paladin can be in only one column per class (one blessing per
  paladin per target in the game), and a cell only accepts a paladin who knows that blessing.
  Edits we are not allowed to make (§2 Authority) are shown locked.
- Auto-assign button: a simple priority table per class (e.g. Warrior: Kings, Might, Light;
  casters: Wisdom, Kings, Salvation, Light; tanks never Salvation), handed out over the paladins
  by what they can cast, a talented paladin first for an improved blessing. Benediction's spec
  planner stays a later option.
- **Rows** follow the group; on Era a Pets row (PLPWR class 9 there), not on Forever (pets
  can't be buffed).

### 3.1a Aura strip

A row of chips above the matrix, one per paladin: the aura they hold, their name, their talent badges.
The chip is also what you drag onto a cell. Wheel or click on the aura icon changes the aura. Two
paladins on the same aura is a conflict (only one counts) when the aura reaches both: party auras
only within one raid group; on Forever the three resistance auras reach the whole raid (Benediction's
`Core/Data.lua`, SpellEffect 65).

### 3.1b Talents made visible

Who has an improved version matters for who should give what. PLPWR already carries it:
`SELF` and `ASELF` send a talent count per blessing and aura (the second hex digit).

- On the paladin chip: a small rank badge per improved blessing/aura (`M+5`, `W+2`, `Dev+5`),
  and a mark for talent-only spells they have (Kings, Sanctuary, Sanctity Aura).
- In a cell or aura chip: a star when the paladin giving it has the improved talent; a hint
  ("Aldo has Improved Might 5/5") when an untalented paladin holds a cell a talented one could take.
- Auto-assign prefers the talented paladin, as PallyPower ranks them (rank + talent points).

What exists where (talent data, `.spelldata`, Era 1.15.9.70576 / Forever 1.60.1.70755):

| Talent | Era | Forever |
|---|---|---|
| Improved Blessing of Might (5) | ✅ | ❌ |
| Improved Blessing of Wisdom (2) | ✅ | ❌ |
| Blessing of Kings (talent) | ✅ | trained at 20 (20217), not a talent |
| Blessing of Sanctuary (talent) | ✅ | ❌ |
| Improved Devotion Aura (5) | ✅ | ❌ |
| Improved Retribution Aura (2) | ✅ | ❌ |
| Improved Concentration Aura (3) | ✅ | ✅ (trait 134821) |
| Sanctity Aura (talent) | ✅ | ❌ |

**Season of Discovery runes** (Era client data, `.spelldata` 1.15.9.70576, engravings with
"Engrave …" names). The paladin runes that touch blessings or auras:

| Rune | Slot | Effect for Lightwork |
|---|---|---|
| Improved Sanctuary (429133) | Helm | Sanctuary prevents more and deals more damage: a "better Sanctuary" badge, like a talent. |
| Aura Mastery (407624) | Pants | An active ability that strengthens the held aura for a short time; a cooldown on the aura chip. |
| Hand of Sacrifice (409935) | Pants | Single-target, not a blessing to assign; ignored. |
| Enhanced Blessings (435984) | not an engraving in the data (source unknown) | Blessings last twice as long, half the mana: durations read from the aura, never assumed. |

The Forever column rests on the client's `TraitDefinition.csv` and on PallyPower and Benediction, which
both find no talent there that improves a blessing.

PLPWR carries no runes, so other paladins' runes are unknown unless they run Lightwork. Your own
come from `C_Engraving.GetRuneForEquipmentSlot(slot)` (Era client, checked 2026-12-12). Not in v1:
a badge on only your own chip says little.

Forever's talent tree is reworked (Wowhead's Forever talent calculator shows new talents such as
Oath of Light, Shieldsworn and Divine Precision), so on Forever the talent marks are nearly empty
today. The feature is mainly for Era; on Forever it shows whatever talent digit `SELF`/`ASELF` carry.

### 3.2 Mini-matrix bar (play)

- The same matrix as 16 px squares, coloured by status; **your** cells outlined.
- Left-click on one of your squares = your blessing on that class: the greater one when you know it
  (and have a Symbol of Kings), else the plain one on the next player who misses it. Right-click =
  always the plain one. Most Forever paladins are under 52, so the plain path is the common one.
- The plain blessing is cast at the highest rank the target's level allows (a rank trained at N needs
  a target of level N-10), by name plus rank.
- Beside each row a short label for your cell: what's short (`4/5`) or the time left.
- Hover = a tooltip with the cell's players and their times, usable in combat.

### 3.3 Native ElvUI skin

When ElvUI is loaded, Lightwork's frames look like ElvUI's own, built in rather than through a
separate skin addon (`## OptionalDeps: ElvUI`):

- Window, chips, cells and bar squares get ElvUI's backdrop template (`SetTemplate`, Transparent
  for the window), its border colour, font and statusbar texture from `E.media`.
- Buttons, close button, edit boxes and icons through ElvUI's Skins module (`S:HandleFrame`,
  `S:HandleButton`, `S:HandleEditBox`, `S:HandleIcon`; `ElvUI\Game\Shared\Modules\Skins\Skins.lua`),
  registered with `S:AddCallbackForAddon`, and only when ElvUI's skinning for addons is on.
- Status colours (green/yellow/red) and paladin colours stay Lightwork's; only the chrome changes.
- One skin layer (`UI/Skin.lua`): a plain default look and an ElvUI look, chosen at load. The UI
  code asks the skin layer for a frame and never calls ElvUI directly. ElvUI_ZygorSkin
  (`Style.lua`) is the local example of the same calls.
- Without ElvUI: a plain, compact default (no textures of our own beyond the blessing icons).

## 4. Technical outline

Set up as the wow-addon-workflow skill says, tooling copied from FishCatchVisualizer (the newest
addon with a window and dev screenshots), the in-game tests from LibDataGrid-1.0:

- Libraries embedded from pinned `.pkgmeta` externals: Ace3, LibDataBroker + LibDBIcon (minimap
  button), LibAboutPanel (About page), LibButtonGlow (the most urgent square), and on Forever only
  LibSpecialization (a feral druid, enhancement shaman or ret/prot paladin gets Might from
  auto-assign when nobody gives their class Might).
- The bar stays out of Blizzard's Edit Mode (Ruben, 2026-12-12): a strip above it, there only out of
  combat with the mouse on the bar, drags it. One place and scale, the same on both clients.
- A `.toc` per client (`Lightwork_Forever.toc`, `Lightwork_Vanilla.toc`): only Forever loads
  LibSpecialization; the code tells the client apart by `WOW_PROJECT_ID`.
- The key is the game's own `Bindings.xml` with a secure button, not LibKeyBound: its newest tagged
  release misses the Classic templates.
- Spec first (busted), `tests/check.lua` at 100% line and type coverage; types in
  `annotations/Addon.lua`.
- `InGame/Tests.lua` (WoWUnit, debug only) for what the test client merely assumes: the `C_` calls
  exist on both clients, the spell names resolve, the aura fields have the types we read.
- `Core/Dev.lua`: dev screenshots, debug only, off until switched on.
- Every game-visible name from the folder name; `tests/names_spec.lua` loads it as "Tester".
- Fixed sets are named tables: `Addon.blessings.might`, `Addon.auras.devotion`, `Addon.status.good`.
- Options: plain AceConfig in their own window (`/lightwork options`) and in Settings.
- Nothing builds tables in the aura scan, the coverage refresh or the bar's ticker.
- The `C_UnitAuras`, `C_Spell` and `C_SpellBook` calls it needs exist on both clients (checked with
  the API data 2026-12-12), so no compatibility layer; C_Everywhere (Jaliborc) is the fallback idea.

| File | Pure? | Does |
|---|---|---|
| `Core/Data.lua` | yes | Blessings, auras, classes, ranks and talents per client. |
| `Core/Wire.lua` | yes | Encodes and decodes every message of §2. |
| `Core/Plan.lua` | yes | Paladins (known blessings, auras, free assign), assignments, overrides; applies the authority rule. |
| `Core/Coverage.lua` | yes | Plan + roster + buffs → per class × blessing: paladins, have/total, soonest expiry, status. |
| `Core/AutoAssign.lua` | yes | The priority table per class, handed out over the paladins. |
| `Core/Roster.lua` | no | Group units, class, level, dead/offline; secret values guarded. |
| `Core/Buffs.lua` | no | Blessings on each unit; what is secret in combat keeps its last readable value. |
| `Core/Spells.lua` | no | What you can cast yourself: ranks, greater blessings, talent points. |
| `Core/Comm.lua` | no | Prefix, sending through ChatThrottleLib (PLPWR is raw text, not AceComm), REQ on join. |
| `Core/Edit.lua` | no | What the window does to the plan: change, send, tell the others. |
| `UI/Skin.lua` | no | Default look, or ElvUI's when it is loaded (§3.3). |
| `UI/Matrix.lua`, `UI/Bar.lua` | no | Window and mini-matrix. Secure action buttons for casting. |

Public AceEvent messages (hook points for other addons and later modules):

- `LIGHTWORK_PLAN_CHANGED`: an assignment, override or aura changed, by you or over the wire.
- `LIGHTWORK_COVERAGE_CHANGED`: buffs, roster or plan changed and the coverage is recomputed.

Secure buttons: the target unit of a cast can't change in combat. Out of combat each of your
squares gets `spell` = greater blessing and `unit` = a class member in range; in combat it keeps
that unit. Same limitation as PallyPower; to accept or to solve with a secure state driver.

Duration differs per client: Era 5 min normal / 15 min greater; Forever 60 min for both.

### Modules

v1 is the **planner** (matrix, aura strip, mini-matrix bar). What later modules would share (plan,
roster, buffs, coverage) is in `Core/`, and the two messages above are their way in, so the second
module can become an AceAddon module as in Huntsworn without moving anything. Ideas, not decided:

- **Social buff button** (Ruben, 2026-12-12: an issue of its own): one button that blesses people
  outside the group. PP Forever's (`SocialBuffs.lua`) offers a blessing to players you target, mouse
  over or see a nameplate of, and to whoever just buffed you ("return buffs"); it skips who already has
  a blessing of yours, pauses while mounted, in instances, low on mana, or when it would flag you for
  PvP; right-click skips someone for 5 minutes, shift-right-click for good. Out of combat only.
- Blessings you cast in a battleground: the game hides other players' buffs there, so remember your own
  casts, as PallyPower does since v10.12.
- Oath of Light (Forever talent): a 5-minute buff on one player, usually the tank (PallyPower v11.08).
- Rebless after death: a queue of players who lost their blessings by dying, filled after a rez,
  emptied as they are covered again. The rez itself stays with SmartRes2 (supports Forever and Era).
- Pull check: on a ready check, tell the leader only the gaps ("2 mages miss Kings").
- Symbol of Kings stock per paladin (Era; `SYMCOUNT` is already on the wire), a vendor reminder.
- Presets per roster and boss, including a resistance aura per boss.
- Salvation handling on Era: never on tanks, a no-Salvation switch per encounter.
- Player requests (`!bless want kings`), shown as a marker in the matrix.
- Flavour: an order's ledger (souls blessed per session and lifetime, most-blessed player, mana
  spent, milestones as toasts); bowing back at a `/thank`; lines on cast via BattleCry rather than
  built again; a halo on the unit frames of players carrying your blessing.

Not ours (already covered on Forever): rez coordination (SmartRes2), seals, threat, tracking,
and a personal buff monitor (SmartRebuff - Forever Buff Monitor).

### Later idea: LibItemDB as an optional dependency

Suggested from the SlotSeeker session (2026-11-17, not verified here): LibItemDB
(CurseForge `libitemdb`, LibStub `LibItemDB-1.0`) knows the stats a blessing gives per rank
(Kings as a real %), lists buffs by category, and scores buffs on the same EP scale as gear.
Possible uses: a cell tooltip with what a blessing is worth to that player, or a "best blessing
for this class" hint feeding auto-assign. It is a separate 36 MB addon, so only an optional
dependency (`LibStub("LibItemDB-1.0", true)` and `DB:IsReady()`); licence not stated; it
supports Forever. Not for v1.

## 5. Open questions (for Ruben)

None left. Decided 2026-11-15: name (since changed to Lightwork); auto-assign = priority table; auras = strip above the matrix, plus talents
made visible; Era gets a Pets row, Forever doesn't.

## 6. Needs the real client

- Forever: the current level cap, so whether Greater Blessings (52/54/60) can be learned yet.
- Forever: how the game writes the sender of an addon message for a "First Last" character.
- Forever: which aura fields are secret in combat in a dungeon and raid.
- Both: the window and bar with ElvUI on and off.
- Era: whether a click on a pet's row reaches the pet with the plain blessing.
- Both: a test group with a PallyPower and a Benediction paladin, to see our `ASSIGN` /
  `NASSIGN` accepted in their windows.
