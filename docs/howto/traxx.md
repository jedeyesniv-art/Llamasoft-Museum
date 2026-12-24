# Traxx (VIC-20, 1982) - how to play

Checked against the game's code (disasm\traxx_vic20.asm, j2620 onward) and scripted runs. The launcher's info panel
shows the short version (catalogue::HowTo).

## The idea: it's all about drawing boxes

The screen is a 6 x 6 grid of squares on yellow rails. **Close every square to clear the level** (36 of them).

- Your runner paints the rail **red** behind it. Each level starts with one red stretch under you.
- **Close a box:** start from a corner on red rail, run round three sides of a square and come back onto red rail at a
  corner. The box closes - its outline stays red for good, 30 points - and a fresh line starts where you are.
- **The red line only reaches 12 cells** - three sides of a square. Go further without closing a box, or run back over
  your own line somewhere else, and the line **switches off**: it's wiped back to yellow (with a noise). So draw one box
  at a time, next to red you already have - every box you close gives you more red to start the next one from.

## Moving

- The runner moves **only while you hold the stick**, a cell at a time, along the rails: left / right on a horizontal
  rail, up / down on a vertical one; you change rail at a crossing.
- In the original, a push it can't take where it stands stops it dead - a turn had to be pushed exactly on the crossing.
  **Enhanced (native):** push the turn early - it keeps going the way it was moving and turns at the next crossing.
  Letting go still stops it.

## The pursuers

The blue pursuers run the rails after you, and touching one costs a life. Dodge them - until **all four corner squares are
closed**: then, once a level, you can eat them for a while, each worth more than the last (its inlay; the code: j2A83 the
four corners, $18 the time left, j2B38 a pursuer eaten).

## Options screen

| Pad | Key | Does |
|---|---|---|
| X | F1 | number of pursuers |
| Y | F3 | speed |
| B | F5 | number of players |
| A | fire | start |
