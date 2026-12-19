# Trip-A-Tron

- id: trip_a_tron
- year: 1988
- machines: Atari ST
- by: Jeff Minter (Llamasoft)

## Summary
Llamasoft's large Atari ST light synthesiser, with its own language, KML, for writing light shows

## Plaque
Jeff Minter's large light synthesiser for the Atari ST, 1988. Patterns, starfields and laser figures are played
from the mouse and keyboard, and a built-in language, KML, lets the user write whole light shows. Its manual
insists it is "a synthesiser, not a sound-to-light program": the player performs it.

## About
Trip-A-Tron is the third of Jeff Minter's light synthesisers and much the largest of the early ones. The mouse moves
a light source and the button paints; the keyboard chooses among palettes, symmetries and pattern effects. Around
that sit a Control Panel of tools - waveform and oscillator editors, a starfield designer, a sequencer, picture
loaders, MIDI links between machines - and KML, a scripting language whose programs are tied to keys. The demos
supplied with it are KML programs: lasers, starfields and animated patterns started from the keyboard.

It was written for the Atari ST and published by Llamasoft in 1988; an Amiga version by Andy Fowler followed in
1990. The interface carries Llamasoft's humour: the MIDI screen is left by clicking "Naff Off". The manual is firm
about what the program is: "Trip-a-Tron is a synthesiser, not a sound-to-light program." It did not listen to music;
the user played it while music played. A VHS of music by Adrian Wagner, "Merak", used graphics made with it.

In Jeff Minter's own words Colourspace ST "is the direct ancestor of TRIP-A-TRON". The Virtual Light Machine, the
first of his light synthesisers to listen to music by itself, came next.

## How to play
There is nothing to win, and a great deal to explore. A first minute:

- The program opens on its title; a press takes you to performing. Move the light and hold paint.
- Change the palette, then the pattern effect, then the symmetry, one at a time, to see what each does.
- {B} steps through the demo's number-row programs: in one demo these are palettes, in the other lasers. {LT} loads
  the other demo.
- The right stick places the light on a circle about the centre and draws spirograph figures; in a starfield it
  flies the stars.
- {START} turns on the music modes. In the full mode the collection composes scenes for it in its own KML - lasers,
  ribbons, starfields, patterns - following the music's shape, and now and then plays one of Jeff Minter's own
  lasers or starfields from his demo disk.
- {Y} opens the Control Panel, where the tools are. The manual explains every icon; {B} leaves a tool screen.

## Controls
Performing:
- {LS}: move the light
- {RT}: paint (the further pressed, the denser)
- {RS} click: lock the paint on
- {RS}: place the light (spirograph); in a starfield, fly it
- {LB} / {RB}: tap for the previous / next palette; hold for the effect wheel / the symmetry wheel
- D-pad left / right: pattern effect
- D-pad up: next symmetry
- {A}: surprise me (a random palette, effect or symmetry)
- {B}: the demo's number-row programs in turn
- {X}: stop the patterns
- {Y}: tap for the Control Panel; hold for the plot stages
- {LT}: load the other demo
- {LS} click (held): the right mouse button
- {START}: music mode (off / pulse / full)
- {BACK}: the menu

In the Control Panel and its tools:
- {LS} / {RS}: the mouse pointer
- D-pad: step between icons; nudge the pointer on a tool screen
- {A} / {RT}: left mouse button
- {X} / {LT}: right mouse button
- {LB}: slow pointer
- {B}: back to the Control Panel
- Keyboard: the PC keyboard is the ST's; F9 the CRT look, F11 fullscreen, F12 music mode

## Versions
- **Atari ST (1988), original** - the original program on the collection's own Atari ST machine, with a pad layout,
  music modes that compose in KML, save states and a CRT look.

## In this collection
The program is the Lightsynth Collection's tripatron.exe: Trip-A-Tron's own code on a small Atari ST machine (a
68000 core with our stand-ins for TOS and GEM). The original's installer (TRIP1.TOS, included) is run unseen the
first time and the installed program kept in the user's data. The manual, typed up by James "Piku" Grimwood in 2003,
can be read in the launcher; a PDF of it is in the game files.

Added here: the pad layout, the music modes (Trip-A-Tron never reacted to sound), save states. Changed for safety:
choosing a palette can start background flashes, one of them an endless strobe; while performing these are calmed
to slow pulses or a dim glow (a setting). In the museum Trip-A-Tron plays in the sky outside the bedroom window, and
its disk can be played on the bedroom's Atari ST.

The Amiga version is not included.

## To check
- From the launcher's history card, with no source found: "two disks and a 145-page manual in an A5 binder"; the
  advert's wording ("not a sound to light program", an "interactive link between the ST and their imaginations");
  "It became shareware in 1992"; KML "of 120 commands" (the notes count 114 in the program). Wikipedia says only that
  it was released as shareware and that registering brought a ring-bound manual.
- Release year: 1988 by Wikipedia's Trip-a-Tron article and our catalogue; Wikipedia's Psychedelia article says 1987.
- "the manual on F1" in the history card: from the older Llamasoft on the ST build; not confirmed for this program.
- {X} "stops the patterns" (package readme) - the code notes say only that X presses Space.
- What KML stands for (Wikipedia: "supposedly 'Keyboard Macro Language'").

## Sources
- src/catalogue.cpp (1988: "Wikipedia, Trip-a-Tron").
- src/lightsynth/tripatron/CLAUDE.md (the machine, the installer, the pad in src/tripatron.cpp, the calm background,
  the music modes and KML composer, save states).
- Lightsynth\manuals\trip.txt (the manual, typed up by James "Piku" Grimwood, 2003: the "synthesiser, not a
  sound-to-light program" line, the MIDI screen and "Naff Off").
- Lightsynth\manuals\cst.txt (Jeff Minter's Colourspace ST readme: "the direct ancestor of TRIP-A-TRON").
- src/lightsynth/ls_tiles.cpp (history card; program and arguments); tools/lightsynth/package_readme.txt;
  docs/lightsynth/README.md.
- res/gamefiles.tsv (the installer and manuals ship); docs/museum/MUSEUM.md section 6 (the sky, the disks).
- https://en.wikipedia.org/wiki/Trip-a-Tron (1988, Atari ST, the Amiga port by Andy Fowler in 1990, shareware, KML,
  the Merak video's credit from Discogs).
