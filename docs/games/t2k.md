# Tempest 2000

- id: t2k
- year: 1994
- machines: Atari Jaguar
- by: Jeff Minter (Llamasoft) for Atari

## Summary
Atari's arcade Tempest rebuilt for the Jaguar with power-ups, a jump, bonus rounds and a techno soundtrack

## Plaque
Jeff Minter's 1994 reworking of Atari's arcade Tempest for the Jaguar: a claw on the rim of a wire web, with
power-ups, a jump, a helper droid and a techno soundtrack. It became the game the Jaguar is best remembered for, and
set the pattern for every tube shooter Llamasoft made afterwards.

## About
Tempest 2000 is a tube shooter. The player's claw moves around the near rim of a web drawn in lines; enemies climb
the web's lanes from the far end and must be shot before they reach the rim. Dave Theurer's Tempest (Atari, 1981)
set those rules. Jeff Minter's version for the Atari Jaguar kept them and added power-ups, a jump, a droid that
fights beside the claw, particle explosions, bonus rounds between webs and a techno soundtrack (composers credited:
Alastair Lindsay, Ian Howe and Kevin Saville of Imagitec Design).

The cartridge holds four games: Tempest 2000 itself (100 webs), Tempest Plus (with a droid on the player's side),
Traditional Tempest (the arcade rules) and Tempest Duel, two players fighting on one web. Finishing all 100 webs
opens Beastly Mode, a harder game.

Atari published it in North America on 13 April 1994 and in Europe on 27 June 1994. Reviews were very good:
Electronic Gaming Monthly named it its Jaguar Game of the Year for 1994. Versions for MS-DOS, the Sega Saturn, the
PlayStation (as Tempest X3) and the Macintosh followed between 1996 and 1998, made by other studios. For Llamasoft
it was the start of a line that runs through Tempest 3000, Space Giraffe, TxK and Tempest 4000.

## How to play
- Move the claw around the rim and shoot down the lanes. An enemy that reaches the rim walks along it and takes the
  claw if it catches it.
- Collect the power-ups that shot enemies leave: the Particle Laser (stronger shots), Jump (leave the rim for a
  moment, and shoot what is on it) and the A.I. Droid, among others.
- The Superzapper clears the web once per web. Used a second time it destroys a single enemy.
- When a web is cleared the claw flies down it: steer clear of the spikes left in the lanes, or shoot them first.
- Three warp tokens open a bonus round after the web. Completing it skips five webs ahead.
- Progress is kept: a new game can start from a web already reached.

## Controls
- {LS} / d-pad: move the claw
- {A}: fire
- {X} or {RT}: jump (once the Jump power-up is held)
- {B} or {RB}: Superzapper
- {Y}: the Jaguar's Option button
- {LB}: change the camera view
- {START}: pause
- {BACK}: the settings menu (every button and key can be changed there)
- Keyboard: arrows move, Z fires, X jumps, C is the Superzapper, O is Option, P or Enter pauses, V changes the
  camera view, Esc opens the settings menu
- Spinner / mouse: turns the claw; left click fires, right click jumps, middle click is the Superzapper

Native only:
- Two players (Tempest Duel and the two-player games): a second pad
- Three stick modes in the settings: left / right, aim (point the stick at a lane) and direct

Jaguar only:
- Two stick modes in the settings: left / right and aim

## Versions
- **Native (1994 game, PC program of 2026)** - the default. The cartridge's own code rebuilt as a PC program by
  Frogacuda and jedeyesniv, with no emulator. Graphics: Remaster (the default), Frogacuda's Enhanced, or Original
  (the cartridge's picture). Five save-state slots, 3D sound, button remapping.
- **Jaguar (1994)** - the cartridge emulated (Virtual Jaguar), with the Remaster renderer drawing the web, the shapes
  and the effects in high resolution at the screen's refresh rate, widened for wide screens. Renderer "Emulation"
  shows the original picture. High scores and options are saved as the cartridge saved them; five save-state slots.

{X} on the tile changes the version.

## In this collection
The game is not included. Both versions need the player's own Tempest 2000 cartridge image (a .jag or .j64 file
with "Tempest" in its name) in the Game Files folder; until it is there the tile says which file is missing.

The programs come from the Tempest Collection, where their bugs are fixed first. Both versions have a Cheats menu
(Beastly Mode, every start level, a warp to a chosen bonus round) and a Bonus round height setting: the original
stops the climb in the rings round at about a third of the way to the highest rings, Full range reaches every ring.
The native version keeps the highest webs reached between sessions. Tempest 2500: Space Horse, a bonus mode built on
the native version, has a tile of its own.

## To check
- The arcade-rules game: Wikipedia calls it "Traditional Tempest"; the launcher's card says "Tempest Classic". Which
  does the cartridge's menu say?
- "The game the Jaguar is best remembered for" is the launcher card's wording, not a sourced claim.
- Wikipedia gives a sales figure (more than 30,000 Jaguar copies by 1 April 1995); left out until its source is read.
- The spike rule at the end of a web is written from general knowledge of Tempest, not from a file here.
- The jump needing its power-up: from Wikipedia's list of power-ups, not checked in play.

## Sources
- src/tempest/tempest_tiles.cpp (CardFor "t2k": the four games, the versions, the controls; Missing: the file needed)
- docs/tempest/README.md ("Per game", Tempest 2000: both versions' features; credits)
- docs/tempest/TEMPEST.md (the level select kept between runs; the cheats)
- src/catalogue.cpp (1994, Jaguar), src/launcher.cpp (the tile)
- https://en.wikipedia.org/wiki/Tempest_2000 (release dates, composers, modes, power-ups, bonus rounds, ports, awards)
