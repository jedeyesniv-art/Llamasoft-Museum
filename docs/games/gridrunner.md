# Gridrunner

- id: gridrunner
- year: 1982
- machines: VIC-20, Commodore 64, Atari 8-bit
- by: Jeff Minter (Llamasoft)

## Summary
A fast shooter on a grid: droid chains wind down from above while zappers fire across from the edges

## Plaque
Gridrunner made Llamasoft's name. Written for the unexpanded VIC-20 in 1982, reportedly in about a week, it puts a
small ship on a glowing grid against chains of droids and two zappers that sweep the edges. Sold in America by HES,
it topped the US computer game chart in April 1983 and began a series that is still running.

## About
Gridrunner is a fixed-screen shooter. The player's ship moves freely over the lower part of a grid and fires
upwards. Chains of droids enter at the top and wind down the grid in zig-zags, as the segments do in Atari's
Centipede; pods on the grid stand in their way and in the ship's. Two zappers patrol the edges of the grid, one along
the bottom and one down the side, and fire pulses along their lines: where the lines cross is no place to be. A
level ends when every droid squad is destroyed.

Wikipedia records that the game was written for the unexpanded VIC-20 over a single week, that Centipede was its
starting point though "it plays much faster", and that its name came from posters for the film Blade Runner. A study
of its code by mwenge puts the work at under two weeks in the autumn of 1982, when Minter was twenty, and notes that
the whole program is 3,585 bytes long. Human Engineered Software (HES) published it in the United States on
cartridge, and in April 1983 it topped the US computer game sales chart. Wikipedia calls it Minter's first commercial
success in both countries.

Versions followed for the Commodore 64 and the Atari 8-bit computers, and others converted it to the ZX Spectrum,
PET and Dragon 32. Its direct sequel is Matrix (1983). The series continues through Voidrunner, Super Gridrunner,
Gridrunner++, Gridrunner Revolution, Gridrunner for iOS and the Gridrunner of Minotaur Arcade Volume 1, all of which
have tiles in this collection.

## How to play
- Move anywhere in the lower part of the grid and keep firing upwards.
- Shoot the droid chains as they wind down. Clear every squad to finish the level.
- Watch the two zappers on the edges. Each fires along its own line; leave the row or column before the pulse comes.
- Pods block your shots and your way. Shoot them out before they crowd you.

## Controls
- {LS} / d-pad: move. With Enhanced on, a light push or a tap of the d-pad moves the ship one cell; a hard push
  moves it fast in eight directions
- {A}: fire (also {B}, {X}, {RB}, {RT} unless changed in the menu)
- {START}: the game's start key
- {BACK}: our menu (the game pauses)
- Title: {A} starts
- Keyboard: the keys go to the machine itself and the game is played with the joystick, so a pad is needed; Esc
  opens our menu, F11 is full screen

## Versions
- **VIC-20 (1982), enhanced** - the HES cartridge on our VIC-20. Smooth motion, the grid stick, run-ahead to cut
  input lag, an even pace, and the original's slowdown removed: on a real VIC-20 the game drops to about half speed
  and lurches while the zappers' beams are drawn.
- **Commodore 64 (1983), enhanced** - the original program on our Commodore 64, with the same additions.
- **Atari 8-bit (1983), enhanced** - the original disk on our Atari 800XL, with the same additions; the status
  line's flickering colour can be held steady.
- **Original** - any of the three with Enhanced mode switched off in its menu: the picture, pace, slowdown and a
  plain eight-way joystick as they were. Emulated copies (VICE, Atari800) are kept as the reference and are not
  offered on the tile.

## In this collection
- The three versions came with the Gridrunner Collection, folded into this one on 2026-12-14; its notes
  (docs/gridrunner) explain the machinery.
- The VIC-20 version is the HES cartridge (title: "BY JEFF MINTER! (C) 1982 H.E.S."), the owner's choice over
  Minter's tape original because it starts at once. It is the tape program rebuilt for a cartridge, 94 % identical,
  with its own title and a dozen small patches. The cartridge is an American (NTSC) release; one screen position is
  corrected when it is run as a PAL machine.
- The Commodore 64 version runs as a PAL machine and the VIC-20 as NTSC: in each case the slower of the two.
- A fix in our Commodore 64: the original could freeze in its own pause when the joystick, which shares lines with
  the keyboard on that machine, was read mid-change as the P key. Our machine no longer lets that happen.

## To check
- The Atari 8-bit year: the catalogue has 1983 citing Wikipedia; Wikipedia's Jeff Minter list, as read for this
  draft, gives the Atari version as 1982. Who wrote the Atari version was not found.
- "A week" (Wikipedia) against "under two weeks" (mwenge's study): the plaque says "reportedly in about a week".
- The number of levels: Wikipedia says twenty waves; mwenge's study says the title's level select runs from 1 to 32
  and that the VIC-20 level tables have 20 entries.
- The level select on the title: no pad button for it was found in the code read; how it is reached with a pad
  needs checking.
- The description of pods and zappers above is from Wikipedia and the disassembly's routine names, kept general.
  A play-through or the inlay should confirm how pods form and what they do.
- {START}: the code gives F1 (Commodore) and the START key (Atari); what each does on these titles was not tried.
- Jeff Minter's own "History of Llamasoft" would be the better source for the week and the HES deal; it could not
  be reached for this draft.

## Sources
- src/catalogue.cpp (VIC-20 1982, C64 1983, Atari 8-bit 1983: Wikipedia; the cartridge's "(C) 1982 H.E.S.")
- src/games8.cpp (the three versions; the HES cartridge; CartFixes; NativeFreeRoutine: the laser's slowdown)
- src/retro8_main.cpp (ReadPad, the grid stick, InstallControls, InstallMenu: the Enhanced section)
- docs/gridrunner/GRIDRUNNER.md, docs/gridrunner/NOTES.md ("8-bit findings", "Enhanced mode", "Gridrunner C64
  'crash' = a phantom pause")
- NOTES.md ("The Gridrunner Collection folded in")
- https://en.wikipedia.org/wiki/Gridrunner (the week, Centipede, Blade Runner, the US chart, the ports and sequels)
- https://en.wikipedia.org/wiki/Jeff_Minter (the games list; "his first commercial success")
- https://github.com/mwenge/llamaSource/blob/main/GridrunnerTheLittleBlackBook.md (autumn 1982, under two weeks,
  3,585 bytes, the level tables)
