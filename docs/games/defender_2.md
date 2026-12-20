# Defender II

- id: defender_2
- year: 1990
- machines: Atari ST
- by: Jeff Minter (Llamasoft); published by ARC

## Summary
Three games on one disk: Defender, Stargate and Minter's own sequel with new weapons and sectors

## Plaque
Defender II is Jeff Minter's Atari ST version of Williams' Defender, written in 1990. One program holds Defender,
its sequel Stargate, and a third game of Minter's own that mixes the two and adds new weapons, drones and sixteen
sectors reached by code words.

## About
Defender II is three games behind one title screen. Two are Minter's versions of Williams' arcade games Defender
(1981) and Stargate; the third, Defender II itself, is his own sequel. A reviewer of the time, Richard Karsmakers
in ST News, described what it adds: "toothpaste lasers", killer drones that fight by themselves, lightning lasers,
and mutated humanoids that become homing enemies. He found it harder than the other two.

All three are played the Defender way: fly left and right over a wrapping planet, watch the scanner, shoot the
landers before they carry off the humanoids, and keep the smart bombs for emergencies. Stargate adds the inviso
cloak. Defender II lets the player change ship and has an energy weapon, and its play is divided into sixteen
sectors of four levels; a code word typed on the player-select screen starts the game in a later sector.

The ST original was a mouse and keyboard game, and ST News found its controls took hours to learn before the game
showed itself "a brilliant jewel" (8.5 overall). It did not save its high scores. The game followed Andes Attack and
came out in the same year as Photon Storm.

## How to play
- On the title, pick Defender, Defender II or Stargate, then one player.
- Shoot the landers before they carry off the humanoids; a humanoid that is taken becomes a mutant.
- Thrust sets your speed; reverse turns the ship round. Smart bombs are few: keep them for emergencies.
- Stargate: inviso works while its button is held.
- Defender II: the ship button changes the ship; the inviso button fires the energy weapon. On the player-select
  screen the SECTOR row starts the game further in - any sector up to the furthest you have reached, or type a
  sector's code word.
- The game has no pause of its own: {START} freezes it.

## Controls
- Title: d-pad picks a game, {A} starts it; then {A} = one player
- {LS} up / down: climb / dive
- {LS} left / right: face that way
- {LT}: thrust - the further you squeeze, the faster ({A}: full thrust)
- {RT}: fire (hold)
- {B}: smart bomb
- {X} or {Y}: reverse
- {LB}: inviso (Stargate), the energy weapon (Defender II)
- {RB}: ship type (Defender II)
- {START}: pause (freezes the game)
- {BACK}: our menu (save states, the control scheme, buttons, picture, return to the launcher)
- Player select: up / down moves between the players row and the sector row; left / right on the sector row picks a
  sector; {X} there types a code (left / right the letter, {A} next letter, {B} gives up); {A} starts
- High score initials: the d-pad picks the letter, {A} fixes it, {X} deletes
- Keyboard: Control up, Left Shift down, Return thrust, Alt reverse, # fire, Right Shift smart bomb, Caps Lock
  inviso, Tab ship type; F1 our menu

The menu's CONTROL SCHEME offers the older "stick thrust" scheme instead: the stick's left / right thrusts that way,
{LT} thrusts the way you face, {A} or {RT} fire, {Y} smart bomb, {X} reverse.

## Versions
- **Atari ST (1990)** - the original program (DEFENDR2.PRG) run from its disk in its own 60 Hz mode, with the
  remaster on top.

## In this collection
- The original 68000 program, unchanged, in the Atari ST built into llamatron.exe. It runs in the game's own 60 Hz
  mode, as the arcade machines ran (the game adjusts its speeds for it); the menu can put it back to 50 Hz. The
  original drew every second frame by design; here it draws every frame, with the world's position the same frame
  for frame.
- High scores are kept between sessions (the original held them only in memory), and so is the furthest sector.
- The pad controls are ours: arcade Defender buttons with analog thrust on a trigger.
- The smart bomb's white flash is the game's own and is left as it is.
- Four save-state slots; STOCK ST in the menu puts the machine back as it was.
- The disk comes from the copies Jeff Minter distributes on Llamasoft's site: a cracked release (by The Alien),
  kept as "Defender 2.st". Its trainer (invincibility, friendly sprites) is not switched on.

## To check
- The default buttons (thrust on {LT} and {A}, fire on {RT}): as for Andes Attack, res/atari/README.txt and
  remap.cpp agree, the how-to-play page in games.cpp differs.
- Whether the crack's trainer options can be reached from this collection's launcher.
- The sector code words are in docs/atari/ATARI.md; whether to print them on the codex page is still to be decided.
- The rules given under "How to play" for humanoids and mutants are Defender's as generally described (Wikipedia,
  Defender 2000); not checked against this program.
- The Amiga version (Wikipedia: Amiga / Atari ST, 1990) is not in this collection.

## Sources
- src/catalogue.cpp (1990: Wikipedia, Jeff Minter: Games), src/launcher.cpp (tile, maker line, program, file)
- docs/atari/ATARI.md, "More Llamasoft ST games": Defender 2 (the three variants, control schemes, 60 Hz mode, frame
  rate, high scores, sector codes, the crack's trainer)
- src/atari/remap.cpp (kD2Arcade, kD2Stick), src/atari/games.cpp (how-to-play page)
- res/atari/README.txt (controls, what is changed), docs/atari/README.md
- https://st-news.com/issues/st-news-volume-6-issue-2/reviews/defender-ii (the publisher, what Defender II adds,
  the verdict and marks)
- https://en.wikipedia.org/wiki/Jeff_Minter (Defender II, Amiga / Atari ST, 1990)
