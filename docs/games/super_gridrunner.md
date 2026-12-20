# Super Gridrunner

- id: super_gridrunner
- year: 1989
- machines: Atari ST, Amiga
- by: Jeff Minter (Llamasoft)

## Summary
The 16-bit Gridrunner: a mouse-steered ship, a detachable nosecone and snakes that come down the grid

## Plaque
Super Gridrunner brought Jeff Minter's 1982 grid shooter to the Atari ST and the Amiga. The ship goes anywhere on
the grid, its nosecone can be left behind as a second gun, and power-ups appear in the series for the first time.
It was the last Gridrunner for more than a decade.

## About
Super Gridrunner is the Gridrunner idea rebuilt for 16-bit machines. Snakes of segments enter along the top rail and
work their way down the grid; the player's ship, which on the 8-bit machines kept to the bottom rows, now follows
the mouse anywhere on the grid. The ship's nosecone can be dropped at a spot and left there to fire on its own, and
the direction of its shot can be turned in five steps from straight up to straight down. Wikipedia's Gridrunner
article notes it as the first game of the series with power-ups.

The game has a level select that lets a player start again from near the furthest level reached, a table of forty
high scores, and a built-in manual called GAME SECRETS. One key is "voluntary martyrdom": it costs a life, blows up
whatever is vulnerable, and leaves a ghost ship fighting on.

Sources disagree on its dates (see To check). The Atari ST copy here is the one on the Llamatron disk, where it was
the bonus game beside Llamatron; the Amiga version is the same source code reassembled for that machine, with a
playfield forty lines taller. After it the series rested until Gridrunner++ in 2002.

## How to play
- Shoot the snakes as they come down the grid. They enter along the top rail, where shots cannot reach them: they
  can only be hit once they are down on the grid.
- Hold fire. Move anywhere - the ship is not tied to the bottom of the screen.
- The nosecone is a second gun. Let it go and it stays where you left it; hold its button and it comes back to the
  ship. Turn its shot up, outward, sideways or down to cover the part of the grid you are not in.
- Martyrdom gives up a life to blow up everything vulnerable - a last resort.
- On the level select you can start from any level up to the furthest you have reached.

## Controls
- {LS}: move the ship (the further you push, the faster); d-pad left / right: move slowly
- {RT} or {A}: fire (hold)
- {LT} or {X} (hold): call the nosecone back to the ship
- {RB} / {LB}, or d-pad up / down: turn the nosecone's shot one step up / down
- {RS}: the same - flick it up or down
- {Y}: voluntary martyrdom (costs a life)
- {START}: pause; {B} on the pause screen quits to the title
- {BACK}: our menu (save states, ship speed, picture, return to the launcher)
- Title: {A} play, {X} options, {Y} game secrets, {LB} more information
- Level select: d-pad left / right picks the level, up / down moves between the buttons, {A} presses the one you
  are on
- High score name: the d-pad picks a letter, {A} types it, {B} deletes, {START} is OK
- Keyboard and mouse: the mouse moves the ship, left button fires, right button holds the nosecone; Left Shift /
  Alt turn the nosecone's shot, Control martyrdom, Right Shift pause, Space resume, Q quit to the title; a name can
  be typed; Esc or F1 our menu

Both versions have the same controls.

## Versions
- **Atari ST (1989)** - the original program (GRIDRUNR.PRG, from the Llamatron disk) with the remaster: 50 frames a
  second, smooth motion at the display's rate, run-ahead.
- **Amiga (1989)** - the Amiga program on our own small Amiga 500, matched to the ST version: every control, the
  remaster, save states. Its playfield is taller; its sound is played in mono.

## In this collection
- Both versions are the original 68000 programs, unchanged, run by sgr.exe (from this project's Gridrunner
  Collection) in a built-in Atari ST and a built-in Amiga 500. The game was drawn 25 times a second by design (13 -
  20 on a real ST); here it draws 50, at its own speed.
- The stick steers what was a mouse game, with a light inertia.
- Two deliberate changes, each with a switch in the menu: snakes waiting under the top rail are shown only from 1.5
  seconds before they drop (in the original a few pixels of them show where shots cannot reach), and the level
  select unlocks the level you died on (the original: the one before).
- STOCK ST / STOCK AMIGA in the menu put the machine back as it was. Save states; rumble when a life is lost (not
  on a Bluetooth PlayStation pad).
- The Amiga's sound is mono because the machine pans each voice hard left or right and the game picks voices by
  effect: every explosion came from one speaker.
- The Amiga copy never saved its high scores (its loader was bypassed by the crack); ours keeps them.
- Files: "Llamatron ST.msa", the disk Jeff Minter distributes (this copy of Super Gridrunner is a cracked release:
  its title says "CRACKED BY THE ALIEN"); the Amiga disk is the Oracle crack.

## To check
- The dates. The catalogue has 1989 for both; the ST's is the launcher's earlier, unchecked year. Wikipedia's list
  of Minter's games says Amiga 1989, Atari ST 1991, and its Gridrunner article says "1991 for the Atari ST". The
  catalogue notes a boxed ST release still to be checked.
- Whether Super Gridrunner was the game sent to those who registered Llamatron (Wikipedia: registering "earned a
  second Llamasoft game"), or only shared its disk.
- What the power-ups are and how they are collected (not found in our notes).
- The nosecone is called "the drone" in one place in our notes; the game's own word should be used.

## Sources
- src/catalogue.cpp (years and their sources), src/launcher.cpp (tile, the ST / Amiga editions, files)
- docs/atari/ATARI.md, "Gridrunner (GRIDRUNR.PRG ...)": the game's states, keys, mouse, nosecone, martyrdom, entry
  lane, level select, high scores, frame rate
- docs/gridrunner/NOTES.md, "Super Gridrunner" and "Super Gridrunner Amiga"; docs/gridrunner/GRIDRUNNER.md
- src/atari/remap.cpp (kGridrunner), res/atari/README.txt (pad and mouse controls, the changes and their switches)
- NOTES.md (the fold: sgr.exe, one tile, files)
- https://en.wikipedia.org/wiki/Gridrunner (Super Gridrunner: power-ups, the series' last entry for over a decade)
- https://en.wikipedia.org/wiki/Jeff_Minter (Amiga 1989; Atari ST 1991)
- https://en.wikipedia.org/wiki/Llamatron (what registering Llamatron brought)
