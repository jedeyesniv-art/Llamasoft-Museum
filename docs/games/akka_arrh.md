# Akka Arrh

- id: akka_arrh
- year: 2023
- machines: PC (Steam)
- by: Jeff Minter (Llamasoft) for Atari

## Summary
An unreleased Atari arcade prototype of 1982, rebuilt by Llamasoft as a shooter of chain reactions

## Plaque
Akka Arrh was an Atari arcade game prototyped in 1982 and never released. In 2023 Llamasoft rebuilt it for Atari
as a new game: a fixed turret defending its pods, where one bomb can set off a long chain of explosions. It is on
sale on Steam and is not included here; the collection starts your own copy.

## About
Atari prototyped an arcade game called Akka Arrh in 1982 and did not release it; only a very few cabinets exist.
Jeff Minter called the original design "interesting but flawed". His own version, developed by Llamasoft and
published by Atari, came out on 21 February 2023 for Windows, the Atari VCS, the Nintendo Switch and the
PlayStation and Xbox consoles. It is one of the games Llamasoft has made for Atari since Tempest 4000, with I,
Robot after it.

The player controls a turret fixed in the middle of the field, with enemies coming at it from all sides. The
turret has bombs and shots. Bombs are unlimited, and an enemy destroyed by a bomb gives off a shock wave that
destroys its neighbours, so one bomb can start a chain; each new bomb sets the score bonus back to nothing. Some
enemies cannot be bombed and must be shot, and shots are earned by bomb kills. Enemies that get through try to
carry off the turret's pods, which are its lives. There are 50 levels.

Reviews were mixed to good: Eurogamer called it "essential", while Gamezebo found it "a real mixed bag", hard to
follow for some players.

## How to play
- Aim the turret and drop a bomb where enemies are thickest; let the chain run.
- Use as few bombs as possible: every new one resets the bonus.
- Shoot the enemies that bombs do not hurt. Bomb kills refill the shots.
- Guard the pods. When enemies get inside the perimeter the fight moves in close.
- A game can start from level one or carry on from the last level saved.

## Controls
The game's own controls, as its menus show them. Our helper passes the pad through unchanged.

## Versions
- **PC (2023)** - the player's own copy, started through Steam.

## In this collection
The game is not included: Atari sells it. The tile starts your own copy through Steam; if it is not installed, {A}
opens its shop page.

Before each start the launcher puts a small helper of our own beside the game. It runs the game's clock fast
through its timed warning and logo screens, so the title arrives in about 4 seconds instead of about 22, with the
sound muted meanwhile. Nothing else in the game is touched. The setting "Skip intros" in the launcher's settings
turns it off. On the Steam Deck the helper needs a one-time Steam launch option: the launcher shows the line to
paste.

## To check
- The helper has not yet been seen working with the game started from the launcher through Steam (NOTES.md); the 4
  and 22 seconds were measured in the museum.
- The setting's name on screen: the code's key is skip_intros, listed under "AKKA ARRH, I, ROBOT".
- Who designed the 1982 prototype and why Atari dropped it: the Wikipedia page read does not say.
- "Only a very few cabinets exist" rests on the Steam page's "incredibly rare Atari arcade prototype".
- The pad's buttons in the game are not written down anywhere in this repository.

## Sources
- src/launcher.cpp (the Steam tile, app 2005680; kSteamHelpers: the introskip helper and its launch option)
- NOTES.md ("AKKA ARRH AND I, ROBOT: OUR HELPER": what it does, the timings, the setting)
- CLAUDE.md (src/intro_skip.h; shipping rules: Steam titles are bring-your-own)
- src/catalogue.cpp (2023-02-21)
- https://en.wikipedia.org/wiki/Akka_Arrh (the prototype, the 2023 release and platforms, the rules, the reviews,
  Minter's remark)
- https://store.steampowered.com/app/2005680/Akka_Arrh/ (50 levels, publisher, the rare prototype)
