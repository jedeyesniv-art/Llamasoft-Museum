# Llamasoft Museum (was "The Bootleg Llamasoft Collection", the working name)

The owner's project (c:\therest, started 2026-12-06): every Llamasoft game in one place - the games no collection had,
the other collections folded in, and tiles for the Llamasoft Steam library - with one launcher. An archival project,
clearly not an official Llamasoft release. NAME (owner 2026-12-23): "Llamasoft Museum", never "The" before it (as a title; "the museum" in a sentence is fine), the umbrella; the launcher
is its Collection, the 3D walk its museum. Two editions ship: the Collection alone, and the Collection + the museum.
Art: minimalist - our own llama on a dark orange field with scanlines (tools/steam_art.py; in the spirit of 3D
Labyrinth's Llamasoft flag).
- PLAN.md = where we are, what's next. READ ITS TOP FIRST. NOTES.md = findings, measurements, why things are as they
  are (incl. where every game file came from).

## The two arms (owner 2026-12-20: THE COLLECTION IS PRIMARY and runs alone; the museum is secondary, attached to the
games and files the Collection has - it would have zero games without it. A release: fill "Game Files", play.)
1. THE COLLECTION - nearly finished; final polish. Open: packaging (tools/package_collection.ps1 -Edition collection |
   museum: one folder, C:\JohnGames\LlamasoftMuseumTest: the exe, README, Game Files\, Collection\ = all the
   rest - the museum edition adds Collection\museum (tools/museum/export.ps1 first)), the updater
   (built; on in a release: src/update, NOTES.md THE UPDATER). Pad feel: good unless the owner says otherwise. Later: high
   scores for all / most games, Deck testing, porting (Linux, then Android; PLAN.md "Later"). Saves from the older
   collections: the Back menu brings them (src/save_import.*). The flashing lights notice: once, at the first start (flash_note_seen).
2. THE MUSEUM - a 3D museum as a fourth way in: every area blocked in and working (2026-12-17); a visual overhaul
   may come next. PLAN.md's museum part: the map, what the owner is to try, the calls, what's next;
   docs/museum/MUSEUM.md: BY PLACE - each one's Now (what is there, its tests, what's open), then its history.

## Working rules
- Commit / push / release only when the owner asks (and no push until the owner says the collection is done).
- Ask before spawning subagents; ask before starting a Steam game on the owner's screen (Steam must be running).
- The owner tests controls with a real pad, change by change. Scripted runs use --userdata=logs\... ; real pads are
  switched off for tests.
- All sources in this repo (vendored, or patches + fetch script; no fork repos). Credit Frogacuda by that name.
- touchHLE takes no AI-written code: our patches are never offered upstream; patch authors use the GitHub no-reply
  address, never the owner's email.
- Keep it modular: each folded-in collection in its own folders (src/<name>, cmake/<name>.cmake, tools/<name>,
  res/<name>, docs/<name>, game files in a top folder), joined to the launcher by a small table and to our menu by an
  adapter; don't spread one collection's code into the shared files.
- New code: use the shared kit (below), no new copies of it; keep it portable (no new windows.h outside Windows-only
  helpers; shaders written to cross-compile later).
- Keep PLAN.md short: status and what's next. Detail goes to NOTES.md (the collection) or docs/museum/MUSEUM.md.
- A RELEASE: the version (CMakeLists.txt project), its lines in res/changes.txt, package_collection.ps1 -Release for both
  editions, tools/android/build_apk.sh --phone --release (its key: ANDROID.md THE KEY); the two zips, dist\v<version>\
  and dist\LlamasoftMuseum-<version>.apk go on the GitHub release v<version>.
  THE PLAY COPY (C:\JohnGames\LlamasoftMuseumCollection, Syncthing: the Deck) IS THE REAL RELEASE since 2026-12-28: only
  its own updater changes it, never a script. Test builds: C:\JohnGames\LlamasoftMuseumTest (own saves). Before a
  release goes public: rehearse the update from the last public zip, by its own launcher, on a spare copy: tools/rehearse_update.py, both
  editions, with and without --steam.
