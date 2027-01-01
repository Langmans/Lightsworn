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

## A release

What changes for players goes under *Unreleased* in `CHANGELOG.md`, in the part it belongs to. Then:

1. `lua tests/changelog.lua release v1.0.0-beta.1` makes that the version of today. Commit it.
2. Tag that commit `v1.0.0-beta.1` and push the tag. `beta` in the name makes it a beta on CurseForge.

`release.yml` runs the checks, builds the zip and puts it on CurseForge and GitHub, with only this version's part of the
changelog. A full version has the parts of its betas too. GitHub gets the older versions folded below it, CurseForge a
link. It stops before anything goes out when the changelog says nothing about the version.

Started by hand (*Run workflow*, or `gh workflow run release.yml`) it is a rehearsal: the zip is the run's artifact.

## The alpha

After each push to `main` whose checks passed, `alpha.yml` (by way of
[AddonTemplate](https://github.com/Langmans/AddonTemplate#the-alpha)) builds the same zip, libraries included, and puts it in the
[pre-release `alpha`](https://github.com/Langmans/Lightwork/releases/tag/alpha) in place of the one before. It goes to GitHub only, always as
[Lightwork-alpha.zip](https://github.com/Langmans/Lightwork/releases/download/alpha/Lightwork-alpha.zip), and the site links to it.
Its version counts the commits since the last release: `v1.0.0-beta.1-alpha.46`.

## Translations

A file per language in `Locales/`: German, French, Spanish, Russian and Korean, and English for the rest. No native
speaker went over them yet, so corrections are welcome. `enUS.lua` says above each string where it shows and what its placeholders hold. `tests/locales_spec.lua` checks that a translation has every string, with the same
placeholders in the same order. For another language: copy `deDE.lua`, change the language in its `NewLocale`, and add it
to both `.toc` files and to the list in the spec. What other players read in the chat is in the language of who sends it.

## Renaming

Every name the game or another addon sees comes from the folder's name. A rename is: the folder, the two
`.toc` files (their names and `SavedVariables`), `Bindings.xml`, `Modules\CombatTracker\Slides.xml`, the rockspec, `.wowluarc.json` and
the texts here. `tests\names_spec.lua` guards it.
