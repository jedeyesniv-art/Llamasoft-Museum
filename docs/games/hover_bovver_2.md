# Hover Bovver 2: Grand Theft Flymo

- id: hover_bovver_2
- year: 2002
- machines: PC (Windows); first on Pocket PC
- by: Jeff Minter (Llamasoft)

## Summary
Mow the lawn on a borrowed mower, with a dog for company and the neighbour after you

## Plaque
Nearly twenty years after Hover Bovver, Jeff Minter returned to its stolen lawnmower with a sequel for Pocket PC
handhelds and Windows. The neighbour is still angry, the dog still helps, and there are now four mowers to make
off with. The artwork is deliberately rough, and the theme tune is Minter himself, singing.

## About
Hover Bovver 2 is, in Llamasoft's words, a spiritual successor to the Commodore 64 game Hover Bovver. The player
mows a lawn with a mower borrowed from a neighbour who wants it back, and a level ends when every tile of grass is
cut. A dog helps. Points come from the mowing and from making trouble: hassling moles, the gardener, the police
and the local vet, playing fetch with the dog, and collecting sheepies. There are four neighbours' mowers to take
for a ride, and fifty levels.

The game was written for PDAs - Pocket PC handhelds - and uses the same thin layer as Llamasoft's Deflex of the
same time, which the programs call the "Llamasoft Virtual Machine". The Windows version draws the handheld's
240 x 320 screen; its menus were made for a stylus and are worked by pointing and tapping, while the mower is
steered with the direction keys.

Llamasoft's page for the game describes the artwork as deliberately rough and the theme music as a recording of
the author singing badly. Llamasoft now gives the Windows version away. The original Hover Bovver, for the
Commodore 64 and the Atari 8-bit, is in this collection too.

## How to play
- Choose a player and a level on the game's menus, pointing and pressing.
- Steer the mower over all the grass. The level ends only when the last tile is cut - if it will not end, a tile
  has been missed.
- Keep away from the neighbour. The dog is there to help: call on it.
- Extra points: bother the moles, the gardener, the police and the vet; play fetch; pick up sheepies.
- After the fiftieth level the game congratulates you - in Welsh.

## Controls
- {LS} / d-pad: steer the mower
- {A}: the dog (and press, on the menus)
- {LS} or {RS}: move the pointer on the menus
- {START}: quit the game in progress
- {BACK}: our menu (fullscreen, picture scale, pointer speed, return to the launcher)
- Keyboard and mouse: arrow keys steer the mower, Space the dog, End quits the game in progress; the mouse points
  and clicks on the menus; F11 or Alt+Enter fullscreen / window

## Versions
- **PC (2002)** - Llamasoft's Windows program, unchanged, shown fullscreen with pad controls.

## In this collection
- The program is Llamasoft's own HoverBovver.exe, unpacked from its zip on first start. The one part replaced is
  the display library it used (OpenPTC's ptc.dll): ours (pcvm) shows the picture fullscreen at its own shape, never
  stretched, reads the pad, and paces the game at the 33.3 frames a second it was written for.
- High scores are kept in this collection's save folder.
- The pointer is hidden in a level; on the menus the pad moves a crosshair.
- The game's "Set up controls" screen is the Pocket PC's and has no effect on the PC.
- The game is included: Llamasoft distributes it freely.

## To check
- The year. The catalogue has 2002 (Wikipedia: PC, 2002; the program was built on 22 April 2002). The launcher's
  code comments and the brief for this text say 2000; Llamasoft's page says "around the turn of the century".
- A Wikipedia mirror, seen as a search result, says a PC version was published by Idigicon under its Kool Dog
  label. Not confirmed; the copy here is Llamasoft's own download.
- What the dog does when called, and how the neighbour catches you: Llamasoft's page says only that the dog helps.
  The game's readme (in the zip) should be read for the second draft.
- "Nearly twenty years after": Hover Bovver is dated 1983 (C64) in the catalogue, this game 2002.
- That the closing message ("llongyfarchiadau!") is Welsh for congratulations is the writer's knowledge, not from
  a source read.

## Sources
- src/catalogue.cpp (2002 and its source; note "GRAND THEFT FLYMO"; series HOVER BOVVER), src/launcher.cpp (tile;
  the zip; IsPcvm)
- NOTES.md, "Deflex and Hover Bovver 2 (PC, 2000) - pcvm, our ptc.dll" (the Llamasoft Virtual Machine, controls
  as its readme, the tap-only menus, the level's end: 30 x 36 tiles, 50 levels, the closing message; pad defaults;
  the "Set up controls" screen); "The catalogue" (the dates)
- src/pcvm/pcvm.cpp (per-game pad defaults, keys)
- https://llamasoft-ox.itch.io/hover-bovver-2-grand-theft-flymo (Llamasoft's page: the description, written for
  PDAs, the artwork and the theme music, name your own price)
- https://en.wikipedia.org/wiki/Jeff_Minter ("Hover Bovver 2: Grand Theft Flymo (PC, 2002)"; a Pocket PC game)
