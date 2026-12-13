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
L.KEY_DESC = "Click, then press a key; Escape takes it off. The same as in the game's Key Bindings."
L.KEY_TAKEN = "%s is used for \"%s\". Use it for this instead?"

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
L.HELP_TUTORIAL = "points at what to click, step by step"
L.HELP_GUIDE = "opens the guide"

-- The tutorial. The question it begins with and its two buttons, which are in the options too, in a box
-- with this title.
L.HELP = "Help"
L.TOUR_ASK = "The tour shows you where to click and takes a minute. You can also read the guide."
L.TOUR_ASK_TITLE = "New here?"
L.TOUR_YES = "Start the tour"
L.TOUR_NO = "Read the guide"
-- Its steps, each next to what an arrow points at, some with a title of their own.
L.TOUR_CLASS = "Each class in your group has a row. Click this one to see its players."
L.TOUR_GIVE_TITLE = "Who gives what"
L.TOUR_GIVE = "Click this square and pick the paladin who gives the blessing."
L.TOUR_AUTO = "Click here to have everything handed out at once."
L.TOUR_CAST = "This is the bar. Squares with a gold border are yours: click this one to cast the blessing."
L.TOUR_DRAG = "Drag the bar by this strip to where you want it. The strip shows when your mouse is on the bar."
-- %s is the addon's name, then what the key is called there.
L.TOUR_KEY_TITLE = "Your key"
L.TOUR_KEY = "One key can cast whatever is needed most. Set it in the options, under %s: \"%s\"."
-- In the chat when the tour is over; %s is the slash command, twice.
L.TOUR_AGAIN = "Tour: /%s tutorial. Guide: /%s guide."

