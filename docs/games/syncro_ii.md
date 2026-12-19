# Syncro II

- id: syncro_ii
- year: 1985
- machines: C64
- by: Jeff Minter (Llamasoft)

## Summary
Spin coloured squares under drifting spheres until every sphere stops dead at the same moment

## Plaque
Spheres drift across a grid of coloured squares. Each colour is a conveyor belt the player can spin; a sphere that
crosses a belt running exactly against it stops. Stop them all at once. This is the stand-alone form of the puzzle
that became the fifth game in Batalyx, with music the player plays by moving.

## About
Syncro II - "2D!", as its title line has it - is the two-dimensional successor to Syncro. Spheres bounce about over
a grid of coloured squares. The player moves a pair of flashing brackets to any square, and with fire held spins
it: every square of that colour takes the same spin, and its pattern scrolls that way.

A spinning square pushes any sphere over it, so the squares act as conveyor belts. Give a colour the exact opposite
of a sphere's drift and the sphere halts when it crosses. Halted spheres do not stay halted for ever, and a belt set
for one sphere pushes every other sphere that crosses it, so the puzzle is to find settings that hold them all at
once.

Jeff Minter wrote of it, in the manual of Batalyx: "What I like most about it is the weird music." Three notes sound
all the time and change with the cursor's place and the spins. This program is the game on its own, with its own
title, rounds, levels and a skill setting; inside Batalyx the same game is sub-game 5.

## How to play
- Move the brackets to a square. Hold fire and push to add one step of spin in that direction (or take one off the
  opposite way). Every square of the same colour spins with it.
- Watch a sphere cross a colour you have not touched to read its drift, then give a colour in its path the exact
  opposite.
- A halted sphere turns dark and stays put for a while, then drifts off again.
- Once a colour has halted a sphere, leave that colour alone: changing it sets the sphere moving.
- All spheres halted together ends the round.

## Controls
- {LS} / d-pad: move the brackets, one square a push (held: repeats)
- {A} (also {B}, {X}, {RB}, {RT}) + direction: spin the square
- {START}: start the game from the title
- {Y}: the skill level (1 - 8) on the title
- {BACK}: our menu (the game pauses)
- Keyboard: F1 starts, F7 steps the skill; Esc opens our menu, F11 switches full screen

## Versions
- **C64 (1985), enhanced** - the program on our own Commodore 64. The cursor answers in clicks - one push, one
  square - instead of racing at 16 squares a second, and the stick is read as a steady 8-way one. The picture is the
  original's.
- **C64 (1985), original** - the same version with Enhanced mode switched off in its menu: the game as it was.

## In this collection
- The file is "Syncro Demo 2" (3601 bytes) from Llamasoft's 1996 emulator set, as carried on the cover disc of Retro
  Gamer issue 12 (2004).
- Its prompt line is rewritten to name the pad's buttons: "START/F1:GO  Y/F7:SKILL".
- In the launcher it is tagged DEMO and placed before Batalyx, as that game's preview (the owner's ordering).
- Batalyx's own Syncro II has two additions that this program does not: the strobe on a halted sphere softened to a
  glow, and gliding spheres.

## To check
- Versions: the "original" lines were corrected after the draft - the tile offers only our own machine's
  version, and "original" is its Enhanced mode switched off (the emulated copy is not on the tile). What stays
  on with Enhanced off (pad buttons, bug fixes) should be confirmed per game.
- The rules above are those of Batalyx's Syncro II (its manual and docs/howto/batalyx.md). NOTES.md confirms the
  demo shares the cursor code; that every rule (the dark halted sphere, the time it stays, invisible squares) is
  the same in the demo was not checked.
- How many rounds and levels the demo has, and what the skill level changes.
- Whether this program was released before Batalyx, or made from it. The catalogue's 1985 is Batalyx's year.
- "Glow instead of strobe" and "gliding spheres" are recorded for Batalyx only; say so on the page or drop the line.
- Whether the keyboard alone can play (the joystick is the pad).

## Sources
- src/catalogue.cpp (year and its reasoning), src/games8.cpp (the file, StickEightWay, PadTexts)
- src/retro8_main.cpp (SyncroCursor, CurrentScreenPad: Y = F7; StartKey)
- NOTES.md: "The Retro Gamer 12 coverdisc" (the demo's keys, read from its code), "The mosaic and its icons" (the
  demo's cursor), "Native Batalyx (C64)" (Syncro II's cursor, strobe and spheres)
- reference/batalyx/MANUAL.md (Jeff Minter's Batalyx manual: the rules, the quotation)
- reference/batalyx/demos/syncro2/src/syncro2.asm (the title line and the prompt's text)
- docs/howto/batalyx.md (the rules as checked against the code)
