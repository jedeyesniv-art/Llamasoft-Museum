# Neon Rev

- id: neon_rev
- year: 2009
- machines: PC (inside Gridrunner Revolution)
- by: Llamasoft (the scenes, in Gridrunner Revolution); shown alone by the Lightsynth Collection's mod

## Summary
Gridrunner Revolution's own Neon scenes, shown alone as a light synthesiser inside your copy of the game

## Plaque
Gridrunner Revolution runs on a later form of Neon and carries 113 Neon scenes of its own, seen until now only
behind the game. Neon Rev is the Lightsynth Collection's mod that shows them alone, following your music, inside your
own copy of the game. Nothing of the game is included.

## About
Neon Rev is not a Llamasoft release. It is a view of something inside one. Gridrunner Revolution, Llamasoft's PC
shooter, was built on Neon - the Xbox 360's light synthesiser, grown into a game engine - and its backgrounds are
Neon scenes made for it: 113 of them, layered feedback, ribbons, tunnels and plasma, in a style of their own. In the
game they are only ever glimpsed behind the play.

The Lightsynth Collection's mod sets the game aside and shows those scenes alone, as a light synthesiser. They
follow whatever music the PC is playing, and the pad plays them much as a pad played Neon on the Xbox 360: the
scenes' 3D parts - shapes, cards and tubes - can be turned, brought nearer and stretched, and the view flown through
the feedback.

It is on this shelf as the last of the line that runs from Psychedelia through the Virtual Light Machines to Neon:
the same engine, a few years on, on the PC.

## How to play
Play music on the PC first.

- Step through the scenes with {RB} / {LB} or the d-pad (up / down ten at a time); {Y} picks one at random.
- The left stick turns the scene's 3D shapes and tubes; hold it and they keep turning. The right stick flies in and
  out and rolls. The triggers stretch the 3D wide or tall.
- What you set stays when you let go, then drifts back after a few seconds' rest, as Neon's camera did.
- Not every scene has 3D parts: in those that are flat, the right stick's flight through the feedback is the thing
  to play.
- The menu can put the scenes on a timer and set how strongly the music plays them.

## Controls
- {RB} / {LB}, d-pad left / right: next / previous scene
- D-pad up / down: ten scenes on / back
- {Y}: a random scene
- {LS}: turn the 3D (held: it keeps turning)
- {RS} up / down: fly in / out, the 3D nearer
- {RS} left / right: turn, the 3D rolls
- {LT} / {RT}: stretch the 3D wide / tall
- {A}, {X}: Neon's own play (some scenes)
- {BACK}: the menu
- Keyboard: R a random scene, Esc the menu

## Versions
- **PC, in Gridrunner Revolution (2009)** - the game's own Neon scenes shown alone by a small file of ours placed
  beside your copy of the game while it runs.

## In this collection
YOU NEED GRIDRUNNER REVOLUTION. The game is on sale on Steam (app 27810) and nothing of it is included or changed.
The launcher finds it in your Steam libraries; until it is installed the tile says "Gridrunner Revolution needed".

Starting the tile puts one file of ours (d3d9.dll) beside the game, keeping aside any file of that name already
there, asks Steam to start the game, and puts the folder back as it was when Neon Rev closes. Started from Steam in
the usual way, the game is the game as before. If a run is cut short, the folder is put right at the next start.
Steam must be running, and the game cannot already be running. On the Steam Deck one launch option must be set for
the game once: WINEDLLOVERRIDES="d3d9=n,b" %command% (the tile says so until it is). Steam's overlay draws into the
picture; it can be turned off for the game in Steam.

Neon Rev's settings stay in the game's folder (neonrev.txt). Windows only. In the museum a filmed Neon Rev scene is
the video wall of Gridrunner Revolution's hall.

The game itself is the Gridrunner Revolution tile.

## To check
- Year: the catalogue dates this tile 29 September 2009, Gridrunner Revolution's release (Eurogamer); the Lightsynth
  Collection's own documents say 2010 (the Steam release was 22 February 2010). The scenes are the game's; the mod is
  from December 2026. Which year the page should show is still to be decided.
- The by-line: who at Llamasoft made the 113 scenes is not stated in any source read.
- "Much as a pad played Neon on the Xbox 360" follows the Lightsynth README's wording; the turning and stretching is
  our mod's doing (it changes the view the game draws with), not a control the game had.
- The keyboard: only R and Esc are named in the notes; any other keys were not found.
- {A} and {X} ("Neon's own play (some scenes)"): from the menu's text; what they do in which scenes is not written
  down.
- The museum line: the film's place may change with the overhaul.

## Sources
- src/catalogue.cpp (2009-09-29: "Gridrunner Revolution's release (Eurogamer)"; the grrev row: Steam 2010-02-22).
- src/lightsynth/neonrev/CLAUDE.md (what it is, the DLL swap and put-back, leftovers, the sticks and the 3D, the
  Deck); src/lightsynth/neonrev/src/d3d9_proxy.cpp (the menu's control rows).
- docs/lightsynth/LIGHTSYNTH.md ("Neon Rev (nrev...)": finding the game, starting it through Steam, the Deck's launch
  option); docs/lightsynth/README.md (the 113 scenes, what the pad does); tools/lightsynth/package_readme.txt
  (controls, the overlay, the Deck).
- src/lightsynth/ls_tiles.cpp (history card; --run=nrev; "Gridrunner Revolution needed"); NOTES.md "The Lightsynth
  Collection folded in".
- docs/museum/MUSEUM.md section 11 (Revolution's hall: the filmed scene).
- https://en.wikipedia.org/wiki/Neon_(light_synthesizer) (Gridrunner Revolution uses the Neon engine).
