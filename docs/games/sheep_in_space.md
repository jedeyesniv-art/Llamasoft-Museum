# Sheep in Space

- id: sheep_in_space
- year: 1984
- machines: C64
- by: Jeff Minter (Llamasoft)

## Summary
A flying sheep defends a planet with a sky above and a sky below, and must stop to graze

## Plaque
A scrolling shooter in the line of Defender, with two landscapes: one along the bottom of the screen and one upside
down along the top, each pulling the sheep's shots towards it. Between fights the sheep must land and graze. Its
ideas of gravity and two surfaces came back later in Iridis Alpha.

## About
Sheep in Space is a horizontally scrolling shooter for the Commodore 64. The player flies a small sheep over a
planet and must shoot down the aliens before they finish charging their "planet buster" gun. Clear them all and the
next level follows, with new terrain and a little more difficulty; Wikipedia counts 48 levels.

The screen has a landscape along the bottom and a second one, inverted, along the top. In the middle the sheep's
shots fly straight; near either surface they curve towards it, and the sheep itself slows down. The sheep also gets
hungry. It can land on patches of grass, on either surface, to graze: the stomach reading runs from BLOATED through
ADEQUATE and PECKISH to DIRE, and both overeating and starving cost a life. Grazing restores the shields too.

The game owes its outline to Defender and shares its several fields of gravity with Ancipital, written the same
year. mwenge, who disassembled it, calls it "a sort-of-predecessor to Iridis Alpha with many of the gameplay
components present". The title music is an arrangement by James Lisney of Bach's "Sheep May Safely Graze".

## How to play
- Shoot the aliens. If they are left alone they charge the planet buster; when the charge is complete the planet is
  lost.
- Near the top or the bottom surface your shots bend towards the ground. Use the bend to reach aliens close to it.
- Watch the STOMACH reading. Land on grass to eat when it falls towards FAMISHED; take off again before it reaches
  BLOATED.
- Grazing also puts your shields back.
- The options screen lets you start on a later level and with the planet buster already part charged.

## Controls
- {LS} / d-pad: fly the sheep
- {A} (also {B}, {X}, {RB}, {RT}): fire
- On the opening screen: {A} or {START} goes on to the options screen
- On the options screen: {X} players, {Y} the planet buster's starting charge, {B} the entry level; {A} starts
- {BACK}: our menu (the game pauses)
- Keyboard: F1 / F3 / F5 set the options, F7 leaves the opening screen; Esc opens our menu, F11 switches full
  screen

## Versions
- **C64 (1984), enhanced** - the original program on our own Commodore 64: the sheep, the enemies and both
  landscapes glide between the game's steps, the enemies' uneven steps are evened out, and the pace is even.
- **C64 (1984), original** - the same version with Enhanced mode switched off in its menu: the game as it was.

## In this collection
- No clean original of this game was found. The file is a cracked copy: "CRACKED BY .HCR." is on its opening
  screen. It has no trainers, it is the copy mwenge's disassembly is made from, and it is also the one in
  Llamasoft's own 1996 emulator set. It ships as it is, by the owner's decision.
- The options screen is rewritten to name the pad's buttons beside the function keys.
- The series filter lists it with the Defender games.

## To check
- Versions: the "original" lines were corrected after the draft - the tile offers only our own machine's
  version, and "original" is its Enhanced mode switched off (the emulated copy is not on the tile). What stays
  on with Enhanced off (pad buttons, bug fixes) should be confirmed per game.
- How landing and grazing are done on the stick (the manual was not read; only its scans are linked from mwenge's
  README).
- The 48 levels and the two-player mode: from Wikipedia, whose article is marked as needing more citations.
- What exactly happens when the planet buster is fully charged.
- Whether the keyboard alone can play (the joystick is the pad).

## Sources
- src/catalogue.cpp (year: "Wikipedia (New Scientist review, December 1984)"; series), src/games8.cpp (the file,
  the crack, pace)
- src/retro8_main.cpp (SisOptionsShown, SisOptionsText, CurrentScreenPad, StartKey: the controls)
- reference/sheepinspace/src/sheepinspace.asm (the stomach words, the title's credits, the options' text)
- NOTES.md: "New C64 images (owner 2026-12-10)", "Native Sheep in Space (C64)", "The Retro Gamer 12 coverdisc"
- https://en.wikipedia.org/wiki/Sheep_in_Space (the game, gravity, grazing, levels, music, influences)
- https://github.com/mwenge/llamaSource (mwenge's description)
