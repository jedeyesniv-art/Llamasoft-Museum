# Matrix

- id: matrix
- year: 1983
- machines: VIC-20, Commodore 64, Commodore 16 / Plus/4
- by: Jeff Minter (Llamasoft)

## Summary
Gridrunner 2: the grid shooter again with more room, more enemy types and a good deal more going on

## Plaque
Matrix, subtitled Gridrunner 2, followed Gridrunner within a year. The ship, the grid, the droid chains and the
zappers along the edges all return, with new kinds of enemy and a scrolling background added to them. In America it
was sold, confusingly, under the name of another Llamasoft game: Attack of the Mutant Camels.

## About
Matrix keeps the frame of Gridrunner: a ship on the lower part of a grid, firing up at squads of droids that wind
down from the top, with zappers along the edges firing across. Wikipedia sums up the change as "new enemy types and
a scrolling background". The routines of the game's code name some of the additions: camels, handled together with
the zappers' laser shots, and a "deflexor". The VIC-20 version needs an 8K expansion, where Gridrunner had needed
none.

Llamasoft published it in Britain in 1983 for the VIC-20 and the Commodore 64. In the United States, according to
Wikipedia, it was released as Attack of the Mutant Camels - the name of a different Llamasoft game of the same year.
The coverdisc of Retro Gamer issue 12, which carries Llamasoft's own 1996 set of files, has the VIC-20 Matrix under
exactly that name.

The Commodore 16 and Plus/4 version is a conversion by Aaron Liddiment, published in 1986. Its grid is two rows
taller than the Commodore 64's and it adds a colour cycle of its own. The series went on to Voidrunner in 1987.

## How to play
- As Gridrunner: move over the lower grid, fire upwards, destroy every droid squad to end the level.
- Keep out of the zappers' lines when they fire.
- Expect more than Gridrunner gave you: new kinds of enemy appear as the levels go on.

## Controls
- {LS} / d-pad: move. With Enhanced on, a light push or a tap of the d-pad moves the ship one cell; a hard push
  moves it fast in eight directions
- {A}: fire (also {B}, {X}, {RB}, {RT} unless changed in the menu)
- {START}: the game's start key
- {BACK}: our menu (the game pauses)
- Title: {A} starts
- Keyboard: the keys go to the machine itself and the game is played with the joystick, so a pad is needed; Esc
  opens our menu, F11 is full screen

Commodore 16 / Plus/4:
- Entering a name for the high score table: one push of the stick is one move of the cursor or one letter

## Versions
- **VIC-20 (1983), enhanced** - the original program on our VIC-20: smooth motion, the grid stick, run-ahead, an even
  pace, and the original's slowdown while the zappers' beams are drawn removed.
- **Commodore 64 (1983), enhanced** - the original program on our Commodore 64, with the same additions. Its game
  speed is set to 90 % by default (the menu restores 100 %).
- **Commodore 16 / Plus/4 (1986), enhanced** - Aaron Liddiment's conversion on our Plus/4, with the same additions
  and its scrolling grid drawn four times finer.
- **Original** - any of the three with Enhanced mode switched off in its menu. Emulated copies (VICE) are kept as
  the reference and are not offered on the tile.

## In this collection
- The three versions came with the Gridrunner Collection, folded into this one on 2026-12-14.
- Commodore 64: the original program kept with mwenge's disassembly (a TOSEC copy hangs). VIC-20: the same, byte for
  byte, as mwenge's original and as the coverdisc's file.
- Commodore 16: our file carries a cracker's header of 1988 ("CST"); no clean copy was found. It needs the 64K of a
  Plus/4 and runs as a PAL machine only: on NTSC, fire never leaves its title.
- The Commodore 64 speed: at the original's speed the owner found the enemies "hard to keep up with"; measurement
  showed ours matched the original, so the slower default is a choice, in line with the collection's "slower over
  faster".
- Video: the Commodore 64 runs as a PAL machine by default and the VIC-20 as NTSC (in each case the slower).

## To check
- The VIC-20 year: the catalogue has 1983 citing Wikipedia; Wikipedia's Jeff Minter list, as read for this draft,
  gives the VIC-20 Matrix as 1982 (and Atari 8-bit and C64 as 1983). The Centre for Computing History's VIC-20
  tape is dated 1983.
- Which machine came first: Wikipedia's Gridrunner article is reported as saying the C64; other records list the
  VIC-20. Not settled.
- The US release: publisher (the repo's notes say HES) and whether the VIC-20, the C64 or both carried the Mutant
  Camels name.
- How the game plays in detail - the camels, the deflexor, any other new enemy, the number of levels - is taken from
  routine names in the disassembly ("camels + laser zaps", "deflexor"). The manual or a play-through should replace
  the sketch above.
- The notes record the owner's remark that Jeff Minter called the C16 Matrix the best version in an old newsletter:
  which issue of the Llamasoft newsletter, and his words.
- An Atari 8-bit Matrix exists (HES, a translation by G. Lenard, on the coverdisc); as another hand's conversion it
  is not in the collection.
- The disassembly lists "cheat keys" in the main loop: what they are, and whether they should be mentioned.
- {START} sends F1: what it does on each title was not tried.

## Sources
- src/catalogue.cpp (VIC-20 and C64 1983: Wikipedia; C16 1986: Aaron Liddiment's conversion; "GRIDRUNNER 2")
- src/games8.cpp (the three versions; NativeSpeed: Matrix C64 at 90 %; NativeFreeRoutine; TapScreen; the C16 notes)
- src/retro8_main.cpp (ReadPad, the grid stick, InstallControls, InstallMenu)
- docs/gridrunner/GRIDRUNNER.md, docs/gridrunner/NOTES.md ("8-bit findings", "Native Matrix C16", "Game speed")
- reference/matrix (mwenge's disassembly)
- NOTES.md ("The Gridrunner Collection folded in", "The Retro Gamer 12 coverdisc")
- https://en.wikipedia.org/wiki/Gridrunner (Matrix: new enemy types, a scrolling background, its US title)
- https://en.wikipedia.org/wiki/Jeff_Minter (the games list)
- https://www.computinghistory.org.uk/det/68730/Matrix-Gridrunner-2/ (the VIC-20 tape: Llamasoft, 1983)
