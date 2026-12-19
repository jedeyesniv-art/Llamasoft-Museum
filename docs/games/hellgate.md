# Hellgate

- id: hellgate
- year: 1984
- machines: VIC-20, C64
- by: Jeff Minter (Llamasoft)

## Summary
Four laser cannons on the sides of a square, two of them mirroring the other two, against everything inside

## Plaque
A square gate with a laser cannon on each side. The player moves two of them; the other two mirror the movement, and
all four fire inwards at once. One of Jeff Minter's last VIC-20 games, quick and unusual, with one firm rule from
its manual: do not shoot the goats.

## About
Hellgate is a single-screen shooter built on one idea. The Gate is a square of four tracks with a laser cannon on
each. The player controls the yellow cannons on the bottom and left tracks; the cannons opposite are "slaves" that
reflect the movement - move the bottom one right and the top one goes left, move the left one down and the right one
goes up. A cannon that runs off the end of its track comes back on at the other end. Fire, and all four shoot into
the Gate, where the enemy droids appear.

The manual's story has the Gate built near Pluto to catch a Zzyaxian fleet as it leaves hyperspace. In play it is a
game of covering the whole square with crossing lines of fire while keeping every cannon out of harm's way: the
cannons share one fate, and if one is hit they all go.

mwenge, who disassembled the VIC-20 game, describes it as one of Minter's later VIC-20 games and not very well
known, and singles out "its innovative gameplay and sheer frenetic pace". The Commodore 64 version is the VIC-20's
code carried over.

## How to play
- Aliens materialise in the centre of the Gate. Keep fire sweeping across it.
- A cannon that fires while standing still heats up; the gauge at the bottom shows it. Keep moving and you never
  need to stop firing.
- Plasma zaps are the smart bombs, and they fire themselves: when something hits a cannon and you have a zap left,
  everything on screen is destroyed instead. Each wave cleared gives two more, up to nine.
- Zappers cannot be shot. They pulse through colours, and when they turn white they fire a bolt that destroys any
  cannon in its line - plasma zaps or not.
- Some aliens split into more when shot.
- Goats sometimes run across the Gate from the left. Each one that gets across unharmed is worth 5000 points. The
  manual: "Goats are nice. Be kind to them."
- There are twenty levels; the twentieth goes on for ever.

## Controls
- {LS} / d-pad: left / right move the bottom cannon (the top one mirrors); up / down move the left cannon (the
  right one mirrors)
- {A} (also {B}, {X}, {RB}, {RT}): fire all four cannons; on the title, opens the options page and starts
- {START}: the F1 key - on the options page, raises the start level
- High-score initials: left / right change the letter, {A} enters it
- {BACK}: our menu (the game pauses)
- Keyboard: F1 start level, F3 one or two players; Esc opens our menu, F11 switches full screen

## Versions
- **VIC-20 (1984), enhanced** - the original program on our own VIC-20 (8K expansion): cannons, bullets and enemies
  glide in half-cell steps, and the pace is even.
- **VIC-20 (1984), original** - the same version with Enhanced mode switched off in its menu: the game as it was.
- **C64 (1984), enhanced** - the C64 version on our own Commodore 64, with the same treatment.
- **C64 (1984), original** - the same version with Enhanced mode switched off in its menu: the game as it was.

## In this collection
- The VIC-20 version runs as PAL only: its tall 25 x 30 screen runs off the picture of an NTSC VIC-20.
- The VIC-20 file is the same as the one in mwenge's disassembly and in Llamasoft's own 1996 emulator set. The C64
  file is the same game as the 1996 set's copy, packed differently.
- The C64 archive also holds a second file, "Hellgate_T" (part of a crack): it is not used.
- The C64 game uses 35 of the screen's 40 columns; the zoomed picture is centred on them.
- Not included: the Commodore 16 version, a conversion by another hand.

## To check
- Versions: the "original" lines were corrected after the draft - the tile offers only our own machine's
  version, and "original" is its Enhanced mode switched off (the emulated copy is not on the tile). What stays
  on with Enhanced off (pad buttons, bug fixes) should be confirmed per game.
- The manual read is the Commodore 64's. Whether the VIC-20 game has the same options page (F1 level, F3 players),
  the same twenty levels and the same goat bonus was not checked.
- F3 (one or two players) has no pad button in the code; whether that is wanted.
- Whether the keyboard alone can play (the joystick is the pad).
- The release order of the two versions within 1984.

## Sources
- reference/hellgate/Hellgate_1984_Manual.pdf (Llamasoft's manual for the CBM 64 version: the story, the cannons,
  heat, plasma zaps, zappers, goats, levels, options; the quotation)
- src/catalogue.cpp (years), src/games8.cpp (versions, files, PAL only, the C64's columns)
- src/retro8_main.cpp (ReadPad, StartKey: the controls)
- NOTES.md: "Native Hellgate VIC-20 and C64", "The Retro Gamer 12 coverdisc"
- https://github.com/mwenge/llamaSource (mwenge's description)
- https://en.wikipedia.org/wiki/Jeff_Minter (the list of games: VIC-20 / C64, 1984)
