# Traxx

- id: traxx
- year: 1982
- machines: VIC-20
- by: Jeff Minter (Llamasoft)

## Summary
Run the rails and close all 36 boxes of the grid in red while the pursuers hunt you down

## Plaque
Traxx is a maze-painting game for the VIC-20 from 1982. A runner travels the rails of a six-by-six grid, leaving a red
line behind; bring the line round a square and the box is closed. The pursuers can only be avoided - until all four
corner squares are closed. It was the first Llamasoft game with a tune.

## About
The screen is a grid of 36 squares on yellow rails. The player's runner moves along the rails and paints them red
behind it. To close a box, the runner must start from a corner on rail that is already red, run round three sides of
a square, and come back onto red rail at a corner. The box's outline then stays red for good and scores 30 points.
Close all 36 and the level is cleared.

The catch is the length of the line. It reaches only twelve cells - three sides of one square. Go further without
closing a box, or run back over the line somewhere else, and it switches off and is wiped back to yellow. So the game
is played one box at a time, each new box built against red that is already there, while the blue pursuers run the
rails after the runner. Touching one costs a life - except once a level, when all four corner squares are closed and
the runner can eat them for points for a while.

Traxx needs a VIC-20 with an 8K expansion and a British (PAL) machine: its screen is 25 columns by 30 rows, larger
than the VIC-20's usual picture. Its options screen sets the number of pursuers, the speed and one or two players; the
Centre for Computing History's record of the tape counts 81 skill levels. Wikipedia also lists a ZX Spectrum version.
It was inspired by the arcade game Amidar, whose tune it plays, and was shown at the PCW show in September 1982. It is
not among the games of "Llamasoft: The Jeff Minter Story".

## How to play
- It is all about drawing boxes. Each level starts with one red stretch under you: build from it.
- Start at a corner on red rail, run round three sides of a square, and step back onto red at a corner. The box
  closes.
- The red line only reaches 12 cells. Go further, or cross your own line, and it is wiped. Draw one box at a time,
  next to red you already have.
- The runner moves only while you hold the stick, and only along the rails.
- Dodge the pursuers. Close all four corner squares and, once a level, you can eat them for a while: each is worth
  more than the last.

## Controls
- {LS} / d-pad: run along the rails. With Enhanced on, a turn pushed early is taken at the next crossing
- {BACK}: our menu (the game pauses)
- Options screen: {X} number of pursuers, {Y} speed, {B} number of players, {A} starts
- Keyboard: the keys go to the machine itself and the runner is moved with the joystick, so a pad is needed; on the
  options screen F1, F3 and F5 step the three options; Esc opens our menu, F11 is full screen

## Versions
- **VIC-20 (1982), enhanced** - the game's own code on our VIC-20. The runner and pursuers glide, the pace is even,
  and turns can be pushed early: in the original a push the runner cannot take where it stands stops it dead, so a
  turn has to be pushed exactly on the crossing.
- **VIC-20 (1982), original** - the same version with Enhanced mode switched off in its menu. An emulated copy
  (VICE) is kept as the reference and is not offered on the tile.

## In this collection
- The file is a clean copy, the same byte for byte as the one in Llamasoft's own emulator set of 1996 (on the
  coverdisc of Retro Gamer issue 12, where it is misnamed "Rraxx").
- It always runs as a PAL VIC-20: on an NTSC machine its tall screen runs off the picture. The menu offers no video
  choice for it.
- The options screen's three rows are relabelled X, Y and B in place of F1, F3 and F5.
- The rules above were worked out from the game's code.

## To check
- The ZX Spectrum version (Wikipedia's list): who wrote it and who published it.
- "81 skill levels" is the Centre for Computing History's record of the tape; in the game it is nine settings of
  pursuers by nine of speed.
- What {START} does: it sends F1, which on the options screen is the number of pursuers.

## Sources
- src/catalogue.cpp (1982: its inlay, and Jeff Minter's 1997 notes; HowTo "traxx")
- docs/howto/traxx.md (the rules, checked against the game's code and scripted runs)
- src/games8.cpp (the file; PAL only; the pass clock)
- src/retro8_main.cpp (TraxxOptionsShown / TraxxOptionsText, TraxxEarlyTurn, CurrentScreenPad "traxx")
- disasm/traxx_vic20.asm (our disassembly)
- NOTES.md ("The downloads of 2026-12-13", "Native versions of the 2026-12-13 games", "The Retro Gamer 12 coverdisc",
  "The catalogue": not in The Jeff Minter Story)
- https://en.wikipedia.org/wiki/Jeff_Minter (Traxx, VIC-20 / ZX Spectrum, 1983)
- https://www.computinghistory.org.uk/det/2541/Traxx/ (the tape: Llamasoft, 1983, 81 skill levels, 1 or 2 players)
