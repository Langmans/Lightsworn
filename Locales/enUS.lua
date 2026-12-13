-- English strings, also the fallback for every other client language. Every string has a comment
-- saying where it appears and what each placeholder holds, for translators.
local addonName = ...
local L = LibStub("AceLocale-3.0"):NewLocale(addonName, "enUS", true)

-- One string per line, however long.
-- stylua: ignore start

-- The window's buttons, and the tooltip of the first two.
L.AUTO = "Auto-assign"
L.AUTO_TIP = "Hands the blessings and auras out over the paladins you may change: each class's most useful blessing first, to the paladin with the best rank and talents."
L.CLEAR = "Clear"
L.CLEAR_TIP = "Takes away every blessing and aura of the paladins you may change."
-- The button for the named setups, its tooltip, its menu's entries after the setups, and the popups: %s
-- is a setup's name.
L.SETUPS = "Setups"
L.SETUPS_TIP = "Click: load who gives what from a setup, or save it as one."
L.SETUP_SAVE = "Save as..."
L.SETUP_RENAME = "Rename"
L.SETUP_DELETE = "Delete"
L.SETUP_SAVE_TEXT = "Save who gives what as:\n(a setup with that name is replaced)"
L.SETUP_RENAME_TEXT = "Another name for %s:"
L.SETUP_DELETE_TEXT = "Delete the setup %s?"
L.OPTIONS = "Options"
-- The button that is there when a paladin without an addon has something new to hear; its tooltip shows
-- the texts, then this line.
L.WHISPER = "Whisper"
L.WHISPER_HINT = "Click: tell the paladins without an addon what they give."
-- What such a whisper begins with: %s is the addon's name. Then who gets which blessing, "Might to
-- Warrior, Rogue; Wisdom to Priest": the blessing, then a class or player.
L.WHISPER_START = "[%s] Please give: "
L.NO_PART = "[%s] Nothing for you yet."
L.PART_GIVES = "%s to %s"
-- The button that tells the group who gives what, its tooltip, and its menu: a title, then for each
-- chat (%s) these two.
L.TO_CHAT = "To chat"
L.TO_CHAT_TIP = "Click: tell the group who gives what, of everyone or only of the paladins without an addon."
L.TO_CHAT_TITLE = "Who gives what"
L.REPORT_ALL = "%s: everyone"
L.REPORT_SILENT = "%s: only those without an addon"
L.CHAT_PARTY = "Party"
L.CHAT_RAID = "Raid"
L.CHAT_RAID_WARNING = "Raid Warning"
L.CHAT_INSTANCE_CHAT = "Instance"
-- The window without a paladin in the group.
L.NO_PALADINS = "No paladins in the group"
-- The blessings without their "Blessing of", above the columns and in menus and tooltips.
L.BLESSING_MIGHT = "Might"
L.BLESSING_WISDOM = "Wisdom"
L.BLESSING_KINGS = "Kings"
L.BLESSING_SALVATION = "Salvation"
L.BLESSING_LIGHT = "Light"
L.BLESSING_SANCTUARY = "Sanctuary"
-- A class row's name: %s is the class, %d how many of them.
L.CLASS_ROW = "%s (%d)"
-- A menu entry: nobody gives this blessing, or a paladin holds no aura.
L.NONE = "None"
-- A menu's or tooltip's title for one player: %s is the blessing, then the player.
L.PLAYER_TITLE = "%s for %s"
-- A menu entry for one player: no blessing of their own, the one of their class again.
L.OVERRIDE_CLEAR = "As the rest of the class"

