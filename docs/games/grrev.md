# Gridrunner Revolution

- id: grrev
- year: 2009
- machines: PC (Windows; on Steam from 2010)
- by: Jeff Minter and Ivan Zorzin (Llamasoft)

## Summary
The Gridrunner that turns: rotate the ship, bend shots round suns, and paint the screen as you play

## Plaque
Gridrunner Revolution is Llamasoft's 2009 Windows shooter, begun as "Gridrunner+++". The ship can rotate, suns bend
its shots with their gravity, and the backdrops come from Neon, the light synthesiser Jeff Minter made for the Xbox
360. The game is not included here: this tile starts your own Steam copy.

## About
Gridrunner Revolution starts as a shooter in the old style, the ship at the bottom firing up, and then lets the
player turn the ship. Some levels have suns whose gravity bends the player's shots; the longer and more intricate a
shot's path, the more it scores. Shooting a sun turns it into a black hole, which gives an extra ship and lifts the
cap on the score multiplier. Sheepies fall from the top: each one collected raises the multiplier and improves the
weapons, and a destroyed ship can be bounced off enemies to catch a sheepie and come back to life - the "sheepie
save".

Each ship is a life, and the player can change ships during play. The game has four difficulty levels named after
curries - Korma, Madras, Vindaloo and Phall - and unlocks a Thrusty Mode and super ships as they are completed.
Simulations of the original VIC-20 and Commodore 64 Gridrunner are included, and it is the only game of the series
with a full musical soundtrack.

It was designed by Jeff Minter and Ivan Zorzin as an enhanced Gridrunner++, first with Xbox Live Arcade in mind;
when Microsoft did not answer the submission it was made for the PC, and released as a download in September 2009.
It went on sale on Steam in February 2010. Reviews were good: 8/10 from Eurogamer, 9/10 from Wired. Its visuals use
the engine of Neon, and this collection's Neon Rev tile shows those scenes by themselves.

## How to play
- Move the ship and shoot the enemies coming down the grid.
- Turn the ship to fire in other directions. Where there is a sun, send your shots round it: curved paths score
  more.
- Collect sheepies: each raises your multiplier and your weapons.
- If your ship is destroyed, steer the wreck into enemies and catch a sheepie to save it.
- Shoot a sun until it becomes a black hole for an extra ship.
- New players start on Korma, levels 1 - 20.

## Controls
With this collection's helper and its setting "Controls: Pad" (the default):
- {LS}: move the ship
- {RS}: aim - the ship turns to where the stick points and keeps that heading when let go
- {A}: confirm in the game's menus (any other button confirms too)
- {B}: back out of the game's menus
- {BACK}: our menu (resume, the Revolution settings, return to the launcher)
- Keyboard and mouse: the game's own, with the setting "Controls: Mouse & keys"; while a pad is in use the mouse is
  ignored

The launcher's settings for this tile change the right stick: "Aim" (above), "Turn speed" (the stick's left /
right turns the ship, faster the further it is pushed) or the game's own.

## Versions
- **PC, Steam (2009; Steam 2010)** - your own copy, started through Steam with our helper beside it. A copy from
  another shop can be named in the launcher's settings.

## In this collection
- The game is NOT included. Llamasoft sells it on Steam; the tile starts the copy in your Steam library (and opens
  its store page if it is not installed).
- Before it starts, the launcher puts a helper beside the game's program (a d3d9.dll; the game's own files are not
  changed). The helper:
  - shows the game in a borderless window at the desktop's mode, in place of its exclusive fullscreen;
  - holds it at 60 frames a second, the speed its logic was written for (it ran fast on a 120 Hz screen);
  - gives the right stick analog, twin-stick aiming; the game's own turn was one fixed speed with a wide dead zone;
  - makes {B} back out of menus, and keeps {BACK} for our menu;
  - hides the mouse while a pad is in use;
  - reads a PlayStation pad with the right layout;
  - fills in your high-score name (set in the launcher), so the name entry does not stop the game;
  - feeds the game's music-reactive effects from what the PC is playing, as they were meant to be fed;
  - offers crisp sprites as an option.
- On the Steam Deck (Proton) the helper needs a launch option set in Steam; the launcher says which.
- The helper comes from this project's Gridrunner Collection.

## To check
- The release date. The catalogue has 29 September 2009 (Eurogamer, "out now"); Wikipedia says 25 September 2009.
  Steam: 22 February 2010.
- The number of levels: Steam's page says 100 levels across 4 difficulty levels; Wikipedia says 50 stages across
  four.
- The in-play buttons beyond the sticks (whether the ship fires by itself, how ships are changed on a pad): not
  in our notes; the game's readme should be read for the second draft.
- Which of the helper's changes the owner wants named on a codex page; the list above is everything in the notes.
- The Deck: our notes say starts under Proton are untested.
- "The light synthesiser Jeff Minter made for the Xbox 360" in the plaque: Neon is in this collection's catalogue
  as "the Xbox 360 dashboard's light synth"; its credit should match the Neon tile's text.

## Sources
- src/catalogue.cpp (2009-09-29: Eurogamer; Steam 2010-02-22), src/launcher.cpp (the Steam tile 27810, the helper,
  the Revolution settings, our menu over it)
- docs/gridrunner/NOTES.md, "Gridrunner Revolution (2026-12-01): our menu over it" (every helper feature, the
  owner's tests), docs/gridrunner/GRIDRUNNER.md
- NOTES.md, "The Steam games" (bring your own, helpers, the store page, untested starts)
- https://en.wikipedia.org/wiki/Gridrunner_Revolution (designers, Gridrunner+++, Xbox Live Arcade, gameplay,
  difficulty levels, release dates, reviews)
- https://en.wikipedia.org/wiki/Gridrunner (rotation, light-synth visuals, the only full soundtrack)
- https://store.steampowered.com/app/27810/Gridrunner_Revolution/ (Steam's date, developer, features)
