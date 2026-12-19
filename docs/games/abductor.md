# Abductor

- id: abductor
- year: 1982
- machines: VIC-20
- by: Jeff Minter (Llamasoft)

## Summary
Aliens swoop down to carry off the six humanoids along the ground; shoot them before they get away

## Plaque
Abductor is a machine code shoot-'em-up for the unexpanded VIC-20, signed "(C) 1982 JCM". Aliens dive from the top
of the screen to carry off the humanoids standing along the bottom, and the player's ship, firing one shot at a
time, must stop them. It was written in the same year as Gridrunner.

## About
Abductor runs on a VIC-20 with no memory expansion: the whole program is 3,584 bytes. The player's ship runs along
the foot of the screen and fires upwards, one shot at a time. Six humanoids stand in a row along the ground.
Aliens come down the screen, pick a humanoid up and carry it away; an alien shot while carrying drops its captive,
which falls back down. At times the ship is doubled into a twin ship that fires on a wider front.

The game is one of those Jeff Minter wrote in machine code for the VIC-20 in 1982, the year of Andes Attack and
Gridrunner. Its title screen reads "ABDUCTOR (C)1982JCM" - his initials. It reads the joystick only: no keys are
used at all.

Abductor was included in "Llamasoft: The Jeff Minter Story" in 2024.

## How to play
- Move left and right along the ground and shoot the aliens as they come down.
- Watch the humanoids. An alien that reaches one will lift it away: shoot the alien to free it.
- Only one of your shots can be in flight, so a miss costs time. Fire when you are under the target.

## Controls
- {LS} / d-pad: move
- {A}: fire; hold it to keep firing (Enhanced: each shot leaves as the last one ends). Also {B}, {X}, {RB}, {RT}
  unless changed in the menu
- {BACK}: our menu (the game pauses)
- Title: {A} starts
- Keyboard: the game reads no keys; Esc opens our menu, F11 is full screen

## Versions
- **VIC-20 (1982), enhanced** - the game's own code on our VIC-20. The ship, the aliens and the humanoids move
  smoothly, every step takes the same time, and holding fire repeats the shot.
- **VIC-20 (1982), original** - the same version with Enhanced mode switched off in its menu. An emulated copy
  (VICE) is kept as the reference and is not offered on the tile.

## In this collection
- The file is the owner's download of 2026-12-13, a clean copy with no crack text; the copy on the coverdisc of
  Retro Gamer issue 12 (Llamasoft's own 1996 set) is the same, byte for byte.
- A fix for everyone (setting bug_fixes): in the original a single ship could not reach the first or the last
  column, where the outermost humanoids stand, so the aliens carrying those two could never be shot; only the twin
  ship reached them. The single ship can now move one column further each way. Switch bug_fixes off for the game as
  it was.
- With Enhanced on, the ship's half step is drawn evenly: the original drew it three pixels over instead of four,
  which made the ship wobble as it moved.
- Video: an NTSC VIC-20 by default (the slower of the two).

## To check
- The rules above are read from our disassembly and notes, not from an inlay: how the twin ship is earned, how many
  lives there are, and how a wave ends still need a source or a play-through.
- The year: the game's title says 1982; the tape inlay scanned at Everygamegoing says "(C) JEFF MINTER 1983".
- Whether {START} does anything on the title (the notes say only that the game starts on fire).
- "Written in the same year as Gridrunner" is from the two games' own dates; the order within 1982 follows The Jeff
  Minter Story's list and is not otherwise confirmed.

## Sources
- src/catalogue.cpp (1982: "Wikipedia; eHive (Llamasoft 1982)")
- src/games8.cpp (the file; BugFixes "abductor": the ship's reach; the pass clock)
- src/retro8_main.cpp (ReadPad: Abductor's autofire; InstallControls: the fire buttons)
- disasm/abductor_vic20.asm (our disassembly)
- NOTES.md ("The owner's downloads of 2026-12-13", "Native versions of the 2026-12-13 games", "The Retro Gamer 12
  coverdisc", "The catalogue")
- https://en.wikipedia.org/wiki/Jeff_Minter (Abductor, VIC-20, 1982)
- https://en.wikipedia.org/wiki/Llamasoft:_The_Jeff_Minter_Story (Abductor among its VIC-20 games)
