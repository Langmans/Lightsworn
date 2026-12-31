# Development

`tests\check.lua` runs StyLua, WoW Lua LS and the busted specs, with 100% line and type coverage;
`tests\setup-lua.ps1` builds the Lua it needs. `tests\wow.lua` is a simulated client, Forever or Era.
In the game, `InGame\Tests.lua` checks with [WoWUnit](https://github.com/Jaliborc/WoWUnit) what that
client only assumes.

A copy straight from the repository has a *Dev screenshots* switch in its options: the first time each
kind of moment happens it says so in chat and takes one screenshot.

## Pictures

The slides in the README and in CurseForge's gallery come from `node media/gallery/draw.mjs`, which puts the drawings of
`media/` in them. After a change to one of those drawings run it again, and replace the slide on CurseForge.

## Translations

A file per language in `Locales/`: German, French, Spanish, Russian and Korean, and English for the rest. No native
speaker went over them yet, so corrections are welcome. `enUS.lua` says above each string where it shows and what its placeholders hold. `tests/locales_spec.lua` checks that a translation has every string, with the same
placeholders in the same order. For another language: copy `deDE.lua`, change the language in its `NewLocale`, and add it
to both `.toc` files and to the list in the spec. What other players read in the chat is in the language of who sends it.

## Renaming

Every name the game or another addon sees comes from the folder's name. A rename is: the folder, the two
`.toc` files (their names and `SavedVariables`), `Bindings.xml`, `Modules\CombatTracker\Slides.xml`, the rockspec, `.wowluarc.json` and
the texts here. `tests\names_spec.lua` guards it.
