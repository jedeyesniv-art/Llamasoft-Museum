# Hardcore

- id: hardcore
- year: 1992
- machines: Atari ST
- by: Jeff Minter (Llamasoft)

## Summary
Unfinished and never released: four guns on the edges of the field, and a puck that kills

## Plaque
Hardcore is a game Jeff Minter did not finish. What survives is a five-level evaluation demo from 1992, sent out to
testers with his notes. Four guns ride the edges of the field and fire by themselves, while a puck ricochets about
killing what it touches. It was never released.

## About
Hardcore is an arena shooter turned inside out. The player does not have a ship in the field: four blasters sit on
the four edges of the field, one on each, and move together along their edges as the player points. They fire by
themselves. A button fires the side lasers along all four tracks. A puck bounces
around the field and destroys enemies it hits; its "intelligence" can be switched on and off. Sheep bring
power-ups.

The program calls itself a five-level evaluation demo. It came with a text by Minter for the people trying it,
listing the controls, the power-ups and some keys that only make sense in a test build, such as one that skips to
the next level. Its title screen is signed YAK 1992.

No finished version is known to have followed, and the game was not sold. Wikipedia's list of Minter's games
includes it as "Hardcore (Atari ST, 1992)". It is here as a piece of Llamasoft's history from the years between
Llamatron and the Jaguar.

## How to play
- Point where you want the guns: the four blasters follow, each along its own edge. They fire by themselves.
- The side lasers fire along all four tracks at once.
- The puck is on your side: it ricochets around and kills what it hits.
- Collect the power-ups the sheep bring.
- There are five levels.

## Controls
- {LS}: move the guns (d-pad: slowly)
- {RS}: put the guns at that spot
- {A} or {RT}: side lasers; on the title, start
- {Y}: puck intelligence on / off
- {START}: pause
- {BACK}: our menu (save states, buttons, picture, return to the launcher)
- Keyboard and mouse: the mouse moves the guns, left button fires the side lasers; P pause, O resume, S strobes,
  N next level; F1 our menu

## Versions
- **Atari ST (1992), evaluation demo** - the unfinished program (HARDCORE.PRG) as it was circulated, with the
  remaster: 50 frames a second and smooth motion.

## In this collection
- The original 68000 program, unchanged, in the Atari ST built into llamatron.exe. On a real ST it drew 15 - 20
  frames a second in play; here it draws 50, with the same score and end screen from the same play.
- The game starts with its own strobes switched off (its S key, pressed for you); S brings them back.
- The pad rumbles with the puck.
- Four save-state slots; STOCK ST in the menu puts the machine back as it was.
- The disk comes from the copies Jeff Minter distributes on Llamasoft's site: a D-Bug compilation disk (number
  100), of which only Hardcore's own files are kept, as "Hardcore.st". Minter's notes for testers are on that disk.

## To check
- The year. The catalogue has 1992 (its title screen: "YAK 1992"; Wikipedia). This project's older Atari texts say
  1991 (res/atari/README.txt, the how-to-play page).
- Why it was left unfinished, and who the testers were: no source read. Minter's own notes on the disk should be
  read for the second draft - they also list the power-ups, which are not given here.
- "Sent out to testers" rests on our notes' description of the disk's text ("Yak's Hardcore notes for testers");
  the wording should be checked against that text.
- What switching the puck's intelligence changes in play.
- Whether Minter's notes can be read from this collection's launcher.

## Sources
- src/catalogue.cpp (1992: its title screen, Wikipedia; note "UNFINISHED"), src/launcher.cpp (tile, program, file)
- docs/atari/ATARI.md, "More Llamasoft ST games": Hardcore (the evaluation demo, the blasters on four edges, side
  lasers, puck, sheep, keys from Yak's notes, strobes, frame rates, the D-Bug disk and its document reader)
- src/atari/remap.cpp (kHardcore), src/atari/games.cpp (how-to-play page)
- res/atari/README.txt (controls; rumble; strobes), docs/atari/README.md
- https://en.wikipedia.org/wiki/Jeff_Minter ("Hardcore (Atari ST, 1992)")
