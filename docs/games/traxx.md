# Traxx

- id: traxx
- year: 1983
- machines: VIC-20
- by: Jeff Minter (Llamasoft)

## Summary
Run the rails and close all 36 boxes of the grid in red while the pursuers hunt you down

## Plaque
Traxx is a maze-painting game for the VIC-20 from 1983. A runner travels the rails of a six-by-six grid, leaving a
red line behind; bring the line round a square and the box is closed. The pursuers cannot be killed, only avoided.
It is one of the less familiar Llamasoft games, and one of the more thoughtful.

## About
The screen is a grid of 36 squares on yellow rails. The player's runner moves along the rails and paints them red
behind it. To close a box, the runner must start from a corner on rail that is already red, run round three sides of
a square, and come back onto red rail at a corner. The box's outline then stays red for good and scores 30 points.
Close all 36 and the level is cleared.

The catch is the length of the line. It reaches only twelve cells - three sides of one square. Go further without
closing a box, or run back over the line somewhere else, and it switches off and is wiped back to yellow. So the
game is played one box at a time, each new box built against red that is already there, while the blue pursuers run
the rails after the runner. Touching one costs a life.

Traxx needs a VIC-20 with an 8K expansion and a British (PAL) machine: its screen is 25 columns by 30 rows, larger
than the VIC-20's usual picture. Its options screen sets the number of pursuers, the speed and one or two players;
the Centre for Computing History's record of the tape counts 81 skill levels. Wikipedia also lists a ZX Spectrum
version. Traxx is not among the games of "Llamasoft: The Jeff Minter Story".

## How to play
- It is all about drawing boxes. Each level starts with one red stretch under you: build from it.
- Start at a corner on red rail, run round three sides of a square, and step back onto red at a corner. The box
  closes.
- The red line only reaches 12 cells. Go further, or cross your own line, and it is wiped. Draw one box at a time,
  next to red you already have.
- The runner moves only while you hold the stick, and only along the rails.
- The pursuers cannot be killed. Dodge them.

## Controls
- {LS} / d-pad: run along the rails. With Enhanced on, a turn pushed early is taken at the next crossing
- {BACK}: our menu (the game pauses)
- Options screen: {X} number of pursuers, {Y} speed, {B} number of players, {A} starts
- Keyboard: the keys go to the machine itself and the runner is moved with the joystick, so a pad is needed; on the
  options screen F1, F3 and F5 step the three options; Esc opens our menu, F11 is full screen

## Versions
- **VIC-20 (1983), enhanced** - the game's own code on our VIC-20. The runner and pursuers glide, the pace is even,
  and turns can be pushed early: in the original a push the runner cannot take where it stands stops it dead, so a
  turn has to be pushed exactly on the crossing.
- **VIC-20 (1983), original** - the same version with Enhanced mode switched off in its menu. An emulated copy
  (VICE) is kept as the reference and is not offered on the tile.

## In this collection
- The file is the owner's download of 2026-12-13, a clean copy; the copy in Llamasoft's own emulator set of 1996
  (on the coverdisc of Retro Gamer issue 12, where it is misnamed "Rraxx") is the same, byte for byte.
- It always runs as a PAL VIC-20: on an NTSC machine its tall screen runs off the picture. The menu offers no video
  choice for it.
- The options screen's three rows are relabelled X, Y and B in place of F1, F3 and F5.
- The launcher's info panel and docs/howto/traxx.md carry the same rules, worked out from the game's code.

## To check
- The arcade game Traxx follows: it is commonly described as an Amidar or Painter type; a library article found in
  a search calls it "a Painter clone". No source was read at first hand, so the text above names none.
- The ZX Spectrum Traxx (Wikipedia's list): who wrote it and who published it.
- "81 skill levels" is the Centre for Computing History's record of the tape; in the game it is nine settings of
  pursuers by nine of speed.
- What {START} does: it sends F1, which on the options screen is the number of pursuers.
- "One of the less familiar ... one of the more thoughtful" in the plaque is the writer's judgement, for the owner to
  keep or cut.
- A corner bonus exists in the code ("corner bonus checks" in the notes); its rule was not worked out.

## Sources
- src/catalogue.cpp (1983: Wikipedia; HowTo "traxx")
- docs/howto/traxx.md (the rules, checked against the game's code and scripted runs)
- src/games8.cpp (the file; PAL only; the pass clock)
- src/retro8_main.cpp (TraxxOptionsShown / TraxxOptionsText, TraxxEarlyTurn, CurrentScreenPad "traxx")
- disasm/traxx_vic20.asm (our disassembly)
- NOTES.md ("The owner's downloads of 2026-12-13", "Native versions of the 2026-12-13 games", "The Retro Gamer 12
  coverdisc", "The catalogue": not in The Jeff Minter Story)
- https://en.wikipedia.org/wiki/Jeff_Minter (Traxx, VIC-20 / ZX Spectrum, 1983)
- https://www.computinghistory.org.uk/det/2541/Traxx/ (the tape: Llamasoft, 1983, 81 skill levels, 1 or 2 players)
