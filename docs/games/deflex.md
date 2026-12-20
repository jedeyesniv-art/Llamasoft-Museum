# Deflex

- id: deflex
- year: 2002
- machines: PC (Windows); first on Pocket PC
- by: Jeff Minter (Llamasoft)

## Summary
Steer a bouncing ball into its targets by dropping / and \ deflectors in its path

## Plaque
Deflex is one of Jeff Minter's oldest ideas: a ball crosses the screen and the player drops slanted bats in its
way to turn it towards a target. He wrote it for the Commodore PET and the VIC-20, and again around 2002 for
Pocket PC handhelds, with levels, walls and a clock. This is that version's Windows release.

## About
In Deflex the player never touches the ball. It travels in straight lines, and the player places deflectors - a
"/" or a "\" - which turn it through a right angle. Each time the ball strikes a deflector, the deflector flips to
the other slant, so the ball cannot be trapped in a small loop. The aim is to send the ball into the targets.

This version adds a time limit and a run of levels with walls, moving targets, and targets that must be hit in a
given order; hitting one out of turn costs a life. It was written for Pocket PC handhelds, where the stylus placed
the deflectors, on a thin layer of Llamasoft's own that the programs call the "Llamasoft Virtual Machine". The same
layer runs the Windows version, which draws the handheld's 240 x 320 screen in a window, and it carried Hover
Bovver 2 as well.

The idea goes back to the start of Minter's programming: Llamasoft's own page for the game traces it to a
Commodore PET game of 1978, "Target Pong", and this collection has his VIC-20 version of 1981 (Deflex V) and his
Spectrum Superdeflex of 1982. He made it once more for iOS in 2011, also here. Llamasoft now gives the Windows
version away.

## How to play
- Choose a player, a difficulty and a level on the game's menus, pointing and pressing.
- The ball starts moving. Drop a "/" or a "\" ahead of it to turn it towards a target.
- A deflector flips each time it is hit - plan for the ball coming back.
- Where targets are numbered, hit them in order: the wrong one costs a life.
- Beat the clock.

## Controls
- {LS} or {RS}: move the pointer (menus, and where a deflector goes); d-pad: nudge it slowly
- {A}, {LB} or {LT}: the "/" deflector (and press, on the menus)
- {X}, {RB} or {RT}: the "\" deflector
- {START}: quit the game in progress
- {BACK}: our menu (fullscreen, picture scale, pointer speed, return to the launcher)
- Keyboard and mouse: the mouse points, left button "/", right button "\"; End quits the game in progress; F11 or
  Alt+Enter fullscreen / window

In a level the black bars either side of the picture show which buttons give which deflector.

## Versions
- **PC (2002)** - Llamasoft's Windows program, unchanged, shown fullscreen with pad controls.

## In this collection
- The program is Llamasoft's own deflex.exe, unpacked from its zip (deflex-windows.zip) on first start. The one
  part replaced is the display library it used (OpenPTC's ptc.dll): ours (pcvm) shows the picture fullscreen at its
  own shape, never stretched, reads the pad, and paces the game at the 33.3 frames a second it was written for.
- High scores are kept in this collection's save folder.
- The mouse pointer is hidden in play and while the pad is pointing.
- The game is included: Llamasoft distributes it freely.

## To check
- The year. The catalogue has 2002 (Wikipedia; the program was built on 21 April 2002; Pocket PC and PC the same
  year). The launcher's code comments and the brief for this text say 2000. Llamasoft's page says only that its
  companion was written "around the turn of the century".
- Which slant each button gives ("/" on {A} / {LB} / {LT}, "\" on {X} / {RB} / {RT}) follows the owner's
  correction recorded in NOTES.md for the on-screen guides - confirm on a pad.
- The origin: Llamasoft's itch.io page says the game is based on a 1978 Commodore PET game, "Target Pong";
  Wikipedia says Minter wrote Deflex for the PET in 1979. Whether "Target Pong" was his own is not clear from
  either.
- Whether the Pocket PC version itself survives and belongs here.
- How many levels there are.

## Sources
- src/catalogue.cpp (2002 and its source; series DEFLEX), src/launcher.cpp (tile; the zip; IsPcvm)
- NOTES.md, "Deflex and Hover Bovver 2 (PC, 2000) - pcvm, our ptc.dll" (the Llamasoft Virtual Machine, the
  240 x 320 picture, frame pacing, pad defaults, the guides, high scores, the launcher's set-up); "The catalogue"
  (the dates)
- src/pcvm/pcvm.cpp (per-game pad defaults, keys)
- https://llamasoft-ox.itch.io/deflex (Llamasoft's page: the rules, the flipping deflectors, levels, "Target
  Pong", name your own price)
- https://en.wikipedia.org/wiki/Jeff_Minter (Deflex on the PET, 1979; the Pocket PC games and their Windows
  conversions; the iOS remake)
