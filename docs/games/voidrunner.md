# Voidrunner

- id: voidrunner
- year: 1987
- machines: C16, C64
- by: Jeff Minter (Llamasoft); published by Mastertronic

## Summary
The third Gridrunner: four ships fly as one formation, and a hit on any of them is a hit on all

## Plaque
Gridrunner's second sequel, written for the little Commodore 16 and published by Mastertronic in 1987. The player
flies four ships at once, each firing; in later waves the formation mirrors or reverses its own movements. A sweeping
zapper line threatens the lead ship. It was among Jeff Minter's last 8-bit games.

## About
Voidrunner continues the series that began with Gridrunner and Matrix, though little of the grid remains. It is a
single-screen shooter in which the player commands a formation of four ships: a green master ship and three drones.
All four fire, but together they make a larger target, and one hit destroys the formation. In the early waves the
ships fly in a cluster; later the formation changes, so that some ships mirror the master's movement or fly the
other way.

The enemies recall the older games and add to them: segmented droids that bounce round the screen, heads that leave
a pod when shot as Gridrunner's did, lasers, bombs, and camels and goats that are worth many points but punish the
player who shoots them. A vertical zapper line sweeps the screen and now and then pulses; the master ship must not be
on it when it does.

mwenge, who disassembled it, notes that it was written for the Commodore 16 and "takes advantage of the extra colors
available to the C16". The Commodore 64 version followed the same year; conversions for the ZX Spectrum and MSX were
made by others. All came out on Mastertronic's M.A.D. label.

## How to play
- Clear each wave of its aliens to go on to the next. Each wave is announced by name before it begins.
- You are all four ships. Watch where the drones are, not only the green ship: any one hit costs a life.
- When the formation is mirrored, half your ships move against the stick. Slow down.
- Keep the green ship off the zapper's line when it pulses.
- Do not shoot the camels and goats.

## Controls
- {LS}: fly the formation - the further the push, the faster, up to the game's own speed (enhanced)
- d-pad: fly the formation, a step at a time
- {A} (also {B}, {X}, {RB}, {RT}): fire; on the title, starts the game
- Enhanced: {A} again during a wave's introduction skips to the play
- {START}: the F1 key
- {BACK}: our menu (the game pauses)
- Keyboard: the machine's own keys reach the game; Esc opens our menu, F11 switches full screen

## Versions
- **C16 (1987), enhanced** - the original program on our own Commodore 16: ships, shots and enemies glide, the enemies
  move at a steady speed, the stick flies the formation directly, the background's racing dots are slowed, and the
  long wave introductions can be skipped.
- **C16 (1987), original** - the same version with Enhanced mode switched off in its menu: the game as it was.
- **C64 (1987), enhanced** - the C64 version on our own Commodore 64, with the same treatment and its laser line drawn
  smoothly.
- **C64 (1987), original** - the same version with Enhanced mode switched off in its menu: the game as it was.

## In this collection
- The game came into this collection with the Gridrunner Collection, and the series filter lists it under Gridrunner.
- The C16 file is the same program as mwenge's original and as the copy in Llamasoft's own 1996 emulator set. The C64
  version is taken from a tape image; the 1996 set's C64 copy carries a cracker's introduction and is not used.
- The C64 version is PAL only: on an NTSC machine its colour bars blink, because the once-a-frame work runs every
  other frame. The C16 version runs on either.
- In the original the formation steps a cell at uneven intervals and answers the stick up to three frames late. The
  enhanced versions keep the game's top speed and its own steps but let the stick set the pace ("direct" ship
  control; it can be set back to the original in the menu).
- Not included: the ZX Spectrum and MSX conversions (the owner tried both and removed them).

## To check
- Versions: the "original" lines were corrected after the draft - the tile offers only our own machine's
  version, and "original" is its Enhanced mode switched off (the emulated copy is not on the tile). What stays
  on with Enhanced off (pad buttons, bug fixes) should be confirmed per game.
- The description of the formations, the enemies, the zapper and the camels and goats comes from Mastertronic's
  instructions for the ZX Spectrum version; that the C16 and C64 games match in every point was not checked. The same
  sheet gives thirty waves, the first sixteen selectable at the start, and five lives rising to nine: not stated
  above for that reason.
- How a starting wave is chosen on the C16 / C64 title, and whether {START} (F1) does anything there.
- "Among Jeff Minter's last 8-bit games" follows a retrospective blog post; "written for the Commodore 16" first is
  mwenge's reading (and the comment in src/games8.cpp: "the original the C64 one converts").
- A search result says Computer Gamer gave the C16 version a gold medal: not read, not stated.
- Where the C64 tape image came from is not recorded in the notes read.
- Whether the keyboard alone can play (the joystick is the pad).

## Sources
- src/catalogue.cpp (years, series), src/games8.cpp (versions, files, PAL only, NativePilot, Skip, NativeSlowable),
  src/launcher.cpp (the maker line)
- src/retro8_main.cpp (ReadPad: the pilot and the d-pad; the "Skip intros (A)" setting)
- docs/gridrunner/GRIDRUNNER.md, docs/gridrunner/NOTES.md ("Native Voidrunner C64", "DIRECT ship control", "Skip
  intros", "Native Voidrunner C16")
- NOTES.md: "The Gridrunner Collection folded in", "The Retro Gamer 12 coverdisc"
- reference/voidrunner/README.md and src/voidrunner.asm (mwenge's disassembly: the title's and levels' text)
- https://spectrumcomputing.co.uk/pub/sinclair/games-info/v/Voidrunner.txt (Mastertronic's instructions, Spectrum
  version: the ships, the enemies, the zapper)
- https://github.com/mwenge/llamaSource (mwenge's description)
- https://frgcb.blogspot.com/2018/07/voidrunner-mastertronic-1987.html (versions, converters, the label)
- https://en.wikipedia.org/wiki/Jeff_Minter (the list of games: 1987)
