# Neon

- id: neon
- year: 2005
- machines: Xbox 360
- by: Jeff Minter and Ivan Zorzin (Llamasoft) for Microsoft

## Summary
The Xbox 360's built-in music visualiser: a light synthesiser up to four people can play

## Plaque
The music visualiser built into the Xbox 360, by Jeff Minter and Ivan Zorzin, 2005. Left alone it follows the
music; pick up a controller and it becomes an instrument, with up to four players steering its layers. Its engine
went on to drive Space Giraffe and Gridrunner Revolution.

## About
Neon is the light synthesiser inside the original Xbox 360: play music on the console and it fills the screen with
layered, feedback-driven light that moves with the sound. It was written by Jeff Minter ("Yak") and Ivan Zorzin
("Giles") on a graphics engine first meant for Unity, a GameCube game cancelled in 2004, and shipped with the
console in 2005. It is sometimes counted as the third Virtual Light Machine.

Jeff Minter's own manual for it draws the line he had drawn since Psychedelia: "What distinguishes a lightsynth
from a visualiser is interactivity." Running by itself, Neon is "just what it does when it's not being used, just
like the attract mode of a game. Neon is there to be *used*". The first controller chooses effects from a matrix
with the d-pad and moves the camera with the sticks; the other three controllers each play layers of the effect, so
that four people can put on a show together.

Because it came with every console, Neon was seen by far more people than any Llamasoft program before it. Its
engine was used again in Space Giraffe and, in a later form for the PC, in Gridrunner Revolution (see Neon Rev).

## How to play
Play music on the PC first, or drop music files on Neon's window.

- Left alone, Neon changes effect by itself. Choose one with the d-pad and it stops changing: you are now in charge
  of when the picture changes. Left / right moves along a row of the matrix, up / down between rows (banks).
- The sticks are the camera: the left zooms and rolls, the right tumbles and spins the scene. Let go and the camera
  squares itself up again.
- Hold {A} or {B} for the effect's ramps.
- Hold {LB} and your d-pad and sticks play the second controller's part - the layers of the effect - so one pad can
  reach what a second player would.
- The manual in the launcher is Jeff Minter's guide to all of it; it is worth reading with the program running.

## Controls
- D-pad left / right: previous / next preset
- D-pad up / down: bank
- {LS}: zoom (up / down) and roll
- {RS}: tumble and spin
- {A} / {B} held: effect ramps
- {LB} held: play controller 2's part with the d-pad and sticks
- {START}: reset the layers
- {BACK}: the menu
- Keyboard: arrows the d-pad, W A S D the left stick, I J K L the right stick, Space / B / X / Y the four buttons,
  Q / E the bumpers, Enter Start; Esc the menu, F11 fullscreen
- Mouse: drop music files on the window to play them

## Versions
- **Xbox 360 (2005), native** - Neon's own code, statically recompiled for the PC and drawn by a renderer written for
  this purpose, listening to the PC's sound, at the screen's resolution and 60 frames a second.

## In this collection
YOU SUPPLY ONE FILE. Neon is part of the Xbox 360's dashboard, which is Microsoft's and is not included. It needs
dash.xex of the "Blades" dashboard, version 2.0.1888. The Internet Archive has it
(archive.org/details/xbox360dashboardxexformat, "Xbox 360 Dashboard.zip"): drop the zip, or just its
Dashboards\Blades\dash.xex, on the launcher's window. Only the part Neon needs is kept (neon_core.xex, 1.3 MB). Until
then the tile says "dashboard file needed" and the Lightshow plays without Neon.

The program is the Lightsynth Collection's neon.exe: Neon's PowerPC code recompiled to run directly on the PC, with
no emulated Xbox 360 graphics. All 100 presets were checked against the earlier emulated build. It needs a
Direct3D 12 graphics card. Your pad is controller 1; there is no way yet to plug in the other three players, but
holding {LB} reaches controller 2's part. The master volume applies to music files Neon plays itself.

The manual in the launcher is Jeff Minter's Xbox 360 guide from minotaurproject.co.uk, as text without its pictures.
In the museum Neon is the void: the visitor stands inside its picture.

## To check
- Date: the catalogue uses 22 November 2005, the Xbox 360's North American launch. Wikipedia's Psychedelia article
  gives Neon as 2004.
- "Sometimes counted as the third Virtual Light Machine": Wikipedia's Jeff Minter page lists Neon as "also known as
  VLM-3"; its VLM article says VLM-3 was the basis of Unity, later upgraded into Neon. Jeff Minter's own account was
  not found.
- "For Microsoft" in the by-line, and Ivan Zorzin's credit: from Wikipedia's Neon article (a stub flagged for
  citations).
- "Seen by far more people than any Llamasoft program before it" is an inference from its being in every console,
  not a sourced claim; cut it if unwanted.
- The readout: the package's readme says F1 shows it, the older history card says Back; the menu has a readout
  setting. Not confirmed which key works in this build.
- Whether more than one pad can play here (the notes describe only controller 1 and the {LB} hand-over).
- The master volume note: taken from src/launcher.cpp passing --neon_audio_volume; what exactly it turns down was
  not checked.

## Sources
- src/catalogue.cpp (2005-11-22: "Wikipedia, Xbox 360 (launch)").
- Lightsynth\manuals\neon.txt (Jeff Minter's Xbox 360 manual, from minotaurproject.co.uk/x360manual.php: the
  quotations, the matrix, the four controllers).
- src/lightsynth/neon/CLAUDE.md ("Controls", "The collection's settings menu"); src/lightsynth/neon/src/neon_menu.cpp
  (the menu's control rows).
- docs/lightsynth/LIGHTSYNTH.md (the dashboard file, the drop and --neon_install, the native build);
  docs/lightsynth/README.md (dash.xex 2.0.1888, the Internet Archive item, the 100 presets, Direct3D 12);
  tools/lightsynth/package_readme.txt.
- src/lightsynth/ls_tiles.cpp (history card; "dashboard file needed"); src/launcher.cpp (the drop, the volume).
- tools/gamefiles.py and res/gamefiles.tsv (dash.xex / neon_core.xex: class "bios", bring your own).
- docs/museum/MUSEUM.md section 9 (the void).
- https://en.wikipedia.org/wiki/Neon_(light_synthesizer) (Minter and Zorzin, Unity's engine, four gamepads, Space
  Giraffe and Gridrunner Revolution).
- https://en.wikipedia.org/wiki/Jeff_Minter (Neon, Xbox 360, 2005; Unity cancelled December 2004).
- https://en.wikipedia.org/wiki/Virtual_Light_Machine (VLM-3, Unity and Neon).