-- Tooltips. A cell's title: blessing, class.
L.CELL_TITLE = "%s: %s"
-- Who gives it, a line each with their rank on the right; %s is a name.
L.CELL_FROM = "From %s"
L.CELL_NOBODY = "Nobody is assigned"
-- A player's state on the right of their name, when there is no time to show.
L.STATE_MISSING = "missing"
L.STATE_UNKNOWN = "can't be read"
L.STATE_OFFLINE = "offline"
L.STATE_DEAD = "dead"
L.STATE_HAS = "has it"
-- What the mouse does, last line of the tooltips in the window.
L.CELL_HINT = "Click to pick a paladin, or drag one here. Mouse wheel: next paladin. Right-click: nobody."
L.CLASS_HINT = "Click to see each player."
L.PLAYER_HINT = "Click to pick a paladin for this player alone."
L.SINGLE_OFF = "Blessings for single players are off in the options."
-- The same for a square of the bar that is yours.
L.BAR_HINT = "Left-click: bless the class. Right-click: bless the one player who needs it most."
-- The bar's squares for yourself: no aura is assigned to you, what the mouse does, Righteous Fury on
-- while the settings say you need it only to tank, and the empty part beside them.
L.OWN_AURA_NONE = "No aura is assigned to you"
L.OWN_AURA_HINT = "Click: cast it."
L.OWN_FURY_HINT = "Left-click: cast it. Right-click: take it off, out of combat."
L.OWN_FURY_EXTRA = "It is on, but you don't tank."
L.OWN_REST_HINT = "Right-click: open the window."
L.OWN_SYMBOLS_HINT = "Left-click: the way to the nearest vendor of Symbols of Kings."
-- The square for somebody outside the group: the blessing and their name, why them, the mouse.
L.SOCIAL_TITLE = "%s: %s"
L.SOCIAL_GIFT = "Just gave you something."
L.SOCIAL_STRANGER = "Not in your group."
L.SOCIAL_HINT = "Left-click: bless them. Right-click: not for 5 minutes."
-- For who is flagged while you are not; a left-click does nothing then.
L.SOCIAL_FLAGS = "Flagged for PvP: a blessing would flag you too."
L.SOCIAL_FLAGS_HINT = "Right-click: not for 5 minutes."
-- The rank a paladin has of a spell, and the talent points in its improved version.
L.RANK = "rank %d"
L.RANK_TALENT = "rank %d, improved +%d"
L.AURA_CONFLICT = "Another paladin in reach holds the same aura."
L.SYMBOLS = "Symbols of Kings: %d"
L.PALADIN_LOCKED = "You can't change this paladin: you are not leader or assistant, and their free assign is off."
L.PALADIN_HINT = "Drag onto a cell to assign. Click or mouse wheel on the aura: another aura."
-- Under the name of a paladin without an addon, and in their tooltip.
L.NO_ADDON = "no addon"
L.NO_ADDON_DESC = "No paladin addon answers for them. What they can give is guessed from their level, and shows once somebody has it when it takes a talent."
-- The bar's handle, and the minimap button.
L.BAR_HANDLE = "Click: open the window. Right-click: options. Drag: move the bar."
L.BROKER_HINT = "Click: open the window. Right-click: options."
-- The key in the game's Key Bindings.
L.BINDING_BLESS = "Cast what is needed most"

-- Chat lines.
L.NOTHING_TO_ASSIGN = "There is no paladin here you may change."
L.NOTHING_TO_REPORT = "Nobody gives anything yet: nothing to report."
-- About setups: %s is a setup's name.
L.SETUP_SAVED = "Setup saved: %s"
L.SETUP_LOADED = "Setup loaded: %s"
L.SETUP_UNKNOWN = "There is no setup named %s."
L.SETUP_TAKEN = "There is a setup named %s already."
-- After loading one, %s is a paladin, or several. The first two are followed by what stays undone, like
-- "Might to Warrior; Devotion Aura".
L.SETUP_CANT = "%s can't give: "
L.SETUP_LEFT = "Nobody for the part of %s: "
L.SETUP_SPARE = "No part in it: %s"
-- /lightsworn help, a line per command.
L.HELP_TOGGLE = "opens or closes the window"
L.HELP_AUTO = "hands out the blessings and auras"
L.HELP_CLEAR = "takes away every assignment"
-- What stands for a setup's name after the word.
L.HELP_NAME = "<name>"
L.HELP_LOAD = "puts a setup back"
L.HELP_SAVE = "saves who gives what as a setup"
L.HELP_BAR = "when the bar shows"
L.HELP_OPTIONS = "opens the options"

