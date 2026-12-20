# Minotaur Rescue VR

- id: mino_rescue_vr
- year: 2014
- machines: PC (Oculus Rift demo)
- by: Jeff Minter and Ivan Zorzin (Llamasoft)

## Summary
Minotaur Rescue turned inside out: the rocks and minotaurs on a sphere all around you

## Plaque
In 2014 Llamasoft tried virtual reality for the first time by rebuilding Minotaur Rescue for the Oculus Rift's first
developer kit, with the game played on the inside of a sphere around the player's head. It was given away as an
experiment. Here it runs on a flat screen with a pad.

## About
Minotaur Rescue VR takes the iPad game of 2011 and wraps it around the player. The rocks, the ship and the minotaurs
move over the inside of a sphere, with the viewer at its centre. In Jeff Minter's words at the time, "instead of
objects moving on a flat screen the user might see objects moving on a sphere that surrounded him". In the headset the
player aimed by looking; the ship chased the gaze.

It is a test piece rather than a finished game. Its readme calls it a "TECHNICAL AND ARTISTIC DEMO WITH NO COMMERCIAL
INTENT OR PURPOSE", made for the first Oculus Rift developer kit and tested on nothing else. Game Developer reported
on 2 May 2014 that the demo had been posted on Oculus's developer forum and could be downloaded from the Minotaur
Project's website, playable with or without a headset. The copy here is beta 1.01, whose program was built on 9 May
2014.

Llamasoft's later work in VR followed it: a VR version of TxK, never released, then Polybius (2017) and Minotaur
Arcade Volume 1 (2018).

## How to play
Shoot the rocks and collect the minotaurs. The level ends when every rock is gone and every minotaur is picked up -
before they fall into the sun.

The ship turns to where the stick is pushed and flies that way, faster the further it is pushed. It fires by itself,
the way it points.

The camera follows the ship around the sphere. Roll or zoom it with the right stick if the view is awkward.

On the game's own menus, nothing is pressed: move the view until an option is highlighted, then look at OK.

## Controls
- {LS}: steer and thrust - the ship turns to where you push; further is faster
- {LT}: brake - a full pull holds the ship still while the stick still turns it
- {RT}: boost, up to 40% faster
- {RS} left / right: roll the camera; up / down: zoom
- {RS} click: level the camera and unzoom
- Menus: {LS} moves the view; look at an option, then at OK
- {BACK}: this collection's menu over the game (Ship: top speed; View: invert, crosshair, field of view, shot trails;
  Return to launcher)
- Keyboard: Esc opens this collection's menu. Without a pad the mouse moves the view and the ship chases it, as in the
  original

## Versions
- **PC beta 1.01 (2014), flat screen** - Llamasoft's demo with the headset's view switched off, played on an ordinary
  screen with a pad through this collection's helper.

## In this collection
The demo's files are shipped exactly as Llamasoft released them, under their licence (Creative Commons BY-NC-ND 3.0),
with this collection's helper placed beside them; the game's own program is not altered on disk. The helper gives it
what the 2014 demo lacked: play on a flat screen at the monitor's size, pad control (the demo itself knew only the
headset and the mouse), a camera that follows the ship, and the Ship and View settings on the {BACK} menu. The ship's
top speed is set lower than the demo's own, with a setting to change it.

The helper also mends three faults met in play: rocks that drifted out of reach and left a level unable to end,
saucers too small for a pad-aimed shot to hit, and a ship destroyed the moment it came back. Here it starts in its
flat view, not the headset's. In the museum the same game is the piece in the holodeck.

## To check
- The date: the launcher uses 9 May 2014 (the program's build date, version 1.01); the demo was first reported on 2
  May 2014, and its credits say March 2014. Which is "the release"?
- The readme says the demo was for "the Blackpool 2014 show" (NOTES.md); which show, and its date, were not looked up.
- "The ship chased the gaze" is read from the program by this project (NOTES.md: control modes 0 / 1), not from
  Llamasoft's description.
- "For the first time" (the plaque): a Kill Screen piece found by search calls it his first VR game demo; the page
  itself was not read.
- The later VR work is Wikipedia's list; that this demo led to it is not claimed by any source.
- CC BY-NC-ND and the helper: NOTES.md records the shipping as the owner's call; credits.txt says it ships as it is.
- The three faults are described as the demo's; the first two were found in its code, the third (no protection on
  coming back) is this project's reading.

## Sources
- NOTES.md "Minotaur Rescue VR (2014 PC beta, folded in 2026-12-14)" (what the demo is, the helper, the faults, the
  settings)
- src/catalogue.cpp (the date and its reason; HowTo "mino_rescue_vr": the controls), src/minotaur/mrvr/mrvr.cpp (the
  settings)
- Minotaur\MinotaurRescueVR\Readme.txt (the demo's own readme: version, licence, the "technical and artistic demo"
  line, the headset)
- res/credits.txt (shipped as it is under its own licence), docs/museum/MUSEUM.md (the holodeck)
- https://www.gamedeveloper.com/design/jeff-minter-is-experimenting-with-vr-game-development (2 May 2014: the demo,
  the forum, the quotation)
- https://en.wikipedia.org/wiki/Jeff_Minter (Polybius and the unreleased TxK VR; Minotaur Arcade Volume 1)
