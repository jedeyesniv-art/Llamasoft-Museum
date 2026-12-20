# Gridrunner (iOS)

- id: mino_gridrunner
- year: 2012
- machines: iOS (iPhone, iPad)
- by: Jeff Minter and Ivan Zorzin (Llamasoft)

## Summary
Gridrunner at thirty, redrawn as an early-1980s arcade cabinet - with the VIC-20 and C64 games inside

## Plaque
For Gridrunner's thirtieth birthday Llamasoft rebuilt its first hit as the arcade machine it never was: a ship on a
grid, the segmented enemies winding down, the zappers on the edges. Turn the cabinet and it becomes the Commodore 64
game of 1982, then the VIC-20 original.

## About
Gridrunner (VIC-20, 1982) was Llamasoft's first big seller: a fast shooter after Centipede, in which a small ship
moves freely over a grid, long segmented enemies zig-zag down through the pods left on it, and zappers patrolling the
edges fire across the rows and columns. The iOS game of 2012 keeps all of that and, in Wikipedia's words, pares it
back "to a style reminiscent of early 1980s arcade games". Its title screen carries both dates - "(C)1982, 2012
LLAMASOFT" - and the line "30 YEARS OF FLUFFINESS!".

The app holds three games. Held upright it is the new one; turned on its side it becomes the Commodore 64 version, and
turned the other way the VIC-20 original. Those, with the PURE and CASUAL modes, more levels and a restart-from-best
option, were sold inside the game as "OXTENDED MODE"; in the version kept here (1.2) the purchase is gone and
everything is open.

Released in February 2012 and well reviewed: Eurogamer called it "the best shooter on iOS" and Touch Arcade "a retro
remake done right" (both as quoted by Wikipedia). A Mac version followed in August 2012, and an enhanced Gridrunner is
half of Minotaur Arcade Volume 1 (2018).

## How to play
- Move the ship anywhere on the grid; shoot the segmented enemies as they wind down the screen. A hit breaks the
  chain.
- Keep out of line with the zappers on the edges when they fire across the grid.
- {RB} turns the cabinet: the new game, then the C64 version, then the VIC-20 version.
- On the menu, {X} or {Y} changes the mode (PURE, CASUAL, SURVIVAL ...).

## Controls
- {LS}: move the ship (analog)
- {A}: start
- {X} / {Y}: the mode button on the menu
- d-pad left / right: the menu's arrows
- {RB}: turn the cabinet - iOS, C64, VIC-20
- {START}: pause (and resume)
- {LT} / {RT} on the pause screen: the ship's speed, 50% to 150%
- {B}: leaves the game from its opening screen
- {BACK}: this collection's menu over the game (Resume, the game's own Back, Restart, settings, Return to launcher)
- Phone as touchscreen (a setting, off by default): a phone on the same Wi-Fi scans the code the launcher shows and
  becomes the iPad's screen - real multi-touch, no picture on the phone, and its tilt if turned on
- Keyboard: no keys for play. The mouse is a finger on the iPad's screen; Esc opens this collection's menu; F11 or
  Alt+Enter switches between fullscreen and a window

## Versions
- **iOS (2012), version 1.2** - one tile, three games inside, changed with {RB}: the 2012 game (upright, with the
  cabinet art beside it and the scores moved into that art), the Commodore 64 game and the VIC-20 game (both
  landscape). The app draws its VIC-20 game upside down in that position, on a real iPad too; here it is shown the
  right way up.

## In this collection
Runs from the original iPad app file (gridrunner.ipa, a decrypted copy of the App Store release, version 1.2) in this
project's patched touchHLE, an emulator of early iPhone OS apps. The pad layout, the picture beside the 4:3 screen
(here: Gridrunner cabinet art, with the score display moved into it; black bars as a setting) and the sound fixes come
from Minotaur Project Remastered, folded into this collection in December 2026.

The menu on {BACK} has the game's settings (volume, the look beside the picture, Enhancements on / off - off shows it
as the iPad drew it; for this game also Stick dead zone). Saves, scores and achievements are kept on this machine in
userdata\minotaur; OpenFeint and Game Center are switched off and nothing goes online. The scores and achievements are
recorded but this launcher does not show them (Minotaur Project Remastered's launcher does).

The ship moves by the stick's own position rather than the eight directions the app's joystick support knew, through a
small patch of the game's code. The other Gridrunners - the VIC-20, C64 and later ones - have their own tiles.

## To check
- The release date: 17 February 2012 (gingerbeardman, used by the launcher); Wikipedia's pages say 24 March, and a
  search result says 24 February.
- Whether the ship fires by itself (no fire button is mapped on the pad, so it should) - not stated in the notes.
- What d-pad left / right touch on the menu (two spots at the screen's sides): taken to be its arrows.
- The version: FACTS.txt says 1.2, the first patch's description says "Gridrunner 1.02".
- Whether Oxtended Mode was ever sold in an earlier release (FACTS.txt marks that as a guess).
- The arcade hardware it imagines: Wikipedia's Llamasoft page says Namco System 86, marked "citation needed".
- Which turn gives which version: the notes say C64 = turned left, VIC-20 = turned right; a forum post found by search
  says the reverse.

## Sources
- docs/minotaur/MINOTAUR.md, docs/minotaur/PORTING-NOTES.md (how each game runs, its screens and pad layout)
- docs/minotaur/FACTS.txt (text found inside the games: credits, story, the Minotaur Project essay)
- src/minotaur/minotaur.cpp (each game's options and settings), NOTES.md "The Minotaur Project, folded in"
- src/catalogue.cpp (the date: "gingerbeardman.com: App Store dates"; series)
- https://blog.gingerbeardman.com/2021/03/08/playing-old-llamasoft-iphone-and-ipad-games/ (release dates; iOS 11)
- https://en.wikipedia.org/wiki/Llamasoft and https://en.wikipedia.org/wiki/Jeff_Minter (the Minotaur Project, the
  machine each game stands for, leaving iOS)
- third_party/patches/touchhle 0003, 0006, 0007, 0035, 0037, 0057, 0062 (the analog ship, the cabinet's turns, the
  scores in the art, the speed on pause)
- https://en.wikipedia.org/wiki/Gridrunner (the 1982 game, the iOS version's style and reviews)
