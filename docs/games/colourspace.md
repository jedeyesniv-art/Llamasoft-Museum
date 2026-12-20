# Colourspace

- id: colourspace
- year: 1985
- machines: Atari 8-bit
- by: Jeff Minter (Llamasoft)

## Summary
The Atari 8-bit successor to Psychedelia: more lightforms, longer trails, finer screens, eighty presets

## Plaque
The Atari 8-bit successor to Psychedelia, from 1985. The same idea, a cursor that leaves mirrored, pulsing light,
with far more to play: lightforms, long trails, several screen modes, stroboscopics and eighty presets. Jeff Minter
compared the step up to that between a Mini and a Ferrari.

## About
Colourspace is Jeff Minter's second light synthesiser, written for the Atari 8-bit computers. Like Psychedelia it is
an instrument rather than a game: a joystick moves a point of light, fire paints, and the picture is mirrored,
pulsed and trailed according to the settings. The Atari's screen hardware and its large palette gave it much more
range. Its manual lists curved screens, reflections, interlace effects, stroboscopics, colour flows and
variable-resolution screens, with 80 presets and 16 lightforms the user can define.

The manual also says where the idea came from: rock concerts and their light shows. "What I wanted to do was make
the lightshow playable in much the same way as a musician plays his instrument." The first plan was a device to
drive stage lights and lasers; a home computer and a television were what could be afforded. Of the two programs he
wrote: "The difference between Psychedelia and Colourspace is as pronounced as the difference between a Mini and a
Ferrari."

The program starts in an automatic demonstration that runs through its presets. Colourspace ST followed on the
Atari ST in 1986, and Trip-A-Tron after that.

## How to play
There is nothing to win. Put some music on and paint to it.

- The program opens in its own demo. With music playing, this collection ends the demo for you and the music takes
  the stick; move the stick yourself to take over.
- Move the light and hold fire: the lightform grows from the cursor, mirrored by the symmetry. There are five
  symmetries and two dozen lightforms.
- The presets are whole instruments (banks of sixteen). Step through them first.
- The trail can be up to 64 steps long; the screen mode changes the size of the pixels from chunky to fine;
  explosion mode throws the light outward.
- The right stick bends the preset while held: Pulse, Slow-mo, Rush and Shrink. Let go and the preset returns.
- The original's full-screen stroboscopic effects are replaced here by a gentler pulse on the beat.

## Controls
- {LS}: move the light
- {RT}: paint (half pressed: pulses, faster as you squeeze; fully pressed: held)
- {RS} click: lock the paint on
- {RS}: push the live settings out from the preset - right Pulse, left Slow-mo, up Rush, down Shrink
- {LS} click: keep the present mix as the new neutral
- {LB} / {RB}: previous / next preset
- {LT}: next preset bank
- D-pad up / down: symmetry
- D-pad left / right: lightform
- {A}: surprise me (a random preset, symmetry and lightform)
- {B}: the strobe, softened to a pulse, while held
- {X}: explosion mode on / off
- {Y}: the screen mode
- {START}: music mode (full / pulse / off)
- {BACK}: the menu
- Keyboard: the PC keyboard is the Atari's (F2 / F3 / F4 are Option / Select / Start); F10 the menu, F11 fullscreen

## Versions
- **Atari 8-bit (1985), original** - the original disk on an emulated Atari 800 (the Atari800 emulator with Altirra's
  operating system, PAL), with this collection's pad layout, music modes, readouts and the CRT++ look.

## In this collection
The program is the Lightsynth Collection's colourspace.exe running "Colourspace A.atr" from the Antic Software
release (included; disk B, which holds the manual, is included too). The manual - Jeff Minter's own - can be read in
the launcher. No operating system file is needed: the emulator carries Altirra's.

The music modes are this collection's addition. The stroboscopic effects are disarmed for safety: four of the 80
presets failed a flash test as written, so the strobe's code is patched while the program runs and a beat pulse
stands in for it; a flash guard watches the finished picture. In the museum a recorded Colourspace runs round the
outer wall of the bend into the second room.

## To check
- The default buttons are from docs/lightsynth/LIGHTSYNTH.md and the package's readme; the launcher's older history
  card says "A strobes while held, Y changes the screen mode". Worth one look with a pad.
- The publisher and country of the 1985 release: our disk is Antic's (American) edition; whether Llamasoft sold its
  own edition in Britain first was not confirmed.
- "Two dozen lightforms" (the program has 24, by the notes) against the manual's "16 user-definable lightforms".
- The museum's use of it (a film on the bend's wall) may change with the overhaul.

## Sources
- src/catalogue.cpp (1985: "Wikipedia, Jeff Minter; the Lightsynth Collection").
- Lightsynth\manuals\csp.txt (Jeff Minter's manual, from Antic's disk B: the quotations, the feature list, the auto
  demo).
- src/lightsynth/ls_tiles.cpp (history card); docs/lightsynth/LIGHTSYNTH.md ("The 8-bit light synths" - the
  emulator, the flash work; "The 8-bit instruments" - controls and values); tools/lightsynth/package_readme.txt;
  src/lightsynth/synth8_main.cpp (the menu's control rows).
- res/gamefiles.tsv (both disks and the manual ship); docs/museum/MUSEUM.md section 5 (the bend's wall).
- https://en.wikipedia.org/wiki/Jeff_Minter ("Colourspace (Atari 8-bit, 1985), light synthesizer").
- https://github.com/mwenge/psychedelia (the commented disassembly the notes rely on).