-- The guide, a page at a time. |cff...|r colours what is between them, two figures each for red, green
-- and blue.
L.GUIDE_START = "Quick start"
L.GUIDE_START_GROUP = "In a group"
L.GUIDE_START_JOIN = "Join a group. The bar comes up by itself."
L.GUIDE_START_ALONE = "You are the only paladin: every class gets its best blessing by itself. You only have to cast."
-- The slash command's word, then the Auto-assign button.
L.GUIDE_START_MORE = "There are more paladins: type |cffffd200/%s|r and click |cffffd200%s|r."
L.GUIDE_START_CAST = "Left-click a square with a |cffffd200gold border|r on the bar to bless that class."
-- %s is your key; or the addon's name and what the key is called in the game's settings.
L.GUIDE_KEY = "Press |cffffd200%s|r to cast what is needed most. Keep pressing until nothing glows."
L.GUIDE_NO_KEY = "One key can do all the casting. Set it in the options, under %s: \"%s\"."
L.GUIDE_COLORS = "Colours"
L.GUIDE_GREEN = "|cff40c040Green|r: everybody has the blessing. The number is the time until the first one runs out."
L.GUIDE_YELLOW = "|cffe0b020Yellow|r: some miss it. 4/5 means four of five have it."
L.GUIDE_RED = "|cffe04030Red|r: nobody has it."
L.GUIDE_GREY = "|cffa0a0a0Grey|r: the game doesn't let addons see the buffs of these players right now."
L.GUIDE_CLASSES = "Who gets what"
-- %s is the Auto-assign button.
L.GUIDE_CLASSES_INTRO = "What %s gives each class, by how many paladins there are."
L.GUIDE_FIRST = "|cffffd2001st paladin|r"
L.GUIDE_SECOND = "|cffffd2002nd paladin|r"
L.GUIDE_OTHER = "|cffffd200the others|r"
L.GUIDE_MELEE = "Feral druids, Enhancement shamans, and Protection and Retribution paladins want Might first. One of them gets it when their addon shares their specialization."
L.GUIDE_NO_SALVATION = "Warriors get no Salvation: a tank would lose threat."
L.GUIDE_CLASSES_CHANGE = "Want another order? Options > %s."
L.GUIDE_GIVING = "Who gives a blessing"
L.GUIDE_CLICK = "|cffffd200Click|r a square and pick a paladin."
L.GUIDE_DRAG = "|cffffd200Drag|r a paladin from the top onto a square."
L.GUIDE_WHEEL = "|cffffd200Mouse wheel|r on a square: the next paladin."
L.GUIDE_RIGHT = "|cffffd200Right-click|r a square: nobody."
L.GUIDE_PLAYERS = "One player something else"
L.GUIDE_FOLD = "Click a class to see its players and who misses a blessing."
L.GUIDE_SINGLE = "Click a player's square to give them something else than their class. A blue corner on the class's square means somebody differs."
-- %s is the option's name.
L.GUIDE_SINGLE_ERA = "On Classic Era this is off until you switch on \"%s\" in the options: the blessing for one player lasts only five minutes."
-- %s is the button.
L.GUIDE_SETUPS = "|cffffd200%s|r saves who gives what under a name, such as one for the raid and one for a boss. One click puts it back."
L.GUIDE_CASTING = "Casting"
L.GUIDE_BAR_LEFT = "|cffffd200Left-click|r: bless the whole class. This is the greater blessing once you know it and have a Symbol of Kings."
L.GUIDE_BAR_RIGHT = "|cffffd200Right-click|r: bless the one player who needs it most."
L.GUIDE_BAR_GLOW = "The square that |cffffd200glows|r is the most urgent one."
L.GUIDE_BAR_DARK = "A |cffa0a0a0dark|r icon casts nothing: it is another paladin's, or nobody is in range."
L.GUIDE_TOP_ROW = "Your own row"
L.GUIDE_TOP_AURA = "Your aura. Red: it is off, click to cast it."
L.GUIDE_TOP_FURY = "Righteous Fury. Red: you tank without it. Right-click takes it off."
L.GUIDE_TOP_SYMBOLS = "How many Symbols of Kings you have, once you know a greater blessing. Click the number for the way to a vendor."
L.GUIDE_TOP_STRANGER = "On the right: a blessing for who just buffed you, or for your target. Right-click skips them."
L.GUIDE_PLACE = "Its place"
L.GUIDE_BAR_MOVE = "Put the mouse on the bar and drag it by the strip above it. Right-click the strip for the options: lock, size, when it shows."
L.GUIDE_BAR_COMBAT = "In combat the colours keep up, but the game doesn't let the squares change whom they bless."
L.GUIDE_AURAS = "Auras"
L.GUIDE_AURAS_INTRO = "Click a paladin at the top of the window to pick their aura. Red: two paladins have the same one, which adds nothing."
-- Each after the aura's name.
L.GUIDE_AURA_DEVOTION = "more armor. A good first choice."
L.GUIDE_AURA_RETRIBUTION = "damages who hits you. Good for a tank with many enemies."
L.GUIDE_AURA_CONCENTRATION = "casting is set back less by damage. Good for healers."
L.GUIDE_AURA_SHADOW = "for bosses with Shadow damage."
L.GUIDE_AURA_FROST = "for bosses with Frost damage."
L.GUIDE_AURA_FIRE = "for bosses with Fire damage."
L.GUIDE_AURA_SANCTITY = "more Holy damage. Takes a Retribution talent."
L.GUIDE_AURA_PARTY = "An aura reaches only the paladin's own party, so in a raid put a paladin in each party that needs one."
L.GUIDE_AURA_RAID = "The resistance auras reach the whole raid, the others only the paladin's own party."
L.GUIDE_GROUP = "Other paladins"
L.GUIDE_WHO = "Whom you may change"
L.GUIDE_WHO_LEADER = "The group's leader and assistants may change every paladin."
-- %s is the option's name.
L.GUIDE_WHO_FREE = "With |cffffd200%s|r on, anyone in the group may change yours. At first that is so in a party, not in a raid."
L.GUIDE_WHO_FINDER = "In a battleground or a group from the finder you change only your own. Your row fills itself with what no other paladin gives."
L.GUIDE_OTHERS = "What they use"
L.GUIDE_OTHER_ADDONS = "Paladins with PallyPower, PP Forever or Benediction see what you assign, and you see what they do."
-- %s is the button.
L.GUIDE_OTHER_NONE = "A paladin without an addon has \"no addon\" under their name. Assign them too, then click |cffffd200%s|r to tell them."
L.GUIDE_OTHER_ASK = "Any paladin in your group can say |cffffd200!bless|r to hear what they should give."
L.GUIDE_OTHER_CHAT = "|cffffd200%s|r puts who gives what in the group's chat."
L.GUIDE_COMMANDS = "Commands"
L.GUIDE_MACRO = "In a macro"
L.GUIDE_MACRO_WHAT = "This casts what is needed most, as the key does:"
L.GUIDE_MACRO_LINES = "Use both lines: the game casts when you press a key or when you let go, and each line is for one of the two. Only one of them casts."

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
L.BAR_SHOW_BOX = "Show"
L.BAR_CAST_BOX = "Cast"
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
    "A square at the right of your own row on the bar offers a blessing to players outside your group, out of combat and not in an instance. Who gave you something gets a minute, also when the bar is hidden. Everyone near works only with friendly nameplates on."
