# Syncro

- id: syncro
- year: 1985
- machines: C64
- by: Jeff Minter (Llamasoft)

## Summary
Four conveyor belts, four running creatures: match each belt's speed so every runner stays on the spot

## Plaque
A small puzzle of timing that Jeff Minter wrote for the magazine Commodore Horizons. Four creatures run on four
moving belts; the player sets each belt's speed until every runner holds its place. The idea grew into Syncro II,
one of the six games inside Batalyx. This copy is Llamasoft's own.

## About
Syncro is a short game from outside Llamasoft's boxed releases. MobyGames records it as a type-in listing by Jeff
Minter for Commodore Horizons magazine: four conveyor belts run across the screen, a two-legged, goat-like
"ancipital" runs on each, and the player changes the belts' speeds until each creature runs on the spot inside its
belt's "syncro zone". With all four held there the level is complete and a harder one begins.

Jeff Minter mentions it in the manual of Batalyx (1985), where he explains that game's Syncro II as "a development
of the idea behind SYNCRO, which was published in Commodore Horizons last year". The magazine had asked him for
another game, and the sequel became a part of Batalyx instead.

The program here calls itself "Syncro 9". It comes from the set of emulator images Llamasoft itself put together in
1996, where it sits among Jeff Minter's demos.

## How to play
- Each of the four belts carries one runner. A belt moving faster or slower than its runner carries the runner
  along.
- Change a belt's speed until its runner stays in place in the marked zone.
- Hold all four there at once to finish the level.

## Controls
- {LS} / d-pad: the stick (the game reads only the stick and fire)
- {A} (also {B}, {X}, {RB}, {RT}): fire
- {START}: the F1 key (the game does not read it)
- {BACK}: our menu (the game pauses)
- Keyboard: the game reads no keys; Esc opens our menu, F11 switches full screen

## Versions
- **C64 (1985), enhanced** - the program on our own Commodore 64. It draws with hardware sprites over characters, so
  there was nothing to smooth: the picture is the original's.
- **C64 (1985), original** - the same version with Enhanced mode switched off in its menu: the game as it was.

## In this collection
- The file is "Syncro Demo 1" (17922 bytes) from Llamasoft's 1996 emulator set, as carried on the cover disc of
  Retro Gamer issue 12 (2004).
- In the launcher it is tagged DEMO and sits just before Syncro II and Batalyx.
- mwenge's disassembly of the same program is kept as a reference (he names it "syncrogoat").

## To check
- Versions: the "original" lines were corrected after the draft - the tile offers only our own machine's
  version, and "original" is its Enhanced mode switched off (the emulated copy is not on the tile). What stays
  on with Enhanced off (pad buttons, bug fixes) should be confirmed per game.
- How the stick and fire work the belts (which direction picks a belt, which changes its speed): not read from the
  code.
- The year. The catalogue has 1985 (from Batalyx's date). Jeff Minter, writing in Batalyx's manual in 1985, says
  Syncro was published "last year" - which points to 1984. The issue of Commodore Horizons was not found.
- Whether "Syncro 9" is the magazine's game as printed or a later version of it.
- The MobyGames description was read through a search result's excerpt (the page refused a direct fetch).
- The plaque's "This copy is Llamasoft's own" means the 1996 set; reword if unclear.

## Sources
- src/catalogue.cpp (year and its reasoning, the DEMO note), src/games8.cpp (the file, the versions)
- src/retro8_main.cpp (ReadPad, StartKey), NOTES.md "The Retro Gamer 12 coverdisc" (the controls read from its code:
  stick and fire only; the native version)
- reference/batalyx/MANUAL.md (Jeff Minter's Batalyx manual, Syncro II's design notes: the quotation)
- reference/batalyx/demos/syncro (mwenge's disassembly)
- https://mobygames.com/game/181541/syncro (the type-in, the belts, the ancipitals, the syncro zone)
