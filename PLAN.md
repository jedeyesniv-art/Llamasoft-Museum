# The Bootleg Llamasoft Collection - plan

## The museum (owner's idea 2026-12-15) - first spike done, owner to walk it
- HANDOVER (2026-12-16, nothing pushed): THE SPIKES ARE DONE ON FABLE - ALL COMMITTED; THE ROOMS ARE NOW BUILT ON
  OPUS (owner's plan). Each spike is its own stand (a .bat at the top, a *_stand.gd in src/museum) with a reusable
  part beside it; NONE HAS A PLACE IN A ROOM YET. Their write-ups are below ("SPIKE n"): read one before using it.
    1  the shared link (src/exhibit_link.h, exhibit.gd)                    done
    2  the VLM in depth         vlm_depth.bat   vlm_stack.gd               works; music on the PC
    3  Neon as a cloud          neon_cloud.bat  neon_cloud.gd              "a solid spot, tweak later" (owner)
    4  the iPad                 ipad.bat        ipad.gd, qr.gd             home screen, 9 games, sound, phone QR,
                                                                           pick up / carry / put away
    5  a VR game in the room    vr.bat          src/vrexhibit              Goat Up VR's tower, drawn over the room
    6  the holodeck             holodeck.bat    takeover_stand.gd          Minotaur Rescue VR fills the view
    7  the haunted cabinet      holodeck.bat    takeover_stand.gd          Polybius: 2D on the cabinet, a warp in
  The walk so far (museum.bat): 3D Labyrinth way in -> the first hall (Gridrunner wall, lawn, ten screens) -> Sheep
  in Space corridor -> the second room (Psychedelia wall, Batalyx Panopticon) -> the bedroom (Atari ST, ten disks).
  Every game there has its Back menu.
  NEXT (the build): the Jaguar hall (the VLM set piece, Tempest 2000 / 3000 / TxK, Defender 2000 - their links work);
  each spike into a room (the iPad on its table with the QR display, the Goat Up tower, the holodeck ring, the
  Polybius cabinet); the Vita in the hands for TxK (not started).
  THE OWNER HAS PLAYED: the VR tower ("very cool"), the holodeck stand and the cabinet (the 2D version, the warp, the
  16:9 screen, focus). NOT YET with a real pad as far as reported: vlm_depth, neon_cloud, ipad.
  OPEN IN THE SPIKES (each one's entry has more):
    - Polybius: stepping inside is BY HAND (R3 / T) - play is not yet told from the menus (untried: our
      xinput1_4.dll noting the game's rumble calls; reading the picture). Its VR version (--vr) waits for the museum
      in a real headset; its head's pitch in play is untuned.
    - Sound from the exhibit, not the PC: Goat Up, Polybius, Minotaur Rescue (Rescue's volume follows its fade; the
      iPad's already comes from the device).
    - Goat Up: the picture is a frame behind the head (the head each picture was drawn for comes with it, unused);
      why the tower's height ignores the head's is not known.
    - Minotaur Rescue: play itself was not seen in my runs (menus, the view moving, the fades were); the camera
      follows the ship (the owner's mod) - the visitor's look as the head is not tried.
    - The iPad: Caverns of Minos, Five A Day, Super Ox Wars not run; the phone page not opened from a phone; Back
      menu and scores not wired.
    - Neon: the layer sheets show as squares (a stand-in picture); frame rate at 4K from Neon's eye.
    - No smoke check covers any stand (they need a window). Steam games (Minotaur Arcade, Polybius): ASK THE OWNER
      before starting one on their screen; Steam must be running; the museum's copies are made by
      tools/vrexhibit/prepare.py [polybius] into Museum\vr (git-ignored, never shipped).
    - Ports: 47860-47875 the iPad, 47905 Goat Up, 47906 Rescue, 47907 Polybius (47984-48010 are Sunshine's here).
  Waiting on the owner's pad: the bedroom's disk box (take / put back), the three mouse-built disks (Super Gridrunner,
  Trip-A-Tron, Colourspace), menus in the Panopticon and on the lawn, a real pad plugged in while a linked program runs.
  Small things open: Colourspace's disk label, panel years that are guesses, the two Psychedelia smoke pictures to
  bless, psychedelia-c64.prg into res/gamefiles.tsv, real film recordings (owner, record.bat), the tick's volume in
  the seven newly linked programs, placing the VIC-20 / C64 / Vita / iPad models.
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
  the recording free in the UK, not in the US (to the 2040s). WHICH SHIPS: the owner's call, not made yet.
  Owed in res/credits.txt when the museum is more than a spike: Godot, the recording.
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
- THE WALL'S VERSIONS (owner 2026-12-15: "any of the Gridrunner or Matrix games ... cycle them on X"): main.gd
  WALL_GAMES - Gridrunner VIC-20 (first), C64, Atari 8-bit, Matrix VIC-20, C64, C16 - through Screen's versions
  (links on 47810 +; _wall_changed after each X: the link, the crop, the floor's mirror). Each has its measured crop (WALL_CROPS, from the game's own pictures: --x=walldump with --auto-play --wall=<id>); the five others use their picture edge to edge, so a thin black band stays at the sides. Films: 30 s scripted placeholders; Matrix C16's sound ran dry 79 times while recording (to look at). The panel
  years for the Atari and the Matrix versions are guesses. Checked in pictures (--x=nextver at the wall's mark).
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
- EVERY GAME'S BACK MENU in the museum (owner 2026-12-15): Back (Backspace) while playing opens the game's own settings
  menu in its picture, worked with the museum's pad. retro8 had it already (its virtual pad; the whole window is sent).
  llamatron / sgr / tripatron: src/exhibit_pad.h (exhibit::VirtualPad - an SDL virtual pad fed from the tick, for menus
  that poll an SDL_Gamepad; it sets SDL_HINT_JOYSTICK_ALLOW_BACKGROUND_EVENTS: a hidden window gets no pad input
  otherwise - Super Gridrunner's menu stayed shut until then). Back no longer stripped in their links. sgr / tripatron:
  THE MUSEUM marks, not in their originals - keep through a sync. The bedroom: a game that quits from its menu gives
  its disk back (st.lost). Tests: --x=stN,stmenu (the bedroom), --play=N --x=back (a hall screen; the scripted player
  is switched off then - its A closed the menu and looked like a fault).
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
  THE WALLS: Ancipital and Iridis Alpha (north), Return of the Mutant Camels and Mama Llama (south; "Camels c64"
  in the design read as Return - ask), ordinary Screens 8 x 6 m with placeholder films; Mama Llama has two blank
  cards beside it for the Zzap! review and Jeff's answer (to come: pictures and text).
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
- THE iOS ROOM, the plan (owner 2026-12-15, for later in the list): "literally just an iPad on a table". The nine
  Minotaur games play on an iPad MODEL: picked up, it goes into the visitor's inventory, to be pulled out anywhere
  and played in the hands. Controls: the STICK (these games are tuned for stick control already - touch was added
  late), and the real phone as its touchscreen as now (--touch-remote, port 8765). To build: a picture link out of
  our touchHLE (a new patch, sending frames as src/exhibit does - the main job), the held iPad (a screen on a
  model fixed to the view, turning for portrait / landscape games), an iOS game counting as one of the running
  games. Spike order: the picture link with one game on a flat test screen, the held iPad, then the table.
- THE BIG WALL IS GRIDRUNNER VIC-20 (owner 2026-12-15: "much better" than the C64's): gridrunner_vic20_native,
  the default of main.gd, record.gd, record.bat and museum.bat; its film a 30 s placeholder
  (Museum\loops\gridrunner_vic20_native.ogv; the C64 one is still there, unused).
  CROPPED to what the game uses (main.gd WALL_CROP, measured from a picture: the content is the picture's x 0-0.96,
  y 0.08-0.85) and the screen has that shape, 16.6 x 10.3 m (was 15.24 x 11.43), never stretched; the floor's
  mirror takes the same crop. Another --wall game: its whole picture with black beside it. The room's light from
  the wall still reads the whole picture (its four columns a little off).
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
- Not yet: the game's sound comes from retro8 itself (not from the screen's place); no VR; walls are not solid beyond
  the hall's bounds, columns and the flowing walls; shared memory / in-process hosting instead of TCP; the screen's
  own CRT look. Found: Gridrunner C64 native takes ~7 ms a frame on its TITLE screen (1.5 ms in play) - pictures
  there come a museum frame late ~40% of the time; to look at in retro8 (it is the same without the museum).

## Robustness first, then polish, then porting (owner 2026-12-15)
- Taken stock 2026-12-15: ~290k lines of our own code, ~15 programs started by the launcher, the shared files copied
  up to 6 times across the folds, little test coverage. Owner's order: (1) the smoke run + the shared kit NOW, (2) back
  to the per-game polish passes, (3) LATER the porting work (Linux first, then Android): each program also as a
  library with an entry point (desktop keeps its exes), a small platform layer (from Lightsynth's mac_proc.h), shaders
  cross-compiled (SDL_shadercross: DXIL + SPIR-V + Metal), CMake presets, PORTING.md. Tempest / Lightsynth programs
  ported without touching their sources where possible (else in their originals first). New code stays portable.
- (1) DONE 2026-12-15: tools/smoke_all.py (102 checks, every tile covered or skipped with a reason; baseline approved
  in tests\golden); D2K on the shared settings / runlog / pixfont / controls / crt (crt::SetPsyDefaults keeps its
  0.3 / 0.1 trails), llamatron on the shared pixfont; 10 copied files removed. Smoke run: all SAME after.
- Found on the way: retro8's sgr_amiga row needed the PUAE core, not built here (the tile runs sgr.exe): dropped
  (owner 2026-12-15). Next for the kit (when worth it): D2K's menu (an older copy of src/menu) onto the shared one; llamatron's crt has
  per-game looks the shared crt lacks.
- Cleanup DONE 2026-12-15 (owner): no orphan sources (every file built or included); clang's unused check and a
  reference count over the launcher / retro8 found only A8Start, FloorDiv8, an unused colour and a constant: gone.
  retro8's Amiga (PUAE) support removed (nothing left to run on it). The launcher's header brought up to date (the
  "unused Gridrunner code" is the Gridrunner fold's, in use). Gridrunner's views are live (its games), not templates.
  Left for packaging: tools/package_collection.ps1 / steam_art.py still name grios\.
- Tiles 2026-12-15 (owner): Defenda / Torus Two / Rox 64 on their twins' tiles; Blitzkrieg, Superdeflex, Headbangers
  Heaven added - and all three native (owner: "as smooth as possible"): Blitzkrieg on vic20lite (pass clock, glides),
  the two Spectrum games on zxlite, our own 48K Spectrum (floooh/chips' Z80; NOTES.md "The new games native"):
  Superdeflex's Sid glides (no blink), Headbangers' Chico and hammers glide. Owner's pad test next.
- The credits page DONE 2026-12-15 (Back > Credits; res/credits.txt - owner to read it through). Packaging: the
  licences folder rebuilt for everything; Nuance's licence checked.
- The game files folder DONE 2026-12-15 (NOTES.md "The game files folder"): "Game Files" beside the launcher, any names
  - sorted by content into the library; tools/gamefiles.py byo makes the bring-your-own folder. Later: files inside
  zips. For the Lightsynth Collection: Colourspace ST's blank starting presets.
- DualSense DONE 2026-12-15 (owner's test with one to come): Deflex / Hover Bovver 2 and Minotaur Rescue VR read
  PlayStation pads (src/pshid.h); the names on screen follow the pad in use (pads::Say). NOTES.md "DualSense support".
- Master volume DONE 2026-12-15: every program the launcher starts follows it except Trip-A-Tron / Colourspace ST and
  Gridrunner++ (their originals' change first) and the Steam games; the loudness table covers every 8-bit version
  (NOTES.md "Master volume for every game").
- Release decisions (owner 2026-12-15, CLAUDE.md): next master volume, DualSense, self-update, credits page, one
  roms / bios folder + the bring-your-own pack tool, packaging; high scores later; the name still open.

## Where we are (2026-12-06)
- Project set up: decisions in CLAUDE.md, local git initialised (nothing committed yet - owner asks).
- Foundation done: C:\Gridrunner's tracked source copied in (git archive of 66fdb2c), SDL copied, vice-libretro
  (branch llamasoft-vice, our 2 patches) and atari800 cloned from Gridrunner's pinned trees; fuse + mwenge's
  disassemblies fetched by tools/get_third_party.sh. Removed: Super Gridrunner / Amiga (src/sgr, musashi, PUAE),
  the GR2018 mods (src/ma), the Revolution helper (src/grrev), Gridrunner++, Gridrunner iOS, their art.
  Builds clean (build.bat -> build\llamasoft.exe + retro8.exe). Cores in build\cores were COPIED from
  C:\Gridrunner\build\cores (same pinned + patched sources); tools/build_cores.sh not yet run here.
- The collection's name lives in src/collection.h (working name).
- retro8: games8.cpp holds the 12 emulated versions (10 games); every Gridrunner per-version rule cleared to the
  defaults. Version::member added (a zip holding several programs: Hellgate C64). Headless smoke: all 12 boot to
  their title screens (logs\smoke). Launcher: one row of panels, our 10 games + MORE LLAMASOFT, no covers yet.
- Images: Ancipital's d64 is a COMPILATION (Dropzone first, Danger Mouse, Jet Power Jack ...) and Iridis Alpha's zip is
  truncated - both replaced by mwenge's orig/ programs (C64\ancipital-c64.prg, C64\iridisalpha-c64.prg, staged via
  quarantine\). mwenge's orig/ files match our AMC, Hellgate VIC-20, Mama Llama, Revenge byte for byte; Hover Bovver
  differs (ours 11238 bytes, his 16449 - packed vs not? check before its native port).

## Native Laser Zone VIC-20 (2026-12-06) - details in NOTES.md
- laser_zone_vic20_native (retro8 kVic20LaserZone + src/native/lz20_view): plays on vic20lite; checked against VICE
  (speed via the death sequence's delay loops, sound RMS, screens). vic20lite: $900F per raster line (the death
  flash's stripes), --pcprof. Our disassembly disasm/laserzone_vic20.asm (tools/trace_dis.py, tools/busy_replay.py).
- Even pace: pass clock $2150 / 306 cycles (gun steps every 2.90 frames exactly). Run-ahead, save states, Enhanced
  switch: the shared machinery. Smooth look: guns (steps by default, ship_motion), shots and aliens glide (all decoded;
  in steps the view is the original picture but for 4 single frames in 19000).
- Waiting for the owner's batch test (stick read once a ~2.9-frame cycle: the light-push feel; PAL vs NTSC choice).

## Owner's game-by-game pass (2026-12-10: "making the 8-bit games great")
- Laser Zone VIC-20 + C64: CHECKED OFF by the owner 2026-12-10 ("really good").
- Attack of the Mutant Camels (now): the ship's movement wasn't smooth - fixed in amc_view (every sprite glided per
  axis between the game's writes, 4x finer picture; NOTES.md "AMC: the ship's glide"). Waiting for the owner's pad test.
- Hover Bovver (now): options screen X / Y / B = F1 / F3 / F5, its text says so; A skips the mower scene (NOTES.md
  "Hover Bovver: the options screen's pad keys ..."). Waiting for the owner's pad test. Pace: right as it is (owner).
- Mama Llama (now): the title / map were purple - a start-up race in the original, fixed as a bug fix (NOTES.md "Mama
  Llama: the purple title ..."). Pad: done (NOTES.md "Mama Llama on the pad": title X preset, map X / Y / B = F1 /
  F3 / F5 with the legend rewritten, Y = F7 abort in a wave). Map cursor: one push = one step, the arrows glide (NOTES). Wave picture: the scroll's -14/-6/-6/+2 drawing fixed (row latch), sprites no longer over the side borders (all C64 natives; NOTES). In-between pictures on a 60 Hz+ display (as Iridis Alpha): done - owner's look to come. Menu: Music on / off (the game's own switch). "Finally playable" (owner 2026-12-11: make the most controversial Llamasoft game more playable, on our native one - the game's own code, not a remake): 1. twin-stick KillDroid DONE (Enhanced menu "KillDroid": right stick flies it, left stick runs / jumps / sits, at once; NOTES.md "Mama Llama: the twin-stick droid") - owner's pad test to come. 2. the map's pick a square DONE (Enhanced menu "Map: pick a square"; d-pad = our highlight from home, A = the route replayed backwards as the game's slides; the free move out of home made on arrival; NOTES.md "Mama Llama: pick a square") - owner's pad test to come. 3. the map's readout DONE (the highlighted square's planet, gravity, aliens of 57, and what A would cost, in the game's own font; NOTES.md "Mama Llama: the map's readout") - owner's look to come. 4. the devices made clear DONE 2026-12-11 (NOTES.md "Mama Llama: the devices made clear": direct plant / collect with Y / B from the highlight, the hidden counts shown, tips beside the device icons, small counts on device squares, the key lines fixed) - owner's pad test to come. 5. the map's clock and penalties shown (TIME LEFT / PENALTIES LEFT above the strip; both per visit; how-to corrected; NOTES.md "Mama Llama: the map's clock and penalties") DONE 2026-12-11. 6. the droid's right-stick input analog DONE 2026-12-11 (any angle and push, delivered at the game's own read frames; the movement untouched; NOTES.md "Mama Llama: the droid's input made analog"). The droid's movement: kept as the game's (owner 2026-12-11: "the droid movement is good actually, we'll keep that for now"). 7. a real pause (Start in a wave: the frames not run; any version) DONE 2026-12-11. 8. wave hints DONE 2026-12-11 (read from the game's alien records: the map's middle tip and the pause screen; NOTES.md "Mama Llama: the wave hints"). Rewind: dropped (owner 2026-12-11: "not so useful in this game"). How to play: docs/howto/mama_llama.md (2026-12-10; from the original book - C64/mamallama-manual.pdf,
  gamesdatabase.org's scan - checked against the code and runs). Waiting for the owner's pad test.
- In-between pictures for the rest (owner 2026-12-10, order): Ancipital (now: done - every sprite between its two
  pictures, the walk glide kept; NOTES.md "Ancipital: in-between pictures"; owner's look to come; pad X = H hint, LB = D music, menu Music on / off), then Revenge of the
  Mutant Camels (now: its sprites glide - rmc_view, new; NOTES.md "Revenge of the Mutant Camels: sprites glide";
  owner's look to come; the skyline glides too, a quarter pixel at a time), then Batalyx as a special case (six sub-games, each drawn its own way): DONE 2026-12-10 (commit b6ae88b; see the Batalyx entry below) - owner's look to come.

- New games (owner 2026-12-10, NOTES.md "New C64 images"): Sheep in Space added as HCR's crack (owner: the second
  exception) - emulated + native. Its native's treatment done 2026-12-10 (NOTES.md "Native Sheep in Space": pace,
  smooth scroll + gliding sprites, A / X / Y / B on its title and options screens): waiting for the owner's look and
  pad test. Metagalactic Llamas C64 (GameBase, uncracked): added too; its native's treatment done 2026-12-10 (NOTES.md
  "Native Metagalactic Llamas": pace, gliding sprites, A / X / Y on its title; the high-score name on the stick,
  both versions) - waiting for the owner's look and pad test.
- Mutant Camels 2 (owner 2026-12-11) = Return of the Mutant Camels (C64, 1987, Mastertronic): an uncracked tape found
  (Ric64's C64 Tape Archive), C64/romc-c64.tap; emulated version romc_c64 boots to its title (NOTES.md "Mutant Camels
  2"). Load time fixed 2026-12-11: C64/romc-c64.prg (tools/romc_extract.py: the game as the turbo leaves it, unpacked,
  injected straight into RAM) - the game starts at once, title right after VICE's start-up screen (was ~6 minutes). Launcher tile done 2026-12-11 (after Iridis Alpha). Native treatment done 2026-12-11 (NOTES.md "Native Return of the Mutant Camels": opened borders - c64lite's border flip-flop, sprite lines, pass clock as VICE, smooth clouds / statues / ground / sprites, Start = fire) - waiting for the owner's look and pad test.

- New VIC-20 games + Atari Hover Bovver (owner 2026-12-13; NOTES.md "The owner's downloads of 2026-12-13"): Abductor,
  Traxx, Rox III, Metagalactic Llamas VIC-20 and Hover Bovver Atari 8-bit added EMULATED, launcher panels (Abductor
  after Andes Attack; Traxx, Rox III after AMC; Metagalactic Llamas moved to 1983 for its VIC-20 version). Skipped
  (owner): the BASIC games Deflex VIC-20 (1981) and Blitzkrieg (1982); the ST "RMC2" (a crack disk's Revenge we have).
  Covers done 2026-12-13 (Everygamegoing fronts; Rox III's Spanish tape). To do: video auto measured per game (VIC
  default NTSC), pad keys per game, then native ports (Metagalactic Llamas VIC: mwenge's source).

## Batches (owner 2026-12-06: games done in batches, the owner tests a batch at a time)
Each game in a batch reaches "ready to test": checked against VICE, even pace, smooth look, run-ahead, save states,
the Enhanced switch. The owner tests the batch; fixes go in while the next batch is built.
- Batch 1 (small ones): Laser Zone VIC-20 (ready) + C64 (ready: c64lite got sprites, collisions, sprite DMA - see
  NOTES), Andes Attack VIC-20 (ready: smooth scroll + ship), Hellgate VIC-20 + C64 (ready: one view for both). BATCH 1
  DONE - to the owner for a pad test.
- Batch 2: the bigger C64 games. Decode sheets (read-only agents, owner OK'd 2026-12-06): disasm/<game>_decode.md for
  Ancipital (done), Batalyx, Hover Bovver, Iridis Alpha, Mama Llama. Attack of the Mutant Camels: ready (smooth
  mountains, pass clock). Revenge of the Mutant Camels: ready (PAL only; c64lite fine X scroll + row latch: the
  skyline scrolls as on VICE; pass clock). Hover Bovver: ready (sprites glide, F7 start key, pass clock). Ancipital:
  ready (walk glide, step clock). c64lite VIC work done (per-line $D011 / $D024: Y scroll, 24 rows, bitmap, ECM,
  invalid; sprites by line). Mama Llama: native ready (as VICE PAL; jump glides; pace the original's).
  Batalyx: native ready (PAL; B2 / B4 fixed under Enhanced; Syncro II sphere glide).
  Iridis Alpha: native ready on the CRACKED image (star-field glide; the bonus crash fixed - checked in play; the book's "Reappearing Enemies" bug fixed too - NOTES; smoothing pass 2: planets drawn between frames (no 50/60 Hz judder), ships / gilby glide, row latch - NOTES). BATCH 2 DONE (2026-12-06) - to the owner for a pad test. New shared pieces: games8::NativeFixes + setting
  bug_fixes (Enhanced), c64lite::SetObserverInIrq / SpriteRegAt / SetSpriteShowOffset / SetSpriteDrawOffset(from_line),
  glide::Observe max_step, lr_host keyboard callback (VICE gets --key / start keys). Checked afterwards: Laser Zone C64's
  301-frame picture dump still byte-identical, AMC's scroll measure unchanged.
  Owner answered (2026-12-06): Iridis ships as the crack; bug fixes for everyone (bug_fixes, Enhanced on or off, VICE
  too) - done; PAL / NTSC the slower - done (video = auto: C64 PAL, VIC-20 NTSC). Hover Bovver's pace (15.4 passes a frame): owner 2026-12-10 "just right" - leave it. Needs a clean
  original tape image (quarantine hunt) before release.
  - Iridis Alpha (sheet done): the bonus-phase crash is ONE BYTE lost in tape mastering - RAM $BFFF holds $BD, must
    be $A2 (LDX #$07; mwenge bonusphase.asm ~2147; iatheory): losing the bonus (8th wall hit) -> "NO BONUS" 5th frame
    runs LDA $A907,X / PHP -> stack off -> crash. Fix: poke $A2 at $BFFF once depacked (PC first at $4000).
    Our image (mwenge's orig) is a 1995 tape CRACK (Deadbeat/The Sharks intro, waits for fire): against "clean
    originals only" - find a clean original (quarantine hunt). Native needs c64lite per-line VIC ($D016 / $D011 fine
    scroll, 38 col / 24 row, invalid mode), sprite multiplexing by raster line, collisions at the line: the biggest
    port - last in batch 2. Its scrolls are already smooth; no even pace (all work in raster IRQs, PAL).
  - Hover Bovver (sheet done): use the owner's image (two-stage packed; unpacks to mwenge's $6000-$9FFD). Stick on
    PORT 1 (VICE row fixed). Starting needs F7 on the options screen: lr_host doesn't handle
    SET_KEYBOARD_CALLBACK, so VICE gets no ordinary keys (--key never reaches $C5) - fix in lr_host (+ a start key).
    Main loop $9082, flat out (fixed ~640-cycle delay a pass); everything moving is a sprite stepping 2 px every N
    passes - glide the sprites; the mown cell shows a cell ahead of the mower (show it as the mower crosses).
  - Mama Llama (sheet done): packed (SYS 2074 -> $4000; also puts title tunes at $E000-$ECFF: run the real file).
    Level loop $41D7 flat out; raster chain $20/$60/$A0 does the scroll (fine X), enemies, zapper - smooth already.
    Coarse: the jump Y (f46AD, $46AE/F) and kids' X ($46AB/C). Needs F1 to enter a level (VICE: no keys - as Hover
    Bovver). NTSC risk: a wrap frame's IRQ may overrun an NTSC frame - maybe pal_only (check in VICE).
  - c64lite VIC work these need (RMC, Iridis Alpha, Mama Llama): per-line $D016 X fine scroll + 38 columns, $D011 Y
    scroll / 24 rows, ECM ($D024), invalid mode (black), sprite registers per line (multiplexing) + collisions by line.
  - lr_host: SET_KEYBOARD_CALLBACK done (key changes sent each frame) - VICE Hover Bovver now starts with F7.
  - Batalyx (sheet done): unpacks to mwenge's build exactly. All logic in raster IRQs (no even pace; observe each
    sub-game's handler). Bugs: B1 NTSC overrun (-> PAL only, done for VICE); B2 Syncro II: any key sets the game byte
    ($AAAA: 5 NOPs fix); B3 Iridis Base wait loops ignore 1-6 / F7 / timer; B4 RESTORE during the poster swap crashes
    ($FFFA/B -> $E9 $4C). Needs c64lite per-line registers + sprite reuse + bitmap (title). Glides: Syncro spheres /
    cursor, AMC II ship Y.
  - Ancipital (sheet done): packed (SYS 2061 -> $4000); flat out; the player's walk is the only uneven motion.

## Owner's quick test (2026-12-06) - answers / fixes
- Andes Attack: no fix - the original never stops (stick toward the facing = thrust, away = turn, let go = slowest).
- Laser Zone C64 fire: fixed (c64lite VIC colour registers read back with their unused bits set - the charge
  INC $D025/$D026 compares).
- Hellgate VIC-20: its 25 x 30 screen at origin 10 / 24 is a PAL layout - both rows pal_only; vic20lite places the
  screen by $9000 / $9001 (picture now 416 x 248, screen at 32, 32); native rect (16, 4, 400, 240); VICE: crop off
  (FillBorder) + FillBox (32, 20, 400, 240). Hellgate C64: the game uses 35 columns - rect / box 280 wide.
- Hover Bovver: fire on the options screen ("USE F1,3,5 ... F7 TO START", $0591) sends F7 once released (port 1 fire
  shares the keyboard lines); Start still sends F7. Both versions checked.
- Start-up skip (games8::BootSkip, skip_intros, Enhanced, C64 native): Batalyx fast-forwards its ~1500-frame
  decruncher to TS_Loop2 $C021; Iridis Alpha its ~750-frame depacker to $0127 - the crack's text screen (kept) shows
  steady, then the title on its own.
- Batalyx (2026-12-10, now in hand): controls audit done (each sub-game's stick / fire / keys: MANUAL.md + disasm/batalyx_decode.md). Sub-game
  switcher DONE (held RB = pause + radial menu over a pixel-crunched picture, stick picks, release switches; LB = next;
  no F7 - quit from our menu): owner's pad test to come. Title X = F1 level / Y = F3 strobe and Psychedelia's
  X / Y / B = S / C / F1 DONE (texts rewritten). In-between pictures DONE for every sub-game (AMC II's
  horizon, Iridis Base's landscape, Cippy's corridor, all sprites, Syncro II's cursor): owner's look to come.

## Next (tidied 2026-12-11: what is really open)
0. The coverdisc's early games (owner 2026-12-14: the mosaic's spare spaces; "native treatment for all, with control
   checks"): Deflex V, 3D Labyrinth, Ratman, Defenda (its own tile), Rox 64 - DONE 2026-12-14: tiles, dates, covers,
   icons, native versions with smooth views where something moves, every key on the pad, bug fixes (Rox 64's start
   race, Ratman's NTSC screen). NOTES.md "The coverdisc's early games, native". 71 tiles: one spare. Owner's pad test.
1. Pad tests: the owner plays as we go (2026-12-11: "assume pad tests and I'll say when something isn't good") -
   fixes go in as reported; no separate test pass.
2. Mama Llama "Finally playable": DONE 2026-12-11 (twin-stick / analog droid, pick a square, the readout, the
   devices, time and penalties, a real pause, wave hints; rewind dropped by the owner) - the owner's pad test.
3. Covers: every 8-bit panel has one (Return of the Mutant Camels 2026-12-11: the owner's scan of Mastertronic's
   "Revenge II" ST front, the C64 tape's painting). Mama Llama's and Metagalactic Llamas' scans are small.
4. Launcher: GRID / MOSAIC / LIST views + filters (owner 2026-12-14, CLAUDE.md). Order: (a) the catalogue; (b) list
   view; (c) grid; (d) mosaic + icons (8-bit: a game sprite; iOS: its icon; modern: its Windows icon; Gridrunner: the
   covers' ship icons). Pad (owner 2026-12-14): X = next version, Y = favourite, LB / RB = shelves, LT / RT = view,
   Start = filter + sort overlay, Back = menu (Add to Steam moves in there).
   (a) DONE 2026-12-14: src/catalogue.cpp (NOTES.md "The catalogue": sources, dates still in doubt, draft series);
   the strip now in release order with the catalogue's info lines.
   (b) DONE 2026-12-14 (owner's look + pad to come): the list view, the default (setting view = list | strip; LT / RT
   or V switch; also in the Back menu). Up / Down = games (held on the pad: repeats), Left / Right = a year at a
   time, X = next version (the strip too). NOTES.md "The list view".
   Favourites + shelves DONE 2026-12-14 (owner's look + pad to come): Y = favourite, LB / RB = shelves (All,
   Favourites, each machine, Steam, More), MORE LLAMASOFT now 4 link panels on its shelf (the promo panel and its
   overlay list are dormant: remove with the Gridrunner leftovers), Add to Steam in the Back menu (hidden until
   art\steam exists - packaging). NOTES.md "Favourites and shelves".
   (c) DONE 2026-12-14 (owner's look + pad to come): the grid, now the default view; LT / RT cycle Grid -> List ->
   Strip. NOTES.md "The grid view".
   (d) DONE 2026-12-14 (owner's look to come): the mosaic (LT / RT: Grid -> Mosaic -> List -> Strip) + icons
   (tools/mosaic_icons.py -> art/panels/icons; NOTES.md "The mosaic and its icons"). Every game has its icon (the
   owner's picks in the tool) but Moose Life (not installed here: cover crop until it is).
   (e) DONE 2026-12-14 (owner's look + pad to come): the filter + sort overlay on Start (Tab on the keyboard; Start
   no longer starts a game - A does): shelf, series, decade, hide missing; sort by release (oldest / newest), A to
   Z, recently / most played (plays counted from now: played_<id>); the view. NOTES.md "The filter and sort".
   The dormant MORE overlay (the old promo panel's list, --more=N) removed 2026-12-14; the Gridrunner iOS leftovers
   went with the Gridrunner fold.
   Then remove the dormant Gridrunner-only code. Gridrunner's views src/native/gr*/mx/vr* are still compiled as
   templates - drop each once unneeded.
5. Fold in the other collections one by one (CLAUDE.md 2026-12-08: this repo is the new home). Done: Llamasoft on
   the Atari (2026-12-08; its release packaging of Atari\ and d2k_art still to do). The Gridrunner Collection
   (2026-12-14, NOTES.md "The Gridrunner Collection folded in": its 8-bit games on retro8 with our vic20lite /
   atarilite fixes, sgr.exe ST + Amiga, Gridrunner++, the Steam fixes built here; owner's pad test to come). Defender 2000 (2026-12-11): 2000 mode's enemies now matched by the game's own object slots (flicker / shifts, worst in the wide zones; docs/atari/D2K.md). Minotaur Project (2026-12-11, in progress: source + build + the nine panels with their menus and the phone QR code done, the owner's MPR saves / scores / achievements copied into build\userdata\minotaur; covers from each game's own icon (tools/minotaur/make_icon_covers.py); to do: high scores + achievements in the launcher, the stale grios code removed). The Lightsynth Collection
   (2026-12-14, NOTES.md "The Lightsynth Collection folded in": its nine programs as tiles, the Lightshow through
   lightsynth.exe hosted, history + manuals in the info panel, the firmware / dashboard drop; owner's pad test to
   come; the Steam-backed Neon Rev only checked inside the Lightshow). The Tempest Collection (2026-12-14,
   NOTES.md "The Tempest Collection folded in": Tempest 2000 native / Jaguar / 2500, Tempest 3000, TxK Vita / PC beta /
   VR as tiles, its helpers built here; arcade Tempest dropped (owner). The T3K disc compression offer is in; the
   owner's saves copied). Space Horse (Tempest 2500) is its own tile. For a clean machine's Neon
   build: tools/lightsynth/get_neon_sdk.sh (fetches + builds ReXGlue: never run - ask the owner first).
6. Master volume for every game in the pack (owner 2026-12-08: at the END).
7. Packaging: tools/package_collection.ps1 still Gridrunner's - adapt (Gridrunner\ files, sgr.exe, grpp\, ma\,
   grrev\ now ours; no grios\; play folder
   C:\JohnGames\BootlegLlamasoftCollection; release = one bundle with every collection). Also tools/steam_art.py,
   github_art.py, more_art.py, launcher_sounds.py, README / licences. Then (owner 2026-12-11) the first push.

Done and kept for the record:
- Every 8-bit game native (batches 1-2 and the new games; 2026-12-06 .. 2026-12-11). The 2026-12-13 games too:
  Abductor, Traxx, Rox III, Metagalactic Llamas VIC-20, AMC and Hover Bovver Atari 8-bit (NOTES.md "Native versions
  of the 2026-12-13 games"; owner's pad test to come; the vic20lite / atarilite fixes go to Gridrunner's games when they are folded in
  here - owner 2026-12-13: not ported back before that).
- The catalogue hunt (2026-12-11): added Sheep in Space, Metagalactic Llamas, Return of the Mutant Camels, the Atari
  8-bit AMC. SKIPPED by the owner: Rox, Abductor, Traxx (bad); Metagalactic Llamas VIC-20 (too like the C64); Amiga
  versions (too like the ST); DOS Llamatron 2112 (ours better); Mutant Camels '89 (leave it to the Jeff Minter
  Story); pre-Llamasoft ZX81 games; Unity (doesn't exist). Defenda = Andes Attack (owner's belief). The Atari 8-bit
  AMC is a camel game of its own, not Gridrunner (NOTES.md "Attack of the Mutant Camels, Atari 8-bit").
- Steam panels (2026-12-08): all 9 Llamasoft games on Steam, the 4 with helpers started with their collections' DLLs.
- Deflex / Hover Bovver 2 (2026-12-08): ship; pcvm, our ptc.dll; covers.
- Known bugs in the originals (owner 2026-12-06), fixed for every version (games8::BugFixes, setting bug_fixes, on by
  default): Iridis Alpha's bonus-stage crash ("The Byte that Broke"; and its reappearing enemies); Batalyx: Syncro
  II relaunched on any key, RESTORE on the title jumped to $0000.
- Joystick ports (step 5, checked 2026-12-11; NOTES.md "Joystick ports in play"): see there.

## Open questions
- Final name. Launcher look (Gridrunner's for now).
- Steam titles: 9 panels (2026-12-08; owner prunes). MORE LLAMASOFT now only our other collections.