L.SOCIAL_MODE_NEVER = "Nobody"
L.SOCIAL_MODE_GIFT = "Who buffed me"
L.SOCIAL_MODE_TARGET = "Who buffed me, my target and focus"
L.SOCIAL_MODE_NEARBY = "Everyone near"
L.BORROW_MODE = "Also cast it with"
L.BORROW_MODE_DESC = "Out of combat, where the bar is shown, only while something is needed, and not on a mount or while you eat or drink. The scroll wheel zooms as well. The jump key casts instead of jumping, as the game allows one of the two: press again within two seconds to jump."
L.BORROW_MODE_NEVER = "Nothing else"
L.BORROW_MODE_WHEEL = "The scroll wheel"
L.BORROW_MODE_JUMP = "The jump key"
L.BORROW_IN_TOWN = "Also in a town or inn"
L.BORROW_IN_TOWN_DESC = "The scroll wheel or the jump key casts where you rest too. The reminders stay quiet there."
L.BORROW_SOCIAL = "Also for who is outside your group"
L.BORROW_SOCIAL_DESC = "After what is needed in your group, the scroll wheel or the jump key blesses who is offered one at the right of your own row on the bar. Not who is out of range, and who did not get it is tried again after half a minute."
L.BAR_MINE = "Only your own blessings"
L.BAR_MINE_DESC = "As on PallyPower's bar: a row for each class you bless, with just what you give it. The window keeps showing everything."
L.BAR_STYLE = "Background"
L.BAR_STYLE_DESC = "The bar's. Translucent: you see the game through it. Transparent: no background or border, only the squares and texts."
L.BAR_STYLE_NORMAL = "Normal"
L.BAR_STYLE_TRANSLUCENT = "Translucent"
L.BAR_STYLE_TRANSPARENT = "Transparent"
L.BAR_ALPHA = "Translucent background"
L.BAR_ALPHA_DESC = "How solid the translucent background is."
L.BAR_GROW = "Grows"
L.BAR_GROW_DESC = "Which way the classes go from the row with your aura. Automatic: up while the bar is in the lower half of the screen, else down."
L.GROW_MODE_AUTO = "Automatic"
L.GROW_MODE_DOWN = "Down"
L.GROW_MODE_UP = "Up"
L.BAR_FADE = "Fade out when nothing is needed"
L.BAR_FADE_DESC = "Out of combat the bar goes away while your blessings, aura and Righteous Fury are fine. Move the mouse to its place to see it. Goes well with showing the bar always."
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
L.OTHERS = "Buffs of other classes"
L.OTHERS_DESC = "While there is a priest, druid or mage: who misses Fortitude, Mark of the Wild or Arcane Intellect, under the classes in the window and in a toast at a ready check. Divine Spirit and Shadow Protection too, once somebody has them. A click whispers who gives it."
L.SUPPLIES = "Flasks and food"
L.SUPPLIES_DESC = "Who has no flask and who has not eaten, in the same places. What does nothing for their class does not count, such as a flask of spell damage on a warrior, and neither does food far below their level: at 60 it takes food of level 35. A click in the window tells the group."
L.SUPPLY_MODE_RAID = "In a raid"
L.SUPPLY_MODE_ALWAYS = "Always"
L.SUPPLY_MODE_NEVER = "Never"
L.OTHERS_LABEL = "Other buffs"
L.OTHER_FORTITUDE = "Fortitude"
L.OTHER_WILD = "Wild"
L.OTHER_INTELLECT = "Intellect"
L.OTHER_SPIRIT = "Spirit"
L.OTHER_SHADOW = "Shadow"
L.OTHER_FLASK = "Flask"
L.OTHER_FOOD = "Food"
L.REMIND_OTHERS = "Buffs missing"
L.GAP_NONE = "Everybody has it."
L.GAP_WEAK = "%s (weak)"
L.GAP_WRONG = "%s (wrong kind)"
L.GAP_HINT = "Click: whisper %s who miss it."
L.GAP_HINT_GROUP = "Click: tell the group."
L.GAP_WHISPER = "[%s] Missing %s: %s"
L.WINDOW = "Window"
L.WINDOW_SCALE = "Window scale"
L.ELVUI = "ElvUI's look"
L.ELVUI_DESC = "Off: the addon's own plain look for the window, the bar, the toasts, the tour and the guide. Menus, tooltips and these options stay as ElvUI draws them for every addon."
L.ELVUI_RELOAD = "This reloads the interface. Go on?"
L.MINIMAP = "Minimap button"
