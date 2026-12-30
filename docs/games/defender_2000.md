# Defender 2000

- id: defender_2000
- year: 1996
- machines: Atari Jaguar
- by: Jeff Minter (Llamasoft); published by Atari

## Summary
Llamasoft's Jaguar Defender: the arcade game as it was, a Plus version, and a wild 2000 mode

## Plaque
After Tempest 2000, Atari gave Jeff Minter another arcade classic to remake for the Jaguar. Defender 2000 holds
three games: Classic, a recreation of the 1981 original; Plus, with new looks and weapons; and 2000, with power-ups,
droids and bonus rounds. It was his last game for Atari.

## About
Defender 2000 is three versions of Defender on one cartridge. Classic recreates the 1981 arcade game, with graphics
and play close to the original. Plus keeps that game and modernises its look, with small additions such as the
lightning laser. Defender 2000 itself goes much further: power-ups that add AI droids, a shield that takes two
hits, rapid fire and the lightning laser; tougher enemies; and warp tokens which, once the ship is fully powered
up, open 3D bonus rounds that skip five levels. In all three the task is Defender's: fly over the planet, watch the
radar, shoot the landers that abduct the humans, and stop the humans becoming mutants. There are over a hundred
levels and two difficulty settings, Tikka Masala and Vindaloo.

The game came from a 1994 agreement between Atari and Williams to remake arcade games; Minter proposed the Jaguar
Defender and was given it. It was planned for cartridge, moved to the Jaguar CD, and moved back to cartridge,
which meant the soundtrack by Alastair Lindsay - who also wrote Tempest 2000's - was converted to tracker music.
Minter finished it in December 1995 and left Atari afterwards. It was released in North America on 14 February
1996.

Its reception was mixed, with marks from 3/10 (Edge) to 9/10; Classic mode was the most praised. Minter had
already made Defender-style games for the Atari ST twice, Andes Attack and Defender II, both also in this
collection.

## How to play
- Choose Classic, Plus or Defender 2000 on the game's menu.
- Shoot the landers before they carry the humans to the top of the screen. Catch a falling human and set him down.
- Thrust and reverse are buttons, as on the arcade machine: the stick's up and down fly the ship, thrust moves it
  the way it faces, reverse turns it round.
- Smart bombs clear the screen; they are few.
- Plus and 2000: the lightning laser is a second weapon. In 2000, collect power-ups, then warp tokens for the
  bonus rounds.

## Controls
- {LS} up / down, d-pad: fly
- {A}: fire
- {RT}: thrust
- {LB} or {LT}: reverse
- {B} or {RB}: smart bomb
- {X}: lightning laser (Plus)
- {Y}: the Jaguar pad's Option
- {START}: pause
- {BACK}: our menu (save states, controls, picture, return to the launcher)
- In the game's own menus: {A} selects, {B} goes back
- Keyboard: arrows fly, Z fire, Space thrust, Shift reverse, C smart bomb, X lightning laser, O option, P pause;
  Esc our menu; F8 native renderer / the Jaguar's own picture, F7 smooth motion, F6 wide screen, F4 high-res art,
  F9 CRT, F11 fullscreen

By default the stick's left / right also turn and thrust the ship, as the game itself does it; the menu's "Stick
left / right" can switch that off for pure arcade controls. In Classic, fire repeats while held (the menu's "Auto
fire" switches that off).

## Versions
- **Atari Jaguar (1996)** - the cartridge, run on an emulated Jaguar with our own renderer on top: smooth motion at
  the display's rate (the game updates 30 times a second), a wide screen, and the cartridge's art upscaled four
  times. Each of these can be switched off, down to the Jaguar's own picture.
- **Hidden Gridrunner** - "Gridrunner (04 July mix)", a Gridrunner Jeff Minter started and left inside the cartridge
  with no way to reach it: the red grid, centipedes with long bright trails, the zappers at the edges. It is
  unfinished: no score, no lives, no end. {LS} or the d-pad moves, {A} fires. Opened by MoparStephen's patch.

## In this collection
- The game is the original cartridge program, run by d2k.exe on the Virtual Jaguar core (GPL-3), from this
  project's "Llamasoft on the Atari". Our native renderer redraws the game's own objects; the game itself is not
  changed.
- Our menu's "Hidden extras" (off at first; it takes a restart) adds two pages to the game's own menu, Plazma Pong and
  the hidden Gridrunner, and a landscape editor to Classic: hold Option ({Y}) and fly up or down to raise or lower
  the ground. Nothing saves it. The cartridge file is never changed.
- Wide screen shows more of the game's world past the 4:3 edges; by default only in Defender 2000 mode.
- Thrust and reverse on buttons are ours (the Jaguar game turns and thrusts with the pad's left and right).
- Save states in five slots; the cartridge's own saved scores and options are kept between sessions.
- The cartridge image is "Defender 2000 (1996).jag". The game is long out of sale and is included as a historic
  artefact; it is (c) 1995 Williams Electronic Games, licensed to Atari Corporation.

## To check
- The date. The catalogue has 14 February 1996 (Wikipedia: North America); Wikipedia's list of Minter's games gives
  1995, and GamePro named it "Best Jaguar Game of 1995".
- "His last game for Atari" in the plaque: Wikipedia says he left Atari after completing it in December 1995; that
  nothing later was written for Atari Corporation is the writer's reading. (Llamasoft's Tempest 4000, Akka Arrh and
  I, Robot were published by the later Atari.)
- Whether the lightning laser is in Plus only, or in Plus and 2000 (our menu calls the button "Lightning laser
  (Plus)"; Wikipedia lists it among 2000's power-ups).
- "Catch a falling human and set him down" is Defender's rule as generally known; not checked in this program.
- Metropolis Digital made the graphics and the humans were motion-captured (Wikipedia) - left out of About for
  length; add if wanted.
- Two faults noted in November 2026 (flickering humanoids in 2000 mode, a black square in Classic and Plus): whether
  they are fixed should be confirmed before the text says the picture is right.

## Sources
- src/catalogue.cpp (1996-02-14: Wikipedia, Defender 2000), src/launcher.cpp (tile, maker line, d2k.exe, file)
- MoparStephen's patch "Defender 2000 - hidden content" (2026): src/atari/d2k/d2k_hidden.cpp
- docs/atari/D2K.md (the program, the core, saves, the art pack, packaging, the playtest notes)
- src/atari/d2k/d2k_menu.cpp (default buttons, menu choices), src/atari/d2k/main.cpp (keyboard, picture keys)
- res/atari/README.txt (controls and picture keys; copyright line), docs/atari/README.md ("Defender 2000, from the
  Jaguar")
- https://en.wikipedia.org/wiki/Defender_2000 (modes, levels, difficulty names, development, music, release dates,
  reviews)
- https://en.wikipedia.org/wiki/Jeff_Minter (Defender 2000 listed as 1995)
