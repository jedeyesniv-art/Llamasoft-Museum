# Tempest 3000

- id: t3k
- year: 2000
- machines: Nuon
- by: Jeff Minter (Llamasoft) for VM Labs

## Summary
The Tempest few people played: Llamasoft's 2000 sequel for the Nuon chip inside a handful of DVD players

## Plaque
Tempest 3000 was written for the Nuon, a games chip built into a few DVD players. The Nuon never caught on, so few
people played the game on its own hardware. Here it runs without an emulator, as a native reconstruction of its
code, drawn in high resolution.

## About
Tempest 3000 is Jeff Minter's second Tempest, made for VM Labs' Nuon: a processor fitted to a small number of DVD
players so that they could also run games. Development took two years and ended in October 2000; the game came out
in North America on 13 December 2000 and in Europe in March 2001. Jeff Minter worked at VM Labs in those years, and
the Nuon also carries his light synth VLM-2.

The game keeps Tempest 2000's shape - a claw on the rim of a web, enemies climbing the lanes, power-ups, warp bonus
rounds - and changes the details. The jump became a hover: the claw spends fuel to lift off the web and glide over
it. A homing missile power-up was added, and a score multiplier that using the Superzapper resets. The picture is
soft and layered with feedback effects, a look of its own that some reviewers of the time found blurry. Of its 19
music tracks, twelve are remixes of Tempest 2000's.

Because the Nuon failed, the game stayed rare, and it was never moved to another machine. Edge gave it 9 out of 10.
Digital Eclipse left it out of Llamasoft: The Jeff Minter Story, calling the Nuon "a bridge too far" to emulate.

## How to play
- Move the claw around the rim and shoot the enemies climbing the lanes.
- Collect power-ups. Each one raises the score multiplier; the Superzapper sets it back to nothing, so it costs
  points to use.
- Jump lifts the claw off the web for as long as its fuel lasts.
- Three warp tokens open a bonus round after the web.
- The collection remembers the furthest web reached; Game > Start level in the settings menu starts from any web
  reached, as the original's passwords did.
- Two players take turns on one pad.

## Controls
- {LS}: move the claw (a tap moves exactly one lane, a hold sweeps)
- {A}: fire
- {B}: Superzapper
- {RB}: jump
- {X} / {Y} / {LT} / {RT}: the Nuon pad's four C buttons
- {LB}: the Nuon button
- {START}: start and pause
- {BACK}: the settings menu (every button and key can be changed there)
- Keyboard: arrows move, Z fires, X is the Superzapper, E jumps, J / I / K / L are the C buttons, Q is the L button,
  Tab is the Nuon button, Enter is start, V changes the camera view, Esc opens the settings menu
- Spinner / mouse: turns the claw; left click fires, right click jumps, middle click is the Superzapper

## Versions
- **Nuon (2000), native** - Frogacuda's reconstruction of the game's code as a PC program, drawn by the Tempest
  Collection's GPU renderer, the game's framebuffer effects included. No Nuon emulator and no Nuon BIOS.

## In this collection
The game is not included. It needs the player's own Tempest 3000 disc image (an .iso or .mdf with "Tempest" in its
name) in the Game Files folder. On the first start the launcher offers to compress the disc (the music becomes Ogg
Vorbis, the rest is untouched; about a quarter of the size) and then to delete the original.

The picture is drawn at up to 120 pictures a second; the game's speed is the same at every setting. That speed is a
choice here: Timing, in the settings menu, sets the pace of each part of the game in ticks a second (play at 20 by
default), because the original's pace followed its frame rate, thought to be about 30 a second. Other additions:
five save-state slots, an aspect ratio setting with the scores moved to the corners, Infinite lives and
Invulnerable cheats. Fixed: the last level password (level 129) no longer stops the game. The program comes from the
Tempest Collection, where its bugs are fixed first.

## To check
- Publisher: the launcher's tile says "LLAMASOFT - VM LABS"; Wikipedia names Hasbro Interactive as publisher. Which
  goes on the page?
- "Jeff Minter worked at VM Labs" and VLM-2 on the Nuon: from general knowledge and this launcher's VLM-2 tile
  ("LLAMASOFT - VM LABS"), not from a page read for this draft.
- Wikipedia gives "over 256" webs (the later ones generated) and "over 20,000 copies sold by 2003" (GameState
  magazine); both left out until checked.
- Wikipedia says the bonus round skips two webs; not checked in play.
- The Q key ("the L button") has no pad button named beside it on the launcher's card.
- A limited re-release by Songbird Productions (7 May 2024) is on Wikipedia; left out as unchecked.

## Sources
- src/tempest/tempest_tiles.cpp (CardFor "t3k": history, controls; HaveT3kDisc, DiscOffer: the disc and its
  compression)
- docs/tempest/README.md ("Tempest 3000": framerate, timing defaults, nudge assist, start level, cheats, the level
  129 fix; "probably ran at around 30 fps")
- src/catalogue.cpp (2000, Nuon), src/launcher.cpp (the tile)
- https://en.wikipedia.org/wiki/Tempest_3000 (dates, development, gameplay changes, music, reviews, the Digital
  Eclipse remark)
