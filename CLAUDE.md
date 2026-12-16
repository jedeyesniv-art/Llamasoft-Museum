# The Bootleg Llamasoft Collection (working name)

Owner's project, started 2026-12-06 in c:\therest. The "final form" of the Llamasoft collections: "The Rest" (every
Llamasoft game not yet in a collection) plus an umbrella launcher over all the other collections and the whole
Llamasoft Steam library. Name chosen to set it apart from official releases ("a little cheeky"); not final yet.
- PLAN.md = where we are, what's next. READ ITS TOP FIRST.
- NOTES.md (to come) = detailed findings, as in C:\Gridrunner.

## Owner decisions (2026-12-06)
- Structure: UMBRELLA OVER INSTALLS. This repo holds the new games + the launcher. The other collections keep their
  own repos / releases; the release is ONE BUNDLED PACKAGE with each collection's release build in a subfolder
  (collections\<name>\), started by our launcher (Minotaur launcher behaviour: C:\Gridios\Launcher\src\main.rs).
- Launcher layout: SHELVES BY ERA / MACHINE (VIC-20, C64, ..., Atari ST, Jaguar, PC, iOS, Steam). A game on two machines
  appears on both shelves. Look: start from the Gridrunner launcher's look, revisit later.
- 8-bit games: NATIVE FOR EVERY GAME, the Gridrunner model (emulated "original" + native "enhanced" port: the game's
  own 6502 code on our machine, smooth look, run-ahead, modern pad controls, Enhanced-mode switch). Each game gets the
  full treatment before the next. First: Laser Zone, VIC-20 first, then C64.
- Scope: the 12 images here first, then hunt the rest of the 8-bit catalogue. Variants: ship only the clean original
  per machine (no trainers / cracks).
- Code: COPY Gridrunner's source tree into this repo (it carries Tempest's shared pieces). Fixes are ported back by hand.
- Steam: tiles for ALL Llamasoft titles on Steam, run through our helpers where they exist (GR Revolution d3d9,
  GR2018 mods, ...).
- Sourcing: I may download missing / replacement images from known archives (llamasoft.co.uk, archive.org,
  TOSEC / GameBase-style sets) into a quarantine folder, check them against VICE, and report.

## Owner decision 2026-12-08: THIS REPO IS THE NEW HOME (folding the collections in)
- "This will be the new home for everything as we fold it in": the other collections move INTO this repo one by one
  (supersedes "the other collections keep their own repos" above for each one folded in). First: Llamasoft on the
  Atari (C:\LlamatronRecomp, at its commit 215f3b6): its sources in src/atari (llamatron.exe: the ST / STE / TT /
  Falcon games; src/atari/d2k: d2k.exe, Defender 2000), worked on HERE from now on, its games as panels in our
  launcher with our settings menu and covers (no disk models). The Lightsynth Collection still starts the Atari
  release's llamatron.exe for Trip-A-Tron until it is folded in too.
- Owner 2026-12-08: "keep this as modular as we can so we can keep adding" - each folded-in collection in its own
  folders (src/<name>, cmake/<name>.cmake, tools/<name>, res/<name>, docs/<name>, its game files in a top folder),
  joined to the launcher by a small table (as kAtariGames) and our menu through an adapter (as blmenu); avoid
  spreading one collection's code into the shared files. Master volume: at the END, for every game in the pack.

## Owner decision 2026-12-11: the Minotaur Project folded in (C:\Gridios, Minotaur Project Remastered)
- Its nine iOS games (2011-2013) are panels here, run by OUR touchHLE: upstream touchHLE @ ca1de89c + the fork's commits
  as patches (third_party/patches/touchhle; tools/get_third_party.sh fetches, applies, adds Boost 1.81 for dynarmic;
  tools/minotaur/build_touchhle.bat -> build\touchhle\touchHLE.exe, from build.bat). touchHLE takes no AI-written
  code: the patches are never offered upstream. Patch authors use the GitHub no-reply address, never the owner's email.
- Owner's choices: the games' menus IN THE GAME (our menu over it, the launcher hosting it: Back / Esc; touchHLE
  --launcher-menu leaves them to us, F7 from our menu is the game's Back); patches + fetch script; of the MPR
  launcher's extras only high scores + achievements come over (no phone home screen, no two-player, no Windows
  betas). Phone as touchscreen: the game serves the page (--touch-remote, port 8765); its QR code beside our menu.
