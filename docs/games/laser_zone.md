# Laser Zone

- id: laser_zone
- year: 1983
- machines: VIC-20, Commodore 64
- by: Jeff Minter (Llamasoft)

## Summary
Two guns on two edges of the screen, one joystick for both, and aliens coming at each

## Plaque
Laser Zone gives the player two guns at once: one runs along the bottom of the screen and fires up, the other runs
down the side and fires across. A single joystick moves both, so the player must think along two axes at the same
moment. Llamasoft released it for the VIC-20 and the Commodore 64 in 1983.

## About
The playfield is a square with a gun on two of its edges. Left and right move the bottom gun; up and down move the
side gun; fire shoots both. Aliens cross the field towards each gun's lane, and one that reaches a lane turns and
runs along it. There is also a diagonal shot: hold fire and push up and right, and the bottom gun stays put and
fires diagonally; fire with down and left does the same for the side gun. C64-Wiki warns that the diagonal shot
can destroy the player's own other gun.

The VIC-20 game needs an 8K expansion. The Commodore 64 version adds a title screen of options: solo or
competition, individual or co-operative play - in which each player has one gun - a starting level from 1 to 9, and
one or two joysticks. C64-Wiki's account of the manual describes waves of differently shaped ships, a satellite
that fires on both guns, and a limited stock of "electro bolts" that clear the screen.

Laser Zone came out in the same year as Attack of the Mutant Camels and Matrix. It was the first game given a
native version in this collection, and both its machines are in "Llamasoft: The Jeff Minter Story".

## How to play
- Think of the stick as two controls: left / right is the bottom gun, up / down is the side gun.
- Fire shoots both guns. Line each one up with what is coming at it.
- Stop the aliens before they reach a gun's lane: once there they run along it.
- The diagonal shot: hold fire, then push up-right (bottom gun) or down-left (side gun). Mind your other gun.
- VIC-20: the guns take turns to fire, and a gun fires only when it sits squarely in a cell.

## Controls
- {LS} / d-pad left, right: the bottom gun; up, down: the side gun
- {A}: fire both guns (also {B}, {X}, {RB}, {RT} unless changed in the menu)
- {A} held + {LS} up-right, or down-left: the diagonal shot
- {START}: the game's start key
- {BACK}: our menu (the game pauses)
- Keyboard: the keys go to the machine itself and the game is played with the joystick, so a pad is needed; Esc
  opens our menu, F11 is full screen

Commodore 64:
- Title: {LS} / d-pad up and down move an arrow through the options; {A} changes the option it points at, or
  starts the game on "PRESS FIRE TO BEGIN"
- Co-operative play, two pads: the second pad's stick and fire buttons are the second player's
- Co-operative play, one pad: {RS} moves the side gun and {RB} / {RT} fire it; {LS} and {A} keep the bottom gun
- Keyboard, on the title: F1, F3, F5 and F7 step the four options

## Versions
- **VIC-20 (1983), enhanced** - the game's own code on our VIC-20. Guns, shots and aliens glide in place of half-cell
  jumps; the pace is even; a gun let go half-way is carried on to a whole cell, so it can always fire; the diagonal
  shot is taken from a clear diagonal push.
- **Commodore 64 (1983), enhanced** - the game's own code on our Commodore 64. The guns move evenly (the original's
  move two or three pixels a frame by turns), the aliens glide, and the diagonal shot is helped in the same way.
- **Original** - either version with Enhanced mode switched off in its menu. Emulated copies (VICE) are kept as the
  reference and are not offered on the tile.

## In this collection
- Both files are the owner's images; the VIC-20 one is the same byte for byte as the copy in Llamasoft's own
  emulator set of 1996, and the Commodore 64 one is the same game in other packing.
- The Commodore 64 game reads player one on joystick port 1. Before our second-stick support nothing reached port
  2, so co-operative play had a dead gun; the arrow on its title is ours too, drawn in the game's own character set.
- Video: the VIC-20 runs as an NTSC machine by default and the Commodore 64 as PAL (in each case the slower).
- No disassembly existed for either version; ours are in disasm/ (not in git).

## To check
- The electro bolt: C64-Wiki gives it to the Commodore key. No pad button for it was found in the code read, and
  the notes do not mention it. If the game has it, it wants a button.
- The story and the enemies' names (C64-Wiki, from the manual) were not checked against a manual scan.
- What an alien running along a gun's lane does when it gets to the gun, and what the diagonal shot is best used
  for: the disassembly shows the movement only. A play-through or the manual should settle it.
- No contemporary review of the Commodore versions was found for this draft.
- The second pad for co-operative play is noted as "not tested here".
- VIC-20 pause is the CTRL key in the original; on the pad it is left to our menu.
- {START} sends F1: on the Commodore 64 title that steps the first option rather than starting. To confirm, and
  perhaps to change.
- Jeff Minter's high score printed in the manual (101,000, per C64-Wiki) - a nice detail if a scan confirms it.

## Sources
- src/catalogue.cpp (VIC-20 and C64 1983: Wikipedia)
- src/games8.cpp (both versions; kC64Port1; the pass clocks)
- src/retro8_main.cpp (LzTitleShown / LzTitleArrow / LzTitleStep, LaserZoneSecondStick, LaserZoneAssist,
  InstallControls)
- disasm/laserzone_vic20.asm, disasm/laserzone_c64.asm (our disassemblies)
- NOTES.md ("Native Laser Zone VIC-20", "Native Laser Zone C64", "Laser Zone C64: the title's options on the pad",
  "Laser Zone: the pad's help, the C64 guns' glide", "The Retro Gamer 12 coverdisc")
- https://www.c64-wiki.com/wiki/Laser_Zone (the options, the diagonal shot, the electro bolts, the manual's story)
- https://en.wikipedia.org/wiki/Jeff_Minter (Laser Zone, VIC-20 / C64, 1983; C16, 1986)
- https://en.wikipedia.org/wiki/Llamasoft:_The_Jeff_Minter_Story (both versions in it)
