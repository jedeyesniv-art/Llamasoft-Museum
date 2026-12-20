# Lightshow

- id: lightshow
- year: 2026
- machines: PC
- by: the Lightsynth Collection (the light synthesisers are Jeff Minter's / Llamasoft's)

## Summary
All the light synthesisers at once, mixed live to your music like a television vision mixer

## Plaque
Every light synthesiser in the collection on one screen. They run out of sight, each playing itself to the music on
the PC, and the Lightshow cuts between them like a vision mixer, choosing its moments from the music. The pad adds
effects over the mix without stopping it.

## About
The Lightshow is not a Llamasoft program. It is this collection's own way of showing Jeff Minter's light
synthesisers together: Psychedelia, Colourspace, Colourspace ST, Trip-A-Tron, the Virtual Light Machine, VLM-2, Neon
and Neon Rev, from 1984 to Gridrunner Revolution. It first appeared in version 1.0 of the Lightsynth Collection in
November 2026.

One synthesiser is on air at a time, playing itself to whatever music the PC is playing; the next is already
running out of sight, warming up. A director listens to the music and chooses when and how to change: a drop brings
the next one in with a burst, a breakdown lets two play together for a while, the end of a phrase cuts, crossfades
or wipes on the beat. Each comes round before any repeats. A caption names what is on.

The viewer can play too. The left stick and triggers add effects over the whole mix - mirrored tiles, glow, echo
trails, pulses of light, jitter - and the right stick reaches into whichever synthesiser is on air and plays it in
its own way.

## How to play
Play some music, then start the show. After a few seconds of silence it asks for music.

- Nothing needs doing: it is a show. Each synthesiser stays about 40 seconds (a setting), longer if the music has not
  reached a good moment to change.
- {A} holds the one on screen for as long as you like; press it again and the show moves on at the next beat.
- Lean on the left stick and the triggers to add effects; let go and they spring back. {X} freezes them where they
  are.
- The right stick is each synthesiser's own touch: the four pushes on Psychedelia and Colourspace, the place of the
  light on Colourspace ST and Trip-A-Tron (or a starfield's flight), the VLM's interactor, VLM-2's joystick. While
  Neon is on air both sticks are its camera.
- {B} ends the show.

## Controls
- {LS} left / right: smaller (mirrored tiles, a kaleidoscope) / bigger
- {LS} up / down: glow / echo trails
- {RT}: pulses of light on the beat (by how far it is pressed)
- {LT}: jitter on the beat
- {RS}: the synthesiser on air's own touch
- {A}: hold this synthesiser on screen; again: move on
- {X}: freeze the effects as they are; again: let them go
- {B} / {BACK}: end the show
- Keyboard: arrows the left stick, E pulses, Q jitter, Space hold, F freeze, Esc or Backspace ends the show
- Mouse: a click ends the show

## Versions
- **PC (2026)** - the Lightsynth Collection's Lightshow, started from this launcher; it returns here when the show
  ends.

## In this collection
The show takes whichever synthesisers are ready. Psychedelia, both Colourspaces and Trip-A-Tron come with the
collection. The Virtual Light Machine, VLM-2 and Neon need the files described on their own pages (the Jaguar CD
VLM's file, the DVD-N501's firmware, the Xbox 360 dashboard file); Neon Rev needs your own Gridrunner Revolution on
Steam. Those not ready sit the show out.

Neon Rev in the show: Steam starts Gridrunner Revolution once as the show begins, behind the show, and it is closed
and its folder put back as it was when the show ends. If the game is already running, Neon Rev sits that show out.
Steam's overlay would draw into its picture; it can be turned off for the game in Steam.

The show needs Windows with Direct3D 11 (it captures each synthesiser's window on the graphics card); on a PC that
cannot do that, the tile says it cannot run. Each synthesiser in the show runs with no text, no menu and its own
settings, kept apart from the ones you use when you start it by itself. The safety measures of each (softened
strobes, the flash guard) apply in the show too; light synthesisers still flash and pulse, so take care if you are
sensitive to flashing light.

## To check
- That the VLM and VLM-2 sit the show out without their files: the docs say so outright only for Neon and Neon Rev
  (the others' tiles are greyed without their files; the show's behaviour was inferred).
- Whether the flash guard and softened strobes are active in showcase mode (they are part of each program; not
  confirmed for --showcase).
- Whether starting the show from this launcher should start Gridrunner Revolution through Steam without asking
  (NOTES.md notes that it does).
- Date: 28 November 2026 is the Lightsynth Collection's 1.0 by the catalogue; the show has had all eight
  synthesisers only since its 2.0.
- The keyboard keys are from the Lightsynth Collection's package readme, not checked in src/lightsynth/ls_show.cpp.
- The museum does not use the Lightshow as such; nothing is said about it here.

## Sources
- src/catalogue.cpp (2026-11-28: "the Lightsynth Collection 1.0").
- docs/lightsynth/LIGHTSYNTH.md ("The Lightshow": the director, the transitions, show_seconds, captions, the
  viewer's controls, each synth's own touch, showcase mode, Neon Rev as resident, the Direct3D 11 capture).
- tools/lightsynth/package_readme.txt ("In the Lightshow": the controls and keys; Neon Rev in the show);
  docs/lightsynth/README.md (the feature list; the requirements; the flash note).
- src/lightsynth/ls_tiles.cpp (history card; --lightshow); NOTES.md "The Lightsynth Collection folded in" (hosted by
  lightsynth.exe, quits back; Neon Rev starts Gridrunner Revolution).
- tools/gamefiles.py (which synthesisers' files are bring-your-own).