-- The options.
L.GENERAL = "General"
L.GENERAL_DESC = "Who gives which blessing to which class, and who still misses it. Works together with PallyPower."
L.SOLO_ASSIGN = "Fill in my own row by itself"
L.SOLO_ASSIGN_DESC =
    "As the only paladin you give every class what Auto-assign would give it. In a battleground or finder group you give what no other paladin gives. What you choose yourself there stays."
-- A box with a dropdown per class; %s is the blessing or aura that comes first if nothing is chosen.
L.FIRST = "First blessing per class"
L.FIRST_DESC = "With more paladins the class's other blessings follow in their usual order."
L.FIRST_AUTO = "Automatic (%s)"
L.FIRST_AURA = "First aura"
L.FIRST_AURA_DESC = "Once chosen, it also goes before the aura you have on when you are the only paladin."
L.NEVER = "Never hand out"
L.NEVER_DESC = "You can still assign it yourself."
L.FREE_ASSIGN = "Free assign"
L.SINGLE = "Blessings for single players"
L.SINGLE_DESC =
    "Lets you give one player something else than their class, and Auto-assign too. It is always the plain blessing, which lasts only five minutes on Classic Era. What others set shows either way."
L.ANSWER = "Answer !bless"
L.ANSWER_DESC =
    "A paladin of your group who says !bless, in a whisper to you or in the group's chat, gets their part whispered back. In the group's chat only one of you answers: the leader first."
L.FREE_ASSIGN_DESC =
    "When anyone in the group may change your assignments, not only its leader and assistants. In a party: not in a raid, nor in a group the game made."
L.FREE_MODE_PARTY = "In a party"
L.FREE_MODE_ALWAYS = "Always"
L.FREE_MODE_NEVER = "Never"
L.BAR = "Bar"
L.BAR_MODE = "Show the bar"
L.BAR_MODE_ALWAYS = "Always"
L.BAR_MODE_GROUP = "In a group"
L.BAR_MODE_NEVER = "Never"
L.BAR_LOCKED = "Lock the bar's place"
L.BAR_SIZE = "Button size"
L.BAR_SIZE_DESC = "The size of the bar's squares. The texts stay as they are; the bar's scale makes everything larger."
L.BAR_KEEP_RATIO = "Keep size ratio"
L.BAR_KEEP_RATIO_DESC = "The bar's squares are as high as they are wide. Unchecked, the height is set apart."
L.BAR_WIDTH = "Button width"
L.BAR_HEIGHT = "Button height"
L.BAR_SCALE = "Bar scale"
L.BAR_LOCKED_DESC =
    "Out of combat, the mouse on the bar brings up a strip above it to drag it by. Locked, the strip stays away."
L.GREATER_FROM = "Greater blessing from"
L.GREATER_FROM_DESC =
    "How many players of a class it takes for a left-click to cast the greater blessing. With fewer it casts the plain one, a player per click, which costs no symbol."
-- When Righteous Fury counts as missing.
L.FURY_MODE = "Righteous Fury"
L.FURY_MODE_DESC = "When the bar and the key ask for Righteous Fury. Never also takes its square off the bar."
L.FURY_MODE_TANK = "When I tank"
L.FURY_MODE_ALWAYS = "Always"
L.FURY_MODE_NEVER = "Never"
L.SOCIAL_MODE = "Bless outside your group"
L.SOCIAL_MODE_DESC =
    "A square at the right of the bar's top row offers a blessing to players outside your group, out of combat and not in an instance. Who gave you something gets a minute, also when the bar is hidden. Everyone near works only with friendly nameplates on."
