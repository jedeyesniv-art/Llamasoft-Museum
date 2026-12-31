# The museum - the write-ups, by place

Regrouped by place 2026-12-17 (owner: "yes to restructuring the museum.md"; it had been one list in the order the
work was done). Each place: NOW - what is there, how it is played, its tests, what is open - then its HISTORY, the
entries as they were written (word for word; owner quotes are the record of each decision). PLAN.md has the status
and what's next; read a place's Now before changing it, its History for why it is so.

Everything is built in code (main.gd and a script per room); the owner's models load at run time from Museum\
(git-ignored, never shipped as-is: models, films, music, the VR games' copies). A visual overhaul may come next
(owner 2026-12-17): most rooms are still block-outs.

THE WALK, IN ORDER (the sections' numbers): 2 the way in (3D Labyrinth) -> 3 the first hall -> 4 the Sheep in Space
corridor -> 5 the second room -> 6 the bedroom -> up the stairs: 7 the Tempest Zone -> down behind the TV: 8 the VLM-2
tunnel, the long room, the Gridrunner++ room -> 9 the catwalk over the void -> 10 Space Giraffe's room -> its side
door: 11 Revolution's hall, the drum (Goat Up) -> 12 the corridor, the arcade halfway -> 13 the holodeck. The
handhelds (14) are carried anywhere; 1 is what the whole museum shares, 15 the spikes it grew from.
Warps (the museum's menu, or --x=warpN in tests): 0 the way in .. 24 the arcade (main.gd warp_places).

## 1. THE MUSEUM AS A WHOLE: the link, parts, menu, sound, frame rate, saves, models

### Now
- THE LIGHTER MUSEUM (2026-12-22, owner: the Deck's fixes for any PC, "regardless of Graphics preset"; Options >
  Graphics, museum_menu.gd LIGHTER): the small films, Neon every other picture with fewer layers, the arcade's other
  cabinets still while one is played, the bedroom's sky and Tempest 2000 in smaller windows - all by
  Paths.small_films, read from the settings before any film is made, so a change counts from the next start. On for
  the Deck unless turned off there. The Tempest Zone's films here: 2.4 -> 0.6 ms a frame.
- A FIRST START (2026-12-22, first_start.gd; not the Deck): the processor timed before anything is made (twice as slow
  as the owner's, or 4 threads: the lighter museum at once); the card in the hall: High if it holds 60 a second there,
  else Medium or Low. Once; a setting the visitor changes first ends it. Tests: firststart, firstcpu3; a heavy load:
  win7680x4320 (High 18.8 ms -> Low). Not tried on a slow PC.
- THE FILMS OFF THE MAIN THREAD (2026-12-22, main.gd _film_thread): each film's player is a Godot thread group of its
  own, decoded side by side on the worker threads; the frame still waits for the slowest. The shipped build, the
  Tempest Zone's four: 4.4 -> 2.2 ms a frame, the worst 8.1 -> 4.8. Not in Godot's debug build (museum.bat): it prints
  an error a film a frame. A film's `finished` comes from its thread: connect it deferred. --x=filmsmain: as before;
  --x=filmtimes: the wait for the films, printed at the end.
- AUTOMATIC RESOLUTION (2026-12-22, auto_res.gd; the menu's Graphics, on but for the Deck): the 3D picture down in tens
  to 60 % while frames run late or slow AND the card is the busy part, back up when there is room. TENS ONLY: 77 or
  67 % made the picture jump for half a second at each change (measured; whole tens: 1 % for one frame). FSR 1 costs
  nothing at 100 %. FSR 2 at one size costs 0.7 - 0.9 ms more at 4K (at 67 % what FSR 1 costs at 77 %), and turning it
  on stops the picture 144 ms: the visitor's choice, never switched to. Ultra in the void with the old full-size Neon:
  110 fps -> 120 at 90 %. The log has each stretch's "3D at N%". Tests keep their size unless --x=autores; autotest
  (too much asked for a while), --x=warp5,scaletest[,scaleflash].
- TESTS SHOW LESS THAN A REAL SESSION (2026-12-22): the hall's arrival 5.3 ms in a test, 7.5 in the owner's log - more
  screens awake after the way in is 0.5 of it; the rest not found (fullscreen? other programs on the card?).
- THE LINK (src/exhibit_link.h, exhibit.cpp; exhibit.gd on Godot's side): a program run with --exhibit=PORT has no
  window; the museum's TICK paces it (one per museum frame: rate, pad, volume, mode, flags), its picture comes back
  over local TCP. The museum's pad is the program's only pad (a virtual pad); its Back menu works. In: retro8, llamatron,
  sgr, tripatron, t2k, t2k_native, t3k, txk, d2k, vlm, vlm2, neon, pcvm (Deflex, HB2), grpp, our touchHLE (patch 0066);
  THE SECOND PLAYER (2026-12-23): another controller joins a game of two pads once it is used - a button, or a stick
  well over, held 3 frames while the first player's does not do the same (main.gd _second_pad) - and is out when the game is put
  down. It goes ahead of the tick ("PAD2": exhibit.h Pad2), only to exhibits with two_pads set (exhibit.gd: a program without
  it closes its link); there it is a second virtual controller (exhibit_pad.h Follow). Games: Plazma Pong, Laser Zone C64
  (F3 CO OPERATIVE), Llamatron (TEAM), Revenge of the Mutant Camels ST (the goat), Tempest 2000 (Duel). The others' players
  take turns on one pad. Tests: --x=pad2 (up / down), pads2 (the rule, two made-up pads).
  the Steam games through our helpers (Space Giraffe, Revolution, T4K, TxK PC); the VR games through our OpenVR
  stand-in (src/vrexhibit) and Minotaur Rescue's helper. Tempest / Lightsynth / Gridrunner-PC additions are marked THE
  MUSEUM: keep them through a sync.
- THE MUSEUM IN PARTS (main.gd Zone, _zone_of; each room's zone_at): only the visitor's part has its games, films,
  lights and sound on; a part left fades out in 1 s, then switches off. --x=zonemap prints the floor plan by part.
  A program nobody sees gets no ticks (it waits, costing nothing).
- EVENNESS (exhibit.gd take / steady): a played light game shows this frame's picture; heavy ones 1-2 ticks behind,
  even. --x=cadence measures it.
- THE MENU (museum_menu.gd: Back / Esc while walking): resume, warp, test areas (the stands), options (display mode,
  size, 3D resolution, effects High / Medium / Low, look inversion, text size, stats), quit.
- SAVES (exhibit.gd LAUNCHER_SAVES): the games share the launcher's saves; the museum's own states and settings in
  userdata\museum. The launcher starts the museum (Back > "Walk the museum": src/museum_start.*).
- STEAM GAMES (Space Giraffe, Revolution, T4K, Goat Up / Gridrunner 2018 / Polybius / Moose Life / Akka Arrh / I,
  Robot copies): ASK THE OWNER before a test starts one; Steam must be running; the museum's window is guarded on top
  while they start and for 5 s after one goes.
- MODELS: tools/museum_model.py (Blender: scans and modellers' models into museum models); tools/museum/cab_models.py
  (the owner's downloads, pictures shrunk: arcade, sg, pocketpc). Every model's author in res/credits.txt.
- FRAME RATE: ~120 fps everywhere measured on the owner's PC (9700X + 5070 Ti, 4K); the lights' keeper and the
  effects levels are the levers for weaker PCs.
- THE HALL TO THE SECOND ROOM (owner 2026-12-19: "the performance from the sheep tunnel through to the C64 room was
  quite poor ... keep a stable 120"). --x=route2 walks it at 3 m/s from frame 300 (the hall, the arch, the corridor,
  round the bend, the plaza's four corners: legs 0-13) and prints each frame over 9.5 ms and "route2: done ... N frames
  over 9.5 ms". The owner's settings (4K, MSAA 2x, GI on, vsync): 578 / 745 slow frames of ~5,430 (worst 32.7 ms) ->
  93 / 129 (99% 10-11 ms). What was mended, each on the MAIN THREAD (the GPU was not the limit there):
  - Psychedelia's 1280 x 960 pictures read on their own thread (room2.gd: psy.read_thread, as the VR games; 1.8 ->
    0.8 ms a frame, worst 6.2). --x=noreader: the old way.
  - A screen's lamp colour (screen.gd read_light) and the Gridrunner wall's light (main.gd _screens_exchange) came
    from get_image() on the GPU's picture - a stall of up to 8-12 ms every few frames. Now light_probe.gd: the
    picture averaged on the GPU into 16 x 12 cells and read back asynchronously (texture_get_data_async), a frame or
    two late. --x=oldlight: the old way; --x=probetest: the probe checked against a known picture.
  - Films play only while their screen is inside the view's cone (main.gd _in_frustum; was: a dot test that let 6
    films decode from the corridor, ~1 ms each on the main thread); the vault keeps the old test (it is all round
    the visitor). --x=oldfilms: the old way.
  STILL OVER (left): walking east across the plaza (leg 13) is GPU-bound - ~7.1-7.5 ms at 4K, close to the 8.3 ms
  line, and the slow frames there go only with GI off (none of its settings helped: light in 8 frames, 0.15 / 0.2 m
  cells, 8 rays; occlusion off was worse). Fewer SSR steps: no clear gain (single walks vary by 30%+: compare two of
  each). Passing under the arch (z -32 to -33.4): ~40 frames at 10.6 ms, with or without GI. Tried and dropped:
  hiding the hall's own meshes from the plaza (draw calls 1,069 -> 397, CPU halved, but GPU +0.4 ms and the plaza
  lit differently - SDFGI). --x=nodepth: the old stones' depth walk off (~0.25 ms, for timing).
- TESTS: parse-check first (Godot_..._console.exe --headless --path src/museum --check-only --script res://X.gd: a
  broken script opens grey windows that never quit); runs with --userdata=<absolute path under logs\> (a relative one
  lands in src\museum\logs), --x=nointro,warpN / view_X_Y_Z_YAW_PITCH, --shot / --shot-frame / --quit-after; no
  --auto-play past the hall (it seats the visitor at a hall screen). Each place's own switches are in its Now.
- OPEN: the panels' click; the screens are not solid; Label3D in Godot's default font; a release's paths (Cippy, the
  artwork, the music made from the player's files); the master volume (Godot takes none yet); "4 ObjectDB instances
  leaked at exit" now and then.

### History (the entries as they were written, in the old file's order; #### = the section they came from)
- The idea: a 3D museum as a fourth way in (beside Grid / Mosaic / List): a white minimalist hall (Taikang-like:
  white surfaces, industrial ceiling, flowing walls and columns), the games as giant moving paintings that light the
  room, exhibits made from the native ports' live state (Hover Bovver's lawn as a floor), a lightsynth wall, VR later.
  Engine: Godot 4.8 (text scenes, MIT, OpenXR). Order: (1) Gridrunner on a 50-foot screen - DONE; (2) the Hover
  Bovver floor (live game state); (3) one Neon Rev effect to walk through (uncertain: its feedback layer is flat).
- Spike 1 (2026-12-15): `museum.bat` -> src/museum (main.gd builds the hall in code for now). retro8 --exhibit=<port>
  (src/exhibit.*): no window, the museum is its display and pad - a tick per museum refresh (rate + pad, played as an
  SDL virtual controller: menus and all work), the picture back over local TCP, at first drawn on the CPU (SDL's software
  renderer; no CRT look). Measured at 120 Hz, 1280x960: the game's work ~0.7 ms, pad to picture ~3.5 ms median, 100%
  of pictures in the same museum frame while playing. The room's light: 4x3 lamps coloured by the picture's cells;
  the hall's lamps dim when the pad is picked up.
- THE MUSEUM IN PARTS (owner 2026-12-16: "only the room we're in has the videos / machines / sound playing, everything
  else is switched off"): main.gd enum Zone - HALL (the way in, the hall, the Sheep in Space corridor), ROOM2 (out of
  the Sheep corridor: the second room, the corridor to the bedroom), ST (the bedroom, the corridor to the stairs),
  TEMPEST (from the first step up: room4.stairs_or_up). A new part holds 0.3 s before the switch (_zone_update). Only
  the visitor's part runs: each Screen has a zone (main's own HALL, room2's ROOM2) and outside it is switched off
  (Screen.switch_off: its game closed, its film and the film's sound paused; upkeep starts them again, the sound in
  step); the lawn sleeps outside HALL (kept first when it can, as its own sleep does; else closed and set up again on
  return) and its music pauses; room4's programs, logo film, particles and music run only in TEMPEST (were: from the
  bedroom). In ST and TEMPEST the hall and the second room are hidden too (_hide_hall). room2's Psychedelia and
  Batalyx already ran only with the visitor in the room; the bedroom's ST only while seated.
  MEASURED (scripted, frame 1500): the stair top 37 fps (58 on average since frame 600) -> 96 (92); the bedroom 113;
  the second room 118; the hall 113 (as before - everything there is its own part).
- THE MUSEUM'S MENU (2026-12-16, owner: "a back menu with options"; src/museum/museum_menu.gd): Back on the pad or
  Esc while walking (not while a game or a room's thing has the pad: their Back stays theirs). Up / down, left / right
  to change, A to do, B / Esc back. RESUME. WARP TO A ROOM (for testing; main.gd warp_places): the hall's way in, the
  Gridrunner wall, the lawn, the Sheep corridor, the second room, the Panopticon, the bedroom, the stairs' foot, the
  stairs' top, the Jaguar - straight into that part (no fade). TEST AREAS: the stands - the iPad, Neon as a cloud, the
  holodeck (Polybius needs Steam running), the VLM in depth - each its own scene; Esc there comes back to the museum
  where the visitor left (museum_back.gd; started from its .bat a stand quits as before). The museum's programs close
  on the way out and start again on the way back. OPTIONS, kept in <userdata>/museum_settings.cfg: windowed /
  fullscreen, the window's size (1280 x 720 to 3840 x 2160), the 3D resolution (50-100%: the picture drawn smaller and
  scaled), the pad's and the mouse's look up / down (the pad inverted by default: the owner's way), the text size
  (75-200%, and scaled with the window's height above 1080), the stats line. QUIT. Tests: --x=menu, menuN, warpN,
  standN (the stand leaves by itself after 200 frames).
- THE MUSEUM'S GPU (2026-12-16, owner: "high GPU numbers in the first big room, strangely high in the second";
  "most PCs won't have nearly this level" - the 9700X + 5070 Ti is near the top). Measured at the warp places (frame
  900, GPU time per frame): the LIGHTS were most of it - all 104 shown everywhere, the hall 5.9 ms, 1.8 with none;
  SSAO, MSAA 2x, glow, SSR about 0.3-0.6 each. Done:
  THE LIGHTS' KEEPER (main.gd _lamps_keep): a light is shown only in its own part (and while that part fades out; the
  bedroom's also from the second room), never at no brightness - Forward+ pays for a light shown at 0 too. The second
  room 5.5 -> 3.5 ms (it had paid for the hall's 54 lights).
  THE WALL'S SHADOWS: its middle row of lamps (the columns' shadows) spots instead of omni lights - one shadow pass
  each, not six; the picture the same.
  THE GALLERY: 7 truss spots down the middle, not 21 - each lit a 45 m circle (14 m up, 58 degrees), so every pixel of
  the floor paid for all of them; the same light within a few levels (x1.1 for the walls). --x=threespots: as it was.
  Hall 5.9 -> 4.4 ms, the wall 5.2 -> 3.7, the lawn 6.6 -> 4.7, the Panopticon 5.1 -> 3.8.
  THE MENU'S EFFECTS: High (all), Medium (no SSAO, no MSAA: the hall 4.2 -> 3.6 ms, the second room 3.4 -> 2.6), Low
  (no glow, reflections or shadows either: 2.8 / 2.2). With the 3D resolution option that is the lever for weaker
  PCs. Not done: DLSS (stock Godot 4.8 has FSR 1 / 2 and MetalFX only; DLSS would mean our own Godot build with
  NVIDIA's SDK - and the GPU is not what holds the frame here: ~100 fps with 2-4 ms of GPU work, the rest the games'
  links). Tests: --x=effectsN, alllamps, lightcount and the per-group light switches (main.gd's head).
- THE PARTS, TRUE TO THE ROOMS (2026-12-16, owner: "the lights and sound cutoff when I move nearer the Mama Llama
  display"): main.gd _zone_of took the second room to be only what lies past the Sheep in Space corridor's end
  (z < -48.75), but its 40 m square reaches on to z -36.8 beside the corridor - its southern third, Mama Llama's wall,
  was the hall (and SSR off there too). Now the square is the second room, and the corridor's line only the bend's.
  And the Tempest stairs run under the second room's west side (drawn only from inside): there only feet on their
  slope count (room4.gd on_stairs) - the second room's floor above them was the Tempest Zone, and its west wall let
  one walk in under the stairs. Tests: --x=zonemap (each part over the whole floor plan, a metre a letter; H 2 S T,
  lower case or # where one can't walk; then every light, the part it is kept with and the part of the floor under
  it), --x=warp4,tomama (the walk to Mama Llama's wall, the part and lights logged). Checked with it (owner: "check
  the hall and bedroom too"): the hall, the corridor, the bedroom and the zone each as they are built; every light in
  its own room's part, but for the bedroom's two in its corridor from the second room (the second room's floor) -
  kept with the bedroom, which is lit from the second room and from the bedroom: on wherever they can be seen.
- THE MUSEUM'S MODELS (owner 2026-12-15: "models of all the main systems in the museum ... accurate but low poly
  versions of these from reference"): THE WORKFLOW - the owner downloads a reference (.glb, Sketchfab: CC BY is
  fine, NC / ND / Standard / Editorial are not) into Museum\models\src\; Blender 5.3 (installed) run without its
  window by tools/museum_model.py -- IN.glb OUT.glb --width <the real machine's long side, m> makes
  Museum\models\<name>.glb: the reference set level and square, THE SIDE PROFILE measured and pulled across the
  width (the low-poly shape: these machines are pulled profiles), the reference's colours and a normal map baked
  onto it. See it: tools/museum_model_view.gd (three pictures). The museum loads it at run time (room3.gd _model;
  boxes where the file is missing: Museum\ is not in git). Each one's author goes in res/credits.txt.
  FIRST: the ATARI 1040 STE on the bedroom's desk, from comPVter's scan (CC BY 4.0; 1,005,716 triangles, 110 MB ->
  92 faces, 586 KB). Why not just fewer triangles: that scan gives every triangle its own patch of the picture,
  so merging triangles breaks it (tried: Godot's LOD maker left 898,000; our own clustering left dark seams) -
  the picture has to be baked anew. The scan's own flaws stay (dark streaks by the keypad). A machine that is not
  a pulled profile (a monitor, a joystick) needs a shape of its own in the tool. To come: the monitor, C64,
  VIC-20, C16, Atari 8-bit, Spectrum, Jaguar ... as the owner finds references.
  MORE MODELS, processed for later (owner 2026-12-15; none placed yet): these five are modellers' models, not
  scans, so they KEEP their shape, materials and pictures (tools/museum_model.py --keep 1 --size <longest side>
  [--turn] [--triangles]): only set down, scaled to the real machine, their fronts to +z. Museum\models\
  vic20.glb (jaggelidakis; 0.404 m, 1,894 triangles; --turn 270), c64.glb (hoschu; 0.404 m, 2,276), crt_monitor.glb
  (Moomo0802's ViewSonic 15"; 0.34 wide x 0.355 high x 0.437 DEEP, thinned 88,105 -> 20,000; no pictures, plain
  materials - its glass is one of the black ones; for the ST's desk: deeper than the 0.37 m behind the ST there,
  so the desk or the ST moves when it is placed), ps_vita.glb (mxiv; 0.182 m, 9,942; lying, screen up; its screen
  = material inner_screen_MAT, for TxK), ipad_2.glb (medamayakineko3; 0.241 m tall, 462; standing, its screen's
  picture is iOS's home screen - to replace with the game's; the iOS room's iPad). All CC BY 4.0, in res/credits.txt.
  THE MONITOR PLACED (owner 2026-12-15: "maybe make the desk bigger?"): crt_monitor.glb on the bedroom's desk, its
  back to the wall, the game's picture just proud of its glass (26 x 20.5 cm at most, the picture's own shape);
  the desk 86 cm deep (was 74), the ST, the chair and the disk box moved forward with it. Boxes where the model
  is missing. Checked in pictures: seated, the disk box, a disk going in, Llamatron on the glass.
  THE DESK LAMP (owner's find 2026-12-15): desk_lamp.glb, PremModel's blue gooseneck lamp (CC BY 4.0; 38 cm,
  thinned 55,938 -> 20,000), in the boxes' place at the desk's back left, its shade leaning to the chair, the
  room's lamp light at its bulb (the same strength); a model's own glowing material (the bulb) is left as it is.
  THE MONITOR CHANGED (owner 2026-12-15: "not keen on that monitor ... the width of our overlayed screen has to
  match the width exactly or it looks terrible"): crt_monitor.glb is now JAMPRE'S plain CRT (CC BY 4.0; 504
  triangles, 36 cm wide; the ViewSonic's source kept in Museum\models\src as ..._unused, out of the credits).
  THE PICTURE IS DRAWN ON THE MODEL'S OWN GLASS (tube.gdshader; room3.gd _find_glass: the black surface, measured
  from the model): the glass's width exactly, its height by the picture's shape, black above and below (this
  glass is squarer than the ST's picture: 3 cm bands). Any monitor model with a black glass surface works the
  same way. Checked in pictures: seated, Llamatron on the glass. Also fixed: the A that opened the disk box took
  a disk at once (the box ignores A until it is let go).
  Owner 2026-12-15, done: THE DISKS CARRY LLAMASOFT ON THE ATARI'S PERIOD LABELS (res/atari/labels/<name>.png, the
  label's whole paper; DISKS' fifth entry) - all but COLOURSPACE, which has none drawn (its cover, small, on a
  blank label: a label to make). THE GLASS IS SMOOTH: the model's faceted glass hidden, a 24 x 24 patch of ours in
  its place (room3.gd _bulge: the same edges, a gentle bulge), the picture on it. THE LLAMATRON POSTER is cut to
  its title (the cover's lower half is a photograph of a disk), landscape, over the desk's middle; every poster's
  top is level at 2.05 m.
  The edges of the ST scan's black streaks are filled in by the tool (--clean, on by default: the faces that look
  up and the low front edge only).
- SPIKE 1 DONE (2026-12-16): THE SHARED LINK, src/exhibit_link.h (header only; exhibit::Link). The museum's pad is the
  program's ONLY controller: a virtual pad (exhibit_pad.h, VID/PID 1209/4D55) and
  SDL_HINT_GAMECONTROLLER_IGNORE_DEVICES_EXCEPT for every real one - so a program needs NO input code for the museum:
  its game and its Back menu read the pad as any pad. Per program: Start(port) before SDL_Init, Ready(), WindowFlags()
  (hidden), vsync off, Tick() at the frame's top, Send(ren) before the present, + src/exhibit.cpp and ws2_32 in its
  build. Where the present sits deep in classes: exhibit::TheLink(), PortFromArgs(argc, argv), AfterPresent().
  IN: d2k.exe, tempest\t2k.exe, txk.exe, t3k.exe (its menu loop too: native_live_host.h), t2k_native.exe
  (desktop_window.h), lightsynth\vlm.exe, vlm2.exe - all marked THE MUSEUM (Tempest / Lightsynth: not in their
  originals, keep through a sync). Each tried with tools/exhibit_try.py (plays the museum's side without it: ticks
  with scripted presses, pictures to PNG) - 60 pictures a second, game + Back menu seen; TxK and T3K seen on the
  bedroom's monitor (MUSEUM_TEST_PROGRAM=tempest/txk.exe|args: any program on that monitor, room3.gd).
  NOT DONE (Neon has it since spike 3), the three older links (llamatron, sgr, tripatron keep their
  hand-made copies - they work), the tick's volume (these programs play at their own level; each has a volume.cpp
  Gain() to scale), a real pad plugged in while one of these runs (the ignore hint is untested with one).
- EVERY GAME'S BACK MENU in the museum (owner 2026-12-15): Back (Backspace) while playing opens the game's own settings
  menu in its picture, worked with the museum's pad. retro8 had it already (its virtual pad; the whole window is sent).
  llamatron / sgr / tripatron: src/exhibit_pad.h (exhibit::VirtualPad - an SDL virtual pad fed from the tick, for menus
  that poll an SDL_Gamepad; it sets SDL_HINT_JOYSTICK_ALLOW_BACKGROUND_EVENTS: a hidden window gets no pad input
  otherwise - Super Gridrunner's menu stayed shut until then). Back no longer stripped in their links. sgr / tripatron:
  THE MUSEUM marks, not in their originals - keep through a sync. The bedroom: a game that quits from its menu gives
  its disk back (st.lost). Tests: --x=stN,stmenu (the bedroom), --play=N --x=back (a hall screen; the scripted player
  is switched off then - its A closed the menu and looked like a fault).
- Not yet: the game's sound comes from retro8 itself (not from the screen's place); no VR; walls are not solid beyond
  the hall's bounds, columns and the flowing walls; shared memory / in-process hosting instead of TCP; the screen's
  own CRT look. Found: Gridrunner C64 native takes ~7 ms a frame on its TITLE screen (1.5 ms in play) - pictures
  there come a museum frame late ~40% of the time; to look at in retro8 (it is the same without the museum).
#### THE MUSEUM AND THE LAUNCHER (2026-12-16; owner: the museum is the launcher's companion - "share saves with the launcher, and let the launcher start the museum"; the whole project perhaps "the Llamasoft Museum")
- NO SECOND COPY OF A GAME: the museum runs the launcher's programs (build\) on the launcher's game files; Deflex /
  Hover Bovver 2 from the folders the launcher sets up; Space Giraffe from Steam. Its own (Museum\, not shipped):
  the recorded loops, the T2K / T3K music made from the player's files, the VR stands' copies (they need our
  openvr_api.dll beside the game - Polybius hard-linked), models.
- SAVES SHARED (exhibit.gd): each program gets the save folder the launcher gives it (launcher.cpp start_program):
  none for most (their own default: retro8 build\userdata; the Tempest / Lightsynth programs their collection's),
  LAUNCHER_SAVES for the rest (llamatron userdata\atari, d2k userdata\atari\defender2000, Gridrunner++
  userdata\grpp - its high scores - touchHLE userdata\minotaur). retro8 --exhibit-states=<dir> (new) keeps the
  museum's own states (the lawn's paused game, the slots) in userdata\museum\<exhibit>, not among the player's.
  The museum's own folder is the launcher's userdata\museum (museum_settings.cfg carried over once from the tree's
  userdata\museum). A run given --userdata (tests) keeps everything there (Exhibit.shared off). Run-only settings
  (--set=..., T2K's mode from the link) are never written to the shared files (settings::Set: an override).
- THE LAUNCHER STARTS IT: Back > "Walk the museum" (src/museum_start.h / .cpp: a release's museum\museum.exe, else
  the source tree's Godot with src\museum); first the Pocket PC games set up (PreparePcvm); the launcher waits for
  it as for a game (the front given; not our game menu over it - it has its own), then comes back. Log:
  userdata\logs\museum.log. Test: LAUNCHER_MUSEUM_ARGS="-- --quit-after=600" llamasoft.exe --autostart=museum.
- Still to come: the music / loops made on a player's PC from their own files (a first-run step); the museum
  exported for a release (museum\museum.exe); the master volume (Godot takes none yet).
#### GAMES OFF AS SOON AS ONE LEAVES; SPACE GIRAFFE'S VIEWS (2026-12-16, owner)
- A game runs only while the visitor is in its room's part (room4 in_part: T2K and the cartridges; room5: T3K, Deflex,
  Hover Bovver 2, Gridrunner++): off at once on leaving, not after the sound's fade (they're silent unless played).
  The VLMs and the music still fade. --x=walkdown (the long room to the catwalk, who's awake logged): Deflex and HB2
  off on entering the Gridrunner++ room, Gridrunner++ off on the catwalk.
#### GRIDRUNNER REVOLUTION: THE HALL AND THE DRUM (2026-12-16, owner; a block-out - room7.gd, main.gd Zone REV) (part)
- STEAM'S NOTES (owner 2026-12-16: the walk mustn't be broken): exhibit.gd keeps the museum's window always on top,
  and brings it back to the front if it loses it, from asking Steam until 3 s after the game's first picture (30 s
  at most) - Space Giraffe and Revolution alike. The owner's walk (2026-12-17): the museum stayed on top, but its
  window once drew an old-style border - Godot's plain fullscreen keeps a 1-pixel border (multi-window), drawn
  unthemed when always-on-top is switched. --x=topflip (switches it every 3 s) showed it in plain fullscreen, not in
  exclusive: the museum's fullscreen is now EXCLUSIVE (project.godot mode 4, museum_menu.gd, F11).
  Options > Display: Windowed / Fullscreen (exclusive, guarded) / Borderless fullscreen (Godot's plain fullscreen,
  as it first was: no guard, and the menu's hint line says gently that Steam's note may show over the museum now
  and then). Kept as display_mode in museum_settings.cfg (the old fullscreen = true reads as Fullscreen).
- TRUE COLOURS, TRIED AND UNDONE (2026-12-17): every game screen through the exact inverse of the museum's Filmic
  tone mapping, gains 1, the glow off while a game filled the view - measured, Revolution's title then matched the
  game's own frame within 1.3 levels (before: black 1 -> 40, middle tones +20-35). The owner: "I liked the blown out
  8bit screens more, they had personality" - undone. The T2K screens looked good with it, but they have deeper
  problems to look at first; redo it there then. And it never touched what the owner saw on Revolution (below).
- EVERY SCREEN EVEN, THE LEAST LAG WHERE IT IS FELT (owner 2026-12-17: "would this fix help our other screens", then
  the four steps and the frame queue). Measured first (--x=cadence: every live screen, every 600 frames - how many
  frames each picture was on screen, how many ticks after its own it came, ticks with no picture): screens answering
  every tick (120 a second) missed their frame on 2-4 (VLM-2) to ~100 (Psychedelia) of 600; T2K 67-95; the iPad
  (~60 a second) held 1 to 4, its own timers choosing the ticks. Now exhibit.gd take(playing), one call per room:
  played and same_frame (the light ones that already waited: the hall's screens, the lawn, the Batalyx faces, the
  bedroom's ST) - waits for this very frame's picture (6.5 ms at most): no lag added (a played Gridrunner VIC-20: 600
  of 600, 0 ticks late); played, heavy (T2K, the cartridges, T3K, VLM-2 played, Space Giraffe, Revolution, the iPad;
  a whole-frame wait for T2K was the owner's "super rough", 2026-12-16) - steady 1 and a 2 ms wait for a straggler;
  not played - steady 2. The delay finds its level: more than 3 misses in 120 due frames, a tick more (up to 4); 2
  clean windows, a tick less (misses counted only while pictures come - loading isn't missing). Each game's lag is the
  larger of that and its own: Defender 2000 and T3K's pictures come 2 ticks after theirs, shown on arrival. After:
  every screen not played 600 of 600 even; T2K and T3K played 598 / 600 at 1 tick; the iPad (touchHLE now paced
  by the ticks, patch 0066: a picture `hz / 60` ticks after the last) 300 of 300 held 2; Defender 2000 played 600
  even. Space Giraffe's helper paced by the ticks as Revolution's (SG_MUSEUM; Cap only outside). The museum's frame
  times unchanged (the zone with Defender 2000 on the sign dips - T2K, D2K and the VLM all running - as at HEAD).
  THE FRAME QUEUE: Godot's frame_queue_size is already its least (2); swapchain_image_count 3 -> 2 (project.godot):
  a frame less between the museum's drawing and the screen, everywhere; frame times the same in the hall, the
  Panopticon, the zone, T3K, Gridrunner++ and the busy zone. Tests: --x=cadence (exhibit.gd cadence_text).
  With Steam: Revolution played (in play, --x=warp17,grr,grrplay,grrgo,cadence) 300 of 300 held 2, 1 tick after
  its own (it was 2); Space Giraffe played (its new helper) 300 of 300 held 2, settled at 2 ticks (a fifth of its
  pictures come 2 after theirs), Neon behind it even; the museum at 120 in both. (Now and then a run ends "4
  ObjectDB instances were leaked at exit" - seen before this work too, 2026-12-17 10:19 and 11:05; not found yet.)
  THE MUSEUM'S OWN THREAD (2026-12-18, owner: T3K / T2K played "only getting around 100fps, but cpu and gpu are low,
  40% max"; up the Tempest Zone's stairs "a drop to around 60 fps for about 10-20 seconds"). The machine's 40% hid
  ONE CORE FLAT OUT: Godot's main thread at 101% (T3K played: t3k.exe 41%, vlm2 16%). Found with --x=mainprof (main.gd:
  every 240 frames each step's ms a frame and worst, Godot's own part split at frame_pre_draw / frame_post_draw, a
  histogram of frame times, the films being decoded, the games awake; --x=filmsoff pauses every film). The costs:
  - FILMS ARE DECODED ON THE MAIN THREAD: the zone's four (t2k_logo 2016x864 at 60, t4k_logo 1280x720 at 60,
    t3k_logo, t2k_attract) ~5 ms a frame together. They played on while a game was played - the station's own sign
    film and the logo film under the game's picture too. Now paused while any game in the zone is played
    (room4.game_played; station.gd, the logo, the TV's film - which stays on while the Jaguar's own game starts).
    T3K played: ~100 -> a steady 120 (this machine's refresh; ~6 ms a frame to spare). (A paused film counts as
    is_playing(): look at .paused.)
  - THE STAIRS WOKE PSYCHEDELIA: their lower half (y < 3) lies over the second room's floor plan, so room2.contains
    said "here" and its far wall's game started, running on 8 s after - now room2.contains is false where
    room4.contains is true. And the bedroom's sky (Trip-A-Tron) slept 6 s after the visitor left the bedroom - most
    of the climb; now at once up the stairs (room4.up). The climb (--x=warp7,climb): 56-80 fps all the way -> 116-121
    from 3 m up (the first metre, in sight of the bedroom with its sky playing: ~80, as in the bedroom).
  - THE SCREENS' LAMPS read a screen's picture back from the GPU every 6th frame (~1.5 ms a frame on average, up to
    13 at once) - the hall's, from anywhere. Now only screens not switched off (main.gd _hall_lights).
  Swapchain 3 images tried again: no difference (not vsync quantising - the frames really took 9-12 ms).
  ALSO FROM THE OWNER'S WALK (2026-12-18): the second room's screens play their films from the Sheep corridor
  (main.gd _in_sheep_corridor: films allowed to film_at + the corridor's length, not switched off; their games still
  wake only in the room); the doors' frames stand 4 mm into the opening (look.gd frame: jambs' faces were in the
  wall's reveals, the lintel's in the soffit - z-fighting, the bedroom's doors); the bedroom's sky screen 5 m out
  (was 7) and nothing of it drawn above the Tempest Zone's floor (sky.gdshader clip_y, faded over its last half metre).
  QUICKER ONES (2026-12-18, the owner's next list):
  - THE ZOOM: LT while walking (main.gd _place_camera) - 1x to 2x by its pull, eased; the right mouse button 2x; the
    look slows alike (_look, the mouse); off while anything else has the pad. Test --x=zoom. Seen: 2x at the Tower.
  - SPACE GIRAFFE'S BEZEL over Neon too (room6.gd bezel_front, priority 126 under the glass's 127): settled views were
    already clean (--x=warp20,neonplay,viewN), but Neon was drawn over the 2.5 cm frame up to the picture. Not seen
    with the game played (Steam).
  - GOAT UP from the bridge out of Space Giraffe's room (room6.gd on_bridge -> room7.gd goat_on); its tower 2 m higher
    (GOAT_LIFT 3.1 -> 5.1); played from anywhere in the Tower, whichever way one faces (_at_goat: in_drum); played,
    the head tilted up (GOAT_PITCH 0.22, then following the goat). THE HEAD FOLLOWS THE GOAT (room7.gd _follow /
    _goat_y): the game sends no goat, but its pictures show it - in play the tower turns to keep the goat at one place
    across (x ~1008 of 1920 in every picture) and only its height moves (y 275 .. 776 of 1080). Every 0.1 s a 48 px
    column there, shrunk to 12 x a third, gives the goat's white; a tenth of the picture round its middle is left be,
    else the tilt eases (1.6 s) to put it there, 0.05 .. 0.6; odd jumps need 3 sightings; unseen 2 s: back to 0.22.
    Seen (--x=warp18,goat,goatpics, Steam): the tilt drifting 0.05 .. 0.38 over seconds with the goat's climb.
    PLAYING IT IN A TEST: the intro is a scroll round the level (its goats are PICKUPS); A starts play, but only after
    the game select's B (A there = Gridrunner); in play the screen scrolls up and the goat must jump or die - goatpics
    holds A 0.6 s every 1.25 s (a long A = two floors).
  - GOAT UP'S LOAD: from the bridge's first step its first picture comes in ~1.5 s (--x=goat,goatwalk). The "too
    long" was the bridge's test ending half a metre before the Tower counted as entered: put away there, started
    again 10 s later. Now on_bridge runs through the door, and Goat Up is put away only after 2 s out of range.
  - ONE COPY AT A TIME (vr_game.gd _launch_step): eleven "Minotaur Arcade already running" boxes were left by
    stopped test runs. A start now waits (tasklist on a worker thread) for any copy of the program to go - never
    ending one (it may be the owner's, from Steam) - closes "already running" boxes, and gives up after 3 failed
    starts in a row (the prompt says so, with its log).
  - THE EVEN PACE (the VR games through vr_game.gd: Goat Up, the holodeck's Gridrunner 2018, Moose Life, TxK - not
    the arcade's Akka Arrh / I, Robot / Polybius, flat games through the stand-in's flat mode and exhibit.take's own
    steady pace, nor Minotaur Rescue VR's own helper; owner: "I could feel skips"). Measured (src/vrexhibit "the frame's parts", logged
    every 300 pictures; --x=cadence): Goat Up drew in 6.3 ms, our read 1.1, our copy + send 1-2 (the 8 MB socket
    buffer smaller than a 8.3 MB picture: every send waited for the museum's next read) - ~8.5 ms against a 120 Hz
    frame's 8.3, so pictures came 1, 2, 3 frames apart: 1x 20%, 2x 70%, 3-5x 10%. Now: the copy + send on our own
    thread with a 64 MB buffer (~0 ms on the game's thread); the museum HOLDS pictures (exhibit.gd hold_pictures) and
    shows one on each BEAT - every frame, or every second frame when more than 2% of beats come up empty; back to
    every frame when the game's work is under 70% of a frame twice running (vr_game.gd _pace_step). Goat Up: every
    second frame (forced to every frame, --x=beat1: its drawing rises to 7.9 ms beside the museum's and 55% miss);
    98-99% of its pictures 2 frames each, the rest the game's own stalls (its worst drawing 33 ms). Moose Life
    (1 ms a picture): every frame once it has loaded. The head reprojects every museum frame either way.
    (The goatpics test saves PNGs only with goatsave now: two every half second held the museum up.)
  - THE ARCADE'S GAMES START ONLY WHEN PLAYED (arcade.gd; owner: "only run video on the screens of the arcade games
    until we start them"): each started as the visitor came within 2.6 m, so walking the row started and closed them
    in turn (the slowdown). Now A starts the cabinet's game (its film on the screen until its picture comes), stepping
    back puts it away, and it isn't started again for 4 s (the stand-in's close takes up to 3; one copy at a time). Its
    start now gives the stand-in the museum's window (BLC_VR_FRONT), as vr_game.gd's do. Seen: --x=warp24,arclook0 all
    off with their films; --x=warp24,arcade0 Akka Arrh started and played, nothing left after.
  - POLYBIUS'S SCREEN IN ITS WELL (arcade.gd MODELS polybius; owner: "the model's screen is actually almost
    horizontal, set into the machine"): it stood upright in front of the cabinet. Measured from the model's faces
    (scratchpad glb scripts: its panel tipped 14.5 degrees to the front, normal 0.25, 0.97; its glass a portrait
    0.35 x 0.475 in a bevelled well, bulging to 0.1733 along the normal): the game's 16:9 across its width (0.345), its
    top to the back, the rest of the glass black, just over the bulge. The model's glass and marquee are one BLENDED,
    glowing material (surfaceShader2SG): drawn after everything solid it washed ours out, so the screen and its black
    go in the see-through pass after it (over_glass: render_priority 9 / 10). Seen: --x=warp24,arclook2 (the film in
    the well), --x=warp24,arcade2 (played: the view square over it).
  - THE ARCADE'S PACE (owner: Polybius "around 100 again ... how the museum and game are interacting"). Measured
    (--x=mainprof,cadence; the stand-in's flat "the frame's parts", every 300 pictures): the museum's arcade cost 4 ms a
    frame - the flat pictures went out NUMBERED 0, so exhibit.take's steady 1 waited its 2 ms straggler wait in every
    frame for one numbered after it, and showed them as they came (23% held 2 frames); the stand-in paced the game by
    its own clock, copied and sent on the game's thread. Now (src/vrexhibit SwapHook): each picture carries the
    museum's tick its frame began at; handed to the sender thread (as SendEye's); the game PACED BY THE MUSEUM'S TICKS
    (TICK sets g_tick_event: the next frame begun when the next tick has come, at once if it came during this one).
    And exhibit.gd's steady delay can come DOWN again (_late_n / _late_slow): it went up on misses, but once a picture
    was never due-and-missing the windows that bring it down never filled - Polybius's came 2 ticks after theirs and
    were shown 3 after, for good (every take() game had this: T2K, T3K, Revolution, Space Giraffe, the iPad ...). Now a
    tick less when, of 120 pictures come, at most one came too late for it. Results (120 Hz): Polybius 120 fps, a new
    picture every frame (598 of 599 held 1 frame), shown 2 ticks after its own (its frame is 5.8 ms + 2.5 read, a whole
    tick: the least); I, Robot and Akka Arrh likewise, the museum's arcade 1.2 ms a frame. Polybius's own drawing is
    the limit (the museum's graphics on low halved the museum's GPU time and changed nothing for it). Tried and
    dropped: the read into a pixel-pack buffer taken after the next tick (the light games' pictures a frame later,
    Polybius's no sooner). Not done: the games drawing at 1280 x 720 (they choose their own size - Polybius 1920 x
    1080, Akka Arrh the screen's 3840 x 2160 - and keep no settings file: only by faking the screen's size to them).
  - THE ARCADE'S INTROS (owner: "skip their intro videos and warnings", the launcher's too - NOTES.md "AKKA ARRH AND
    I, ROBOT: OUR HELPER"): src/intro_skip.h, installed by the stand-in's DllMain (a table by exe: Akka Arrh, I,
    Robot) - the game's clock x12 to its title, its frames unpaced and its sound off meanwhile (intro_skip::Fast()).
    Seen (--x=warp24,arcadeN,arcsave: the played game's picture every half second for 40 s -> logs\shots\arcsave_<id>):
    Akka Arrh's title at 4 s (was 22), I, Robot's at 2.5 (was 13). Their starts measured first: Akka Arrh - the
    photosensitivity warning 1-4, Atari, Atari 50, Llamasoft, its logo 6-21, the title 22; I, Robot - the warning 1-3,
    Atari, Llamasoft, its splash 4-12, the title 13; Polybius - its splash 1, the autosave warning 2-4, "Llamasoft
    presents" 6-14, the title 15 (left as it is, owner: "polybius is very short"; no clock it imports times it).
  - THE HAUNTED CABINET (owner 2026-12-18: "Polybius is a haunted arcade game ... morph from 2D in the Arcade to be
    fully inside the game world using its VR mode"; the owner's calls: VR mode from the start, out = back at the cabinet still
    playing, the pause = free flight): haunt.gd, owned by arcade.gd for Polybius's cabinet; the game is a vr_game.gd
    (kind "polybius": its Steam folder - section 15 THE STEAM GAMES -, "-mode 1", the 1.8 stand-in pressing "VR Mode"), its head set by haunt.gd
    (head_override), its eye picture GAME_FOV high (fov_override). States: CAB (the view LEAN_OUT in front of the
    screen, LEAN_EYE up, looking down into the well) -> after INTO_AFTER s of pictures (5: testing; the owner's 30 to
    come) WARP_IN (the view onto the screen's axis till it fills the view, the picture swirled out over the view, the
    head CAB -> PLAY) -> INSIDE (the viewport's disable_3d: nothing of the museum drawn; the other cabinets' films
    paused) -> L3 PAUSE (the game's Y; flight: left stick along the look, right stick the look, LT / RT down / up) ->
    A BACK (the head eased home, Y again) / L3 "POLYBIUS HAS YOU": the sides pulled in, a hidden bar (PRESSES 7, decays
    after DECAY_AFTER) -> WARP_OUT (torn in and shrunk back into the screen; the game unpaused) -> CAB, free of it
    until the cabinet is left. All from the cabinet's own screen and front: it works wherever the cabinet stands.
    Seen (--x=warp24,arcade2,haunt[,hauntlate: A at the cabinet into a level, the warp at 30 s]; shots haunt_*.png in
    the userdata): every stage, the flight moving the view, the escape back at the cabinet; nothing left running.
    The play head: 1.2 up, pitched -0.4 (at -0.12 the ship sat at the view's bottom edge; at -0.4 mid-view).
    hauntnogame: the cabinet's view, no game. arcsave (with hauntlate: 30 s at the cabinet, nothing pressed): the
    game's own pictures of its start, every half second -> logs\shots\arcsave_polybius.
    OWNER'S FIRST PLAY (2026-12-19): (1) "the screen is small and placed seemingly standing up inside the machine" -
    the 16:9 strip across the portrait glass: now the glass is the screen ("fill_glass": the middle of the picture
    across it, the film fitted in; the lean-in fills the view with the glass - the overlay's middle, no jump). (2) "play
    feels slow, at least 2x slow": its engine moves its world a step per frame, not by the clock - held to a head every
    second frame (the even pace's choice) its intro's "Llamasoft presents" ran 18+ s; told 60 Hz (BLC_VR_HZ -> the
    stand-in's Prop_DisplayFrequency, which it asks: property 2002) it paced itself to 60 but stayed as slow; a head
    every frame (vr_game.gd _fixed_beat: Polybius, Moose Life) - twice as fast, ~119 pictures a second (its frame ~8.4
    ms of 8.3: the game the limit), the speed it has flat at 120. (3) its pause is Start, not Y (vr_game.gd
    _pause_button). NOT SEEN: Start pausing it (the pictures can't tell).
    THE WAY IN WITHOUT THE SWIRL (owner 2026-12-19: "I don't think we need the warp into 3d, are we able to make the
    world just fade away as we pull into the VR play position?"): the arcade's lamps go down as the view pulls in
    (arcade.gd dim; the screen, unshaded, stays bright), and once the glass fills the view's height the rest of the
    picture fades in round it (its middle is the glass's). The way out keeps its tearing; the lamps come back with it.
    THROUGH THE SCREEN (owner, the same day: "very obvious black bars at the side of the screen in the handover ...
    pull in through the screen like an effect in an old movie, and the world beyond has been 3D all along"): the glass
    turns into a window in the first fifth of the way in (arcade.gd portal: the picture by place on the view, as the
    overlay has it), then the room dissolves into the game's world round it as the view pulls in (the overlay 0.22 ..
    0.68 of the way) - no dark sides; the way out the reverse. THE LOOK: inside, the right stick turns the head
    (LOOK_YAW 1.3, LOOK_PITCH 0.8; the game gets no right stick), drifting back behind the ship when let go.
    Seen (haunt_window / lean / through / morph / look .png): the window, the room dissolving, the look turned right.
    THE GAME'S OWN CLOCK (owner 2026-12-19: "I can feel it fluctuating with framerate changes ... users playing this on
    all sorts of refresh rates, 60 and 144 ... elastic game timing is not acceptable"): timed by its intro (nothing
    pressed; --x=warp24,arcade2,arcsave,hauntlate[,ghz90|ghz100|ghz144]; GODOT_PRE=--max-fps 60 for a 60 Hz museum),
    the engine moves by the clock but takes at most ~1/120 s a frame (its frames at 60 a second: half speed; at 120
    and at 144 the same). Now its frames are not the museum's: the stand-in starts them on its own clock
    (BLC_VR_GAME_HZ, vr_game.gd GAME_HZ 144 - a ceiling) and its hidden window's swap no longer waits for the screen
    (NoVsync: wglSwapIntervalEXT(0)) - it then holds itself to 120 (its own limiter); the museum shows the newest
    picture each of its frames. Seen: its intro's timing the same with the museum at 120 and held to 60 ("POLYBIUS"
    formed at 18 s, the title ~20). Moose Life (the same engine) likewise. Only a PC that can't draw it at 120 slows it.
    GOAT UP TOO (owner 2026-12-19: "reporting 120fps but the gameplay is slow and not smooth. This was fine
    yesterday"): Minotaur Arcade is the same engine, and THE EVEN PACE (above, 2026-12-18 late) had settled it on a
    head every second frame - 60-70 pictures a second, so about half speed (the owner's play the day before was before
    that: pictures as they came, 1-2 frames each - faster, with the skips). The owner's own log showed it (the
    stand-in's "waiting for the head" 8-9 ms of every 16). Now every stand-in game is on its own clock (vr_game.gd
    _fixed_beat: all but TxK, which has its own helper and keeps the even pace): Goat Up, Gridrunner 2018, Moose Life,
    Polybius. It holds itself to 120 as Polybius does (8.3 ms a picture with our clock's 144 as the ceiling).
    AND TWO PICTURES HELD (exhibit.gd hold_most 2): two clocks at nearly one rate - the game's pictures came two
    inside one museum frame, then none (40% of the museum's frames without a new one, the rest showing the newer of
    two: 120 made, ~85 shown, 1x 40% / 2x 58%). With the one left over kept for the next frame: 95-96% of pictures
    one frame each, the rest two (the game a shade under 120 beside the museum: its work 8.2-8.5 ms; the museum
    116-120 fps there); a picture is at most a frame older for it. Measured (--x=warp21,goat,goatsig,cadence
    [,paced: the old way][,hold1: one held]; goatsig writes the game's picture as 32 x 18 greys every 0.1 s, nothing
    pressed past the game select - how much it changes between two is its intro's speed; tools: none, a few lines of
    numpy): paced 2.9-3.0, own clock 4.7-5.0, the same with two held. NOT TRIED with a pad; Gridrunner 2018 and
    Moose Life not run again (the same code path); the extra frame's feel is the owner's to judge.
    GOAT UP OFF A METRE THROUGH THE LANDING'S DOOR (owner 2026-12-19: "goatup seems to run when we're in the arcade
    ... might be what was hogging performance in the arcade"): room7.gd kept it on all down the corridor and in the
    arcade (zone HOLO, not in the holodeck) - a second game at 120 pictures a second beside the cabinets'. Now on in
    the Tower, on the bridge and in the corridor's first metre only (p.z > room8.z0 - 1; closed 2 s after, as
    before). Seen: --x=goat,warp25 (the landing) starts it; warp24 (the arcade) and warp22 (1 m in) never do. The
    arcade's pace with it gone: not measured again.
  - THE TOWER'S DOORWAY: its floor disc's rim (out under the wall) was at y 0 in the catwalk's deck - now 5 mm down.
  - GRIDRUNNER++ OPENED OUT: the wide glass rises over the model's highest point and the model is hidden while it is
    out (pocketpc.gd body / body_top) - its sides stood through the picture.
  - THE HANDHELDS CHOSEN (inventory.gd select / take_out): walking, LB / RB move a yellow glow round the carried icons
    (bottom right; wraps), Y (keys: I moves, Y takes) brings the highlighted one out; L3 puts away (it stays
    highlighted). Seen: the glow round the Pocket PC (--x=warp14,ppctake,ppcstow).
#### WHAT LIES UNDER THE TEMPEST ZONE (2026-12-17; owner: "are there any other areas affected by height aware issues?")
The plain (room4 allowed: x sx1-40 .. sx1+100, z +-50 round the stairs) lies over the bedroom, much of the hall, the
second room and the Pocket PC gallery. Every check of "the visitor is here" gone through for one that looks at the
floor plan only:
- FIXED: room 2's contains (its Psychedelia wall woke under T3K's station - the frame rate), its _at_box (the Batalyx
  prompt, earlier today); room 3's contains (the desk's and wardrobe's prompts and A); main.gd's screens' marks (A:
  play), the lawn's (mow), the round columns (pushed out of them, invisible on the plain) - now the ground floor's
  only (y < 3).
- ALREADY HEIGHT-AWARE: _zone_of (room 5, 6, 7's zone_at: y > 1.2 none of theirs; room4 first: up = the zone), the
  rooms' allowed, room4's own; room 6 and 7 lie east of the plain's edge. room3.inside only counts below room4 in
  _zone_of, and the bedroom's quiet takes the zone in on purpose.
- main.gd _zone_map's letters: 8 for 9 parts since Revolution's (an error: --x=zonemap printed nothing) - fixed, with
  R. New test: --x=galwalk (the gallery walked on three lines: the zone, the lights shown by part, room 6's void).

## 2. THE WAY IN: 3D LABYRINTH (labyrinth.gd)

### Now
- The museum starts inside 3D Labyrinth (retro8, port 47802), its screen a box in the middle of the view: ANY BUTTON
  steps (any key, pad button, d-pad, stick or trigger; Start / Esc skip), and with each of the four steps to the dead
  end the box grows until it fills the view's height (the first step drawn at the original's pace). At the dead end any
  button again: the takeover - the same place built in REAL 3D (owner 2026-12-20: "as close to the original game as
  possible, just in a real 3d environment"; every texture fixed to its wall) under our CRT++ pass (crtpp.gdshader):
  the eye where the dead end is the size the game draws it, the lens's middle where the game's view has it (above its
  line), so the picture cross-fades into ours in place; the black round the game's view opens out to the edges (no
  zoom), then a quick turn right in place (0.4 s). The game's line (YOU ARE FACING WEST, then NORTH) is drawn in the 3D
  view (laby_band.gdshader), so it is the corridor's own brown. Three steps (a step each button, held = walking), then
  the door opens by itself and the walk goes on through it into the hall: the hall's light falls through the doorway
  onto the corridor's floor, the leaf's shadow sweeping off it (laby_floor.gdshader + laby_light.gdshaderinc).
- The look (laby_wall.gdshader, laby_art.gd made by tools/museum/laby_art.py from the game's own screens): each wall
  one look by its place, as the game draws walls facing the viewer and along the corridor - the dead end and the door's
  wall the game's brick, walls seen only through side openings its finer brick, the corridor's sides brown with white
  lines at each cell's edge and along the floor and ceiling (never thinner on the view than a pixel of the game's).
  Bricks world-fixed and sharp (owner's choice; they may shimmer a little far off). The dead end has the game's llama,
  the door's wall its skull and PINK FLOYD THE WALL; the cell before the door's has the game's side opening west,
  its far wall brown with lines (a way on suggested; the game's finer brick there read poorly through the tube, owner
  2026-12-20).
  The game's view is far flatter than any lens, so its lines sit close: the cells along the corridors are shallower
  than wide (DEEP 2.45 m against 4.9; owner's choice over a long lens), the corridor as wide against its height as the
  game's view (4.9 x 2.81 m), the eye at half the height, the museum's own 72-degree lens. Colours matched to the
  game's picture through the pass (BROWN 99, 51, 4; white 1.7 over the tone mapping; the hall's bloom off and the
  tube's halo 0.06 while the corridor is drawn alone). The corridor on render layer 20, drawn alone until the door
  opens. --x=labseq: a picture every 10 frames to <userdata>/labseq (with --auto-intro).
- Tried and dropped (2026-12-20): a long-lens start and a dolly zoom up the corridor ("pull zoom and then turn doesn't
  look good"); the game's own projection in the shaders (exact to its screens, but brick slid over the walls as they
  neared: "textures should always apply to a surface"); a shaft of the hall's light in the air (flat planes).
- Open: through the corner's side the game shows its finer brick, ours the corridor beyond in brown; can't walk back
  into it; room8's holodeck face of the door keeps the first corridor's 3 x 2.7 m brick.

### History (the entries as they were written, in the old file's order; #### = the section they came from)
- THE WAY IN, a spike (2026-12-15; owner to walk it): src/museum/labyrinth.gd + brick.gdshader. The museum starts
  inside 3D Labyrinth: the real game (native, the exhibit link, port 47802) over the whole view; the first step
  forward drawn at the original's pace (the tick's flags bit 6 -> retro8 g_original_pace: no free lines), the next
  three at once; at the dead end PUSH RIGHT! flashes, and on the push the picture fades into the same corner built
  in 3D (the game's brown, white lines along the edges and up the walls at each cell, white brick end walls), the
  view turning right; four smooth steps (one a push) to a door; A opens it and the view goes through into the
  hall (the back wall has the door's hole; the hall's sound - bus "Hall": the films' sound, the lawn's music - is
  shut out until the door opens). Esc / Start skips; --auto-intro walks it; a test that places the visitor has none.
  The game's place: MAZE 11, at 8,4 facing west - four cells to a dead end at 4,4 whose only way on is right
  (north), a corridor four cells long (found by reading all 18 mazes out of the game's memory: BASIC's M% array).
  The start is a saved state made the first time by retro8 without a window, its keys by script (START_KEYS).
  retro8 tells the museum the BASIC line and PX / PY / DI ("V20S" in ExhibitState): a step is counted when the
  place changes and the game is back at line 27 (its key wait); a held key is one press to the game, so the museum
  lets it go between steps.
  OUR CRT++ LOOK OVER THE 3D CORRIDOR (owner 2026-12-15: "to keep it consistent", until the door):
  src/museum/crtpp.gdshader, one pass over the finished view (a ColorRect on canvas layer 4, under the game's
  picture) - src/shaders/crt.frag.hlsl + psy_mix's colour bleed with src/crt.cpp's defaults: 220 scanlines (the
  VIC's 184 over the picture's share of the height), the grille, halation from the view's own mipmaps, the colour;
  no trails (they show only where the picture is dark, and it nowhere is). Its `amount` fades to 0 from the door to
  1.5 m inside the hall. BROWN (75, 38, 3) is tuned so the corridor comes out of the pass as the game's picture
  shows its brown (146, 46, 5 there; 145, 46, 8 here). A change to the shared CRT defaults needs copying here.
  Rough / not done: the turn is a cross-fade (the game's perspective is not a real one: each cell a character
  narrower); the 3D walls carry no graffiti (the game's last view may: the llama); the game's picture has black
  round it (retro8 shows the screen without its border); the door stays open behind the visitor and the corridor
  can't be walked back into; "PUSH RIGHT!" and the prompts are in Godot's font, not the VIC's; no sound of our
  own (the game has none); the first-step drawing takes ~3.5 s and can't be hurried.

## 3. THE FIRST HALL: THE GRIDRUNNER WALL, THE LAWN, THE TEN SCREENS (main.gd, screen.gd, lawn.gd)

### Now
- THE MARKS on the floor (GitHub #3, 2026-12-31): Llamasoft's sheep, as Space Giraffe and Gridrunner Revolution open with it, glowing,
  its head towards the screen, a corner's towards the corner (screen.gd _mark; out of Deflex's title picture: tools/museum/floor_mark.py).
  Every screen that has a mark, the corridor's and the second room's too. Test: --x=atscreenN,markview,pitch-22.
- THE GRIDRUNNER WALL: Gridrunner VIC-20 (cropped, 16.6 x 10.3 m), X cycles six versions (Gridrunner VIC-20 / C64 /
  Atari 8-bit, Matrix VIC-20 / C64 / C16); asleep as a film (Museum\loops), live within WAKE_AT. A on its mark plays;
  seats on R3 (Close, Full height, Only the game, Balcony, Where you stand).
- A SCREEN'S VERSIONS (owner 2026-12-20: "the option to pick some alternate versions ... press X"): main.gd VERSIONS,
  by the screen's game (the hall's ROOM, room2.gd GAMES) - the first the one shown: Deflex V (VIC-20; was Super
  Deflex's screen) / Super Deflex (ZX), Laser Zone C64 / VIC-20, then (the owner, the same day) Defenda / Andes
  Attack (both VIC-20: one tile in the launcher), AMC C64 / Atari 8-bit, Rox 64 (C64) / Rox III (VIC-20: one tile),
  Metagalactic Llamas C64 / VIC-20, Hellgate C64 / VIC-20 (the hall); Voidrunner C16 / C64 (the second room). The
  first of each as it was. Hover Bovver's lawn stays the C64's (owner). X on the mark: the next (screen.gd
  next_version, as the wall's); a version's dim its own (both Deflexes 0.45: white pages). Their links from
  VERSIONS_PORT 47910 (set_up_screen hands them out: 47910-47917 now). Films: 30 s placeholders by the scripted
  player (record.gd --auto --frames=1800, 640 x 480) - Deflex V's sits on its questions, Rox III's opens on the
  VIC-20's white BASIC page for a few seconds. Tests: --x=atscreenN[_V] (on screens[N]'s mark, its version V: 1
  Deflex, 3 Defenda, 6 Laser Zone, 8 AMC, 9 Rox, 10 Metagalactic Llamas, 12 Hellgate, 18 Voidrunner - since
  2026-12-20's two more in the hall)[,nextver][,ask] (logs\versions).
- THE HALL'S PLACES REDONE (owner 2026-12-20, "moving screens mostly"): HEADBANGERS HEAVEN OVER THE WAY IN, very
  large ("centred, leaving about 2 metres to the side next to the hanging wall sections"): 17.6 x 13.2 m, its foot
  2.65 m (over the door's frame), its top 15.85 (under the roof; the last truss, 3.9 m out, clears it from the lawn
  and beyond) - 2.7 m each side to the upper walls (wider would not fit the height at 4 : 3); its black left to the
  wall as before; its game 1920 x 1440; its mark 12 m out (z 19.9: back far enough to see it). LASER ZONE in its old
  place (the west bay by the door; Laser Zone's old place, the crossing's west wall at z 20, now bare). BLITZKRIEG
  and TRAXX (VIC-20, new to the museum) on the wall of the way in, in its corners at right angles to Laser Zone and
  Hellgate (their middles 1.6 m + half a screen in from the side walls). EACH CORNER ONE MARK for its two screens
  ("the same spot could work for both games in that corner depending on which game the player faces"): 5.6 m out
  from both walls (screen.gd spot_shared / spot_at; the side wall's screen draws it), A plays the one faced most
  (main.gd _mark_screen). ATTACK OF THE MUTANT CAMELS and ABDUCTOR swapped. The parade's figures moved with them
  (Laser Zone's over its bay, Headbangers' where Laser Zone's was, AMC's and Abductor's swapped). Blitzkrieg's and
  Traxx's films: 30 s placeholders (as above). Tests: atscreenN (4 Blitzkrieg, 5 Headbangers, 6 Laser Zone, 7 Traxx,
  12 Hellgate), --x=facing (prints the screen A would start); logs\reader c_blitz, c_lz, c_traxx, c_hell, c_hh,
  door. LATER THE SAME DAY (owner): ATTACK OF THE MUTANT CAMELS to Laser Zone's old place (the crossing's west wall,
  z 20), THE ATARI 8-BIT'S FIRST (VERSIONS amc_a8_native, then the C64's); RATMAN (VIC-20, new to the museum) in
  AMC's place on the east wall (z -15.5), "the last game" - last in ROOM, out of the years' order (screens[13]); its
  white field dimmed 0.45 (ROOM's fifth value) as Deflex V's; its film a placeholder. The parade: Ratman's figure
  over the east aisle, AMC's where Headbangers' was (Headbangers has none: its screen over the door). Seen:
  logs\reader amc_w, ratman_e. Then (owner, the same day): RATMAN'S FIGURE was its icon's whole tile (the game's dark
  man on its white screen): main.gd _cut_out - an icon with no clear pixels has its ground (the corners' colour)
  cleared and the figure drawn white. THE ANDES IN NEON ("the vector shape white mountains and stars from
  Defenda/Andes to dress up the dark upper area between the two ceiling overhangs on the left side ... slightly
  glowing white neon pipes and bulbs"): the crossing's west wall, over AMC, HB's screen and
  Abductor - 58 columns of Andes Attack's own landscape map (VIC-20 $3200, row x $B0, rows 1-19, taken from a RAM dump;
  Defenda's the same): its rising / falling line characters ($57 / $5F) one white neon tube (main.gd NEON_RANGE,
  _neon_range: 0.36 m a cell, its foot 7.6 m - the overhangs' soffit - 0.16 m off the wall on dark clips, rounded at
  the bends), its stars ($49) bulbs (one beside the line left out). Dims with the hall's accents. A wash lamp's rod
  crosses it from some places. Seen: logs\reader neon_a, neon_b2, neon_l, rat_fig. OPEN: Headbangers' film was recorded at 640 x 480 - at this size a 960 x 720 one would be sharper
  (record.bat headbangers_heaven_zx_native 960 720).
- THE PLACARDS (owner 2026-12-20: "the text formatting of the Vic and C64 info panels is poorly formatted. Let's make
  it look more like a real museum ... use that look for our info panels going forwards ... classic and clean with a
  hint of retro ... the design ethos from the Collection key art"): drawn by tools/museum/plaques.py (PLAQUES: a
  dict each) into Museum\art\plaques\<name>.png, hung by Look.placard (a light box in a slim frame, its true colours
  under the corner's red wash) and given to the reader (A reads it close). THE LOOK: warm paper; across the top the
  key art's field (its orange, its scanlines) with the name in its pixel letters (tools/steam_art.py FONT - the rest
  of the alphabet and the digits added 2026-12-20; the key art itself unchanged, checked) and our llama; a tracked
  orange kicker (what, who, when); Inter for the text - a paragraph, then LLAMASOFT ON THE ... (a year in orange, a
  title; from the catalogue's years), AT A GLANCE on the right (facts between fine rules); the museum's name and a
  scanline strip at the foot. The VIC-20's and the C64's: 3.6 x 2.4 m, their foot 0.95 m, dimmed with the hall's
  lamps as the light boxes were (reader.set_scale). A NEW PLACARD: a dict in PLAQUES, run the tool, Look.placard +
  main.reader.add. Seen: logs\reader placards, vicread.
- THE ROOM (rebuilt 2026-12-18, the overhaul's stage 2; owner: "completely reconceptualise the space ... a wow
  moment ... a cross between a museum, an arcade and a celebration ... the Gridrunner screen and the HB floor are the
  stars"): AN ARCADE CATHEDRAL in the old envelope (44 x 64 x 16 m; door, big screen, lawn, house, arch where they
  were). THE NAVE (x +-NAVE 11.5, full height): from the door straight to the Gridrunner wall, nothing between; a
  grid of orange neon under its roof. THE AISLES (beyond the piers, white soffit at AISLE_H 7.5): the ten screens,
  now 5.9 x 4.4 m in black cases (screen.gd cased / deep), on the dark outer walls - east aisle Super Deflex,
  Abductor, Defenda and the two machines on their plinths with light-box cards at its north end; the crossing's west
  wall Laser Zone, HB's own screen, AMC; west aisle Rox 64, Metagalactic Llamas, RMC up to the Sheep corridor's arch
  (the exit); Headbangers Heaven and Hellgate in the bays by the door. (Since 2026-12-20: THE HALL'S PLACES REDONE
  and THE PLACARDS above.) THE CROSSING (z 1..23, wall to wall): the
  lawn, the house on its flat east wall (x 16.5; the block behind it closed), four voxel trees on its corner piers,
  and THE SKY over it - a sheet of light, blue with square clouds (_sky), flush with the roof's deck and down the
  house's wall behind the house; a slanted sun lamp: a garden in daylight in the arcade's night. Piers (owner
  2026-12-18): nave side flush with the upper walls, none across the parade - the four trees' and one a side at z -20.
  WALLS deep teal (owner 2026-12-18: black swallowed the black-backed games), each screen's wall washed by a warm
  spot from the soffit; the screens' own lamps 2.4x (Screen.lamp_boost), the big wall's 40 (was 26). No grid over the
  way in. The lawn's music 30% louder (LAWN_MUSIC_DB).
  package must carry them) as 6 m figures of light on the nave's upper walls (_figure).
- THE SECOND PASS, THE ARCADE AS THE BAR (2026-12-19; owner: "the arcade feels genuinely real ... keep the utility
  and general design ... the HB sky element should have a CRT effect on it like the house sprite has ... a little
  bright and too even ... atmospherics and a sense of the space as being filled with air and light and sound ... a
  real wow moment"). BUILT, FOR THE OWNER TO WALK - seen in scripted pictures only (logs\hall2), nothing by pad or ear.
  - THE SKY IS A CRT (hall_sky.gdshader, both sheets): its blocks are character cells as the house's are - eight
    scanlines to a block that thicken with brightness, the colour bled at a cloud's edge, the grille, a halo; each
    pattern fades to its average where the view is too far to draw it. THE CLOUDS DRIFT east (CLOUD_SPEED 0.11 m/s;
    the wall's sky a third of that).
  - THE SUN stands over the sky (SUN_AT: 30 m above the roof, over the west wall, 35 degrees off the vertical; a
    13-degree spot) and shines through the crossing, whose roof deck is now open: the glazing bars' and purlins'
    lines on the floor, the trees' long shadows towards the house, THE CLOUDS' SHADOWS drifting over the lawn (a
    shadows-only box over each cloud's row: _sky_drift; faded out while the lawn is played). The lawn lies in its
    pool; the concrete round it falls away into the sky's blue.
  - ITS SHAFTS (hall_shafts.gdshader, _build_shafts): sheets through the crossing, a set across and a set along; at
    each point the light is what the sun sends there, followed back up its ray to the sky - none under a cloud, less
    under a bar, none outside the cone. They lean as the sun does and the clouds' gaps move through them. Off with
    the menu's Haze. (Godot's volumetric fog alone gave a grey veil, not shafts: the beam is 20 m wide.)
  - THE AIR (_fog, hall_k): a thin volumetric haze in the hall alone (HALL_HAZE 0.002; not in the way in, not past
    the arch) - the lamps' cones hang in it, the far end is softer. Dust drifts in the sun (hall_set.gd _motes).
  - POOLS, NOT A WASH: the nave's pendants are 26-degree cones (were 58), none over the crossing (nothing hangs from
    a sky; the lawn's own hanging lamp went too), the ambient a third of what it was (HALL_AMBIENT 0.022); the
    crossing's three screen washes sit on arms from the wall; the wall of the way in is washed 3x stronger.
  - THE HALL AS A BUILDING (hall_set.gd; --x=noset): concrete pilasters between the screens (to the soffits; to the
    roof on the crossing's west wall), a dark skirting, a steel edge to each soffit; six oak benches (down the
    nave's edges, two facing the lawn: in main.solid); an EXIT box over the way in, call points, extinguishers, a
    fuse box, cameras (Poly Haven's, as the arcade's).
  - THE SOUND: a reverb on the Hall bus (the films and the lawn's music ring in the room; wet 0.2 in the hall, 0.06
    away - the second room's screens share the bus) and the air's own low sound (brown noise made at start, -31 dB;
    --x=noair, noreverb). Live games' sound comes from retro8 itself: not in the reverb.
  - COST (4K, the owner's PC): the way in 5.55 ms GPU (was 4.7), on the lawn 6.3 (6.1), the nave 5.8, an aisle 5.3;
    CPU 0.9 -> 1.2-1.3 ms (the sun's shadow map is redrawn every frame now the clouds move: the lawn's 840 cells).
    effects0: 3.25.
  - TESTS: logs\hall2 (k_in, k_lawn, k_nave, k_aisle, k_low; m_intro, m_lawnplay, m_wallplay); --x=noshafts,
    noclouds, stillsky, nohaze, noset, noair, noreverb.
  - THE OWNER'S LOOK (2026-12-19, later): "the sunshafts are a little strong and there are horizontal lines in it as
    we look around. Let's reduce the strength by around 40%": SHAFT_POWER 0.034 -> 0.0204 and the sun's light in the
    haze SUN_SHAFTS 0.3 -> 0.18. The lines: each sheet ended at the floor at 60% (a level line per sheet, one behind
    the other) - now it fades right out over its last 1.5 m (1 m under the roof); and the glazing bars that run
    ALONG a sheet shaded it in level stripes - a sheet now carries only the bars that cross it. Pictures only
    (--x=view_0_0_-12_180_10, before / after); if lines remain as one turns, the haze's own slices are next to look at.
    THEN (owner: "the stepping is still in the shafts ... a strip of individual sheets stitched together. Let's make
    it so they tile cleanly"): NO SHEETS NOW - one box over the crossing; the shader adds the sun's light up along each
    line of sight through it (20 steps, each pixel's start offset: a fine grain, no bands; the glass's unevenness a
    noise picture made once - 40 steps with it worked out at each cost 3 ms of a 4K frame), as far as the first thing
    behind (the depth picture). The same light_at() as before, both sets of bars again; / 3 keeps the sheets' strength.
  - CALLS: the shafts' strength (SHAFT_POWER: they veil the Gridrunner wall a little from the door); the sun's
    side and height; the bars' shadow lines across the lawn while it is played; the air's sound and the reverb by
    ear; the EXIT box (a museum's door has one - or not here); the benches' places.
  - OPEN: the walls are still plain teal plaster between the pilasters (art from the games: stage 3); nothing under
    the roof but trusses (ducts would hang in front of the parade); the upper nave walls are black.
- THE TEN SCREENS (screen.gd: film always, live only on A at the mark; LIVE_MAX 3 games).
- THE FILMS OF THE GAMES' OWN PIXELS (2026-12-22, a trial; owner: "these games have black backgrounds, we get a lot of
  artefacts"). The Theora films hold the finished CRT picture: noise in the blacks, colour smeared at edges. A .film
  (tools/museum/film_pack.py: its layout) holds the game's flat picture, lossless (zstd, a quarter second a piece), and
  raw_film.gd draws the CRT as it plays, in the video player's place in screen.gd; a game without one keeps its .ogv.
  - By itself (2026-12-23, the last four: Sheep's corridor, Syncro, Torus, Torus Two): record_session.gd --games=ID --all
    --auto=60 with --hold=left --skip=8.5 --size=1280x960 (Sheep: flown left, fire tapped, no title) or --still --skip=2
    (the demos). The videos they replace stay in Museum\loops, never shipped. --x=videofilms shows them.
  - Recorded by record_session.gd (film_session.bat): takes in Museum\film\takes (the masters, never shipped).
  - The nearest FILMS_NEAR (2) have the whole CRT, the rest THE FAR LOOK (scanlines, one 640 x 480 pass, its colour
    and light matched to within ~10 %); drawn only as the picture changes. main.gd _films_near.
  - Measured (this PC, 4K, the way in, all 13 hall films forced on; scripted 8 - 20 s films): the CRT passes 0.28 ms GPU
    (all near: 0.66), the films' decoding 0.5 ms -> 0. Sizes 0.1 - 9 MB a minute (Voidrunner). The Deck, Gridrunner's
    alone: 59.4 - 60 fps round the hall; the video films left cost it 2 - 3 ms of processor a frame.
  - Each picture has its own size and look (a game may frame its screens differently). Deflex V / Super Deflex:
    retro8 --exhibit-raw=always (their helper marks not drawn). The performance log: "the games' own films".
  - Packaging leaves out the old .ogv / .ogg / small copy of a game that has a .film.
  - Measured with batches 1 and 2 in (22 Dec, the hall). The Deck (36 s, Medium, 85 %): 58.3 - 59.7 fps, slowest 1 %
    39 - 55, 1 - 11 frames over 20 ms in 10 s; gpu 7.4 - 10.2 ms, of it the films' CRTs 2.0 - 4.4 (1.1 - 2.8 films,
    about 2 ms for each whole CRT); the video films left 1.0 - 2.5 ms of processor. With Gridrunner's film alone: 59.4 -
    60 fps, slowest 1 % 54 - 60, 0 - 4 over 20 ms. The PC (4K, High): 119 - 120 fps, none over 20 ms, CRTs 0.19 - 0.37.
  - All 32 in (23 Dec): batches 3 and 4, 61 - 68 s each, 0.2 - 11.9 MB (Voidrunner C16 the largest); the smoke walk
    passes with them (the PC). The Deck with all of them: not measured yet. Most C64 / C16 films start with a moment of the
    machine's own start-up screen, so it shows at each loop.
  - THE PICTURES MADE ON THE WORKER (2026-12-26; the Deck's 11:33 and 16:06 walks: the hall and the second room at 60,
    but 36 - 50 frames over 20 ms in 10 s from the Sheep corridor to the second room's doorway, both walks - the
    frame 17.6 ms there, "other nodes" 4.7 - 6.1 ms of it against 1.9 in the hall, the films and CRTs it names 2 of
    them). The rest was raw_film.gd on the museum's thread: each picture cut out of its piece and copied into an
    Image, 4.9 MB a frame for the corridor's 1280 x 960 film, 60 a second. The worker that unpacks a piece now makes
    its Images too; the museum's thread only puts one on its texture (crt_look.gd put_image). The performance log
    times it: "their pictures put N ms (pictures a frame)". Here, acting as the Deck (MUSEUM_TEST_SCREEN=1280x800,
    --x=nointro,deck,maxfps60,route2): the corridor 1.63 -> 0.50 ms a frame ("other nodes" 2.6 -> 1.6), the hall
    0.63 -> 0.19, the second room 0.25 - 0.39 -> 0.08 - 0.12. --x=filmcopies: before. The corridor's picture looked
    at (logs\route2e\corr.png); the smoke walk passes. ON THE DECK the same day (the 16:31 and 16:33 walks):
    the corridor 4 and 22 frames over 20 ms in its last 10 s (were 36, 41), the second room's first 10 s 17 and 24
    (were 39, 50); "their pictures put" 1.35 ms a frame in the corridor, "other nodes" 4.0 (was 4.7 - 6.1). Halved,
    not gone - and the averages leave 2.6 ms spare, so what is left is single frames. The log now splits THE FRAMES
    OVER 20 ms by themselves ("the N over 20 ms: other nodes ..., sync, drawing, between frames"): the next Deck walk
    says whether they are the museum's thread or the card (full in that stretch: the corridor's whole CRT at its
    size, 5 - 6.5 ms of the films' CRTs). Also seen, 16:33: the Tempest Zone's stairs 67 over 20 ms (worst 72).
    THE 16:38 WALK (owner: "looking very good. Not quite locked, but given what we're doing I think it's very good" -
    LEFT THERE): the corridor 2 over 20 ms. The second room's first 10 s still 30, and they are not the films' pictures
    (0.37 ms): on those frames the drawing is 10.9 ms (7 on the average) and the video films 2.2 (Colourspace's, round
    the bend) - the plaza coming into the picture. The Zone's stairs, 3.7 s: 30, drawing 12.1, its video films 3.5.
  - Tests: --x=testfilms (logs\testfilms before Museum\loops), videofilms (the old ones), allnear, nonear, filmcopies.
- A NEW SAVE'S LAWN (2026-12-22): its game was driven to its first lawn on the visitor's own first visit - bare soil
  for half a minute. The two states and the kept copies now come as a set, Museum\lawn (six files, shipped; made by
  tools/museum/lawn_seed.py: again after a change to c64lite's saved states or the default CRT look), copied into a
  save that lacks any of them (main.gd _lawn_seed); a paused game is left alone.
- THE LAWN'S SIXTEEN GARDENS (owner 2026-12-30: "it just loops the first level"): the game goes on to the next garden by
  itself (16 of them, no. 7 a llama; then round again), but a lawn mown is ~12 s with neither lawn nor house on the screen, and
  the museum took 600 frames of that (5 s at 120 Hz) for the game's end and loaded garden 1. Now the end is what the game
  says it is (lawn.gd scene_over: GAME OVER, or its title; then 6 s). The hedges ACROSS the lawn ($7E / $7F: gardens 3, 5, 8, 13, 15,
  16 - not 1) lay flat: they stand. Test: tools/museum/lawn_check.py [N ...] (smoke museum/lawn).
- THE HOVER BOVVER LAWN: the game's state as a voxel floor, mown in first person (A on it; L3 pauses; X a fresh lawn);
  the house scene cut out on the east wall; its music our own Country Gardens, a piano on an old record.
- THE LIGHT: dark walls, low warm spots down the nave (shadowed), a warm cove and soft lamps per aisle, red round
  the wall, the sky and sun over the lawn; each screen lights its bay in its picture's colour. The neon, the sky, the
  parade and the lamps' glasses dim with the room (accent_neon + accent_neon_base, lamp_glass). The floor: concrete,
  half a mirror of the wall (owner 2026-12-18: the concrete, not boards). 4K, all effects: GPU 6-7.5 ms; effects0 3.
- Owner 2026-12-18: the lawn is played FROM ABOVE by default (lawn_view 1; the rider's eyes the alternate), the lamps
  hanging over it hidden meanwhile (lawn_lamp_parts; their light stays). Lights get a seen source where they can:
  _spot_can - a small black can with a lit glass at each screen's wash and at the lawn's sun.
- THE COST (the performance pass, 2026-12-18; 4K, the default preset): the way in 6.3 -> 4.7 ms GPU, over the lawn
  7.8 -> 5.7, a plain wall 4.5 -> 3.2. It was full-screen work, the same wherever one looked: GI now at half
  resolution, its lights over 4 frames (look.gd, unless gi 2); the big wall's lamps 3 x 2 (were 4 x 3, each reaching
  the whole hall), one of them with shadows (were three); the nave lamps over the lawn without shadows (its sun's).
  What is left: GI ~1 ms, lamps ~1, shadows ~0.6, MSAA ~0.55, glow ~0.4; 840 lawn cells = 840 draw calls (CPU).
- Tests of the look: logs\overhaul\hall (k_in, k_lawn, k_back, j_nave, i_mach, i_exit). A scripted run with a fresh
  --userdata never lays the lawn (setup 1): copy userdata\museum\hover_bovver_lawn's kept files into it first.
  Open: the owner's walk (pad feel, walking round the piers and the house's block); the stale --x=noroom switch errors.
- Tests: --play=N, --x=ask, putdown, nextver, walldump, lawnawake, plainlights. Open: the films are 30 s placeholders
  (record.bat, title to title, to come); the lawn's paused-game wake untested; sound from retro8, not the screen.

### History (the entries as they were written, in the old file's order; #### = the section they came from)
- Seats + drift (owner 2026-12-15): picking up the pad drifts the view to a seat, putting it down drifts back. Seats
  (right stick click / Tab = next; left stick click / E = pad down): Close, Full height (3.5% of the view above and below the
  picture stays room - the owner's figure), Only the game (the room dark), Balcony, Where you stand. A game that
  quits (its menu's Quit) is started again by the museum. Owner's pad test to come.
- CRT++ on the wall (owner 2026-12-15): the exhibit now draws in its hidden window with the CRT shaders (default
  CRT++ for exhibits; the game's own menu changes it) and the picture is read back from the graphics card, the
  window never presented (presenting cost a fixed ~3 ms more). At 1280x960: the game's work ~2.7 ms, pad to picture
  ~5.9 ms median, 97-98% of pictures in the same 120 Hz frame (plain CPU drawing: --exhibit-cpu, ~0.7 ms, 100%).
  1920x1440 costs ~5.8 ms: too slow this way - a sharper CRT picture needs a shared GPU texture, or the shaders in Godot.
- The floor (owner 2026-12-15): treated concrete (src/museum/floor.gdshader: grey mottling, trowel streaks, roughness
  varying; no joints and darker - owner) and half a mirror - the shader bounces the eye's ray to the screen's wall and
  blurs the picture by roughness and distance (no twin under the floor any more; holds in VR). Only the screen is
  mirrored, not the walls or columns. To tune: reflect_gain and the albedo's two greys.
- Spike 2, THE HOVER BOVVER FLOOR (owner 2026-12-15; his pad test to come): the game's lawn as the hall's floor in
  voxels, mown in first person. retro8 sends the C64's state with each picture ("C64S", ExhibitState: VIC registers,
  the screen's characters + colours, the character set, the sprites' shapes; c64lite::VicPeek) and takes commands in
  the tick: hold (no frames run), load / save the exhibit's start state (userdata\exhibit_start.state), volume.
  src/museum: exhibit.gd (one game: process, link, picture, state), lawn.gd (each cell = its character's pixels as
  columns, heights by character: long grass $73, cut $7B, flowers $76, mown flowers $77, hedges $7C/$7D; each sprite
  = its pixels raised by kind: SPRITE_HEIGHTS), main.gd (two exhibits; the lawn at LAWN_AT, 0.4 m a cell).
  The lawn's game is HELD at its start state (level 1, uncut); the first time the museum plays it there itself
  (fire until the main loop's pass count moves, ~12 s) and saves the state. A / E on the lawn = a fresh lawn, you
  are the rider (sprite 0 hidden): the stick drives by where you look, right stick looks (INVERT_LOOK, the owner's
  way), R3 = from above and back, L3 = get off (the lawn goes back to its start). The gauges (rows 21-24 of the
  game's picture) along the bottom; the game as it was on a screen past the lawn. Sound: the game played in full,
  the other hushed; nobody playing, by distance.
  Rough: the figures are plain extrusions of top-down sprites (pillars with a head's height); sprite glides are the
  museum's own easing, not hb_view's; you walk through the hedges when not mowing; other scenes (the house, the
  title) show as a low relief; no start "where you stand".
  Owner 2026-12-15 (after his first go): the PEOPLE AND THE DOG are block figures of our own in the game's colours
  (lawn.gd _person / _dog / _figure: at their sprites' places, turned the way they go, legs by distance moved; the
  mower stays its raised sprite), and THE HOUSE SCENE is a picture on the west flowing wall (now 11.5 m tall): the
  lawn game's picture, cropped to the cells the scene draws in (Lawn.house_box), kept from the last time the game
  showed it. Nobody mowing: the game loops that scene (state 1 = its start; exhibit states are numbered now, the
  tick's byte 31; --set=skip_intros=off for this exhibit) up to the lawn's first frames, so the floor stays a fresh
  lawn, empty of figures. Mowing: when the game leaves the lawn (a mower lost, the next lawn) the view turns to the
  house and comes back with it (_house_pose). First-time setup saves both states (about a minute).
  Owner 2026-12-15 (second go): the lawn a fifth bigger (LAWN_CELL 0.48; heights and figures with it), its colours
  richer (Lawn.pal: the C64 table with more saturation, to sit beside the CRT++ screens), the rider's eyes glide
  (Lawn.eye: his sprite hops from one side of the mower to the other at each turn - the view flicked), and GETTING
  OFF IS A PAUSE: the game is held where it is, figures and all; A carries on, X (F) = a fresh lawn. The house loop
  only runs while no game is waiting. A game over (neither lawn nor house for 5 s) = a fresh lawn.
  Owner 2026-12-15 (third go): THE HOUSE on the EAST flowing wall (the lawn's right: where the mower is taken; that
  wall 11.5 m now, the west one back to 9), and THE LAWN'S MUSIC: the game's tune (voices 1 + 2; its effects are
  voice 3 - mwenge's listing) is not heard (the tick's flags bits 2-4 -> c64lite::MuteVoices, reSID's voice mask)
  and a recording plays over the lawn: Museum\country-gardens.mp3 (the folder git-ignored; without the file the
  game's own tune stays). The file now: "Country Gardens", Alta Hill (piano), Edison 51169, recorded 1922-09-09
  (archive.org edison-51169_01_8585) - the recording free in the US and the UK; the piece is Grainger's setting
  (1918): free in the US, in copyright where the term is life + 70 (UK / EU) to the end of 2031. The other in
  quarantine\museum-audio: the Folk Dance Band's morris tune, Cecil Sharp's arrangement, HMV B.9298 (1940s;
  archive.org 78_country-gardens_folk-dance-band-cecil-sharp_gbia0511689b) - tune and arrangement free everywhere,
  the recording free in the UK, not in the US (to the 2040s). NEITHER SHIPS (owner 2026-12-22: one that may be used
  anywhere, or "our own midi version ... with effects on"): no recording of it is free everywhere, so it is ours -
  Museum\audio\lawn\country_gardens.ogg, 2:32, tools/museum/sounds.py: the plain morris tune in our own setting (none
  of Grainger's), a CC0 sampled upright piano, then a 78's narrow band, wow, hiss and crackle. LAWN_MUSIC_DB -17 =
  as loud as before (the file is 17 dB hotter). The old ones: quarantine\museum-audio\replaced.
  Owner 2026-12-15 (fourth go): the house CUT OUT to the cells its scene draws (screen.gdshader cut_out; no black
  round it), standing on the floor, half as big again (19.5 m wide); the lawn 0.6 m further from the z = 18
  columns (LAWN_AT z 11.4); the four columns round the lawn dressed as VOXEL TREES (main.gd _tree: bark, a crown,
  the white column going on up out of it).
  Frame rate, measured 2026-12-15 (4K, RTX 5070 Ti; --x=notrees,nossao,nomsaa,noglow switch parts off, the stats
  line has the render times): the hall draws in 5.8 ms of GPU time (the trees 0.2 of it, SSAO 0.5, MSAA 0.7),
  0.5 ms CPU. The walking view's missing frames were the museum WAITING for the wall game's picture with nobody
  playing (up to 6.5 ms; Gridrunner's title runs slow): it only waits for a game being played now (120 fps).
  HOW MANY LIVE GAMES (owner 2026-12-15, watching --stress=N: "very heavy, 2-3 max"): the hall carries two or
  three running games, no more. So: SLEEPING SCREENS - a screen nobody is near shows a RECORDED LOOP of its game,
  the CRT++ look baked in (owner: "so it's less heavy"), with its sound; coming near starts the real game.
  - The recorder: `record.bat [game id]` -> Museum\loops\<game id>.ogv (Ogg Theora, 960 x 720, 60 a second; Esc
    ends it). src/museum/record.tscn + record.gd under Godot's own movie writer (no outside encoder; the film's
    size = project.godot's viewport size for the "movie" feature): the game through the exhibit link, its SOUND
    too (the tick's flags bit 5: the samples come with each picture - the frame's header is 24 bytes now - and go
    through Godot's mixer into the film). Paced to 60 a second by hand (the movie writer itself runs flat out:
    136% of real time measured). RECORD FROM TITLE SCREEN TO TITLE SCREEN: the real game starts on its title.
  - The hall: the wall sleeps when its loop file is there (main.gd _wall_upkeep): the loop on the wall (its light
    in the room, its sound by distance), no game running; within WAKE_AT (13 m) of the mark the game is started
    and its first pictures take the loop's place; SLEEP_AFTER (20 s) beyond SLEEP_AT (18 m) with nobody playing,
    the game is closed and the loop returns. Exhibit.sleep / wake. --x=noloops: no loops.
  - Owner 2026-12-15: the loop "glitchy, too slow, the sound distorted". The film itself was wrong, not the hall's
    playing of it: the recorded game kept time by the computer's clock (retro8's timer path: a 50 Hz game on a
    60 Hz "display") while the film was written at 130% of real time - the game ran slow in it, its sound came
    short (114 gaps in 25 s). Now a recording's game time is the film's (retro8: with the tick's sound flag, game
    frames = ticks x game rate / film rate), the film's sound has two frames in hand, and the recorder reports
    "ran dry N times". The placeholder remade: 2 gaps (the game's own silences). Owner to look and listen.
    Seen once in the smoke run after: laser_zone_c64@1490 CHANGED (1.67%), SAME when run again alone.
  - Now in Museum\loops: gridrunner_c64_native.ogv, a 30 s PLACEHOLDER by the scripted player (not title to
    title). Not done: the swap at the loop's end (it swaps as soon as the game is up); more than one screen (the
    wall only - main.gd is still written round one wall and one lawn).
  - THE LAWN SLEEPS TOO (2026-12-15; owner's test to come): no game running, the floor drawn from a kept copy of
    the game's state (the start lawn), the house and the lawn's screen from kept pictures. Within LAWN_WAKE_AT
    (15 m) of the lawn's middle the game is started (state 0, then the house loop as before); LAWN_SLEEP_AFTER
    (20 s) beyond LAWN_SLEEP_AT (20 m) with nobody mowing it is closed. A game left paused is saved first (state 2),
    the floor keeps it as it stood, and the next waking loads it - NOT TESTED (needs the pad). The kept copies
    (lawn_start.c64s, lawn_house.png / .cells, lawn_screen.png in the lawn game's userdata folder) are made the
    first time the lawn is up: the lawn from state 0 just loaded (the loop's own lawn is still being drawn when
    the loop turns back - it is drawn over ~10 game frames), the house a second after its scene is whole (not the
    last picture: that one is mid-wipe). Tests: --x=lawnawake starts it awake; the stats line says asleep / awake.
    Both asleep, a far corner of the hall runs no game at all.
- THE FIRST ROOM, owner's design 2026-12-15 ("8-bit early years"; his text in the session of that date): in through
  3D Labyrinth (the original's slow drawing, then ours, then "Push Right!" into a real 3D corridor and a door); the
  hall as it is - the big Gridrunner wall, the Hover Bovver floor (its screen up only while mowing), the house on
  one wall, on the other medium screens of the early games in the order of their years, each with a panel (year,
  title; a click = controls, instructions, history); every game's sound from its place, fading with distance
  ("busy areas should sound like an arcade"; faked displays are fine as long as the sound is the game's; screens
  can wake for video as one comes near); low light, the games lighting the room; hardware on plinths (VIC-20, C64,
  tapes, disks - an assets pass later); out by an arch left of the wall into a dark vaulted corridor with Sheep in
  Space projected round the vault (a flat view as one of its seats); then the next room (the remaining 8-bit games).
  Games: Super Deflex, Abductor, Headbangers Heaven (its black left out), Defenda, Laser Zone C64, Metagalactic
  Llamas C64, Attack of the Mutant Camels, Rox 64, Revenge of the Mutant Camels, Hellgate (the list may change).
- THE WALL'S VERSIONS (owner 2026-12-15: "any of the Gridrunner or Matrix games ... cycle them on X"): main.gd
  WALL_GAMES - Gridrunner VIC-20 (first), C64, Atari 8-bit, Matrix VIC-20, C64, C16 - through Screen's versions
  (links on 47810 +; _wall_changed after each X: the link, the crop, the floor's mirror). Each has its measured crop (WALL_CROPS, from the game's own pictures: --x=walldump with --auto-play --wall=<id>); the five others use their picture edge to edge, so a thin black band stays at the sides. Films: 30 s scripted placeholders; Matrix C16's sound ran dry 79 times while recording (to look at). The panel
  years for the Atari and the Matrix versions are guesses. Checked in pictures (--x=nextver at the wall's mark).
- THE BIG WALL IS GRIDRUNNER VIC-20 (owner 2026-12-15: "much better" than the C64's): gridrunner_vic20_native,
  the default of main.gd, record.gd, record.bat and museum.bat; its film a 30 s placeholder
  (Museum\loops\gridrunner_vic20_native.ogv; the C64 one is still there, unused).
  CROPPED to what the game uses (main.gd WALL_CROP, measured from a picture: the content is the picture's x 0-0.96,
  y 0.08-0.85) and the screen has that shape, 16.6 x 10.3 m (was 15.24 x 11.43), never stretched; the floor's
  mirror takes the same crop. Another --wall game: its whole picture with black beside it. The room's light from
  the wall still reads the whole picture (its four columns a little off).
- THE HALL'S LIGHT, a first pass (owner 2026-12-15: "an arcade ambience. Classy, restrained but colourful" - green
  round Hover Bovver, red round Gridrunner, low light elsewhere; owner to judge): main.gd _build_accents. The
  truss spots low and warm (0.85, were 3.2), the ambient low and cool (0.07, was 0.3). RED: four lamps washing
  the wall beside the big screen, neon lines up each side of the screen and along the wall's foot. GREEN: THE
  TREES' CROWNS ARE THE LAMPS (owner: "the green on the trees ... the light source for the green ambience") -
  their leaves glow (tree.gdshader: the vertex colour's alpha marks a leaf) and a lamp in each crown throws the
  green round; a neon line round the lawn's edge. The accents go down to 30% with the lamps for a game, and out
  for "only the game". --x=plainlights: the gallery's light as it was.
  Second pass (owner): the room another 10% down (spots 0.765, ambient 0.063). THE ROOM SCREENS LIGHT THE ROOM:
  each has a lamp before it in its picture's average colour (Screen.read_light: one screen's picture read back
  every sixth frame, in turn; 119 fps held), and a film is shown brighter (gain 2.1; 1.5 once played). The trees
  darker and a rich green: the mint was tree.gdshader reading the sRGB vertex colours as light, and the crown's
  own lamp lighting its leaves (the trees are on layer 2, which the crown lamps leave alone).
- THE EXHIBITS LIST (2026-12-15, the first step; owner to walk it): src/museum/screen.gd = one game on a screen (its
  place, its Exhibit, its film, its sound, its panel, its mark); main.gd keeps `screens` - the wall first, then ROOM's
  ten on the west side, 4.4 x 3.3 m (owner 2026-12-15: ten on the flowing wall were a lot - four to the outer
  wall, all bigger): the first two on the outer wall before the flowing wall begins, six along the flowing wall
  (hung off it, turned as it turns), the last two on the outer wall past its end (OUTER_Z). A screen is: its SOUND alone (the
  film's Vorbis stream copied into Museum\loops\<id>.ogg the first time; an AudioStreamPlayer3D at the screen - so
  the room mixes as one walks, and a game being played hushes the rest by 9 dB), its FILM (the nearest FILMS_MAX = 6
  in front of the visitor within 26 m; the sound is put in step with the film, not the film with the sound: seeking
  a film decodes up to a second of it), or LIVE (half a second on its mark starts the game - walking along the row
  starts none; LIVE_MAX = 3 running games, the lawn's among them: the furthest idle one is closed to make room).
  Played like the wall: A / E, the seats, the hall's lights half down.
  THE RULE (owner 2026-12-15, replacing "half a second on its mark starts the game"): ALWAYS THE FILM, however
  near, until the visitor presses A on the mark - standing there starts nothing ("you can accidentally start all
  of them while walking around"); then the real game, the pad picked up when its first pictures come. The pad
  put down (L3): the game is kept 5 s (Screen.STOP_AFTER) for A to pick it straight up again, then closed - the
  film again. The big wall the same. The lawn keeps its own rule. Tests: --x=ask (A at frame 300 on the mark
  stood on), --play=N --x=putdown.
  A SCRIPT THAT DOES NOT PARSE leaves Godot a blank grey window that never quits: check first, with no window -
  Godot_..._console.exe --headless --path src/museum --check-only --script res://main.gd.
  FILM SIZE: `record.bat <id> 640 480` for a room screen (override.cfg carries it to Godot's movie writer). Measured
  (4K, facing the row; no picture saved during the run - saving one costs a second): no room 119.8 fps; seven
  960 x 720 films 103.7; ten 640 x 480 films 118.2; six 118.9. All eleven films now are 30 s PLACEHOLDERS by the
  scripted player.
  Test runs (--quit-after / --shot) read no pad, key or mouse: a pad on the desk had been walking the view.
  Not done: the panels' click (more about the game); a live game's sound still comes from retro8's own output
  (loudness by distance, no direction); light from the room's screens (the wall's only); the lawn's screen raised
  only while mowing; the screens are not solid; Label3D text is Godot's default font.

## 4. THE SHEEP IN SPACE CORRIDOR (main.gd, screen.gd vault)

### Now
- THE FLOOR'S MIRROR, CORRIDOR AND BEND AS ONE (2026-12-19; owner: "the reflections only enable when we enter the
  corridor ... fading rather than popping in", then "this also affects the bend with cippy and the lightsynth ...
  make this whole corridor and the bend act as one area with consistent reflections"): the corridor's floor and the
  bend's share one material (vault_floor.gdshader, set by main.gd on room2.bend_floor too) that works its own
  mirror - the eye's ray bounced off the floor and followed to the vault (its picture), the bend's Colourspace wall
  (its film, laid round as the wall lays it), Cippy (his black shape and himself in the colour of the moment), the
  bend's inner wall (dark, in the way); 12 blurred taps. Seen from anywhere - the hall, the corridor, the bend -
  nothing switched at a doorway. Screen-space reflections are no longer turned on in the corridor (they could not be
  faded, and lit the hall's floor too when on) and leave these floors alone (rough to the renderer). Not in the
  mirror: the plaza seen past the bend, the stars. --x=novaultmirror: the plain floors.
  Tests: logs\hall2 t_far (across the hall), v_hall (at the arch), v_corr, v_end, v_bend, v_bend2.
- An arch left of the wall into a corridor whose vault IS Sheep in Space's screen (screen.gd _vault_mesh).
  A on its mark plays; seats: under the floor, along the corridor, flat, where you stand.
- THE OVERHAUL (owner 2026-12-18: "could it be bigger? ... a higher resolution video ... just travel forwards and
  shoot, that way it's all going one direction"): radius 6 m (was 4), 25.1 m long, the arch's middle at x -16 (its west
  foot at the hall's west wall, its east foot 1.5 m into the nave's end wall, under the soffit); the game live at
  1920 x 1440 (Screen.res); the floor polished black, the vault in it (screen-space reflections from the arch on).
  THE FILM: a minute at 1440 x 1080, flown left (the way we walk) with fire tapped, never the title - record.gd
  --hold=left --skip=330 --frames=3600 (override.cfg sets the movie's size, as record.bat does). The old film:
  logs\overhaul\room2\film\sheep_old.ogv. 120 fps in it, GPU 2.6 ms.

### History (the entries as they were written, in the old file's order; #### = the section they came from)
- THE SHEEP IN SPACE CORRIDOR, a spike (owner 2026-12-15; owner to walk and play it): an arch (radius 4 m) in the
  screen's wall left of Gridrunner (VAULT_X -14.8), a dark corridor 16.8 m long whose VAULT IS THE SCREEN - a
  Screen with vault_r / vault_len (screen.gd _vault_mesh: half a cylinder, the picture's top row at the west
  wall's foot, its bottom row at the east's, its columns along the corridor, the left one at the far end). So the
  game's two planet surfaces stand at the feet of the two walls with space over the ceiling; the top surface and
  the score rows are upside down on the west wall (the wrap's nature). It is one more of the hall's screens
  (screens[11], --play=11): its film (a placeholder, 960 x 720) and sound when nobody plays, A on its mark (a few
  steps in) starts the game. SEATS there (VAULT_SEATS; the view goes wide): "Under the floor" (owner: "looking through it so we get a better view" - 6 m under the middle, straight up, the floor hidden: the whole picture the right way up), "Along the corridor" (from under its hall end, looking along and up), "Flat" (the game's picture as it is, over the view), "Where you
  stand". The end wall says the next room is to come. Walking: through the arch, 3 m each side of its middle.
  Not done: the floor mark is black on a dark floor; the hall's lamps reach into the corridor (no shadows).

## 5. THE SECOND ROOM: YAK'S PERUVIAN YEARS, THE BATALYX PANOPTICON (room2.gd)

### Now
- FEWER LAMPS (2026-12-22, owner: the PC at 4K, High, under 120; not walked by the owner yet, not committed): the
  pictures' grids of lamps were a good part of this room's GPU time, each worked out at every pixel in its reach. One
  lamp now stands in for each big screen's 2 x 2, two for Psychedelia's 4 x 2, and in the first hall one for the wall's
  upper three (lamp_merge.gd: the group's light added up; the grids are still read and eased, unlit). GPU at 4K, the
  same held moment both ways: this room's worst view 7.5 -> 5.6 ms, four others 4.8 - 6.3 -> 3.9 - 4.7; the hall
  4.2 - 6.7 -> 3.8 - 5.9. The light the same within 2 % (the stand-ins put less in the haze, `air`: one bright spot
  where four were faint). --x=alllights: as before; --x=novsync,warp5,lamptest (warp2: the hall): that test.
- REBUILT 2026-12-18 (the overhaul; the owner's picks: "Altiplano at night", the staged rise, Colourspace on the outer
  curve with Cippy over it, the 6 m tunnel). Kept as they were: the left bend, Cippy, Psychedelia as the far wall, the
  artwork like an advert, the box closing round the visitor, the stars.
- THE BEND (radius 6 to 18 m, 9 m walls of dressed stone; THE TUNNEL'S FLOOR - the same black polish - all the way to
  the room: owner 2026-12-18): its OUTER WALL IS COLOURSPACE (Atari 8-bit), A FILM (the owner: the live one, its stick
  moved about, "is random and doesn't fit ... record a short, high resolution video where we hold to the left"):
  `python -I tools/museum/colourspace_wall.py` -> Museum\loops\colourspace_wall.ogv + .txt (each frame's colour, for
  the bend's three lamps). The Lightsynth Collection's colourspace.exe plays it headless - one step of symmetry (no
  left-right mirror), the stick held left with fire down, nudged down now and then; every frame shot, cut to the
  drawing (the 80 cells the light wraps in: side by side round the 28 m curve with no seam, colourspace_wall.gdshader),
  the loop's end faded into its start, 4x with hard pixels (1280 x 720), filmed by Godot (film_from_frames.gd), 27 s.
  It runs while the visitor is within 14 m of the bend. (retro8's Atari row for it is gone again: the core takes no
  symmetry key or memory write from retro8.) CIPPY (5.6 m) before it, his shape in black behind him.
- THE PLAZA (40 m square, no roof): setts; a slate court (16 m) with a kerb - ALL MATT, DUSTY (owner 2026-12-18: "much
  less shiny ... a bit dusty": the sets' roughness maps are not used); NORTH AND SOUTH THE WALLS CLIMB AWAY IN FOUR
  STONE TERRACES (8 / 12 / 16 / 20 m, 2.2 m back each), game sprites as figures of light on their steps; the six
  screens (8 x 6 m, cased) each in a stone niche; the magazines' tablets either side of Mama Llama and Syncro.
- THE PLACES (owner 2026-12-20: "Let's put Syncro where Iridis is now. Iridis moves the left to take Ancipital's
  space, Ancip takes Syncro's space"): north Iridis Alpha (west) and the demos' screen (Syncro first; east - the wall
  round it now free for its pages), Ancipital on the east wall north of the way in (Voidrunner south of it). The
  terraces' figures moved with them (Iridis over Iridis, Syncro's goat-man over Syncro, Ancipital's in the middle).
  GAMES' order (the links' ports, saves) unchanged.
- THE TABLETS (room2.gd PRESS, _press: any game's - a tablet = a caption, a side, a page height, rows of pages; ONE
  ARTICLE for the reader): the magazines' own pages, a little light of their own (emission 0.45: dim stone), their
  foot 0.9 m up, captions over them (not wrapped: lines short enough for the tablet).
  MAMA LLAMA (owner 2026-12-20: "the Mama Llama review and the subsequent interview ... on the wall next to ML"):
  left Zzap!64's review (May 1985, p. 116), right "Slay It With Flowers", Gary Liddon's interview with Jeff (three
  pages; their footers say Christmas Special 1985, pp. 80-82, the PDF's name Issue 9, Jan 1986) - its first two
  JOINED AS A SPREAD (owner 2026-12-20: "laid out so the two pages connect as a spread"), then the third. 2.6 m tall.
  SYNCRO (owner 2026-12-20: "an article that was about the original Syncro game (two pages) and its code (3 pages)
  ... the code could be stacked vertically for space"): Commodore Horizons, January 1985 - right the article's spread
  ("64 star game: Jeff Minter's Syncro", pp. 38-39, 2.6 m tall), left the listing's three pages one over another
  (pp. 42-44, 1.9 m each: 5.9 m tall, read close in the reader with LT / RT).
  The scans: tools/museum/press_pages.py (quarantine\mamallama_manual, quarantine\documents\Syncro ->
  Museum\art\press; single pages byte for byte, a spread made of its two: the left cut where the right page's scan
  takes over, found by matching the two strips - each scan holds a little of the other side of the fold). Seen:
  logs\reader north2, mama, aim; reading: listing_full, listing_close, article_full, interview_full.
- THE READER (reader.gd; owner 2026-12-20: "if we click on an article, our camera zooms in to view it full size ...
  freelook controls to push in ... LT and RT can control our height ... contained to a cone around the article ...
  L3 will give normal control back ... keep this as a plan to view any other articles or text we add ... gently
  increase the brightness of the page ... fade it back when leaving"). FOR ANY TEXT HUNG UP: main.reader.add(node,
  size, materials) - node the article's middle (+z out of it, upright), size its face, materials its pages' (their
  emission raised while read). Walking, looking at one within 9 m: "A (or E): read" - A / E / a click reads it: the
  view goes (1 s) to where the whole article fills it, then floats: left stick / WASD the way one looks (push in,
  pull out, sideways), the mouse wheel in / out, LT / RT (C / Space) down / up, right stick / mouse looks (at most
  0.6 rad off straight at it); L3 / E / Esc back. The eye is held in a cone: 0.18 m to 1.15x the full view out,
  sideways / up-down over the whole face plus 0.3 m a metre out; slower near the page (0.9 x the distance a second,
  0.25 .. 2.5 m/s). The pages' emission +0.6 over 1.2 s, back down after. The controls' line shows 6 s, then fades.
  Tests: --x=readN[_X_Y_Z] (article N read, the eye at X Y Z in its space; prints its size and full distance; 0 the
  review, 1 the interview, 2 Syncro's listing, 3 its article), --x=aim (prints the article looked at, frame 250).
  OPEN: the pad's feel (the owner's to try): speeds, cone, the look's limit, the light's lift.
- LIFTED INTO THE TEMPEST ZONE FROM THE PLAZA (Jeff Minter, 2026-12-24: warped there by the ox heads, stuck in a
  wall): the Tempest Zone's stairs pass over the plaza's floor beside the south-west head (z -63.2 .. -61.7, x -68.8 ..
  -60.2), and room4.gd floor_y put feet on the ground onto them however high. Now never more than a step. Also a long
  frame is walked in parts (main.gd STEP_MAX) and a head never pushes anyone through a wall. THE WALK CHECK
  (walk_check.gd, --x=walkcheck: every spot of the ground floor, a step each way; --x=walkacross) runs in the smoke walk.
- HIS CRASH, OPEN: once, soon after coming in, turned right (Hellgate, Traxx). Not reproduced (corner_stress.gd,
  --x=cornerstress: ~70 rounds, 14 of them first visits). museum.log was written over by the next start: the
  launcher keeps the last five now (userdata\logs\museum.1.log ..); Godot keeps its own in
  %APPDATA%\Godot\app_userdata\Llamasoft Museum\logs.
- FOUR CARVED HEADS at the court's corners (owner 2026-12-18: no fire; "In Iridis Alpha, the Warp Gate is ... the
  Batalyx head. Could we turn that into a voxel model ... aged, weathered ... wooden carved"): planet one's Warp Gate
  as the game draws it (sixteen characters, mwenge's planet1Charset $30-$3F: room2.gd GATE), each pixel a block of old
  timber (Museum\materials wood_weathered, CC0, new in get_materials.py), prouder towards the shape's middle, on its
  post on a stone block, 4.5 m, facing the board; the eyes glow red, slowly, a small red lamp before each. One
  can't walk through them.
- THE LIGHT: no fire; PSYCHEDELIA'S WALL IS THE ROOM'S MAIN LIGHT ("really OTT": its picture brighter, its eight
  lamps five times stronger, and two shadowed beams across the plaza in each half's colour - the heads and the board
  throw shadows from it); the screens; the shaft on the board; the moon only faintly (terraces' form).
- THE DOORWAY to the bedroom (owner: "the join through the wall is messy ... will move you to dead space"): a stone
  frame standing 0.7 m proud of the Psychedelia picture (jambs, lintel, threshold), the picture's three parts ending
  behind it, a small warm lamp over it; walking: between the jambs only, the plaza a metre clear of the wall. THE
  DEAD SPACE was the museum hiding the plaza a step through the doorway (the bedroom's zone): from the corridor's
  first leg the plaza stays shown and Psychedelia stays on (room2.in_sight / contains; main.gd _hide_hall).
- THE ARTWORK: THE INLAY'S WHOLE FRONT now (owner: "cropped at the side"; `python -I tools/museum/batalyx_board.py`
  -> Museum\batalyx_front.png, from art/scans8), 4.3 m, near square, the board its shape, on both faces, on a stone
  foot; it breathes. THE SHAFT leans (from 30 m up, 9 m east: the way we come in): a shadowed lamp makes a bright
  pool on the slate and the board's shadow lies behind it; the cone of light (shaft.gdshader) fades out towards the
  floor and close to the eye; dust drifts in it; standing in it, it brightens round the visitor. Walking: round the
  board as a slab (0.9 m from its faces), not a circle.
- THE BATALYX PANOPTICON, THE STAGED RISE (8.6 s, room2.gd _rise): 0-1.5 s the plaza's lights die (the heads' eyes, moon,
  figures, the screens, Psychedelia); 0.8-1.9 a square of light opens in the slate; 1.4-4.4 the artwork goes down, its
  light with it; from 2.0 the four walls come up one after another (north, east, south, west, 0.9 s apart, 2.3 s
  each), each throbbing its colour and landing with a thud; 6.3-8.4 the ceiling falls out of the stars. BATALYX LOADS
  FROM THE START (owner 2026-12-18): it visits its sub-games while the walls come up and the faces light one by one
  as it goes - the throb is only a face's moment before its picture. A rumble under it all (both sounds made in code: _build_sound).
  The visitor is no longer moved to the middle. Leaving: 3.5 s, all together, the lights back. A on a face switches
  to it; L3 pauses, twice more leaves (the game lost).
- THE SECOND PASS, THE ARCADE AS THE BAR (2026-12-19; owner: "the theming is good in here, we just need to increase
  the general quality ... dustier on the floor, and some of this dust should have blown or been tracked into the
  shiny corridor ... foggier atmospherics ... to sell that we're in night time outside. The floor texture should
  have larger, less regular rocks as the tiling with slightly more pronounced occlusion mapping. The rocks and
  surfaces should look older and more weathered. A subtle jungle ambience as a sound bed ... very low in the mix"):
  - OLD STONE (Look.old_stone -> old_stone.gdshader; every stone surface of the plaza - not the bend's curved walls):
    a surface set laid in the world's squares (a floor from above, a wall from its face) and aged in the shader -
    DEPTH (the set's height map walked by the eye's ray, up to 22 steps, fading out by 30 m; the joints shaded
    darker; each set's height range and where its joints lie are uniforms - stone_blocks' joints come from its
    occlusion map), WEATHER (slow changes of tone, damp streaks down the walls with a little green, moss in the
    joints and at the walls' feet, lichen), DUST (pale, matt: in the joints, in drifts and wisps, piled against the
    room's walls, at a wall's foot). The noise is one small wrapping texture (Look.slow_noise).
  - THE FLOOR: great irregular flags (Museum\materials paving_flags = Poly Haven monastery_stone_floor 2k, CC0, with
    height.jpg - get_materials.py takes the height now, and again for stone_blocks / stone_wall / paving_slate),
    4.2 m a tile, 8.5 cm deep; the court's slate aged the same way (2.5 cm). room2.gd DUST = how dusty.
  - THE DUST IN THE CORRIDOR (vault_floor.gdshader: dust, dust_from): thick at the plaza's threshold, thinning round
    the bend in streaks the way the wind went, lying longest along the walls. No mirror where dust lies.
    --x=nodust. (Footprints in it were tried and taken out: owner 2026-12-19.)
  - THE NIGHT'S MIST: a fog volume over the plaza (room2.gd _build_mist: thick at the stones, thinning upwards,
    uneven; MIST its strength), over a thin haze (main.gd PLAZA_HAZE) - the renderer's fog is on in this zone, the
    sky behind it too. It takes Psychedelia's colour from the two shadowed beams (the heads and the board cut
    shadows in it), a little from everything else; the shaft's lamp shows in it. It thins as the Panopticon
    closes. Haze off in the menu: a plain thin fog. --x=nomist. DUST IN THE AIR: 700 slow motes, near the eye only,
    none inside the Panopticon.
  - THE JUNGLE, FAR OFF: Museum\audio\room2\tambopata.wav - 75 s of "Rainforest atmosphere", Tambopata, Peru (Thijs
    Geritz, 2018, public domain; tools/museum/sounds.py: its steadiest stretch, rumble cut, as loud as the bed before
    it) - its end faded into its start, at -30 dB (room2.gd JUNGLE_DB), fading in through the bend, lower under the
    Panopticon. Without the file there is no bed. --x=nojungle. (Until 2026-12-22: "Atardecer en Yamino", CC BY-SA.)
  - THE OWNER'S EDITS (2026-12-19, after the walk): THE SHAFT soft again ("too crisp ... fade into the floor and
    have fuzzy edges"): the mist was being drawn onto the shaft's cone (a see-through mesh takes the fog) - shaft.gdshader
    is fog_disabled now, and the shaft's lamp gives the mist nothing; PSYCHEDELIA'S WALL AT FULL HEIGHT ("looks a
    little short"): the whole 4 : 3 picture, 38 x 28.5 m (room2.gd PSY_H; before: its middle 70 %, 20 m), the stone
    behind it raised - it stands 8.5 m over the terraces' tops; the mist a little down (MIST 0.03 -> 0.023, PLAZA_HAZE
    0.003 -> 0.0024). Pictures: logs\hall2 r4_wide, r4_side.
  - Tests: logs\hall2 r2a_ (before), r2h_floor, r2h_wall, r2g_wide, r2g_terrace, r2f_thresh, r2p_pano, r2h_low (effects0).
- THE COST (4K, default preset) after the second pass: the plaza 6.4 ms GPU, looking down at the flags 7.2, the bend
  6.2 (before it: 5.4 / 6.0); the arcade is 7.4.
- Tests: --x=pano, face1..6, leave (3 s after the box is up), boxprompt; pictures logs\overhaul\room2 (a_ before,
  b_ .. f_ after). Open: THE OWNER'S WALK (the rise's timing and sound by ear, Colourspace's flow, Psychedelia's light,
  the heads, walking round the niches, the heads and the board); the faces show Batalyx's bottom rows; Mama Llama's tablets
  empty; the smoke run's new pictures (psychedelia_c64_native) to bless; its file not in
  res/gamefiles.tsv; the corridor side of the doorway has no architrave.

### History (the entries as they were written, in the old file's order; #### = the section they came from)
- THE SECOND ROOM'S FLOOR (2026-12-16, owner: "the same as in the first room"; "only the reflections from the
  screens"): the hall's concrete (floor.gdshader) without its picture of the Gridrunner wall (reflect_gain 0), darker
  and smoother (albedo_gain 0.3, rough_gain 0.6: this room's lamps are far stronger than the hall's, and at 1.0 it was
  a pale lavender and khaki); its screens show through the reflections as before. Its lamps give no highlight
  (light_specular 0): the points of light in the floor are gone.
- THE SECOND ROOM, "Yak's Peruvian years", a block-out (owner's design 2026-12-15; owner to walk and play it):
  src/museum/room2.gd (+ sprite.gdshader), joined to main.gd by setup / allowed / use / update /
  pose. Past the Sheep in Space corridor (its end wall gone) the way BENDS LEFT a quarter turn (radius 4 to 12 m
  about a centre west of the corridor's end), CIPPY 5 m high on the outer wall turning through the rainbow and
  lighting the bend (Museum\cippy.png, by tools/museum_cippy.py out of Batalyx's Cippy on the Run), into a room
  40 m square, walls 20 m, NO ROOF: stars. Blue and purple lamps.
  THE FAR WALL: PSYCHEDELIA itself (owner: "the main full-fat psych with the cool pixels", not Batalyx's) - a new
  retro8 version psychedelia_c64_native (games8: no tile takes it; C64\psychedelia-c64.prg off the Lightsynth
  disk by tools/psychedelia_extract.py), live while the visitor is in the room, the stick moved for it (two sines,
  fire held); the picture's middle 70% band over the wall, 38 x 20 m.
  THE WALLS: Ancipital and Iridis Alpha (north; since 2026-12-20 Iridis Alpha and the demos north, Ancipital east -
  THE PLACES above), Return of the Mutant Camels and Mama Llama (south; "Camels c64" in the design read as Return -
  ask), ordinary Screens 8 x 6 m with placeholder films; Mama Llama has two tablets beside it: the Zzap! review and
  Jeff's interview (2026-12-20, THE PLAZA's notes above).
  THE BATALYX PANOPTICON (owner: "a big swing"): the artwork (art/panels/batalyx.png) in the middle; A there and
  it goes, four walls rise from the floor and a ceiling comes down on wires (3.5 s) - a box 12 x 12 x 9 m, every
  face a screen: Hallucin-O-Bomblets north, AMC II east, Iridis Base south, Cippy on the Run west, Syncro II
  overhead, Psychedelia underfoot (its pattern's middle square). ONE GAME (owner 2026-12-15: not saved states - a
  playthrough is all of them at once): one Batalyx runs; A looking at a face = the game's own switch to that
  sub-game (the key our RB ring types: the tick's flags bit 7 + slot 1-6 -> retro8 BxType; retro8 says which
  screen is up: ExhibitState "BXS1"), the view pulled to that face; L3 = the pause (the game held), the face
  keeping its LAST PICTURE; L3 twice more = leave (the box goes back, the game is closed - its progress with it).
  Coming up, the game visits each sub-game once (24 frames) for the faces' first pictures. The far wall's
  Psychedelia is off while the box is up. Tests: --x=pano (the box up), --x=face1..6 (that face played).
  WALKING is now by places, not clamps (main.gd _allowed: the hall, the corridor, room2.allowed), a step out of
  them sliding along the wall.
  Owner's first walk (2026-12-15), fixed: Cippy the right way up (sprite.gdshader flips v); the joins (the bend's
  floor and throat walls shared planes with the corridor's and the room's); THE STARS at every height, 60 m to
  1300 m (a MultiMesh of 3600 billboards about the room's middle, the view's far plane 1600 m; the hall hidden
  behind a black wall north of the bend - it stood as a shape against them); MORE TRAILS on the Psychedelia wall
  (its program started with --set=crt_psy_length=0.75, crt_psy_trails=0.85; the stills show them, the amount is
  the owner's to judge); VOIDRUNNER C16 (1987) on the wall we come in by, south of the way in.
  Owner's second walk (2026-12-15): leaving the box left the visitor inside the artwork's place, stuck - with
  the box down anyone within 1.7 m of the middle is pushed out (room2.update); the ARTWORK SLIDES DOWN into the
  floor as the walls come up (and back up after); a WALL or the CEILING with no picture yet THROBS - the whole face one colour, swelling and fading together, each face its own hue (the floor stays dark; owner: a throb, not a ripple) (a 1 x 24
  texture per face, redrawn each frame). VERSIONS ON X (owner: "we might use that to play alternate versions of
  other games"): screen.gd setup_versions(list of [year, title, id], port ...) + next_version() - one screen,
  each version its own link (ports in a row) and film; X (F) on the mark, the panel says "1 of 3". First use: the
  DEMOS screen on the wall we come in by, north of the way in: Syncro, Taurus / Torus, Taurus / Torus Two (their
  panel years, 1986, are a guess - to check). Tests: --x=nextver (X at frames 200 and 500), --x=leave (the box
  up, then left at frame 500).
  Not done / to judge: nothing here walked or played with a pad; the box's faces show Batalyx's own bottom rows
  (score, icons) on every face; leaving the Panopticon loses the game (no state kept); RB / LB do nothing in the
  box; the films are scripted placeholders; the smoke run has two new pictures for psychedelia_c64_native to
  approve (--bless); C64\psychedelia-c64.prg is not in res/gamefiles.tsv yet; the museum finds Cippy and the
  artwork by repo paths (a release needs them packed).
  The box's prompt and A (owner 2026-12-17: the prompt showed in the Tempest Zone above): within 4 m of the box AND
  on this room's floor (room2.gd _at_box - the floor's distance alone was checked). Test: --x=boxprompt (or --pos).

## 6. THE BEDROOM: THE ATARI ST AND ITS DISKS (room3.gd)

### Now
- A door in the Psychedelia wall, a corridor, the bedroom at night: the desk with the Atari 1040 STe model, Jampre's
  CRT (the picture on its own glass), the desk lamp, the disk box of ten disks on period labels; bed, posters, bin,
  wardrobe of jumpers. A at the chair sits; A at the box fans the disks; a disk into the drive starts its game
  (llamatron / sgr / tripatron) on the monitor; L3 gives the disk back. Past its door only the ST is heard.
- THE OVERHAUL (2026-12-17, section 16's kit): a real house's upstairs - woodchip paper painted magnolia, brown
  carpet, an Artex ceiling, gloss skirting and door frames, flush veneer doors with brass handles, pendant shades. A
  WINDOW in the west wall (the Gridrunner poster moved to the north wall): curtains in folds, nearly drawn, the
  street's sodium lamp through the gap as a strip across the carpet and the bed (a shadowed spot outside). The desk
  lamp throws shadows. The duvet is cloth (tools/museum/cloth.py -> Museum\models\bed_duvet.glb, the llama picture on
  it; room3.gd has the command), the pillow Look.cushion; Poly Haven's school chair, boombox, cassette player,
  football, alarm clock, a box on the wardrobe.
- THE SKY (owner 2026-12-18: "open the curtains and outside of the window in the sky have Trip-A-Tron running
  through a selection of random modes ... cast lights into the room like echoes of fireworks"): the curtains drawn
  back, clear glass, the streetlamp only a breath; 7 m out a screen of Trip-A-Tron (a second tripatron.exe,
  the exhibit "atari_st_sky", port +41; sky.gdshader: edges faded, the palette flashes' flat background taken down
  to 30%, dark through its title and panel). THE PERFORMANCE IS ITS OWN (owner: "read up on it"): my own pad playing
  - trigger held, the light on a rose, keys by the manual - drew a few dots; the Lightsynth Collection's music mode
  (--trip-music=2: conductor, gestures, the composer, Jeff's demo programs as guests) draws the real thing. It
  listens to a beat nobody hears: Museum\sky_beat.wav (tools/museum/sky_beat.py: 4.6 minutes of sections - calm,
  groove, build, peak, breakdown, drop; --music=). At the beat's end the program starts afresh (seeds from the
  clock: another show). ON from the bedroom's corridor (the room's `here`), OFF 6 s after leaving (the stairs) and
  at once when a disk is played (one Trip-A-Tron at a time; back when the disk comes out). ITS LIGHT: two shadowed
  spots outside the window, each the colour of its half of the picture, swelling 2.6x for a moment when the
  brightness leaps (the bursts). Measured: 120 fps, GPU 5.1 ms. Test: --x=skyshot saves its picture every 200
  frames. Without the beat file it hears the PC (dark in silence).
  ITS SIZE (owner 2026-12-18: "when we're sat in the chair looking out of the window it fills slightly more than
  the full view"): the window's opening thrown from the seated eye onto the sky's plane, x 1.3 (SKY_OVER; 12 x 12 m:
  the picture stretched), the shader's faded edge (8%) in the extra. FEWER STRAIGHT LINES (owner: "a lot of
  jaggy-line box patterns"): tripatron.exe --trip-lines=0.2 (this repo's addition, for the museum: the composer
  picks MYSTIFY's ribbon a fifth as often and draws its laser as dots 80-88% of the time; 1 = as written, the
  default - the Lightsynth Collection's own show is unchanged).
- THE LANDING (owner 2026-12-18: "the lightbulbs hang too low"): the corridor's ceiling 2.75 m (the bedroom keeps
  2.4), its two bulbs 13 cm across on a 0.3 m flex.
- LIVED IN (owner 2026-12-19: "make it feel more real and lived in. More clutter on the desk ... make the monitor
  plastic the same yellowed shade as the ST"; pictures only, not walked with a pad): room3.gd _build_clutter.
  THE MONITOR's plastic is the ST's shade (PLASTIC: its scan's commonest colour, a little yellower - the monitor's
  face gets the sky's cold light, the ST's top the lamp's). THE DESK: the ST's mouse on a mat, a joystick, loose
  disks, a pile of tapes, a mug, a can, an apple, a watch, a row of books, the bedspread's llama worked out on graph
  paper with its pencil, a cork board and a calendar on the wall, a socket and leads under it. THE ROOM: a rug,
  jeans and a T-shirt by the bed and a jumper out of the wardrobe (cloth.py: bed_heap_a / _b.glb, the numbers in
  room3.gd), a sausage bag at the bed's foot, an open magazine, paper round the bin, tapes by the boombox, a
  personal stereo and headphones on the bed, a dartboard on the wardrobe's side, board games on top. The pictures
  on paper are drawn in code (rows of dashes for writing, the launcher's panels for art). Nothing is in the way.
  THE SCREEN'S GLOW: a spot from the glass in the picture's colour (every 4th frame, no shadows, this room only).
  New props (get_models.py): portable_cassette_player, digital_wrist_watch, binder_notebook, dartboard,
  food_apple_01, wicker_basket_01. Measured at 4K: 4.1 ms seated, 4.5 from the door. Tried and dropped: a jumper
  over the chair's back (the cloth balled up on it), a jumper on the bed (it hid the llamas), Poly Haven's suitcase.
- THE SECOND PASS (owner 2026-12-26: "realism of a 1980s british teenage boy bedroom ... real Zzap 64 scans for the
  mags in the bin ... realistic books and materials ... the ceilings could have an Artex textured plaster finish ...
  in the corridor to the room, could we add some newspaper or press clippings?"; the owner's calls the same day: the
  cuttings FRAMED and read close, real scans of any publisher, the Artex in swirls / fans, "issue 1 and 8 are the key
  ones"). Seen in scripted pictures only (logs\bed2), FOR THE OWNER TO WALK:
  - ARTEX: the combed fans, drawn - tools/museum/artex.py -> Museum\materials\artex (a surface set like the
    others, 20 cm fans, it tiles); on the bedroom's ceiling, the landing's and the Tempest stairs' (room4.gd). Before:
    plaster_white, a plain rough coat. The woodchip stays.
  - THE BIN'S ZZAP! 64s: the real covers of issues 1 (May 1985: Mama Llama on it), 8 (December 1985: "BATALYX -
    Minter's latest is a CLASSIC") and 18 (October 1986: "THE YAK IS BACK! IRIDIS ALPHA"), each leaning its own way,
    1 and 8 in front. The magazine open on the floor is issue 8's Batalyx review (pp. 12-13).
  - THE LANDING'S CUTTINGS (room3.gd _cutting; --x=nocuttings): black clip frames, none quite level - the Batalyx
    review's three pages on the north wall, "Crowther on Minter" (issue 1, p. 61) on the south, the Iridis Alpha
    review's two pages on the west wall of the leg to the bedroom. Each group is one article for the reader (A reads
    it close). Issues 8 and 18 are ~960 px across in every copy at archive.org: read close, their small print is soft.
    All of it: tools/museum/zzap_pages.py (fetches into quarantine\zzap; -> Museum\art\press).
  - REAL BOOKS (room3.gd REAL_BOOKS, _real_book; tools/museum/book_covers.py -> Museum\art\books: the cover from
    archive.org's scan, a spine made for each - the cover's edge colour, the title down it): under the monitor Atari
    ST Internals, Atari ST Machine Language, Programming the 6502; in the desk's row the C64 Programmer's Reference
    Guide, Mapping the Commodore 64, Atari ST Tricks & Tips among paperbacks; on the floor Usborne's Machine Code for
    Beginners and Write Your Own Adventure Programs. Sources in res/credits.txt.
  - THE COST: the same - from the door 4.4 ms GPU at 4K (was 4.5), 242 draw calls. The smoke walk passes.
  - THE OWNER'S WALK (2026-12-26: "looking very good! Only issue I can spot is that the gymbag at the foot of the bed
    appears to have some squares sticking out of it ... replace the lightbulb models with a realistic bulb"): the
    holdall's two bands were boxes round a round bag - hoops now, on its straight part, the zip no longer than that;
    THE BULBS: Look.bulb (look.gd, with Look.lathe) - a ceiling rose, the flex, a white bayonet holder and its
    skirt, the brass cap, a pearl bulb 6 cm across - for the landing's two (they were glowing balls; --x=oldbulbs)
    and the Tempest corridor's (room4.gd). Their lamps as they were. Seen in pictures (the bag, a landing bulb).
  - Not done: the desk, wardrobe and bin are still veneered boxes; no newspaper cuttings (magazines only).
- Tests: --x=sit, box, st0..9, stmenu, robe; bedat_X_Y_Z_YAW_PITCH (the eye, metres from the west and north walls,
  degrees, m = minus). Open: played with a pad; Colourspace's label; the owner's verdict on the light; the desk,
  wardrobe and bin are still boxes (now veneered).

### History (the entries as they were written, in the old file's order; #### = the section they came from)
- THE BEDROOM, a block-out (owner's design 2026-12-15; owner to walk and play it): src/museum/room3.gd. A small
  door (1.2 x 2.15 m) cut in the middle of the Psychedelia wall (room2.gd: the wall in three boxes, the picture in
  three parts round a dark frame), a corridor 5 m west, a left turn, 5 m south, the bedroom door (opens as the
  visitor comes), a bedroom 4.4 x 4.8 m at night: the desk in the south-west corner (Atari ST, monitor, a lamp,
  the disk box), a bed with a pixel llama spread, six posters (art/panels), a bin with three Zzap! 64s, a wardrobe
  of nine Peruvian jumpers (A opens it), the way on a door ajar in the east wall with light behind it (nothing
  beyond yet). All boxes; the llama and the jumpers' patterns are drawn in code. Its things are on render layer 3,
  its lamps light only that; room2's lamps skip it (no shadows: they shone through the walls).
  AT THE DESK: A at the chair sits (the view free); looking at the box, A fans the disks out before the eyes -
  left / right flips, A takes one, B puts the box back; looking at the computer with a disk in hand, A floats it
  into the drive and the game starts on the monitor, the view pulled to the screen; L3 closes the game and the
  disk comes back to the hand; A at the box puts it back; L3 gets up. Tests: --x=sit, box, st0..6 (disk N taken,
  put in at frame 400, stopped at 1300), robe.
  THE ATARI PROGRAM AS AN EXHIBIT: llamatron.exe --exhibit=PORT (src/atari/main.cpp + pad::Override; builds
  src/exhibit.cpp) - no window shown, its frames paced by the museum's ticks, the window's picture read back and
  sent, the museum's pad as pad 1 (and as button events), nothing from this PC's own pad / keys / mouse. exhibit.gd
  can start another program than retro8 (program, program_args). A spike: its sound still goes to the speakers
  (at the museum's volume: not from the room), Back is not passed on (no menu), no hold / states.
  Disks: Andes Attack, Defender II, Photon Storm, Llamatron, Revenge of the Mutant Camels (1 MB STE), Hardcore,
  Llamazap (a Falcon game). NOT in the box yet: Super Gridrunner (sgr.exe), Trip-A-Tron and Colourspace ST
  (tripatron.exe) - each needs the same link in its program; RMC's other versions. Checked in pictures: the door,
  the corridor, the room, the wardrobe open, sitting, the fan, a disk going in, Llamatron's and Defender II's
  pictures on the monitor, the disk back in hand. Not checked: playing one (the pad), the sound.
  Owner's first walk of the bedroom (2026-12-15), done: THE ROOM 20% SMALLER (3.52 x 3.84 m); the LAMP at half
  the light, no shine, pushed back into the desk's corner (it burnt out the disks' labels; the disks' materials
  have no shine either); POSTERS 0.9 m wide, Hover Bovver in Batalyx's place; SEVEN JUMPERS, the fourth turned to
  show its front; THE BEDSPREAD one picture over the top and 25 cm down the open side and the foot (three big
  yellow llamas on blue, heads to the pillow, two stripes on the hang) - the first was a box's six-face texture;
  THE BIN open, its three Zzap! 64s side by side leaning one way; THE CORRIDOR'S brushes stop at the bedroom
  wall's outer face (their ends lay in its face). THE SOUND: past the bedroom door every sound of the museum
  fades out in 1.2 s (the Hall bus, and the live games' volumes: main.gd bedroom_quiet) - only the ST is heard, at
  full volume from the speakers (the visitor sits at it). GRIDRUNNER 20% QUIETER: Screen.loudness = 0.8 on the
  wall (all six of its games, film and live).
  THREE MORE DISKS (owner: "we need them as ST games"): Super Gridrunner (sgr.exe), Trip-A-Tron and Colourspace
  (tripatron.exe: TRIP.PRG / YAK.PRG) - the same --exhibit=PORT link added to both programs (sgr_main.cpp, the
  tripatron main.cpp + cmake/lightsynth.cmake). BOTH ARE SYNCED FROM THEIR ORIGINALS (C:\Gridrunner,
  C:\Lightsynth): the link is this repo's addition, marked "THE MUSEUM" in each file - keep it through a sync
  (tools/sync_from.py merges; a conflict there is this). Ten disks now, by year as far as known. The monitor's
  glass takes each picture's own shape. Checked in pictures: Super Gridrunner's start screen, Trip-A-Tron's
  title, Colourspace's title on the monitor. Trip-A-Tron and Colourspace are mouse programs: the museum sends
  the pad only (their own pad controls), no mouse.

## 7. THE TEMPEST ZONE: THE VLMS, ALL THE TEMPESTS (room4.gd, station.gd, vlm_stack.gd)

### Now
- THE STAIRS' SECOND PASS (owner 2026-12-26: "let's have the bannisters be more realistic and then change into neon
  tubing by halfway ... look into the performance blip we have in that staircase"). Seen in pictures only; the blip
  NOT SEEN ON THE DECK YET.
  - THE BANNISTERS (room4.gd; --x=oldrails): the lower half the house's own - a round wooden handrail on brass
    brackets, 7 cm off the paper, its foot turned back to the wall -, a brass collar at the half, then a tube of light
    on small black stand-offs in the Zone's colours (the light show's: rail_mats, as the strips were). The stairs'
    sloping ceiling and the corridor's are Artex (section 6). Three meshes for all the wood, brass and stand-offs.
  - THE BLIP (the Deck, 26 Dec: 11 - 67 frames over 20 ms in the first 10 s there, worst 72 ms). museum.log: vlm.exe
    started as the visitor came - without its tune -, again 70 ms on when the first track began (a new tune: the VLM
    is started again on it), and on the Deck a THIRD time 5 s later. The first, let go before its link was ever
    made, had no link to see go: it stood listening on the port, the second could not have it, the museum linked to
    the first - and lost it when that was ended at 5 s ("still running 5 s after it was let go", "its link went").
    Now: the VLM waits for the tune it will hear (room4.gd VLM_WAIT, 2 s at the most; --x=vlmtwice: before), and any
    program let go before its link was made is ended at once (exhibit.gd sleep: "let go before its link was made").
    Here a warp to the stairs starts it once either way (the tune is known by then): the Deck's log is the test -
    one "exhibit: vlm" line on the way up, no "its link went".
    ON THE DECK (the 17:43 walk; owner: "very happy with it"): ONE start (204.15 s), no link lost; the first 10 s
    there 22 frames over 20 ms, worst 31 ms (were 30 - 67, worst 72). Those 22: drawing 11.9 ms, the Zone's films
    3.2 - the Zone coming into view, as the second room's bend. Left there.
- THE PANEL IN THE OTHER ROOMS (2026-12-19; owner: "give these controls to our other zones - the VLM2 corridor
  should get this exact same panel but default to a VLM2 look still. The Neon Void should get this panel style to
  edit Neon but remove VLM1 and 2 there, only Neon, and then the music options"):
  - THE KIT: zone_panel.gd takes its tabs from its host ("vlm", "vlm2", "neon", "room", "music"); synth_desk.gd is
    a room's whole desk (the panel, the look with SAVE / RESET in <museum's folder>\<name>.cfg, what was set and
    not saved gone on leaving, the music); music_player.gd a playlist from the music box (the pick, else the room's
    own tune); ONE music box (room4.box), listening to the PC for whichever room asks. main.gd: X opens the desk
    that can open here (_synth_hosts), the pad is its while it is on. room4 is still its own desk (older copy).
  - THE VLM-2 TUNNEL (room5.gd, vlm2_tunnel.cfg): THE VLM / VLM-2 / THE ROOM / MUSIC. As the museum has it nothing
    changes: VLM-2, its three effects along the way, Tempest 3000's tune (track 18), VLM-2 hearing its file. The tab up
    shows on the walls; an effect picked makes that lightsynth the walls' (VLM-2: "changes along the tunnel" off).
    THE VLM here is a second vlm.exe, flat (port + 1), awake only as the walls' or with the panel up; it does not
    say which effect is on (the head reads "..." unless auto change is off). A picked track: VLM-2 started again on its
    file; the PC's sound: on the PC (since 2026-12-20, section 8); either way the music at full along the whole
    tunnel. A in the tunnel (VLM-2's own pad) is as before.
  - THE VOID (room6.gd, neon_void.cfg): NEON / MUSIC. Neon's presets as its own grid (100 here; 16 slots a bank),
    "Change preset" by the clock (off: as Neon has it), SAVE / RESET under the grid; the music TxK's theme unless
    picked. X is the panel now, NOT "Neon's own controls": panel up, the left stick is Neon's; hidden (X), the pad
    but X, B and the RIGHT STICK (the museum's look) - the old mode gave Neon the right stick too. NEON'S BUILD:
    neon_native.cpp takes command 1 (a preset) and puts the preset count in the cloud record's preset word (top
    half; neon_cloud.gd) - rebuilt (build_trimmed.bat), copied to dist\Neon and build\lightsynth\neon.
  - Tests: --x=warp11,vlm2_tunnel_panelN[,vlm2_tunnel_music,vlm2_tunnel_log]; warp15,neon_void_panelN[,..._music,
    ..._log]. Seen: the panels (logs\hall2\dk_sheet.jpg), a Polybius track picked in each, the PC's sound, the
    Zone's own panel unchanged. a pick from each grid (..._pickN: Neon and VLM-2 report the new one back). Not walked, not heard, no pad on them.
- THE MUSIC BOX AND THE SHOW'S SWITCHES (2026-12-19; owner: "a music picker ... tracks from any game we have access
  to ... pull music from the games live rather than dumping ahead of time ... like albums ... a distinct module ...
  an option to mute music and listen to the PC audio"; "toggle off the dry ice, lasers and spotlights"):
  - THE MODULE (for any room - the Neon Void, the VLM-2 corridor next): build\musicbox.exe (src/musicbox,
    cmake/musicbox.cmake) + src/museum/music.gd (the albums, fetch() one track, listen() the PC's levels) +
    music_menu.gd (the list a panel shows: albums, then tracks). Nothing is ripped ahead: the track chosen is read out
    of the game then (0.3 - 0.5 s, on a worker) into one WAV in <museum's folder>\music_box (the last 3 kept, wiped
    at the next start), played here and given to vlm.exe (--music=).
  - WHAT IT READS (this machine: 8 albums, 133 tracks, listed in 0.25 s): Tempest 2000 (the 7 ProTracker modules as
    they lie in the cartridge, rmodtracker), Tempest 3000 (the .nuz's 19 Ogg streams), TxK PC beta (21 Oggs), Tempest
    4000 (38 MS-ADPCM WAVs, Win7-8 folder; our decoder), Polybius (36) and Moose Life (7): the WAVs in 001.larch -
    THE .LARCH: every byte XORed with one 512-byte pattern, read off the archive itself (a block that comes twice
    running and turns the first bytes into the mark ea 4b 1f 9f and the root's name "/"); then entry after entry:
    a name (128 UTF-16 characters), five words (length / folder flag 0x80000000), the bytes. Akka Arrh (3) and
    I, Robot (1): only their whole recordings - those games play their music from notes and instrument samples.
  - NOT YET: Space Giraffe and Gridrunner Revolution (xWMA wave banks: need a WMA decoder), Tempest 4000's Win10
    xWMA, the 8-bit games, The Jeff Minter Story (assets.pie), Minotaur Arcade (no long recordings in its larch).
  - THE PANEL: a fourth tab MUSIC (albums; A opens one; A on a track plays it and the album runs on from it; left /
    B back; Y a random track; the last row "The PC's sound": the music silent, the VLM started again without its
    tune - it and VLM-2 hear the PC - and the light show's beat from musicbox --listen). THE ROOM tab: Dry ice,
    Lasers, Spotlights, each On / Off (eased). All of it in the room's look (look.album / track / music / ice /
    lasers / beams): SAVE keeps it, leaving the Zone unsaved drops it, RESET is the Zone's own tunes again.
  - THE ZONE'S OWN TUNES are still the files in Museum\audio\t2k; without them (a release) the playlist is the
    cartridge's modules through the music box. OPEN: musicbox.exe into the museum edition's package; the tunes'
    names (the modules' own: Wierd, Temp20, Floaty, Reggadelia, Tune4, Temp16, Thrash5; Polybius' file names).
  - Tests: --x=warp9,panel3[,panelalbum] / panel2 / simple (the show bare) / musicgo (T4K at 420, Polybius 720, the
    PC 1020, T2K 1320; "music:" lines). Seen: track changes ~1 s after the pick, the VLM on the new tune, the PC mode
    counting beats off the PC's sound. Not heard by anyone yet; no pad on it yet. logs\hall2\mu_sheet.jpg.
- DRY ICE, AND LIGHT IN THE FOG (2026-12-19; owner: "this rave could use some dry ice. Can the lightsynths and
  lasers and spotlights actually light the fog?"; zone_rave.gd):
  - THE BEAMS ARE REAL LAMPS: each of the ten has a narrow spot down its own line (2.4 degrees, no shadows, this
    zone's layer; BEAM_LIGHT / BEAM_FOG) - it lights the fog it crosses, glows where it comes down into the dry ice,
    and lights the floor and the things. Its drawn cone stays (the crisp shaft). --x=nobeamlight.
  - THE LIGHTSYNTH lit the fog already (its lamp over the dome, the picture's colour): the dry ice takes it across
    the whole plain. VLM-2 on the dome has no lamp of its own (as before).
  - THE LASERS cannot be lamps (a ray is far thinner than the renderer's fog cells): their light in the air is
    drawn - each ribbon nine times the ray's width, the ray its core, round it a glow that follows the zone's
    drifting fog noise, so smoke streams through each ray (zone_laser.gdshader).
  - THE DRY ICE: the fog volume's new low layer (zone_mist.gdshader carpet, DRY_ICE) - what the lamps glow in - and
    two lit sheets of rolling cloud 12 and 40 cm over the plain (zone_ice.gdshader: billows with clear lanes, soft
    against whatever stands in them, gone within 3 m of the eye and past 110 m). It follows the show's level
    (none while a game is played). --x=nodryice.
  - THE COST (1080p window): 3.0-3.3 ms GPU before; now 4.1 across the plain, 5.1-5.2 looking down / at the Jaguar
    (the two sheets are ~1.5 ms). Tests: logs\hall2 tz0_ (before), tz4_mid, tz4_down, tz4_jag. Seen in stills only:
    how it rolls and pulses with the tune is for the owner's walk.
- Up 40 steps from the bedroom's other door: a dark plain under a dome of the VLM in depth (vlm.exe --exhibit-depth,
  vlm_stack.gd), mirrored in the floor, fog; Tempest 2000's own tunes (Museum\audio\t2k) on the stairs.
- TEMPEST 2000 at the Jaguar (CRT, Original); A plays the Remaster on the floating sign (views on R3). The round table:
  Defender 2000, Tempest 2500 / Space Horse cartridges; the Vita (TxK) on its plinth.
- ALL THE TEMPESTS: Tempest 3000's station (left, 80 degrees round; its DVD loading; VLM-2 in depth takes the dome
  while it leads) and Tempest 4000's (right; Steam, our helper); each a sign that the game takes when played; only the
  near station runs.
- THE THIRD CARTRIDGE (owner 2026-12-30): the Gridrunner hidden in Defender 2000 (room4.gd CARTS: d2k.exe --gridrunner;
  docs/atari/D2K.md THE HIDDEN EXTRAS), a label of ours (cart_labels.py). Each cartridge's link port, tile and tag are in
  CARTS now (the third's + 12: + 4 is Tempest 3000's); the middle tag stands a row higher.
- Tests: --x=warp7..9, 12, 19, zonetv, zoneplay, cart0 / cart1 / cart2 (with zonetv), t3kgo, synthgo, panel0..2 (+ panelhide, panelrow),
  zonelog (where things are: the Zone's axis is z -62.5), noshow, climb, prof. Open: T2K's title too fast in our
  emulator; the logo film's seam; the jaguar's model; the T2K screens' colours.
- THE OVERHAUL (2026-12-18, the owner's list; for the owner to walk):
  - VLM-2 IS FLAT ("remove the 3d effect from VLM2, it hardly works at all. But we will keep its new position in the
    centre of the dome"): vlm2.exe's own picture (960 x 720, no --exhibit-depth) over the dome through
    vlm_glow.gdshader, its middle overhead, mirrored in the floor; `contrast` 0.85 sinks its effects' flat
    backgrounds (a whole sky of one colour read as a lit ceiling), VLM2_GAIN 2.0.
  - WHICH LIGHTSYNTH HAS THE DOME is set by places and kept between them: VLM-2 within 16 m of Tempest 3000's
    machine; the VLM within 12 m of the stair top and 14 m of the Jaguar or Tempest 4000's machine (T3K_ZONE,
    STAIR_ZONE, T2K_ZONE). Stairs to the Jaguar: the VLM all the way. (Before: the nearer of a side station and the
    Jaguar "led" - Tempest 3000's already at the stair top.)
  - THE PANEL (zone_panel.gd; X on the plain, X again hides / shows it, B done; LB / RB its tabs): THE VLM (9 x 10
    effects by name, auto change off / 10 s .. 2 min / with the music, its order, music level), VLM-2 (its effects by
    number, auto change, seconds, order, beat detection), THE ROOM (the dome's brightness, the light show off /
    soft / full, SAVE, RESET). The tab says which lightsynth the dome shows; the left stick plays it; hidden, the
    d-pad and Y are the lightsynth's own. What is set lasts until the visitor leaves the Zone; saved, it is the
    room's (tempest_zone.cfg [look] in the museum's folder; given to the programs as --set= / --effect= when they
    start). The first way's "look kept per lightsynth" ([lightsynths]) is gone.
  - COMMANDS TO A PROGRAM (exhibit.gd command(id, a, b); src/exhibit_link.h Link::Command): the tick's save counter
    stepped, the id in its slot, two values on the trigger axes, held 6 ticks. vlm.exe: 1 bank + effect, 2 auto_fx,
    3 order, 4 music gain x 100, 5 random. vlm2.exe: 1 effect, 2 auto change, 3 seconds, 4 beat detect, 5 random,
    6 order; its state now carries its effect count. (Museum-only blocks in the Lightsynth Collection's programs:
    keep them through a sync.)
  - THE LIGHT SHOW (zone_rave.gd, "it should feel like a rave"; owner: light from nowhere, no rig): ten beams out of
    the dark in figures that change every 16 beats, four laser fans, washes with shadows through the fog, ground
    mist (zone_mist.gdshader), motes; the floor's web (plain.gdshader: spokes and rings travelling out from under
    the dome's middle); all to the beat of the stairs' tune (its own audio bus with a spectrum analyser). No strobe.
    Off while a game is played. Cost at the stair top: 3.4 ms GPU (3.3 before).
  - THE STAIRWELLS: inside, a dark rail with a line of light on each wall, a shadowed lamp per stretch (warm at the
    house, violet at the top; purple to the tunnel's green going down - room5.gd), a nosing on every step; on the
    plain a kerb over the walls' tops, posts and a rail of light round three sides, a threshold at the open end.
  - THE JAGUAR (owner 2026-12-23: "do you think you could model one from reference?"): Museum\models\jaguar.glb, ours
    (tools/museum/jaguar.py, Blender; 23,000 faces). Measured, not eyeballed: the cameras of four of Evan Amos's
    public-domain photos solved together from points seen in several (quarantine\jaguar_ref), scaled to 9 1/2 inches
    across - its height then came out at the published 2 1/2. jaguar_print.py lifts JAGUAR, the Atari mark and the line
    under it off the same photo, flat. As the TV, 1.096 times life size; Tempest 2000's cartridge in its slot (its
    label: cart_labels.py, made of the box cover) when the game is here. No controller or leads yet.
  - THE TELEVISION: Museum\models\crt_tv.glb - our own model since 2026-12-22 (tools/museum/crt_tv.py, Blender: a 1990s
    black 4:3 set, no maker's name; 0.3 MB, no textures; the one before it, Sketchfab Standard, could not ship), the
    picture on its own glass (crt_screen.gdshader); a black cloth over the table (zone_tv_cloth.glb: the command
    is in room4.gd _build_tv). THE CARTRIDGES: Jaguar cartridges built in code (_cart), labels from
    `python -I tools/museum/cart_labels.py` -> Museum\art\carts (Defender 2000's cut from the owner's photo;
    Space Horse's made of the Tempest Collection's cover - the owner's own game: no other credit on it), 1.3 x life.
  - THE OWNER'S FIRST WALK (2026-12-18, "that looks excellent"): WALKING BACK DOWN the stairs works (floor_y: past
    open_x there is no plain over the stairs - feet at TOP were always "nearer the plain" and walked out over the
    opening; allowed(): the open part only on the steps; test --x=warp8,walkback). THE CARTRIDGES' TAGS
    (zone_tags.gd): by the Jaguar a small "A  Play Defender 2000" / "A  Play Space Horse" over each cartridge, the
    one looked at lit (the line at the bottom of the view is left to Tempest 2000). THE VITA (vita.gd): its picture
    in the model's opening (103.6 x 66.9 mm, 3.2 mm towards its top; it was 107.8 wide and 3.8 mm low), the glass
    a black gloss, the body's colours x 0.4 (pale pictures: chalk under these lights).
- NOTHING RUNS UNTIL PLAYED (owner 2026-12-18: "fake it for all of them with video on the monitor ... this is a heavy
  room"): the Jaguar's TV shows a film of Tempest 2000's own attract mode (Museum\loops\t2k_attract.ogv, 640 x 480,
  70 s, 44 MB; room4.gd has the command) and t2k.exe starts only when A plays it ("is starting...", the sign dark
  till its first picture), stopped again on L3. Tempest 3000 already waited for its disc, the cartridges for A. The
  stairs' music is files (Museum\audio\t2k), not the game. Still live: the VLM on the dome (the room itself), VLM-2
  while Tempest 3000 leads. MEASURED at the top of the stairs: 3.2 ms GPU with the film, 3.3 with the game live -
  the museum's own frame gains nothing; what is saved is t2k.exe's process (the emulator's CPU cores). Without
  the film (or --x=t2klive) the game runs on the TV as before.
- TEMPEST 4000 STARTS ONLY WHEN ASKED (owner 2026-12-18: it opened on walking into the Zone and "took a long time to
  close after I closed the museum"): A at its machine starts Steam's game and plays it as soon as its picture
  comes (station.gd pending; walked off meanwhile: it waits, A plays it); closed again 16 m away. Until then its
  title film on the sign, as before. Not tried with the real game yet (a Steam start on the owner's screen).

### History (the entries as they were written, in the old file's order; #### = the section they came from)
- THE TEMPEST ZONE, a block-out (owner's design 2026-12-16; owner to walk and play it): src/museum/room4.gd. Out of
  the bedroom by its east door (it stood ajar; now it opens as the visitor comes): a 2.4 m corridor with a bare bulb
  (its light reaches round the door into the bedroom), then 40 steps straight up (0.19 x 0.3 m: 7.6 m), the bulb
  behind, three purple lamps fading as one climbs, the stairwell's ceiling ending where the plain's sky begins. THE
  PLAIN: a dark floor with a sheen (screen-space reflections on up here), darkness all round, 140 x 100 m walkable.
  It lies over the other rooms: main.gd hides the rest of the museum while the visitor is up (_hide_hall), the zone
  is hidden unless the visitor is in the bedroom or in it, and _allowed asks only the zone up there. The visitor has
  a height now: main.gd sets player_pos.y from room4.floor_y (the stairs a smooth slope; the steps are drawn).
  THE VLM: vlm.exe --exhibit-depth as an exhibit (port 47876) into a VlmStack 48 x 36 m, its seat at the stair top
  (from there the sheets line up into the flat picture), ahead-left; a lamp of its colour over the floor; 6,000 Godot
  particles thrown out of it in its colour (no trails yet).
  THE MUSIC: Tempest 2000's own tunes (the seven ProTracker modules in the Tempest Collection's reference/tempest2k/
  src/sounds) rendered to WAV by tools/museum/mod2wav.c (libretro-common's rmodtracker, vendored with vice-libretro;
  build: clang ... -o build\mod2wav.exe, the line is in the file's head) into Museum\audio\t2k\ - git-ignored, NEVER
  SHIPPED (T2K is not ours to ship: a release renders them from the visitor's own copy, or goes without). Played in
  turn from the stairs' middle up, louder as one climbs, silent while the game is played; the VLM listens to the same
  tune (--music=; it is started again on each new tune). rmodtracker is a plain ProTracker player, not the Jaguar's
  Imagitec synth: how near it sounds is the owner's call (the other way: record the game's own sound, t2k.exe --wav).
  THE JAGUAR: 50 m ahead, a 24" black CRT (boxes; Museum\models\crt_tv.glb if it exists) on a low table, a Jaguar
  beside it (boxes; jaguar.glb). tempest\t2k.exe as an exhibit (port 47875) in a 2048 x 864 (21:9) window; THE
  LINK'S MODE (exhibit_link.h Mode(): tick flag bit 7 + slot, as Batalyx's sub-game) - 1 Original, 2 Remaster -
  sets t2k's `native` setting live (src/tempest/main.cpp, a THE MUSEUM line: keep through a sync). The CRT shows the
  4:3 middle of the Original picture (crt_glass.gdshader). A (E) by it: Remaster, and the picture flies in 0.8 s to
  an 80" ultrawide (1.87 x 0.80 m, 1.8 m curve) before the visitor, the view pulled in front of it. L3 (E): back;
  the program is started again so the CRT returns to its attract mode. tools/exhibit_try.py has --mode M and
  --mode-at M@F (checked: Original -> Remaster live, the picture right).
  THE LOGO (retaken 2026-12-16, owner: "too short ... the zoom happens right away ... use the remaster mode"): a
  sheet 45 x 14.3 m over the TV that waves (logo_sheet.gdshader: black left out, the film's top 74% - "Developed by
  Llamasoft", TEMPEST, 2000; not the copyright lines) showing a film of THE GAME'S OWN TITLE in REMASTER, 21:9:
  Museum\loops\t2k_logo.ogv (git-ignored, never shipped; 2016 x 864, 584 frames, 9.7 s). Made by record.gd, which
  can start another program (--program= --args=a|b --mode=N --skip=N --still --hz=N; the command is in its head).
  HOW WIDE: the Remaster's swirl reaches ~2.2 : 1 (measured over the title's frames at 32:9: lit from ~x 0.19 to 0.81,
  leaning right of the middle) - 21:9 holds all of it, wider only adds black sides.
  HOW LONG (a finding): the game holds its title for 250 passes of its attract loop (yak.s versionscreen: attime 250).
  Our Virtual Jaguar does one pass a frame - 4.2 s; the owner remembers ~10 s on a real Jaguar, i.e. ~2.4 frames a
  pass (the swirl's GPU drawing, most likely, takes longer on the real machine - so the swirl also moves slower there,
  in steps). The film matches the real pace: --hz=144 while filming (the game told the display runs at 144: it runs
  at 60 / 144 of its speed - one swirl step every ~2.4 film frames) - title frames 12 .. ~255. The emulator's own
  timing here is NOT fixed (it is the Tempest Collection's: C:\Tempest2k - the live CRT's attract has the same
  fast title). To look at there.
  T2K'S CLOCK UNDER THE MUSEUM (fixed 2026-12-16, src/tempest/main.cpp, THE MUSEUM lines: keep through a sync): it ran
  by the wall clock, so ticks slower than real time (a recording at 38-48 a second, exhibit_try) sped the game up. Now
  each tick is one refresh of the museum's display (its hz): slower ticks slow the game, a stall never jumps it.
  The VLM moved back to the left (40 degrees) to clear the wider banner.
  Checked in pictures (--pos=X,Z,YAW, --x=zone / zonetv / zoneplay): the door open with the bulb and the stairs, the
  stair top (the VLM lit by the music, its colour on the floor), the CRT with the Original title, the big screen with
  the Remaster. Not checked: walking up (the pad), the sound, the play itself.
- THE TEMPEST ZONE, the owner's second walk (2026-12-16), done: THE FADES - a part of the museum left fades its
  sound out in 1 s (main.gd zone_k, ZONE_FADE) and only then is switched off (its screens' films and games, the lawn,
  the lawn's music, the zone's music and the Jaguar's sound); a part come into fades in. THE VLM THREE TIMES THE SIZE
  (144 x 108 m, its seat 210 m, age step 1.8 m, its lamp's reach 260 m). THE "STARFIELD" was our 6,000 particles (white
  with no colour yet, spread over 80 m): gone. T2K IS PLAYED ON THE FLOATING SIGN (the curved 80" is gone - "washed
  out"): A at the Jaguar floats the view up in 2.5 s to 12.5 m before the sign (it nearly fills the view; the
  ultrawide's edges are cut); the sign shows the game's picture, its black left out as the logo's is, its crop opened
  to the whole picture (logo 74% -> 1.0, the sheet's height with it), its waving calmed to 15%. L3: back down, the
  program started again for the CRT's attract mode.
  PLAYING IT WAS SLOW (owner: "super rough"): the museum waited for each of t2k.exe's pictures (emulate, draw, read
  back, send 2048 x 864: ~8 ms) while doing nothing - 66 fps on average, dips to 11. Now the newest picture that has
  come is taken (the game works while the museum draws): 109 fps on average, the picture at most one museum frame
  later. A smaller window (1536 x 648) gained nothing. --x=t2kwait: the old way. Next if needed: the picture through
  shared GPU memory instead of a read back and a TCP copy (PLAN.md "Not yet").
- THE TEMPEST ZONE'S SKY (2026-12-16, owner: "the sky a dome ... textured with VLM1 in 3d mode reaching as far to
  the edges on the floor as possible all around"; "some are more 3d than others ... boost the ones with a low 3d
  response and rein in the ones with too much"; "the VLM particles lighting the floor, like reflections of
  fireworks"). THE DOME (vlm_stack.gd dome, vlm_stack.gdshader): the VLM in depth over a dome round the plain, its
  middle 25 m past the stair top - the picture's middle overhead, the edge of its view (every way out) at the horizon
  all round; each slice a shell, sheets of 24 x 18 cells bent by the shader, 40 m (new marks) to 180 m (old), 65% as
  high as wide. THE EVENING OUT: the live slices' depths (log of the zoom-and-age depth) - their 10th to 90th
  percentiles, eased - are stretched or squashed to fill 40-180 m; measured, a flat effect's spread 0.05 and a deep
  one's 1.5-1.9 fill the same room (a flat one by age: a tunnel of time). The VLM in the zone now changes effect by
  itself every 30 s in a random order (--set=auto_fx=30, auto_order=random). THE FLOOR (plain.gdshader; the plain
  now 400 m across, under the whole dome): SSR never sees a see-through dome, so the floor bounces the eye's ray out
  to the dome's middle shell and reads the flat VLM picture (vlm.exe's own) there - 7 taps of blur, hardly any
  underfoot, strong at a low angle; and a glow in the colours of the dome's low ring on that side, more toward the
  edge. Cost: frame times at the stair top as before (median 10.4 ms; the zone's ~130 ms hitches were there before -
  the next look). Tests: --x=domelog (each effect's spread), main.gd's frame times on --quit-after ("frames: ...").
  THE MIRROR (2026-12-16, owner: the floor's reflection "a pinched effect that spreads a smear of pixels from the
  centre out to the edges"): that floor reflection was a guess - one flat picture read along each bounced ray, and a
  glow by direction round the dome's middle, both smeared into spokes from the centre. Gone: the dome is now drawn a
  second time upside down below the floor (vlm_stack.gd mirror; the same shader with MIRROR defined), only where the
  plain is seen (plain.gdshader writes stencil 1, the mirror reads it, no depth test) - a true mirror, as sharp as the
  sky, faint underfoot and strong at a low angle (mirror_gain 0.4). The plain is now a plain dark sheen. Same frame
  times (median 8.3 ms at the stair top). --x=nomirror for the floor without it.
  MORE INTENSITY, LESS DEPTH; THE CARTRIDGES (2026-12-16, owner: "some of the effects are a little intense ... dial
  back the 3d by about 20% ... add our CRT++ with the trails"; the VLM down while a game is played; the CRT two feet
  up with a spotlight; "a small circular table ... Defender 2000 ... Space Horse"):
  - the shells 54..166 m (were 40..180: 20% less depth, the same middle; room4.gd SHELLS).
  - THE CRT++ SKY (vlm_glow.gdshader): vlm.exe's own picture as it draws it with CRT++ (trails, bleed, glow: its
    default look) on the dome's far shell behind the marks, the same mapping, added light (gain 0.7), and mirrored in
    the floor like the marks. --x=noglow without it.
  - while a game is played on the sign the VLM (marks, CRT++ sky, mirrors, its lamp) fades to nothing in 1.5 s and
    back after (vlm_stack.gd level).
  - the CRT's table 1.15 m (TV_TABLE), a spotlight on it; a round table on the visitor's left with two cartridges
    lying on it, spotlit. Looked at (within 9 degrees) and pressed - A, E or a mouse click (main.gd: a click is E) -
    that game plays on the sign as Tempest does: Defender 2000 (d2k.exe, its cartridge from Atari\) or Tempest 2500,
    or Space Horse (tempest\t2k_native.exe --t2500, T2K's cartridge from Tempest\). Anything else: Tempest. Their
    programs start only when played and stop at L3 (ports +2, +3 after the VLM's). A 4:3 game sits in the sign's
    middle, never stretched (logo_sheet.gdshader fill_w). Tests: --x=zonetv,cart0 / cart1 (played at 240),
    aim0 / aim1 (the view turned to a cartridge, what is aimed printed).
  THE FLOOR, SAFER (owner: "I have clipped through the floor"): the plain lies over the closed part of the stairs, and
  there floor_y took the stairs' slope - walking back over the stairwell dropped the visitor under the plain. Now over
  the stairs the floor nearer the feet is taken, and floor_y never moves the feet more than 0.5 m in a frame (a jump
  is no floor: they stay). --x=warp8,overstairs (walked back over the whole stairwell: 7.6 m all the way).
  THE SIGN ON TOP (owner: "sometimes it gets swamped with pixels"): the sign was added light, sorted among the VLM's
  marks. Now it is drawn after the VLM (render_priority 100; the VLM writes no depth, so walls still hide it - from
  the stairs it shows only through the opening) and covers what is behind it: blend_mix, its alpha from its own
  brightness, so the black is still the cutout (logo_sheet.gdshader).
- THE TEMPEST ZONE'S FOG (2026-12-16, owner: "some light fog ... for atmospherics"; main.gd _fog): thickening up the
  stairs' upper half, full on the plain, nowhere else. High effects: volumetric (density 0.015, lit by the zone's
  lamps - the VLM's lamp with 3x fog energy, so its colours tint the haze; a faint purple glow of its own). Medium and
  low: a depth haze (exponential 0.003, dark purple). Measured in the dark between the dome's halves: 1 with none,
  ~22 (blue) volumetric, ~28 the depth haze. The sign is out of it (logo_sheet.gdshader fog_disabled). Frame times
  the same (median 8.3 ms). The spots on the CRT and the cartridges light the haze round them, no hard beams.
  --x=nofog.
- THE TEMPEST ZONE'S FRAME RATE (2026-12-16, owner: "around 30 fps" coming up the stairs, "90 tops" after). Measured
  (each part of the zone's frame, --x=prof; a test walk up the stairs, --x=climb, every frame over 40 ms logged):
  THE ARRIVAL: one ~150 ms frame as the zone switched on - the first track's WAV (160 s, ~30 MB) read in one frame
  (156 ms; the programs' starts 4 ms each, hiding the hall 0.4). Now the tracks load on a worker thread: the first
  when the museum opens, the next while one plays (room4.gd _load_track / _music_loads); a track not loaded yet
  starts when it is. The climb and a track change: no slow frame.
  THE FRAME: T2K was 3.4 ms of it - its 2048 x 864 picture (7 MB) taken and put on the GPU every frame for a small CRT
  50 m off. Now in Original (the CRT) t2k.exe sends only the 4:3 middle at half size, 576 x 432 (1 MB; exhibit_link.h
  Send's part and shrink; THE MUSEUM lines in src/tempest/main.cpp - keep them through a sync); in Remaster (played
  on the sign) the whole picture as before; the CRT's crop follows the picture's shape. 0.3-0.5 ms. (Resizing
  t2k.exe's window instead crashed it on growing back - SDL's readback right after; not pursued.)
  At the stair top: median 11.1 -> 8.3 ms a frame (the test window's 120 Hz), the slowest 5% 13.4 -> 9.8 ms. Left: the
  VLM ~0.9 ms (its slices into the dome's texture). Tests: --x=climb, prof, nexttrack.
  THE ZONE'S CRASH (2026-12-16 / 17, owner: walking across the zone, "within around 10 seconds", the VLM glitched and
  the frame rate fell to single digits; a test of it hard-locked the owner's PC): the VLM's effect, not the zone.
  vlm.exe read the Lightsynth Collection's vlm_settings.txt and so started on the last effect saved there, 3-8
  Psychedelic Vortex (T2K with the owner's settings: 114 fps; only fx_bank = 2 differed). 3-8 zooms its feedback in
  every frame (x1.0-1.66; measured headless: VLM_DEPTHLOG=1 vlm.exe --headless --set=auto_fx=0), so the dome's oldest
  slices had been zoomed ~1e12 times (60 of 96 past 64x; a still effect such as 1-4: none). The dome bends a slice
  by how far out it is (vlm_stack.gdshader: out_ -> theta), so each of their triangles wrapped round the sphere
  thousands of times - 96 shells and their mirror covering the screen over and over: the GPU swamped. And the
  museum's auto changes saved each effect back over the owner's. NOW: THE DOME'S GRID IS IN THE VIEW
  (vlm_stack.gdshader): each slice's grid covers the part of the view it reaches (its canvas corners' box, held to
  the view) and each point works back through the slice's map to its canvas texel - cells are never more than 1/24
  of the view, however zoomed. (A first try held the shells at the horizon instead: the owner saw "bright exploded
  vertices everywhere" - a zoomed cell's corners pinned to the ring, stretched across the sky. Gone.) A slice zoomed
  past 64x is dropped (vlm_stack.gd ZOOM_GONE: past that the map runs out of float precision). vlm.exe and vlm2.exe
  always get the museum's own folder (exhibit.gd OWN_SETTINGS); Neon reads only its own folder beside it - not
  changed. 3-8 in the dome now: the sky a field of big yellow / pink blocks - as the flat VLM's 3-8 is (headless
  --shot: chunky yellow and pink in its hexagon); 1-4 as before. Measured at the stair top (--x=warp8,fpslog
  --quit-after=620; logs\zt's room4_vlm starts on 3-8, logs\zt14's on 1-4): 3-8 106-109 fps, 1-4 105-120. TESTS OF THIS:
  keep them short (--quit-after <= 900, a timeout), and check vlm.exe / retro8.exe are gone after (they outlived the
  test runs here).
  T2K ON THE SIGN, STUTTERING (owner 2026-12-17: "it reports quite a high frame rate but the audio stutters and it's
  sluggish in play", Defender 2000 "fairly normal"): t2k.exe took the museum's ticks as its clock (each one 1/hz s),
  d2k.exe the wall clock. Ticks counted as time run the game slower than the sound card whenever the museum gives
  fewer than its stated rate (119 of a rounded 120, any slow frame), so the sound ran dry and its cushion grew (each
  time +10 ms: more lag). Now the wall clock live, the ticks only while the recorder runs (tick flag 32, send_sound:
  record.gd, so a recording slower than real time still isn't sped up). Measured, T2K played on the sign 12 s
  (SOUND_LOG=1, --x=zoneplay,t2klog - t2klog gives it --from-launcher so its stderr goes to <its userdata>\logs\
  t2k.log): before, ran dry 3 times, cushion 30 -> 60 ms; now none, 30 ms held. Its frame rate was never the problem
  (117-120 both ways).
  THE SIGN PLAYED: ITS VIEWS AND ITS BACKING (owner 2026-12-17, the T2K screens' "deeper problems"). R3 / Tab while
  played (room4.gd VIEWS, pose()): Close - the first view a metre further back (PLAY_FROM 13.5, was 12.5: the sign
  45 x 19 m, the 72 degree view takes in 18 m of its height there, ~32 m of its width at 16:9); The whole screen -
  back till the 45 m fit the view's width (x WHOLE_MARGIN 1.04: ~18 m at 16:9, worked out from the window's shape);
  From the ground - GROUND_BACK 1.5 m further, the eye 0.45 m off the plain, tilted up to the middle of the sign's
  span (the Jaguar's table and stool before it). THE BACKING: the VLM is off while played, which left the dome's edge
  on the floor as a line behind the game - now a pure black sheet (unshaded, out of the fog, no shadows; drawn just
  before the sign, render_priority 99) 1.5 m behind it, 18% wider, 15% taller above, down into the plain, fading in
  and out with the play. Tests: --x=zoneplay,zoneviewN (R3 N times at 600; zoneview alone logs the view and saves the
  game's own picture every 600 frames), noback (the backing left out). T2K's attract goes dark now and then (frame
  900 of a run: its picture all but black) - a shot to judge the sign wants a frame like 1200.
  THE STAIRS' MUSIC (owner 2026-12-16: "one track starts ... then by the top another"): a restart always took the next
  track, so the music fading out near a quarter of the way up and coming back changed the tune. Now one track - the
  first of the sorted ones (FIRST_TRACK: rave4 - owner: "I don't like that music" of tune1, "tripping over itself"),
  the VLM on it too - starts very quietly just through the bedroom's other door (the corridor is now the Tempest
  Zone's: main.gd _zone_of; its programs start there too) and is full by the top; it starts from silence (it had a
  loud first frame); coming back plays the same track again; only a track's end moves on. Tests:
  --x=throughdoor,climb,reclimb,prof (the music's level logged).
  THE SECOND TUNE (owner: "it starts playing tune1 as well as we climb"): T2K's own attract-mode music - t2k.exe
  played its sound out of its own speakers at full level; the museum's volume in each tick was read by no program.
  Now t2k.exe takes it (src/tempest/volume.cpp SetMuseum, main.cpp - THE MUSEUM lines, keep them through a sync) and
  the zone sends 0 until the game is played: the stairs' tune is the only music; at A it goes in half a second and
  the game's sound takes over (the VLM is silent: its tune only feeds its line-in).
- SPIKE 2 (2026-12-16; works, the owner to walk it; committed 94497f8): THE VLM IN DEPTH. `vlm_depth.bat` = a stand of its
  own (src/museum/vlm_depth.tscn / .gd: a dark floor, the stack, the flat picture beside it, the keys in the
  script's head and on the screen), not a room yet. The room's part is src/museum/vlm_stack.gd + .gdshader (a node:
  feed it the exhibit's states).
  HOW: vlm.exe --exhibit-depth (src/lightsynth/vlm_depth.h / .cpp, THE MUSEUM marks in vlm_machine / vlm_frame /
  vlm_main - keep through a sync) sends with each picture, for each VLM frame, (a) the pixels written AFTER the
  feedback module - the live marks alone (Machine::W8 flags the writes to the screen being drawn; cleared when beta
  runs), colour at full intensity + the intensity, the whole 384 x 384 canvas, and (b) the feedback's map of that
  frame as numbers (new = L old + t, from beta's blit registers; its dimming; its window). The museum keeps 96
  slices in a texture array and runs every later map on each (so nothing is resampled: sharper than the VLM's own
  smear), all drawn in one mesh, oldest first. A slice's place: its distance from THE SEAT (9 m in front of the
  plane) = seat x zoom^-gain + age x step, its size scaled by the same ratio - so FROM THE SEAT THE SHEETS LINE UP
  INTO THE FLAT VLM'S PICTURE whatever the knobs say (checked in pictures against the flat one), and from anywhere
  else the feedback has depth: zoomed in = towards the seat, zoomed out = away behind the plane, a turn = a twist.
  WHAT THE 90 EFFECTS DO (looked at headless: VLM_DEPTHLOG=1 prints each frame's feedback): 48 are "straight" - no
  zoom, no turn, only dimmer by 3 to 55 a frame and a move up / down; 34 zoom and / or turn (x0.54 to x3.3 a frame,
  up to 168 degrees); 8 have no feedback at all (5-1, 7-9, 8-1..4, 8-7, 8-8: the picture cleared each frame). So zoom
  alone gives most effects no depth: hence "depth per frame of age" (now 0.06 m; C / V). No effect draws before
  its feedback. Three drew nothing to the test beat (3-1, 3-7, 8-5: they wait for a trigger or louder music?).
  MEASURED: 120 fps at 4K on the stand, ~590 KB a slice over the link. vlm's smoke pictures SAME.
  THE OWNER'S CALLS, after walking it: the two depths (zoom gain 1.0, age step 0.06 m), whether the picture's edges
  stay cut (N: the canvas is 384 rows, the Jaguar showed 240 - there is more picture than anyone saw), the size
  (8 x 6 m, the seat at 9 m), whether the 8 effects without feedback should leave a wake of their own.
  OPEN: the music (vlm.exe listens to what the PC plays - in the hall that is the museum's own sound, every game
  in it; a tune of the hall's own sent down the link would be steadier); the link's volume; sheets are flat
  ("points for the bright pixels" not tried); no smoke check for the stand (it needs a window).
#### THE T3K ROOM'S 2000 MAKEOVER (2026-12-16, owner: "it's really boring right now") - THE ROOM REMOVED 2026-12-17
(Tempest 3000 moved up to the Tempest Zone: "ALL THE TEMPESTS" below. Its TV, AV stand, DVD player and the disc's
loading went with it to its station - station.gd; the sofa, shelves, discs and the game's lamps went.)
- A big widescreen CRT (a deep body, its back tapered) on a black AV stand; the silver DVD player on the shelf
  underneath, its tray in a slot. A sofa with arms on the rug. Right of the TV a shelf of DVDs (below) and CDs
  (above), a CD tower on the left - one MultiMesh of cases, their spines' colours. Discs lying about: two on the rug,
  an open case, one on the side table by the sofa with Edge (on another magazine) and Tempest 3000's DVD case (its
  cover art/panels/t3k.png). The owner: no Y2K calendar.
- THE DISC: T3K isn't running till the disc is in - the TV shows the player's blue standby. A (by the TV): the
  view dips to the player, the tray slides out, the disc comes up before the eyes (label to them), turns flat and
  arcs down on to the tray, the tray takes it in - LOAD_SECONDS 2.6 (owner: no more than 3) - then Tempest 3000
  starts and is played (the view to the screen; the standby blue till its first picture). The disc stays in: L3
  and A again plays at once; leaving the tunnel's part takes it out (the game off).
- Tests: --x=warp12,t3kload (the frames logged: 400 to 712 at 120 Hz).
- THE GAME'S LIGHT (owner: "the room lights up with the game as well, but keep it on the tv"): three lamps just
  before the screen take the colours of its picture's left, middle and right thirds (sampled 12 times a second,
  GAME_LIGHT_GAIN 5: T3K is thin bright lines on black), eased; the room's own lamps go down to ROOM_DIM (15%) while
  it's played and come back after. The game stays on the TV. --x=warp12,t3kload[,t3kback] logs the lamps.
- ITS VIEWS: R3 (Tab) while Tempest 3000 is played goes round T3K_VIEWS - the screen (90% of the view, the start),
  the screen with the room around it (68%), from the sofa, from the rug. --x=warp12,t3kload,t3kviewN.
#### ALL THE TEMPESTS (owner 2026-12-17: "Since this is the Tempest Zone, why not make it run all the Tempests here?")
- The plan (the owner's option 1, with theming): T2K in the middle as it was; Tempest 3000 to the LEFT, Tempest 4000
  to the RIGHT, each a machine of its own with its own big sign above it doing T2K's trick (the game takes its sign
  when played). The Vita for TxK on a plinth in the middle (its spawn). TxK PC's VR: the holodeck, later.
- STATIONS (station.gd, a node each, made by room4 _build_stations): at (the CRT's x - 3, ez -/+ 30) facing back down
  the zone; T3K: the widescreen CRT on its AV stand, the DVD player and tray (the disc load as before); T4K: a desk
  and a 27" monitor. Each: the glass (standby blue, the game's picture when it runs), a glow, a spotlight.
- THE SIGNS: the T2K sheet (logo_sheet.gdshader), 21:9, at (the logo's x - 6, its height, ez -/+ 40), turned in.
  Small (60%) when not leading, 85% when the visitor heads for it (nearer its front than the CRT: it LEADS), full
  size when played - its bottom kept. Not leading: dimmer (logo_sheet's new `gain`: the side signs dim; before, its
  `lit` was only on/off). Played: the game's picture, the black backing behind it (from into the plain to past the
  sign's top as it is - it grows), the views on R3 (room4's three: close / the whole screen / from the ground).
- THE FILMS (Museum\loops, git-ignored, never shipped; made by record.gd from the owner's own copies):
  t3k_logo.ogv - T3K's own spinning intro (the dot spins up into TEMPEST 3000, frames 0-310, before the zoom
  through it), filmed at --fixed-fps 30: the game runs a frame a tick, so it plays at HALF SPEED in real frames
  (10.3 s, looped; the owner: "slowed down and looped"). (--hz=120 does not slow T3K: it ignores the rate.)
  t4k_logo.ogv - T4K's title screen (the splash is a still with the copyright lines), 10 s from 40 s in (its
  shapes moving behind the logo loop seamlessly); the sign shows its top 75% (film_v1: the logo, not "Press A ...",
  the width from that shape - never stretched) at gain x2.4 (the title is dark in the game itself). record.gd can now
  film a Steam game through its helper: --steam=688140 --port-file=<Steam>\Tempest 4000\t4k_museum.txt.
  Until a film is there, a sign shows its game's name.
- ONLY THE NEAR STATION RUNS: a station's game wakes within LIVE (16 m) or played, sleeps after; the zone's music
  is off while a station is played.
- T3K'S FRAME RATE (owner 2026-12-17: "around 90 here", fine in its old room; T4K good). Godot's own work was small
  (gpu ~2 ms, room4 ~4 ms a frame): the graphics card was shared - T3K (120 a second), VLM-2 for the dome, the zone's
  VLM drawing on unseen (faded out, its slices thrown away) and T2K on the CRT behind the visitor at 120. --x=prof
  (now with vlm2 / stations in room4's parts) at warp12,t3kgo: 94.5 fps; the dome kept off (--x=novlm2) 112.7.
  Now: a program nobody sees gets NO TICKS (it waits for the next and draws nothing - exhibit.cpp's WaitTick has no
  timeout): the VLM while faded to nothing (stack.level 0: a game on a sign, or the VLM-2 dome in); T2K while a side
  station is busy (the CRT keeps its last picture); and VLM-2 ticks at 60 (every other tick) while T3K is played (the
  dome at a quarter then; as Neon behind Space Giraffe). Measured: 119.1 fps, frames median 8.3 ms, 99% 11.1.
  T2K after the pause (--x=warp12,t3kgo,t3kstop,t2klog,cadence: played to frame 2100, then back): its pictures even
  again within 5 s, its sound never ran dry (t2k.log: no growth of its cushion).
- THE DOME, HANDED OVER: VLM-2 (its own program, port +11, effect 51 on T3K's tune, quiet) on a hemisphere of its
  own round the plain; it comes in (and the VLM goes out) while T3K's station leads or is played, sleeps 5 s after.
  Effect 51 is the tunnel's (the owner's pick there); on the dome it reads as a flat magenta - for the owner to judge.
- THE VITA'S PLINTH: a dark cylinder (r 0.32 / 0.38, 1 m) at (the stair top + 22, ez) with its own spotlight; the
  Vita's rest (main.gd: room4.plinth_top). --x=vitalook: aimed, picked up, TxK's pictures from ~4 s.
- TEMPEST 4000 IN THE MUSEUM (src/tempest/t4k/xinput_proxy.cpp, T4K_MUSEUM blocks - "THE MUSEUM ... keep it through
  a sync"; tools/tempest/build_t4k_helper.bat defines it and links exhibit.cpp): Steam's game (bring your own), the
  port left in t4k_museum.txt in the GAME'S OWN FOLDER (Steam started the Win7-8 build, not Win10: the helper reads
  ..\t4k_museum.txt first; room4 puts xinput1_4 + xinput1_3 in both builds, as the launcher does). The mode dialog
  answered 1280 x 720; DXGI's CreateSwapChain (and D3D11CreateDeviceAndSwapChain's) made windowed at that size,
  SetFullscreenState held windowed; the window hidden (kept "active"); no Atari video; each Present waits for the
  museum's ticks (a frame every hz / 60), the back buffer copied to a staging texture and sent; the pad is the
  museum's (XInputGetState from its tick); the sound at the museum's level, the level found put back when it goes.
  Checked (Steam, 2026-12-17): pictures 1280 x 720, 150 a 300 museum frames; --x=cadence: 2 x 300 (all even), 1 tick
  behind; the level put back each run. Not checked: playing it with the pad (the owner's walk).
- TEMPEST 4000 AT HALF SPEED, ITS LINES THIN (owner 2026-12-20: "readout is 120 but gameplay is at least 2x slow ...
  the web lines are too thin, I think our filter to remove the black BG might be removing some detail"). THE SPEED:
  windowed, the game takes each frame as 1 / the desktop's refresh - DwmGetCompositionTimingInfo's rateRefresh, read
  every frame (0x43c89c, Win7-8 build; full screen its own mode's) - while the museum gives it a frame every hz / 60
  ticks: at 120 Hz 60 frames a second, each counted 1/120 s. The helper (museum build) now answers that call with the
  rate it is given (hz / the ticks a frame; logged "the game's frame rate told 60.00 Hz (the desktop's
  10000000/83336)"). Pictures still 60 a second (150 a 300 museum frames). THE LINES: the sign's cutout
  (logo_sheet.gdshader: black see-through, fading in to 12%) took the lines' dim edges a little; while a game is
  played the sign has its black backing, so it is solid then (uniform solid = the play blend, room4.gd T2K's sign
  too). The real limit was the size: the game drew at 1280 x 720 and its lines are a pixel or so wide AT ANY SIZE
  (they scale with it - measured at 1920 x 1080: the same width on the sign), each stretched ~2-3x on a 4K screen and
  softened. Now 1920 x 1080 (kMuseumW / kMuseumH): crisper; the museum held 118-119 fps (gpu 1.9 ms). Tests:
  --x=warp19,t4k,t4kgo,t4kfire (A every third of a second once played),t4klog,t4kview1; logs\t4k (web_ab.png: the
  cutout vs solid, t4k_v0.png: the play view at 1080p). Not done: thicker lines than the game's own.
- DEFENDER 2000 ON THE JAGUAR'S SIGN: WIDE, ITS OWN COLOURS (owner 2026-12-20: "isn't showing in widescreen format,
  and its picture appears a bit blown out - bright areas too bright, dark too dark"). WIDE: d2k.exe's wide screens
  (d2k_widescreen, "Defender 2000 only" by default) fill the WINDOW around the 4:3 game - it ran --winsize=1152x864;
  now 1536x864 (room4.gd CARTS): play 16:9 on the sign (the title and menus stay 4:3, as the game has them). THE
  COLOURS: the sign (logo_sheet.gdshader) showed picture x 1.6 through the museum's Filmic curve (look.gd, white 6):
  mid-tones lifted 20-30 levels, everything over ~82% past the glow's threshold (1.0) - the whites bloomed. A game
  played on the Jaguar's sign (Tempest 2000, Defender 2000, Tempest 2500) is now sent as the light the curve turns
  back into its own colour (Godot 4's Filmic inverted: true_k = the play blend), no brighter than top = 1.5 (the
  glow kept to the brightest). Measured, the title's brightness spread (0-255, p25 / p50 / p75 / p95 / p99): the
  game's own 30 / 48 / 80 / 206 / 245; before 41 / 66 / 110 / 214 / 229; now 33 / 51 / 84 / 205 / 229 (top 1.0:
  whites to 214; exact (6): mids lifted by the bloom). Logo films keep x 1.6. Tests: --x=zoneplay,cart0,zoneview
  (the game's own picture saved every 600 frames),zonefire (A for the played game from frame 900),oldgain (as
  before); logs\t4k d2k_cmp.png (game / before / 1.0 / 1.5 / 6), d2k_play.png. Not done: the side stations'
  Tempest 3000 / 4000 (still x 1.6 while played).
- THE WAY DOWN: the T3K room is gone; the VLM2 tunnel runs on (TUBE_L + the room's length) to the long room's
  west wall and its door (room5.gd: tx1 = tx0 + TUBE_L + ROOM_T.x).
- Warps: warp12 = T3K's station (was the T3K room), warp19 = T4K's station (last: the others kept their numbers).
- Tests: --x=warp12,t3kgo (A at its machine from frame 300 till it takes), t3kviewN / t4kviewN (view N once
  played), t3klog / t4klog (logged; t3klog also saves the dome's pictures), t4k (scripted: put the helper beside the
  game). Steam for T4K: the owner's leave for this work (2026-12-17).
#### THE LIGHTSYNTHS' CONTROL (owner 2026-12-17: "a general control on X anywhere in the room")
- X (F) on the Tempest Zone's plain, 1 m past the stairs' top, nothing played (room4 synth_can): the visitor stands
  still - the right stick still looks round - and the pad goes to a lightsynth: the d-pad steps its effects (the VLM:
  left / right an effect, up / down a bank; VLM-2: +-1 / +-10), the left stick plays it (the VLM's interactor, VLM-2's
  joystick - the right stick is kept from it: VLM-2 adds both), Y an effect at random. LB / RB (Q / E) switch
  between the VLM and VLM-2 - the dome shows the one chosen (the other fades). X again: done - that lightsynth, on
  the effect it has now, stays the zone's own (userdata\museum\tempest_zone.cfg: sky, chosen) till changed here.
  Keys: arrows = the d-pad, WASD = the left stick, R = Y. The prompt names the lightsynth (the VLM's "bank-effect").
- These are the lightsynths' OWN controls (vlm_menu.cpp, vlm2_menu.cpp - their default binds: Y = random): the
  museum passes only the d-pad, Y and the left stick, with "a visitor is playing" set (exhibit_link: the virtual pad).
- Once chosen: the VLM starts with --set=auto_fx=0 (no more changes every 30 s; restarted once at "done" for that -
  it starts on its saved effect: fx_bank / fx_effect in its own settings), VLM-2 without --effect=51 (its own last).
  VLM-2 chosen: it is the dome wherever the visitor is up there (out while T2K or T4K is played, a quarter while T3K
  is); the VLM chosen: T3K's station still hands the dome to VLM-2 while it leads (its cousin).
- Warped away mid-mode (the menu): the mode is left, nothing kept.
- Found on the way: the zone started vlm.exe twice, 4 ms apart (the first track's start restarted it on the same
  tune) - the first one lingered a few seconds after many test runs. Now it restarts only for a new tune.
- Tests: --x=warp9,synthgo[,synthlog] (on at 300; the VLM right, right, down; VLM-2 at 780, right, Y; done at 1200 -
  logged; synthlog: both programs' logs with their "effect" lines). Checked: the VLM 1-4 -> 1-5 -> 1-6 -> 2-6, VLM-2
  51 -> 52 -> random; tempest_zone.cfg sky = 1; the next walk opens on VLM-2. Not checked: the pad itself (a scripted
  run reads no pad: main.gd's _synth_pad - the owner's walk).
#### THE OWNER'S FIRST WALK OF ALL THE TEMPESTS (2026-12-17) - changed
- EACH LIGHTSYNTH ITS OWN LOOK ("the override ... only sets the new look for that VLM, so when triggered by machine
  proximity your favourite comes up, but they're not playing over each other"): no "sky" choice any more. The mode
  (X) still switches with LB / RB and shows the one being set; on X, each one the pad moved keeps its look
  (tempest_zone.cfg vlm_chosen / vlm2_chosen; the first file's sky / chosen read as the one it named). Which is up is
  the place's alone: VLM-2 while Tempest 3000's station leads or is played, the VLM everywhere else, one fading as
  the other comes. The mode opens on the one up where the visitor stands.
- THE STATIONS 80 DEGREES ROUND (SIDE_ANGLE; "more separation of lightsynth triggers"): on lines out from the dome's
  middle (the stair top + DOME_AT) at -/+80 degrees from Tempest 2000's, the machines as far out as the Jaguar's TV
  (25 m), the signs as far as its sign (39 m), both FACING THE MIDDLE - played, the visitor looks out at the dome's
  edge ("facing the outside of the dome rather than forwards"). station.gd setup takes the angle; the machines'
  footprint (room4 allowed) is in their own turn; warps 12 / 19 face them.
#### VLM-2 IN DEPTH (2026-12-17; owner: "give VLM2 a 3d effect in the dome as well ... the real depth, like the VLM")
- vlm2.exe --exhibit-depth (src/lightsynth/vlm2_depth.*, THE MUSEUM blocks in vlm2_main / vlm2_engine - keep
  through a sync): each N501 frame's HD command list (vlm2_hd.h) taken apart - the main move (the biggest feedback /
  layer copy / warp: its affine map, in a 384 x 288 canvas of the view; the warp no move) and its fade (the
  feedback's decay, the copy's k, the warp's 1 - k), and the paint alone (lines, discs, fills, textures) drawn on
  black by a CPU HdRenderer of its own. Sent as the VLM's "VLMD" packets (vlm_depth.h) with byte 54 = 1 (VLM-2: the
  canvas is the view), a float gain at 60 and flags 8 (no slice: a part of the move).
- SMOOTH AT 60: the N501's 20 frames a second; each frame's move goes in three parts, one a 60 Hz field (the map's
  cube root about its fixed point - polar turn / stretch - and the gain's; the third the exact rest), its marks with
  the third, as the HD preview shows the frame two fields on.
- The museum: vlm_stack.gd takes the gain (gains[] times each frame; the shader's xg - the VLM's are 1) and the
  smooth sampling (smooth: VLM-2's HD marks; the VLM's stay sharp pixels). room4: stack2, the same dome as the VLM's,
  age_step 0.18 (20 slices a second); its own CRT++ glow behind (vlm_glow, VLM-2's picture, gain 1.2: the effects'
  ground - the feedback's fade colour, 51's magenta - is no mark, only there). The flat dome only till the first slice
  (--x=flatvlm2: flat throughout). Cleared when VLM-2 sleeps.
- CHECKED: --x=flatdepth2 (its slices at no depth) rebuilds VLM-2's own picture (t3klog's vlm2_dome_N.png); effects
  51, 52, 75 in depth (vlm2fxN, pitchN - new test switches: an effect; the eyes N degrees up after a warp).
  T3K played at its station: 119.1 fps (flat 119.2), the museum's GPU +0.8 ms; at the station not playing 119.2.
- FOUND ON THE WAY: room 2 (the Panopticon) took the visitor at Tempest 3000's new place, 80 degrees round and above
  it, as in the room - its Psychedelia wall ran unseen and T3K played at ~90. contains() checks the floor now.

## 8. THE WAY DOWN: THE STAIRS, THE VLM-2 TUNNEL - A SNAKE (room5.gd)

### Now
- REBUILT 2026-12-18 (owner: "condense [the back half] into two stronger sections"; "make it curvy like a snake ...
  blend between effects as we walk through"). The stairs down from the plain as they were; the tunnel is now 34 m
  and winds (SNAKE_A 2.4 m each way, 1.5 turns, straight at both ends), its floor with it. In thirds it changes
  VLM-2's effect (EFFECTS 122, 33, 56 start to end - the owner's, 2026-12-20; before: 51, 23, 77): the wall cross-fades from a held copy
  of the old picture to the new over BLEND 2 s (tunnel_wall.gdshader `before` / `blend`). It opens straight onto the
  void's landing; VLM-2 stops once the visitor is out (the part's fade).
- THE TUNE (owner 2026-12-20): Tempest 3000's track 18 (T3K_TRACK; was 1). WHAT VLM-2 HEARS (owner: "the t3k
  track should be default, only listen to the PC when no music is playing"): the music's own file at its own level -
  track18.wav (t3k_music.py FULL_TRACKS; round) or a picked track's WAV (the music box's) - and the PC only when the
  panel's "The PC's sound" is on. No more whisper here (it was for effect 91; the Tempest Zone's VLM-2 still hears
  track 1's). A new file restarts VLM-2: the stretch's effect waits for its first picture (a command sent while it
  started was lost - the walls stayed on the last effect). Tests: tubewalk (logs what VLM-2 hears),
  tubewalk,vlm2_tunnel_music (T3K -> Polybius 3 -> the PC; logs\tunnel18d).
- GONE: the long room and the Gridrunner++ room (their three games are on the Pocket PC: section 14), main.gd's
  parts POCKET and GRID (the enum keeps them, unused).
- Tests: --x=warp11 (the tunnel), warp13 (its far end), tubewalk, walkdown (out onto the landing, who's awake),
  descend, vlmstep, vlm2shot. Seen 2026-12-18: the walk changes effect twice (logs: stretch 0/1/2, blend 0..1).
- Open: the effects are the owner's to pick; the floor strip is plain black.
- THE FLOOR A MIRROR (owner 2026-12-18: "the floor of the VLM2 tunnel should be reflective"): screen-space
  reflections left it black (at the tunnel's grazing angles the rays leave the screen). tunnel_floor.gdshader works
  the mirror out itself: each floor point knows its place (UV: metres along the snake and across; COLOR: the across
  direction), the eye's ray bounced off it is followed to the round wall in the cross-section, and the wall's picture
  is read there (the blend between effects too: room5.gd _wall_param sets both). Seen: --x=warp11.
- THE PANEL IS THERE (owner 2026-12-19: "the VLM2 Tunnel doesn't have our new VLM/music control panel"): checked,
  nothing changed - X anywhere along the tunnel's floor opens it (THE VLM, VLM-2, THE ROOM, MUSIC), seen in a
  scripted run at both ends (--x=warp11,tubepanel / warp13,tubepanel). Not while VLM2 is being played (A), nor on
  the stairs. What the owner met is not known yet.

### History (the entries as they were written, in the old file's order; #### = the section they came from)
#### Now, as it stood before the back half was rebuilt (2026-12-18)
- Down behind the TV: the VLM-2 tunnel (effect 51 on T3K's track 1), the long room (a quiet gallery: Deflex and Hover
  Bovver 2 live in portrait frames, stills when not live), the Gridrunner++ room (its screen's sides slide out to 16:9
  when played; "Between the consoles" panels; a NUON player and the Pocket PC model on plinths, Deflex on its screen).
- Tests: --x=warp10, 11, 13, 14, play1..3, walkdown, galwalk. Open: the panels' words are the owner's to rewrite.

- THE WAY DOWN (2026-12-16, a block-out; owner: "another flight of stairs going down through the floor ... a tube
  tunnel ... a small cozy room with a DVD player ... a rectangular room around 2:5 ... Gridrunner++ ... in portrait";
  src/museum/room5.gd, tunnel_wall.gdshader). Three new parts of the museum (main.gd Zone TUBE, POCKET, GRID; zonemap
  letters U P G), all east of the stairs' foot at ground level, under the plain:
  - THE STAIRS DOWN: 6 ft behind the TV's table (room4.gd dn0), the climb mirrored (40 steps, 7.6 m down, 12 m long).
    The plain is open over their first 14 steps (a purple lip round the hole; room4.gd allowed keeps one off it), then
    they are roofed. Their upper half is still the Tempest Zone (its sky above); below, the tunnel's part. Dim lamps
    turning from purple to the tunnel's yellow-green on the way down.
  - THE TUNNEL: 30 m, round walls (R 1.9 m) over a flat polished floor 3.2 m wide (SSR in it). The walls play VLM2
    live (vlm2.exe --effect=N --winsize=640x480, port +50; it hears the PC's sound: the tunnel's tune), mirrored
    repeats every 5.4 m along and twice round, so no seams. Five lamps along its top take the picture's colour.
    EFFECT 91 (owner: "definitely called 91 in the popup ... a pure tone of yellow and green like oils mixing"): VLM2's
    91 follows the sound's loudness - loud, a blue snowflake on dark blue; silence, flat still green halves; the
    yellow and green oils only at the edge between (x0.0006 flat, x0.0009 snowflake on T3K's track 1; renders in
    logs\vlm2fx\e91, made with vlm2.exe's new --effect-at=F:E test option). So VLM2 hears its own copy of the tune at
    x0.0008 (t3k_music.py: track01_vlm.wav, float; vlm2 --music=... --music-loop: music.cpp LoopTestFile), not the
    PC's sound. Even so it shows the oils only now and then, the snowflake most of the time: to settle with the owner.
    VLM2's "Effect N" toast is not drawn in the museum (vlm2_main.cpp, THE MUSEUM).
  - THE JOINS (owner: "the wall on the other side of the VLM2 tunnel is clipping ... at the tops of the stairs ...
    the roof of the stairs ... a flat diagonal plane"): both flights (room4.gd, room5.gd) are now whole pieces
    (geom.gd: an outline made solid) - the steps one solid, each side wall one piece, the roof one flat slope H over
    the steps meeting the plain's underside exactly, the opening from there (room4 open_x, dn_open). Before, each
    step's roof slab reached inside the plain's 20 cm a few cm under its top and fought it. The tunnel's end and the
    T3K room's west wall were two walls in one place: now one. Each doorway one wall, as high as the taller room
    beside it (the long room saw over the T3K room's 2.6 m wall); each room's floor starts under its west wall (the
    doorways had none); the last down step had no height. Tests: --x=view_X_Y_Z_YAW_PITCH (anywhere, degrees).
  - THE MUSIC: Tempest 3000's own tracks, ripped from the owner's disc (tools/museum/t3k_music.py: the 19 Ogg streams
    in Tempest 3000.nuz -> Museum\audio\t3k\, git-ignored, never shipped). Track 1 (room5.gd T3K_TRACK), quiet at the
    tunnel's mouth, full 80% along (-26 dB -> 0 dB on the scripted walk), out while T3K is played.
  - THE T3K ROOM: 5 x 5 m, 2.6 m high, warm: a rug, a sofa, a wooden stand with a DVD player and a 42" 16:9 TV (the
    Jaguar's is a 24" 4:3). T3K (t3k.exe --winsize=1280x720, port +51) runs its attract mode on it, silent: t3k.exe now
    takes the museum's volume (t3k_runtime/native_live_host.h, THE MUSEUM - keep it through a sync). Near the TV, A / E
    / a click plays it: the view before the TV, filling it, the game's sound; L3 back to the sofa.
  - THE LONG ROOM: 20 x 8 m, 4 m high (2:5, its doors at the narrow ends); two upright Pocket PC screens (2.1 x 2.8 m)
    in the middle of the long walls, Deflex on the left, Hover Bovver 2 on the right.
  - THE GRIDRUNNER++ ROOM: 12 x 14 m, 7 m high; an 8 x 4.5 m (16:9) screen on the wall ahead as one comes in, its sides
    shut to a portrait band; A slides them out to the full 16:9 (1.6 s) and back.
  - THE GAMES LIVE (2026-12-16, owner: "hook up Deflex, HB2 and GR++"): room5.gd games[] - Tempest 3000, Deflex,
    Hover Bovver 2, Gridrunner++ - each its program running while its part is on (silent but while played), its
    picture on its screen; near it A (E, a click) plays it: the view before the screen at ~90% of the view, the pad
    the game's; L3 (E) back where one stood. Ports +1 (T3K) .. +4 after the VLM2's.
    - Deflex, Hover Bovver 2: pcvm's museum mode (src/pcvm/pcvm.cpp, THE MUSEUM; exhibit.cpp built into the 32-bit
      ptc.dll, ws2_32): --exhibit=<port> on the exe's command line -> into the game's folder (DllMain: Godot can't
      set a started program's folder), no window (hidden), the museum's pad as an XInput pad while played, each
      game frame one tick (their own 30 ms pace), the 240x320 picture sent (our crosshair in it where the pad points,
      as on the desktop), PlaySound at the museum's volume (waveOutSetVolume). They run from build\userdata\<id>\ as
      the launcher sets them up (the museum copies the newest build\pcvm\ptc.dll there; not set up: a note on the
      screen - play it once from the launcher).
    - Gridrunner++: third_party/patches/grpp/0004 (built with GRPP_MUSEUM_SRC = our src: tools/gridrunner/
      build_grpp.bat): --exhibit=<port> (a hidden window; the link's virtual pad), --userdata= (its saves apart from
      the player's), a tick before each picture, the picture read back before the swap, its sound at the museum's
      level (Audio::setVolume). In the museum: 1280 x 720; its wall 8 x 4.5 m shut to the middle 3:4 (its own upright
      picture) until played, then the sides slide out to the 16:9. The patch is ours, here only: a sync from the
      Gridrunner Collection's grpp must keep it.
    Tests: --x=warp13,play1 / play2, warp14,play3, warp12,play0.
#### THE CATWALK AND SPACE GIRAFFE (room6.gd; 2026-12-16, a block-out: the owner to walk it) (part)
- (THE WAY DOWN's tunnel VLM2, 2026-12-16, owner: "it keeps resetting to 0") VLM2's own auto change "with the music"
  picks its next effect at random from 0 up to the music's level (vlm2_control.cpp: pick(ctx, b.fast) - the
  original's way); the tunnel's VLM2 hears a whisper (effect 91 needs it), so every pick was 0. It had been turned
  on in its menu while played (saved in userdata\museum\room5_vlm2). The museum starts it with
  --set=auto_change=off (this run only; the saved setting kept). --x=vlmstep: the D-pad stepped through the link.
  Then (owner, the same day): the walls on effect 51 (room5.gd TUBE_EFFECT), chosen playing it there; the
  yellow-and-green oils of "91" come, the owner thinks, only by playing with the stick.
#### THE LONG ROOM AS A QUIET GALLERY; BETWEEN THE CONSOLES; THE STILLS (2026-12-16, owner)
- The long room ("a quiet room in a gallery ... a portrait gallery because the games' orientation"): warm white walls,
  a dark skirting, a pale floor; four lit ceiling panels and soft lamps under them (calm, even light); Deflex and
  Hover Bovver 2 in warm wooden frames on a white mount, a gallery caption beside each (Pocket PC, 2002 - the
  collection's date; the old labels said 2000), a picture light over each; a potted plant in each corner; a flat,
  backless bench of pale wood in the middle (walked round).
- BETWEEN THE CONSOLES 2000 - 2005: the Gridrunner++ room's north side (on the left coming in): five panels on the
  north wall (NUON; the Pocket PC; and the PC, 2002; Gridrunner++, 2002; what came next), each lit; a NUON DVD player
  and a Pocket PC on plinths before them. The words (room5.gd BETWEEN) come only from the collection's own notes
  (catalogue.cpp, NOTES.md); the owner's to rewrite - Llamasoft's struggles in those years aren't in our notes.
  - THE POCKET PC MODEL (2026-12-17, owner: "I've also downloaded a PocketPC model"): tomkranis's "KPK" (Sketchfab, CC
    BY 4.0; cab_models.py pocketpc) on its plinth in place of the block-out (room5.gd _pocket_pc): 84 mm wide, leaning
    back as before; its screen given Deflex's own material from the long room (its still, or live while it plays).
  - THE HOLODECK HAD TAKEN THIS ROOM'S EAST HALF (found 2026-12-17 looking at the Pocket PC): room8.gd _in_holo
    reached HOLO_REACH + 5 m each way across (35 m: x > 69.5, the Pocket PC's plinth at 70), so there the museum
    counted one in the holodeck (its lights and screens). Now HOLO_REACH / 2 + 5 (its floor's reach and a margin).
- THE STILLS ("a screenshot while they're not live"): Deflex, Hover Bovver 2 and Gridrunner++ save a still from
  their own picture the first time they run (SHOT_AFTER 900 pictures in, past their title screens) to
  Museum\shots\<id>.png (the player's own game; never in git), and show it whenever they aren't live - before the
  visitor comes, and till the first live picture after waking.
- THE TALL DOORWAY (owner: "a tall doorway that frames the screen"): the way into the Gridrunner++ room is tall and
  narrow (room5.gd grid_door(): ~1.5 x 3.5 m), sized so that from the long room's middle, standing, the portrait
  screen's sides and top meet its frame (its foot can't: a doorway starts at the floor). The wall is the Gridrunner++
  room's dark on its side, with a facing of the gallery's white on the long room's (and the T3K room's wall too).
- The long room 4.5 m high (was 4): the frames' clearance even above and below (0.55 m).

## 9. THE VOID: THE LANDING, THE CATWALKS, NEON (room6.gd, void_set.gd, neon_cloud.gd)

### Now
- NEON THROUGH OTHER PARTS' WALLS, FIXED (2026-12-22, owner: "through the walls of the VLM2 room ... and in the
  Goatup drum"): the half-size sheet lies over the whole picture and only the void's own things have black shapes, so
  it is used only while the camera draws the void's layer and nothing else (neon_half.gd IN THE VOID ALONE). From the
  tunnel's end and in the drum Neon is in the visitor's own picture again, hidden by depth. Tests: --x=warp13,neonhalf
  (the tunnel, both ways), --x=warp17,neondrum (in the drum, Neon held on).
- NEON AT HALF RESOLUTION (2026-12-22, owner: the PC at 4K, High, under 120; not walked by the owner yet, not
  committed): Neon's see-through sheets were 4.7 of the catwalk's 6.5 ms. Now a second camera draws them at half the
  size and one sheet lays them over the picture before its glow and tone curve (neon_half.gd, .gdshader). What stands
  before Neon is drawn in that view as black copies (1316; made once as the museum starts, each a child of its thing);
  Neon and the copies are on render layers over the twentieth: no other camera sees them, so a portal out here shows
  no Neon. GPU at 4K, the worst view, all views: the catwalk 7.0 -> 3.5 ms, the living room 7.2 -> 3.7 (its MSAA 2x
  0.24 of it: the shapes' edges were stepped against a beam). The same held moment both ways: no light lost, the
  difference about that of two shots alike. --x=neonfull: as before; --x=warp15,voidlook6,neonhalf: that test.
- WHAT EACH THING COSTS: --x=nointro,novsync,win3840x2160,aside,perfaudit_15_16 (perf_audit.gd: its head says how).
- THE VOID, BIGGER AND STRANGER (2026-12-19; owner: "expand everything conceptually and literally - make it bigger,
  more impressive ... more strange and immersive"). Built, seen in scripted pictures only; not walked, not heard.
  - THE MEASURES: the landing 14 m square (room5.ISLAND; was 8), the catwalk south 22 m (14), the living room's floor
    7.6 x 10.6 m (5 x 9), the bridge east to the Tower 38 m (10: "longer to load GU in when we approach on its
    bridge" - at 4.5 m/s about 8 s on it, was 2), catwalks 2 m wide. Neon stands before and behind (VOID_TURNS [PI]: two; all
    round, tried 2026-12-19 for the bridge east, was "too expensive" - owner, the second time: leave it at two)
    and 30 m off. Where one may walk: --x=zonemap (checked: one piece, no overlap).
  - THE CATWALKS ARE DARK GLASS (2026-12-19, owner, of the Tower's floor with the game's stars in it: "give the
    catwalks in the void the same transparent and reflective qualities to make it more consistent between the
    linked areas"; pictures only): void_glass.gdshader on both decks (room6.gd _catwalk) - 42% solid looking down,
    93% along it, a purple sheen at low angles; Neon and what is adrift show through (Neon's column continues in
    it like a reflection). A see-through deck takes no screen-space reflections. The landing and the living
    room's floor are as they were. ~0.9 ms GPU looking down the catwalk. --x=noglass: the plain deck.
    logs\hall2\g_sheet.jpg.
  - THE HANDHELDS' COLUMNS (room6.gd HAND_*, void_set.gd landing(); "on a table looks uninteresting ... suspended
    midair in a column of a soft, subtle coloured glow with a tasteful information panel next"): the table is gone.
    Each handheld hangs 1.36 m up in an arc across the landing, upright, leaning back, 3.2 x life, riding up and down
    and turning a little (room6.afloat: the handhelds' scripts ease to it); a 16 m column of soft light
    (void_column.gdshader: green the Pocket PC, ice blue the iPad, amber the Vita), a ring in the deck, motes rising,
    a line let into the deck from the door to each. Taken, its column burns low. Beside each a panel of dark glass
    (void_set.gd _panel: Inter, drawn once into a picture): what the device was, its games and their years (the
    words from catalogue.cpp / BETWEEN - to be the owner's). The "Between the consoles" boards are panels of the same
    kind along the north edge, the NUON player by them.
  - THE LIVING ROOM IS TURNED 8 degrees (ROOM_YAW): built square under room_node, turned about where the catwalk
    arrives; room_world / room_local between its places and the museum's (the walk, the seat, the played views and
    Neon's pivot all go through them). Section 10 has what is in it.
  - BEYOND (void_set.gd beyond(), WHAT IS ADRIFT OUT THERE; owner 2026-12-19: the street lamps, phone box, bed ...
    were "a little generic. How about we make them sprites and 3d models from all the games? ... if a user doesn't
    have all the games then they'll not be shown any elements from those games"; then, of one for every game: "far
    too many icons in the void, let's reduce this by around 80% and spread them out more"): 14 (ADRIFT) of the
    games the visitor has, by lot (others each visit; tests the same), each placed furthest from those before it,
    at most one Tempest web. Each is made from art/panels/icons/<tile>.png - a small sprite (up to 64 pixels) built as a model, a block per
    pixel, tumbling; a larger picture a two-faced card, turning; the five Tempests add a web in lines. Which games:
    llamasoft.exe --list-tiles (0.3 s at the museum's start; a tile whose status is not ready is left out; no
    launcher found: all shown). Placed at random (seed 1982) clear of the walks and the Tower, larger further off.
    Here: 14 of 71, 0 left out; --x=fewgames: 48 left out. GPU ~free. Pictures: q3_sheet.jpg.
  - COST at 1080p: the scenery is ~free on the GPU (Neon is the cost, as before: the room's view 9.6 ms before and
    after); the landing 3.8 ms, the catwalk 5.7, the bridge 3.3 - 3.9 (two Neons). CPU 0.7 -> 1.4 ms
    in the room (draw calls). The props: tools/museum/get_models.py (Poly Haven); the prints:
    tools/museum/void_art.py -> Museum\art\void (every title made up).
  - Tests: --x=warp15,voidlookN (0 the landing, 1 - 3 the columns, 4 the boards, 5 the catwalk, 6 - 9 the room,
    10 - 12 the bridge); ppclook / ipadup / vitalook (each picked up from its column: passes); warp20,sofa;
    warp16,neonplay1; voidwalk (zone 7 all the way to the Tower's door); nofar, fewgames, noclutter, nowall, nohum.
    Pictures: logs\hall2\ny_sheet.jpg, nz_sheet.jpg, nx_sheetB.jpg; q1_sheet.jpg (what is adrift).
  - Open: the Vita's glass takes a glare in
    the hands; Goat Up's load on the longer bridge not timed (--x=goat,goatwalk).
- REBUILT 2026-12-18 as the first of the back half's two sections (2002 - 2014). Islands in the black, Neon all
  round, railed catwalks between: THE LANDING at the tunnel's mouth (the handhelds' table straight ahead - section
  14 - the "Between the consoles" boards and the NUON player along its north edge: both gone, the player on 2026-12-23), a 14 m catwalk south to THE
  LIVING ROOM (section 10), a 7 m catwalk east from it to THE FAR SHORE (section 11).
- WHAT IS DRAWN: east of the tunnel's door the visitor's camera draws render layer 11 alone; everything of rooms
  6 / 7 / 8 (but the holodeck) is on VIS = layers 10 | 11. A LIGHT HAS LAYERS TOO: one not on layer 11 does not
  exist for that camera (found 2026-12-18: the whole landing was unlit) - _on_layers / _set_layers put them there.
  The way back is a portal in the tunnel's door, drawn only within BACK_NEAR 14 m (else the tunnel's glow colour:
  portal.gdshader `live` / `rest`).
- THE CHEAP VOID (owner: "we need to ensure we can run our handhelds in this environment"): a handheld in the hands
  out here - Neon ticked 1 frame in 4, 3 of its frames drawn, none behind; Space Giraffe held; room7's wall film
  paused. NOT MEASURED YET (frame rate with each handheld's game on).
- Neon's own controls on X, TxK's TAM as the void's music: as before.
- Tests: --x=warp14 (the landing), warp15 (the catwalk), voidwalk (the whole walk to the shore), neonpad, neonfront,
  nomusic, noneon. Seen 2026-12-18 in pictures: the landing, the table, the boards.
- 2026-12-18, the owner's first walk: the far shore's hall is gone ("the walls look incongruous") - the catwalk east
  from the living room (SHORE_GAP 10 m) ends at the Tower's door; Revolution is on the living room's TV (section 10).

### History (the entries as they were written, in the old file's order; #### = the section they came from)
#### Now, as it stood before the back half was rebuilt (2026-12-18)
- A 30 m railed catwalk over a black void from the Gridrunner++ room's south door to Space Giraffe's: only the catwalk,
  its doors (portals: the rooms seen only through them) and Neon are drawn there. NEON (neon.exe --neon_cloud,
  neon_cloud.gd): before and behind (VOID_TURNS), purple, throbbing; X gives the pad to Neon's own controls (L3 back).
  TxK's TAM.ogg with a little reverb (which track is the menu theme: the owner's ear).
- Tests: --x=warp15, neonpad, neonfront, backstage, nomusic. Open: Neon's layer sheets show as squares.

- SPIKE 3 (2026-12-16; draws, rough, the owner to walk it; not committed): NEON AS A CLOUD. `neon_cloud.bat` = a stand
  (src/museum/neon_stand.tscn / .gd: the keys in its head and on the screen); the room's part is
  src/museum/neon_cloud.gd + .gdshader (a node: feed it the exhibit's states).
  NEON HAS THE LINK NOW: neon.exe --exhibit=PORT (src/lightsynth/neon/src/neon_native.cpp: exhibit::Link, THE MUSEUM
  marks; CMakeLists: src/exhibit.cpp + ws2_32) - its flat picture, the museum's pad. BUILD: Neon's own
  (src\lightsynth\neon\out\build\trimmed, target neon_lite), the exe copied by hand to build\lightsynth\neon\
  neon.exe this time; package_portable.ps1 does it properly (not run).
  HOW: neon.exe --neon_cloud (src/neon_cloud.h / .cpp) sends each frame's DRAW LIST with the picture: every draw
  nd3d recorded except the whole-screen quads, its vertices put before Neon's eye from the draw's own matrix (view
  space; a layer's flat things are 500 units away), texture coordinates, colours, the textures Neon uploaded (by
  id), and for each vertex what its layer's own feedback quad does a frame (how much stays = the quad's alpha, how
  much it grows = its texture matrix). The museum makes a mesh a frame (the bytes go straight into Godot's arrays -
  no loop in the script), draws it as light (added), Neon's eye 9 m in front of the node (0.018 m a unit), and
  KEEPS THE LAST FRAMES IN THE FEEDBACK'S PLACE: an old frame is dimmer (stays ^ age) and nearer / further
  (grows ^ age) - trails with depth where Neon smears flat.
  WHAT NEON DRAWS (all 100 presets, --neon_cloud_log, 2 s each): 2,000 to 85,000 vertices a frame (median 42,000);
  every preset has draws through a camera of its own (14 have nothing else); 82% of the geometry draws are pixel
  shader 0 (colour x the texture's green: sprites and strips), then 4, 5, 1; 264 layers carry a feedback of their
  own (keeping 0-98% a frame, median 57%; growing x0.66 to x2), two presets have none. Cameras differ a lot (preset
  0: one of 65 degrees, one of ~150): in their own true shape the wide ones wrap round the visitor (G squashes all
  into the plain camera, as they lie over each other in Neon's picture).
  ROUGH / NOT DONE: (1) PIXEL SHADERS: two kinds only (shader 0; all others = texture x alpha) - the 25 others'
  displacing and blending is not done, nor the hue cycling (constants c3 / c4). (2) SURFACES TEXTURED WITH NEON'S OWN
  LAYERS (big sheets carrying a layer's picture - preset 38 is mostly these) get Neon's flat picture as a stand-in,
  at 0.15 strength (O / P): wrong picture, and they wall the place in. Right would be the layers themselves over
  the link (7 x 512 x 512 a frame), or leaving them out. (3) POINTS AND LINES arrive already widened to quads by
  Neon's GX layer (flat cards in the layer's plane, not facing the visitor) - PLAN's "take them before that" not
  done. (4) LAYERS WITH NO FEEDBACK OF THEIR OWN take the frame's longest. (5) A white arch of something right at
  Neon's eye in preset 0 (seen from behind) - not looked into. (6) No check from Neon's eye against the flat
  picture as the VLM had: the layers' mixing (shaders 6, 23, 26 ...) is not reproduced, so it would not match.
  MEASURED (4K, RTX 5070 Ti): the link and the meshes are cheap (120 fps with 1 or 8 frames drawn); the cost is
  covering the view again and again - 12 frames 120 fps at Neon's eye in preset 0, 16 = 87, 24 = under 45; preset
  38 from the side 64-93 with 12. Default 12 drawn (Z / X), 24 kept. ~2 MB a frame over the link.
  OWNER 2026-12-16, after walking it: "very interesting and evocative of the original", but "on a box which feels
  wrong ... a sphere or oval", and "automate the effects ... have them push and pulse". DONE, not walked yet:
  THE DOME (neon_cloud.gdshader): each camera's picture bent round Neon's eye (a point's place in its picture
  becomes an angle from straight ahead, 77 degrees at the edge: K / L; its distance stays), flattened to an oval
  (x0.72 up and down: , / .), the picture's rim faded so no square edge is left; F = back to the box.
  PUSH: old frames drift outward 3% a frame of age ([ / ]). PULSE: from Neon's flat picture (its brightness against
  its own slow mean: no new link data) the cloud swells 12% (- / =) and brightens. THE AUTOPILOT (neon_stand.gd,
  U): nobody at the pad, the stand plays Neon - a preset every 18 s (d-pad right, one in five a bank down), the
  sticks on slow loops that widen with the pulse, a ramp (A / B) on a strong pulse; LT held = the visitor's.
  Checked: a 100 s run to the test beat went through presets 0, 1, 9, 16, 24, 31, the pulse over half 67 times.
  SEEN: preset 0 from far behind is a clean curved fan; preset 24 from Neon's eye WASHES OUT near white (many
  bright layers added: brightness wants to follow the preset, or a tone curve) and ran at 29-44 fps with 12 frames
  drawn - the default is 8 now, not re-measured. The white ring at Neon's eye is still there (now a small oval).
  THE WASH-OUT AND THE WHITE RING (owner 2026-12-16: "fix" both; done, not walked; not committed):
  WASH-OUT: Neon adds light on 8-bit layers that stop at white; the cloud added without end. Now (a) EXPOSURE:
  neon_cloud.cpp measures each frame's light (screens covered x brightness, in the record's header), the cloud's
  strength follows it (target 0.06; down fast, up slowly; B / N multiplies it); (b) EVEN TRAILS: a long trail's
  light is shared out among its frames (0.7 of the way; J); (c) the stand's tone curve rolls off later (white 4),
  less glow. Presets 0, 24, 38 keep their colours from Neon's eye. (d) Neon's NEAR / FAR CLIP is done to the
  geometry (as nrender's depth clip: triangles cut at the camera's near plane) - a third of preset 0's vertices
  were things Neon never draws.
  WHITE RING: not brightness. Along the cut edge of Neon's tunnels (pixel shader 5, round the line of sight) the
  colour between a triangle's corners came out a hair under 0, pow() of that is no number, and the glow spread it
  into a white ring (from behind: arches). Cure: the colour clamped to 0..1 before the power (neon_cloud.gdshader).
  Found by leaving draws out (NEON_CLOUD_SKIP=<pixel shader>, a test switch in neon_cloud.cpp) and colouring bad
  numbers. An edge-on fade tried on the way stays as a knob, off (Y).
  STILL: the layer sheets' square outlines show in the middle (item 2 above); 34-100 fps at 4K from Neon's eye.
  THE OWNER'S CALLS, after walking it: is this the thing (or the fallback: the flat picture inside a dome)?; true
  camera shapes or squashed; the trails' length and strength; what to do with the layer sheets.
#### THE CATWALK AND SPACE GIRAFFE (room6.gd; 2026-12-16, a block-out: the owner to walk it)
- THE WAY: the Gridrunner++ room's south door (room5.gd CATWALK_DOOR) -> a 30 m catwalk, 1.6 m wide, railed (allowed():
  no falling), over a black void -> a small, spare room (5 x 3 x 9 m): an Xbox 360 under a 16:9 TV (~45"), an
  armchair and a cushion nearer the screen. Part NEON (main.gd Zone 7; its lights shown from Gridrunner++'s too).
  Warps: "The catwalk", "Space Giraffe".
- NEON: one neon.exe --neon_cloud (port SCREEN_PORT + 60), on from the Gridrunner++ room. THE VOID'S: its eye the
  catwalk's middle, 22 m out, depth-tested (the walls hide it), purple, greyed, a slow throb (brightness 0.55 x a
  0.6 Hz swell); hidden in the room. A preset came down as a beam onto the room at the end (owner: "aliens beaming
  down right where we're going") - kept; the room's box is cut out of the void's Neon (neon_cloud.gdshader cut /
  cut_min / cut_max) so it lands on the roof, not inside. PLAYED: its eye the visitor's, 14 m out, drawn over the
  walls (neon_cloud.gd set_over_walls: the same shader, depth test off), grown out of the TV over 2.5 s (a pivot at
  the TV scaled 0 -> 1) and sucked back in on L3; tinted toward Space Giraffe's picture of the moment (its average,
  5 a second); the TV's glass drawn after it (see-through pass, priority 10, no depth test). Brightness 0.3 (1.0
  blew out: over the walls every layer adds). Neon listens to the PC: played, it hears Space Giraffe.
- NEON'S BUILD: every build copies src\lightsynth\neon\dist\Neon\ to build\ (cmake/lightsynth.cmake); dist\ held the
  12-14 Neon, without the museum link - it overwrote the hand-copied one (neon.exe "unknown option --exhibit"). Now
  dist\Neon\neon.exe = out\build\trimmed\neon_lite.exe (12-16, with the link), as package_portable.ps1 would put it.
#### THE DOOR IN THE VOID (2026-12-16, owner: "can we not render the outside of the room, so we only see the door in, floating in space at the end of this catwalk?")
- The Space Giraffe room's own things (walls, floor, ceiling, furniture, TV; room6.gd ROOM_LAYER, render layer 10)
  are left out of the visitor's camera while the eye is on the catwalk's side of the doorway. A second camera (a
  SubViewport, the same view, only that layer; its ambient light kept the museum's, tone-mapped once) draws the room,
  and a quad filling the doorway shows its picture at the same place on the screen (portal.gdshader, SCREEN_UV) - so
  the room is seen only through its door. The door's frame glows like the catwalk's edges; the beam lands on it.
- Past the doorway's face (the eye within 6 cm) the room is drawn as ever and the second camera stops.
- The void Neon's cut box (the room's) stays: Neon is never inside the room, unseen or not.
#### THE CATWALK ALONE, NEON ALL ROUND, NEON'S OWN CONTROLS (2026-12-17, owner: "behind us is exposed backstage elements ... a pure black environment apart from Neon ... can this be 360? ... with X ... Neon's own controls, returning to our pad with L3"; then: "you can still see through the doors at either end")
- THE CATWALK ALONE: its deck, rails, edges, both door frames, both portals and Neon carry render layer 11
  (room6.gd CAT_LAYER). Out on the catwalk itself (past the Gridrunner++ room's door, over the deck) the visitor's
  camera draws that layer only: black all round but the catwalk, Neon and the two doors. Before: looking back showed
  the VLM-2 tunnel's walls and the other rooms' backs (--x=backstage = as it was).
- THE WAY BACK: the Gridrunner++ room's door is a portal too, as the Space Giraffe room's is - its own camera
  (room5.gd's LAYER + layer 1, the rooms' lamps; the walls hide the rest), its frame glowing like the other's. Neon has
  its own layer 12 (CLOUD_LAYER) so that camera doesn't draw it a second time. Space Giraffe still loads as it did.
- ALL ROUND: Neon draws what is before its eye; neon_cloud.gd set_turns draws the same frames again turned about the
  eye (90, 180, 270 degrees; VOID_TURNS), sharing the meshes. The copies draw only the newest 3 frames (turns_shown;
  the front keeps its 8) and their bounds sit before the eye, so a copy behind the visitor is culled. Not while Space
  Giraffe is played (Neon grows out of the TV: before the visitor only). --x=neonfront = the front only.
  First try, all 8 frames in every copy: 66 fps. Now (60 s capped runs, mid-catwalk): forward 120 fps (GPU 5.5 ms;
  4.4 without the copies), back 120 (3.5 ms).
- NEON'S OWN CONTROLS: X (F) on the catwalk, Neon running: the whole pad is Neon's (its buttons, both sticks, R3,
  Back) - the view held where it was, and the void's dark purple wash fades to Neon's own colours (own_k, 1 s). L3 (E)
  gives the pad back; so does leaving the zone. Tested (--x=neonpad: X at frame 400, A / d-pad right sent, L3 at 1500):
  Neon's preset went 0 -> 8 -> 15 -> 23 -> 30 -> 37 -> 43, the prompt and busy() followed, walking came back.
#### THE VOID, FRONT AND BACK, AND ITS MUSIC (2026-12-17)
- Four Neons round the catwalk were overkill (owner): room6.gd VOID_TURNS = [PI] - the one before its eye and one
  turned to behind; the sides gone. Seen: the catwalk looks as before ahead.
- MUSIC (owner: "the TxK menu theme with a tiny bit of reverb"): Tempest\TxK VR Demo\Assets\sounds\tracks\cleaned\
  TAM.ogg (Jamie Hamshere - Junosix - by its tags), looped, -10 dB, on its own bus "Void" with an AudioEffectReverb
  (room 0.6, damping 0.5, wet 0.12, dry 1). On the catwalk and in Space Giraffe's room (the part's fade); quiet while
  Space Giraffe is played or a handheld is held there (their own sound). Neon hears the PC, so the void moves to it.
  WHICH TRACK IS THE MENU THEME is a guess: the beta's executable names no track for its menu; its credits roll lists
  the level tunes, and of the four tracks it leaves out (TAM, Flossie's Frolic, the two T2K bonus remixes) TAM
  ("Tempest Attract Music"?) is the likeliest - the owner to confirm by ear (room6.gd MUSIC). --x=nomusic: off.
- Owed in res/credits.txt when the museum ships: the tune's composer.

## 10. SPACE GIRAFFE'S LIVING ROOM (room6.gd, void_set.gd)

- A FLAT OF 2008, TORN OUT (2026-12-19; owner: "a fragment of a reality floating here in the void ... a scattering of
  Xbox360 games around on the floor and other items you might find in a 25 year old's apartment. Messy but not
  dirty", "rotate the elements slightly"; void_set.gd living()): the whole room turned 8 degrees (section 9), the
  armchair, rug and cushion each a little off again. A laminate floor ragged at its ends, boards adrift off it, the
  screed, slab and torn steel under it. A corner of wall (west side and behind the TV's left: --x=nowall leaves it
  out - the far shore's walls were "incongruous" once, so the owner's call) with a window on the void, a blind, a
  radiator, skirting, posters, a calendar at June 2008, fairy lights. About: game cases before the TV and stacked on
  its stand (green cases, made-up covers), films, a coffee table with a laptop, a pad, cans and a mug, a pizza box,
  magazines, bottles stood in a row, a bean bag, a plant, boxes never unpacked, a bookcase of films and games with a
  router on top, a plastic guitar, the leads to a socket. At the east edge things have begun to lift off (cases, a
  can, a magazine, adrift). A low fan noise by the console (--x=nohum; not heard by anyone). The stand's caption is
  a small plate now. New things not walked through: room6.room_solid.

### Now
- REBUILT 2026-12-18: the room without its walls - an island in the void: the TV and the 360 at its south end, the
  armchair, the cushion, a rug, a standard lamp (the only warm light out here), Neon its wallpaper. The iPad's
  side table is gone (the iPad is on the handhelds' table).
- SPACE GIRAFFE STARTS ONLY WHEN PLAYED (as the Tempest Zone's games): its film on the TV until A (Steam: a few
  seconds), played once its pictures come, off when the island is left. Scripted runs: only with --x=sg.
- Tests: --x=warp16, warp20 (the armchair), sofa, sg, sgplay, neonplay, allard. Seen 2026-12-18: the room, the film.
  NOT TRIED since the rebuild: Space Giraffe itself (Steam), the spill of Neon out of the screen.
- THE TWO GAMES ON THE ONE SCREEN (owner 2026-12-18): Revolution joins Space Giraffe on the TV. Idle, the TV shows
  both games' Windows icons (art/panels/icons sg.png, grrev.png) over Space Giraffe's film, dimmed. A in the room
  takes the screen (the view from the nearest spot): left / right (d-pad or stick) picks - an orange ring - A starts
  it (Steam; "starting (Steam)..." under its icon), played once its pictures come; B or L3 gives the screen back.
  Played, L3 steps back and LEAVES IT RUNNING for LEAVE_KEEP 10 s (A in the room: straight back in), then it is
  closed and the icons come back; L3 twice within 0.5 s closes it at once. Leaving the room closes it. Only the game
  on the screen runs. Revolution's exhibit is room6.gd's now (port SCREEN_PORT + 62; Goat Up keeps + 63).
- THE SCREEN OVER NEON (owner: "when playing Space Giraffe and changing camera angles, Neon can display over the
  screen"): the TV is a shader of its own (TV_SHADER); played, its copy with no depth test, blend_mix, ALPHA 1 and
  render_priority 127 - drawn last, never see-through (the game's picture's alpha was being used before). NOT SEEN
  with the game played (Steam: the owner's to try).
- Tests: --x=warp16,tvmenu (the screen taken at 300, Revolution picked at 420; with grr: started at 540), sg /
  grr (started by themselves in the room), sgplay / grrplay, grrgo, grrlevelN, grrpics. Seen: the icons, the ring
  on Revolution.
- THE KEYBOARD STAYS IN THE MUSEUM (2026-12-18, owner: "When testing SG and GRR, and coming in and out of the Goatup
  area, we get focus loss in the museum ... it was pressing buttons on this terminal window"). Why: the game's own
  window took the front as it opened (the museum had started it, or Steam had, so Windows let it); hidden or closed
  while it had it, Windows gave the front to the next window in line - the terminal, Explorer. Godot's "to the
  front" is a plain SetForegroundWindow, refused from behind, so the museum could not take it back; Steam Input's
  desktop layout then drove that window with the pad. Each helper had its own partial answer (Goat Up's: 50 ms
  later, only while ours had it; Revolution's: only at its exit; Space Giraffe's: none).
  Now ONE answer in every helper that shows another program's game (Space Giraffe, Revolution, Tempest 4000, the
  VR copies through src/vrexhibit - Goat Up, Gridrunner 2018, Moose Life, Polybius, the arcade - TxK's, Minotaur
  Rescue VR's): src/exhibit_front.h, header-only. In the game's process: its windows never take the front (the exe's
  own CreateWindowEx / ShowWindow / SetWindowPos / SetForegroundWindow / BringWindowToTop replaced: WS_EX_NOACTIVATE,
  shown without activating, never minimised; GetActiveWindow / GetForegroundWindow answer with its own window, so a
  game that pauses without the focus doesn't); a watch thread (Windows' foreground events + a look every 100 ms)
  gives the front straight back when one of ours has it anyway (a dialog Windows makes), and while the game starts
  (until 3 s after its first picture, 30 s at most) takes it back from Steam's windows too (its launch note: joined
  to the front window's input, allowed from behind); anything else is the visitor's doing - left alone, logged. As
  the game ends: the front, if ours or nobody's, to the museum first (GiveBack). The museum's window: the Steam
  games' port file has "front = <handle>" now; the rest get BLC_MUSEUM_FRONT in the environment (exhibit.gd _init);
  failing both, Godot's class "Engine" + the title. vrexhibit's own GetActiveWindow / ShowWindow hooks (flat mode)
  and every helper's old focus thread are gone into it. exhibit.gd: the short "kept in front after" (STEAM_GONE) now
  for the VR copies too; front_step prints each loss / return of the keyboard with the other programs' games awake.
  Logs: each helper's own (sg_helper.log, grrev_helper.log, t4k_autostart.log, vrexhibit.log, txkpc_helper.log,
  mrvr_helper.log): "the front: <exe> '<title>' (<class>) took it - to the museum: given back". Built, the VR copies
  refreshed (prepare.py), the museum runs; NOT TRIED with the games (Steam: the owner's).
- SMALL EDITS (owner 2026-12-19; pictures only): the plastic guitar's face to the room (it faced the wall). Walked
  through now: the bean bag, the armchair's side table, the standard lamp ("so we don't get stuck on geometry
  needlessly") - the armchair, coffee table, bookcase, plant and boxes still stop the visitor. Test: voidlook13.

### History (the entries as they were written, in the old file's order; #### = the section they came from)
#### Now, as it stood before the back half was rebuilt (2026-12-18)
- A small dark room: Space Giraffe (Steam 27800, our helper) on a 71" TV, the Xbox 360 model lying on its stand; the
  owner's armchair model (1.2 m) to sit in (A beside it; L3 up), the side table at its right arm with the iPad
  (lit, until taken), the 360 pad on the cushion before it. Played from where one stands (R3: five views), Neon grows
  out of the TV over the walls. The iPad or the Vita in hand here: Space Giraffe and Neon wait, the TV plays its film
  (Museum\loops\space_giraffe.ogv). Walking in flashes J Allard (from the player's own game).
- Tests: --x=warp16, warp20, sofa, sg, sgplay, neonplay, ipadup, ipaddown, allard. Open: Space Giraffe's pad (with a
  real pad plugged in), the views and the spill with the pad.

#### THE CATWALK AND SPACE GIRAFFE (room6.gd; 2026-12-16, a block-out: the owner to walk it) (part)
- SPACE GIRAFFE: the Steam game (app 27800) with our helper (src/tempest/sg/d3d9_proxy.cpp: THE MUSEUM, built with
  SG_MUSEUM + src/exhibit.cpp by tools/tempest/build_sg_helper.bat; copied beside the game when it differs).
  Started by Steam (steam://rungameid/27800: no command line reaches it), so exhibit.gd steam_app / port_file leaves
  sg_museum.txt (port, time) beside the exe; the helper reads and deletes it (over 2 minutes old: ignored), waits
  60 s for the museum at CreateDevice (none: quits), then: 1280 x 720, its window hidden and kept "active", each
  present waits for the tick (and at most 60 a second), the back buffer read back and sent before the present,
  DirectInput answered with the museum's pad as a 360 pad looks there (the game's range -1000..1000, the 20%
  deadzone; every device read in the background, shared; the mouse and keyboard still), its sound at the museum's
  volume (waveOutSetVolume). Played from the spot nearest where one stands: the back of the room (7.2 m), the
  armchair (3.6 m), the cushion (1.9 m). A scripted run (--quit-after) starts it only with --x=sg.
  TRIED (2026-12-16, the owner's go-ahead; --x=warp16,sg,sgplay): Steam started it, the port file read, connected,
  1280 x 720 at 60 a second, its title on the TV with Neon round it in its colours; it quit with the museum. Its pad
  not yet: the test ran with the pads off, so DirectInput made no joystick (the owner's walk tries it).
- THE FLASH (owner 2026-12-16): walking in through the room's door (not a warp; not again for 30 s) flashes the
  picture of J Allard that Space Giraffe flashes in its first level - 0.07 s, full height over the view. Read when
  the museum starts from the player's own game: chunk.chunk (u32 count; per file u32 name offset, data offset,
  packed size, size; names NUL-ended; data zlib) -> Media/literals/default/lit_13.jpg (512 x 512; the literals are
  the pictures the game flashes). Never saved anywhere. No game: no flash.
- Tests: --x=warp15 / warp16, neonplay (neonplay1 / neonplay2: from the armchair / the cushion), neonback, sgplay
  (with sg), allard (walked in; allardhold keeps it up 2 s).
#### GAMES OFF AS SOON AS ONE LEAVES; SPACE GIRAFFE'S VIEWS (2026-12-16, owner) (part)
- Space Giraffe starts only from the catwalk (was: from the Gridrunner++ room - Steam's "launching" note came up there).
- Its TV 25% bigger (1.25 m: ~57"); the armchair ("the sofa") 30% nearer (2.52 m), the cushion between it and the
  screen (1.3 m). Played, R3 (Tab) goes round five views: the back of the room, the sofa, the cushion, up close with a
  rim of Neon (10% of the view's width each side), the screen alone (Neon's program asleep). --x=neonplay,viewN.
  SPACE GIRAFFE AT 90 (owner 2026-12-17: "can't keep 120 at all, we're at around 90 when playing"): the cloud, not
  the game (its helper: ~60 presents a second all along, so a 60 cap changes nothing). Played from the back of the
  room 30 s (--x=warp16,sg,sgplay,fpslog,prof; it stays on its title screen - sgplay presses no A): Neon on 89-105
  fps, the museum's GPU 9.4 ms a frame, 84,000 primitives; Neon kept off (--x=noneon) a solid 120, GPU 1.8 ms. Played,
  the cloud is drawn over the walls with no depth test, so each of its 8 frames covers the view. THE CHEAPER CLOUD
  (owner's choice, over Neon off): while played, NEON_PLAY_SHOWN = 4 frames drawn (the shader shares the light out by
  `shown`: about as bright) and neon.exe ticked every other frame (60 pictures a second, told hz / 2). Measured the
  same way: 120 throughout (one dip: the test's 4K --shot being saved), GPU 5.2 ms, 41,000 primitives. Gameplay
  itself not reached by a test yet: the owner to judge it with a pad.
#### THE SOFA, THE SIDE TABLE, THE iPAD (2026-12-17; owner: "move ... the ipad from the cylinder room to the Space Giraffe room")
- THE iPAD MOVED: out of room7.gd (the drum's plinth stays, empty, its spotlights on it) into its own node,
  ipad_carry.gd (a child of main, as vita.gd is): it lies screen up on a round walnut side table at the sofa's RIGHT arm
  (-x, the right facing the TV), its top to the TV so it reads upright from the sofa. The room is dark: a small lamp
  over it (room6.gd table_glow: 0.35, 1.4 m, iOS's blue - a game on it, that game's colour) lights the table while it
  lies there. Drawn on ROOM_LAYER (from the catwalk only through the doorway), on layer 1 too once picked up.
- ONCE PICKED UP, THE VISITOR'S (owner, later that day: back on the table "is confusing"): L3 / E, Y, or B on the home
  screen put it in the pocket (the inventory); RB brings it out; never back on the table (its lamp off for good).
- THE SOFA ("a little nicer"): the armchair is a three-seater, 2.1 m, plum velvet (rim light), walnut feet, two seat
  cushions, three plump back cushions (flattened capsules leaning back), rolled arms, a mustard cushion in the left
  corner. Its eye is SPOTS[1]'s, as before (2.52 m from the glass, 1.15 high).
- SITTING: A (E) beside the sofa sits (room6.gd sit(): free look, no walking - allowed() refuses everything; main.gd
  _target_pose: room6.seat_pose). Sitting: A plays Space Giraffe from the sofa; RB (I) takes the iPad off the table
  (ipad_carry.take_from_table), LB the Vita if carried; L3 gets up, back where one stood. Standing, A looking at the
  iPad on its table (within 12 degrees, 1.9 m) picks it up.
- A HANDHELD HERE: Neon spilled out of the iPad / the Vita for an afternoon; taken out (owner: "TouchHLE, Neon and SG
  in the same space is too heavy"). Now, the iPad or the Vita in the hands in this room: Space Giraffe and Neon WAIT -
  their ticks held back; each helper blocks on its next tick (src/exhibit.cpp WaitTick: no timeout), so the programs
  cost nothing and are back at once (no Steam relaunch) - and the TV plays Museum\loops\space_giraffe.ogv, Space
  Giraffe's attract mode (room6.gd _tv_film). Until that film is made the TV keeps Space Giraffe's last picture.
  THE FILM: tools\museum\film_sg.ps1 (STARTS SPACE GIRAFFE THROUGH STEAM: ask the owner) - the museum in the room with
  --x=warp16,sg,sgfilm,nointro saves every 2nd picture from 10 s on (900: 30 s) into Museum\film\space_giraffe, then
  film.tscn --forward (new: no backwards half) writes it. Measured, the iPad held (Gridrunner): 103 fps, GPU 2.2 ms;
  Neon's pictures stop (250 at the end vs 461 with the iPad pocketed).
- THE TV 25% BIGGER again: 1.5625 x 0.879 m (~71"); its stand 1.8 m wide.
- Tests: --x=warp20 (new: before the sofa, the iPad's table on the left), sofa (sat at frame 300), ipadup (sat, the
  iPad off the table at 400; with ipadgameG, ipadviewN as before), ipaddown (L3 at 900: in the pocket, not on the
  table), ipadstow, sgfilm (with sg). Scripted shots: warp20,nointro - no --auto-play (it seats the visitor at a hall
  screen and the warp is lost: black shots).
- THE FILM MADE 2026-12-17 (owner: "yes, record the Space Giraffe film"): film_sg.ps1 - 900 frames in 209 s (Steam's
  start included), 1280 x 720, 30 s at 30 a second, 34 MB; its title screen over its Neon backgrounds, "Press A to
  start". Seen on the TV behind the iPad held in the room (a scripted run).
- Untried: the owner's pad (sit, RB, pocketing); Space Giraffe waiting and coming back live (Steam).
- THE OWNER'S MODELS (2026-12-17: "These two are for the Space Giraffe room - a comfy old chair and an xbox 360"; then
  "the new sofa model is to replace the current sofa ... I like the single seater in the room. Make it 30% bigger"):
  Sketchfab, CC BY 4.0 (res/credits.txt); their pictures shrunk by tools/museum/cab_models.py sg (13.4 -> 0.2 MB) ->
  Museum\models\sg\museum\. room6.gd:
  - THE ARMCHAIR (rorototo's "Sofa": a brown leather lounge chair) is the seat now, in the sofa's place, facing the
    TV: 1.2 m wide (a real one's 0.92, 30% bigger). SOFA_HALF / BACK / FRONT its size (sitting, the walk round it);
    the side table moved in to its right arm (TABLE_X 0.95). The block-out sofa (_build_sofa) only if the model is
    missing.
  - THE XBOX 360 (Senkinsky's): lying on the TV's stand where the white box was, its front to the room, its ring of
    light lit (the model stands it up: turned, then laid on its side; 309 mm). Its pad taken off the model (its
    meshes at -z) and put on the low cushion before the seat.
  - Seen: the chair from behind with the iPad's table at its arm; from the TV side; seated (the TV ahead, the 360 on
    its stand, the pad on the cushion).

## 11. THE FAR SHORE (GRIDRUNNER REVOLUTION) AND THE TOWER (GOAT UP VR) (room7.gd, vr_game.gd)

### Now
- THE TOWER FROM OUTSIDE IS ITS DOORWAY ALONE (2026-12-19, owner: "hide the shape from outside so it's just the
  doorway"; pictures only, not walked): the Tower and all in it are on render layer 14 (room7.gd TOWER), drawn by
  the visitor's camera only from inside (zones REV, HOLO); from the void the doorway is a portal (portal.gdshader,
  as the void's way back: a second camera with the visitor's view, the Tower's layer alone; live within 34 m, its
  night blue further off), a glowing frame round it. --x=towershape: as it was. The portal's picture is HDR
  (use_hdr_2d, its own small shader: the museum's glow and tone once, as for the room itself), and the camera
  takes the Tower's layer BY WHERE IT IS (0.3 m before the doorway's line, the portal filling the view), not by
  the zone - the zone follows 0.3 s late, and for that long nothing of the Tower was drawn: "a distinct pop as we
  load into the room" (owner).
- THE GAME'S STARS LIE IN THE TOWER'S FLOOR (2026-12-19; owner: from the bridge "the floor inside is transparent
  and we can see Goatup through the floor ... When we enter the room, the real floor pops in. Let's make it so the
  floor always keeps that semi transparent look"). What it was: the stars' shell was a whole drum, so from outside
  one looked through its near face and the stars (added, by direction) lay over the floor too; inside the shell
  they left it. Now the shell is open at both doorways and has a floor of its own just over the real one (room7.gd
  _build_goat). A first try - a polished mirror floor - was wrong ("still wrong but different") and is gone.
  Tests: --x=warp15,goat,goatwalk,goatpeek,peekxm40 / peekxm4 / peekxm2 / peekx6 / peekx40 (tenths of a metre
  before / past the doorway; m4 is the portal, m2 the room itself: the same picture) - logs\hall2\p_sheet.jpg.
- REBUILT 2026-12-18. THE FAR SHORE: Revolution's hall, its west end open to the void (the quarter-pipe video wall
  is seen from across it; the film pauses with a handheld out and in the Tower). REVOLUTION STARTS ONLY WHEN PLAYED
  (owner: "saves performance"): the screen says "A: start it" - there is no film of it (one needs a Steam run).
- THE TOWER (the second section, 2017 - now): a dark drum, 9 m radius, 16 m high, stars on its walls (its own, a
  shader, until Goat Up's are there). GOAT UP VR against the wall on a real column (ahead-left coming in; owner:
  "the back third is not filled in ... attach it to a column or wall"). REPROJECTION (vr_game.gd reproject(); owner:
  "can we really anchor it in space?"): each eye picture comes back with the head it was drawn for; it is put back
  on the game's tower (a cylinder, radius 1.45) from THAT head and seen from where the visitor is now - no swim.
  The picture is drawn 1.3 x the view's field (a turn finds picture). Its black is see-through (key 6: "just the
  game elements"); the game's stars go on a shell inside the walls by direction (not over the game's own space).
- THE RAMP (a snake since 2026-12-22, room7.gd THE RAMP; before, round the wall): its foot right of the way in, along the south wall,
  back round, over the Tower's MIDDLE - level there 1.3 m either side (the bay, 3.1 m up), 7.4 m from Goat Up's axis: the
  game's own place for its player - then round to the same landing 5 m up at the tower's left. 37.9 m (as long as the old
  one, about as steep). NO RAILS at the bay (owner 2026-12-22; OPEN_BAY 1.6 m either side), one is still kept on it.
  Its middle line is a Curve2D, everything by metres along it (_ramp_at, _by_ramp); keep_on_ramp: one slides
  along its rails. Solid under its low end, walked under where it clears 2.1 m; four posts stood round. Its rails are two
  meshes now, not a bar each. Tests: rampwalk (says BAD where a step is not allowed), rampslide (steered into the rails;
  the floor's map), --x=warp18,goat,goatbay (on the bay).
  Off the landing: the corridor (section 12). HEIGHTS: room7.floor_y / owns (main.gd asks them first), room4.up()
  excludes them (not_up) - the plain's logic took everything over 1.2 m as its own.
- Tests: --x=warp17 (the shore), warp18 (the Tower), warp21 (before Goat Up), warp25 (the ramp's top), rampwalk,
  goat, goatlook, grr... Seen 2026-12-18: the Tower, the ramp walked to 2.2 m, GOAT UP LIVE (--x=warp21,goat: 2300
  pictures; the tower on the column, the stars over the walls, no black round it).
- NOT VERIFIED: the anchoring while walking (a still picture can't show it: the owner's to judge), Goat Up from the
  ramp's heights, Revolution (Steam), the Tower's outside seen from the void. Open: the Tower is dim without the game.
- GOAT UP MEASURED (owner 2026-12-18: "the goatup pillar itself sits much further back"): --x=warp21,goat,goatprobe
  puts the game's head at six fixed places (vr_game.gd PROBES: 20 m in front / right / behind / left, at its origin,
  40 m up) and saves each picture (probe_<name>.png); from their silhouettes the game's tower stands 7.45 m in front
  of the game's own origin and is ~5.7 m across with its ledges (radius ~2.85; the column ~2.5). room7.gd now puts
  the game's origin GOAT_BACK 7.45 m out from the tower's axis, the axis GOAT_IN 1.6 m in from the Tower's wall (its
  unbuilt back inside the wall), a real column of radius 2.2, the volume a whole cylinder of radius 3.2, the
  reprojection's tower radius 2.5. Seen: the tower on its column, its ledges all round, its foot on the plinth.
- THE KEYBOARD STAYS THE MUSEUM'S (owner: a screenshot with Goat Up running caught the terminal, not the museum):
  our openvr_api.dll gave the keyboard back to whichever window was in front when the game started, and only for a
  minute. Now vr_game.gd tells it the museum's own window (BLC_VR_FRONT, its handle) and it gives it back to that one
  for the game's whole run (src/vrexhibit/openvr_api.cpp KeepFocusAway). NOT TRIED by the owner.
- The first frame's head is all noughts (no pose yet): skipped (it logged a basis-inverse error).
- THE READER (2026-12-19, later; owner, the Tower with Goat Up running: "framerates around 80-90 ... walking through
  from the corridor above into the bottom of the drum"). Not the Tower's drawing (3.4 - 3.8 ms of GPU at 4K, the walk
  down the ramp without the game: every frame 8.3 ms): the game's pictures. Each is 1920 x 1080 (8 MB), ~1.15 a
  frame, read off the link on the museum's own thread - 2.3 - 3.5 ms of every frame, and a wait of 20 - 60 ms
  whenever a header had come before its body (measured: 40 - 75% of frames over 9.5 ms, mean 10 ms). Now
  exhibit.gd read_thread (vr_game.gd turns it on for all its games): a thread reads whole pictures into an inbox;
  the museum's thread only puts one on its texture (1.0 ms). After: 0 slow frames of 1,905 down the ramp with the
  game running, a picture every frame; Gridrunner VR in the holodeck the same. (With the reader running the
  museum does not poll the link: Godot's poll reads "readable, nothing to read" as the other side's goodbye.)
  Tests: --x=warp22,corlook0,rampdown[,goat] (per 120 frames: slow frames, the exchange's time), noreader (the old way).

### History (the entries as they were written, in the old file's order; #### = the section they came from)
#### Now, as it stood before the back half was rebuilt (2026-12-18)
- Space Giraffe's side door -> Revolution's hall (a quarter-pipe video wall: Neon Rev scene 25 filmed, lamps in its
  colours) with Gridrunner Revolution live on its screen (Steam 27810, our helper: drawn at the game's size, shrunk on
  the GPU, even steps). A plays it. Leaving gives the front back (no Explorer over the museum).
- THE DRUM: white, spotlit, fogged; GOAT UP VR's tower in a half-column built into its wall (the game's space by place
  on the screen, its foot on the floor); vr_game.gd picks Goat Up (B) by itself; A plays it from 5.5 m.
- Tests: --x=warp17, warp18, warp21, grr, grrplay, grrgo, grrlevelN, goat. Open: both Steam games at once with a pad;
  the Neon Rev film's colours (filmed in silence).

#### GRIDRUNNER REVOLUTION: THE HALL AND THE DRUM (2026-12-16, owner; a block-out - room7.gd, main.gd Zone REV)
- Out of the Space Giraffe room by a side door in its east wall (left, coming in; room6.gd SIDE_DOOR, 3 m in from the
  north wall), dark at first so it isn't noticed before Space Giraffe. The way on lights (2 s) once the visitor heads
  for the sofa (within 1 m of it, or nearer the TV) or straight for the side door; dark again from the catwalk.
- The hall: 12 m across (1.5 x the long room's 8), its left (north) wall 7.5 m high, its right side a quarter-ellipse
  curving from the floor over to the left wall's top - the video wall. Its length is the curve's length x 16:9
  (15.5 m -> 27.6 m), so one 16:9 film covers it unstretched. The floor dark and shiny (the curve in it, SSR).
  Gridrunner Revolution's screen (7.2 x 4.05 m) halfway along the left wall.
- WHY A FILM FOR NEON: Neon Rev runs INSIDE the player's own Revolution (src/lightsynth/neonrev: our d3d9.dll in the
  game's folder) - one game, one process. Scene 25 can't run live on the curve while Revolution plays on the screen,
  so the curve is a film: Museum\loops\neonrev_25.ogv (the owner's copy; never shipped), filmed forwards then backwards
  in the one file so a plain loop has no seam. Godot decodes Theora on the CPU: the films play only while the way on
  is lit and in view. Until filmed: a stand-in pattern (slow purple bands) on the curve.
- THE FILM (2026-12-16, the owner's go-ahead): `tools/museum/film_neonrev.ps1 [-Scene 25] [-Frames 240] [-Step 2]
  [-EncodeOnly]`. Neon Rev's DLL has a film mode for it (src/lightsynth/neonrev d3d9_proxy.cpp film_scene / film_frames
  / film_step / film_dir - THE MUSEUM's addition, keep it through a sync): "Scene N" as the screen numbers it (index
  N - 1: the first take was the scene after 25) picked at 10 s, every 2nd frame from 16 s saved halved from 4K to
  1920 x 1080 (Neon steps once a frame, so a slow capture is still smooth: 240 frames = 8 s at its own speed). The
  tool swaps the DLL in and back (the Gridrunner helper kept), turns the BMPs into PNGs (Godot refuses top-down BMPs)
  under Museum\film\neonrev_25\, and film.tscn writes them forwards then backwards (16 s, 30 fps). Quality: a
  temporary src/museum/override.cfg for the encode - the writer at the frames' size (project.godot's .movie size is
  the hall loops' 960 x 720: the first encode was squeezed to it), video quality 1, the slowest Theora encoding, a
  keyframe a second: 6.1 MB (was 1.7).
- OPEN: the colours. Filmed in silence the iris is blue / violet with a dark red rim; the owner remembers it amber on
  teal - Neon's colour gains follow the PC's music (loopback), so a take with music playing may be the one.
- THE CURVE'S LIGHT (owner 2026-12-16: the video wall gave no light): six lamps along the hall, halfway up the
  curve and 1.6 m in from it, each the colour of its sixth of the film as it plays (eased). The colours come from
  Museum\loops\neonrev_25.light.json - tools/museum/film_light.py: each frame's average per band, in the film's
  ping-pong order, made by film_neonrev.ps1 after its encode - and the player's time picks the frame, so nothing is
  read back from the GPU. Energy 9 x the band's brightest channel; no glints of their own (specular 0: the curve
  is the light). The hall's floor is the first rooms' concrete again ("back in museum space": floor.gdshader without
  its picture, rough 0.6, as room2.gd's) - the curve's colours wash over it.
- WHO RUNS WHEN (owner 2026-12-16): Space Giraffe off once its room is left; Revolution on over the hall's threshold
  (Steam's "launching" note comes while the visitor walks the hall), off in the drum (in_drum) and back in Space
  Giraffe's room. THE IPAD: its home screen is a picture (res/minotaur/ipad_face.png) whenever no game runs; a game
  put down stays on for a minute (IPAD_KEEP), or until another game is played anywhere (Revolution here, a screen,
  a seat: _playing_elsewhere) - then the home screen again, waiting for a pick.
- REVOLUTION LIVE (2026-12-16): the Steam game (27810) through the Gridrunner Collection's helper built with
  GRREV_MUSEUM (src/gridrunner/grrev/d3d9_proxy.cpp - THE MUSEUM's addition, keep it through a sync, as SG_MUSEUM;
  tools/gridrunner/build_grrev_helper.bat builds it in, with src/exhibit.cpp). The museum leaves grrev_museum.txt
  (port, time) beside GridRunnerRev_PC.exe and asks Steam; the helper: no window shown, 1280 x 720, paced by the
  museum's tick, the picture sent before each present; the first pad the museum's (the game's Xbox profile,
  -1000..1000; the PlayStation rearranging skipped), B also Esc through the keyboard's state (the game is never in
  front, so the launcher's SendInput Esc can't be used), mouse / keyboard otherwise silent; its sound at the museum's
  volume. Without the museum's file the helper is as before (the launcher's runs).
  In room7.gd: started once the visitor is in this part (main.gd REV - Space Giraffe stops on leaving its room: one
  Steam game at a time), off at once when the part is left; our newest helper copied beside the game when it
  differs (as room6.gd does Space Giraffe's). A facing the screen within 3 m of its ends: played, the view before it
  (92% of the view); L3 / E back where one stood. Silent unless played (as Space Giraffe). --x=grr starts it in a
  scripted run, grrplay plays it once its pictures come.
  KNOWN: with no pad plugged in the game makes no joystick - the museum's pad then reaches nothing (the same holds
  for Space Giraffe). Steam must be running.
  TRIED LIVE (2026-12-16, scripted, real pads off): the port read, connected 0.5 s after start, 1280 x 720 pictures;
  the intro, then the title at a steady 60 presents/s (frame work 0.2 ms); no window seen; the game closed itself
  when the museum quit; the port file gone. Not tried: the pad (needs a real pad plugged in), B as Esc, the volume.
  THE LEVEL LEFT AT 0 (owner 2026-12-17: Revolution from the Gridrunner Collection's launcher "had no sound"): the
  helper sets the museum's level with waveOutSetVolume - the game's session volume, which Windows keeps per program
  between runs (HKCU\Software\Microsoft\Internet Explorer\LowRegistry\Audio\PolicyConfig\PropertyStore: its entry
  for GridRunnerRev_PC.exe on the HDMI output read 0.0, not muted). The museum holds it at 0 unless played, so it
  was 0 when the game closed, and the next start of the game anywhere was silent. Now the helper keeps the level it
  found in grrev_volume.txt beside the game (a 0 found: an older helper's leftover, full) and puts it back when the
  museum lets the game go - or the next run of our helper that finds the file. (The Gridrunner Collection's own
  helper doesn't know the file: one walk through the hall with ours puts the level back.)
- REVOLUTION'S GLOWING GAMEPLAY (2026-12-17, owner: in play "your ship, powerup sheep, shots and enemies are
  overbright"; menus, Neon scenes, words and score popups normal): the helper gave the game a 1280 x 720 picture in
  museum mode, but the game had asked for the desktop's size (3840 x 2160) and draws its moving things as point
  sprites sized in pixels for it - 3x too big for a 720p picture, overlapping into glow. Now the game draws at the
  size it asked for (as from the launcher), and MuseumSend shrinks each frame on the GPU (StretchRect: halved while
  over twice 1280 x 720 - a 2 x 2 average each - then one smooth step), reading back only 1280 x 720; the chain is let
  go before each Reset (D3D9 refuses a Reset while our render targets live; the game resets ~10 s in). Tried live:
  "draws 3840x2160, pictures 1280x720 (2 steps)", the Reset fine; level 1 (owner: "that looked normal this time")
  and level 5, Arc Break (the owner's test level), played on the screen.
  Tests: grrgo (room7.gd) - A eight times, 2 s apart, from 600 frames after it is played: past the long load and the
  menus into level 1; grrlevelN - A five times to the level select, right N - 1 along the sheep, A (grrlevel5: the
  last green sheep); grrpics - the game's own pictures every 300 frames. A run to level 5: --x=warp17,grr,grrplay,
  grrlevel5,grrpics --quit-after=6000 (~50 s; Steam running).
- REVOLUTION'S STEPS, EVEN (owner 2026-12-17: at the museum's 120 fps, gameplay "didn't appear smooth ... below 60
  even, quite noticably framey"): measured with --x=grrcadence (how many museum frames each of its pictures was on
  screen; smooth at 120 Hz: all 2s), in play: about one in ten held 1 or 3, always in pairs - 3 to 5 stutters a
  second. Two causes. The helper's own 60 Hz timer (Cap) after each tick - two clocks beating: now the museum's ticks
  alone pace it in the museum (a frame every hz / max_fps ticks, a late one slips a tick; Cap as before outside the
  museum). That alone changed nothing measured: each picture's copy back from the GPU (after drawing at 4K) takes a
  varying time, and the museum showed a picture when it came - a little late, it missed its frame. Now exhibit.gd
  STEADY: steady_ticks = 2 for Revolution - each picture shown 2 ticks after the tick it answers (its fseq), whenever
  it came (one frame later on average, ~8 ms). Measured after: 2x300 in every 5 s of play (one 3: the test's 4K shot
  being saved). Only Revolution has it so far; other screens could, if they stutter the same way.
- The drum: radius 6.5 m, 11 m high, white; the way in (2.6 x 3.6 m) on the doors' line, so door, hall, way in and
  plinth line up. Eight spotlights high round its sides (none over the way in), narrow (5 degrees), on the plinth's
  top; the volumetric fog comes up as one walks in (main.gd _fog: white, not the Tempest Zone's purple); a soft fill
  for the walls. The plinth: a white cylinder, 1 m.
- Tests: --x=warp17 (the hall), warp18 (the drum), revwalk (the Space Giraffe room to the plinth, logged), ipadup,
  ipadstow (up at 400, Y at 520, walked up the hall, Y at 760 - logged), ipadviewN (R3 N times at 500), ipadgameG
  (game G started at 450; 0 = Minotaur Rescue, landscape).
  NOT --auto-play: with it every shot from the way down on (warp11 ..) came out black (seen at HEAD too, 2026-12-16).
#### WHAT LIES UNDER THE TEMPEST ZONE (2026-12-17; owner: "are there any other areas affected by height aware issues?") (part)
- REVOLUTION'S BLACKOUT (owner: "walking to the wall will cause a blackout there, and in the cylinder next door"):
  room 7 is drawn on room 6's ROOM_LAYER (seen from the catwalk only through Space Giraffe's door), and room 6's
  portal took the visitor's eye for the catwalk's side by z alone (z < c1). The hall and the drum reach ~1 m north of
  that line: there the camera left ROOM_LAYER out - room 7 not drawn round the visitor. Now the catwalk's side is the
  Gridrunner++ room (z < c0) or the strip west of the hall (x < room7.hx0). Checked with --x=view_80_0_-13.6_180_0
  (the hall's north wall) and view_106_0_-14.5_180_0 (the drum's north half): black before, the rooms after; the
  catwalk's view of the door as it was.
#### REVOLUTION LEFT: EXPLORER OVER THE MUSEUM (2026-12-17; owner: "when we leave the room windows always makes Windows
Explorer pop up over the museum")
- Why (by reading, not yet seen): the museum lets Revolution go (exhibit.sleep: the link closed); its helper quits at
  once (ExitProcess). Its hidden window can hold the front - its device's Reset comes after the museum's start guard
  has ended - and Windows hands the front of a quitting program to the next window in line: an Explorer window.
- Fixed twice over: (1) the helper (src/gridrunner/grrev/d3d9_proxy.cpp MuseumGiveFront, GRREV_MUSEUM) gives the front
  back to the museum's window (class "Engine", title "Llamasoft Museum...") while it is still its to give, just
  before it quits - logged in grrev_helper.log ("the museum let go: ..."); (2) the museum (exhibit.gd STEAM_GONE,
  front_step from main.gd) for 5 s after any Steam game is put away keeps its window on top (not in borderless
  fullscreen) and takes it back to the front if it lost it. Built (tools\gridrunner\build_grrev_helper.bat); the
  museum puts the new helper beside the game. Space Giraffe's helper not changed (no pop-up seen with it).
- Untried: needs Revolution started through Steam - the owner's walk.
#### GOAT UP IN THE DRUM, THE CORRIDOR, POLYBIUS'S ROOM, THE HOLODECK (2026-12-17, owner; a block-out - room7.gd, room8.gd, vr_game.gd)
- THE DRUM keeps its white walls and spotlights (now on the floor's middle); its plinth is gone. GOAT UP VR's TOWER is
  built into its wall ahead-left (room7.gd GOAT_A, 35 degrees left of straight ahead coming in): a flat dark stretch of
  wall (GOAT_PANEL 4.4 m), and before it a half-cylinder (GOAT_R 1.9 m, floor to ceiling) that shows the game's space by
  place on the screen, opaque - a column of the game's night built into the wall, the tower's back half inside it.
  Hidden by what is nearer (the depth-tested way), not over the floor: plan B (the floor as glass) not needed.
  THE FOOT ON THE FLOOR: the game's space is lifted GOAT_LIFT 3.1 m - the tower's foot sits on the drum's floor
  (seen 2026-12-17). Goat Up DOES follow the head's height (spike 5's note said not; its pictures then were the game
  select's) - so does Gridrunner 2018.
  ON from Revolution's hall (it is seen through the way in) and in the corridor; off in Space Giraffe's room and in
  the holodeck. Both Steam games (Revolution, Goat Up's copy) run at once in the hall - untried with a real pad.
  THE GAME SELECT (owner: "B on the pad starts Goat Up, A Gridrunner"): our openvr_api.dll passes the pad to the game
  only while the tick says played - the spike's B never reached it, its later A picked Gridrunner. vr_game.gd presses
  the pick (B) once a second from 2 s to 14 s after the first picture, sent as played. A facing the column (within
  7.5 m): played, the view 5.5 m before it; L3 / E back.
  Scripted (--x=warp21,goat): Goat Up picked by itself, the tower in its column, 2,862 pictures in 30 s, the museum
  8.3 ms a frame (median). The pad itself: the owner's.

## 12. THE CORRIDOR AND THE ARCADE (room8.gd, corridor_set.gd, arcade.gd, arcade_set.gd)

### Now
- THE CORRIDOR, A GALLERY (2026-12-19; owner: "classy and complete feeling ... the Neon Rev video wall we lost ...
  The door to the arcade can feel messy as its vibe spills out a little ... At the Holodeck end I downloaded this
  door"). BUILT, FOR THE OWNER TO WALK - seen in scripted pictures only, no pad yet.
  - corridor_set.gd (`room8.dressing`, built from 0 as a child of room8) is the look; room8.gd keeps where one can
    walk. Its own render bit COR (1 << 15) for decals and the lamps without shadows.
  - THE GALLERY (landing's door to the antechamber): timber floor, a carpet runner with brass inlays, cloth walls over
    a timber dado with a brass cap, a dark ceiling with a lit raft, four shadowed downlights, a bench with a cushion
    (blocked in allowed()).
  - THE VIDEO WALL on the west wall: Museum\loops\neonrev_25.ogv three times across, mirrored tile to tile, in a
    black frame; its light track (neonrev_25.light.json) colours six wash lamps; a brass caption. Without the film:
    stand-in bands. It plays while the corridor is seen (through the holodeck's open door too).
  - THE ARCADE'S SPILL round its doorway: a peeling frame, wear / stains / gum / a leak / hazard tape as decals, a
    rubbish bag, a can, cardboard, the nearest downlight failing, pink and orange from the arcade's neon.
    (`--x=corsteady` holds the flicker for pictures.) Dropped: the graffiti and grime decals (they read wrong).
  - THE ANTECHAMBER (ANTE_L 3.6 m, wider: ANTE): rubber tile floor, metal panel walls, steel ribs with cool strips,
    and THE DOOR: Museum\models\holodeck_door.glb, made by tools/museum/holodeck_door.py (Blender) from the owner's
    download (kept as Museum\models\src\scifi-door.glb; "Scifi-door" by Icefyre24, CC BY 4.0, in res/credits.txt):
    a housing and two leaves that slide (LEAF_SLIDE), our surfaces by material name, HOLODECK on its brow, DOOR_SCALE
    1.15 (the way through 0.98 m a side, 2.25 m high). A second housing stands in the holodeck round the same doorway.
  - THE OWNER'S FIRST WALK (2026-12-19), fixed the same day - seen in scripted pictures, no pad since:
    - faces in one plane at the doors: the arcade's doorway had two frames (this file's and arcade_set.gd's) - ours
      now stands before the other and a hair inside it; the gallery's ceiling met the Tower's lintel and the
      antechamber's returns in their planes (it stops short of both now, the cloth starts after the returns); the end
      wall is 12 mm behind the housing's back; the door's model stands DOOR_UP (10 mm) over the floors (its sill was
      in the holodeck's grid).
    - the hazard tape on the floor: gone. The video wall: the film ONCE, in the wall's middle (TILES 1).
    - the door's leaves went wholly into the jambs in 0.7 s: a lip of each stays in the doorway now (LEAF_SLIDE
      0.75, DOOR_PASS 0.88), a second, eased. They are drawn only in the doorway (corridor_set.gd LEAF_SHADER: cut by
      world x) - open, they showed beside the housing that stands free in the holodeck.
    - the antechamber and the door are TNG's matte beige: nothing metal - cloth-panel walls, beige housing, taupe
      ribs and jambs, a warm grey carpet, warm light, an amber panel light. (fabric_panel is used now; metal_panels,
      metal_plate, metal_dark, rubber_tiles are not.)
    - THE FLASH walking out of the holodeck: room8's portals ran BEFORE main.gd placed the camera (a frame late), and
      on the way out the camera got a saved mask. Now main.gd calls room8.after_camera() after _place_camera; the
      line is crossed BAND (0.13 m) early the way the eye is going (the camera's near plane is 0.1); out, the mask is
      room6's CAT_LAYER + the Tower's bit at once. Checked frame by frame (`holoexit,fwd_300_520,seq_440_500_1`).
  - New surfaces (tools/museum/get_materials.py): metal_brushed, metal_panels, metal_plate, rubber_tiles, metal_dark,
    fabric_panel.
  - Tests: `--x=nointro,warp22,corlookN` (0 from the landing's door, 1 the video wall, 2 the arcade's doorway, 3 the
    antechamber and door, 4 back from the door, 5 the door close and open). OPEN: the owner's walk; whether the
    spill is messy enough / too much; the door's speed and sound (it has none of its own).
- THE ARCADE, RUN DOWN (2026-12-19; owner: "a realistic, run down arcade ... dingy and old but like it was once
  shining neon and exciting. Now there is rubbish and dirty old machines. A few still work, and tucked out of the way
  is a mysterious Polybius machine with a dubious old bloodstain ... an Atari decal for the wall ... Go all out").
  BUILT, FOR THE OWNER TO WALK - seen in scripted pictures only, no pad yet.
  - The room is arcade_set.gd (`arcade.dressing`), the cabinets and games stay arcade.gd's. Places in the room's own
    metres: X east from the doorway's wall, Z south from the north wall, 10 x 10.
  - THE SHELL inside room8's black box: a confetti carpet of ours (worn pale down the aisle and before the machines
    that mattered, spills, gum), carpet up the walls to a rail, flaking plum paint over it with the stripes that ran
    round the room, damp down from the ceiling; a suspended tile ceiling at 3.0 m (a MultiMesh: tiles gone, two
    hanging, some sagging, water rings), the dark over it, a duct, cables down through the holes.
  - THE LIGHT: one sick fluorescent over the aisle (buzzing) and one dying; neon as real tubes (Look.tube from a
    stroke font: GAME OVER on the north wall with only OVER lit, TOKENS over the change machine with one letter left,
    a bolt between two dead stars by the doorway, ARCADE over the doorway on the corridor's side in place of the
    Label, two bands of pink and cyan round the walls - about one length in four lit); a work bulb on a flex by the
    ladder; each working screen's own light; Polybius's green. Flicker by "channels" (STEADY, BUZZ, DYING, PULSE),
    eased over 70 ms and small: no strobing, never the whole room. A thin haze in this room only (main.gd _fog: the
    menu's Haze). `dim` (haunt.gd: Polybius pulling the visitor in) still takes the room's light down.
  - CLASSIC DEFENDER ON A DEFENDER CABINET (owner 2026-12-27: "in Defender 2000, Jeff ported the original Defender.
    Let's hook up one of the Defender cabs ... it boots right into classic Defender, skipping the intros"): the fifth
    working cabinet, the north row's second Defender (x0 + 5.35; link port + 20): d2k.exe --classic (docs/atari/D2K.md
    CLASSIC, STRAIGHT IN: the selector driven to Classic, the way in run unseen as Plazma Pong's; between games the
    cartridge's own "Classic Defender" page, UP / DOWN hidden there - no other mode on this cabinet). Its screen 4:3
    on the model's glass (from its faces: 62 wide, 40 showing under its trim, leaning back 15 degrees), the museum's
    CRT (raw look). THE PLAYER'S OWN Defender 2000 saves and settings (arcade.gd _saves: Classic's high scores are the
    launcher's; tests keep theirs apart). {Y} shows Defender 2000's text; the guide book stamps Defender 2000. Its
    film: 40 s of Classic from 6 s in, nobody at the stick (film_arcade.py defender; filmed, a d2k cabinet sends its
    finished picture - the raw look never fills picture_image, the first film came out black). Tests: --x=warp24,
    arcade4; logs\classic. UNTRIED: with the pad; a top-ten score's name entry (UP / DOWN are hidden only while the
    game type reads $FFFF - the selector; if the name entry reads so too its letters would not turn).
  - THE MACHINES: the working four as before but Polybius (below). The dead: the north row (Defender with a notice,
    Asteroids, a candy cabinet whose marquee still tries, three under sheets, Defender), the east wall either side of
    Akka Arrh and I, Robot, a south row facing the aisle, one whose sheet slid to the floor, one pulled out by a ladder
    and a toolbox. DUST SHEETS are real cloth: Blender's cloth dropped over that very cabinet model
    (`python -I tools/museum/arcade_sheets.py`: seven, Museum\models\arcade\sheets). Dust on every cabinet (a
    material_overlay: thick on what faces up); OUT OF ORDER notices taped to the glass (found by a ray into the model).
  - ATARI: the Fuji and the word painted on the east wall over Atari's two machines, chipped (a decal).
  - POLYBIUS: in a nook behind a partition in the south-east corner, against the south wall, not seen from the
    doorway - its green on the nook's walls is. Its stain in the carpet before it: scrubbed in circles with bleach in
    the middle, untouched at the cabinet's foot and where it was dragged off; under the green it is a dark shape with
    rings, when the dying tube over it strikes it is brown. The wet floor sign, the bleach, the broom, a fallen DO
    NOT SWITCH ON, hazard tape that once barred the way, a camera on it with its light still on. haunt.gd works there
    unchanged (the scripted visit run 2026-12-19: in, pause, the presses, out, the game closed).
  - THE REST: the token hatch with its shutter down and a cash register, the change machine (EMPTY), the high score
    board (Polybius's row wiped), a stopped clock, bin bags, a bin, cans, boxes, crates, tokens, a rat.
  - Everything that stands in the way is in arcade.feet (arcade.solid()); --x=arcmap prints where one may walk.
  - Lamps without shadows light only what is in the room (layer bit 13, set on everything by dressing.done()): none
    reaches the corridor through the wall. ARCADE's own lamp has shadows.
  - FILES (git-ignored): `python -I tools/museum/arcade_art.py` (ours: the carpet, the stain, wear, stains, rings,
    the Atari paint from quarantine\arcade_art\atari_alt.png, the stripes, notices, the score board, the change
    machine's face, the ceiling tile, the sheets' cloth -> Museum\art\arcade, Museum\materials\arcade_carpet),
    get_materials.py (10 more surfaces + DECALS: leaks, gum, tags, tape, cardboard -> Museum\decals), get_models.py
    (30 more Poly Haven props), arcade_sheets.py. Without them: plain colours, and what is missing is left out and named.
  - COST (4K, the owner's PC): 7.4 ms GPU from the doorway (was ~3 - the black box; the hall is 5.6), 90-100 fps in
    scripted runs where other rooms measured 94-105 in the same hour; built in 2.3 s at start (was 1.2). No one part
    is the cost (haze, decals, lamps, shadows, props each 0.1-0.8 ms: --x=arccostN).
  - TESTS: --x=warp24,arclookN (0 doorway, 1 north row, 2 the nook, 3 the stain, 4 south side, 5 back to the doorway,
    6 ceiling, 7 the Atari wall, 8 the hatch, 9 the sign from the corridor), arcsteady, arcbright, arcmap, arccostN;
    arcadeN, haunt as before.
  - OPEN / CALLS: the light level (dingy on purpose - is the walk readable?); the stain (how plain); the Atari mark
    on the wall is Atari's trade mark (the owner's call before shipping); the notices and boards are drawn with
    Windows' fonts (Ink Free, Impact, Arial) - the pictures ship, the fonts do not; the corridor itself is still the
    block-out; no sound of the room yet (a tube's buzz, a hum); pad feel in the nook untested.
- MOVED 2026-12-18 to the top of the Tower's ramp, 5 m up (room8.gd `lv`: the node is lifted after it is built;
  positions that leave the file carry lv; owns / floor_y for main.gd). The corridor is 11 m (was 24), the arcade
  halfway along on the right as it was - "a side attraction on the way to the holodeck". On layers 10 | 11, its
  lamps too. Tests: --x=warp22 (the corridor), warp24 (the arcade), arcadeN, arclookN. Seen 2026-12-18: both.
- SHEETS THAT CUT THROUGH (owner 2026-12-19; pictures only): the north row's Defender (5.35) and Asteroids (7.55)
  stand bare, dusty; the Defender south of I, Robot (the sheet askew) is gone altogether.
- TWO MORE CABINETS (owner 2026-12-19: "new arcade machines to add more variation ... Replace some doubles";
  pictures only): the owner's downloads -> Museum\models\arcade (arcade_cabinet.glb, ticket_machine.glb; CC BY
  4.0: Simon Babineau, ion_omat - in credits.txt), cab_models.py's smaller pictures, arcade.gd MODELS cabinet /
  ticket (fronts +z; 1.8, 1.7 m). In the north row, dusty, no sheets: the plain cabinet for the Asteroids at 7.55,
  the ticket machine for the Defender at 8.6 (its notice went with it). Tests: arclook10 / 11.
  DROPPED: the third download, Big Jojo's Tron cabinet - "Sketchfab Standard" licence, not Creative Commons, so not
  ours to pass on (owner: "drop the tron model if we're not allowed to distribute it"); its files are out of
  Museum\, the Defender at 5.35 is back.

### History (the entries as they were written, in the old file's order; #### = the section they came from)
#### Now, as it stood before the back half was rebuilt (2026-12-18)
- Out of the drum on its left: a 24 m corridor, a sliding door to the holodeck at its end; halfway on the right THE
  ARCADE (10 x 10 m, dark): the owner's seven cabinet models - Akka Arrh (repainted arcade_machine.glb) and I, Robot
  ahead, Polybius alone to the right, Pong by the doorway playing PLAZMA PONG (d2k.exe --plazma-pong), Defender,
  Asteroids, the rusty Japanese ones and dust sheets round them. The one walked up to runs (our OpenVR stand-in's flat
  mode for the three Steam games); attract films with sound on the others; A plays, L3 steps back.
- Tests: --x=warp22, warp24, arcadeN (0 Akka, 1 I, Robot, 2 Polybius, 3 Plazma Pong), arclookN, arcfilmN. Films:
  tools/museum/film_arcade.py (starts the games: ask). Open: played with a pad; sound levels.

#### GOAT UP IN THE DRUM, THE CORRIDOR, POLYBIUS'S ROOM, THE HOLODECK (2026-12-17, owner; a block-out - room7.gd, room8.gd, vr_game.gd) (part)
- THE CORRIDOR (room8.gd): out of the drum on its left (straight left coming in; a second opening in the drum, COR 3 x
  3.2 m), 24 m long, dark grey, a dim strip down its ceiling. Halfway on the right, THE ARCADE (was Polybius's
  room: below). At the end a
  SLIDING DOOR (two leaves, a green glowing frame) that opens with the visitor within 3.2 m.
- THE ARCADE (2026-12-17, owner: "akka and robot not being VR has thrown a wrench in my plans ... Maybe its room
  could become a more general purpose arcade also hosting machines for Akka and Robot ... Akka and Robot directly in
  front of us when we enter that room, and then Polybius conspicuously by itself to the right ... other arcade
  cabinets in here, some covered in a sheet, some gutted and without a screen. The only working machines will be these
  three ... 16:9 screens. Akka should have a trackball and two buttons, Robot and Poly just have one stick and two
  buttons ... cabinet art out of the Steam art"). src/museum/arcade.gd (room8.gd builds the shell, 10 x 10 m, black;
  the doorway's sign ARCADE). A block-out; an art pass later.
  - Akka Arrh (left) and I, Robot (right) side by side against the far wall, straight ahead of the doorway, in a
    warm pool of light; Polybius alone in the south half (the visitor's right), turned to the room, in a cold spot of
    its own. Standard uprights (0.7 m wide, 1.9 m): a 16:9 screen (0.62 x 0.35 m) leaning back in its bezel, the
    marquee lit from inside, the side art; Akka Arrh a trackball and two buttons, the others a stick and two.
  - The rest: a row of dead cabinets along the north wall, two along the east wall north of Akka, two pushed out into
    the floor - under dust sheets, or gutted (a black hole for a screen, the panel stripped, some without a marquee).
  - THE ART: tools/museum/cab_art.py -> Museum\art\cabs (bring-your-own, never shipped): the marquee from the game's
    Steam hero picture with its logo over it (Polybius: its header picture, its title in it), the side from its tall
    library picture.
  - THE GAMES: each its own flat picture (1280 x 720) on its screen, through our VR stand-in's flat mode
    (BLC_VR_FLAT: the picture off SwapBuffers, the window off the screen, the museum's pad). Akka Arrh and I, Robot are
    GLFW games of the same engine with no VR at all - they never load openvr_api.dll; GLFW loads xinput1_4.dll, so
    OUR xinput1_4.dll (with the museum in the environment) now loads our openvr_api.dll from beside itself, and its
    flat mode is the exhibit. Run from their Steam folders since 2026-12-20 (section 15 THE STEAM GAMES; Steam must be
    running). Polybius: as the holodeck spike's cabinet (-mode 1, "Normal" pressed). ONE RUNS AT A TIME: the one the visitor comes within
    2.6 m of the front of (kept as they step back, until another); the others show their marquee art, dimmed. A within
    1.6 m plays (the view held on the screen, the pad the game's); L3 / E steps back. Links: SCREEN_PORT + 80 .. 82.
  - THE GAMES RUN (the owner said yes, 2026-12-17). Akka Arrh and I, Robot open at the screen's size (3840 x 2160)
    and keep drawing at it whatever their window becomes, and they pause without the focus (GLFW minimises a
    fullscreen window that loses it; the museum has it at once - one picture, then nothing). BLC_VR_FLAT=2 (now all
    three, Polybius too: it drew at 1920 x 1080 into a 1280 x 720 window - cut off): the window keeps its size, moved
    off the screen; its picture scaled down on the GPU (a blit into a 1280 x 720 target, then read); GetActiveWindow /
    ShowWindow / IsIconic hooked and the focus messages swallowed (the game always has the focus). Seen: all three
    play on their cabinets (about 100 pictures a second each), the view filling 80% of its height with the screen.
  - THE CABINETS (owner: "I've found some arcade machine assets ... I have a polybius and I Robot machine, and maybe we
    could adapt the generic arcade_machine.glb to be our Akka cab. I'd like to have the others as nods to Jeff's
    history too and I have a plan for the Pong one so keep that accessible too. Place these instead of our bad cabs,
    add the screens so they're as well placed as possible given the machine size"): seven Sketchfab models (CC BY 4.0,
    res/credits.txt), the owner's downloads in Museum\models\arcade. `python -I tools/museum/cab_models.py` ->
    Museum\models\arcade\museum: their pictures at most 1024 px (Polybius's twelve 4096s would be 800 MB of video
    memory); arcade_machine.glb REPAINTED as Akka Arrh's (it carried another game's characters): each texel of its
    two textures given a colour by where it lands on the cabinet (the sides the tall art, the marquee the marquee art,
    the panel the hero picture darkened, the screen's face black, the rest black). arcade.gd loads them at run time
    (GLTFDocument; mipmaps made; ~1.1 s for the room), turns each to face +z, scales it to its height (Akka 1.85, I,
    Robot 1.83, Polybius 1.83, Pong 1.7, Defender 1.78, Asteroids 1.8, the rusty one 1.68 m), its base on the floor,
    its back to its wall. MODELS has each one's screen, measured from orthographic front and side views of the model
    (I, Robot: its CRT glass's own corners): the 16:9 screen the widest that fits (Akka 0.55 m, I, Robot 0.48,
    Polybius 0.45), a black plate over the old picture (I, Robot's Robotron picture hidden). Hidden: Akka's two
    players' sticks and buttons (ours: a trackball, two buttons), Polybius's floor disc. Without the models: the
    block-outs. The others: Pong first along the north wall by the doorway (nothing in front of it, a brighter wash
    over it), Defender, Asteroids, the rusty ones, two dust sheets; two along the east wall; a sheet and an Asteroids
    loose on the floor. A dim wash along the north row; the room's fill a little up.
  - THE ATTRACT FILMS (owner: "Let's also make a video for them to play as an attract mode so it's lively when we go
    in, with sound too"): `python -I tools/museum/film_arcade.py` (STARTS THE GAMES: ask) - build\vrexhibit\
    proc_audio.exe (ours: Windows' process loopback - one program's sound, its silences kept by the clock) records the
    game while the museum (--x=arcfilmN) saves its pictures 30 a second by the clock over its stretch (arcade.gd
    FILM_WINDOW: Akka Arrh 84 s on for 45 s - its menu and score tables are silent, its demo isn't; I, Robot 76 s on for
    48 s - title, level, demo; Polybius 20 s on for 40 s - its title and music); the sound cut to the pictures by the
    two clocks -> Museum\loops\arcade_<id>.ogv (640 x 360: at 1280 x 720 three of them cost the frames, 95% at
    14.7 ms; now 8.3) + .wav. Played while the visitor is in the room and the game's own picture isn't: the film and
    its sound (from the screen, -7 dB) started together each time round; the sound fades as the game's picture comes,
    and drops 9 dB while another cabinet is played. Seen: the films on the screens from the room; a game played, the
    others' films on.
  - THE GAMES' SOUND: the stand-in now sets the game's own audio session to the museum's volume (TICK's byte 30, every
    link's games: a holodeck game too) - the arcade's: all of it played, up to 40% by how near while it only runs.
  - PLAZMA PONG ON THE PONG CABINET (owner 2026-12-17: "I heard there's a secret version of Pong Jeff made inside
    Defender 2000 ... Can we made a hook to load right into that mode and have it on the pong machine?"): the fourth
    working cabinet (link port + 19): d2k.exe --plazma-pong (docs/atari/D2K.md: the name NOLAN's flag, the title's
    selector driven to it), the Defender 2000 cartridge from Atari\, its own saves (userdata arcade_pong: the flag
    never reaches the player's Defender 2000). Its screen 4:3 (the game's picture: its playfield wide, black above and
    below, as Defender 2000 draws it) on the Pong model's glass (measured from the glass mesh: it leans 12 degrees
    face-down). Its film: film_arcade.py pong (22 s on, 40 s; 480 x 360). The loose dust sheet moved east: Pong in
    sight from the doorway and the room. Seen: Plazma Pong played on it; its film from the room.
    2026-12-23 (owner: "the performance was rough"): its finished picture, 1152 x 864, was read back from the graphics card
    and sent (4 MB) each refresh, and its clock was not the museum's. Now its own small picture, the CRT drawn here, a
    frame counted per tick: in Deck mode 6.6 -> 2.3 ms a frame, the picture 3 -> 1 ticks after its pad. Two players (section 1).
    2026-12-20 (owner: "this doesn't render the ball in play"): the core never drew a scaled object of HEIGHT 0 - the
    ball - and cut every scaled object's last row (the score digits' bottom bars); fixed in d2k's core (docs/atari/
    D2K.md "Scaled objects draw HEIGHT + 1 rows"). Its film made again (the ball in it). film_arcade.py had stopped
    working when only the played cabinet came to run (2026-12-18): --x=arcfilmN now plays the filmed cabinet (nobody's
    pad on it); and a failed film closed only Godot's console exe, leaving the museum open - the tree is closed now.
  - Untried with the pad: the four games played; their sound levels; the films' sound in the room; Plazma Pong's
    controls.
  - Tests: --x=warp24,arcadeN (N 0 Akka Arrh, 1 I, Robot, 2 Polybius, 3 Plazma Pong, 4 Classic Defender: played from frame 60), arclookN (0 to Akka / I,
    Robot, 1 the north row, 2 Polybius), arcfilmN (+ arcprobe: its first 150 s).

## 13. THE HOLODECK (room8.gd, vr_game.gd)

#### HEART OF NEON (2026-12-30: Paul Docherty's film about Jeff; its composer, Tony Longworth, asked if the museum could show it)
- THE PANEL'S LAST TAB (room8.gd _film_rows / _film_pick, tab 4): the trailer, the film, "from the start", rent or buy it
  (heartofneon.com), its music (the music tab, its album open), buy the soundtrack (Bandcamp: the film's site doesn't sell it).
- heart_film.gd: starts the player, reads its words, the pad (A pause, left / right 10 s, LB / RB a minute, up / down volume, X
  sound track, Y subtitles) and draws the bar. The film's place, sound track, subtitles, volume: holodeck.cfg [film]. The
  theatre's own music is off meanwhile and put back; no sparks, no haze, a calm floor (theatre.gd plain); on the Deck at 720 lines.
- THE FILES: the trailer Museum\films (as it came; ships). The film never ships: the visitor's own, Game Files\Films (any name),
  or anywhere in Game Files if its name says heart of neon; still in its zip: the row says so. Picking the row without it
  opens the folder (or the folder chosen in the launcher).
- build\filmbox.exe (src/filmbox): an exhibit (exhibit_link.h). FFmpeg 8.1.4, its decoders only, LGPL, linked in
  (tools/museum/build_ffmpeg.sh): the film is HEVC in an MKV, which Godot can't read and a plain Windows or Proton has no codec
  for. Its sound goes straight to the speakers and is the clock; subtitles are drawn into the picture.
  `filmbox --film=F --info`, `--shot=SECONDS:OUT.bmp`. No filmbox (FFmpeg not built): the rows say NOT INSTALLED.
- Tests: --x=nointro,warp23,filmcheck[,trailer1 | ,filmonly] (heart_film_check.gd; smoke museum/trailer, museum/film - the
  latter with a copy in quarantine\heartofneon). ONE MUSEUM AT A TIME: two share the exhibits' ports (one showed the other's
  trailer). Not tried: VR, a real Deck.

#### THE THEATRE (2026-12-29, owner: "something like an imax theatre, with a large possibly slightly curved screen in an otherwise dark and classy environment. We should be able to control the lightsynth and music from anywhere once playing"; their calls: minimal and dark, no seats; the pad plays the synth; the music box by default)
(In place of the flat great screen of 2026-12-20; what is said of that further down is history.)
- theatre.gd: a lightsynth picked - the grid peels away from the play spot to the horizon (FORM 2.6 s), the floor is
  black glass, the screen opens (OPEN 1.8 s) once there is a picture: 66 m high, up to 117 m along its curve (radius 150
  m), its foot 1.4 m up. SEAT: 56 / 74 / 108 m off. The eye is turned up a little (pitch()) so all of a 16 : 9 picture and
  a stretch of floor are in view. Ended, or the holodeck left: all of it backwards. The VR games keep the grid as it was.
- The floor is the grid's own mesh and shader (GRID): the ray off the glass is met with the screen's cylinder by
  arithmetic - no second camera, right in each eye and from anywhere. Sharp at the screen's foot, softer nearer the
  eye (the soft picture: a 96 x 72 SubViewport of the synth's). One lamp takes the picture's mean colour (the door, the panel).
- VLM-2'S TRIGGERS (2026-12-30): RT holds the effect, LT freezes the stick (keys H, Q: E is the museum's) wherever
  VLM-2 is played: the holodeck's seat, strip and Lightshow, the Zone's panel, the tunnel's. vlm2_hands.gd: the axes,
  the words, the prompt's rows; vlm2.exe says what is on in its state's last word. The panel lights them; held, the
  tunnel's walk does not change it. Asleep, it forgets both. Checks: museum/vlm2_theatre, _zone, _tunnel.
- theatre_strip.gd (it is zone_panel.gd, so main.gd and synth_desk.gd know it): X, playing or walking. Left / right a
  cell, up / down its value: LIGHTSYNTH, EFFECT, CHANGES (or THE MUSIC PLAYS IT), MUSIC, TRACK, VOLUME, SEAT, FLOOR. The left
  stick and the triggers still play; LB / RB effect, Y at random, A the full panel (grids, albums), B back. Seat, floor,
  volume and the music last chosen are kept in holodeck.cfg [theatre].
- X is the strip's for all six now: Psychedelia's line mode, Colourspace ST's extra symmetry, Trip-A-Tron's "stop" are
  not on the pad here.
- THE MUSIC: none playing - it starts with the synth (what was last chosen, else Tempest 2000's album) and ends with it.
  One started at the glass panel plays on. A VLM waits for the track's file (it started 2 - 3 times before) and takes the
  next one while it runs: command 7, the path in now.txt beside the file (vlm_main.cpp, vlm2_main.cpp).
- PSYCHEDELIA is lightsynth\psychedelia.exe now (synth8_main.cpp has --exhibit), not retro8's bare C64 program: presets,
  its whole pad. It, Trip-A-Tron and Colourspace ST say with each picture whether they are past their title, their
  music mode and preset (exhibit_link.h SynthState); the screen stays shut till then (the C64's loading: ~7 s).
- THE VIEWS (2026-12-29, owner: "carry on making the lightsynth area better with the extra display options"): the strip's
  VIEW, the glass panel's THE ROOM; kept in holodeck.cfg. Dome (the picture's middle 32 degrees up, mirrored past its
  edges, its one seam under the floor behind) and Tunnel (its edges round the visitor, mirrored on and on
  along the walls both ways: what was only behind one at first - "turned around and woooooow") for any
  synth: theatre.gd AROUND, a ray met with a sphere / a tube, shared by the shell and the floor. SIZE in place of SEAT.
  Depth for the VLM, VLM-2 (vlm_stack.gd, hung where the screen is, swaying) and Neon (neon_cloud.gd round the eye):
  the program starts again to send it (room8.gd _depth_want), behind the shut screen; its effect number is in that.
- THE LIGHTSHOW (owner: "Can we make lightshow mode work here as well?"): the strip's last LIGHTSYNTH, or its row on the
  glass panel. theatre_show.gd is ls_show.cpp's director with its rules (moments from theatre_ear.gd: a bus of the
  music's with a spectrum, or the music box's ear on the PC's sound), theatre_mix.gd its mixer, a picture the theatre
  takes as a synth's - so in the Dome and the Tunnel too (not Depth). Two synths run at once, three programs never. The
  pad: left stick size (left: a kaleidoscope) / glow (up) and trails (down), LT jolts, RT pulses, A hold / on to the
  next, B freeze; the synths follow the music. Neon Rev (Steam) is not in it.
  Tests: thview_N, thshow_S, thway_N, thgo_F, thfx_X_Y_LT_RT, thlog, thclean; --x=warp23,holosynth0,theatrecheck
  (theatre_check.gd; smoke museum/theatre).
- THE AIR, THE FLOOR, FLYING (2026-12-29, owner: "I like 1 and 2" - the picture breaking out of the screen, flying -
  "an option for some haze, but allow it to be disabled. I like the floor reacting to the beat, but no need for
  footprints", and two seats higher up). The strip's SPARKS (Off / Some / Plenty / Storm: theatre_sparks.gd, a particle
  shader that starts each at a bright place of the picture; six ribbons round the visitor, the stick a wind, the beat a
  push, the drop a burst; a fifth of them and no reflections with the lighter museum; the
  whole picture kept clear of them from a seat or the floor: born on its rim, outwards, out_on(); dimmer with a dark
  picture), HAZE (Off / Light / Thick:
  theatre.gd MIST, a few steps along each ray), FLOOR's Liquid (the beat's rings; the default - a saved Mirror from
  before becomes it, "floor2" in holodeck.cfg), SEAT's Balcony and Full view (up at the screen's middle; _seat_off).
  SIZE is its own setting now. As it comes: the balcony, thick haze ("it looks incredible"); in a headset the
  Middle seat, on the floor (its own setting, seat_vr).
  THE SHOW'S PAD (owner: "if a lightsynth has controls we can use them - the original controls are better than ours"):
  with the VLM, VLM-2 or Neon on air the pad is that synth's own (room8.gd show_own; Neon the whole of it, the strip
  from L3's walk); Psychedelia, Colourspace, Trip-A-Tron: the mixer's, as before. Smoke museum/theatre_mix.
  FLYING (room8.gd): Y from the walk, L3 from a high seat; the stick where one looks, LT / RT down and up, B lands, A
  the seat; held inside the view it is in. busy() is true in it, `walk` too: whatever empties the pad for a walk must
  let `fly` through. Tests: thseat_N, thsize_N, thsparks_N, thhaze_N, thfloor_N, thdrop, thfly_X_Y_Z_YAW_PITCH;
  theatrecheck,thair (smoke museum/theatre_air).
- NEON HAS THE WHOLE PAD (2026-12-29, owner: "complete control of both sticks and all buttons in play mode. We can then
  L3 out to move around"): room8.gd neon_all(), main.gd _neon_all(): X, Back (held too), R3 and the right stick are
  Neon's; L3 walks, and there X is the strip, Back held closes. Test: --x=warp23,holosynth5,holoneon (neon_pad_check.gd;
  smoke museum/neonpad).
- THE OLD THREE HAVE EVERYTHING (2026-12-29, owner: "all of our pad controls and full keyboard and mouse control ... I
  wouldn't want someone who really knows these feeling like they're limited here"): Trip-A-Tron, Colourspace,
  Psychedelia in play (room8.gd synth_all; not in the Lightshow, whose mixer has the pad) take the whole pad as Neon
  does, every key and the mouse (synth_hands.gd -> exhibit.gd send_keys "KEYS" -> src/exhibit.h Hands). The museum keeps
  L3 TAPPED and ESC HELD 0.7 s (out, to walk; X / F there: the strip) and F11. L3 held 0.3 s is the synth's own L3
  (Trip's right mouse button, Colourspace's starfield, Psychedelia's keep-this-mix), Esc tapped its Esc. A key is down
  50 ms at least (they look 50 times a second). All let go when the window or the synth is left.
  Trip-A-Tron: its Control Panel stays (as a showcase it was sent Esc half a second after it came up; not once a visitor
  has had it - command 2, from the Lightshow's start, gives it back), its wheels / layer / icons' names are drawn.
  Psychedelia (it never had a mouse): the mouse moves the cursor, a cell a frame, left = fire; typed at, the program's
  message line comes up under the picture for 6 s. The VICE core's hotkeys are off (End restarted the C64, right Ctrl
  moved its joystick to the other port - in the launcher's Psychedelia too).
  LEFT BY ITS OWN MENU (GitHub #27, 2026-12-31): "Return to launcher" ends the program; the holodeck took that for a lost link and
  started it again. Now it is put down (room8.gd _synth_step; in the Lightshow only when the synth has the pad). Test: holoquitmenu.
  Tests: --x=warp23,holosynth2|3|4,holokeys (synth_keys_check.gd: what the program itself has had, exhibit_link.h
  SynthState); smoke museum/keys_trip, _cspace, _psy.
- FOUR CONTROLLERS (Neon: 1 camera, 2 feedback, 3 boingy / Psychedelia, 4 tunnels): exhibit.gd more_pads (3 for Neon,
  here and in the void; 1 for the two-player games), "PAD2" .. "PAD4" ahead of the tick (exhibit.h Other). One joins when
  it is used by itself (main.gd _other_pads: Steam shows some twice) and plays on while the first walks. neon_native.cpp
  takes four in its own window too, by the same rule. Test: --x=holosynth5,pads4.
- Tests: --x=nointro,warp23,holosynthN + thstrip, thcell_N, thcard_N, thstep_<cell>, thstep_dn_<cell>, thwalk, thend_F,
  thhush (the VLM told of a silent file: its picture must die). Seen in scripted pictures alone: all six, the strip,
  the cards, a switch, the end. Not yet played with a pad, nor seen in a headset or on a Deck.

### Now
- THE GREAT SCREEN AT THE EYE, A THING IN THE ROOM (owner 2026-12-20: "let's make the centre of the screen level with
  the player, so we're looking at the middle ... dim [the grid] to nothing around the VLM screen"; then, of a first
  try that cut the grid by the eye's line and left a black patch following the visitor after L3: "The screen should be
  'real' in the environment ... a shader of the screen with a fade fringe around it so it's physically in space"):
  its middle at the eye (was its foot 2.5 m over the floor, its middle ~58 m up), so it stands through the floor.
  Its quad is the picture plus SCREEN_FRINGE (30 m) each way; the shader draws the picture, and round it black
  fading out (alpha) - over the grid, fixed in the room. While it is up the grid swaps to a see-through copy of its
  shader (grid_shader_open: blend_mix, no depth, render_priority -60) drawn just before the screen (-50): the
  screen's half below the floor seen, the grid not over it; walls / door / panel still in front. (An opaque grid with
  depth_draw_never still hid it: the depth prepass.) The picture mirrored in the floor (the old shine) gone.
  Walking with it up (L3) it stays where it is; out of the holodeck it ends, as before. Seen:
  --x=warp23,holosynth0,holomusic (+ holostroll: L3 at 1500, then 12 m right and 15 m on, facing it); holosynthN
  also saves the synth's own picture every 300 frames - the VLM with no music is black.
- GRIDRUNNER VR: ONE A; MOOSE LIFE'S PAUSE (owner 2026-12-27: "the automated button pushes are getting us right into
  play ... only press A once ... so the player can select levels"; "In Moose life, neither start nor L3 pause the game").
  GRIDRUNNER: vr_game.gd pressed the game select's button once a second from 2 s to 14 s - and A is what Gridrunner's
  own title and level select go on with. Now A once, 3 s after the first picture (PICK_ONCE / PICK_ONCE_AT; the game
  select's "PRESS 'A' FOR GRIDRUNNER" is up at 2 s and waits); Goat Up's B as before. Seen (--x=warp23,holo1,vrsave -
  the game's own picture every half second, vrsave_NNN.jpg in the userdata): the select, then Gridrunner's title, held.
  MOOSE LIFE: its text says "Y BUTTON TO PAUSE" but its pauser (0x140040be0) asks for START (bit 13 of the buttons
  pressed: bt eax, 0xd at 0x140040c22 to pause, 0x140040e3f to play on), and in VR it reads two actions alone -
  trigright -> bit 0, menuright -> bit 3 (0x14008f5c3) -, XInput skipped (0x14008f6b1; the pad's map is at
  0x14008f7e3: Start -> 0x2000): nothing it reads in VR could pause it, and our Y tap went nowhere. The 1.8 stand-in
  (openvr_api.cpp MoosePause, at the game's SetActionManifestPath; in its memory only, the bytes checked first) makes
  the two tests ask for bit 3, and answers menuright with the pad's Start; vr_game.gd _pause_button: Start for it.
  So Start pauses and plays on, and L3's look-round pause works. Seen (--x=warp23,holo3,holofire,holopause): the
  game's pictures 400 frames apart while paused differ 0.66 (its sparks drift; lives held at 3) against 1.37 unpaused
  (a life lost), play on after. Its pause menu's UP / DOWN / LEFT / RIGHT options: not looked at in VR.
  THE OWNER, WITH THE PAD: "L3 decouples the camera but the game still runs". The pauser is only CALLED when a button
  of its mask is pressed (0x140040aee: test [rbx + 0x337c], edx; the mask 0x2781 - Start, the d-pad, A - set at
  0x14004fe89), and bit 3 is not in it: the scripted run had paused by chance - holopause pressed at frame 2600, a
  frame holofire's A was down. MoosePause now turns the gate into "any button pressed" (test edx, edx) as well, and
  holopause presses at 2630 / 3630 (A up). Seen: two pictures 400 frames apart, everything in its place, only the
  colours turning (logs\classic moose4_pair.png); play on after.
  THEN: "we've lost the jump button ... Pause works though" - bit 3 (menuright) IS its jump in VR, whatever its label.
  So none of the game's code is changed now: its VR input (0x14008f320) clears its pad's buttons ([pad + 0x1a0], pad
  = [0x1401b6e98]), asks for trigright, then menuright, each bit put in beside the rest - as it asks for menuright
  the stand-in puts the pad's Start into that word as bit 13 (MooseStart), what its XInput code would have made of
  it. menuright is Y or B (B: the flat game's jump). Seen: paused pictures the same 400 frames apart, play on after
  (logs\classic moose5_three.png).
  AND AGAIN: "still not working - fire, pause and movement work. Let's put jump on X/Square anyway": menuright's bit 3
  is not the jump (pressed, in the log, and nothing). The flat game's jump is B -> its bit 1, which VR never sets:
  put in the same way (MooseButtons: the pad's X / Square or B -> bit 1; Start -> bit 13; the d-pad -> its four bits,
  for the pause's options). menuright is Y again. Seen (--x=warp23,holo3,holofire,holojump,vrsave: X every 2 s): the
  moose on the floor, then hanging from the surface above, and back (logs\classic moose6_sheet.png).
- MOOSE LIFE'S CONTROLS (owner 2026-12-20: "when we start Moose Life it boots but our controls don't work to play
  it"). In VR it reads no XInput - its pad is SteamVR input's ACTIONS (gilesvr_actions.json; it asks for
  /actions/demo/in/AnalogInputR, trigright "'A' button", menuright "'Y' button"), which the stand-in's stubs left empty
  (its log: "called (does nothing here): IVRInput::GetDigitalActionData"). The 1.8 stand-in (openvr_api.cpp struct
  Input, BLC_OPENVR_1_8 only - Minotaur Arcade keeps its stubs) now answers them from the museum's pad: the stick
  (whichever pad stick is pushed further - it asks for the right hand's alone), A or the right trigger, Y (its pause,
  as the look-round pause taps it); the hands' poses none. Polybius asks for none of it (XInput, as before). Its log
  names each action and the first presses. AND THE COPIES KEEP UP: vr_game.gd now puts the build's newest
  openvr_api.dll / xinput1_4.dll beside a VR game's copy when it starts (as TxK's helper already was) - the copies
  prepare.py made had the old ones. Seen: --x=warp23,holo3,holofire (A every third of a second, the stick swung, from
  frame 1500): the title left, the moose shooting, score 20 (logs\t4k moose_none.png / moose_b.png); Goat Up (its
  copy's stand-in refreshed: the same code) as before. Not tried: the pad by hand.
  Then (owner, the same day: "let's move the player's starting point about 2 metres forwards into the game"): room8.gd
  INTO_GAME {"moose": 2.0} - its origin 2 m behind the play spot (it faces -z), so the visitor starts 2 m further in.
  Seen: logs\t4k moose_none_old.png / moose_in.png (its title nearer).
- THE PANEL AND THE GREAT SCREEN (2026-12-19; owner: "rework the selection panel to have a sci-fi aesthetic ...
  sleek and Star Trek Next Generation influenced ... select our games here and also options for the room like grid
  opacity (down to all the way off), our music player, the ability to run any lightsynth in here on a massive screen
  ... we slide into place to play it. L3 pauses the game so we can walk around and view it, double L3 quits. The
  panel should always be a little way behind us"). BUILT - seen in scripted runs and pictures only, NO PAD YET.
  - holo_panel.gd: a two-faced glass panel (a SubViewport drawn by its own Control: elbows, bars, the sections down
    the left, rows as pills, values at the right, a status line, pad hints from ui.gd), drawn over the games'
    pictures. It knows nothing of the room: room8.gd fills its rows (_panel_fill) and takes its picks (_panel_pick,
    _panel_step, _panel_back).
  - It stands PANEL_SIDE 1.5 m right of the way in, PANEL_IN beyond the door; THE PLAY SPOT is on the middle line
    PLAY_IN 3 m further on, looking down the holodeck - so the panel is behind and to the right of play.
  - FOCUS: A / E / a click before either face (within 3 m, turned to it; with nothing running, or while walking):
    the view eases to the glass, the pad is the panel's - d-pad or stick to choose, left / right to change a value
    (else the next section), LB / RB sections, A select, B / L3 / E step back.
  - SECTIONS: PROGRAMS (RESUME / END PROGRAM while one runs; the four VR games; a game that can't run says NOT
    INSTALLED), LIGHT SYNTHS (the VLM, VLM-2, Trip-A-Tron, Colourspace, Psychedelia, Neon; SCREEN OFF), THE ROOM
    (grid 100 / 75 / 50 / 25 / OFF, its colour of four, the grid overhead on / off - kept in userdata\holodeck.cfg),
    MUSIC (the music box's albums, then tracks; SILENCE; heard while in the holodeck).
  - A PICK: the running one ended, the visitor slid to the play spot (1.6 s), the program started there.
  - THE LEFT STICK (_l3): one click in play = a VR game's own pause and the pad is the visitor's (Minotaur Rescue VR
    and the lightsynths have no such pause: they run on while one walks); one click walking (or A away from the
    panel) = play on from there; two clicks within 0.45 s = ended. Walking out of the door ends it too.
  - THE GREAT SCREEN: 150 m across (its picture's shape), 100 m before the play spot, its foot 2.5 m up, mirrored in
    the floor's grid shader; the grid overhead goes while it is lit. One lightsynth exhibit awake at a time (made
    when first picked; ports room8's +24 on). At the play spot the pad is the synth's; walking, Psychedelia and
    Colourspace are played for the visitor (a slow figure, fire held).
  - THE DOOR TO THE HALL (owner 2026-12-19: "a door portal that leads back to the first main hall ... the front door
    that 3d Laby leads from ... going into the door from the first hall brings us into the holodeck too"): 3D
    Labyrinth's brown door in its white brick, MAIN HALL over it, stands in the holodeck HALL_SIDE 5 m left of the
    way in; the hall's front door (under its EXIT sign) is its other face. Either opens (swings towards one) within
    HALL_NEAR 3.6 m; each shows the other place through it (a second camera where the eye would be over there:
    hall_to_holo, a half turn); the step is at once, BAND before the plane (main.portal_to), the view carried.
    While it is open the other part is kept awake (main.zone_also: its lamps, its sound; the hall not hidden).
    Once the way in is over, labyrinth.gd's corridor and leaf are hidden (room8's leaf stands in its place): the
    camera over there looks from where they stood. The leaves are on their own layers (HALL_LEAF, HOLO_LEAF) so
    neither is seen through the portal. Seen frame by frame both ways (`halldoor,fwd_300_560,seq_...`;
    `warp23,holohall,fwd_300_520,seq_...`): continuous. Frames: 8.3 ms median everywhere; from the holodeck with the
    door open (the hall drawn a second time) 95% 9.6 ms, 99% 12.4. NOT TRIED: with a pad; with a program running
    (the step is refused while the pad is a program's); the way in walked for real, then the door.
  - THE HITCH AT THE STEP OUT, GONE (owner 2026-12-19: "fix the hitch stepping from the holodeck into the corridor";
    timed walks only): it was 16 - 33 ms on that one frame, and only for a visitor who came in by the hall's door -
    the corridor, the arcade and the Tower were then drawn by the visitor's own camera for the first time ever on that
    step. The first drawing of a place costs ~30 ms of Godot's drawing time whatever is in it (mainprof: "the
    drawing" worst 31.8 ms; the scripts 0.3 ms; --x=frameparts). Not the layers' switch itself (maskflip: none), not
    shadows, not the portal's camera starting. So room8.gd's warming frames (8 - 12) now use the visitor's own camera
    too: five frames from five places (the corridor both ways, the arcade both ways, the Tower from the landing),
    arcade and Tower shown for them, behind a black cover (frames 7 - 14). After: the route hall -> holodeck ->
    corridor -> landing 0 frames over 9.5 ms of 1,435, four runs (before 2 - 5). --x=nowarm: without.
    Also: a doorway just stepped through (behind one) no longer starts its second camera (_in_view); door_model
    (leaves) frees the model it only checked for (6 meshes leaked at exit).
  - FOUR SMALL FIXES (owner 2026-12-19, later still; pictures only):
    - THE MOUTH at the Tower ("the join from the ramp to the corridor is messy"): corridor_set.gd _mouth - a dark
      casing round it (jambs 6 cm inside the corridor's width to 30 cm outside, a lintel; z0 - 0.06 .. z0 + 0.24) that
      takes in every raw end (cloth, dado, ceiling, the round wall's opening), and a brass threshold across the floor
      over the boards' end and the landing's curved edge. The boards under the landing cut back inside the casing (the
      landing ends at the mouth's side: they stuck out past it).
    - The wall's caption: NEON REVOLUTION.
    - THE DOOR'S LEAVES, OURS ("a frame and the interior. When they slide out, the interior section disappears"; "a
      black area around the double doors ... extend the door width"): no longer the model's (a panel and a strip each,
      5 cm short of the jambs) - door_model(leaves) makes each one slab from the middle into its jamb and up into the
      lintel (LEAF_W 1.04, the model's metres), the seam and the grooves drawn by its shader, clipped at the jambs.
      Test: --x=doork_N (the door held N% open).
  - THE OWNER'S WALK OF IT (2026-12-19, later), fixed - scripted pictures and timings only, no pad since:
    - "the door flips locations from the right to left" / "black, but then changes to pixel look ... keep it black
      on the main hall side": each face had its own leaf swinging towards one. Now ONE LEAF, the hall's: plain
      black, hinged at the hall's +x, opening into the hall. The holodeck's face shows the same black leaf shut (in
      the white brick), then the hall through it with the leaf swinging away. (HALL_LEAF / HOLO_LEAF: unused now.)
    - THE PERFORMANCE PASS (owner: "GPU is reporting 80% ... frequent dips to 100fps and lower" from the hall through
      the holodeck and the corridor to the drum). Measured at the owner's settings (3840 x 2160, GI 1, MSAA 2x) with
      `--x=gpums` (the GPU's time per view drawn) and `--x=route` (that walk, scripted; frames over 9.5 ms counted):
      | place | before | after |
      | the gallery | 5.4 ms | 4.2 |
      | the antechamber | 4.2 | 2.8 |
      | the landing's door | 4.85 | 4.5 |
      | the holodeck, the hall's door open | 6.1 | 2.65 |
      | the hall, its door open | 4.1 | 3.7 |
      | the route's slow frames | 36 of 1400 (worst 42 - 50 ms) | 2 - 3 (worst 16 - 33 ms over three runs, all at the step out into the corridor: the Tower and the arcade come back into the picture there - still open) |
      What it was: (1) every portal's second camera had the visitor's whole environment at the window's size - its
      own bounce-light (SDFGI) volumes and shadow maps made afresh each time a doorway came into view; now env_lit /
      env_dark (no bounce, no screen-space passes, no fog volume, ambient 0 - which also matches the direct view),
      0.75 of the size for lit places, drawn only while the doorway is on the screen (_in_view), and each warmed once
      at frames 8 - 12. (2) the holodeck's door stood open the whole time one was inside (the corridor drawn twice,
      always): it shuts behind one now. (3) the arcade and the Tower were drawn from everywhere in the corridor: now
      only while their doorways are on the screen (held 1.5 s; room7.gd asks room8.sees_tower), and never through
      the holodeck's door from inside. (4) the corridor's set: the fill lamps 3 -> 2 and 2 -> 1, three of four
      downlights without shadows, its surfaces without their occlusion maps (corridor_set.gd _surf), no screen-space
      reflections in this part of the museum (main.gd). The gallery's remaining cost is its surfaces and lamps at
      4K; the hall (5.3 ms) and the drum (3.4) were not touched.
      Tests for timing: gpums, route, spin, nodress / noarc / no7 / no6 / noshadow / nolamps / nofilm, seeall.
  - Tests (`--x=nointro,warp23,...`): halldoor (no warp), holohall, holoexit, fwd_A_B (walked forward), seq_A_B_N
    (frames saved to userdata\seq - slow: each is a full picture read back), corat_X_Z_YAW_PITCH, holopanelN (focused on section N; + holopanelback from the play side; +
    holodown steps the cursor), holosynthN, holoN (a game through the new load), holowalk (a click at 1500, walked
    back to the panel), holoquit (two clicks at 1700 / 1710), holomusic, holopause, holoback.
  - SEEN 2026-12-19: the panel's four sections; all six lightsynths linked with pictures on the screen (Neon
    1280 x 720, Trip-A-Tron / Colourspace 1280 x 868, the rest 1280 x 960); Gridrunner VR, Moose Life and Minotaur
    Rescue loaded through the panel's path; Gridrunner paused, walked back, the panel offering RESUME / END PROGRAM;
    two clicks ending Moose Life; nothing left running.
  - NOT TRIED: any of it with a pad (the focus, the slide, the click timing); TxK through the new path; the music
    heard; a lightsynth played from the pad; the sound of a lightsynth (Neon, Trip-A-Tron) in the room; frame rate
    with a synth on the screen. Its games keep the by-place-on-the-screen picture (reprojection is Goat Up's alone).

### History (the entries as they were written, in the old file's order; #### = the section they came from)
#### Now, as it stood before the back half was rebuilt (2026-12-18)
- Through the sliding door: a muted green grid on black, the door floating in it (a portal each way). A panel 4 m in:
  Minotaur Rescue VR (fills the view), Gridrunner 2018 VR, TxK PC's VR demo, Moose Life VR - the museum their headset,
  the look their head; the grid dims to a hint in play. L3 pauses Minotaur Arcade's engine (Y) or TxK (Start) to walk
  round the frozen world; A resumes; L3 again leaves.
- Tests: --x=warp23, holo0..3, holopause, holoturn, holoback, doorlook. The games from their Steam folders (section
  15 THE STEAM GAMES); TxK's copy made at its first use. Open: Moose Life's and TxK's play and pause with a pad; their sound.

#### GOAT UP IN THE DRUM, THE CORRIDOR, POLYBIUS'S ROOM, THE HOLODECK (2026-12-17, owner; a block-out - room7.gd, room8.gd, vr_game.gd) (part)
- THE HOLODECK: render layer 13 (HOLO_LAYER) - a grid of green lines on black below and above (1 m cells, fading to the
  horizon); the door stands alone in it, the corridor through it, the grid going on behind it. From the corridor the
  visitor's camera never draws that layer: a second camera does, shown in the open doorway (portal.gdshader, as Space
  Giraffe's room from the catwalk); inside, the camera draws only it, and the doorway shows the corridor by a camera of
  its own. 4 m in, A PANEL: the games as rows, the one looked at lit, A loads it; loaded, the panel hides, the pad is
  the game's, the look (right stick) the head, L3 / E leaves it.
  - Minotaur Rescue VR: our helper (build\mrvr\d3d9.dll); its picture fills the view. Scripted: its menu, 2,566
    pictures in 25 s.
  - Gridrunner 2018 VR: the same Minotaur Arcade copy as Goat Up (A picked), the museum its headset - its cylinder
    stands on the grid 5 m off, the grid seen through the game's black. Scripted: into play by itself (the pick's A
    presses start a game), ~80 pictures a second, 8.3 ms a frame.
  - TxK PC VR (linked 2026-12-17, owner: "link TxK's VR to the museum next"): the demo's VR exe
    (TxK-Stereo-Capture.exe) run alone on its bridge's simulated headset - no OpenXR runtime needed. THE COPY:
    `python -I tools/vrexhibit/prepare.py txk` runs Frogacuda's TxKLauncher --launch vr --data-dir
    Museum\vr\txk\txk_pc: it writes the patched copy, then stops at "no OpenXR runtime"; our helper goes beside it
    (the museum puts its newest there at each start). THE HELPER'S MUSEUM MODE (src/tempest/txkpc, TXKPC_EXHIBIT=port,
    TXKPC_VIEW=w,h,fov; the bridge's own TXK_CAPTURE_EYE_SIZE=WxH the eye's size): TxkEyePoses / TxkTrackingState
    hooked - the museum's head (its VIEW, now read by the shared link: src/exhibit.cpp View()) as both eyes' pose
    (the bridge's Pose: quaternion x y z w, metres); TxkCreateHmd hooked - the headset's view the museum camera's;
    after each TxkSubmit the left eye's picture (a staging copy of its viewport) goes over the link, then the museum's
    next tick is waited for; the pad the link's; the volume FMOD's master x the link's; the game's windows off the
    screen and the museum's window kept in front for its first minute; the museum gone, the game ends.
    In the holodeck its space's origin is the visitor's eye where they stood when it loaded, ahead where they looked;
    its black see-through (the grid stays). Scripted (--x=warp23,holo2,holoturn): linked at once, 1920 x 1080
    eye pictures, ~55 a second (the bridge's own 11 ms sleep per frame, and the read back); the title stands ahead in
    the holodeck; the look turned 34 degrees left and 14 up - its world stayed put (the head works). The museum 8.3 ms
    a frame. NOT TRIED: play (the pad - Start, the claw), its sound's level, the menu (Back) in the museum.
    ON THE STEAM DECK (owner 2026-12-21: "it will run with audio but the screen is black and I can't get control
    back. I did manage to quit it once and got a frame of display"): its helper's log - "the front: TxK-Stereo-
    Capture.exe 'Llamasoft TXK DK2 **DEMO**' (OVRAppWindow) took it - to the museum: given back". The Deck's
    compositor (gamescope) shows one window, the newest of the app's normal ones, whatever Windows' front is: TxK's
    own (black - it draws for the headset) took the screen, and the pad with it. exhibit_front.h UNDER WINE (every
    helper of ours, museum mode only): the game's top-level windows made tool windows, never topmost, made off every
    screen (Wine marks one covering the monitor full screen - gamescope then ranks it as a normal window); one that
    takes the front anyway hidden as well as handed back ("(Wine: the window hidden)", its rect and styles logged).
    Windows unchanged (here: linked, 569 pictures, its title in the holodeck). NOT SEEN ON THE DECK YET; if hidden,
    whether TxK still draws (DXVK presenting to an unmapped window) - its helper's log and vr_game's picture count say.
  - PAUSE TO WALK ROUND IT (owner 2026-12-17: "L3 should pause the game as is and let us walk around the image and
    look at it. Then pressing A will resume play from wherever we have set the view"): in play, L3 / E presses the
    game's OWN pause - Y for Minotaur Arcade's engine (Gridrunner, Goat Up; Moose Life the same: its text "PRESS 'Y'
    FOR PAUSE"), Start for TxK - and the pad is the visitor's again: they walk the holodeck, the game still drawing
    its frozen world from wherever they are; A (E) presses it again and play goes on from there (its space stays
    put: the head is simply elsewhere); L3 while paused leaves the game; walking out of the holodeck ends it.
    Minotaur Rescue VR (its view follows its ship) has no such pause: L3 leaves it. TRIED FIRST: Start (not the
    engine's pause - play went on) and a headset's pause told by our stand-in (the dashboard up, the input focus
    taken, ShouldApplicationPause): the engine polls the events but ignores them - taken out again.
    Scripted (--x=warp23,holo1,holopause: paused at 2600, walked 2.9 m aside, A at 3600; the game's own pictures
    saved at 2500 / 3100 / 3500 / 4000): at 3100 and 3500 the same frozen moment (the centipede still, the sparks
    stopped) seen from the side; at 4000 play going on. NOT TRIED: Moose Life's and TxK's pause in play (a scripted
    run doesn't get past their titles).
  - GRIDRUNNER CLOSER (owner 2026-12-17: "a little far back, let's bring it a lot closer on spawn"): its space now
    starts where the visitor stands when it loads, turned to where they look (as TxK and Moose Life), its floor 1.2 m
    up - the cylinder where the game puts it for a player in VR; it was 3 m beyond the panel. Seen: the cylinder fills
    the middle of the view, the ship near its foot.
  - THE GRID'S LOOK (owner 2026-12-17: "less vivid and glowing ... like the 90s holodeck, a little more muted"; "when
    a VR game is in play ... dim the grid ... around 90%"): a muted grey-green (0.2, 0.46, 0.27; was a vivid 0.15, 1,
    0.35 that bloomed), and at a tenth while a game is in play - then "really dim ... just a hint": 3% (fading with the game's light; Rescue, which fills the
    view, still takes it to nothing). Seen: the empty holodeck, and Gridrunner in play over the dimmed grid.
  - Akka Arrh, I, Robot: NO VR ON THE PC - their Steam builds (Project-A.exe, Project-I.exe) are OpenGL with no
    OpenVR / OpenXR in them, nothing VR in their strings or data. OFF THE PANEL (owner 2026-12-17).
  - Moose Life VR (owner 2026-12-17: "I forgot Moose Life and I believe that does have VR"): Steam 1342740, folder
    MLBeta01, MooselifeGL.exe - 64-bit OpenGL, Polybius's engine: OpenVR 1.8's interfaces (IVRSystem_021 /
    IVRCompositor_022 / IVRInput_007) and Polybius's launcher dialog (its template still says "Llamasoft - Polybius -
    DEBUG TEST": Normal / VR Mode / 3DTV / Play ARCADE mode / Start FullScreen), XINPUT1_4 imported. So no new helper:
    the 1.8 stand-in presses "VR Mode" and is its headset, our xinput1_4.dll its pad (as Polybius). The copy:
    `python -I tools/vrexhibit/prepare.py moose_life` -> Museum\vr\moose_life (001.larch, 800 MB, hard-linked).
    In the holodeck: vr_game.gd kind "moose", shown all round like TxK (its space where the visitor stood, its black
    see-through). Scripted (--x=warp23,holo3): linked in ~5 s, 1920 x 1080 at ~120 a second (under 1 ms a picture),
    its title ("SUPER MOOSE SHOOTER", two moose, its red-tiled floor) standing in the holodeck; the museum 8.3 ms a
    frame; the game closed with the museum. NOT TRIED: play (the pad), its sound.
- Tests: --x=warp21 (Goat Up's column), warp22 (the corridor), warp23 (the holodeck), warp24 (the arcade); goat
  (Goat Up starts in a scripted run), holo0 / holo1 / holo2 / holo3 (Rescue / Gridrunner / TxK / Moose Life loaded at frame 400), holopause, holoturn, holoback, doorlook.

## 14. THE HANDHELDS: THE POCKET PC, THE iPAD, THE VITA, THE INVENTORY (pocketpc.gd, ipad.gd, ipad_carry.gd, vita.gd, inventory.gd)

### Now
- 2026-12-18 (owner: "Pocket PC, iPad and Vita as a legacy of Llamasoft's handheld work"): all three lie on THE
  HANDHELDS' TABLE on the void's landing (room6.gd table_at 0 / 1 / 2), a caption before each; A looking at one
  picks it up, and it is carried from then on. Walking: Y the Pocket PC, RB the iPad, LB the Vita; L3 / E puts the
  one in the hands away; icons bottom right (inventory.gd ORDER pocketpc, ipad, vita).
- THE POCKET PC (new, pocketpc.gd): tomkranis's model at an iPAQ's size; a home screen of its own (Deflex, Hover
  Bovver 2, Gridrunner++; stick picks, A starts, X in a game comes back); only the game on the screen runs; in the
  pocket it goes on 60 s. GRIDRUNNER++ OPENS OUT: its sides slide out of the machine to 16:9 over 1.4 s once its
  pictures come. A small light of its own in the hands (the void is dark). Ports SCREEN_PORT + 52..54.
  FILLING THE VIEW, OPENED OUT (owner 2026-12-20: "when we zoom to maximum level, we lose the top of the screen in
  the crop. Let's fix that so max zoom is fullscreen"): the view was centred on the device and measured to its
  middle, but its screen sits above the middle and nearer; now (opened out) it is centred on the screen (pic) and
  measured to its face - the 16:9 screen exactly fills a 16:9 view (pocketpc.gd _hold_at view 2). Seen: logs\t4k
  ppc_before.png / ppc_after.png (--x=ppctake,ppcgame2,ppcview2).
- THE VITA: off the Tempest Zone altogether (its plinth gone; owner: "legally not tempest lol"); L3 now always
  pockets it (there is no putting it back).
- Tests: --x=warp14 with ppclook / ppctake / ppcgameN / ppcviewN / ppcstow / ppcback / ppclog, ipadup, ipadstow,
  vitalook, vitatake. Seen 2026-12-18: the home screen in the hands, Gridrunner++ running and opened out (330
  pictures). NOT TRIED: Deflex and Hover Bovver 2 on it, the Vita and the iPad picked up from the new table, any of
  it with a real pad. Open: the model's screen is 75 x 102 mm of an 84 mm body (as the model has it).
- THE SAME FOR ALL THREE (owner 2026-12-18: "make how we deal with the handhelds more consistent"): in the hands L3
  puts it away (the iPad's Y no longer does); walking, RB brings out the next one carried and LB the one before
  (inventory.gd step: on from the one last in the hands; none yet - RB the first, LB the last). Y walking no longer
  brings the Pocket PC (I on the keyboard still goes round). B on the Pocket PC's / iPad's home screen also puts it away.
- THE POCKET PC'S D-PAD (owner: "the dpad does not work on the menu"): its home screen read the stick as -1 .. 1, but
  the pad's axes come as -32767 .. 32767 - any drift held a pick and the d-pad's presses were never seen. Fixed.
- BIGGER ON THE TABLE (owner: "the models for our handhelds are tiny"): each lies there HAND_SCALE 2.5 times its
  size (room6.gd; the table 1 m across now); in the hands their own size. The iPad's easing keeps the scale.
- THE VITA "POSITIONED POORLY AGAIN AND TOO GREY" (owner): its fixes of 2026-12-18 (the picture in the model's
  opening, the darker materials) are all still in vita.gd; held on the landing (--x=warp14,vitatake) the picture sits
  in the opening and is not grey. NOT FOUND: a screenshot of what was seen is wanted.

### History (the entries as they were written, in the old file's order; #### = the section they came from)
#### Now, as it stood before the back half was rebuilt (2026-12-18)
- THE iPAD (ipad.gd: the MPR launcher's face on ipad_2.glb; our touchHLE, patch 0066; nine games, sound from the
  device): on Space Giraffe's side table; once picked up it is the visitor's (L3 / E, or B on its home screen: into
  the pocket; RB brings it out); X = home; R3 its views.
- THE VITA (vita.gd: TxK, txk.exe): on its plinth in the Tempest Zone; LB brings it out; L3 away (TxK closed).
- THE INVENTORY (inventory.gd): the icons in the corner.
- Tests: --x=ipadup, ipadstow, ipadviewN, ipadgameG, vitalook, vitapad, vitastow, vitaback, vitaviewN. Open: the
  phone page from a real phone; the iPad's Back menu and scores; Caverns of Minos, Five A Day, Super Ox Wars not run.

- SPIKE 4 (2026-12-16; works, the owner to play it with a real pad; not committed): THE iPAD.
  `ipad.bat [game id]` = a stand (src/museum/ipad_stand.*): the iPad on a table, the visitor walks.
  THE DEVICE (src/museum/ipad.gd, the part the hall reuses): ITS FACE IS THE MPR LAUNCHER'S iPAD (owner
  2026-12-16): res/minotaur/ipad_face.png = C:\Gridios\Launcher\assets\ipad.png (tools/minotaur/make_ipad_face.py;
  + ipad_sticker.png: the sticker's corner that lies over the screen, drawn over a game too) on ipad_2.glb widened
  x1.17 (the model is too narrow; so it is an iPad 2's 0.186 x 0.241 m). HOME SCREEN: the nine icons, names under
  them, a ring on the one picked (stick / d-pad), A starts it. THE GAME'S PICTURE lies IN THE SCREEN'S OWN
  RECTANGLE of that face (154, 176, 768 x 1024 points of 1.6 px), turned with the device for a landscape game
  (which way up = the picture's shape); only its colours are used (games leave odd alpha).
  X = HOME (owner: "our modify button"): the game's program closes, the home screen is back; a game that quits
  itself (its own Quit / B) goes home too. X no longer reaches a game (Gridrunner's X touch dropped: Y does it).
  THE LINK OUT OF OUR touchHLE: patch 0066 (src/exhibit.rs there), --exhibit=PORT: sends every picture it presents
  (the game's own rectangle, read back before the swap), takes the museum's pad as a VIRTUAL CONTROLLER (so every
  pad option of a game works as from the launcher; real pads ignored), window hidden, its files found beside its
  exe. SOUND FROM THE iPAD: as an exhibit touchHLE's OpenAL devices render into memory (ALC_SOFT_loopback, both
  places a device is opened: the game's own alcOpenDevice and the audio toolbox's) and the samples go with the
  pictures; ipad.gd plays them from a speaker at the device (3D: quieter further off, quiet in the pocket).
  Nothing comes out of touchHLE itself. PHONE AS TOUCHSCREEN: --touch-remote on for every game; the page's
  address comes down the link ("touch=http://..." where others send state) and the stand shows its QR CODE on a
  small display on the table (src/museum/qr.gd: our own maker, version 3 / M; its codes are the same, module for
  module, as third_party/qrcodegen's for two addresses).
  PICK UP / CARRY / PUT DOWN / PUT AWAY (the stand): on the table A = pick up; in the hands (the pad is the
  iPad's: home screen B = lower, in a game L3 = lower - the hall's way of putting a pad down - and the game goes
  on); lowered = carried at the side, walking: A = raise, B = put away (inventory), Y = put down where the visitor
  looks on a table; put away: Y = bring it out. A game goes on while carried or put away.
  SEEN (scripted presses, pictures, a recording of what is heard): the home screen, the ring moving, Goat Up /
  Minotaur Rescue / Deflex / Minotron / Goat Up 2 / Gridrunner started from it, X back to the home screen, lower,
  put away, bring out, put down elsewhere on the table, pick up again; the picture inside the glass both ways up;
  the QR display; Minotron's and Goat Up's sound in the recording without gaps. Goat Up 2's menu was silent in the
  recording (thought to be the game: not confirmed). Caverns of Minos, Five A Day, Super Ox Wars not run.
  A BUG FOUND AND FIXED: the A that picks the iPad up also started a game (the pad is the iPad's only once the
  buttons are let go).
  NOT DONE: a real pad (the owner's); the phone page itself not opened from a phone here; the Back menu
  (--launcher-menu) not wired; scores / achievements not recorded from the museum (no --record-scores); the dock's
  five icons are only a picture; the link's volume byte unused (the speaker's volume is the museum's); into the
  hall (main.gd) - the stand is its own scene; the Vita for TxK the same way (ps_vita.glb; txk.exe has the link).
- THE iOS ROOM, the plan (owner 2026-12-15, for later in the list): "literally just an iPad on a table". The nine
  Minotaur games play on an iPad MODEL: picked up, it goes into the visitor's inventory, to be pulled out anywhere
  and played in the hands. Controls: the STICK (these games are tuned for stick control already - touch was added
  late), and the real phone as its touchscreen as now (--touch-remote, port 8765). To build: a picture link out of
  our touchHLE (a new patch, sending frames as src/exhibit does - the main job), the held iPad (a screen on a
  model fixed to the view, turning for portrait / landscape games), an iOS game counting as one of the running
  games. Spike order: the picture link with one game on a flat test screen, the held iPad, then the table.
#### GRIDRUNNER REVOLUTION: THE HALL AND THE DRUM (2026-12-16, owner; a block-out - room7.gd, main.gd Zone REV) (part)
- (MOVED 2026-12-17 to Space Giraffe's room: "THE SOFA, THE SIDE TABLE, THE iPAD". The plinth stays, empty.)
- THE iPAD that was on it (spike 4 in a room: ipad.gd as the stand uses it): Gridrunner picked first. A (E, a click) facing it
  within 1.9 m: picked up - before the eyes, the pad the iPad's once the A that raised it is let go (home screen:
  stick / d-pad, A starts, B puts it down; in a game X = Home). L3 / E: back on the plinth (a game goes on, as a pad
  put down in the hall); its game closes when the part is left. Not yet: the QR display (phone as touchscreen), its
  Back menu.
- THE INVENTORY (owner 2026-12-17): once picked up off its plinth the iPad is carried (inventory.gd, main.gd's
  `inventory`). Y (I) in the hands: away - it disappears, and a small iPad (drawn: body, blue glass, 3 x 3 icons,
  home button; ~60 px high at 1080p) sits in the screen's bottom right corner. Y walking, anywhere: back in the hands
  there (coming up from below the view), the visitor standing still as at the plinth. L3 / E in the hands: on its
  plinth if taken there (within 2.2 m of it, in the drum's part), else away. Back on the plinth it is no longer
  carried (no icon; Y doesn't bring it; picking it up again does). A game goes on while it is away, unheard, as one
  put down (IPAD_KEEP, 60 s). Carried it hangs off main (room7 is hidden elsewhere) and is drawn on layer 1 as well
  as ROOM_LAYER (the catwalk's view drops that one). Y cycles: each item in turn, then empty hands - the Vita for TxK
  will be the second (owner: "Ipad, vita, empty"). Y is not the iPad games' any more (ipad.gd KEPT); Gridrunner's
  middle touch is B in the museum (Y in the launcher). Per walk: not saved.
- THE VITA (owner 2026-12-17: "add the Vita for TxK to the Y cycle"): vita.gd, a node of main's (main.gd `vita`).
  It lies on the round table by the Jaguar (room4.gd round_at), screen up, between the cartridges' places; looked at
  (within 9 degrees, 2.2 m) A / E / a click picks it up and TxK starts on it (tempest/txk.exe --exhibit=SCREEN_PORT +
  70: pictures in ~4 s, 1440 x 816, one a tick). The picture: a quad of the Vita's 960:544 over the glass, 0.4 mm
  above the face (the body's front reaches y 0.0172 over the screen - at 0.0171 it covered the picture's top). In
  the hands: Y away (the inventory: inventory.gd ORDER keeps iPad, Vita, empty whichever was picked up first; its icon
  a small Vita, landscape), L3 / E on its table if within 2.2 m of it, else away; R3 / Tab its VIEWS - Held (0.26 m,
  tilted 10 degrees), Closer (0.19 m, higher), Filling the view (the whole Vita the view's width). Held it is BIG (3)
  times its size and 3 times as far off - the same to the eye - so Filling the view (~7 cm) stays outside the
  camera's near plane (0.1 m). The pad is TxK's but for Y and the sticks' clicks (KEPT). Its game goes on, unheard,
  KEEP (60 s) after it is put down or away, then closes; taken out again it starts again. Not saved per walk.
  Found on the way: an exhibit is made awake (asleep = false), so wake() started nothing - the Vita's starts asleep;
  main.gd's _hide_hall_now hid every node of main's outside the hall but the rooms - the Vita is one of the rooms
  there now; the iPad's ports (47860 + launches % 16) reached 47875, T2K's - now % 12 (ipad.gd PORTS).
  Tests: --x=vitatake (picked up at 300), vitastow (away at 1500), vitaback (out at 1800), vitaviewN (R3 N times at
  1200), vitalook (stood by its table looking at it at 120, A through the aim at 700), vitalog (every 300 frames;
  the game's own picture at 1200: <userdata>\vita_1200.png). Not done: the pad (the owner's); TxK's sound from the
  Vita (txk.exe plays its own - the exhibit's volume: 1 in the hands, 0 away); TxK past its title.
- ITS VIEWS (owner 2026-12-17): R3 / Tab in the hands - Held (as it was: 0.34 m, tilted 8 degrees), Closer (0.27 m,
  a little higher, 4 degrees), Filling the view (straight on, the whole iPad the view's height: 0.17 m at the 72
  degree view). Turned for a landscape game each comes tighter: Held 14% nearer, Closer 0.235 m, Filling the view by
  its short side (0.13 m). room7.gd _hold_at().
#### THE OWNER'S FIRST WALK OF ALL THE TEMPESTS (2026-12-17) - changed (part)
- THE VITA ("TxK ... was not able to read pads"): main.gd's _wall_pad gave a game the pad only while a room said it
  was busy - the Vita was not among them, so TxK got an empty pad (and Back opened the museum's menu: _pad_ours).
  Now in the hands the pad is TxK's but for L3 (away - into the inventory) and R3 (the views): Y and Back are its
  (Back: txk.exe's menu). Put away, TxK is closed at once (no 60 s); taken out, it starts again. WALKING: LB = the
  Vita, RB = the iPad into the hands (inventory.take); Y no longer goes round them (the I key still does). The
  iPad in the hands: Y puts it away (no longer brings the Vita out next).
  Checked: --x=vitalook,vitapad,vitalog (A through _wall_pad from frame 1000: TxK from its title into level 1);
  vitalook,vitastow,vitaback (away at 1500: closed; out at 1800: started again, pictures from ~2 s).

## 16. THE OVERHAUL: THE LOOK, THE KIT, THE MENU (look.gd, ui.gd, museum_menu.gd; branch museum-overhaul)

### THE PICTURE IN PLAY IS CLEAN (2026-12-24)
- Owner: the room's lights marked the screens of the hall and the second room. The screens were always unshaded; the
  marks are LIGHT IN THE AIR: the haze (volumetric fog) lit by each screen's own room lamp - a cloudy hot spot, black
  lifted to grey - and the drawn shafts laid over it. Tried first: every screen without it, always - "uncanny", they
  no longer sat in the room. So: hazy as the walls until played, "the haze fade away ... when we start playing".
- main.gd _clean_play: the played screen's material gets a next_pass (screen_clean.gdshader), the same picture without
  fog, drawn after the shafts and the dust, faded in over 1.2 s and out again as the pad is put down; gone at 0. The
  picture's own code is shared: screen_picture.gdshaderinc (a new uniform there: a line in CLEAN_COPIES too).
- Tests: --play=N with --x=cleanplay (prints), cleandrop (the pad put down at frame 240), noclean (as it was).

### LEAVING A GAME (2026-12-24)
Jeff Minter lost runs (Llamatron, T3K, Space Horse) to the left stick clicking in under a vigorous push. The owner:
hold Back is the default; L3 and L3 twice are options (Options > Controls > Leave a game). main.gd _leave_step decides
it once a frame for every game, seat and handheld; a room is told (put_down / left_click), it never reads L3.
- Back held 1 s leaves (0.6 was too quick: owner) (its glyph fills); the game hears Back only when it is let go sooner, as a 0.12 s press.
- In a seat a tap of Back is the museum's menu, a hold gets up. Walking, the menu comes at once.
- The holodeck: L3 still pauses / walks about; Back held closes. Polybius: below.
- An article closes with B (L3 and the hold too). The keyboard's E is as it was.
- HOW LONG, BY PLACE (owner 2026-12-26; main.gd _leave_hold, fixed as Back goes down): the Panopticon 0.4 s (in the box,
  a face played or not: room2.gd quick_leave); inside Polybius 4 s (haunt.gd PULL_HOLD); everywhere else 1 s.
- POLYBIUS, THE NEW WAY OUT (owner 2026-12-26: "a long held back, like 4 seconds with the wobble to exit"): inside or
  paused, Back held 4 s - whatever way out the visitor chose - "POLYBIUS HAS YOU", the picture's sides warping more the
  longer it is held (haunt.gd _pull: Ui.leave_k), let go: nothing; to the end: sucked out, played on at the cabinet.
  L3 is its pause and out of it again (A too). The seven presses are the keyboard's E alone now.
- THE ARCADE'S CABINETS HEARD NEITHER (found 2026-12-26: the owner's Akka Arrh "held back did not work", Polybius "L3
  didn't pause/freelook and back holds did nothing"): room8.gd pad_back began "if not inside: return" - `inside` is the
  holodeck, not the arcade - since the hold-Back change. A cabinet is asked first now. leave_check.gd covers it.
- Tests: --x=prompts,leavecheck (leave_check.gd: in the smoke run as museum/leave); leavecheck,leavehold / leavecard:
  pictures of the prompt and the card.

### Now
THE MUSEUM IN VR (2026-12-23; first a trial of the hall, then every room - owner: "let's add this for the full museum and
we'll bugfix from our users"): vr.gd (its head says how it works), started by the launcher (kMuseumVr) or museum_vr.bat:
Godot's --xr-mode on + --x=vr. The flat museum makes none of it. NEVER RUN IN A HEADSET: OpenXR's own part (the
session, the floor, recentring, its rate, the controllers' bindings - Godot's default action map) is untested.
- main.gd's camera stays as one eye in the middle, not drawn from; the origin is moved so the head is where it belongs.
  Rooms ask main.view_size() / look_cam() / hold_frame() / to_page() / joypads(), never the window or the camera itself:
  NEW ROOM CODE TOO.
- Who has the view: vr.gd _who, in the order of main.gd _target_pose. A NEW SEAT OR VIEW THERE NEEDS A LINE HERE (a
  change of it is a blink; without it the view slides).
- A doorway drawn by a second camera needs vr.window() after its camera is set, and `view_r` in its shader (VIEW_INDEX).
- Reflections worked out in a shader need each eye's place: INV_VIEW_MATRIX * vec4(EYE_OFFSET, 1.0), not
  CAMERA_POSITION_WORLD (one place for both: painted on the floor).
- The VR games (vr_game.gd by_direction): one eye's picture, 1600 x 1600 and 110 degrees, put back by direction where the
  head was; Goat Up on its tower's cylinder (real depth). Minotaur Rescue VR sends no head: a great picture ahead.
- Left out: the way in (Continue is offered in the hall instead), Polybius's pull out of its cabinet (it stays on it).
- Measured, two views of 1920 x 2160, High, RTX 5070 Ti: 1.4 - 6.3 ms of the card in every room (90 Hz: 11.1).
- Tests without a headset (--xr-mode on, --x=vrsim): vrtour the hall + menus (the smoke run's museum/vr), vrtour2 every
  warp, vrtour3 seats / handhelds / the hall's door, vrtour4 and 5 the VR games (Steam running); vrcheck the sums.
- project.godot turns off Godot's own "no OpenXR" box; vr.gd says it (missing).
- THE FIRST REPORT (2026-12-27; Quest 3, Steam Link, SteamVR running): "No VR headset was found", and TxK PC VR "in a 2D
  window only". LIKELY, NOT CONFIRMED (no log yet): Windows names one OpenXR runtime for the whole PC; Steam Link's
  headset is SteamVR's alone, so with Meta's (or none) named no OpenXR program finds it. The exported museum.exe does
  start OpenXR and does take XR_RUNTIME_JSON (checked). Now src/vr_runtime.*: the launcher gives the museum in VR and
  TxK's PC beta VR SteamVR's runtime (XR_RUNTIME_JSON, for that program only) when SteamVR runs, or the PC names none;
  a player's own is left. launcher.log says it: "VR runtime: the PC names ...; SteamVR ... -> ...".
  Found with it: the Tempest launcher's second start of TxK with sRGB (SteamVR refuses its colour format:
  docs/tempest/NOTES.md, the PSVR2) had not come over with the fold - now ttiles::VrColourRefused; and the holodeck's
  first TxK (vr_game.gd _make_txk) counted on no headset being there - now it is told of none.
  Tests: LAUNCHER_FAKE_STEAMVR=<a folder with a steamxr_win64.json>, --autostart=museum-vr, --autostart=txk/vr,
  LAUNCHER_TEST_VR_RETRY_ON.
- THE SECOND REPORT (2026-12-27, the same player on 1.0.1 or later, with logs): the museum finds the headset, one can
  walk and play; TxK in the holodeck "does not present as a stereographic 3D image"; TxK from the flat museum is flat.
  - The first report's cause confirmed as far as a log can: their TxK openxr.log names VirtualDesktopXR ("No headset
    system available") - the PC's runtime was not SteamVR's.
  - THE HOLODECK'S GAMES NEVER HAD THEIR HEADSET LOOK: room8.setup asked `main.vr != null`, but the rooms are made
    (_build_screens) before main makes `vr` - so by_direction() was never called and all four (Gridrunner, TxK, Moose
    Life, Rescue VR) were laid by their place on each eye's view, whose sides are uneven the opposite way round in the
    two eyes: nothing to fuse. A ROOM'S setup() ASKS main.headset(); main.vr is for what runs each frame. The tour's
    pictures had shown it all along (a look at them needs: one whole picture an eye, moved outwards a little).
  - BOTH EYES (TxK): it draws two; the helper sent the left to both. Now in a headset each is drawn from its own place
    (TXKPC_EYES = metres apart, vr.gd eyes_apart()), sent side by side with the head they were drawn for (the state),
    the shader's `eyes` = 2 takes each eye's half. 20 MB a picture: sent by the link's own thread (SendLater, now with a
    state) - 10 ms a frame on the game's thread -> 1.8. Measured: 3 - 9 m away for 64 mm eyes. --x=oneeye: the old way.
    The others (src/vrexhibit) still give one eye's picture: right, but with no depth of their own.
  - TxK from the flat museum is flat by design; the launcher's own version PC BETA VR is the one for a headset.
  - Test: --xr-mode on, --x=nointro,vrsim,vrtour6,vrsave (TxK alone, no Steam).
- WHY (owner 2026-12-17): "it looks like a 90s videogame and not a real space ... global illumination, better
  materials ... lighting especially is key ... a degree under photoreal". Stages: PLAN.md.
- GLOBAL ILLUMINATION: SDFGI (the rooms are made in code at run time: nothing can be baked), 0.1 m cells, 3 cascades
  (High) or 4 + SSIL (Ultra). Measured at 4K on the owner's PC, the bedroom: before 1.8 ms GPU; Low 1.4, High 4.1,
  Ultra 5.0, High + FSR 2 at 67% 3.1. The hall 5.6, the second room 5.1, the catwalk 5.4 - all still 120 fps.
  A lamp without shadows lights the next room through the wall once light bounces: new lamps are Look.omni / spot
  (shadows on). Tone curve: Filmic kept (AgX desaturated the Tempest signs); --x=agx tries it.
- THE KIT (look.gd): surface(name, tint, metres, world) = a real surface from Museum\materials\<name> laid by the
  metre (triplanar: boxes have no UVs); paint(), glow(); box(), trim() (skirting), frame() (a door's architrave);
  omni(), spot(); model() / prop() (Museum\models, Poly Haven's under ph\); meshes(); cushion() (a pillow);
  picture() (one of Museum\'s own pictures), decal() (a picture laid over the surfaces under it - give those surfaces
  a layer of their own as its mask), tube() / tube_into() (a round tube along a path: neon, cables) - 2026-12-19.
- OUT OF ORDER (owner 2026-12-20: "a stock replacement asset - like in a museum a red rope attached to small
  decorative pillars and a sign in front saying Out of Order"): a game the visitor hasn't bought (Steam) or brought
  (Game Files) - have.gd asks the launcher (llamasoft.exe --list-tiles: a tile's status) once, at the start; ready(tile
  [, edition]). Where nothing at a spot can play: out_of_order.gd make() - brass posts, a velvet rope, the sign
  (tools/museum/plaques.py SIGNS -> Museum\art\plaques\ooo_<name>.png: the key art's band; Steam: "Give Jeff money,
  buy this game on Steam now!"; Game Files: what to bring) - looked at from near: {A} its Steam page (steam:// if
  Steam is installed, else the web page) or the Game Files folder (made if missing). Where some still play: the
  picker greys the missing one and A on it opens its page (the TV's, the holodeck's rows - holo_panel "buy" rows -, a
  lightsynth panel's tab). Exhibit.absent: never woken.
  Places: the Tempest Zone's stations (t3k, t4k: rope), the Jaguar (t2k jaguar edition: its cartridges still play),
  the TV in Space Giraffe's room (sg + grrev: rope only when both are missing), Goat Up VR (gr2018: an arc of posts
  round the tower), the arcade (akka_arrh, i_robot, polybius: a rope each, no attract film), the holodeck (gr2018,
  moose_life; vlm, vlm2, neon greyed), the tunnel (vlm2 missing: the VLM on the walls; both: plain dim walls -
  tunnel_wall.gdshader plain - and a sign at the mouth, no rope), the Vita (txk vita edition: its prompt), Neon's
  cloud (neon). Tests: --x=without_<tile> / without_steam / without_byo / without_all, atclosedN / atclosed_<name>.
- THE FILES (git-ignored, under Museum\): materials\ by `python -I tools/museum/get_materials.py` (36 CC0 sets from
  ambientCG and Poly Haven; --sheet F = a contact sheet); models\ph\ by `python -I tools/museum/get_models.py [id]`
  (Poly Haven glTF); cloth by Blender: tools/museum/cloth.py (a sheet dropped over boxes or a model, --pin edges,
  --thick for a duvet; --over-height H, --turn DEG, --preview F.png) - the bedroom's duvet, the arcade's dust
  sheets (tools/museum/arcade_sheets.py). Decals (Museum\decals: ambientCG's, opacity as alpha) by get_materials.py.
- TEXT TO READ (reader.gd, 2026-12-20): any article or text hung in a room is given to main.reader.add() - A reads it
  close (a free eye in a cone before it, the page's light raised); room2.gd _press shows how (THE PLAZA's notes).
- THE BOOT SPLASH (2026-12-20; owner: "when the museum boots we get a Godot splash. Can we make it our key art?"):
  src/museum/splash.png, the key art's flag (our llama over LLAMASOFT MUSEUM, the scanlined orange field) at 1920 x
  1080 - two thirds of the flag's size, its scanlines too (owner: "a third smaller ... with scanlines scaled down as
  well": drawn 3x over, boxed down 3:1), made by tools/steam_art.py (in git: Godot reads it at boot); project.godot application/boot_splash: the image,
  the field's colour round it on other shapes of screen (kept in aspect, filtered).
- THE UI KIT (ui.gd): Inter (res/museum/fonts, OFL) as every Label's and Label3D's font; the accent orange; glyph()
  = a pad button drawn - since 2026-12-20 SOLID (a light disc, the letter / PlayStation shape cut in dark; the sticks
  a disc with a cap ring and L / R, the d-pad a cross, LB / LT / L3 / BACK ... solid pills); keycap() a key the same
  way; line() a line with buttons in it ("{A} Play it"); hints() (the panels' rows: the new glyphs too).
- THE PROMPTS (prompt_stack.gd, 2026-12-20; owner: "clean button prompt icons displayed stacked on the bottom left
  side of the screen. A to play, X to edit etc ... reminiscent of modern Zelda titles ... consistent, elegant and
  minimal ... any time there is a text button prompt onscreen"; asked: filled discs, a title above the stack, keys
  for the last device used, the panels keeping their own rows restyled). main.prompt is the stack; a room's `prompt`
  string is LINES ("\n" between): a line with no button first = the TITLE (what is here, or what is happening -
  "is starting..."); "{A} Play it" = a ROW (its buttons, then its words - the first letter made a capital); a plain
  line after the rows = a NOTE (quieter). Buttons: {A} {B} {X} {Y} {LB} {RB} {LT} {RT} {L3} {R3} {BACK} {START}
  {DPAD} {STICK} {RSTICK}; twice = written twice ("{L3}{L3} End it"); the keyboard's key (ui.gd KEYS: A / B / L3 = E,
  X = F, R3 = Tab, BACK = Backspace, LT / RT = C / Space ...) or one named: "{A:Space}". The keys show while a key or
  the mouse was used last (prompt_stack._input sets Ui.keyboard; a pad's button / stick back to glyphs; Ui.ps: a
  PlayStation pad's shapes). main._say's notice = the title for a moment, the rows kept. A new set of buttons fades
  in (0.18 s, a slide); the same buttons with new words change in place. (Owner, the same day: "remove the shadow
  around the buttons and make the buttons 35% smaller and slightly more towards the bottom right corner ...
  unobtrusive": 0.65 the size, 80 px in and 38 px up at 1080p, no corner shading or ring behind a glyph - the words a
  thin dark edge only.) Captions in capitals become titles by main._nice_title
  ("GRIDRUNNER  (VIC-20)" -> "Gridrunner (VIC-20)"; VLM, VR, roman numerals kept). The lightsynths' panel hidden:
  its "how to get it back" rows are the stack's (zone_panel.hidden_prompt). Not changed: the stands' own test
  windows (takeover_stand, vr_stand, ipad_stand), the panels' and the menu's own rows (restyled glyphs only).
  Tests: --x=prompts (scripted runs make the walk's prompts - no pad), keys (the keyboard's), psglyphs,
  printprompt (the text every 60 frames); pictures logs\prompts.
- NO START THROUGH STEAM ON A PC EITHER (2026-12-22; owner, the PC, the museum started from Steam: asking for Space
  Giraffe brought up "a SteamOS window ... launching SG. It never started"): Steam's console_log had the launch waiting
  at ShowInterstitials - its own launch screen over the museum - while the game was up and linked behind it
  (sg_helper.log: connected in 0.5 s). Space Giraffe, Revolution and Tempest 4000 (the three that still went by
  steam://rungameid on a PC) now start from their exes there as on the Deck (exhibit.gd steam_exe; SteamAppId set;
  T4K's Win10 build), without the Deck's extras (its picture's size, Wine's settings, its own saves). Their helper logs
  now come to the exhibit's folder on a PC too. The VR games and the arcade's already started so. Run here from a
  terminal: all three up and pictured (--x=warp16,sg / warp16,grr / warp19,t4k,t4kgo), Steam's log showing the
  process alone, no launch. NOT tried with the museum started from Steam or Big Picture. --x=steamstart: as before.
- A PROTON MACHINE THAT IS NO DECK (2026-12-30; a player's SteamOS mini PC: Tempest 4000 heard, its screen black; fine
  from the launcher, T2K and T3K fine): a station plays (its views, its sound) only once a picture has come, so
  pictures came and were black - WHY IS NOT KNOWN, and not seen here (the PC way under T4K_TEST_WINE=1 +
  MUSEUM_TEST_WINE=1, 1920 x 1080, also MUSEUM_TEST_SNDBUF=212992: pictured). It went the PC way there (the Win10 build
  handing over to the Win7-8 one, no size told). Now have.gd `proton` (the Deck, or any Proton: SteamGames.wine();
  --x=proton) gives T4K, Space Giraffe and Revolution the Deck's start and 1280 x 720. T4K's helper.log says how much
  of its picture is lit ("ALL BLACK"), and a picture that couldn't be read.
- THE STRANGER'S PASS (2026-12-22, owner, after a review of what a newcomer would stumble on):
  - L3'S WORDS: "{L3} Close" out of anything that is a game (even where one press only steps away and the game runs on
    a while), "{L3} Leave" out of a place (a chair, the desk, the Panopticon's box, the mower); the handhelds keep "In
    your pocket", a paused VR game "{L3} Pause" then "{L3}{L3} Close". Sentences taken out of the prompts.
  - LOOK UP / DOWN: the usual way on a fresh install (invert_pad false; a saved setting is kept).
  - THE SPACES' TITLES, the same on the warps and the boards (museum_menu.gd WARPS, docs/museum/BOARDS.md): THE BIRTH OF
    LLAMASOFT, YAK GOES TO PERU, 16 BIT EVOLUTION, TEMPEST ZONE, VLM2 TUNNEL (warp only), IN YOUR HANDS, COMFY COUCH
    YEARS, SPACE HATS 4 ALL, LOST ARCADE, THE VR HOLODECK. Ten warps; a warp says its title.
  - THE CONTROLS CARD (controls_card.gd, backdrop.gdshader): once, on a fresh save (the settings' view/controls_seen),
    when the visitor first stands in the hall - the hall blurred, the museum's own buttons large, A (B, Start, a key)
    and on. No walking lesson. Again: Options > Controls > Museum controls. Not in scripted runs; --x=controlscard
    shows it. The first start's card test waits for it.
  - A GAME'S DOCUMENTS (2026-12-23; the trial of three liked: "Let's add for everything we have"): a row of small
    pages under the panel's band, "3 / 7" over it - left / right picks, A opens. A scan opens in doc_view.gd (LB / RB
    pages, LT / RT zoom, the stick moves it, B back); an article's words open in the card (about.gd: "# " a chapter,
    "## " a small heading, "- " a bullet). 146 documents under 65 games, 139 MB: manuals, instruction sheets, inlays,
    all fifteen printed Nature of the Beast newsletters we have (the 86-page set cut into its issues), Jeff Minter's
    notes, diaries, histories and blog.
    documents.tsv is the list (a document of several games is listed under each and kept once; ship = yes for all) and
    documents.py makes Museum\documents from it in half a minute (needs Pillow + pypdfium2; UnRAR or 7-Zip for the
    .cbr ones). It takes pictures, .zip members, .cbr, PDFs (scanned at their own size, typed drawn 1600 wide; some
    pages, a turn), web pages (the article alone), text (its lines joined back into paragraphs).
    Left out: other scans of the same sheet, the French / German / Dutch pages of Llamazap's manual, the parts of the
    Jaguar CD's and the Nuon players' manuals that are not about the VLM, install and licence pages.
    None held for: Akka Arrh, I, Robot, Moose Life, Tempest 4000, T2500, Neon Rev. Soft scans: Tempest 2000's and
    Defender 2000's (600 wide; archive.org has better, REPORT.md), Matrix's HesWare one, Atari 8-bit Gridrunner's.
    {Y} "About it" is now also where a game is PICKED: the bedroom's disk box, the living room's screen, the iPad's
    and the Pocket PC's home screens (main.gd _about_in_hand; their pad is still till the panel's button is let go:
    _quiet_pad), and at the Vita's table. Neon's (the whole void) only while no handheld is carried: Y is theirs.
    No spot in the museum: Colourspace (8-bit; listed under the ST's too), Psychedelia (under Batalyx), Minotaur Rescue
    VR, 3D Labyrinth, The Jeff Minter Story (theirs are listed under others as well, but for a few).
    Tests: --x=prompts,about_<tile>,keys_Right_E_PageDown; diskbox (warp6), tvmenu (warp16), ppctake, ipadup (warp14).
    A release takes them all (owner 2026-12-23: "include all scans regardless of origin").
  - ABOUT A GAME (about.gd): where a game is offered - a hall screen's mark, the lawn, the Panopticon, the Jaguar and
    its cartridges, the T3K / T4K stations, the tunnel's walls, Goat Up, the arcade's three - the prompt has "{Y} About
    it": the tile's text as the launcher's List view shows it (docs/games; a play folder's games\), on a portrait card
    in the Collection's colours; the stick scrolls, Y / B / L3 closes. A room says which tile by its `about`
    (main.gd _about_tile; a version's id to its tile: have.gd tile_of). There the handhelds are put by: their icons
    hidden, LB / RB / Y not theirs. Its buttons are the GAME's: always pad glyphs. Tests: --x=about_<tile>[,aboutdown].
    Not there: Space Giraffe's TV (two games on one spot), the bedroom's disks, the holodeck's panel, the handhelds.
  - THE HANDHELDS' ICONS (inventory.gd): "{LB}{RB} {Y}" small and dim over them ({Y} alone with one carried).
- LOOK SPEED, FIELD OF VIEW, CREDITS (2026-12-23): Options > Controls has the pad's and the mouse's look speed (30 - 250 %,
  controls/look_pad, look_mouse) and the field of view (56 - 92 degrees upright, 72 as built; view/fov). The view is the
  walk's alone: main.gd eases back to 72 while a game or a seat has the pad (the seats are framed for it). None of the
  three in VR. Credits (between Options and Quit) reads the launcher's credits.txt; stick, arrows or the wheel scroll it.
- THE MENU (museum_menu.gd, drawn by hand): a column down the left; Resume, Warp (WARPS: one per major area, eleven),
  Options (Display: mode, size, vsync, frame limit Off / 30 .. 240; Graphics: Quality Low / Medium / High / Ultra /
  Custom, GI, shadows, AO, glow, reflections, haze, AA, upscaling Off / FSR 1 / FSR 2, 3D resolution; Controls;
  Sound: master volume - Godot's bus and every exhibit's tick; Interface: text size, prompts, stats), Quit. Test
  areas only with --x=stands. main.gd apply_graphics(g) takes the items; set_effects(N) = a preset (tests).
- TESTS: --x=menu, menu_graphics (a page), effects0..3, fsr2_67, pitch_DEG, coords (the bedroom's corners, for
  view_...), nogi, agx. The scripted runner used: parse-check EVERY script first (one broken script hung a run).
- OPEN: the museum has no smoke check; old rooms keep their unshadowed lamps (leaks to watch for as each is redone);
  the prompts still plain text; FSR 2 on CRT patterns unjudged; the menu's Credits page.

- COME BACK WHERE YOU LEFT (owner 2026-12-23: "a good feature"; come_back.gd): the place the visitor stands in is kept
  in <userdata>/museum/last_place.cfg (as a new part of the museum is reached, every 20 s of walking, at the end) and
  offered at the way in: "Press any button   {X} Continue in the Tempest Zone" (F on the keyboard). The exact spot and
  look; a spot one can no longer stand in gives its room's warp; from a seat or a game, the last step before it. Nothing
  is offered within 5 m of where the way in ends. Found with it: the prompts' layer lay UNDER the way in's picture, so
  "Press any button" had never been seen - the prompts have a layer of their own now (6; the labyrinth's are 4 and 5).
  Tests: --x=labwait (labcontinue: X at frame 400); come_back.gd check() in the smoke walk. Not tried with a pad.
- THE GUIDE BOOK (owner 2026-12-23: "a museum guide book where we could stamp games we've played ... each room had it's
  own page"; guide_book.gd): Start (G) on the walk. LB / RB (or left / right) turn, A goes to the page's room, B / Start
  closes. Ten pages, titled as the room boards are; 70 games. Left: the room's games. Right: its floor plan, each game's
  icon at its place, "you are here".
  - A STAMP (our llama on a red disc) after 10 s in the visitor's hands with the game's pictures coming (playing_now,
    tick), or one start from the launcher (its settings' played_<id>, read as the book opens). A new one comes down as
    its page is shown. 3D Labyrinth: the way in walked, not skipped. The launcher does not say which version it
    started, so gr2018 stamps Goat Up VR and Gridrunner VR both, and txk both the Vita's and the holodeck's.
    Psychedelia and Syncro II: their faces of the Panopticon (Psychedelia on the holodeck's great screen too).
  - Kept in <userdata>/guide_book.cfg, one for the PC and the Deck; each write takes in what is in the file first.
  - A game not on this machine is grey, "Not installed", and out of the count.
  - THE PLANS are the museum's own floor (_allowed): --x=nointro,aside,guidebake --quit-after=90 writes guide_maps.gd
    (about 20 s). Again after a room's shape changes.
  - Tests: --x=guide_N (page N open at frame 200), stamps_<key>; guide_check.gd (--x=guidecheck, and in the smoke
    walk): each way of playing gives the right stamp, each game is on its plan, each page's warp leads to its room.

## 15. THE SPIKES THAT BECAME ROOMS (their stands still run: vr.bat, holodeck.bat)

### Now
- The spikes worked out how each kind of exhibit is done; each is now in a room (2 the VLM -> the Tempest Zone, 3
  Neon -> the void, 4 the iPad -> the handhelds, 5 the VR tower -> the drum, 6 the holodeck -> the holodeck, 7 the
  haunted cabinet -> the arcade). Their stands still run as test areas (the menu; vr.bat, holodeck.bat,
  vlm_depth.bat, neon_cloud.bat, ipad.bat). Polybius's VR version waits for a real headset (holodeck.bat --vr).
- THE MUSEUM IN A PLAY FOLDER (owner 2026-12-20: "The Collection is primary and the Museum is secondary, attached to
  the games and files we have available via the collection"; "All users need to do is fill the Game Files folder"):
  tools/museum/export.ps1 exports src\museum (export_presets.cfg "Windows Desktop", the project packed in) to
  build\museum\museum.exe; tools/package_collection.ps1 -Edition museum puts it in the play folder's museum\, with
  museum\files = Museum\ hard-linked (less vr\ and shots\) + the res\ files it reads, and musicbox.exe beside the
  launcher. paths.gd is the one place that knows both layouts (its header has the table); 106 sites in 28 scripts
  ask it. Runtime-made files (TxK's copy) go to userdata\museum\vr, kept by a refresh. have.gd asks the launcher by
  its play-folder name (LlamasoftMuseum.exe: before, every Steam / bring-your-own game would have shown its rope).
  Steam is found where the registry's SteamPath says (steam_games.gd libraries(): the rooms, the music box's --steam,
  the store link). The Visual C++ runtime goes beside touchHLE, the Tempest programs and Neon (both editions).
  Checked from a scratch play folder: the hall (live retro8, films, models), the bedroom's ST (disk 0 played), the
  Jaguar (Tempest 2000 played from library\), the VLM2 tunnel (Tempest 3000's music), Neon in the void, Akka Arrh
  from Steam, the launcher's "Walk the museum"; nothing written into the repo.
  ONE FOLDER (owner 2026-12-20: the museum "should be a subfolder of LlamasoftMuseumCollection - it's part of it, I
  want the install to be clean and self contained"): both editions are C:\JohnGames\LlamasoftMuseumCollection; the
  museum edition adds museum\, vrexhibit\ and musicbox.exe, a Collection-only refresh takes them out (saves kept).
  THE TEMPEST MUSIC IS MADE ON THE PLAYER'S PC (never packaged - a game file's): tempest_music.gd at the start, once,
  through musicbox (--album=t3k, new --gain / --float): Tempest 3000's track 1 at x0.0008 for the Zone's VLM2, track
  18 for the tunnel - into userdata\museum\audio\t3k (the same bytes' level as t3k_music.py's: peaks 0.000749,
  0.6107; under a second each). Tempest 2000's tunes need no copy: the Zone plays them from the cartridge through the
  music box. Checked from a fresh scratch folder: both made at the first start, the tunnel and the Zone ran.
  THE STEAM DECK (owner 2026-12-20, from the play folder: a black first start; 35 fps in the hall at High, 70 at Low /
  720 / 65 %; playing Gridrunner 35): (1) FULLSCREEN BY DEFAULT (museum_menu.gd: the first start was a 1920 x 1080
  window on the Deck's 1280 x 800 - black). (2) ITS OWN SETTINGS, museum_settings_deck.cfg (SteamDeck=1, Steam's own
  note to its games; --x=deck in tests): the play folder is shared with a PC by Syncthing. Its first start: Low at 65 %
  3D resolution and (3) GAME PICTURE "Smoothest" (Controls; Exhibit.play_wait false): a played game's picture taken
  as it comes, a museum frame behind, never waited for - the wait for the same-frame picture held each museum frame up
  to 6.5 ms (measured here: Gridrunner played, 106 fps -> 120 without it; the Deck shares four cores between the
  museum and the game). 3D Labyrinth's wait follows it. (4) A 16:10 SCREEN SEES TALLER (main.gd view_fov: the 16:9
  view's width kept, more above and below; fits by width already). Test: --x=win1280x800 (a window that size; tests
  were fullscreen at the PC's 4K before). Still the museum's own CPU: ~65 % of a core here at 120 fps.
  The Deck's second session (its museum.log, synced back): (5) STEAM GAMES OUT OF ORDER ON THE DECK (have.gd deck):
  the museum found the Deck's Steam library and started Goat Up from its folder, but under Proton a Steam game hands
  its start back to Steam and comes up without the museum's stand-in ("no oculus device", a crash; the others
  relaunched again and again) - so on the Deck every Steam game is closed off, its sign "Not on the Steam Deck yet"
  (plaques.py ooo_<name>_deck), the holodeck's greyed rows say so. (6) THE ARCADE'S MODELS READ AHEAD (arcade.gd
  prefetch, from main.gd's start: each cabinet's file on a worker thread while the rest is built): 6.4 s of the
  Deck's 20 s start; here 3.0 -> 1.8 s. (7) TEMPEST 2000 ON THE JAGUAR IS FROGACUDA'S NATIVE PORT (room4.gd; owner:
  "We should be running the native port"): t2k_native.exe, as the launcher's, with --winsize=2048x864 (a museum
  addition to it, as its exhibit link: the window it opens - 960 x 720 before - so the picture widens to the 21:9
  sign); the CRT keeps its attract film, so the emulated Jaguar (t2k.exe) no longer runs in the museum. The Close
  view crops the wide picture's sides on a 16:10 screen: the score and lives at its far left - R3 shows the whole.
  THE PERFORMANCE LOG (perf_log.gd, owner 2026-12-20: the hall ~40 fps on the Deck with Gridrunner, the arcade ~90,
  the Tempest Zone ~20): every run writes userdata\logs\museum_perf.log (the run before: .old) - the machine, the
  settings, then a line every 10 s and at each change of part: its frame rate (average, slowest 1 %, worst, frames
  over 20 ms), the scripts' and the drawing's time, draw calls, and each live game's pictures (size, new a second of
  those taken, MB a second). A Deck run's log comes back with the play folder. Measured here (1280 x 800, the Deck's
  settings): THE ARCADE IS FAST BECAUSE NOTHING IN IT RUNS LIVE (films until a cabinet is played); the hall always has
  Hover Bovver live on the lawn (640 x 480, 147 MB/s), the Zone the VLM (the same), Gridrunner played 1280 x 960 at
  590 MB/s - each picture drawn with its CRT look on the game's GPU, read back, sent, uploaded again. Repeats now go
  as a header alone (src/exhibit.cpp SendFrame; exhibit.gd keeps the picture): little gained - the games glide, a new
  picture at every refresh (Gridrunner 103-119 new of 119, the VLM all; Hover Bovver 63 of 108 at times). THE FIX is
  the small picture sent and the CRT drawn by the museum (to do). Test switches: mainprof (now with each game's
  picture size and MB/s), novsync (no effect on this PC: its driver holds 120).
  THE CRT DRAWN BY THE MUSEUM (2026-12-20, the fix above, first for the hall's screens): screen.gd's exhibits call
  use_raw_look() - retro8 --exhibit-raw sends the game's own picture (a C64's 384 x 272; a supersampled view's finer
  one) with the look's floats (src/exhibit.h SendRaw, "FRAW": the window, the picture's place in it, the game's lines,
  src/crt.h Look - the CRT's settings), skipping its own CRT, read-back and present; crt_look.gd draws src/crt.cpp's
  passes on the museum's GPU (crt/*.gdshader: crt, blit, down, trail, mix - src/shaders ported line for line), each
  pass a SubViewport inside the one that reads it (Godot draws children first); exhibit.picture is its finished
  picture, the window's size as before. Something drawn over the game (its menu, a toast, a pause, Deflex V's / Super
  Deflex's helpers) still comes finished and is shown as it is. SDL'S OWN CONVERSION KEPT: SDL's GPU renderer turns a
  colour mod from sRGB to linear when it draws into a float texture, so the glow's 0.25 taps were 0.0508 - the look as
  tuned (down.gdshader). Measured, Gridrunner played (1280 x 800, the Deck's settings): its data 583 -> 30 MB/s, its
  retro8 33 -> 5 % of a core, the museum 84 -> 44 %, the museum's scripts 3.6 -> 1.5 ms a frame; pictures the same
  (logs\look: old vs new, the grid's levels within a few units). Not yet: the lawn (Hover Bovver, 146 MB/s - its
  house is built from the finished picture), the other retro8 exhibits (Batalyx's box, the 3D Labyrinth ...), the
  VLM. Test switches: oldlook (the game draws its look, as before), lookdump (each live screen's finished picture
  every 300 frames; at 1200 the passes' numbers).
  THE LAWN ON IT TOO (2026-12-20): the lawn's Hover Bovver sends its own picture as well (lawn_game.use_raw_look()).
  What used its finished picture on the CPU now works on the GPU: the house wall's live copy is a SubViewport copy
  (house_copy, drawn only while the game shows the house, held after); the monitor shows the kept start lawn while
  asleep (_lawn_screen_kept); the kept pictures (lawn_screen.png, lawn_house.png) are read back from the GPU only
  while their files are missing. The lawn's data 147 -> 5 MB/s, the museum's scripts 1.3 -> 0.9 ms (this PC, the
  same view); about a dozen more draw calls for the CRT passes. The house came out the same (logs/look/lawn_*).
  THE TEMPEST ZONE ON THE DECK (2026-12-20, owner: "around 20fps"; the Deck's log: 18 fps walking, the VLM making
  12-18 pictures a second, scripts 9 ms, GPU 4.5 ms - neither the cause). Not the GPU: the 96 shells, their mirror, the
  glow, the dry ice and the beams cost this PC's GPU ~0.1 ms together (--x=nostack, nomirror, noglow, nodryice,
  nobeamlight). The processor shared: held to two cores (scratch squeeze.py: psutil affinity on the museum and its
  programs), the Zone 86 fps, the hall 120, the Zone without the VLM 118. room4.gd now ticks the VLM at about the
  Jaguar's 60 (every = round(hz / 60): every other frame at 120 Hz, 45 a second at the Deck's 90; hz / every told)
  and takes its finished picture - only the soft glow behind the dome - at 320 x 240: 112 fps on two cores, the
  VLM's data 147 -> 17 MB/s. The sky looks the same (logs/look/sky_*).
  THE ZONE ON THE DECK, AGAIN (2026-12-21, owner: "still giving around 20 fps"; the Deck had that build - its log
  showed the VLM's 320 x 240): the VLM answered every tick and its work had halved, but the Zone still ran 19-22 fps,
  the log's scripts + drawing ~12 ms of each ~50. The log could not see the rest; now it can (perf_log.gd):
  - THE WHOLE FRAME: each line's second row splits the wall clock - our scripts, the other nodes (frame_end.gd,
    processed last), Godot's sync (deferred calls; its wait for the frames before), the drawing, between frames.
  - THE PROCESSOR, PROGRAM BY PROGRAM (proc_stats.gd): on Linux / the Deck under Proton (Linux's files as drive Z:)
    /proc and /sys read on a worker each line - the processor's busy %, the cores' clock, the GPU's busy % at the
    line's end, the busiest programs (% of a core, wine's same-named helpers summed). Tested on a made-up /proc
    (LLAMA_PROCROOT): the shares came back as set. Not yet seen on the Deck itself.
  - THE MENU'S "Tempest Zone light machine" (Options > Graphics, saved): off, vlm.exe is never started and the dome
    stands still; the Zone's lines say "TEMPEST (VLM off)".
  FOUND HERE WITH IT: THE ZONE'S FILMS. The other nodes took 4.3 ms of each frame in the Zone on this PC (0.7 in the
  hall, 1.7 in the arcade): Godot's VideoStreamPlayers - the four films (t2k_logo 2016 x 864 at 60, t4k_logo 1280 x
  720 at 60, t3k_logo 1280 x 720 at 30, t2k_attract 640 x 480 at 60) decoded on the main thread - stopped, 0.1 ms
  (--x=stopVideoStreamPlayer; nothing else moved it: CPU / GPU particles, the 3D sounds, the skeleton). The test
  switch filmsoff had shown nothing: it paused them, and the Zone sets .paused every frame - it now stops them. A
  film decodes all its frames whatever the frame rate, so at the Deck's ~4.5 x slower scripts that is ~20 ms of
  every frame - most of the missing time, to be seen in the Deck's next log. NOT FIXED YET (the owner's call): the
  films smaller / at 30 for the Deck, or decoded only while in sight. Test switches: proclist (the nodes Godot
  processes, by kind), stop<Class> (those of a kind not processed from frame 300).
  THE DECK'S LOG SAID SO (2026-12-21, owner: the Zone still poor; T3K played ~50 fps; the lasers etc. off made no
  difference): walking, the other nodes 33-44 ms of each frame (museum.exe 103 % of a core - its main thread full; the
  processor 30 % busy, the GPU fine, vlm.exe 0-16 %); T3K played (the films held then: other nodes 0.5 ms), our scripts
  11-13 ms - T3K's 1280 x 720 and VLM-2's 960 x 720 read and uploaded each frame (130-190 MB/s each). Done:
  - THE SMALL FILMS: tools/museum/film_small.py -> Museum\loops\small (t2k_logo 1008 x 432, t4k_logo / t3k_logo
    640 x 360, t2k_attract 640 x 480 - all at 30; film.tscn --ogv plays a film through under the movie writer);
    Paths.film(name) gives the small one when Paths.small_films (main.gd: the Deck; --x=smallfilms).
  - A FILM OUT OF SIGHT IS HELD: Geom.in_view (the screen's box against the camera's frustum) - room4.in_sight for
    the logo, the TV's glass (tv_glass), each station's sign.
  - VLM-2: while T3K is played, on the Deck about 30 a second (every round(hz / 30)); walking, everywhere, about 60
    (round(hz / 60): at the Deck's 90 it ran every frame).
  - T3K's and T4K's pictures read by THE READER (exhibit.gd; --x=noreader the old way).
  Measured here (1280 x 800, the Deck's settings): the Zone's other nodes 4.3 -> 0.7-1.1 ms; T3K played, our scripts
  3.0-3.5 -> 1.9-2.2 ms. The signs and the TV look the same at the Deck's size (logs\zoneafter). LEFT: our scripts in
  the Zone ~7 ms on the Deck (1.0 here) - every room's update runs every frame wherever the visitor is (room8 0.19,
  room5 0.15, room6 0.10 ms here ...); the bedroom's sky (atari_st_sky 1280 x 868, ~200 MB/s) live at the stairs' foot.
  OWNER ON THE DECK (2026-12-21): "significantly better, 80-90 fps in the zone now and T3k playing well".
  ROOMS ONLY WHERE NEEDED (2026-12-21, owner: "make every room's update only run when nearby"): main.gd _room_due -
  a room's update runs while the visitor is in one of its parts (ROOM_PARTS: its own and those it is walked or seen
  into from - room2 the hall (the bend) / room2 / the bedroom; room3 room2 / the bedroom / the Zone (its sky from the
  stairs); room4 the bedroom / the Zone / the tunnel; room5 the Zone / the tunnel / the void; room6 the tunnel / the
  void / the far shore; room7 the void / the far shore / the holodeck; room8 the hall (its door) / the far shore /
  the holodeck), then 8 s more and on while any game it made is awake (its own putting away, as before), then not at
  all; every room for the first 120 frames (setting up, room8's warming). A stopped room's prompt is cleared. Here
  (the Deck's settings): our scripts in the hall 0.9 -> 0.6 ms, the arcade 0.7 -> 0.5; the Zone ~0.9 as before (its
  own room most of it). Walked out and in by warps (--x=warpN@F: a warp at frame F): out of the Zone its VLM asleep,
  then rooms 3-5 stopped; out of the void Neon asleep, then rooms 5-7; into the Zone its VLM up at once.
  Tests: --x=allrooms (every room every frame, as before); mainprof prints the rooms updated.
  THREE FROM THE DECK (2026-12-21, owner: "Psychedelia reports an error showing on the big wall with a popup ...
  Moving from the VLM2 tunnel to the Neon Void gives a distinct loading hitch. iPad plays slow still, Gridrunner
  plays at around half speed"):
  - PSYCHEDELIA: the play folder had no C64/psychedelia-c64.prg - it was never in res/gamefiles.tsv (now: ship), so
    retro8 showed its "Put ... in the game folder" box, and the museum started it again 0.6 s after each close: the
    box again. retro8 shows no message box as an exhibit now (the museum is its display: exhibit_port > 0), and
    room2.gd's Psychedelia is absent (never started) when its file is missing. psychedelia_c64_native is in the
    smoke run now (its golden pictures: the idle cursor).
  - THE VOID'S HITCH: the first drawing of the void by the visitor's camera (room6.gd: its layer alone, past the
    tunnel's door) made its surfaces' programs: here a frame of 120 ms at the door, ~1,100 programs made in it.
    room8.gd's warming frames, behind the black cover at the start, now draw four views out there too (warp places
    14-17: the landing, the catwalk, the living room, the Tower's door; room6 shown for them): the same walk, no
    frame over 25 ms (--x=warp13,walkdown@1300 - walkdown@F: the walk from frame F, after the rooms out of reach have
    stopped; it prints each slow frame with the pipelines made so far).
  - THE iPAD AT HALF SPEED: touchHLE holds each picture till the tick round(hz / 60) after the last one's (patch
    0066 send_frame); the museum told it the SCREEN's rate - the Deck's 90: every 2nd tick, 45 pictures a second at
    best, 30 with the museum at 60, and the games keep pace by their frames. ipad.gd tick_hz(): 120 only when the
    museum really runs that fast, else 60 (a picture at every tick). Here, the museum held to 60 (--x=maxfps60):
    Gridrunner 30 -> 60 pictures a second (--x=hz90: as before).
  EACH PICTURE ONCE IN A PLAY FOLDER (owner 2026-12-23, the release's size): package_collection.ps1 runs
  tools/museum/ship_pictures.py on the play folder's museum\files: a plain picture with its packed one is left out (not
  art\cabs: read as they are), packed ones of models not shipped go, a model's own pictures become a dot each (a JPEG
  for a .jpg: Godot's reader goes by the name). Museum\ here keeps everything; a changed file is written new, never
  into its hard link. So a script that opens a picture of Museum\ itself, not through look.gd, needs it in KEEP there.
  The long sounds are .ogg (tools/museum/sounds_ogg.py: the arcade's four, the rainforest). A public release:
  2830 -> 2031 MB, its zip 2111 -> 1465 MB (GitHub: 2147 MB a file). Checked: 26 places, 493 packed as before.
  THE PACKED TEXTURES (2026-12-21, owner: "ipad works better now and Psych shows on the wall - it looks like this has
  a large impact on performance in the second room though. There is still a large stutter entering the Neon Void").
  The Deck's log (the run before): at the void's door a frame of 3.5 s, kswapd0 (Linux's swapper) 109 % of a core,
  and on in the void - the Deck short of memory as Neon started beside VLM-2. Here the museum's GPU held 5.4 GB, the
  textures 5.0 (the Deck's GPU shares its 16 GB). Where (--x=texsteps: at frame 600 every SubViewport, then every
  texture the nodes and their materials hold - the biggest and the sum by room; ~0.8 GB more is Godot's own, unseen:
  GI ~280 MB (nogi), shadow maps, the view's buffers; the six 3D portals ~140 MB, --x=vpsmall):
  - EVERY PICTURE AS IT CAME, 4 bytes a pixel: the models' own (the Zone's TV nine 4096s, 768 MB; the Vita, the
    iPad, the ST, the Poly Haven props) and the surfaces. tools/museum/tex_pack.py (Godot's editor runs
    tex_pack.gd: the exported museum cannot compress) packs them once into Museum\packed\<path>.dds (a model's
    pictures <model>.<n>.dds): DXT1 / DXT5, normal maps BC5, mipmaps made, a model's at most 2048. 762 pictures,
    5.9 GB as they were -> 809 MB, in 28 s. look.gd takes a packed one where it is (and not older than its source);
    every model now loads through Look.glb() (main, room3/4/6, ipad, vita, pocketpc, arcade - its worker threads
    too). --x=nopacked: as before; the log says how many came packed.
  - EVERY CRT HELD CRT++'S PASSES (crt_look.gd: four at 1280 x 800, three of them half floats, ~28 MB), whatever its
    look, asleep or not: 0.8 GB. Now 1 x 1 until CRT++ is drawn, again after another look or 3 s asleep; the
    finished picture an asleep screen shows is kept.
  The GPU's memory 5.4 -> 2.0 GB, the textures 5.0 -> 1.6 (this PC, the Deck's settings, the hall; the play folder's
  museum the same). Pictures the same, packed or not (logs\packshots: the hall, the Zone, the arcade, the void, the
  second room).
  PSYCHEDELIA ON THE MUSEUM'S CRT: room2.gd psy.use_raw_look() - its own C64 picture comes, its CRT++ (the trails)
  drawn here; the wall's lamps read the small picture (_average_px). Its data 529 -> 11 MB/s, our scripts in the
  second room 1.9 -> 0.8 ms (this PC); the wall looks the same (logs\room2psy).
  THE LOG READS MEMORY TOO (proc_stats.gd, on the Deck): the memory free, the swap used, swapped in / out a second,
  each program's MB, the pages each waited for from the disk; and on every line the GPU's memory (perf_log.gd).
  THE DECK'S NEXT LOG (2026-12-21, owner: "Still getting stutter going into the neon void. The second room is good
  but still dips. The Sheep corridor dips to around 20 when I first go into it ... the main room needs attention next
  ... We start around 60 but in the middle of the room I get around 40"; the Deck now held at 60):
  - THE VOID'S STUTTER, AGAIN: museum.exe 1.6 -> 4.3 GB at the tunnel's door, a frame of 1 s, Linux swapping out
    96 MB/s; Godot's own memory flat. The void's back portal (room6.gd: the tunnel through its door) drew its first
    frame there with the visitor's whole environment - its own bounce-light volumes and screen-space buffers, +314 MB
    of textures at once (--x=walkdown prints the GPU's memory now; the Deck's GPU has 1 GB of its own, the rest moved
    out to the machine's memory). As room8.gd's portals: no SDFGI, SSIL, SSR, volumetric fog - room6.gd's back
    portal and room7.gd's door to the Tower (its floor's mirror kept). +32 MB there now; in the void 1.94 -> 1.37 GB.
    Pictures the same (logs\portalshots; room6.gd voidlook14: back into the tunnel). --x=portalgi: as before.
  - A ~145 MS FRAME AT EVERY GAME'S START (Hover Bovver, Psychedelia - the Sheep corridor's first time -,
    Trip-A-Tron, the VLMs, Neon, Gridrunner++): Wine's process start on the museum's thread. exhibit.gd _launch: on
    a worker now, pid taken when it is done (poll / sleep / close); museum.log says "started in N ms" (here 3-4 ms
    either way). --x=mainlaunch: as before.
  - THE HALL'S FILMS (its log: other nodes 9-22 ms): every screen's loop 640 x 480 at 60 (six at once), the
    Gridrunner wall's 960 x 720 at 60, the Sheep corridor's 1440 x 1080 at 60, the bend's Colourspace 1280 x 720 at
    50. tools/museum/film_small.py makes Deck copies of them all (Museum\loops\small: at 30, at most 960 wide;
    Colourspace 960 x 540 at 25); screen.gd and room2.gd take them on the Deck (Paths.small_of), their sound from the
    full film's .ogg. Paths.small_films is set after the command line is read (main.gd _ready; set first inside the
    --x= parsing, which a Deck never has: its 12:09 walk had the full films everywhere, the Zone's too).
  THE HALL, AGAIN (owner 2026-12-21: "the main hall still dips to around 40 in the middle, can we have a thorough
  look at this room"; its log - the full films still -: other nodes 7.4 ms with two films playing, 21.6 with five,
  32 fps; the GPU 4-9 ms; the museum ~1.15 cores):
  - THE FILMS: the Deck's copies above (four films in the middle, here: 2.0 -> 0.7 ms). Tried and dropped: each
    film on a worker thread (Godot's process thread groups) - a VideoStreamPlayer refuses it ("can only be accessed
    from the main thread", every frame, on stderr).
  - THE LAMPS' SHADOWS REDRAWN EVERY FRAME: --x=hallaudit (main.gd _audit: draw calls of the view and the shadows,
    the lamps near, the films, the views drawn, what moved between frames) - 197-340 shadow draws a frame standing
    still. Godot keeps a lamp's shadow until something in its reach moves: the ceiling's clouds (_sky_drift, boxes
    for the sun's shadow) were a MultiMesh moved every frame, in reach of every shadowed lamp under the ceiling.
    They drift in their shader now (cloud_shade.gdshader), and the sun - a spot - is told each frame its shadow
    changed (its bias stirred by a millionth): 197 -> 52 shadow draws, the sun's alone; the lawn's cloud shadows the
    same, frame by frame (logs\clouds). --x=cloudsmoved: as before.
  - THE LOG: "other nodes" split - the films (they process together, between frame_end.gd markers) and the CRTs
    (crt_look.gd) - and the films playing, with their pixels.
  - Looked at, left: the scripts (~0.6 ms here, ~3 on the Deck: room8 the most, 0.16); the views drawn in the hall
    (the lawn's CRT++ alone every frame; the holodeck's panel, the Pocket PC, the void's menu only when changed).
  THE DECK'S 13:35 WALK (owner: "Huge improvements ... that is running quite well now"): the hall 58-60 fps (was
  32-51), its films 3-5 ms (7-22), draw calls at the entrance 554 (929); the second room, the Zone, the tunnel, the
  void 57-60; into the void one frame of 112 ms (was a second, swapping), the museum 1.6-1.9 GB. Left:
  - REVOLUTION'S HALL 50 fps as it was entered - the corridor's video wall (neonrev_25, 1920 x 1080 at 30) 7.7 ms
    a frame alone; the void's living room's Space Giraffe film (1280 x 720 at 30) 3-5 ms. Deck copies of both,
    960 x 540 (film_small.py; corridor_set.gd and room6.gd: Paths.small_of).
  - THE STARTS: 130-230 ms each on the Deck (off the museum's thread now); the Zone's worst frame 133 ms, the
    tunnel's 112 - theirs? museum.log now times both: each start ("started in N ms, at T s" - and "the museum
    waited N ms for it" when sleep / close / the next start had to wait for one still starting), each program
    ended 5 s after it was let go (how long OS.kill took), and every frame over 50 ms ("slow frame: N ms, ended at
    T s, where").
  THE DECK'S 14:00 WALK (owner: 3D resolution up to 85%, "mostly holding 60 still"; TxK PC VR "loads"):
  - THE STARTS, answered: every game's start (130-270 ms on the Deck, on a worker) came with a slow frame of 50-106
    ms at the same moment - Wine's process start holds the museum's thread up anyway; once "the museum waited 93 ms"
    (a sleep while the VLM still started). Not changed yet.
  - THE VLM2 TUNNEL (owner: "remove the A to play it option, and just leave the X Lightsynth menu ... the A to Play
    it is kind of buggy"; "move the triggers a little earlier ... the third one only has a few metres before we leave
    it ... reduce player speed in there by 30%"): A there does nothing now (the prompt: X alone); the three stretches
    share the tunnel's first three quarters (room5.gd STRETCHES_OVER: the changes at 8.5 and 17 m of 34); inside it
    the visitor walks at 0.7 (WALK_K; main.gd _walk). --x=vlmplay no longer plays it (it went through A).
  - "CONTROLLER: THE MUSEUM'S CONTROLLER", AGAIN AND AGAIN (owner: T2K, T3K, the Vita's TxK, the VLM - "this popup
    keeps happening"): the Tempest programs' own toast (src/tempest/pads.cpp, the Tempest Collection's) when the pad
    they follow changes with more than one open. Under Proton the Deck's own controller got past the link's vendor
    filter, and the two took turns. exhibit_link.h Start: SDL's real drivers off as well (HIDAPI, raw input, XInput,
    DirectInput, WGI, GameInput) - only its virtual one, the museum's pad. Seen here: T2K played by the museum's pad
    (--x=warp9,t2klive,zoneuse,zonefire: pad to picture 1.5 ms). Neon (built by its own script) not rebuilt yet.
  - THE HOLODECK'S PANEL (owner: "halfway between current view and fullscreen. hard to read the text on the deck"):
    focused, the view half way from 1.55 m to where the glass would fill the screen (room8.gd _focus_back: 1.18 m on
    16:10).
  - TxK PC VR: "play is very slow" - 13 pictures a second at 1920 x 1200 (its process 19% of a core: waiting).
    vr_game.gd: the eye no wider than the museum's window (the Deck: 1280 x 800, 2.25 times fewer pixels; every VR
    game); txkpc_helper.cpp MuseumSend: two staging copies in turn - the frame before's read, the GPU never waited
    on. "Quitting the game with a double L3 left the audio playing and the game still running. Quitting the museum
    had the audio still running": the helper's ExitProcess (every DLL's ending first) hung under Wine -
    TerminateProcess now (MuseumEnd), and a watch: the museum's window gone, the game ends. Here: 1280 x 800, 459
    pictures by frame 1200 (394), ended at the double L3 (holoquit) and at the museum's quit within a second.
  THE STARTER (owner 2026-12-21: "now fix the hitch at each game start"): the start on a worker didn't help because
  under Proton Wine starts a program by fork()ing the caller (twice) before exec - a copy of the whole museum's page
  table (2 GB and more), every thread of it held while it is made. build\starter.exe (src/starter, cmake/
  starter.cmake; the museum edition's top folder) is opened first thing in main.gd _ready, while the museum is small,
  and starts everything after: starter.gd - start (a worker's: the pid back), spawn (no wait: the cmd /c start of the
  VR and Steam stand-ins), run (OS.execute's place: tasklist, the music box), open (steam:// links), setenv (in place
  of OS.set_environment - the starter's own environment is what its programs inherit), running / end (it says "gone"
  itself, so the reaper never waits on it). Its children get NUL for their standard handles, never its pipe. No
  starter, or it went: Godot's own, as before (--x=nostarter for tests). museum.log: "started by the starter in N ms".
  Left: the music box's --listen (a pipe, the Zone's "music" look) is still the museum's own start; and the way in's
  first-time state, have.gd's tile list, the Steam path query - at the museum's start, still small.
  THE DECK'S 15:05 WALK (the starter: every start 44-84 ms, no slow frame with any). Owner: T2K native "the intro to
  the game is very slow and the audio glitches and garbles. Ingame is smoother, but with occasional hitches"; "TxK PC
  VR is running but gameplay is very slow while the deck reports 60". Both sent ~30 pictures a second:
  - THE MUSEUM'S RATE (main.gd museum_hz): the games were told the SCREEN's refresh (90 on the OLED Deck) while the
    museum ran at gamescope's 60. Now the standard rate nearest what it really does, held 2 s (16 votes) before a
    change; every room's `hz` and the VR / arcade / holodeck ticks use it (ipad.gd keeps its own rule).
  - T2K NATIVE (collection_window.h display_rate, a museum addition): in the museum the link's rate, not the
    display's - it planned 90 pictures a second against 60 ticks, fell ever behind, and gave up game time at each
    100 ms (slow, sound broken). Its window on the Deck 1280 x 540 (room4.gd WIN_DECK; --x=t2ksmall), each picture
    read back and sent 2.6 times smaller. Its log (tempest userdata\logs\t2k_native.log, its "pictures:" lines when
    it falls behind) is written in the museum too. Here at --x=maxfps60: 52-60 pictures a second, never behind.
  - TxK PC VR: started alone (no headset host), Frogacuda's bridge (txk_game_capture.dll) slept 11 ms in every
    TxkSubmit (a fake 90 Hz headset) before the museum's tick wait - at 60 every other tick missed - and with no
    --txk-fixed-clock its game moved by frames. Now vr_game.gd starts it with "--txk-fixed-clock --txk-gameplay-hz 60"
    (what his host passes: 60 ticks a second whatever the frame rate) and the helper skips the bridge's Sleep inside
    the submit in the museum (txkpc_helper.cpp BridgeSleep; its WaitForSingleObject timed). The helper's log has a
    "museum: pace" line every 5 s (the game, its submit, the picture, the wait for the museum, ticks missed). Here
    at 60: 60 new pictures a second of 60 (29-32 before - half were repeats), submit 0 ms; at 120: 117-120.
  THE DECK'S 15:30 WALK (owner: "T2K feels much improved and performance feels good throughout. TxK PC feels strange,
  like there's a lot of input lag"). TxK's pace line: 60 frames a second, the game 1.9 ms, its picture 14.5 ms (0.8
  here), the wait 0.2; the museum: only 30-41 NEW pictures of 60 - frames with no game step, then two. Not seen here
  (--x=jitterN: uneven museum frames; TXKPC_TEST_SEND_MS=14: the Deck's picture step - both 60 new of 60). Now:
  - THE GAME'S CLOCK ON THE MUSEUM'S TICKS (txkpc_helper.cpp vclock): the exe's QueryPerformanceCounter /
    GetTickCount / timeGetTime imports move one tick (1 / the museum's rate) at each tick, steered a tenth of the way
    to the real clock each time; still within a frame for 50 ms, then on with the real clock; a gap over 250 ms taken
    up. Its fixed 60-tick clock then steps exactly once a frame at 60 (twice at 30). TXKPC_REAL_CLOCK=1: the real ones.
  - The picture's copy Flush()ed at once (in VR the game never presents: under DXVK the frame and the copy waited
    for the next Map). Here: picture 0.8 -> 0.6 ms; at --x=maxfps45 45 new of 45.
  THE DECK'S LOGS SENT AT ONCE (sync_nudge.gd; owner 2026-12-21: "let's sort out the issue where syncthing doesn't
  move the logs across"): the Deck's Syncthing (v2.2) has found changed files only at a full rescan since ~10:08 that
  day ("Watch for Changes" on). Under Wine the museum reads that Syncthing's config.xml (~/.local/state/syncthing,
  ~/.config/syncthing, a Flatpak's under ~/.var/app; HOME from Wine's environment), finds the folder whose path is the
  play folder, and POSTs /rest/db/scan (X-API-Key) for userdata, tempest/userdata, lightsynth/Neon/logs and
  lightsynth/Trip-A-Tron/userdata at every performance line (10 s, on a worker) and as it quits (waited for, 1.5 s
  at most, with next=15: the whole folder again 15 s on - Godot's own log's last lines, the launcher's). Nothing
  found - nothing asked, said once in museum.log ("syncthing: ..."). Checked against this PC's Syncthing: the play
  folder's museum with --x=syncnudge - "its folder fxtml-zr4ps is the play folder", "its answer 200".
  GOAT UP ON THE DECK (owner 2026-12-21: "let's see if we can implement the Goatup room on steamdeck"). The Deck's
  first try (12-20) had found the game and started it from its Steam folder - it did NOT hand itself back to Steam
  (its steam_appid.txt), but came up with "no oculus device", then crashed, and no vrexhibit.log: the stand-in never
  loaded. Under Wine a DLL beside the program is used only if Wine is told "native first" (TxK's own lesson,
  docs/tempest/NOTES.md THE DECK), and WINEDLLOVERRIDES set from inside Wine never reaches a child. Now
  steam_games.gd wine_dlls (under Wine: Z:/proc/stat; --x=fakewine in tests) writes Wine's per-program setting in
  the museum's prefix before the start - HKCU\Software\Wine\AppDefaults\MinotaurArcade.exe\DllOverrides
  xinput1_4, vrclient_x64, vrclient, opengl32 = native,builtin (reg add through the starter, once a run). Steam's own
  start of the game uses its own prefix: untouched. have.gd DECK_STEAM = ["gr2018"]: on the Deck Goat Up is open,
  the other Steam games keep their "not on the Steam Deck yet" sign (deck_closed). vrclient.cpp: if the first
  xinput1_4.dll module isn't the stand-in, every module asked. The stand-in's log now says "under Wine" and which
  xinput1_4 / opengl32 / openvr_api the game has. Here (--x=deck,fakewine, warp21, goat): the keys written, Goat Up
  96-114 new pictures a second; the test keys removed. UNTESTED UNDER WINE: vrexhibit.log in
  userdata\museum\room7_goatup tells - "VR_InitInternal" = our runtime reached it.
  THE DECK'S 16:03 TRY (owner: "It didn't crash that I could see but also didn't load. The fans on the deck got
  louder though. When quitting the launcher it took some time to close"): the Wine settings written, Goat Up started,
  MinotaurArcade.exe up (162 MB, idle), no picture, no vrexhibit.log. The stand-in opened its log only at the game's
  VR start, so its window lines were lost - and they would have said: Minotaur Arcade's launcher dialog (#32770,
  pressed by its opengl32 fix only WHILE VISIBLE) took the front, and under Wine exhibit_front.h HID it (the TxK fix)
  - the game waited behind the museum for a press that never came; nothing ended it at the museum's quit (no link to
  lose), so Proton waited for it. Now: exhibit_front.h never hides a dialog; the stand-in opens its log as it loads
  ("loaded in the game"); vr_game.gd _end_unlinked - under Wine a copy the museum started that never linked is ended
  (taskkill) when the exhibit sleeps or the museum quits. Checked here (--x=deck,fakewine): the dialog line in the
  log ("#32770 took it"), Goat Up 117 new of 117; --x=nolink (test: no link) - "never linked - MinotaurArcade.exe
  ended", none left.
  THE DECK'S 16:14 TRY ("still no load"): the stand-in LOADED under Wine ("loaded in the game ... under Wine"), the
  copy that never linked was ended - but the game put up "Oculus Intialisation Error" and never asked OpenVR. The
  Deck's Steam copy is Minotaur Arcade's DIRECTX 11 VERSION (Oculus only: the hooked imports were CreateWindowExA /
  SetWindowPos, the GL beta's CreateWindowExW / ShowWindow / ...; the PC's exe has no such message). Only the
  OpenGL beta (Steam: Properties > Betas) speaks OpenVR. vr_game.gd _speaks_openvr: a Minotaur Arcade whose program
  lacks "VR_InitInternal" isn't started - the note "the museum needs the OpenGL beta" (1 ms here).
  THE DECK'S 16:40 TRY (owner: "the beta was actually the one we were using already so I changed it over to the main
  version" - Steam's default IS the "GL BETA" program, the PC's; the Deck's beta branch is the DirectX 11 one. "This
  time something loaded, but the graphics were corrupted, basically everything was compressed into a cube in the
  middle of the room... The stars rendered though"). vrexhibit.log: ALL OF IT WORKS UNDER WINE - the launcher's VR
  Mode pressed, "the game's own openvr_api.dll found the museum as its runtime", Wine 11.0, our three DLLs loaded,
  ~60 pictures a second (drawing 7 ms, read back 9-11 ms). The picture's fault: Minotaur Arcade's GL fix (src/gridrunner/
  ma/opengl32/glfix.cpp) rewrote the two tilemap vertex shaders only on NVIDIA's wording ("'bias' argument"); Mesa
  says it its own way, so on the Deck they failed - the tiles placed by them fell into one spot. Now (THIS REPO'S
  CHANGE - TO PORT BACK to the Gridrunner Collection, C:\Gridrunner src/ma): any failed VERTEX shader with a
  three-argument texture() is rewritten too (undone if it still fails); each failure's log said; MA_GLFIX_LOG (set by
  steam_games.gd env) puts its log in the exhibit's folder: userdata\museum\room7_goatup\glfix.log. Here: shaders
  21 and 22 "fixed", Goat Up 111 new of 111.
  GOAT UP AT FULL SPEED AT 60 (owner, the Deck's next walk: "It ran well but too slow like many of our other VR
  games"; then "can we cap the VR games at 60 on the deck? ... We need fullspeed gameplay as the most important
  factor, otherwise it's not worth supporting at all"). The engine (Goat Up, Gridrunner 2018, Polybius, Moose Life)
  adds a FIXED step a frame (WinMain 0x14009b500's loop; its own limiter at 120): its true speed only at 120 frames a
  second, so a plain cap at 60 = half speed. On the Deck it made 60 because each frame waited for its picture's read
  (9-11 ms) and the send. Now THIN (src/vrexhibit/openvr_api.cpp): when the museum's TICK rate is under 90 (the Deck
  at 60) only the first frame after each tick is read and sent - the others drawn, not read - and that read goes into
  a pixel buffer (no wait), taken at the next frame's Submit. vr_game.gd: on the Deck the stand-in's games' eye 960
  wide (--x=vrsmall elsewhere). The frame's-parts line now ends "the game's frames: N a second ... M not read".
  Here (--x=deck,maxfps60,goat,goatsig): the game 120.0 frames a second, 299 of 600 not read, the museum 60 new of
  60 at 960 x 600 (137 MB/s, was 484); its intro's change a second 20174 against 20384 at a museum of 120 - the same
  speed. The Deck's GPU decides if it holds 120 there: the log says.
  THIN ON THE DECK (the Deck's 18:43 walk, owner: Goat Up and Gridrunner 2018 "still very slow, it's like playing on
  the moon"; the logs came by themselves - sync_nudge works, "syncthing: scan asked - its answer 200"). vrexhibit.log:
  the read 0.3 ms now, but the game's frames 58.4 a second - its hidden window's swap still waited for the Deck's
  60 Hz screen (GLFW's DwmFlush, the swap; "the rest" 6-8 ms, the GL calls after it held up); MinotaurArcade 25 % of
  a core, the GPU 74-80 % busy. (The engine's own limit at 120 was never its own: it was the 120 Hz monitor's
  DwmFlush - with the waits gone here it ran at the clock's 144.) Now, THIN only (src/vrexhibit/openvr_api.cpp): the
  game's window SwapBuffers is ours (VrSwapHook: a glFlush, never shown), DwmFlush patched to answer at once
  (NoWindowWaits), the own clock at 120 not 144 (PaceOwnClock); and if the game still makes under 110 a second for 2 s
  (after its first 5) the frames not read are not drawn (GL_RASTERIZER_DISCARD from WaitGetPoses to the next; the
  first frame after each tick drawn and read). Its log says each: "THIN: DwmFlush answers at once", "no longer
  swapped", "the frames not read are not drawn". --x=vrdiscard (BLC_VR_DISCARD=1): that from the start. Here
  (--x=deck,maxfps60,goat,goatsig): the game 120.0 a second, 60 new of 60; its intro's change a second 20062 (20384
  at a museum of 120), with vrdiscard 19994; in play (goatpics,goatsave) the pictures whole with and without.
  Not known: whether the Deck's GPU and processor hold 120 - its log's "the game's frames".
  THE DECK'S 19:10 WALK (owner: "pretty good although there were some odd behaviours"): both at 120.0 a second -
  Goat Up fell to 106.8 at first and its frames not read stopped being drawn; Gridrunner 2018 held 120 drawing them
  all (owner: "perhaps a little fast now" - 120.0 is what it makes on this PC too). Odd: (1) Goat Up paused with its
  own Y, the stick zoomed (the game's pause), then played from the ramp its picture "flattened into a small plane
  floating in front of the pillar" - likely the zoom: the picture no longer drawn from the head the museum puts it
  back from (reprojection) - FOR THE OWNER. (2) Gridrunner 2018 "flashes where the screen would go flat and small,
  sometimes upside down ... less than a second but increased over time" - not seen here (--x=holo1,holofire,deck,
  maxfps60,vrjump: 4200 pictures, none). THE FLASH WATCH in the stand-in (every picture sent, 32 x 18 greys against
  its neighbours; a flash logged "FLASH n" with the three heads, its picture kept as flash_<n>.bmp beside
  vrexhibit.log) for the Deck to say. --x=vrjump: the museum's own check, pictures saved (vrjump_<n>_a/b/c.png).
  Also: the head a frame is drawn for and the one sent back with its picture now taken at once (WaitGetPoses - they
  could differ by one museum head); vr_game.gd no longer says "never linked" of a game that linked and closed.
  THE DECK'S 19:43 WALK (owner: Gridrunner 2018 "the screen shrinks down to the lower left side every now and then
  ... very disorienting"): the FLASH watch saw none in 6 minutes of pictures sent (the game's pictures whole, all
  960 x 600; the museum 60 fps steady) - so the museum's drawing: vr_game.gd SHADER (the holodeck's games, TxK too)
  took the picture by SCREEN_UV, which on some frames there seems measured against another, smaller view drawn
  that frame (the holodeck's portals, the CRT looks: subviewports) - the picture shrunk toward a corner. Now its place
  on the screen comes from the camera itself (PROJECTION_MATRIX * MODELVIEW_MATRIX in vertex(), divided in
  fragment()). Here: the same picture as before (logs\holouv_before / after). FOR THE OWNER: gone on the Deck?
  THE DECK'S 20:13 WALK (owner: "still getting the pop down into the smaller screen randomly"): not the museum's
  SCREEN_UV then. The FLASH watch only knew one-picture flashes - this lasts a moment. GL draws from the lower left: a
  viewport smaller than the eye would shrink the picture there - and it began with the run whose window was no
  longer swapped (THIN ON THE DECK). The stand-in now logs each change of the game's viewport at Submit, with its
  window's size (here always 300 x 480, its window's - never changing), and every big change between pictures
  ("CHANGE n": the light by quarter, the head; the picture kept half size as change_<nn>.bmp, 40 in turn).
  THE DECK'S 20:22 WALK (owner: "seems to always happen on a death or the end of the level, and then with other
  triggers"): CHANGE 4 (light 0 0 487 48) - change_04.bmp: THE GAME'S OWN PICTURE, its whole scene drawn small in
  its lower left (the ones before and after it whole). Not the museum. The viewport at Submit never changed (300 x 480,
  its window's). Never seen here, unswapped too; on the Deck it began with the unswapped window. THE SWAP TEST
  (openvr_api.cpp VrSwapHook): under Wine the window swapped in alternate minutes from the link (minute 0 swapped, 1
  not ...), each switch logged; CHANGE lines tagged [the window swapped / not swapped] and SHRUNK (the light in the
  bottom left alone); the frame's-parts line too - its frames a second each way. One walk to say which.
  THE DECK'S 20:32 WALK (owner: "the first level ran at half speed and then the following levels ran fullspeed, both
  with the visual bug still"): the half speed was the swap test's swapped minute (58 a second; not swapped 120.0) -
  the swap is not the cause; the test taken out, the window never swapped while THIN. THE CAUSE: glfix.log, at every
  start on the Deck, "shader 28 (vertex) failed: 0:119(2): could not implicitly convert vec4 to float" =
  Instancing2.vert's "dist-=horizon;" (float less vec4; the line above says horizon.x). NVIDIA takes the .x, Mesa
  refuses, so that program never exists there. (The likely way to the shrink: glUseProgram of it fails and the program
  before stays on.) glfix.cpp now makes it horizon.x. PROVED HERE: MA_GLFIX_MESA=1 (tests: that shader made to fail)
  - the same small picture in the lower left, 28 times in 6500 pictures; =2 (made to fail, then mended) - none
  (--x=nointro,warp23,holo1,holofire,deck,maxfps60, the variable in the museum's environment). The watch had missed
  this walk's shrinks (a dim scene's is a small change): it now logs every picture that goes SHRUNK.
  Owner, the next Deck walk: "the shrink is gone". The FLASH / CHANGE watch and the viewport log then taken out.
  (The mended shader draws a powerup, the owner saw: never seen by them in ~50 hours before.)
  GRIDRUNNER'S TRUE SPEED (owner 2026-12-21: "I am convinced this game is too fast ... I think it might be bugged";
  on the Deck before, "60 fps (game limit) at 90 (deck limit) felt more natural"): read in MinotaurArcade.exe - its
  loop (0x14009bf6e) moves one step a frame: a frame count wrapping at 60, the beat on by BPM / 3600 a frame (right at
  60 a second). It never asks the headset's rate (no Prop_DisplayFrequency, 2002, in its code). So: 60 flat (what
  glfix.cpp holds it to), 90 in a headset of its day; the 120 called "its own limiter" / "true speed" above was the
  owner's 120 Hz monitor. Gridrunner now at 90 (vr_game.gd _game_hz; --x=ghz60 / ghz120 to compare); the stand-in's
  "frames not drawn" step-in now 92 % of the game's rate, not 110. Here 90.0 a second with the museum at 60 and at
  the PC's own rate. With the museum at 60 a shown frame moves one step or two by turns (120 was two each time).
  Owner, played: "90 feels right but goatup is good as is" - Goat Up, the same program, now pinned at 120
  (GOATUP_HZ; it was a ceiling of 144 that a 120 Hz monitor held to 120).
  POLYBIUS AND MOOSE LIFE ON THE DECK (owner 2026-12-21: "let's do Polybius and Moose Life on the deck next"): in
  have.gd DECK_STEAM; Goat Up's way in (Wine's DLL settings, THIN, the eye 960 wide), their own 1.8 stand-in. THEIR
  SPEED: a step a frame at any rate, as Minotaur Arcade (the same beat, BPM / 3600 a frame); the headset's rate, which
  they ask for, only paces them (Polybius waits out one refresh of it a frame; its own setting 60 .. 144). They ran
  "up to 144", held to 120 by the owner's monitor: now 120 itself (GAME_HZ), told 144 (TOLD_HZ) so their own wait never
  adds to ours. THEIR SHADERS: read out of their 001.larch and searched for what Mesa refused in Minotaur Arcade (the
  search finds all three of its there) - none (Moose Life's Instancing2.vert has horizon.x). WHAT THE DRIVER REFUSES
  IS SAID NOW, every stand-in game (openvr_api.cpp WatchShaders): vrexhibit.log "the game's shaders: N compiled, M
  programs linked, K refused by the driver", each "THE DRIVER REFUSED ...". Here (deck, maxfps60): both 120.0, 0 refused
  (Polybius 70 shaders, Moose Life 29); Gridrunner with MA_GLFIX_MESA=1: 8.
  THE DECK'S 21:21 WALK (owner: "both run well on the deck"): 0 shaders refused in Polybius, Moose Life, Goat Up; 120 a
  second (Polybius 110 in one of its last readings). A chime heard as the owner quit from Goat Up's room: Goat Up,
  still up 3 s after the museum (21:29:22 - 21:29:25). The stand-in posts WM_CLOSE to visible windows alone, and
  under Wine exhibit_front.h has hidden the game's - so there it is always ended by the 3 s TerminateProcess (no
  VR_ShutdownInternal in any of the three logs). Left so (owner: "that's probably fine"); to look at if a score saved
  only as a game closes goes missing there: close its hidden GLFW30 window too (not "GLFW message window").
  001.larch read: XOR with its 512-byte pattern (THE .LARCH, above); the shaders lie in it as text.
  THE VOID ON THE DECK (owner 2026-12-21: dips "into the 40s and 50s"; its log: 50 - 58 fps, GPU 12 - 15.5 ms, our
  scripts 6 - 9). First pass (room6.gd THE DECK'S CLOUD): Neon every other frame, 5 kept frames before and 2 behind,
  only changed knobs sent (neon_cloud.gd mood), Space Giraffe's film held out of sight; the bedroom's sky 960 x 651 on a
  reader thread (the Zone's stairs were 47 fps); Wine's DLL settings told on a worker as the museum starts. The next
  walk: 58 - 60 with Neon's usual looks.
  THE HEAVY PRESETS (owner: "some of them are MUCH heavier than others" - that walk: 38.6 fps, GPU 21.6 ms). A sweep of
  all 100 (--x=deck,novsync,voidlook5,neonsweep, on the PC): 0.76 to 28 ms, half over 2.5 - by how many screens of
  sheets one frame lays over another (1 to 87), times the frames kept. Now neon_cloud.cpp leaves out what cannot be seen
  (outside the rim; under 2 % bright) and says how much is left; neon_cloud.gd THE BUDGET keeps fewer old frames of a
  heavy look (20 screens on the Deck, 60 on a PC), as bright as before (`wanted`); a frame faded to 3 % is not drawn.
  Mean 5.0 -> 1.4 ms, worst 28 -> 7.9 (71, one frame of it 81 screens), 12 over 2.5. --x=nobudget: without;
  sweeponly_71_8: those presets, a picture and the mean light of each. Left if the Deck needs it: thin the sheets of
  the dozen that are over the budget with one frame (71, 77, 69, 37, 70, 62, 23, 78, 55, 47, 98, 15).
  THE TUNNEL'S VLM2 FROM THE STAIRS (owner 2026-12-21; room5.gd ON THE WAY DOWN): it starts, and the Zone's VLM stops,
  a third of the way down (it was half way, the two together for a second); by the way one is going, so on the way up
  the Zone's is back from half way. Here: its picture 0.8 s later, 6.5 m before the foot
  (--x=warp10@30,descend,whosawake,upagain).
  THE 22:19 WALK (owner: "performance is generally OK given these are optional effects"): 57 - 60 in the void with most
  looks, 42 at the worst - with the tunnel's VLM2 still running out there (the stairs change's bug: ~60 MB/s of
  pictures all the while; fixed after it). NEON'S OWN COLOURS (owner: "it looks good with its real colour"): the void's
  violet tint, 0.3 of the colour kept, is out; the slow throb and the darkness stay.
  THE TUNNEL SEEN FROM THE ISLAND (owner 2026-12-21: "it's cool to look back and see it still running on the wall"):
  its lightsynth stays on while the visitor is on the handhelds' island, drawn every other frame and only while the
  tunnel is before them; off beyond the island, on again back there, on the effect it had (room5.gd SEEN FROM THE
  ISLAND; --x=warp13@30,whosawake,lookback).
  SPACE GIRAFFE AND REVOLUTION ON THE DECK (owner 2026-12-21; the TV in the void): started straight from their folders
  (exhibit.gd steam_exe: steam:// would open a Proton of its own, without our helper), Wine told "ours first" for
  their d3d9.dll, the helper's log in the exhibit's folder (room6_sg / room7_grr helper.log). The Deck's Proton prefix
  has NO PROFILE of theirs, and a first start (tried here: MUSEUM_TEST_PROFILE = an empty folder) meant: Revolution's
  language box waited for ever (answered: English); 800 x 600 in a window; a 4:3 layout stretched wide (the wide
  flag). src/exhibit_d3d9.h sets all three. 1280 x 720: at 1280 x 800 both only stretch - no 16:10 picture. THE PAD
  (src/exhibit_dinput.h, PC too): both look for pads once, at their start, and with none plugged in ask for Enter - in
  the museum they now find one, the museum's own. On a PC each keeps its own size (Space Giraffe was forced to 720p
  before), shrunk for the TV. Measured on the PC at the Deck's settings: 60.0 a second in play, a picture 1.9 ms.
  Tests: sggo / grrgo (into play), told720 / told800, grrpics (both games' pictures). NOT yet run on the Deck.
  AKKA ARRH AND I, ROBOT ON THE DECK (the same day): started as Polybius is (have.gd DECK_STEAM); they draw at the
  screen's size with no setting for it, so there the stand-in tells them of a 1280 x 720 one, the cabinet's shape
  (src/vrexhibit/told_screen.h, BLC_VR_SCREEN - only on the Deck; --x=ownsize: not). A first start tried here
  (BLC_VR_TEST_SAVES = an empty folder): fine. SPEED: the same screens at the same seconds at 60 and at 120 pictures a
  second - they go by the clock. NOT yet run on the Deck.
  TEMPEST 4000 ON THE DECK (the same evening): its station starts it from its own folder as the TV's two are - the
  Win7-8 build (its music plays under Proton) - with Wine told xinput1_3 / xinput1_4 ours first; its helper takes width /
  height / log from t4k_museum.txt (1280 x 720 there; none given on a PC: 1920 x 1080 as before). A first start tried
  here (T4K_TEST_SAVES = an empty folder): fine, 60 a second in play. NOT yet run on the Deck.
  THE FIRST WALK WITH THEM (2026-12-21, 23:33): Tempest 4000 played, but ran on (its music) after its station was left;
  Space Giraffe a black 4:3 window in the middle of the screen, no picture. The logs, and what was done:
  - T4K's main thread had stopped as the museum let it go (0% of a core; where: not known - the next log says). Now
    exhibit.cpp Watch: a thread that ends the game when the museum is gone and it hasn't quit (3 s told so / 8 s with no
    WaitTick and nothing coming), saying where it was (At); SG's, Revolution's and T4K's helpers use it. Behind it
    exhibit.gd _reap_steam: a game started from its folder ended by name 14 s after it was let go.
  - T4K drew ~51 frames a second there, each told 1/60 s: 15% slow. Told the ticks each frame really took now.
  - SG / Revolution take their set size only if SMALLER than the screen Direct3D gives (GetAdapterDisplayMode) - 1280 on
    a 1280 wide one is not: 1024 x 768. Told twice the size (exhibit_d3d9.h HookMode). Their own SetWindowPos then
    centred the window over the museum: under Wine the games' moves keep it off the screen (exhibit_front.h Pos / Move).
  - SG kept a core busy ~15 s after its first picture: most likely Proton's stand-in for d3dx9_40 at its shaders (it
    compiles them as it starts; here 0.5 s). The real d3dx9_40 / _41 are unpacked from the games' own installers beside
    them (steam_games.gd D3DX, starter.exe --uncab). NOT PROVEN: no Proton here. If it stalls again the log says where
    (exhibit_d3d9.h StallWatch: "no picture for ...").
  THE SECOND WALK WITH THEM (2026-12-22, 00:01-00:10): all three causes found and made to happen on the PC first.
  - SPACE GIRAFFE, still no picture: NOT its shaders (the real d3dx9_40 was loaded; the guess above was wrong). With
    everything loaded it waits for a first window message (0x4068a0: Sleep(0) until PeekMessage finds any); under Wine
    our window, off the screen and never active, gets none. The helper posts its thread an empty one till its pictures
    come (exhibit_d3d9.h FirstMessage). MUSEUM_TEST_NOMSG=2: the hang, at the Deck's own place; =1: silence but for
    ours - it plays, 60 a second.
  - AKKA ARRH cut off (top and right), I, ROBOT a mush: one cause, THE SIZE IN THEIR SAVES (3840 x 2160, from a PC).
    Larger than the screen, Akka Arrh in a window (its save on the Deck says so) opens one two thirds of it - 853 x 480,
    its picture made for the whole; I, Robot draws at an eighth of the screen - 204 x 115. told_screen.h WholeScreen: the
    saved switch and size, once read, made "the whole screen" and the told one (the saves themselves untouched): I, Robot
    draws 1639 x 921 now. We are loaded after they read the save (GLFW loads xinput1_4), so the copies are changed, not
    the code. Tests: BLC_VR_TEST_WINDOW=1 (the cut-off picture), BLC_VR_TEST_SIZES=1 (each size drawn), --x=toldscreenWxH.
  - Their menu's resolution did nothing: they list only modes of 1280 x 768 and up at 60 - of 1280 x 720 none. Both are
    told 1366 x 768 now (Polybius left as it was).
  - REVOLUTION'S 31-42 A SECOND THERE (55-58 with the TV alone in view, Neon off): its own thread stood still 24-29 ms a
    frame, first for the graphics card (shared with the museum and Neon), then for the link (14-16 ms a picture there by
    the arcade's own sender; 1 ms here, a small socket buffer or not - why it is slow there is not known). On the Deck
    now: three copies in turns, a fresh one waited for 3 ms at most, else sent a frame later (exhibit_d3d9.h SendRound);
    the sending a thread's, one still waiting dropped for the next (exhibit.cpp SendLater). Space Giraffe the same;
    Tempest 4000 (51-53 there) the thread alone. With the Deck's delays put in here (MUSEUM_TEST_SLOWREAD=9
    MUSEUM_TEST_SLOWSEND=14): 38 a second the old way (MUSEUM_TEST_ONEWAY=1), 57 the new. A PC: as it was. ON THE DECK
    (the 09:23 walk, 2026-12-22): Space Giraffe, Revolution and Tempest 4000 at 60 presents a second, Neon on; nearly
    every picture a frame late, the link 18 ms a picture, 4-7 % dropped. "The performance actually held up."
  - THE STEAM GAMES STILL RUNNING once left (owner, the same walk: "in the deck menu, I saw all of them still open").
    Not seen from here which step failed. Tempest 4000's log ends at "quitting", just before ExitProcess - which hung
    under Wine for TxK too (it stops the watch's thread first); Space Giraffe's and Revolution's did the same without a
    line. Now all three end by exhibit_front.h End (TerminateProcess), and each says so in its log. Behind that THE REAPER
    (starter.cpp; starter.gd reap): every Steam game the Deck starts, as it is let go or the museum quits - its
    processes of that moment, still there 5 s on, are ended; under Wine its Unix ones too, through Z:\proc (kill -9:
    NOT TRIED, no Wine here). museum.log: "starter: X.exe: 1 let go, closed by itself in 94 ms" / "still running
    ...: ended" / "Unix: n then, n stayed" - READ THESE after the next walk (those at the museum's own quit don't show).
    It takes the place of exhibit.gd's taskkill 14 s on. Test: --x=warp16,sg,tvmenu,sgstop.
  - I, ROBOT AT 51-54, AKKA ARRH AT 55-59 (the same walk's log): Akka held 59-60 until 09:27:17, when Steam's own
    interface (steamwebhelper) went from nothing to 85-108 % of a core and the GPU to 100 %, and stayed so to the end -
    I, Robot was only played with it up (the Deck's menu open?). But the museum had nothing to spare: scripts 6-7 ms,
    films 5-6, drawing 5 of 16.7. Now a game played there (arcade.gd filled(), the Deck alone) stops the films it hides -
    the other three cabinets' and the corridor's wall - and its pictures are read by THE READER, as the TV's are. Here,
    as the Deck: scripts 2.6 -> 1.3 ms, films 2.4 -> 0. The corridor's leaves and light untouched. NOT YET on the Deck.
    Tests: --x=warp24,arcade1,mainprof; arcleave (left at frame 1000), allcabs (all films on).
  - THE 09:45 WALK (2026-12-22): Akka Arrh and I, Robot 60 throughout; Neon behind the TV. STILL IN THE DECK'S MENU, all
    the games - but museum.log has each one closed, Wine's side and Linux's ("Unix: 1 then, 0 stayed"): no process of
    theirs left. WHY, from Steam's own record (steam_watch.gd -> userdata/logs/steam_games.log, the 10:03 walk): "AppID
    27800 PID 113305 was launched outside Steam, using container PID 112842 as root" - a game Steam did not start itself
    counts as running for as long as the CONTAINER it runs in, and that is the museum's. All six left the list in the
    second the museum quit (09:51:18). Nothing about how a game is closed changes it. (Steam's "Exit game" on one of them
    may end that root, the museum: not tried.) Not registering the games at all would need another app id for them:
    Space Giraffe and Revolution are wrapped in Steam's DRM (.bind) and ask for their own; Tempest 4000, Minotaur Arcade
    and Moose Life keep their saves in Steam's storage under theirs. A container each (steam-runtime-launch-client): not
    tried, may not work with one Wine session.
    One thing put right on the way: SteamAppId / SteamGameId stayed set after a game's start, so Neon and the rest went
    under its id: starter.gd own_id. Under Wine the VR stand-in ends its game at once (none ever closed in the 3 s given).
  - GOAT UP DIDN'T LOAD (the same walk): started three times in 20 s; by the times the second one lost its link seconds
    after its start and was tried again only 10 s on - the visitor was gone after 9. Why it went: its log was written
    over. Now the last three logs are kept (vrexhibit.1-3.log), each going is said with its time and pictures, and one
    gone before a picture is tried again after 2 s. Here it never failed (--x=warp16,goat,goatwalk,fakewine).
    ITS DOOR "a bright bloomed out light": not seen so here. Found: the lamp in the Tower's middle glinting white on the
    polished floor just inside the door (its specular 0.04 now); and guards: a head or a colour that is no number is
    not drawn (the glow would spread it), a game's picture nearly all white is said and kept (bright.png).
  - THEIR OWN SAVES (owner 2026-12-22: "treating them like brand new games"): under Proton each Steam game has its own
    Windows (compatdata/<app>/pfx) with its Documents and AppData; run by the museum it had the museum's, empty (Akka
    Arrh's log: its saved size 0 x 0). src/steam_saves.h answers the game's folder calls from its own; steam_games.gd
    SAVES / saves_home says where. All eight games. What they save goes there too: Steam's cloud takes it up at the next start from Steam.
    A copy first: userdata/museum/steam_saves/<tile>/first (once) and /last (each start). No game is ended within 0.6 s of
    writing a save (Settle). What was played in the museum before stays in the museum's prefix, unused.
    Tests: --x=fakewine + MUSEUM_TEST_SAVES_HOME = a folder with Documents and AppData/Roaming in it.
  - THE MOUSE IN AKKA ARRH AND I, ROBOT (owner: "For Akka I use the trackpads as a mouse"): the museum's mouse is the game's
    while played (arcade.gd MOUSE; "MOUS" on the link; src/vrexhibit/told_mouse.h: a pointer of ours, its moves and
    clicks posted to the window). A click no longer steps back there; L3 / E do. --x=arcade0,mousetest,arcsave: a click
    starts the level, the aim follows. Not passed on: keys (a layout that sends keys to the game does nothing).
  - THEIR OWN STEAM CONTROLS (owner: "make it so if we run through steam it uses those control profiles"): Steam gives the pad
    the museum's layout. While one of those two is played Steam is asked for the game's: steam://forceinputappid/<id>, 0
    after (steam_games.gd layout). Works on the Deck by the owner's 15:31 walk
    ("Looking good for Akka's saves and controls"). The other games keep the museum's layout: they get no mouse
    or keys, and one of keys would leave them dead.
  - THE EDITS AFTER THE 15:31 WALK (2026-12-22): R3 on Akka Arrh / I, Robot = full screen and back (arcade.gd FULL SCREEN; all
    of the picture, thin bars on the Deck's 16:10; its prompt goes after 4 s; --x=arcadeN,arcfull). The Vita's views: Held
    (was the second), Closer (was the third), Full screen (vita.gd VIEWS; vitaviewN). Tempest 4000's prompt: no "Its menu".
    THE HOLODECK'S LIGHTSYNTH PANEL: X while the VLM, VLM-2 or Neon is on the great screen - the other rooms' desk (synth_desk.gd,
    room8.gd THE LIGHTSYNTHS' PANEL HERE): their grids and settings, MUSIC; a tab rested on 0.5 s puts that one on the
    screen. One music for it and the glass panel's MUSIC page; the two VLMs hear the track's file (started again for each
    track, the last picture kept up meanwhile), the PC's sound with none; Neon hears the PC. Saved: holodeck_synths.cfg.
    The flat VLM and Neon say their effect now (states "VLM1", "NEON"). The command lines and settings of the VLMs are
    synth_desk.gd's (vlm_args, vlm2_args, tell): the tunnel uses them too; the Zone still has its own.
    Tests: --x=warp23,holosynth0,holodeskN (N the tab), holodeskmusic. Silence = a black VLM: give it music.
  - THE ROOM BOARDS (2026-12-22, owner: "an information board briefly talking about what's in the room ... roughly A3 size with
    our Museum colourway ... click it to zoom in ... information about the era"): nine, boards.gd _places (one table: the
    hall, the plaza, the bedroom's wall, the stairs' top, the void's landing, Space Giraffe's island, the ramp's foot, the
    arcade's wall, the holodeck's door). WORDS: docs/museum/BOARDS.md -> boards.bat (plaques.py --boards, then packed). Read
    with the reader, from 3.2 m (reader.add's reach); one in a hidden room is not read. Stands are walked round. The bedroom's
    Hover Bovver poster moved over the bed's head for its board. Tests: --x=warpN,board_<name>[,boardfar][,boardread].
    THE SAME DAY, after a walk: half as big again (0.66 m; the bedroom's stays A3); the void's on the left coming in; the
    arcade's on a stand, right of the door; the holodeck's left of its door. The void's older boards (BETWEEN THE CONSOLES)
    went, the NUON player stays; the handhelds' panels are cards in the museum's colours (BOARDS.md pocketpc / ipad / vita,
    plaques.py card()), read close too.
  - THE GOAT FOUND ANYWHERE ACROSS THE TOWER (2026-12-22, owner: "when we move too far to the right or left ingame, we lose the
    camera tracking"): it was looked for in a strip 0.8 m wide. goat_eye.gd now looks over the tower's whole front ten times
    a second on a worker thread (1-2.5 ms): white with yellow horns, long and low = the player's, round with great horns = a
    pickup; every goat followed, the likeliest taken. Checked on 340 pictures: 44 of 46 looked over right; hidden behind a
    wedge or an explosion it is lost for a moment, the head stays. Replaces the strip, and the standing-still check below.
    Test: + goatside (run left and right), goatdense (ten pictures a second), without goatbay = from the way in.
  - GOAT UP'S START (2026-12-22, owner: "Play starts and we should look down immediately ... the low tracking is too slow"):
    between games the head rested on a pickup goat halfway up (6.2 m) while the player's appears at ~3.3 m. Now it waits
    looking at STARTS (white that stands still 2.5 s, or none for 2 s = between games) and goes down up to 6 x faster
    than up (room7.gd _follow). Test: --x=warp18,goatbay,goat,goatpics,goatsave,goatstart (a picture every half second).
  - THE HEAD FOLLOWS THE GOAT AGAIN (2026-12-22, from the ramp's bay: "the camera no longer tracks the player-goat"): the strip
    of the picture it is looked for in was a fixed one, right only from the way in. Now it is where the goat's line on the
    tower lies from wherever one stands; its height in metres is found and looked at (room7.gd _goat_y, _follow; down as well as
    up, left be within CALM, not followed in its fall). Test: --x=warp18,goat,goatbay,goatpics[,goatsave] (goatlook: the landing).
  - THE HANDHELDS' PANELS all stand at their left (2026-12-22: the Vita's was in the way onto the catwalk; void_set.gd _column).
  - NEON OVER THE TV (owner, the same walk): picked from the TV's icons, the game's first played frame put the TV and
    Neon back to the void's way (_moods was given `spill` from before _screen); then R3 put Neon over the room and not the
    TV over Neon. Both now switch together (_place_play / _place_void). Seen before and after: --x=warp16,sg,tvmenu.
  - THE 14:21 WALK (2026-12-23, owner: "around 50 in the Neon void"; Space Giraffe "a touch slow").
    PROVEN ON THE DECK (the 16:45 walk; owner: "it feels almost native"): the void with Goat Up on the iPad 58.7 - 60 fps,
    Goat Up 58 - 59 pictures a second (50 - 54 before); Space Giraffe 59 - 60 of 60 shown (41 - 44), the link 6.5 ms a
    picture (18), 0 dropped; TxK 60 of 60 (36 of 57); Tempest 2000 50 - 59 in play (32). Left: single slow frames of
    65 - 120 ms where a place or a game starts. What was wrong:
    THE VOID: 51 - 55 only with Goat Up on the iPad: our scripts 8 - 9.5 ms, the graphics card 4. The iPad's pictures (3 MB)
    were read in the frame's own time; they, the Vita's, the Pocket PC's, Neon's and Tempest 2000's go by THE READER now
    (here: the handhelds 1.2 -> 0.55 ms a frame). Goat Up itself made 50 - 54 of its 60 there, and goes by its frames: 10 -
    15 % slow - its sending waited for the museum's reading, so this should bring it up.
    THE LINK'S 18 MS A PICTURE: most likely the reader's own sleeps - a "150 us" sleep is 1 - 2 ms, one after each piece of
    a picture, and SteamOS's small socket buffer gives it in many. It waits inside the socket now (exhibit.gd _reader_rest;
    --x=slowreader: before). Not to be seen here (the buffer holds a whole picture): READ helper.log's "the link N ms".
    SPACE GIRAFFE'S SPEED: right in the museum. It has no clock, a step a frame (60 and 120 compared: the same picture at the
    same frame), and ran 59.6 - 60 there; but 41 - 44 of the 60 pictures reached the screen, a frame late or more. Outside
    the museum our helper let it run at the screen's rate - double speed at 120: held to 60 now (max_fps).
    TxK IN THE HOLODECK showed 36 of its 57: the even pace (vr_game.gd _pace_step) went to every second frame at 2 %
    missed - 60 at a museum of 120, but 30 at the Deck's. Never under 90 now; its sending is a thread's on the Deck. Test:
    TXKPC_TEST_SEND_MS=16 + txksmall: 33 - 38 a second before, 57 now. Tempest 2000 sent 32 a second: it keeps the clock's
    time all the same (15 s of game in 15.7 s with every picture slowed).
    (warp23,holo2 off the screen with the two MUSEUM_TEST_ settings below: 13 fps, before these changes too - the test's.)
  - THE 11:33 WALK (2026-12-26, owner: Space Giraffe and Revolution "framey and not fullspeed"; the rest good, no launch
    options, Tempest 4000's music plays). Both games made 60 a second and their helpers said so; the museum took 39 - 45
    of them (museum_perf.log "40 new/s of 40"; Tempest 4000 60 of 60). Their speed was right: a third of the pictures
    never left the helper. exhibit_d3d9.h SendRound: a copy the card had not made in 3 ms was to go with the next
    frame - but the next frame's own copy, ready in time, went in its place, and the helper's line counted neither
    ("0 a frame late, 0 dropped"). On the Deck that day about one copy in three was slow.
    Now A FRAME HELD BACK: the first copy not ready in time sets the helper a frame back - each frame sends the one
    before it, at once, and none is passed over; after 180 frames answered inside 2 ms it sends the fresh one again.
    The line says all of it: "in turns: N of M frames sent (a frame late, with none ready, pictures passed over; a
    frame held back now)". Made to happen here (MUSEUM_TEST_SLOWREAD=5 MUSEUM_TEST_SLOWEVERY=3: every third copy 5 ms;
    --x=warp16,sg,sgplay,cadence / grr,grrplay,grrgo): 400 of 600 pictures shown as it was (MUSEUM_TEST_NOBACK=1), 598 -
    600 of 600 now, each on one frame - Space Giraffe and Revolution alike.
    And in the museum (exhibit.gd receive): with all 60 coming, every picture was shown 3 ticks after its own, for
    good - one was taken a frame, and two that had once come together never caught up. Further behind than the steady
    wait asks, the ones already here are taken too (--x=nocatchup: before): 1 tick. A hall game: the same as before.
    SEEN ON THE DECK the same day (owner: Space Giraffe and Revolution both run, "better framerate confirmed"; the
    logs' lines not read).
  - THE 22:34 WALK (2026-12-26, the PC at 4K 120; the play folder's logs read). Owner: TxK PC VR "ran fast ... very
    quick indeed"; Tempest 4000 "no music"; Llamatron's frame counter "read strangely"; Minotaur Rescue VR "a little
    slow and framey"; Batalyx, Polybius, Akka Arrh hard to leave (section 16 LEAVING A GAME has those).
    - TxK PC VR AT TWICE ITS SPEED: started alone (no headset host) Frogacuda's bridge calls every frame a game step -
      measured in the helper: TxkIsSimulation / TxkStartAdaptiveGameplayPass answered yes 120 times a second at 120, 60
      at 60, with --txk-fixed-clock or without; the game's own clocks ran true (1.000). So 2x at 120, right at the
      Deck's 60. Now txkpc_helper.cpp MuseumFrame (THE GAME'S SPEED): a frame is due every 1 / 60 s of the museum's
      ticks (120: every second tick; 144: two or three apart; 60 or less: every one). Its pace line: 60.0 frames a
      second at 120 and at 60. vr_game.gd: TxK's beat is every round(hz / 60) frames, a late picture shown the next
      frame. Run: --x=warp23,holo2,holofire[,maxfps60,cadence].
    - MINOTAUR RESCUE VR: its 8 MB pictures were read in the museum's own frame (scripts 3.7 - 4.6 ms; a picture come
      in two halves a 33 - 45 ms frame) and its helper, on its own clock at the museum's rate, waited on that to send:
      98 - 118 new pictures of 120. Now as the VR games: the reader thread and two pictures held, one shown a frame
      (room8.gd). At 1920 x 1080 here: scripts 2.2 ms, 120 of 120, no long frame (--x=warp23,holo0,holofire; the old
      way: ,noreader,rescuetake - 4.2 - 4.6 ms, 115 - 118, a 33 ms frame).
    - LLAMATRON, THE ST: enhanced it sends a picture every tick, each taking most of a 120 Hz frame to make, and the ST
      is a same_frame game - the museum waited up to 6.5 ms in every frame (scripts 5 - 8 ms), ran at 100 - 110, told
      the game 100 Hz, then 120 again (its log: "locked to vsync (display 100.000 Hz)" / "by the clock (120)"): the
      counter's odd reading. Play itself was sound - 50.1 game frames a second, no VBL missed. Now exhibit.gd A HEAVY
      ONE AFTER ALL: a same_frame game waited for more than 0.3 of a frame on average over 120 played frames is taken
      a frame later (steady 1) until it is put down; the ST's pictures are read by the reader thread too. Checked
      with --x=heavytest (every game heavy: the wall's game even, a tick after its own). NOT SEEN IN PLAY HERE: the
      scripted pad did not get Llamatron into its enhanced play.
    - TEMPEST 4000'S MUSIC: NOT REPRODUCED. A PC's museum runs the Win10 build (xWMA music), the launcher / Steam here
      the Win7-8 one. Scripted (--x=warp19,t4k,t4kgo[,padfire]) its sound session measured 0.05 - 0.57 without a gap
      through the title and 45 s of play, hands off for the last 30. Its saved preferences were unchanged. Open.
  To act as the Deck here: MUSEUM_TEST_SCREEN=1280x800, MUSEUM_TEST_WINE=1 (+ --x=deck,maxfps60; the TV: warp16,sg,sgplay
  / warp16,grr,grrplay; T4K: warp19,t4k,t4kgo,t4kleave, T4K_TEST_HANG / T4K_TEST_SLOW). --x=fakewine writes HKCU
  Software Wine and puts the d3dx files beside the games: take both away after.
  THE VR GAMES' SIZE THERE: 960 x 600. Every Steam game of the museum is now set up for the Deck.
  THE DECK IS HELD TO 60 (owner 2026-12-21: "a rule for Steam Deck mode, capped at 60 for simplicity and overhead"):
  museum_menu.gd: the frame limit starts at 60 there (settings from before: brought to it), another one is warned of;
  the start settings Medium at 85 %. Our own hold comes on only when the museum runs over 63 (main.gd _museum_rate):
  gamescope mostly holds it already. --x=deck,deckcap tries it.
  OPEN: a 134 ms frame as Goat Up starts (57 the next walk; not Wine's settings: it is not one of those games).
  THE SECOND ROOM'S FLOOR (owner 2026-12-21: "grainier and less detailed"): the packed textures. A normal map is
  BC5 there - red and green alone - and old_stone.gdshader read its blue as it was: now made from the other two, as
  Godot's own materials do. Roughness, AO and height (one channel each) were DXT1, its 4-colour blocks the grain:
  tex_pack.gd packs them as BC4 now (the joints are cut out of the AO and height by thresholds). The same with
  and without packing again (logs\floor).
  - THE LOGS LATE FROM THE DECK: the Deck's Syncthing stopped noticing changed files in folders that already existed
    (about 10:08; the rebuilt museum\ still within seconds): they came only with a full rescan, 10-45 minutes on.
    This PC's Syncthing (its API: /rest/db/file) had the Deck's newest version - nothing waiting here.
  BATALYX'S BOX ON IT TOO (2026-12-20): room2.gd bx.use_raw_look(); a face's kept picture is a GPU copy (_keep:
  a SubViewport per face, drawn once). Its native view draws 4 x the C64's pixels (its glides in quarter pixels), so
  its own picture was 4 MB - more than the finished one: the museum 62 -> 75 % of a core. c64lite::SetFineCap (retro8
  --exhibit-raw: 2) caps every fine C64 view at 2 x for the museum (half-pixel glides; the faces and screens are
  under 1000 px wide). A face played: Batalyx's retro8 29 -> 10 % of a core, the museum 62 % as before, its data
  270 -> 100 MB/s; Laser Zone on the wall the same way (113 MB/s). The launcher's games keep 4 x.
  LET GO, AND GONE (2026-12-20, owner from the Deck: Llamatron ran on through the tunnels after L3, and was still heard
  after the museum quit): a picture's send failing (the museum gone mid-send) closed the link at once, so the program
  took itself for a game of its own and ran on in its hidden window. src/exhibit.cpp now only marks the link broken;
  the next WaitTick says the museum is gone and the program quits (every program that sends also waits for ticks).
  Reproduced here 2 in 3 with a hard close (logs: scratch drop.py); after the fix 10 of 10 quit within 0.1 s, and the
  museum quitting with an ST disk playing took Llamatron with it 3 of 3. And a safety net: exhibit.gd ends a program it
  started that is still running 5 s after it was let go (REAP_AFTER; printed when it happens).
- THE STEAM GAMES RUN FROM THEIR STEAM INSTALL (owner 2026-12-20: "this should 'just work' without too much setup for
  a user"; no copies - tools/vrexhibit/prepare.py is gone): Minotaur Arcade (Goat Up VR, Gridrunner 2018 VR),
  Polybius, Moose Life, Akka Arrh, I, Robot. steam_games.gd finds each (any Steam library: its appmanifest's
  installdir) and readies its folder before each start: OUR xinput1_4.dll beside the game (build\vrexhibit\ or
  \1.8\: the whole stand-in - openvr_api.cpp - with Windows' own XInput ordinals, xinput1_4.def: the VR games import
  XInputGetState as ordinal 2, so it loads as they start, before their dialog and windows; Akka Arrh / I, Robot load
  it through GLFW) - as the launcher puts its helpers beside Tempest 4000 and Minotaur Arcade. Not started by the
  museum (no BLC_VR_EXHIBIT: Steam, the owner) it only passes every call to System32's xinput1_4.dll - checked:
  Akka Arrh from Steam loads both, plays. The museum's start adds VR_OVERRIDE = build\vrexhibit\runtime: the game's
  own openvr_api.dll (Valve's) loads our vrclient_x64.dll there (vrclient.cpp) instead of SteamVR, which hands its
  VRClientCoreFactory on to the stand-in already in the game; VR_CONFIG_PATH / VR_LOG_PATH = the exhibit's folder;
  SteamAppId / SteamGameId (Akka Arrh has no steam_appid.txt; Steam must be running). Minotaur Arcade: the
  collection's build\ma\opengl32.dll beside it too, and gr2018_launch.txt the museum's ("VR, a window") until its
  first picture - then the owner's put back (kept in the exhibit's folder; a leftover put back at the next start).
  Why not the runtime alone (2026-12-20): it loads only at VR_Init, after the game's dialog and windows - too late
  for exhibit_front.h (the keyboard), the cursor hooks and the dialog's button; the owner chose the helper DLL in the
  Steam folder over slipping code into the games (antivirus). TxK's VR demo (shipped files) stays the museum's own:
  made by its TxKLauncher at the first use (vr_game.gd _make_txk; Museum\vr\txk). Godot drops an empty argument:
  `cmd /c start "" /d DIR EXE` lost its title, and a quoted EXE (a path with spaces: Steam's) became the title -
  every start now says start "The museum". The Deck later: Proton needs WINEDLLOVERRIDES="xinput1_4=n,b" (the
  launcher's kSteamHelpers do it for Tempest 4000); steam_games.gd is the museum's one place for it.
  Checked: each of the six started from its Steam folder in the museum and sent pictures (Moose Life played, score
  60); Minotaur Arcade's own gr2018_launch.txt came back byte for byte. Museum\vr\minotaur_arcade, polybius,
  moose_life, akka_arrh, i_robot (and txk.kept, the old TxK copy) were no longer used: deleted 2026-12-31.

### History (the entries as they were written, in the old file's order; #### = the section they came from)
- SPIKE 5 (2026-12-16; IT WORKS - first run with the game, the owner's go-ahead; not committed; the owner to walk it):
  FIRST RUN (scripted, 40 s): the copy starts outside Steam's folder (Steam running); the game takes our headset
  (it calls IVRSystem + IVRCompositor only: GetProjectionMatrix near 0.1 far 30, WaitGetPoses, Submit of a plain
  1920 x 1080 OpenGL texture, no bounds); 4,394 eye pictures at the museum's 120 a second (7.7 ms a frame in the
  game); the museum's pad through our xinput1_4.dll picked Goat Up (B) and started it (A); the TOWER STANDS IN THE
  ROOM between the stand's four posts, on the floor, a few metres tall at size x1, and is right from in front,
  close from the side and from behind; its star field fills the volume. The game's window was off-screen.
  OWNER 2026-12-16: THE GAME'S PICTURE ALWAYS WINS OVER THE ROOM'S THINGS, the floor too (no depth test, drawn
  last; key G = the other way): the tower runs down through the floor, where THE PLAYER'S GOAT is (the goat seen
  higher up in the first pictures is not the player - so "A started a game" above is NOT shown by them). No cutout
  to the tower's shape (tried, and wrong: a column of stars, the tower cut at the floor): the whole of the game's
  space, 60 m round the spot. The game takes the head's place across the floor and its turn; moving the game's
  space or the head up / down changed nothing in the pictures (why: not known). Written, parse-checked, NOT RUN.
  NOT DONE: its sound (from the PC, not the exhibit); the picture is a frame behind the visitor's move (the head it
  was drawn for comes with it: not used yet); the volume is a plain box; into the hall; a smoke check.
  A VR GAME IN THE ROOM - Goat Up VR (Minotaur Arcade Volume 1, Steam 906110) playing inside the museum.
  HOW: the game (OpenGL beta) draws for a headset through OpenVR and asks for three interfaces only (IVRSystem_019,
  IVRCompositor_022, IVRInput_005; imports VR_InitInternal2, VR_GetGenericInterface, VR_IsInterfaceVersionValid,
  VR_GetInitToken, VR_ShutdownInternal, VR_GetVRInitErrorAsEnglishDescription). src/vrexhibit/openvr_api.cpp = OUR
  openvr_api.dll (cmake/vrexhibit.cmake -> build\vrexhibit; third_party/openvr/openvr.h = Valve's v1.3.22, BSD;
  every method a logging stub by tools/vrexhibit/make_stubs.py, the ones that matter written): THE MUSEUM IS THE
  HEADSET - the head = the visitor's eye seen from the exhibit's spot ("VIEW", 56 bytes, beside the link's TICK),
  the projection = the museum camera's (BLC_VR_VIEW=w,h,fov), both eyes one eye; Submit's OpenGL texture is read
  back (FBO; multisampled / renderbuffer / bounds handled, untried) and sent as the link's FRAM (+ the head it was
  drawn for). src/museum/vr_stand.* (`vr.bat`): a volume at the exhibit's spot whose shader shows that picture BY
  PLACE ON THE SCREEN - the game's space seen through the volume, right from every side. xinput.cpp = OUR
  xinput1_4.dll: the museum's pad as the game's (GLFW loads XInput by name). tools/vrexhibit/prepare.py = the
  museum's own copy of the game (Museum\vr\minotaur_arcade, + our DLLs, build\ma\opengl32.dll, start = vr); the
  Steam install untouched. Environment: BLC_VR_EXHIBIT=port (47905: 47984-48010 are Sunshine's on this PC),
  BLC_VR_VIEW, BLC_VR_LOG, BLC_VR_HIDE.
  CHECKED WITHOUT THE GAME (a Python stand-in for both ends): the exports cover the imports; init, the three
  interfaces, the projection, a VIEW sent -> WaitGetPoses gives that head.
  UNKNOWN UNTIL IT RUNS: whether the copy starts outside Steam's folder; which methods it really calls (the log:
  userdata\museum\vrexhibit.log); where and how big its cylinder is in tracking space (the stand's size / place
  keys); the pad reaching its game select (B = Goat Up); its sound (plays from the PC, not from the exhibit).
- SPIKES 6 + 7 (2026-12-16, owner: "like a holodeck"; committed): THE GAME TAKES OVER - `holodeck.bat`,
  src/museum/takeover_stand.gd (one room, two exhibits; a game nobody is in closes after 45 s; L3 = out).
  6, THE HOLODECK, WORKS IN SCRIPTED RUNS: Minotaur Rescue VR (Minotaur\MinotaurRescueVR, in place). Our helper
  (src/minotaur/mrvr/mrvr_helper.cpp, MRVR_EXHIBIT=port, MRVR_VIEW=w,h) sends the back buffer at each Present,
  takes the museum's pad (no real pads), keeps its window off the screen, leaves the mouse alone, takes the link's
  volume as FMOD's master (the sound fades with the picture) and closes with the museum. A window off the screen
  presents at 30 a second if it waits for the screen and at 300 if not: it does not wait and the helper holds it
  to the museum's screen's pace (TICK's hz; 120 here). A on the ring: the room goes dark, the game fills the view
  (1920 x 1080, zoomed to fill), the pad is the game's (menus: the stick moves the view, as from the launcher).
  Seen: the menus, the stick moving the view, the fade out and back. NOT SEEN: play itself (my test press chose a
  menu page), a real pad. The game is black for its first ~8 s (its own start). NOT DONE: the head as the look
  (the camera follows the ship, as the owner's mod), sound from the room, into the hall.
  7, THE HAUNTED CABINET, WORKS IN A SCRIPTED RUN (the owner's go-ahead; Steam running): the copy starts, its
  launcher dialog (Normal / VR Mode / 3DTV, shown whatever the command line says) is pressed by our DLL (DllMain's
  thread: "VR Mode", the dialog off the screen), it takes our 1.8 stand-in (calls: the projection, near 0.01 far
  1e6, GetHiddenAreaMesh, WaitGetPoses, Submit of a plain 1920 x 1080 texture), 120 pictures a second; the
  museum's pad (A) went autosave warning -> title -> level select -> PLAY; the cabinet's screen shows it; inside,
  the picture fills the view and L3 comes back to the cabinet. NOT DONE: play told from the menus by itself
  (nothing in the OpenVR log marks it; untried: our xinput1_4.dll noting XInputSetState - rumble - or reading
  the picture), the head's best pitch in play (the HUD sits low with the head level), sound from the cabinet, a
  real pad.
  OWNER 2026-12-16: "Polybius VR on a 2d screen is underwhelming": ON A FLAT SCREEN ITS 2D VERSION, the VR version
  only when the visitor is really in VR (until the museum has a headset: `holodeck.bat --vr`). BLC_VR_FLAT=1: the
  launcher's "Normal" pressed, the exe's SwapBuffers import ours (the window's picture read, the window the view's
  size and off the screen, never really swapped, held to TICK's hz); ClipCursor / SetCursorPos made harmless.
  Ran: 1920 x 1080 at 120 a second, title -> level select -> play by the museum's pad, on the cabinet's (now
  16:9) screen. AND A WARP stepping inside ("sucked in"): the eye rushes at the screen with a roll and the view
  pulled wide, the game's picture swirls and streaks out from the middle (WARP_SHADER), 1.6 s; the same backwards
  on L3. The owner has seen it ("awesome").
  FOCUS (owner: "its window takes focus"): the stand-in and the Rescue helper give the keyboard back to whoever
  had it whenever a window of the game takes it, for its first minute (KeepFocusAway). The launcher's button is
  pressed by WM_COMMAND to the dialog - a BM_CLICK is ignored while the dialog is not active (that broke the start
  once). The cabinet's screen: 16:9, clear of the body (leaning back, its top was inside the cabinet). How it was built: Polybius (906120) is 64-bit
  OpenGL, asks IVRSystem_021 / IVRCompositor_022 / IVRInput_007 = OpenVR v1.8.19 (third_party/openvr/1.8.19;
  openvr_api.cpp built twice - BLC_OPENVR_1_8 -> build\vrexhibit\1.8\openvr_api.dll), VR mode = "-mode 1" (Steam's
  second launch option). tools/vrexhibit/prepare.py polybius -> Museum\vr\polybius (its 1.7 GB data hard-linked).
  The stand: the eye picture, head held still, on the cabinet's screen (the middle 4:3 of it); R3 / T = inside
  (the eye picture fills the view, the right stick / mouse is the head) - BY HAND until play can be told from the
  menus (ideas: the picture, an OpenVR call that only play makes - the log notes each method's first call).
- THE NEXT SPIKES (owner 2026-12-15: worked out on Fable, the rooms then built on Opus). Proposed order:
  1. THE LINK FOR EVERY PROGRAM: the pattern now copied in llamatron / sgr / tripatron (tick -> virtual pad -> pace ->
     read back -> SendFrame, hidden window) made ONE helper beside src/exhibit.* and src/exhibit_pad.h, then added to
     t2k.exe (src/tempest/main.cpp), t3k.exe, txk.exe, t2k_native.exe, d2k.exe, vlm.exe, vlm2.exe, neon (flat). All
     present through SDL_RenderPresent (the Lightshow's show_frames::Publish sits at the same spot in the synths).
     Tempest / Lightsynth are synced from their originals: THE MUSEUM marks, a few lines each. Steam helpers (TxK PC,
     Space Giraffe, T4K: Present hooks in others' programs) left for later.
  2. THE VLM IN DEPTH (the Jaguar hall's set piece): the native VLM (vlm_frame / vlm_blit) draws each frame as echo +
     feedback of the last picture, then the live marks. Take the live marks alone each frame (the screen after the
     live run minus the screen before it) as a second picture on the link; the museum keeps the last ~64 as slices
     in depth, newest nearest - the feedback's zoom becomes real distance, its turn a twist along the stack.
     Slices as alpha textures first (cheap), points for the bright pixels if it wants more body. Open: its music
     (the synths listen to what the PC plays: the museum's own sound would drive it).
  3. NEON AS A CLOUD: native Neon draws through one layer (neon\NATIVE.md, GX: 32-byte vertices with 3D positions,
     matrices, 38 textures, 27 pixel shaders, blend ONE + ONE only). Send each frame's draw list, not its picture;
     the museum draws it additive in the room with OUR camera inside it. To solve: points and lines are widened to
     screen-facing quads in GX (take them before that), the feedback passes are screen-space (replace with the last
     frames' geometry fading), the shaders used by the chosen presets rewritten for Godot. Fallback: its flat picture
     on the inside of a dome.
  4. THE HELD DEVICE: the link out of our touchHLE (a new patch: read the frame at gles present_frame, the museum's
     pad as a virtual pad), then the iPad in the hands (Museum\models\ipad_2.glb, turning for portrait / landscape);
     the same code holds the Vita for TxK (ps_vita.glb, its screen = inner_screen_MAT).
  VLM-2: flat, a big screen (step 1 covers it; needs the Nuon firmware as now).