- A new source, person or third-party part goes into res/credits.txt (the launcher's Back > Credits); a shipped part
  into tools/licences.py's PARTS too, a downloaded model into licences/models.tsv.
- Keep sessions separate: work on another collection happens in its own project, not from here.

## The owner's lasting preferences
- "Accuracy of feel wherever possible, just better"; never soften danger cues; never stretch the picture (zoom fill);
  slower over faster.
- 8-bit games: NATIVE FOR EVERY GAME, the Gridrunner model (emulated original + native enhanced port: the game's own
  code on our machine, smooth look, run-ahead, modern pad controls, an Enhanced switch).
- Known bugs fixed for everyone (setting bug_fixes, default on, emulated versions too; off for the purists' originals).
- PAL / NTSC: whichever runs the game SLOWER (video = auto: C64 PAL, VIC-20 NTSC; per game in games8::SlowerOnPal).
- Ship the clean original per machine (no trainers / cracks) where one exists: Iridis Alpha is the uncracked tape;
  Sheep in Space stays HCR's crack (no clean original found); Hover Bovver C64 / Atari 8-bit as they are.

## Shipping rules
- AN ARCHIVAL PROJECT: everything old and rare goes in - the 8-bit images (the 1996 Llamasoft readme: "considered by
  Llamasoft to be in the public domain"; the owner has Llamasoft's blessing), every Atari ST image and the Defender 2000
  cartridge, all nine Minotaur IPAs, Minotaur Rescue VR (CC BY-NC-ND: its files as they are, our helper beside them),
  Deflex and Hover Bovver 2 (Windows, 2000: Jeff gives them away), the Pocket PC games. Game files are never in git.
- Never ship a game Llamasoft / Atari sell now AS ITS OWN PRODUCT (Steam titles: bring-your-own; all Steam tiles stay).
  Games also inside "Llamasoft: The Jeff Minter Story" still ship; it gets a Steam tile.
- Tempest: no game files except the TxK PC beta (TxK VR Demo\, Frogacuda's gift; credit him). Arcade Tempest is
  dropped ("It's Tempest but not Llamasoft").
- The games' documents (manuals, sheets, newsletters: tools/museum/documents.tsv; read in the museum's info panel and
  the launcher's List view, src/launcher_docs.*) all ship, whoever published them
  (owner 2026-12-23).
- Sourcing: missing / replacement images may be downloaded from known archives (llamasoft.co.uk, archive.org, TOSEC /
  GameBase-style sets) into quarantine\, checked against VICE, and reported.

## Where bugs get fixed
- IN THE ORIGINAL, then synced here: the Tempest Collection (C:\Tempest2k), the Lightsynth Collection (C:\Lightsynth),
  the Gridrunner Collection's PC programs (Super Gridrunner, GR2018 mods, Revolution helper, Gridrunner++).
  `python -I tools/sync_from.py` (status) / `<name>` (bring the original's new commits over; conflicts shown) /
  `<name> --check` / `--mark` / `--coverage`. Sync points: tools/sync/collections.json. The tool commits nothing.
- HERE: the 8-bit games (Gridrunner / Matrix / Voidrunner included - the tool writes the original's changes to
  logs\sync\<name>-<commit>-by-hand.patch), Llamasoft on the Atari (C:\LlamatronRecomp is behind), the Minotaur Project
  (touchHLE patches), the launcher, the museum.
- A fix made here to a Tempest / Lightsynth / Gridrunner-PC program does not reach its original: port it back by hand.

## The launcher
- Three views of the same games (GRID, MOSAIC, LIST; the user's choice in settings), one selection / sort / filter.
  ONE TILE PER GAME, versions inside (near-twins share a tile: games8::TileOf). Sorted by release order. Filters:
  machine, series, favourites; More Llamasoft is a kind filter (links to the other collections and Frogacuda's).
- Pad: X = next version, Y = favourite, LB / RB = shelves, LT / RT = view, Start = filter + sort, LS = the
  game's documents (List), Back = menu (Add to
  Steam, Credits, ...).
- Mosaic icons: a sprite from the game (usually the player's); iOS games their iOS icon; Windows / Steam games and the
  synths their Windows icon; Gridrunner games the ship icons of their covers.
- Master volume covers every program it starts (exceptions: NOTES.md "Master volume for every game").

## Layout and build
- `build.bat` (clang + Ninja, VS 18 env) -> build\: llamasoft.exe (launcher), retro8.exe (8-bit host + native
  machines), the folded-in programs, roms\. Cores: `bash tools/build_cores.sh`. Sources: `bash tools/get_third_party.sh`
  (fetches and patches third_party: touchHLE, Musashi, Godot, ...).
- The machinery (retro8, native machines, glide, run-ahead, the pass clock) comes from the Gridrunner Collection:
  docs/gridrunner/GRIDRUNNER.md and C:\Gridrunner\NOTES.md explain it.
- Ours: src/collection.h (the name), src/games8.cpp (the 8-bit version table + per-version rules), src/retro8_main.cpp,
  src/launcher*.cpp, src/catalogue.cpp, src/native/ (m6502, c64lite, vic20lite, c16lite, atarilite, zxlite + each
  game's view), src/musicbox (build\musicbox.exe: the games' own music read live for the museum's music picker -
  src/museum/music.gd; a new game's music is a few lines in albums.cpp's Albums(); player.* = the light synths' and the Lightshow's music player), src/pcvm (Deflex / Hover Bovver 2: our 32-bit OpenPTC ptc.dll).
- THE SHARED KIT (the `common` library): src/ settings, runlog, pixfont, controls, pads (+ padnames: pads::Say - write
  {A} / {LB} / {START} in on-screen text), crt, crt_menu, menu, volume; src/pshid.h (a PlayStation pad from HID for our
  XInput-only helpers); src/exhibit_front.h (every helper that shows another program's game in the museum: its
  windows never take the keyboard from the museum - use it in a new one); src/intro_skip.h (a helper inside a game:
  its clock run fast through its timed warnings and logos - the launcher's introskip helper and the museum's
  stand-in). D2K builds settings / runlog / controls / crt; llamatron's blmenu is made from src/menu by
  tools/atari/make_blmenu.py (remake it after changing src/menu.cpp). Tempest / Lightsynth / Gridrunner-PC keep their
  own copies (synced from their originals) - but EVERY MENU'S LOOK is src/menu_look.h, here only: change it there.
- ANDROID (on main since 1.0.0; commits go to main - one source for PC and Android): android/, src/android, tools/android; READ docs/android/ANDROID.md. `bash
  tools/android/build_apk.sh --phone` -> build-android\LlamasoftMuseum.apk. Its source lists come from CMakeLists.txt.
- GAME FILES: one folder, "Game Files" (or the setting game_files): the launcher knows each file by size + CRC-32
  (res/gamefiles.tsv) and hard-links it where its program looks (src/gamefiles.cpp). A new or changed game file:
  `python -I tools/gamefiles.py table`. `tools/gamefiles.py byo OUT` = the bring-your-own folder for friends.
- In the repo, not in git: Vic\ C64\ ZX\ Atari8\ (8-bit images), the folded collections' game folders (below),
  Museum\, disasm\ (OUR disassemblies; NOTES.md says how to remake each), reference\<game> (mwenge's disassemblies),
  quarantine\ (downloads before checking), tests\golden\.

### The folded-in collections (each with its docs: paths there are the old ones)
| Collection | Code | Programs | Game files | Notes |
|---|---|---|---|---|
| Llamasoft on the Atari (C:\LlamatronRecomp) | src/atari, src/atari/d2k, cmake/atari.cmake, tools/atari, res/atari, art/atari | llamatron.exe (ST / STE / TT / Falcon; --program=X --from-launcher --userdata=userdata\atari), d2k.exe | Atari\ | READ docs/atari/ATARI.md's section before touching a game |
| Minotaur Project (C:\Gridios) | src/minotaur, tools/minotaur, third_party/patches/touchhle | our touchHLE (build\touchhle; --launcher-menu: the game's menus in the game, our menu over it, F7 = the game's Back; --touch-remote port 8765 + QR) | Minotaur\ (IPAs + bezels) | saves userdata\minotaur; docs/minotaur; high scores + achievements only from MPR's launcher |
| Gridrunner Collection (C:\Gridrunner) | src/gridrunner (sgr, ma, grrev), cmake/gridrunner.cmake, tools/gridrunner, third_party/patches/grpp | sgr.exe (Super Gridrunner ST + Amiga), GR2018 mods, Revolution d3d9 helper, Gridrunner++; Gridrunner / Matrix / Voidrunner are games8 rows | Gridrunner\ | Gridrunner iOS = a Minotaur tile |
| Lightsynth Collection (C:\Lightsynth) | src/lightsynth (+ tripatron, neon, neonrev), cmake/lightsynth.cmake, tools/lightsynth, res/lightsynth | psychedelia / colourspace (synth8), vlm, vlm2, tripatron (+ Colourspace ST), neon, neonrev, lightsynth.exe (--lightshow) | Lightsynth\ | own CRT looks; settings in lightsynth\userdata; ls_tiles = our table; Neon built by neon\Tools\package_portable.ps1 (SDK in neon\third_party, git-ignored) |
| Tempest Collection (C:\Tempest2k) | src/tempest, cmake/tempest*, tools/tempest, res/tempest, art/tempest, third_party/tempest | t2k (its own Virtual Jaguar, tvj_*), t2k_native (Frogacuda's T2K + T2500), t3k, txk (Vita3K) + TxK PC beta / VR, Space Giraffe and T4K helpers | Tempest\ | own menus / CRT; settings in build\tempest\userdata; tempest_tiles = our table; vita3k_libretro.dll copied (git-ignored) |

## Testing
- retro8 --game=<id> --headless --frames=N --userdata=logs\x --shot=F:f.bmp; llamasoft --select=N --shot=f.bmp.
  Run the exes from a Python subprocess (GUI programs); write scripts in the scratchpad.
- THE SMOKE RUN: `python -I tools/smoke_all.py` = the checks of the programs the uncommitted changes touch (map:
  CHANGED_FILES in it); headless by default - window checks only when their program is touched (windows stop the owner
  working). --since REV, --all (~2 min), --all --windows, --only a,b, --bless [names], --twice. Pictures vs tests\golden\:
  SAME / CHANGED (+ diff) / NEW. Run it after any change to shared code and before a commit. A new game or tile needs a
  check (or a SKIP reason): UNCOVERED tiles are reported (llamasoft.exe --list-tiles).

## The museum (src/museum: Godot 4.8, third_party/godot, fetched)
- `museum.bat [wall game id]` = the walk; the launcher starts it too (Back > "Walk the museum": src/museum_start.*,
  the Pocket PC games set up first). Its games share the launcher's saves and settings (exhibit.gd; tests given
  --userdata keep theirs apart). A game program becomes an exhibit through src/exhibit.* + src/exhibit_link.h
  (retro8 --exhibit=<port>: no window, the museum is its display and pad; exhibit.gd on the Godot side).
- The hall carries 2-3 live games at most: a screen nobody is near shows a recorded loop (`record.bat [game id]` ->
  Museum\loops\<id>.ogv, CRT++ baked in; or <id>.film, the game's own pixels: film_session.bat, raw_film.gd). Museum\ = the museum's own files (git-ignored, never shipped as-is).
- The rooms: main.gd (the way in, the hall, the Sheep corridor), room2 (the second room), room3 (the bedroom), room4
  + station.gd (the Tempest Zone), room5 (the way down: the snake tunnel), room6 + void_set.gd (THE VOID: the landing and the
  handhelds' columns, Space Giraffe's living room - built square, turned: room_world / room_local), room7 + vr_game.gd (the far shore: Revolution; THE TOWER: Goat Up
  VR, the ramp), room8 + corridor_set.gd + arcade.gd + arcade_set.gd + holo_panel.gd (off the ramp's top, 5 m up: the corridor - a gallery, its look -, the run-down arcade - its cabinets / its room -, the holodeck and its panel); the
  handhelds pocketpc.gd, ipad_carry.gd, vita.gd, inventory.gd. Out there the camera draws render layer 11 alone:
  meshes AND lamps go on room6.gd's VIS. Test a place with --x=nointro,warpN (no --auto-play past the hall).
- The stands (the spikes, each now in a room; still test areas - MUSEUM.md section 15):
  `vlm_depth.bat` (vlm.exe --exhibit-depth; vlm_stack.gd), `neon_cloud.bat` (neon.exe --neon_cloud; neon_cloud.gd),
  `ipad.bat [game id]` (touchHLE --exhibit=, patch 0066; ipad.gd, qr.gd, ipad_stand.*), `vr.bat` (Goat Up VR /
  Minotaur Arcade through src/vrexhibit), `holodeck.bat` (takeover_stand.*: Minotaur Rescue VR, Polybius on a cabinet).
  THE STEAM GAMES THE MUSEUM RUNS ITSELF (the VR ones, Akka Arrh, I, Robot) run from their Steam install - no copies:
  steam_games.gd puts our xinput1_4.dll (the whole stand-in; inert unless the museum started the game) beside each
  and starts it with VR_OVERRIDE = build\vrexhibit\runtime (MUSEUM.md section 15 THE STEAM GAMES).
- THE OVERHAUL (branch museum-overhaul; PLAN.md has the stages, MUSEUM.md section 16 the kit): new room work uses
  look.gd (real surfaces from Museum\materials, trims, shadowed lamps, models, GI settings) and ui.gd (Inter, the
  accent, pad glyphs) - no new copies of _mat / plain Labels. A BUTTON PROMPT is a room's `prompt` in prompt_stack.gd's
  lines ("Title\n{A} Play it\n{L3} Close": glyphs stacked bottom left, keys for the keyboard) - never a sentence;
  {LEAVE} is the way out - "Close" a game, "Leave" a place (a chair) -, drawn as the visitor chose it (Options >
  Controls: hold Back, the default / L3 / L3 twice; main.gd _leave_step: a room gets left_click(), never reads L3; the
  game hears Back only on a tap). Test: --x=prompts,leavecheck. A spot that offers a game sets the room's `about`
  (its tile): {Y} there shows the launcher's text (about.gd). Any article or text hung up goes to main.reader.add()
  (reader.gd: A reads it close - a free eye in a cone, LT / RT height, L3 back; room2.gd _press: the magazines).
  THE GUIDE BOOK (guide_book.gd, Start): a new game in the museum needs a row in its GAMES (+ playing_now / place); a
  room's shape changed: --x=guidebake makes guide_maps.gd again. guide_check.gd (in the smoke walk) reports what is missing.
  INFO PANELS are placards: tools/museum/plaques.py (the key art's look: its orange field, pixel letters, our llama;
  Inter text) -> Museum\art\plaques, hung by Look.placard and given to the reader - no more Label3D cards.
  THE ROOM BOARDS (an A3 one a room: boards.gd): their words are docs/museum/BOARDS.md, the owner's to edit; boards.bat draws them. A GAME THAT MAY BE MISSING (Steam / bring-your-own):
  main.have.ready(tile) (have.gd); none playable at a spot -> out_of_order.gd (rope + sign, plaques.py SIGNS); some ->
  grey it in the picker, A opens its Steam page / the Game Files folder (MUSEUM.md section 16 OUT OF ORDER). Files: tools/museum/get_materials.py (+ decals),
  get_models.py (CC0, ambientCG / Poly Haven), cloth.py (Blender), arcade_art.py + arcade_sheets.py (the arcade's own
  pictures and dust sheets), holodeck_door.py (Blender: the holodeck's door from its download), void_art.py (the void's flat: made-up covers, posters). Lamps need shadows now (bounced light leaks through walls).
  TEXTURES GO PACKED: every model loads through Look.glb(), every surface / picture through look.gd; after adding or
  changing a picture or model run `python -I tools/museum/tex_pack.py` (-> Museum\packed: GPU-compressed, a quarter to
  an eighth of the memory; a missing or stale one falls back to the plain picture; a play folder has the packed ones ALONE: ship_pictures.py). MUSEUM.md THE PACKED TEXTURES.
- HEART OF NEON (the holodeck's last tab; heart_film.gd, build\filmbox.exe = src/filmbox on FFmpeg: get_third_party.sh, then
  tools/museum/build_ffmpeg.sh). The film and the rest of its album are never shipped: the trailer and seven tracks only.
- A PROGRAM THE MUSEUM STARTS goes through starter.gd (start / spawn / run / open / setenv / running / end), never
  OS.create_process / OS.execute / OS.shell_open / OS.set_environment: under Proton every start by the museum itself
  fork()s all of it - a slow frame each time (build\starter.exe, src/starter: started while the museum is small).
- THE STEAM DECK (owner 2026-12-21): the museum there runs at 60, Medium at 85 % - tune and test for that
  (--x=deck,maxfps60); the menu warns of any other frame limit (museum_menu.gd THE DECK IS HELD TO 60).
- WHERE THINGS ARE: src/museum/paths.gd, never a path of its own. A script names a thing by its place in the source
  tree ("build/retro8.exe", "Atari/x.jag", "art/panels/...", "Museum/models/...") and Paths.at() says where it is: the
  repo, or a play folder (the Collection's programs beside its launcher, game files in library\, the museum's own
  files in museum\files). Exported: tools/museum/export.ps1 (third_party\godot\templates: get_third_party.sh).
- THE SMOKE WALK: smoke_all.py's museum/walk (by itself: --only museum --windows; about a minute, its window off the
  screen): every warp_places() place on an empty save; fails on any ERROR line, a place under 60 fps, a 100 ms frame, a
  black picture. A src/museum change runs it. A new place in warp_places() is walked by itself.
- THE MUSEUM IN VR (vr.gd; the launcher's Back menu, museum_vr.bat; no headset here - users test it): room code asks
  main.view_size() / look_cam() / hold_frame() / joypads(), not the window, the camera or Input's list; a new seat or
  view needs a line in vr.gd _who, a new doorway camera vr.window(). MUSEUM.md section 16 THE MUSEUM IN VR.
- Tests: Godot_..._console.exe --path src/museum -- --x=nointro,warpN --shot=F.png --shot-frame=N --quit-after=N
  --userdata=<absolute path under logs\> (a relative one lands in src\museum\logs). Parse-check the scripts headless first: a broken script opens grey windows that never quit.

## Related projects
C:\Gridrunner, C:\Tempest2k, C:\LlamatronRecomp, C:\Gridios, C:\Lightsynth (the originals; see the table above).
Play folders in C:\JohnGames\.