L.SOCIAL_MODE_NEVER = "Nobody"
L.SOCIAL_MODE_GIFT = "Who buffed me"
L.SOCIAL_MODE_TARGET = "Who buffed me, my target and focus"
L.SOCIAL_MODE_NEARBY = "Everyone near"
L.GLOW = "Glow on the most urgent square"
L.GLOW_DESC = "What the key casts next lights up: your own aura or Righteous Fury when it is missing, else the square of yours with the most players missing the blessing."
-- The reminders' box on the options page, and the toasts: %s is a spell, then the time left.
L.REMINDERS = "Reminders"
L.REMIND_DESC =
    "A toast when one of these is missing or runs out. It comes out of combat, where the bar is shown, and not in a town, on a mount or on a flight."
L.REMIND_AURA = "Your aura"
L.REMIND_BLESSINGS = "Your blessings"
L.LOOK = "Look"
L.LOOK_DESC = "What draws the toasts. Other addons add to the list."
-- %s is the look that is picked then.
L.LOOK_AUTO = "Automatic (%s)"
L.REMIND_TEST = "Show an example"
L.REMIND_TEST_DESC = "Drag it with the left mouse button to where the toasts should come."
L.REMIND_PLACE = "Reset its place"
L.REMIND_OFF = "%s is off"
L.REMIND_LOW = "%s runs out: %s"
L.REMIND_BLESS = "Blessings needed"
-- %s is a key.
L.REMIND_KEY = "Press %s."
L.REMIND_CLICK = "Click its square on the bar."
L.REMIND_EXAMPLE = "An example: drag it to its place."
L.REMIND_EXAMPLE_HINT = "Right-click closes it."
-- At a ready check. The switch and the minutes on the options page; the toast about other tanks (%s is
-- Righteous Fury); and what they are whispered: this addon's name, then the time left.
L.TANKS_FURY = "Tanks' Righteous Fury"
L.TANKS_FURY_DESC = "At a ready check: other paladins who tank and have it off or running out. A click on the toast whispers them."
L.PULL_MINUTES = "Minutes left at a ready check"
L.PULL_MINUTES_DESC =
    "What has less left counts as needed, for two minutes or until the fight starts: Righteous Fury and your blessings, on Classic Era only the greater ones. 0: nothing more than usual."
L.REMIND_TANKS = "%s needed"
L.REMIND_TANK_OFF = "off"
L.REMIND_TANKS_HINT = "Click: whisper them."
L.TANK_OFF = "[%s] Your Righteous Fury is off."
L.TANK_LOW = "[%s] Your Righteous Fury runs out: %s"
-- The box about the Symbols of Kings, the toast's second line, and the chat line when a vendor opens: a
-- number, then what they cost.
L.SYMBOLS_BOX = "Symbols of Kings"
L.REMIND_SYMBOLS = "Say when I have few"
L.REMIND_SYMBOLS_DESC = "A toast in a town or inn. On the bar the number turns red everywhere."
L.SYMBOLS_LOW = "Few is fewer than"
L.BUY_SYMBOLS = "Buy them at a vendor"
L.BUY_SYMBOLS_DESC = "Spends your gold by itself when you open a vendor who sells them."
L.SYMBOLS_TO = "Until I have"
L.SYMBOLS_WHERE = "A reagent vendor sells them."
L.SYMBOLS_HINT = "Click: the way to the nearest one."
L.SYMBOLS_BUYING = "Buying %d Symbols of Kings for %s"
-- The popup about another paladin addon: this one and that one. Its other buttons are their names.
L.RIVAL_TEXT =
    "%s and %s both hand out paladin blessings.\n\nWhich one do you keep? The other is switched off for this character, and the interface reloads."
L.RIVAL_BOTH = "Both"
L.WINDOW = "Window"
L.WINDOW_SCALE = "Window scale"
L.MINIMAP = "Minimap button"