- src/minotaur (table, options, menus, QR), docs/minotaur (MPR's notes), Minotaur\ (IPAs + bezels, not in git),
  saves in userdata\minotaur (touchHLE --userdata=, our patch).

## Owner decisions 2026-12-14: the launcher's views (replacing the one strip of panels)
- Three views of the same games, the user's choice (kept in settings), one selection / sort / filter shared by all:
  GRID (Steam-like, ~5-6 tiles across on 16:9, 2+ rows, scrolls vertically), MOSAIC (UFO 50-like small square
  tiles, most of the collection on screen), LIST (plain text titles left, big art + information right).
- ONE TILE PER GAME (its versions inside, as now). Pad X = next version (Up / Down now move in the grid / list).
- Sorted by release order, with dates where they can be found. Filters: machine, series (Tempest, Gridrunner,
  Defender-likes, Camels, ...), favourites (the user's list).
- Mosaic icons: a sprite from the game itself, usually the player's; exceptions tuned case by case. iOS games: their
  iOS icon; modern (Windows / Steam) games: their Windows icon; Gridrunner games (when folded in): the ship icons
  of their covers.
- Pad: X = next version, Y = favourite (add / remove), LB / RB = shelves (All, Favourites, machines, ..., More
  Llamasoft), LT / RT = view, Start = filter + sort overlay, Back = menu. "Add to Steam" (was Y) moves into the
  Back menu (used once).
- MORE LLAMASOFT stops being a panel: a kind filter, its tiles linking to the other collections and Frogacuda's.

## Owner decisions 2026-12-14: the Gridrunner Collection folded in (C:\Gridrunner, at its commit 56f0664)
- Copied as the Atari fold was (tracked files, no history merge), modular: src/gridrunner (sgr = Super Gridrunner
  ST + Amiga, ma = GR2018 mods, grrev = Revolution's d3d9 helper), cmake/gridrunner.cmake, tools/gridrunner,
  docs/gridrunner (its NOTES / PLAN), game files in Gridrunner\ (not in git). Gridrunner / Matrix / Voidrunner join
  games8 / retro8 like the other 8-bit games (their views were already in src/native).
- Super Gridrunner: sgr.exe (the newer code) for ST and Amiga, one tile; llamatron.exe stops offering it.
- Gridrunner iOS: ONE tile, our touchHLE (the Minotaur tile); MPR's exe / get_grios.sh not brought over.

## Owner decisions 2026-12-14: the Lightsynth Collection folded in (C:\Lightsynth, at its commit f5ea498)
- Its synths become tiles here (Psychedelia, Colourspace, Colourspace ST, Trip-A-Tron, the VLM, VLM-2, Neon, Neon Rev)
  plus THE LIGHTSHOW, which stays in lightsynth.exe (its --lightshow: straight into the show, back to our launcher).
  Copied as the other folds (tracked files, no history merge), modular: src/lightsynth (+ tripatron, neon, neonrev),
  cmake/lightsynth.cmake, tools/lightsynth, res/lightsynth, docs/lightsynth, game files in Lightsynth\ (not in git).
- Each keeps the CRT look it has now (its own crt code and defaults, not ours). Mosaic icons: their Windows icons.
- Trip-A-Tron: tripatron.exe (Trip-A-Tron + Colourspace ST); llamatron.exe stops offering it.
- Psychedelia / Colourspace keep their own programs (psychedelia.exe / colourspace.exe on the VICE / Atari800 cores,
  the performer, the show); native versions can come later.
- From its launcher: the firmware / dashboard drop (nuon.zip, dash.xex), the manuals and the history cards (in our
  info panel). Its More Llamasoft list is dropped.

## Owner decisions 2026-12-14: the Tempest Collection folded in (C:\Tempest2k, at its commit fccbe2e)
- Its programs come AS THEY ARE, as tiles here (each keeps its menus, renderer and CRT look): t2k.exe (Tempest 2000 on
  its Virtual Jaguar), t2k_native.exe (Frogacuda's native T2K + Tempest 2500), t3k.exe (native Tempest 3000), txk.exe
  (TxK on Vita3K) + the TxK PC beta / VR, the Space Giraffe and Tempest 4000 helpers. Versions on X. Its launcher is
  dropped; its T3K disc compression and TxK package / licence checks come over.
- ARCADE TEMPEST (t81.exe, MAME) IS DROPPED (owner: "It's Tempest but not Llamasoft"): its program, core and patches
  not brought over.
- Cores: vendored sources + patches + fetch script in the repo; the built vita3k_libretro.dll COPIED from
  C:\Tempest2k (third_party/tempest/cores, git-ignored), as Neon's SDK was.
- Its Virtual Jaguar stays its own copy (third_party/tempest/virtualjaguar, targets tvj_*), apart from Defender 2000's.
- Its game files copied into Tempest\ (git-ignored). Release: its rule stands - no game files except the TxK PC beta
  (TxK VR Demo\, Frogacuda's gift; credit him).

## Owner decision 2026-12-14: where bugs get fixed (the originals stay maintained)
- "Maintain the original collections when I get bug reports, and then update this collection from there."
- Fixed IN THE ORIGINAL, then synced here: the Tempest Collection (C:\Tempest2k), the Lightsynth Collection
  (C:\Lightsynth), and the Gridrunner Collection's PC programs (Super Gridrunner, GR2018 mods, Revolution helper,
  Gridrunner++). Sync: `python -I tools/sync_from.py` (status) / `<name>` (bring the original's new commits over:
  paths moved, git's three-way merge, conflicts shown) / `<name> --check` / `--mark` / `--coverage`. Sync points and
  folder maps: tools/sync/collections.json (tempest fccbe2e, lightsynth f5ea498, gridrunner 56f0664, atari 215f3b6).
  Nothing is committed by the tool: review, build, test, commit when the owner asks.
- Fixed HERE: the 8-bit games (Gridrunner / Matrix / Voidrunner included: they run on our shared machines and table -
  the tool writes the original's changes there to logs\sync\<name>-<commit>-by-hand.patch), Llamasoft on the Atari
  (worked on here since its fold; C:\LlamatronRecomp is behind), the Minotaur Project (touchHLE patches), the launcher.
- A fix made here to a Tempest / Lightsynth / Gridrunner-PC program does not reach its original: port it back by hand
  (or make it there first).

## Owner decisions 2026-12-15: release scope (after the polish passes)
- AN ARCHIVAL PROJECT: everything old and rare goes in. SHIP: Minotaur Rescue VR (CC BY-NC-ND: the game's files as
  they are, our helper beside them), every Atari ST image and the Defender 2000 cartridge, all nine Minotaur IPAs,
  Hover Bovver C64 as it is (no clean tape needed), the Pocket PC games and anything else rare.
- Game files: ONE folder of roms and bios ("dump everything there"); the launcher finds what it needs. A tool makes a
  clean bring-your-own folder from the owner's files (for the owner to give friends).
- A CREDITS page in the launcher: history and context, a full accounting of where everything comes from.
- Next: master volume (every game), a cleanup now (step 4's dormant code), DualSense support where we can, a launcher
  that checks for updates and updates itself. Later: high scores for all / most games. Steam: all tiles stay.
  Deck testing once the build is cleaner. No save import from the older collections. No flash warning (yet).
- Name: still open (wanted: complete and comprehensive, clearly not an official Llamasoft release).
- Tiles (owner 2026-12-15): ONE TILE for near-twins - Defenda on Andes Attack's, Torus Two on Torus's, Rox 64 on
  Rox III's (games8::TileOf; versions on X, each with its own cover) - and three games added: Blitzkrieg (VIC-20),
  Superdeflex and Headbangers Heaven (Jeff's own Spectrum games; not taken: his Spectrum Rox III and Psychedelia -
  here on other machines - and the coverdisc's conversions by others). All three native too (owner 2026-12-15): the
  Spectrum ones on zxlite (src/native: our 48K Spectrum, floooh/chips' Z80), Fuse for the emulated versions.

## Shipping rules
- The 8-bit images: shipped in the release (the 1996 Llamasoft readme in each zip: "considered by Llamasoft to be in the
  public domain"; and the owner has Llamasoft's blessing). Never in git.
- Never ship a game Llamasoft / Atari sell now AS ITS OWN PRODUCT (Steam titles: bring-your-own). Games that are also
  inside "Llamasoft: The Jeff Minter Story" still ship (owner 2026-12-06: the promise covers standalone products);
  the Jeff Minter Story gets a Steam tile.
- Deflex (Windows) and Hover Bovver 2: Grand Theft Flymo (Windows), 2000: SHIP THEM (owner 2026-12-08). Their readmes
  say "Full Version - please do not distribute", but Jeff gives them away free and holds that a game he no longer sells
  becomes public domain. Pocket PC games (240x320 portrait, OpenPTC, same engine as Gridrunner++): fix aspect + controls.
- Carried over: commit / push / release only when the owner asks; all sources in this repo (vendored, or patches +
  fetch script; no fork repos); credit Frogacuda by that name; scripted runs use --userdata=logs\... ; the owner tests
  controls with a real pad; ask before spawning subagents; ask before starting a Steam game on the owner's screen.
- Owner's lasting preferences: "accuracy of feel wherever possible, just better"; never soften danger cues; never
  stretch the picture (zoom fill); slower over faster.
- Owner decisions 2026-12-06 (batch 2): Iridis Alpha shipped as the 1995 crack ("like ancient roman graffiti") until
  2026-12-14, when the uncracked tape turned up: now THE UNCRACKED GAME ("the best version possible"; tools/
  iridis_extract.py). Known bugs fixed for everyone
  (setting bug_fixes, default on, whatever Enhanced is, emulated versions too; off for the purists' originals).
  PAL / NTSC: whichever runs the game SLOWER (video = auto: C64 PAL, VIC-20 NTSC; per game in games8::SlowerOnPal; the folded-in Gridrunner games too, owner 2026-12-14).

## Game files here (not in git)
| File | Contents | Notes |
|---|---|---|
| Vic/andesattack-vic20.zip | andesatk.prg | |
| Vic/hellgate-vic20.zip | hellgate.prg | |
| Vic/laserzone-vic20.zip | lzrzone.prg | first native port |
| Vic/abductor-vic20.prg | abductor.prg (owner's download 2026-12-13) | unexpanded; emulated |
| Vic/traxx-vic20.prg | traxx.prg (owner's download 2026-12-13) | 8K; emulated |
| Vic/roxiii-vic20.prg | Llamasoft's own 1996 image (Retro Gamer 12 coverdisc; owner 2026-12-14) | 8K; starts itself; the same game as J. A. Maestre's transfer we had (quarantine\roxiii-vic20-maestre.prg) |
| Vic/blitzkrieg-vic20.tap | Blitzkrieg (owner's download 2026-12-13): Llamasoft's three-file tape | in VICE its loader runs, ~4 min |
| Vic/blitzkrieg-vic20.prg | the game off that tape by tools/blitzkrieg_extract.py (+ the loader's POKEs as line 0) | used (emulated + native) |
| ZX/superdeflex-zx.z80, ZX/headbangersheaven-zx.z80 | Superdeflex (1982), Headbangers Heaven (1983): Jeff's own Spectrum games (Retro Gamer 12 coverdisc = Llamasoft's 1996 set) | added 2026-12-15 (owner); emulated (Fuse) + native (zxlite, our 48K Spectrum) |
| Vic/metagalacticllamas-vic20.prg | mets.prg = mwenge's metallama/orig | unexpanded; emulated |
| C64/amc-c64.zip | AMC | Attack of the Mutant Camels |
| C64/rmc-c64.zip | RevOTMC | Revenge of the Mutant Camels |
| C64/ancipital-c64.zip | ancipital.d64 | a compilation disk (Dropzone first): not used |
| C64/ancipital-c64.prg | mwenge's orig/ancipital.prg | used |
| C64/sheepinspace-c64.prg | mwenge's orig/sheepinspace.prg | used: HCR's crack (no clean original found; owner 2026-12-10) |
| C64/metagalacticllamas-c64.prg | MLLAMAS.T64's program (GameBase, uncracked) | Metagalactic Llamas C64 |
| C64/romc-c64.tap | Return of the Mutant Camels ("Mutant Camels 2", "Revenge II"), Ric64's tape archive | uncracked Mastertronic tape (NOTES.md "Mutant Camels 2") |
| C64/romc-c64.prg | the same game taken off that tape by tools/romc_extract.py | used (the tape takes ~5 minutes to load) |
| C64/syncro-demo1-c64.prg, syncro-demo2-c64.prg, torus-demo1-c64.prg, torus-demo2-c64.prg (each off its one-file disk) | Jeff's Syncro and Taurus / Torus demos (Retro Gamer 12 coverdisc = Llamasoft's 1996 set) | added 2026-12-14 (owner); native (c64lite) |
| Vic/deflexv-vic20.prg, 3dlabyrinth-vic20.prg, ratman-vic20.prg, defenda-vic20.prg; C64/rox64-c64.prg | Deflex V (1981), 3D Labyrinth, Ratman (1982), Defenda (Andes Attack's earlier form), Rox 64 (Retro Gamer 12 coverdisc = Llamasoft's 1996 set) | added 2026-12-14 (owner); native; Space Zap left out (no credit) |
| C64/iridisalpha-c64.tap | Iridis Alpha's whole original tape (Retro Gamer 12 coverdisc = Llamasoft's 1996 set) | uncracked |
| C64/iridisalpha-c64.prg | the same game taken off that tape by tools/iridis_extract.py | used (owner 2026-12-14; the 1995 crack kept as quarantine\iridisalpha-c64-1995crack.prg) |
| C64/batalyx-c64.zip | Batalyx + batalyx.txt (manual) | |
| C64/hellgate-c64.zip | Hellgate, Hellgate_T | which is clean: to check |
| C64/hoverbovver-c64.zip | Hover_Bovver | |
| C64/iridisalpha-c64.zip | iridis-alpha.tap | TRUNCATED (95 KB of ~155 KB): needs a fresh copy |
| C64/laserzone-c64.zip | Laser_Zone | |
| C64/mamallama-c64.zip | Mama_Llama | |
| C64/mamallama-manual.pdf | the instruction book (gamesdatabase.org's scan, 6 pages) | read for docs/howto/mama_llama.md |
| Atari8/amc-atari8.xex | mwenge's orig/aomc.xex | Attack of the Mutant Camels, Atari 8-bit (its own game; emulated) |
| Atari8/hoverbovver-atari8.atr | "Hover Bovver.atr" from Jeff's site (owner 2026-12-13: his approval) | JRPA's crack title kept; emulated |
| deflex-windows.zip | Deflex (PC, OpenPTC) | ships (see above); iOS Deflex is in Minotaur Project |
| hover-bovver-2-...-windows.zip | Hover Bovver 2 (PC, OpenPTC) | ships (see above) |
| Gridrunner/ (from C:\Gridrunner) | gridrunner-c64.zip / .prg, gridrunner-vic20-cart.prg, gridrunner-atari8.zip, matrix-c64.prg, matrix-vic20.zip, matrix-c16.zip, voidrunner-c16.zip, Voidrunner_C64_EN.zip, super-gridrunner-amiga.zip | as there (docs/gridrunner/GRIDRUNNER.md); Super Gridrunner ST reads Atari\Llamatron ST.msa |

Psychedelia and Colourspace came with the Lightsynth Collection (folded in 2026-12-14; their files in Lightsynth\).

## Layout and build (from the Gridrunner Collection - its CLAUDE.md / NOTES.md explain the machinery)
- `build.bat` (clang + Ninja, VS 18 env) -> build\: llamasoft.exe (launcher), retro8.exe (8-bit host + native
  machines), roms\. Cores: `bash tools/build_cores.sh` -> build\cores\. Sources: `bash tools/get_third_party.sh`.
- src/pcvm (Deflex / Hover Bovver 2: our OpenPTC ptc.dll, 32-bit, tools/build_pcvm.bat from build.bat ->
  build\pcvm\ptc.dll; NOTES.md "Deflex and Hover Bovver 2").
- src/collection.h (the name), src/games8.cpp (the version table + per-version rules), src/retro8_main.cpp,
  src/launcher*.cpp, src/native/ (m6502, c64lite, vic20lite, c16lite, atarilite, zxlite + Gridrunner's views as templates).
- The Gridrunner Collection (folded in 2026-12-14): src/gridrunner (sgr = sgr.exe, Super Gridrunner ST + Amiga, on the
  Atari fold's musashi library; ma = GR2018's d3d11 / opengl32 -> build\ma; grrev = Revolution's d3d9 -> build\grrev),
  cmake/gridrunner.cmake, tools/gridrunner (build_grpp.bat -> build\grpp; build_grrev_helper.bat; both from
  build.bat), third_party/patches/grpp (+ fetch), docs/gridrunner (its NOTES / PLAN / CLAUDE as GRIDRUNNER.md: paths
  there are the old ones). Gridrunner / Matrix / Voidrunner: games8 rows + their views in src/native. sgr.exe finds
  its disks in game\Gridrunner, game\, next to it, the repo's Gridrunner\ and the Atari folder.
- The Lightsynth Collection (folded in 2026-12-14): src/lightsynth (its programs: psychedelia / colourspace on synth8,
  vlm, vlm2, lightsynth.exe = its launcher + the Lightshow, hosted from ours with --from-launcher; tripatron, neon,
  neonrev; ls_tiles = OUR tiles' table, built into llamasoft.exe), cmake/lightsynth.cmake -> build\lightsynth\,
  tools/lightsynth, docs/lightsynth (its CLAUDE / PLAN: paths there are the old ones). Neon: built by
  src\lightsynth\neon\Tools\package_portable.ps1 (ReXGlue codegen of Lightsynth\Neon\dash.xex; the SDK in
  neon\third_party, git-ignored, copied from C:\Lightsynth). Game files in Lightsynth\ (not in git). Its programs keep
  their own settings in lightsynth\userdata (the Lightshow shares them).
- The Tempest Collection (folded in 2026-12-14): src/tempest (its src\ + tests\: t2k.exe, t2k_native.exe, t3k.exe,
  txk.exe, the sg / t4k / txkpc helpers; its launcher's sources kept but not built; tempest_tiles = OUR tiles' table,
  built into llamasoft.exe), cmake/tempest.cmake (+ cmake/tempest: its two modules) -> build\tempest\, tools/tempest,
  res/tempest, art/tempest, docs/tempest (its CLAUDE / NOTES / PLAN: paths there are the old ones), third_party/tempest
  (its Virtual Jaguar as tvj_*, Nuance, miniz, libsndfile; cores\ = the copied vita3k_libretro.dll, git-ignored).
  SDL carries its patch (third_party/patches/sdl). Game files in Tempest\ (not in git). Its programs keep their own
  settings in build\tempest\userdata.
- Llamasoft on the Atari (folded in 2026-12-08): src/atari (llamatron.exe, its own settings / menus / remaster;
  src/atari/d2k = d2k.exe), cmake/atari.cmake (from its CMakeLists; built by build.bat with the rest), res/atari,
  tools/atari (its tools: smoke_all.ps1 = every game to play), docs/atari (ATARI.md = its CLAUDE.md: READ the
  relevant section before touching a game; D2K.md, PLAN-*, REMASTER.md), third_party/virtualjaguar + miniaudio
  (vendored, as there), Musashi fetched. Game files: Atari\ (git-ignored; llamatron.exe looks there up the tree),
  art sources art/atari (scans/, captures/ git-ignored). From our launcher: llamatron.exe --program=X
  --from-launcher --userdata=userdata\atari: our menu (src/atari/blmenu.cpp = src/menu.cpp copied by
  tools/atari/make_blmenu.py - remake it after changing src/menu.cpp). NOTES.md "Llamasoft on the Atari".
- NOTES.md = findings (images, vic20lite additions, each native port). disasm\ = OUR disassemblies (NOT in git: a
  listing holds the whole game, like an image - as Gridrunner kept its own; NOTES.md says how to remake each).
- reference\<game> = mwenge's disassemblies (gitignored, references only). quarantine\ = downloads before checking.
- Testing: as Gridrunner's (retro8 --game=<id> --headless --frames=N --userdata=logs\x --shot=F:f.bmp; launcher
  --select=N --shot=f.bmp). Run exes from Python subprocess (GUI programs); edit scripts via Write in the scratchpad.
- THE SMOKE RUN (owner 2026-12-15): `python -I tools/smoke_all.py` runs the checks of the programs the uncommitted
  changes touch (git; the map: CHANGED_FILES in it - a retro8 change runs only the 8-bit games, T2K only after a Tempest
  change; their window checks only when their program is touched: windows stop the owner working). --since REV: the
  changes since a commit; --all: every game headless (~2 min), --all --windows: the window checks too; --only a,b;
  --bless [names] approves the last run's pictures; --twice finds checks that don't repeat. Pictures compared with the approved ones in tests\golden\ (git-ignored): SAME / CHANGED (+ a diff
  picture) / NEW. Run it after any change to shared code, and before a commit. A new game or tile needs a check
  there (or a SKIP reason): the run reports UNCOVERED tiles (llamasoft.exe --list-tiles). Real pads are switched off
  for tests (a plugged-in pad played Defender 2 once).
- CREDITS (owner 2026-12-15): res/credits.txt is the launcher's credits page (Back > Credits) - a new source, person
  or third-party part goes in it too.
- THE MUSEUM (owner 2026-12-15, a spike; PLAN.md's top): src/museum = a Godot 4.8 project (third_party/godot, fetched;
  `museum.bat [wall game id]`), a game program its exhibit through src/exhibit.* (retro8 --exhibit=<port>): the wall
  (a giant screen) and the Hover Bovver floor (lawn.gd: voxels from the C64's state). The hall carries 2-3 live
  games (owner 2026-12-15): a screen nobody is near shows a recorded loop (`record.bat [game id]` ->
  Museum\loops\<id>.ogv, CRT++ baked in, Godot's movie writer); Museum\ = the museum's own files (git-ignored).
  `vlm_depth.bat` = the VLM in depth's stand (vlm.exe --exhibit-depth: src/lightsynth/vlm_depth.*, src/museum/vlm_stack.*);
  `neon_cloud.bat` = Neon as a cloud's (neon.exe --exhibit= --neon_cloud: neon/src/neon_cloud.*, src/museum/neon_cloud.*);
  `ipad.bat [game id]` = the iPad's (touchHLE --exhibit=: patch 0066; src/museum/ipad.gd = the device, its face
  res/minotaur/ipad_face.png by tools/minotaur/make_ipad_face.py; ipad_stand.* = its table; qr.gd);
  `vr.bat` = a VR game in the room (Goat Up VR, Minotaur Arcade: src/vrexhibit = OUR openvr_api.dll + xinput1_4.dll
  beside the museum's copy of the game - tools/vrexhibit/prepare.py -, the museum as its headset; src/museum/vr_stand.*);
  `holodeck.bat` = a game that takes over the whole view (src/museum/takeover_stand.*: Minotaur Rescue VR by its
  helper's MRVR_EXHIBIT, Polybius on a cabinet by the stand-in's 1.8 build - prepare.py polybius). Tests:
  Godot_..._console.exe --path src/museum -- --auto-play --shot=F.png --shot-frame=N --quit-after=N --userdata=logs\x.
- GAME FILES (owner 2026-12-15): one folder, "Game Files" (or the setting game_files): the launcher knows each file by
  size + CRC-32 (res/gamefiles.tsv) and hard-links it where its program looks (src/gamefiles.cpp). A new or changed
  game file: `python -I tools/gamefiles.py table` (remakes the table). `tools/gamefiles.py byo OUT`: the
  bring-your-own folder for friends.
- THE SHARED KIT (owner 2026-12-15): src/ settings, runlog, pixfont, controls, pads (+ padnames: pads::Say, the button
  names on the pad in use - write {A} / {LB} / {START} in on-screen text), crt, crt_menu, menu, volume (the
  `common` library). src/pshid.h: a PlayStation pad from HID for our XInput-only Windows helpers. Code maintained here uses it, not copies: D2K now builds src/settings, runlog, pixfont, controls,
  crt (its own menu, crt_menu and volume still: they differ); llamatron builds src/pixfont, and blmenu is made from
  src/menu by tools/atari/make_blmenu.py. Tempest / Lightsynth / Gridrunner-PC keep their own copies (synced from
  their originals). New code: no new copies of these; keep it portable (no new windows.h outside Windows-only
  helpers; shaders written to cross-compile later).

## Related projects (the umbrella's members)
C:\Gridrunner (Gridrunner Collection, the template), C:\Tempest2k (Tempest Collection, shared code), C:\LlamatronRecomp
(Llamasoft on the Atari), C:\Gridios (Minotaur Project Remastered, Rust launcher), C:\Lightsynth (Lightsynth
Collection). Play folders in C:\JohnGames\. Keep sessions separate: work on another collection happens in its own
project, not from here.
