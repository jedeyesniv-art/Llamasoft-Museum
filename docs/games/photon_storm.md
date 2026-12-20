# Photon Storm

- id: photon_storm
- year: 1990
- machines: Atari ST
- by: Jeff Minter (Llamasoft); published by ARC

## Summary
A free-roaming space shooter: clear each wave, gather plutonium, open the stargate, fly the tunnel

## Plaque
Photon Storm is Jeff Minter's 1990 space shooter for the Atari ST, built on the engine of Andes Attack. The ship
stays at the centre of a large world that scrolls in every direction. Each wave is a race against the enemy for
plutonium pods, ending in a flight through a hyperspace tunnel.

## About
Photon Storm is a shooter in open space. The ship sits in the middle of the screen and the world moves around it;
a scanner in the score area zooms in and out by itself to show what is near, and a head-up display marks the
stargate with a green triangle and the enemy Battlestar with a red circle. Killing every enemy in a wave opens the
stargate, which leads through a hyperspace tunnel - a bonus stage flown between walls - to the next level.

The second thread is plutonium. Pods float about the world; the player collects them, trailing them behind the
ship, and brings them to the stargate for bonus points and extra shielding in the tunnel. Enemy Abductors collect
them too, for the Battlestar. If it receives enough, every other enemy vanishes and the Battlestar comes for the
player, and it must be destroyed to end the wave.

On the ST the game was flown with the mouse: where the pointer stood from the centre gave one of sixteen
directions, one button fired and the other thrust. It was published by ARC in 1990 and released on the Amiga too.
ST Format (July 1990) gave it 51% and compared it to Oids, while praising the mouse control. Minter wrote it on the
engine he had made for Andes Attack.

## How to play
- Kill every enemy in the wave to open the stargate ("THE GATE IS OPEN - THE WAY IS CLEAR"), then fly into it.
- Thrust turns the ship to where you are pointing and speeds it up; without thrust it drifts on as it was.
- Collect plutonium pods and take them to the stargate. Shoot enemies carrying one (a white cross on the head-up
  display) to get it back. Too much plutonium at the Battlestar wakes it.
- You start with four smart bombs. Starflakes drop pellets when shot: pink acts as a smart bomb with a few seconds
  of shield, green gives about thirty seconds of shield, blue with a W gives a stronger laser for a while.
- Boost doubles your speed while its gauge lasts; it recharges when not in use.
- Single shots, held, fire one beam in place of three - and score double.
- In the tunnel, stay inside the walls. Too many collisions and the level starts again, without the bonus.
- Entering the stargate before it is open, with no plutonium aboard, teleports you to something worth finding.

## Controls
- {LS}: steer the ship; push far to fly
- {RS}: fire in any direction
- {A}: fire where the ship points
- {X}: thrust
- {RT}: smart bomb
- {LT} (hold): boost
- {LB} or {RB} (hold): single shots
- {START}: pause; {B} on the pause screen quits to the title
- {BACK}: our menu (save states, buttons, picture, return to the launcher)
- Title: {A} one player, {X} two players, {Y} switches between 360-degree twin stick (the default) and the
  original sixteen directions on one stick
- Keyboard and mouse: the pointer's place from the middle is the direction, left button fire, right button thrust;
  Control smart bomb, Left Shift boost, Alt single shots, Right Shift pause, Space resume, Q quit; F1 our menu

## Versions
- **Atari ST (1990)** - the original program (PHOTON.YAK) run from its disk with the remaster: 50 frames a second,
  smooth motion, and the ship flown, aimed and firing at any angle.

## In this collection
- The original 68000 program in the Atari ST built into llamatron.exe. It drew every second frame; here it draws
  all 50, with the game's state unchanged.
- Twin-stick play is ours. The game's turn, drift, shots and aim marker follow the stick's exact angle in place
  of sixteen steps, and the remaster draws the ship turned to that angle (the game has sixteen pictures of it).
  {Y} on the title gives the original sixteen directions back.
- One fix that cannot be switched off: the original divides by zero in the warp after a won bonus stage, about one
  time in ten, and crashes the machine. Here it does not.
- The pause is the game's own: a fountain toy, as its manual describes.
- Its manual, typed in by Parasite of LSD, is kept in res/atari/docs/PHOTONSTORM.TXT.
- Four save-state slots; STOCK ST in the menu puts the machine back as it was.
- The disk: a Llamasoft compilation disk from Jeff Minter's site; this collection keeps the game's own files as
  "Photon Storm.st".

## To check
- A search result reports that Minter, asked by ST Format in 1992 for the worst game he had written, answered
  "Photon Storm". The original page was not read; do not quote it until it is found.
- ST Format's 51% and the Oids comparison come from Atarimania's listing and a review seen as a search result.
- Whether the manual can be read from this collection's launcher.
- The Amiga version (Wikipedia: Amiga / Atari ST, 1990) is not in this collection.

## Sources
- src/catalogue.cpp (1990: Wikipedia, Jeff Minter: Games), src/launcher.cpp (tile, maker line, program, file)
- res/atari/docs/PHOTONSTORM.TXT (the game's manual: objectives, scanner, plutonium, Battlestar, starflakes, tunnel,
  stargate, pause)
- docs/atari/ATARI.md, "More Llamasoft ST games": Photon Storm (the disk, the Andes Attack engine, the 16
  directions, 360-degree and twin-stick hooks, frame rate)
- src/atari/remap.cpp (kPhotonStorm), src/atari/games.cpp, res/atari/README.txt (controls; the warp fix)
- docs/atari/README.md (credits: Photon Storm by Arc, 1990; the manual's typist)
- https://www.atarimania.com/game-atari-st-photon-storm_10221.html (ARC, 1990; ST Format July 1990, 51%; seen
  through a search result)
- https://en.wikipedia.org/wiki/Jeff_Minter (Photon Storm, Amiga / Atari ST, 1990)
