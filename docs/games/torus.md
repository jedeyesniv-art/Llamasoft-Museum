# Taurus / Torus

- id: torus
- year: 1986
- machines: C64
- by: Jeff Minter (Llamasoft)

## Summary
Two sound-and-light demos from the making of Iridis Alpha: four oscillators to step or leave running

## Plaque
Not games but demonstrations: two small programs Jeff Minter made while writing Iridis Alpha in 1986, built round
the "fractal sound structure" he was trying out for it. Four oscillators shape the sound and the moving display;
the viewer steps them by hand or lets the program wander. They were passed round among friends.

## About
Taurus / Torus and its follow-up, Taurus / Torus Two, are demos rather than games. Their own text explains them.
The first calls itself a "FRACTAL SOUND STRUCTURE DEMO FROM IRIDIS" and "ANOTHER FROM THE DNA STABLE.... BY YAK",
and points the curious to that June's issue of Byte "FOR MORE ON FRACTAL MUSIC". The second is "TUNED UP AND WITH AN
EXTRA DISPLAY", and closes by wondering whether goats like fractals too.

Each has four oscillators, numbered 1 to 4, whose settings are shown on screen. Stepping one changes the sound and
the pattern drawn with it. With AUTO on, the program changes them itself. A key hides the text - or, in Torus Two,
brings up the "new weird display".

According to mwenge, who has disassembled both, Jeff Minter released small games and demos like these to friends on
Compunet while Iridis Alpha was being written. Llamasoft kept them in the set of emulator images it put together in
1996. In this collection the two share one tile and are filed with the light synthesizers.

## How to play
- There is nothing to win. Step each of the four oscillators and listen and watch.
- Turn AUTO on to let the demo change its own settings; turn it off to hold a setting you like.
- Hide the text to see the display alone. In Torus Two the same button shows the second display.

## Controls
- {X}, {Y}, {B}, {A}: step oscillators 1, 2, 3, 4
- d-pad, {LS} or {RS}: up, right, down, left step oscillators 1, 2, 3, 4
- {LB}: AUTO on / off
- {RB}: the text display on / off (Torus Two: the "new weird display")
- {BACK}: our menu (the demo pauses)
- Keyboard: Z, X, C, V the oscillators, Space AUTO, F1 the display; Esc opens our menu, F11 switches full screen

## Versions
- **Taurus / Torus, C64 (1986), enhanced** - the first demo on our own Commodore 64. The picture is the original's
  (it draws with hardware sprites over characters: nothing to smooth).
- **Taurus / Torus, C64 (1986), original** - the same version with Enhanced mode switched off in its menu: the game as
  it was.
- **Taurus / Torus Two, C64 (1986), enhanced** - the second demo, the same way.
- **Taurus / Torus Two, C64 (1986), original** - the same version with Enhanced mode switched off in its menu: the
  game as it was.

## In this collection
- Both programs come from Llamasoft's 1996 emulator set, as carried on the cover disc of Retro Gamer issue 12 (2004):
  each was the single program on its own disk image and has been taken off as a plain program file.
- The demos read only the keyboard; the pad's buttons and sticks are mapped to their keys, and their prompt lines are
  rewritten to say so ("LB/SPACE:AUTO X Y B A/ZXCV:OSCS 1,2,3,4").
- One tile holds both: the launcher's next-version button changes between Taurus / Torus and Torus Two. Each has its
  own cover, made from its title screen.

## To check
- Versions: the "original" lines were corrected after the draft - the tile offers only our own machine's
  version, and "original" is its Enhanced mode switched off (the emulated copy is not on the tile). What stays
  on with Enhanced off (pad buttons, bug fixes) should be confirmed per game.
- The year 1986 is taken from the demos' own reference to Iridis Alpha; no release date for either is recorded.
- "That June's issue of Byte" is assumed to be June 1986; the magazine was not looked up.
- What the oscillators change, in musical or visual terms, is not described: the code was not read for it.
- Compunet as the way these two were passed on: mwenge says it of the Iridis Alpha demos as a group, not of these two
  by name.
- The plaque's "the fractal sound structure he was trying out for it" follows the demo's own words ("from Iridis");
  how the sound is used in Iridis Alpha itself was not checked.

## Sources
- reference/iridisalpha/demos/torus/src/torus.asm, reference/iridisalpha/demos/torus2/src/torus2.asm (the demos' own
  text)
- reference/iridisalpha/demos/README.md (mwenge: the demos and Compunet)
- src/catalogue.cpp (year and its reasoning; "DEMOS ONE AND TWO"; the light-synth series)
- src/games8.cpp (the files, TileOf, PadTexts), src/retro8_main.cpp (CurrentScreenPad, ReadPad: the keys on the pad)
- NOTES.md: "The Retro Gamer 12 coverdisc", "The mosaic and its icons" (the Taurus / Torus notes), "Three tiles
  merged, three games added"
