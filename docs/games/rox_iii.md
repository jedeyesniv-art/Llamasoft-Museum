# Rox III / Rox 64

- id: rox_iii
- year: 1982
- machines: VIC-20, Commodore 64
- by: Jeff Minter (Llamasoft)

## Summary
Defend a moon base from falling rocks with rockets fired three ways; two machines, two games

## Plaque
Rox is a small missile defence game: rocks fall on a moon base and the player answers with rockets fired up-left,
straight up or up-right. Rox III is the VIC-20 game of 1982; Rox 64 is its Commodore 64 cousin of 1983, with a
lunar lander and a rescue by mothership. Both are written in BASIC.

## About
The tile holds two games on one idea. In Rox III, for a VIC-20 with an 8K expansion, rocks fall towards a moon base
at the foot of the screen. The base cannot move. It fires rockets in three directions, and the player must choose the
one that will meet the rock. A rock that lands shakes the ground. Three "Panics" a game destroy the rock in flight
outright. Waves are counted as "Rox attacks", with a bonus at the end of each.

Rox 64 is not a conversion but a second game. A lunar module descends and lands, a meteor shower begins, and the
rocket stations fire left, up and right. Its title explains the rest: "Too many ground impacts result in an
earthquake! Survive 60 meteors for bonus and rescue by mothership!" The final score adds a bonus for shooting
accuracy, and the ten best scores are kept with a line of text each.

Rox III is dated 1982 by Wikipedia and Rox 64 to 1983 by gamescrobbler.com; no year was found in either program.
Both are written almost wholly in BASIC. Rox 64's title credits it "BY JEFF MINTER"; Rox III's says "Llamasoft
presents". "Llamasoft: The Jeff Minter Story" includes Rox 64 and the ZX Spectrum Rox III.

## How to play
- A rock falls. Fire the rocket that will cross its path: left, up or right. One rocket flies at a time.
- A rock that reaches the ground damages the base. Too many, and the base is destroyed (Rox III) or an earthquake
  ends the mission (Rox 64).
- The Panic destroys the rock at once. You have three a game: keep them for the rock you cannot reach.
- Rox III: each completed attack scores a bonus, and the attacks get harder.
- Rox 64: survive 60 meteors and the mothership collects you, with bonuses for accuracy and an intact base.

## Controls
- {X}: fire up-left
- {A} or {Y}: fire straight up
- {B}: fire up-right
- {RB}: Panic
- {START}: start (the game's Return key in Rox III, S in Rox 64)
- {BACK}: our menu (the game pauses)
- Title: {A} starts
- Keyboard: the machines' own keys - V, B and N fire left, up and right; Space is the Panic; Esc opens our menu,
  F11 is full screen

Rox III (VIC-20):
- Keyboard: Return starts; any key other than V, B and N sets off a Panic

Rox 64 (Commodore 64):
- {A}: also skips the landing at the start of a game (Enhanced)
- Text for the score table: type it on the keyboard, {A} enters it; {A} starts a new game from the table
- Keyboard: S starts, A aborts the mission, Return enters the text, Space starts a new game

## Versions
- **Rox III - VIC-20 (1982), enhanced** - the game's own BASIC program on our VIC-20; the rock and the rocket glide
  between the steps the BASIC makes.
- **Rox 64 - Commodore 64 (1983), enhanced** - the game's own BASIC program on our Commodore 64. The rock and the
  rockets glide and every pass takes the same time; the loading screen is skipped and {A} skips the forty-second
  landing.
- **Original** - either version with Enhanced mode switched off in its menu. Emulated copies (VICE) are kept as the
  reference and are not offered on the tile.

## In this collection
- Both files are Llamasoft's own emulator images of 1996, from the coverdisc of Retro Gamer issue 12 (2004). Rox
  III was first added from Juan A. Maestre's transfer of his own Spanish tape; in memory it is the same game.
- Rox III, a fix for everyone (setting bug_fixes): the game sets the screen's place for a British (PAL) VIC-20 only
  when the first rock lands. On the NTSC machine the collection uses by default, the ground sat above black space
  and then the whole picture dropped 26 lines for good. It now stays where it starts.
- Rox 64, a fix for everyone: a race at the start of a game could announce "MOON BASE DONE IN" before a rock had
  fallen. The lander is now moved into place before the sprites are switched on.
- Both games read the keyboard only; the pad's buttons are ours.
- Video: Rox III runs as an NTSC VIC-20 by default, Rox 64 as a PAL Commodore 64 (whichever is slower).

## To check
- Rox III's year: Wikipedia only (the launcher once said 1983). NOTES.md lists it as still in doubt.
- Rox 64's year: gamescrobbler.com only; not read again for this draft.
- Why "III": no earlier Rox was found. The Jeff Minter Story's list has a "Rox" between Andes Attack and Attack of
  the Mutant Camels, which the repo's notes take to be Rox 64.
- Rox III's rules beyond the keys (what ends the game, its "secret bonus" and "Deltoid attack danger" messages) were
  read from the listing's text only, not played.
- Jeff Minter on Rox 64: the "Halcyon Days" interview has him naming it with Ratman as an embarrassment; the wording
  was not read at first hand.
- Keyboard: the keys listed are the games' own (retro8 passes the PC keyboard to the machine).

## Sources
- src/catalogue.cpp (Rox III 1982: Wikipedia; Rox 64 1983: gamescrobbler.com; one tile, owner 2026-12-15)
- src/games8.cpp (both files; TileOf; NtscBugFixes; BugFixes "rox_64"; BootSkipLine; SceneSkipLines)
- src/retro8_main.cpp (CurrentScreenPad "rox_iii" and "rox_64", StartKey)
- disasm/rox_iii_vic20.bas, disasm/rox_64_c64.bas (the games' listings: Rox 64's title text, quoted above)
- NOTES.md ("The owner's downloads of 2026-12-13", "Native versions of the 2026-12-13 games", "The Retro Gamer 12
  coverdisc", "The coverdisc's early games, native", "The catalogue")
- https://en.wikipedia.org/wiki/Jeff_Minter (Rox III, VIC-20 / ZX Spectrum, 1982; Rox 64, C64, 1983)
- https://en.wikipedia.org/wiki/Llamasoft:_The_Jeff_Minter_Story (Rox 64 and the Spectrum Rox III in it)
- https://dadgum.com/halcyon/BOOK/MINTER.HTM (Halcyon Days: interview with Jeff Minter)
