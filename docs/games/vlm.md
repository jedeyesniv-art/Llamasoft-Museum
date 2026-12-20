# Virtual Light Machine

- id: vlm
- year: 1995
- machines: Atari Jaguar CD
- by: Jeff Minter (Llamasoft) for Atari

## Summary
The Jaguar CD's built-in light synthesiser: the first of Jeff Minter's that listens to the music itself

## Plaque
Built into the Atari Jaguar CD: put in a music CD and the Virtual Light Machine turned it into light. The Jaguar
analysed the sound and drew one of 81 effects that moved with it. It was the first of Jeff Minter's light
synthesisers to listen to music by itself, and it can still be steered by hand.

## About
The Virtual Light Machine - VLM-1 - is the light synthesiser in the Atari Jaguar CD's built-in CD player. When an
audio CD played, the Jaguar's sound processor ran a Fourier transform on the music and its graphics processor drew
an effect that followed the bass, the beats and the spectrum. The effects are laid out as nine banks of nine, chosen
on the Jaguar pad's number keypad; they have no names, only a bank and effect number. A tenth bank, the one behind
the machine's start-up screen, is hidden in the program.

Earlier light synthesisers from Llamasoft - Psychedelia, Colourspace, Trip-A-Tron - made no use of sound: the player
watched or listened and performed. The VLM listens by itself, which made it something that could be left running as
well as played. Playing it is still possible: in "VLM mode" the pad steers a point inside the effect, and three
buttons trigger its envelopes by hand.

A prototype, VLM-0, had been shown at concerts and raves before it; VLM-2 followed in Nuon DVD players in 2000, and
the line led to Neon on the Xbox 360.

## How to play
Play music on the PC first: in silence the VLM draws nothing.

- Left to itself it changes effect now and then (every 60 seconds by default, never while the music is silent).
- Choose effects yourself with the d-pad: left / right through a bank's nine effects, up / down between banks.
- Push the left stick to steer the effect. The first touch switches the VLM into its VLM mode; about half of the
  effects follow the stick.
- {A}, {B} and {X} are the Jaguar's A, B and C: each triggers one of the effect's envelopes, as a beat would.
- The right stick plays the CRT++ trails laid over the picture (this collection's look, not part of the VLM).

## Controls
- D-pad left / right: previous / next effect
- D-pad up / down: bank
- {LS}: steer the effect (the VLM's own interactor; the first touch turns VLM mode on)
- {RS}: the CRT++ trails - right Pulse, left Slow-mo, up Rush, down Shrink
- {A} / {B} / {X}: the Jaguar's A / B / C (envelope triggers)
- {Y}: a random effect
- {LB} / {RB}: previous / next effect
- {START}: automatic changes on / off
- {BACK}: the menu
- Keyboard: arrows effect and bank, R random, Z X C the Jaguar's A B C, the number row with - and = the Jaguar's
  keypad (- is *, = is #: hold *, press the bank's digit, then the effect's); Esc the menu, F11 fullscreen

## Versions
- **Atari Jaguar CD (1995), native** - the VLM rebuilt as a PC program: every frame the same as the Jaguar's, checked
  against an emulated Jaguar, listening to the PC's sound in place of the CD, and widened to fill the screen.

## In this collection
The program is the Lightsynth Collection's vlm.exe. There is no emulator in it: each part of the VLM's graphics and
sound code was rebuilt and compared with an emulated Jaguar frame by frame over all 90 effects. It reads the VLM's
data from VirtualLightMachine.jag - mwenge's build of the Jaguar CD's boot ROM from his reconstructed source. That
file is firmware and is not included: put it in the Game Files folder (the tile says so until it is there).

Added here: widescreen (the canvas made wider around the same coordinates; a setting turns it off), names for the
effects (ours, the original has none), automatic changes on a timer or on the beat, the CRT++ look. Left out of
automatic and random choice: the hidden bank 10 (it shows the Jaguar logo over every effect), bank 9 (nearly black
in our build; why is not known) and six other mostly black effects. The d-pad still reaches them all. Not done:
the VLM's edit mode.

The VLM also appears behind the game in the Tempest 2500 tile, and in the museum's Tempest Zone, where the visitor
walks inside its picture.

## To check
- Year: the catalogue has 1995 (the Jaguar CD's release, Wikipedia's Atari Jaguar CD article); Wikipedia's Jeff
  Minter list gives the VLM as "Atari Jaguar, 1994", and its Virtual Light Machine article says it was "developed
  ... in 1990" (the VLM-0 prototype, presumably).
- Who wrote the sound analysis: the code notes call the DSP's FFT "Ian's FFT" (ians.s). The person's full name and
  credit were not confirmed.
- Whether VirtualLightMachine.jag is to be shipped: the Lightsynth Collection's own release includes it;
  tools/gamefiles.py here classes it as bring-your-own firmware ("the Jaguar CD's VLM (Atari's)").
- The keyboard's Space key (listed among the keys in the notes; its action is not stated there).
- Bank 9 being dark: a fault of our build or true of the real machine - unknown, by the notes.
- "81 effects" against the hidden tenth bank (90 in the program).

## Sources
- src/catalogue.cpp (1995: "Wikipedia, Atari Jaguar CD (1995)").
- docs/lightsynth/LIGHTSYNTH.md ("Virtual Light Machine (vlm.exe)": the cartridge file, audio in, effects and
  banks, names, controls, auto change, widescreen, the checks); src/lightsynth/vlm_menu.cpp (the menu's control
  rows and bindable actions).
- src/lightsynth/ls_tiles.cpp (history card; the file it needs); tools/lightsynth/package_readme.txt;
  docs/lightsynth/README.md.
- tools/gamefiles.py and res/gamefiles.tsv (VirtualLightMachine.jag: class "bios", bring your own).
- docs/museum/MUSEUM.md section 7 (the Tempest Zone).
- https://en.wikipedia.org/wiki/Virtual_Light_Machine (VLM-0, VLM-1, VLM-2; what it does with an audio CD).
- https://en.wikipedia.org/wiki/Jeff_Minter (VLM-1 for the Jaguar CD; the later VLM-2 and Neon).
- https://github.com/mwenge/vlm (the reconstructed source and the .jag build).
