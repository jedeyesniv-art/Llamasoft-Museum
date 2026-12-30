# VLM-2

- id: vlm2
- year: 2000
- machines: Nuon DVD players
- by: Jeff Minter for VM Labs

## Summary
The second Virtual Light Machine, built into Nuon DVD players; here with its effects as the players had them

## Plaque
The Virtual Light Machine's successor, written by Jeff Minter for VM Labs' Nuon, a media processor built into some
DVD players from 2000. A music CD in the player became light: 152 effects. Long out of reach, it runs
here from the newest version known: the RCA DRC480N's, of 2002.

## About
VLM-2 is the light synthesiser of the Nuon, VM Labs' media processor, which was built into a small number of DVD
players. As on the Jaguar CD, playing a music CD started it: the player analysed the sound and drew effects that
moved with the spectrum and the beats - feedback, flowing lines, discs and warps. The remote chose the effect, and
on players with a controller port a joystick could play it. Jeff Minter wrote it alongside Tempest 3000 for the same
system.

It was never sold by itself, and it differed from player to player: Wikipedia records that Toshiba's player had
only eight effects and that Samsung's DVD-N501 had the most. The N501's firmware holds 152. Because it existed only
inside those players, it was for years the least reachable of Llamasoft's light synthesisers. MoparStephen's
VLM2-Nuon project recovered it from the N501's firmware and documented how it works; the version here was built
from that research. A later one, in RCA's DRC480N (2002), came to light in
December 2026 thanks to Kitrinx, cubanismo and MoparStephen of TheHelper Discord: the
same 152 effects, some retuned, drawn at twice the size each way.

VLM-2 sits between the Jaguar's Virtual Light Machine (1995) and Neon on the Xbox 360 (2005).

## How to play
Play music on the PC first, then start it.

- Step through the effects with the d-pad: left / right one at a time, up / down ten at a time. {Y} picks one at
  random.
- Push either stick. They are VLM-2's one joystick, and nearly every effect answers it: some turn, some bend, some
  move their centre. Both sticks add together, so pushing both the same way reaches further.
- {A} cycles the automatic changes: off, by the music (VLM-2's own way), or on a timer.
- {X} cycles VLM-2's beat detection settings; try them if an effect seems deaf to the rhythm.
- {B} switches between the remastered picture and the Nuon's own small, slower one, to compare.

## Controls
- D-pad left / right: previous / next effect
- D-pad up / down: ten effects on / back
- {LS} and {RS}: VLM-2's joystick (the two add together)
- {LB} / {RB}: previous / next effect
- {Y}: a random effect
- {A} / {START}: automatic changes (off / music / timer)
- {X}: beat detection
- {B}: remaster on / off
- {BACK}: the menu
- Keyboard: arrows effect, R or Space random, A or Enter automatic changes, B beat detection, H remaster, F 60 / 20
  pictures a second, W widescreen, D trails, Esc the menu, F11 fullscreen

## Versions
- **RCA DRC480N (2002), native, remastered** - VLM-2 rebuilt as a PC program from what the players' firmware does, then
  drawn again at the screen's resolution, 60 pictures a second and widescreen. A switch in the menu gives the Nuon's
  own picture: 352 x 240, 20 or 30 a second, 4:3.
- **Samsung DVD-N501 (2000)** - an extra, for those who have that player's firmware update (below): 176 x 120.

## In this collection
It is ready to run. A small file, vlm2.dat, holds VLM-2's own data from the RCA DRC480N: the effects, their colours,
textures and shapes, and none of the player's software.

To see Samsung's version too, download the DVD-N501's firmware update, nuon.zip, from
www.nuon-dome.com/n501firmware.html and drop it on the launcher's window (no need to unzip it), or put it in the Game
Files folder. Then choose it in VLM-2's menu: Effects > VLM-2 from. It takes effect the next time VLM-2 starts.

The program is the Lightsynth Collection's vlm2.exe. It draws the effects with a renderer written from what the
firmware computes, checked frame for frame against the N501's firmware running in a Nuon emulator (all 152 effects
identical at that player's resolution). The remaster
then replays each frame's drawing at high resolution on the graphics card (Direct3D 12; without it, on the processor
at up to 1080 rows). It listens to whatever the PC is playing. The effects have no names yet, only numbers. There
is no CRT look: the effects are trails already.

In the museum VLM-2 lines the tunnel on the way down from the Tempest Zone.

## To check
- Year: 2000 is the Nuon's (Wikipedia; the catalogue's source). The DVD-N501 itself and its 152-effect firmware are
  later than the first players; its date was not confirmed.
- "Long out of reach": the Lightsynth Collection's README says a dump "has only just been recovered" by MoparStephen;
  no date or independent source for that was found.
- Which players allowed the joystick: Wikipedia says the interactive mode is "only available on Nuon players with
  attached joysticks".
- The effect count on the N501: 152 by our notes, "about 150" by Wikipedia.
- Credit wording for MoparStephen in res/credits.txt should match this page.

## Sources
- src/catalogue.cpp (2000: "Wikipedia, Nuon (2000); the Lightsynth Collection").
- docs/lightsynth/LIGHTSYNTH.md ("VLM-2 (Nuon, 2000)": the firmware, the renderer and its checks, the remaster, the
  menu and controls in vlm2_menu.h, the firmware search and --install); src/lightsynth/vlm2_menu.cpp (the menu's
  control rows).
- src/lightsynth/ls_tiles.cpp (history card; the drop); src/launcher.cpp
  (the drop message); tools/lightsynth/package_readme.txt; docs/lightsynth/README.md (MoparStephen's recovery).
- tools/gamefiles.py and res/gamefiles.tsv (vlm2.dat: shipped, made by
  tools/lightsynth/vlm2_data.py; nuon.zip: class "bios", bring your own).
- docs/museum/MUSEUM.md sections 7 and 8 (the VLM-2 tunnel).
- https://en.wikipedia.org/wiki/Virtual_Light_Machine (VLM-2 in Nuon players; the differences between players).
- https://en.wikipedia.org/wiki/Jeff_Minter (Tempest 3000 and the second VLM for the Nuon; "VLM-2 (Nuon DVD, 2000)").
- https://github.com/MoparStephen/VLM2-Nuon (the firmware research; named in the repo's docs, not read for this page).
