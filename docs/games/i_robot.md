# I, Robot

- id: i_robot
- year: 2025
- machines: PC (Steam)
- by: Jeff Minter (Llamasoft) for Atari

## Summary
Llamasoft's 2025 reworking of Atari's 1984 arcade game, the first drawn wholly in solid 3D polygons

## Plaque
Dave Theurer's I, Robot (Atari, 1984) is remembered as the first arcade game drawn entirely in solid 3D polygons,
and it sold poorly. Llamasoft's 2025 version keeps its rule - never jump while the eye is watching - and adds
shooting stages. It is on sale on Steam and is not included here; the collection starts your own copy.

## About
The original I, Robot was designed by Dave Theurer, the author of Tempest, and released by Atari in June 1984. It
is often cited as the first arcade game drawn entirely in 3D polygons as it ran. The player's robot crosses
platforms of red squares, turning them blue, under a great eye; a jump made while the eye is open destroys the
robot. Only about 750 to 1,000 cabinets were made, and the game lost money. It also had Doodle City, a mode with no
game in it, for drawing with the machine's shapes.

Llamasoft's version, published by Atari, was announced on 12 February 2025 and released on 17 April 2025 for
Windows, the Atari VCS, the Nintendo Switch and the PlayStation and Xbox consoles. The robot now has an ox's head.
It moves over the tiles, flipping each one, still obeying the eye. Between the tile levels come tube sections in
which the robot shoots, and there are arena levels as well: 55 levels in all. An "ungame" mode stands in for
Doodle City, a place to play with the pictures and sounds and no enemies.

It is the third game Llamasoft made for Atari from Atari's own past, after Tempest 4000 and Akka Arrh.

## How to play
- Cross every tile of the level to flip it.
- Watch the eye. Jump only when it is not looking.
- After a level comes a tube section: shoot what is in the way.
- Arena levels send waves of enemies instead.

## Controls
The game's own controls, as its menus show them. Our helper passes the pad through unchanged.

## Versions
- **PC (2025)** - the player's own copy, started through Steam.

## In this collection
The game is not included: Atari sells it. The tile starts your own copy through Steam; if it is not installed, {A}
opens its shop page.

Before each start the launcher puts a small helper of our own beside the game. It runs the game's clock fast
through its timed warning and logo screens, so the title arrives in about 2.5 seconds instead of about 13, with the
sound muted meanwhile. Nothing else in the game is touched. The setting "Skip intros" in the launcher's settings
turns it off. On the Steam Deck the helper needs a one-time Steam launch option: the launcher shows the line to
paste.

## To check
- The helper has not yet been seen working with the game started from the launcher through Steam (NOTES.md); the
  2.5 and 13 seconds were measured in the museum.
- The setting's name on screen: the code's key is skip_intros, listed under "AKKA ARRH, I, ROBOT".
- "The first": Wikipedia says "often cited as" and mentions a Guinness record; the plaque's "remembered as" follows
  that. The Summary states it flatly for want of room.
- "The third game for Atari from Atari's own past" counts Tempest 4000, Akka Arrh and this; the owner may know of
  others.
- That the 2025 game's tube sections and arenas work as described: from press reports and the Steam page, not from
  play.
- The pad's buttons in the game are not written down anywhere in this repository.

## Sources
- src/launcher.cpp (the Steam tile, app 2932910; kSteamHelpers: the introskip helper and its launch option)
- NOTES.md ("AKKA ARRH AND I, ROBOT: OUR HELPER": what it does, the timings, the setting)
- CLAUDE.md (src/intro_skip.h; shipping rules: Steam titles are bring-your-own)
- src/catalogue.cpp (2025-04-17)
- https://en.wikipedia.org/wiki/I,_Robot_(video_game) (the 1984 game: designer, date, the eye, Doodle City, cabinets
  made; the 2025 version: announcement, release, platforms)
- https://store.steampowered.com/app/2932910/I_Robot/ (the ox-headed robot, tiles, 55 levels, tube stages, arenas,
  the "ungame", publisher)
- https://gematsu.com/2025/03/i-robot-reimagining-launches-april-17 (the release date; seen as a search result)
