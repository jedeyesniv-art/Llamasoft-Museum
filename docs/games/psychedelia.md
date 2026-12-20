# Psychedelia

- id: psychedelia
- year: 1984
- machines: Commodore 64
- by: Jeff Minter (Llamasoft)

## Summary
Jeff Minter's first light synthesiser: a joystick paints mirrored, pulsing trails of coloured light

## Plaque
Jeff Minter's first light synthesiser, published by Llamasoft in 1984. Instead of a game it is an instrument: a
joystick moves a cursor, and coloured squares bloom from it in mirrored, pulsing trails, meant to be played along to
music. Colourspace, Trip-A-Tron, the Virtual Light Machine and Neon all grew from it.

## About
Psychedelia is not a game. It is a light synthesiser: an instrument for making moving patterns of colour, played
with a joystick while music plays on the stereo. The player moves a cursor about a grid and holds fire; a pattern of
coloured squares grows out of the cursor, is mirrored by the chosen symmetry, pulses, and fades away in trails.
Presets on the keys set the pattern's shape, speed and pulse; the settings can also be changed one by one, and
sequences can be recorded and played back.

It began as an experiment. Jeff Minter had been thinking about interactive pattern generators, wrote the idea in
about a kilobyte of 6502 assembly, and found the result compelling: "It just felt wonderfully new, and somehow
primal." An early version went to a magazine as a type-in listing; the expanded program was sold by Llamasoft in 1984
for the Commodore 64, with versions for the VIC-20, the Commodore 16 and other machines. Reviews of the day were
divided on whether a program with no score was worth buying.

Unlike the later Virtual Light Machine and Neon, Psychedelia does not listen to music by itself: the player is the
link between sound and light. Jeff Minter wrote of the line that followed: "In the beginning was PSYCHEDELIA on the
C64, which begat COLOURSPACE on the 8-bit Atari".

## How to play
There is nothing to win. Put some music on, then paint to it.

- Move the cursor and hold fire: light grows from wherever the cursor is. Slow sweeps make ribbons, quick ones
  scatter sparks, a held cursor makes a pulsing flower.
- The symmetry decides how the picture is mirrored (five settings); the shape decides what blooms from each point
  (sixteen patterns).
- The presets are whole instruments: each loads its own shape, speed, pulse and trail length. Step through them
  first to hear the range.
- In this collection the right stick bends the preset while it is held: Pulse, Slow-mo, Rush and Shrink. Let go and
  the preset's own values return.
- The music the PC is playing can perform the program for you. In the full music mode it moves the cursor, paints on
  the beat and changes presets at the music's turns; touch the stick and you take over at once.

## Controls
- {LS}: move the cursor
- {RT}: paint (half pressed: pulses, faster as you squeeze; fully pressed: held)
- {RS} click: lock the paint on
- {RS}: push the live settings out from the preset - right Pulse, left Slow-mo, up Rush, down Shrink
- {LS} click: keep the present mix as the new neutral
- {LB} / {RB}: previous / next preset
- {LT}: next preset bank
- D-pad up / down: symmetry
- D-pad left / right: shape
- {A}: surprise me (a random preset, symmetry and shape)
- {B}: a burst (the program's four bursts in turn)
- {X}: line mode on / off
- {Y}: the pixel shape
- {START}: music mode (full / pulse / off)
- {BACK}: the menu
- Keyboard: the PC keyboard is the C64's (the top row loads presets, S symmetry, Space shape); F10 the menu,
  F11 fullscreen

## Versions
- **Commodore 64 (1984), original** - the original disk on an emulated C64 (VICE), with this collection's pad layout,
  music modes, readouts beside the picture and the CRT++ look.

## In this collection
The program is the Lightsynth Collection's psychedelia.exe: the original disk image ("Psychedelia
(1984)(Llamasoft).d64", included) running on the VICE emulator, PAL. Nothing in the program is changed; the pad
plays it by pressing its keys and setting its values. The music modes are this collection's addition (the original
never heard music). The CRT++ look, with trails that follow the right stick, is on by default and can be turned off
in the menu for the plain picture. A flash guard keeps the picture under the WCAG general flash threshold.

The VIC-20, Commodore 16 and other versions are not on this tile. In the museum, Psychedelia is the far wall of the
second room, played live.

## To check
- The default buttons above are from docs/lightsynth/LIGHTSYNTH.md's layout; all but the sticks, d-pad and Back can
  be rebound, and the launcher's older history card describes A and Y differently for Colourspace. Worth one look
  with a pad.
- {LT} "next preset bank" on Psychedelia: the notes give the bank key for Colourspace (Caps); what it does on the C64
  is not stated.
- Machines of the original release: Wikipedia's two articles list VIC-20, C16, ZX Spectrum, MSX and Amstrad CPC
  between them; which appeared in 1984 itself was not confirmed.
- The magazine of the type-in listing (Wikipedia: Popular Computing, December 1984 - probably Popular Computing
  Weekly) and its date against the commercial release.
- Whether the museum's wall should be mentioned here once the museum's text is settled.

## Sources
- src/catalogue.cpp (1984: "Wikipedia, Jeff Minter; the Lightsynth Collection").
- src/lightsynth/ls_tiles.cpp (the launcher's history card); docs/lightsynth/LIGHTSYNTH.md ("The 8-bit light
  synths", "The 8-bit instruments": controls, addresses, music modes, the flash guard); docs/lightsynth/README.md;
  tools/lightsynth/package_readme.txt (the pad layout); src/lightsynth/synth8_main.cpp (the menu's control rows).
- res/gamefiles.tsv (the disk image ships); docs/museum/MUSEUM.md section 5 (the second room's wall).
- Lightsynth\manuals\cst.txt (Jeff Minter's Colourspace ST readme, 1991: the "In the beginning" line);
  Lightsynth\manuals\csp.txt (his Colourspace manual: what Psychedelia was for).
- https://en.wikipedia.org/wiki/Psychedelia_(light_synthesizer) (origin, the quotation, the listing, ports, reviews).
- https://en.wikipedia.org/wiki/Jeff_Minter (1984; the list of light synthesisers).
- https://github.com/mwenge/psychedelia (the commented disassembly the notes rely on).
