# Colourspace ST

- id: colourspace_st
- year: 1986
- machines: Atari ST
- by: Jeff Minter (Llamasoft)

## Summary
Colourspace on the Atari ST: the mouse moves the light, the button paints; shareware since 1991

## Plaque
Colourspace for the Atari ST, 1986: by its own readme one of the first ST products, and Jeff Minter's first 68000
program. The mouse moves the light and the button paints. Llamasoft released it as shareware in 1991, partly as an
advertisement for its successor, Trip-A-Tron.

## About
Colourspace ST is the first Atari ST form of Jeff Minter's light synthesiser. The mouse moves a point of light and
the left button paints with it; the picture is mirrored by one of several symmetries, drawn in a chosen pattern
shape and coloured by a chosen palette. It has a starfield, strobes, and twenty presets on the function and number
keys, some of which use NeoChrome pictures as foregrounds and backdrops.

Its readme, written by Jeff Minter in August 1991 for the shareware release, places it in the family: "In the
beginning was PSYCHEDELIA on the C64, which begat COLOURSPACE on the 8-bit Atari, which led to this version,
COLOURSPACE ST, which is the direct ancestor of TRIP-A-TRON". It says the program was "one of the first ST products,
appearing in 1986", and that it was his first 68000 code, written when "there were no guru-books" to learn from.

The readme also explains why it was given away. A lightsynth is hard to describe to someone who has not seen one,
and screenshots do not show how it moves; a free Colourspace could show people what the larger Trip-A-Tron was.
Registering cost five pounds and brought a printed manual and a newsletter.

## How to play
There is nothing to win. Put some music on and paint to it.

- Move the light and hold the paint button. The light paints only while it moves.
- Step through the presets first: each is a complete set-up. A few put a picture in front of the light.
- Change one thing at a time to learn it: the symmetry (how the picture is mirrored), the shape, the palette.
- The right stick places the light directly, in a circle about the centre, which draws spirograph figures.
- The music the PC plays can perform it: in the full music mode it moves the light and chooses presets, palettes
  and symmetries at the music's turns. Take the stick and you are in charge again.

## Controls
- {LS}: move the light
- {RT}: paint
- {RS} click: lock the paint on
- {RS}: place the light
- {LB} / {RB}: previous / next preset
- D-pad up / down: symmetry
- D-pad left / right: shape
- {A}: surprise me (a preset, then a symmetry and shape)
- {B}: a strobe (softened to a glow)
- {X}: the extra symmetry
- {Y}: the next palette
- {LT}: the picture in front on / off
- {LS} click: the starfield
- {START}: music mode
- {BACK}: the menu
- Keyboard: the PC keyboard is the ST's (the keys of its readme; the menu lists them); F11 fullscreen

## Versions
- **Atari ST (1986; the 1991 shareware disk), original** - the shareware disk on the collection's own Atari ST
  machine, with a pad layout, music modes and softened strobes.

## In this collection
The program is YAK.PRG from the 1991 shareware disk (colour_space_llamasoft.msa, included), run by tripatron.exe -
the Lightsynth Collection's small Atari ST machine, the same one that runs Trip-A-Tron - at the ST's own speed. Its
readme (SPACE.TXT, Jeff Minter's) is the manual shown in the launcher.

Changed for safety: the program's strobes turn the background white up to ten times a second; here the background
is calmed to a glow and a flash guard watches the picture. The music modes and the pad layout are this collection's
additions. In the museum the disk can be played on the Atari ST in the bedroom.

## To check
- {X} and {LT}: the package's readme says "X extra symmetry ... LT the picture on / off"; the code notes name only
  the ST keys they press (W and [). Worth one look with a pad.
- Whether the 1986 release and the 1991 shareware disk are the same version of the program.
- "Six symmetries, eight pattern shapes, nine palettes" (the launcher's history card) - not checked against the
  readme's key list.
- Whether the registered manual (the printed one the readme promises) survives anywhere; we have only the readme.

## Sources
- src/catalogue.cpp (1986: "its readme: one of the first ST products, 1986").
- Lightsynth\manuals\cst.txt (SPACE.TXT, signed "Y a K 14/8/1991": the quotations, the shareware terms, the presets).
- src/lightsynth/tripatron/CLAUDE.md (how it runs, the pad in src/cspace.cpp, the strobes and flash guard, the music).
- src/lightsynth/ls_tiles.cpp (history card; the tile's program and arguments); tools/lightsynth/package_readme.txt
  (the pad layout in words); docs/lightsynth/README.md.
- res/gamefiles.tsv (the disk and the readme ship); docs/museum/MUSEUM.md section 6 (the bedroom's ST disks).
