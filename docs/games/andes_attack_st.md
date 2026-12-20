# Andes Attack

- id: andes_attack_st
- year: 1988
- machines: Atari ST
- by: Jeff Minter (Llamasoft)

## Summary
Minter's Defender-style llama rescue, rewritten for the Atari ST from his 1982 VIC-20 game

## Plaque
Andes Attack is Jeff Minter's Defender-style shooter for the Atari ST, an updated version of his 1982 VIC-20 game.
A ship flies over a scrolling landscape, saving llamas from Zzyaxian landers. It is among Llamasoft's early Atari ST
games, and its engine went on to carry Photon Storm.

## About
Andes Attack is a side-scrolling shooter in the manner of Williams' Defender: the ship flies left and right over a
wrapping landscape, a scanner shows what is off screen, and landers come down to carry off the llamas on the ground.
Minter first wrote a game of this name for the unexpanded VIC-20 in 1982; the Atari ST game is a new program on the
same idea, described by Computer + Video Games at the time as an updated version of the old VIC-20 game.

On the ST it was a mouse and keyboard game: the mouse's height set the ship's altitude, the left button thrust, the
right button turned the ship round, and fire, smart bomb and shield were on the keyboard. The thrust builds up step
by step and the ship glides on for some seconds after it is let go, which gives the game its weight.

It was published by Llamasoft itself and reviewed in the British press in the spring of 1989, with marks from 55%
(ST Action) to 88% (C+VG) and 9/10 (Atari ST User). Minter later built Photon Storm on the same engine, and went on
to write Defender II for the ST - Defender itself, Stargate and his own sequel - in 1990.

## How to play
- Save the llamas from the Zzyaxian landers. Shoot the landers before they carry a llama away.
- Thrust builds your speed up gradually and the ship glides when you let go; reverse turns you round at once.
- Smart bombs clear the screen; you have only a few (the count is shown).
- The shield protects you while it is held, but its energy drains as long as it is up.
- A high score asks for three letters.

## Controls
- {LS} up / down: altitude
- {LS} left / right: face that way
- {LT}: thrust - the further you squeeze, the faster ({A}: full thrust)
- {RT}: fire (hold)
- {B}: smart bomb
- {X} or {Y}: reverse
- {LB} or {RB} (hold): shield
- {START}: pause
- {BACK}: our menu (save states, the control scheme, buttons, picture, return to the launcher)
- High score name: up / down picks a letter, {A} enters it
- Keyboard and mouse: mouse up / down for altitude, left button thrust, right button reverse; Left Shift fire,
  Control smart bomb, Alt (hold) shield, Right Shift pause, Space resume; F1 our menu

The menu's CONTROL SCHEME offers the older "stick thrust" scheme instead: the stick's left / right thrusts that way,
{LT} thrusts the way you face, {A} or {RT} fire, {Y} smart bomb, {X} reverse.

## Versions
- **Atari ST (1988)** - the original program (ANDES.BOY) run from its disk, with the remaster on top: 50 frames a
  second, sprites at four times the resolution moved at the display's rate, run-ahead, the CRT looks.

## In this collection
- The game is the original 68000 program, unchanged, running in the small Atari ST built into llamatron.exe (this
  project's "Llamasoft on the Atari"). On a real ST it drew 13 - 19 frames a second in play; here the emulated
  processor is faster during play, so it draws all 50, at the game's own speed.
- The pad controls are ours: arcade Defender controls with analog thrust on a trigger, tuned with the owner on a
  real pad. The altitude follows the stick directly; the thrust keeps the original's build-up and glide.
- The menu's STOCK ST puts the machine back to 8 MHz, the game's own frame rate and no remaster.
- Four save-state slots.
- The disk comes from the copies Jeff Minter distributes on Llamasoft's site. It arrived on a crack compilation disk
  (Medway 5); only the game's own files are kept, as "Andes Attack.st".
- Super Gridrunner's disk carries an essay by Minter about Andes Attack's reviews ("Yak reviews the reviewers").

## To check
- The year. The catalogue's 1988 is the launcher's earlier, unchecked year; Atarimania lists the ST game as 1989
  and its magazine reviews date from February - May 1989.
- The default buttons: res/atari/README.txt and the out-of-the-box layout in src/atari/remap.cpp put thrust on {LT}
  (and {A}) and fire on {RT}; the how-to-play page in src/atari/games.cpp says {RT} thrust and {A} fire. The list
  above follows README.txt and remap.cpp - to confirm on a pad.
- Whether Minter's essay on the reviews can be read from this collection's launcher (it was on X in the Atari
  release's own start screen).
- How many smart bombs a game starts with.
- "Zzyaxian" is spelt as on our how-to-play page; Llamatron's article spells its invaders "Zyaxxians".

## Sources
- src/catalogue.cpp (year and its source), src/launcher.cpp (tile, program, file)
- docs/atari/ATARI.md, "More Llamasoft ST games": the Andes Attack entry (controls found in the code, thrust,
  shield, frame rates, the crack disk, the Photon Storm entry's "the Andes Attack engine")
- src/atari/remap.cpp (kAndesArcade, kAndesStick), src/atari/games.cpp (how-to-play page), src/atari/games.h
- res/atari/README.txt (controls, what the remaster changes), docs/atari/README.md
- https://www.atarimania.com/game-atari-st-andes-attack_11061.html (1989, Llamasoft, review marks and dates)
- https://en.wikipedia.org/wiki/Jeff_Minter (Andes Attack, VIC-20, 1982; Defender II and Photon Storm, 1990)
- https://everygamegoing.com/larticle/Andes-Attack-000/43630 (C+VG's review, seen as a search result only: "an
  updated version of his old Vic 20 game")
