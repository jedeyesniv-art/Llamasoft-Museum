# The museum's overhaul: the plan (owner's go-ahead 2026-12-17)

STATUS (2026-12-18): Stage 0 done and KEPT (owner: "that looks excellent indeed, we will keep that") - the bedroom's
look and light are the model for every room. Stage 6 (the Back menu) done. Stage 1's kit exists (look.gd, ui.gd, the
fetch tools, cloth.py). Stage 2: the hall rebuilt 2026-12-18 (an arcade cathedral, not
the gallery below: MUSEUM.md section 3) - done for now (owner); NEXT the Sheep corridor and second room, then 3, 4, 5, 7. Still for the owner's eyes: the Tempest Zone's
dome with music (untouched), FSR 2 on the CRT pictures, a 30 fps limit with a game playing.
The owner's answers: CC0 / CC BY downloads into Museum\ yes (credited); the font Inter; subagents yes, sparingly;
sound stays Stage 7. What was built, the numbers and the tests: MUSEUM.md section 16. Work is on branch
museum-overhaul, uncommitted.

The plan as agreed:

## Where we start (read from the code)
- Every room is built in code (16,000 lines of GDScript, no scenes), flat materials, Forward+, glow / SSAO / MSAA only.
- So baked lightmaps do not fit; a real-time method does. ~120 fps at 4K on your PC leaves room to spend.
- The work goes on a branch (`museum-overhaul`), one stage at a time, each stage a rollback point.

## Stage 0 - the look, proved in two rooms (you walk it before anything spreads)
- The bedroom (realism) and the Tempest Zone (the VLM as the light source). Before / after shots and frame times per warp.
- Global illumination: SDFGI + SSIL + a reflection probe per room; VoxelGI per room as the fallback if light leaks between floors.
- The screens light the rooms: each live picture's colour drives real lights, and the GI bounces it. The dome floods the Zone.
- Filmic tone mapping (AgX), exposure per room, soft shadows, volumetric haze where it earns it.
- Risk to measure first: FSR2 / TAA ghosting on CRT patterns and fast lightsynth pictures.

## Stage 1 - the building kit (shared, so every room gains at once)
- A PBR material library (CC0: Poly Haven / ambientCG -> Museum\materials): plaster, concrete, timber, carpet, brick, metal, glass.
- geom.gd grows architecture: thick walls, skirting, door frames, coving, bevelled edges, ceilings with real fittings.
- Light fittings as objects (track spots, tubes, lamps): every light has a visible source.
- Props through tools/museum_model.py (CC0 / CC BY, each maker into res/credits.txt). Decals for wear, stains, signage.

## Stage 2 - the rooms, in the walk's order (chronology kept; exhibits may move within a room)
- The way in and first hall: a proper gallery - timber floor, spot-lit wall, the lawn as a lit diorama.
- Sheep corridor and second room: darker, 1984-86 colour, the Panopticon as a centrepiece.
- The bedroom: a real 1980s room - wallpaper, carpet, desk lamp, evening window, posters, magazines, cables.
- The Tempest Zone: dark, glossy floor, the dome's light on everything. The way down: a quiet gallery, the tunnel its drama.
- The void: untouched black. Space Giraffe's room: a real 2007 living room - sofa, flat TV, 360, blinds, lamp light.
- Revolution's hall and the drum: concrete and haze. The holodeck: a clean grid room.
- The arcade: disused - stained carpet, grime decals, dust motes in the light, a flickering tube, peeling posters.
- The dust sheets: cloth simulated in Blender over the real cabinet models (a tools script), folds and all.

## Stage 3 - art everywhere (a celebration of Llamasoft)
- tools/museum/art_sheets.py: sprites, backgrounds and title art taken from the games themselves (headless runs, covers).
- Used as framed prints, wall-high pixel murals, lit signs, floor inlays, banners marking each era; each area gets a theme.

## Stage 4 - the words (yours to edit)
- res/museum/texts/games.md and areas.md: one heading per game id / area, plain paragraphs under it; read at start.
- I draft every game's text and each area's short history from NOTES.md and the catalogue, marked DRAFT until you pass them.
- Shown on wall plaques (areas) and an info card as you approach an exhibit (title, year, machine, text).

## Stage 5 - the UI, rebuilt as one kit (ui.gd)
- One font, minimal and free (my pick: Inter; OFL, credited), on screen and on Label3D; one palette; quiet animation.
- Prompts: near anything usable, a small bottom-centre line - glyph + verb ("A  Play Gridrunner"), Xbox / PlayStation glyphs by pad.
- Control panels: X at the VLM dome or in the void slides a side panel in - each control, its button, its live value.
- Nothing on screen while just walking. Text size and a "prompts off" option kept.

## Stage 6 - the Back menu
- A left-hand column in the new style: Resume, Warp, Options, Credits, Quit.
- Options in sections: Display (mode, size, vsync, frame limit Off / 30 / 60 / 90 / 120 / 144 / 165 / 240).
- Graphics: a preset (Low / Medium / High / Ultra) plus each item - GI, shadows, AO, reflections, haze, anti-aliasing,
  upscaler (Off / FSR 1 / FSR 2 with quality steps), 3D resolution.
- Controls, Sound (the master volume, owed), Text. Warps trimmed to one per major area (about twelve); the test stands
  move behind a `--x=` switch.

## Stage 7 - sound and the last tenth
- Sound from each exhibit's place, room tone and reverb per room, footsteps by floor. Then performance presets checked:
  High = 60 fps at 1440p on a mid card; Low + FSR 2 for the Deck.

## The calls (answered: see the status above)
- Downloads of CC0 / CC BY materials and models into Museum\ (credited): yes?
- The font (Inter, or name another). Sound inside this plan, or after it?
- May I use subagents for the per-room work once Stage 1's kit is fixed?
