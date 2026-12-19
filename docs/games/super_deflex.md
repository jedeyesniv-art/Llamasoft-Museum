# Superdeflex

- id: super_deflex
- year: 1982
- machines: ZX Spectrum
- by: Jeff Minter (Llamasoft)

## Summary
Deflex grown up on the Spectrum: guide Sid the Silly Space Invader through nine levels with bats

## Plaque
Superdeflex is Jeff Minter's own ZX Spectrum game of 1982, built on his earlier Deflex. Sid the Silly Space Invader
drifts across the screen; the player places slanted bats to bounce him onto prizes, past lasers, land mines and Grud
the droid. Use too many bats and a friendly llama arrives to tidy up.

## About
Superdeflex takes the idea of Deflex - a moving object that can only be turned by dropping slanted bats in front of
it - and makes a full game of it. The object is now a character: Sid the Silly Space Invader, who, the instructions
explain, is "fed up of being shot at by laser bases" and has run off to join a new game. The player guides him onto
prizes through nine levels, ten targets to a level, against the clock.

Each bat turns Sid through a right angle, and a bat that has been hit flips to the opposite slant. The higher levels
add hazards: extra barriers that Sid bounces off, lasers that can be heard taking aim before they fire, land mines,
and Grud the droid, who moves towards the target every time Sid is deflected. If the player places ten bats in a row
without hitting a target, a llama walks on, clears the screen and sends the game down to an easier level.

The game is written in Sinclair BASIC for the 48K Spectrum and carries the title "LLAMASOFT PRESENTS... SUPERDEFLEX
(C) JEFF MINTER 1982". It is one of the few Spectrum games Minter wrote himself; most Llamasoft titles on that
machine were conversions by others. It keeps a table of the ten best scores with names.

## How to play
- Sid moves by himself. Place a bat in front of him to turn him: one bat turns him one way, the other the other way.
- Steer him onto the prize. Ten prizes clear a level; there are nine levels.
- A bat that Sid hits flips over, so it will turn him the other way next time.
- Do not flounder: ten bats in a row without a hit brings the llama, and a drop to an easier level.
- From the higher levels on: stay out of a laser's line when you hear it aim, keep off the land mines, and reach the
  target before Grud does. Grud moves only when you deflect Sid.
- You may start on any level from 1 to 9.

## Controls
- {LB} / {A} / {X} / {LS} or d-pad left: the "\" bat
- {RB} / {B} / {LS} or d-pad right: the "/" bat
- {START}: start (the game's Enter key)
- {BACK}: our menu (the game pauses)
- Title: {A} starts, {X} shows the instructions; {A} turns each page
- Which level: {LS} / d-pad up and down pick 1 to 9, {A} enters it
- Your name for the table: type it on the keyboard; {A} enters it
- Keyboard: the Spectrum's own keys - N places "/", M places "\", Enter starts, I the instructions, a digit for the
  level; Esc opens our menu, F11 is full screen

## Versions
- **ZX Spectrum (1982), enhanced** - the game's own BASIC program on our 48K Spectrum. Sid glides from cell to cell
  (in the original he blinks off for a moment at every step), the llama glides too, every step takes the same
  time, and the bat each side's buttons place is shown beside the picture.
- **ZX Spectrum (1982), original** - the same version with Enhanced mode switched off in its menu. An emulated copy
  (Fuse) is kept as the reference and is not offered on the tile.

## In this collection
- The file is a snapshot from Llamasoft's own emulator set of 1996, taken from the coverdisc of Retro Gamer issue
  12 (2004).
- The game reads the keyboard only. The pad's bats, the level picker (the chosen number is drawn beside the
  question) and the title's buttons are ours.
- The Spectrum versions run at the machine's own 50 Hz.

## To check
- Publisher, price and reviews: Spectrum Computing's entry (5063: Llamasoft, 48K) is cited in the repo's notes but
  the site refused to be read for this draft.
- Lives: the listing counts lives down when Sid is lost; how many he starts with was not read.
- "One of the few Spectrum games Minter wrote himself": from the repo's notes (World of Spectrum's list of
  Llamasoft's original releases); worth confirming against his own account.
- The launcher's title is SUPERDEFLEX (one word, as the game's own screen); Wikipedia writes "Super Deflex".
- Keyboard: the keys listed are the Spectrum game's own (retro8 passes the PC keyboard to the machine).

## Sources
- src/catalogue.cpp (1982: "its own title: (C) JEFF MINTER 1982"; "SID THE SILLY SPACE INVADER")
- src/games8.cpp (the file; the pass clock at line 300)
- src/retro8_main.cpp (CurrentScreenPad "super_deflex", SdfxPickLevel, SdfxHelpers, StartKey)
- disasm/super_deflex_zx.bas (the game's listing: its instructions, quoted above)
- NOTES.md ("Three tiles merged, three games added", "Superdeflex: the pad and the intro", "Superdeflex native")
- https://en.wikipedia.org/wiki/Jeff_Minter (Super Deflex, ZX Spectrum, 1982)
- https://en.wikipedia.org/wiki/Llamasoft:_The_Jeff_Minter_Story (Superdeflex among its Spectrum games)
