# Llamatron: 2112

- id: llamatron
- year: 1991
- machines: Atari ST
- by: Jeff Minter (Llamasoft)

## Summary
A llama against a hundred waves: Minter's shareware answer to Robotron, and his best-known ST game

## Plaque
Llamatron: 2112 is Jeff Minter's 1991 arena shooter, inspired by Robotron: 2084. A llama clears a hundred waves of
invaders while herding sheep, goats and camels to safety. Minter gave the whole game away as shareware and asked
five pounds of those who liked it; by March 1992, eight hundred had paid.

## About
Llamatron is played on a single screen. The llama runs in eight directions and fires a stream of shots; each wave
fills the arena with Grunts and stranger things, and ends when they are gone. Among them wander the Beasties -
llamas, sheep, goats and camels - which are collected for points; on Herd Waves collecting them all is the task.
Brains turn Beasties into Zombeasts that attack. Power-ups include smart bombs, extra lives, invincibility, hearts
that draw the Beasties in, and warps that skip five levels. There are a hundred levels.

It can be played with one joystick, firing the way the llama moves, with the fire button locking the angle; or
"Robotron style" with two, one to move and one to shoot. A computer-controlled droid can fight beside the player,
or a second player can join, sharing score and lives.

Minter released it in 1991 for the Atari ST and Amiga as shareware, with a PC version in 1992. Nothing was held
back: the full game was free to copy, with a request for 5 pounds, which at first brought a second game, a poster
and a newsletter. By March 1992 he had 800 registrations. It was well received - Amiga Format gave it 89% - and
GamesMaster placed it 93rd in its 1996 list of the hundred best games. Minter returned to it in 2011 with Minotron:
2112 for iOS, which is also in this collection.

## How to play
- Rescue the beasties. Kill everything else.
- Touching an enemy or its shot costs a life. A wave ends when the enemies that can be killed are dead.
- Walk over Beasties to collect them before the brains reach them.
- Pick up what the enemies drop: smart bombs, lives, invincibility, hearts, warps.
- On the title, choose 1 PLAYER, PLAYER + DROID or TEAM, and how you want to aim: {A} starts a twin-stick game, {X}
  a one-stick game.

## Controls
- {LS} / d-pad: move
- {RS}: shoot (twin-stick game)
- {A}: fire / lock the fire angle (one-stick game)
- {START}: pause
- {BACK}: our menu (save states, buttons, kill flash, picture, return to the launcher)
- Title: {A} starts a twin-stick game, {X} a one-stick game; left / right choose 1 PLAYER, PLAYER + DROID or TEAM;
  up / down 1 or 2; {RB} analog aim on / off
- Pause screen: {START} resumes, {Y} the Ozric tentacle on / off (play with it on {LS} and {A}), {B} quits to the
  title
- A second pad plays player 2 in TEAM
- Keyboard: W A S D move, with Space as that stick's fire; cursor keys shoot, with Enter as that stick's fire;
  P pause, O resume, X (in play) quit to the title; F1 our menu

## Versions
- **Atari ST (1991)** - the original program (TRON1MEG.PRG) from the Llamatron disk, with the remaster: full frame
  rate on the busy waves, sprites at four times the resolution moved at the display's rate, run-ahead.

## In this collection
- The original 68000 program, unchanged, in the Atari ST built into llamatron.exe (the program is named after this
  game: it was the first one it ran). On a real ST the busiest waves slowed down; here the processor is faster
  during play and the game keeps its own speed.
- Twin-stick play is the game's own "Robotron style" mode, given the second stick. Analog aim - shots in any
  direction and not eight - is ours, and off unless turned on with {RB} at the title.
- The white flash on every kill is removed; the menu's KILL FLASH brings it back white or as a softer blue.
- The game's digitised sound and its high-score saving work as on the ST.
- Four save-state slots; STOCK ST in the menu puts the machine back as it was.
- The disk is "Llamatron ST.msa", as Jeff Minter distributes it. Super Gridrunner is on the same disk and has its
  own tile.

## To check
- Wikipedia's Llamatron article lists the Amiga version in 1991 too, while quoting Minter in March 1992 that the
  Amiga release was "just out". Only the ST version is here.
- The second game sent to those who registered: not named in the sources read.
- "His best-known ST game" in the Summary is the writer's judgement - keep, reword or source.
- Which enemies cannot be killed, and the exact rule that ends a wave: from general knowledge of the game, not
  checked in our notes.

## Sources
- src/catalogue.cpp (1991: Wikipedia, Llamatron), src/launcher.cpp (tile, program, file)
- docs/atari/ATARI.md, "The program (TRON1MEG.PRG)", "Controls (what the game does ...)", "Performance"
- src/atari/remap.cpp (kLlamatron), src/atari/games.cpp (how-to-play page: "Rescue the beasties. Kill everything
  else.")
- res/atari/README.txt (pad and keyboard controls, kill flash, analog aim), docs/atari/README.md
- https://en.wikipedia.org/wiki/Llamatron (release, shareware terms, registrations by March 1992, gameplay,
  reviews, GamesMaster's list, Minotron: 2112)
- https://en.wikipedia.org/wiki/Jeff_Minter (Llamatron: 2112, Amiga / Atari ST 1991, PC 1992; inspired by
  Robotron: 2084)
