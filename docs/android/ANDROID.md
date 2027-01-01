# The Android app (branch `android`, started 2026-12-24)

The launcher and the programs it starts as ONE app. Owner: "The most important aspect is the Launcher and as many games
as we can bring"; touch controls that can be turned off, real controllers, "a controller is advised". The museum is not
in it. PLAN.md says what is next.

## Now
- In: 60 tiles, everything but the list below. The launcher; the 28 8-bit tiles (41 native versions); Llamasoft on the
  Atari (ST, STE, TT, Falcon, Defender 2000), Super Gridrunner ST + Amiga; Psychedelia, Colourspace (+ ST), Trip-A-Tron,
  VLM, VLM-2; Tempest 2000 (native in all three Graphics, and the Jaguar's), 2500, 3000; Gridrunner++ (both editions);
  the nine iOS games on OUR touchHLE (2026-12-24, the owner: "I'd rather use our own"), from our own IPAs (Frogacuda's
  OpenMinotaur was in for comparing; out since the owner chose touchHLE on the phone, 2026-12-24).
- The player's own files (Add game files): Tempest 2000, 2500, 3000, VLM, VLM-2 - dimmed until then.
- The light synths hear Android/data/.../files/Music (Add game files puts mp3 / flac / wav there), else the microphone:
  Android lets no app hear the others.
- Seen on emulators only: x86_64, and the phone's ARM build under translation. NOT YET ON A PHONE: speed (run-ahead,
  CRT++, VLM-2, Tempest's Remaster), sound delay, the feel of the touch controls, a real pad in the newer programs.
- Not in: the Steam games, Minotaur Rescue VR, Neon Revolution (Windows programs);
  the Lightshow (it drives the synths' windows); TxK's PC beta. The launcher leaves out what the app has
  no program for.
- TXK, THE VITA'S (2026-12-30): libtxk.so (src/tempest/txk_main.cpp with the Mac's
  lr_vulkan) + libvita3k.so, the Vita3K core: `bash tools/android/build_vita3k.sh` (once, and after a new patch; ~8 min an ABI the
  first time, vcpkg in build-android). The player adds the game (the dump zipped, or .pkg + .zrif) and both firmware files
  (PSVUPDAT.PUP, PSP2UPDAT.PUP). Draws with the phone's Vulkan, memory mapping off (as on the Mac), copied to the
  screen. On the emulator 60 with sound: x86_64, and the phone's build translated. A thumb is no Supertapper tap: B is
  (a finger on the picture only with a real pad there). Log: files/app/tempest/userdata/logs/txk.log.
  60 on the owner's Galaxy S24 (Exynos 2400, Samsung's Xclipse 940), but it LOCKED (three times, 15:14-15:40): two threads
  on the Vulkan queue at once, a copy lost, its fence waited for without an end. The core took the queue lock only from a
  host with a non-null handle, and ours was null (lr_vulkan.cpp g_iface.handle; core patch 0012). Now locked, and the wait
  has an end: asked again after 1 s, after 3 more the program says so and closes (tests: --lose=F, --gpudead=F). The owner then played to level 7 (6 min) with no lock and no copy lost; one small blip in level 6, cause not known (a shader being built?).
- A LOCKED PROGRAM: src/android/hangwatch.cpp (in txk; any program can have it) writes every thread's stack to
  Android/data/<app>/files/hang-<program>.txt after 5 s without a picture; `APP=... bash tools/android/hang.sh txk` fetches it
  and names the functions (the .so files of the same build). Test: --hang=F.
- THE VULKAN VALIDATION LAYER on the emulator (found the above at once; use it for any Vulkan program of ours): Khronos'
  Android binaries (quarantine\vvl) to /data/local/debug/vulkan, `setenforce 0`, `setprop debug.vulkan.layers
  VK_LAYER_KHRONOS_validation`, start the program, read logcat's VALIDATION lines.
- DEFLEX AND HOVER BOVVER 2 (2026-12-30; not on a phone yet): libpocketpc.so, the PC programs on our 386 (NOTES.md "without
  Windows"); their zips are in the app. Held either way (ProgramActivity: FULL_USER); upright, the picture is in the middle
  (owner 2026-12-30; at the top before), MENU over it (clear of the thumbs; under it a 16:9 phone cut it off), Deflex's two sides under it. Touch: menus take the finger as the stylus; Deflex in a level = left half "/", right half
  "\"; mowing = stick and A (touch.h Layout::plain, row). The ARM code's pictures are the PC's own (16 of 16).
- NEON (2026-12-30; from 1.3.0; the owner's phone, 2026-12-30: "Easy 60, phone not even getting warm"): neon_lite, as on the Mac - our own runtime,
  of the ReXGlue SDK the headers alone; android/CMakeLists.txt "Neon". The player adds dash.xex (Add game files). Seen on
  the emulator: the same frames as the PC's (6 presets, x86_64; 3 of them with the ARM code, translated: under 1 of 255
  apart), all 100 presets walked, the screen off / on. Touch: LT / RT = the presets (neon_native.cpp ReadPad), A, B, START,
  two sticks. Renders at 720p (menu: Picture; used from the next start). SPEED: lightsynth/Neon/userdata/logs/neon.log has
  a line every 5 seconds; --neon_bench=true = as fast as it can. TO PORT BACK to C:\Lightsynth: src/lightsynth/neon/src.

## Build
Tools, once: C:\Android\sdk (platform 35, build-tools 35, NDK 27.2.12479018), C:\Android\jdk (JDK 21).
- `bash tools/android/build_cores.sh` - the VICE / Atari800 cores (once; needed by the emulated versions only)
- `bash tools/android/build_apk.sh --phone` -> build-android\LlamasoftMuseum.apk (64-bit ARM). Without --phone: the
  emulator's x86_64 too. --no-games: without the game files. --no-documents: without the manuals (135 MB).
- THE TEST COPY: `bash tools/android/build_apk.sh --phone --test` -> build-android\LlamasoftMuseumTest.apk: org.llamasoftmuseum.test,
  "Museum TEST", a blue icon - installed beside the release, with its own saves, settings and Game Files; no updater in it.
  What the owner tries comes this way: the app on their phone stays the release, as players have it.
- THE KEY (2026-12-26): a release is signed with the project's own key, NEVER IN THE REPO:
  C:\Android\keys\llamasoftmuseum.jks and llamasoftmuseum.properties beside it (its password; another place:
  LLAMASOFT_ANDROID_KEY = the properties file). A phone takes an update only from the same key: lose it and no
  installed copy can ever be updated - keep a copy of both files somewhere safe. Without the properties file the
  app is signed with this PC's debug key (android/app/build.gradle). A copy signed with one key does not install
  over a copy signed with the other: uninstall first (its saves go with it).
- A RELEASE: `bash tools/android/build_apk.sh --phone --release` -> dist\LlamasoftMuseum-<version>.apk too (refuses
  without the key). The version is CMakeLists.txt's (the code x*10000 + y*100 + z). It makes
  dist\v<version>\latest-android.tsv too: ON THE GITHUB RELEASE WITH THE .apk, or no phone hears of it.
- THE UPDATER (2026-12-27; from 1.1.1: older ones are updated by hand, once): the launcher's own screens and
  Updater (src/update/update.h) with another inside, src/android/update_android.cpp: latest-android.tsv -> the whole .apk into
  files/update (goes on where it stopped; SHA-256) -> Installer.java: our package, our key, newer -> Android's installer, which
  asks. Allowed first (Settings > Install unknown apps: asked for before the download). What both updaters share:
  src/update/latest.cpp; net::Get here = WebGet.java. Plain http is open to 127.0.0.1 alone (res/xml/network.xml), for the test:
  tools/android/update_check.py (a pretend 9.9.9: gradlew -PtestVersion=9.9.9).
- Shaders changed: `python -I tools/build_shaders.py` (Windows) AND `python -I tools/build_spirv.py <each folder
  touched>` (Android: without a folder src/shaders alone); native Tempest's: `tools/tempest/t2kn_shaders.py --spirv`.

## How it is put together
- android/app: Gradle packs only. SetupActivity unpacks assets/app.zip into files/app (= Collection\ in a play folder) at
  the first start and when app.version changes; LauncherActivity = the launcher; ProgramActivity = any other program, in
  the process `:program`, killed when it ends (our programs are written to run once).
- android/CMakeLists.txt reads the source lists out of the desktop CMakeLists.txt: a file added there is built here.
- src/android/shim.*: four SDL calls of ours are renamed (GetBasePath, PollEvent, GetKeyboardState, RenderPresent) so the
  programs' sources stay as they are. Android's Back = Esc. winlite.h (as windows.h, src/android/win): the Windows names
  the launcher uses, all answering "no"; src/launcher_win_android.cpp = launcher_win.cpp's other half.
- src/android/touch.*: the on-screen pad is an SDL virtual controller, so bindings and menus are the pad's own; it shows the
  buttons the game uses. From mightyflub's port. Settings touch_controls (auto / on / off), touch_strength.
  GESTURES (owner 2026-12-24, as Jeff's iOS games): the left half is the stick wherever the thumb lands, its centre towed
  close behind it - no ring. Three kinds (touch::Stick): Eight (full on, eight ways, the way held sticky: joystick games),
  Steps (retro8's grid games: a short push = a cell), Smooth, Quick (the Tempests). The right half is A wherever it is touched; in a twin-stick
  game the second stick, its quick tap A. WHICH BUTTONS, which stick, twin or not: touch::Describe, asked every frame
  (retro8_main.cpp: CurrentScreenPad's; atari_stubs.cpp: remap's functions; d2k/main.cpp), else touch.cpp's kPrograms and
  one button a function. A new game with buttons of its own: look there. (The iOS games and Gridrunner++ have their own touch.)
- The launcher by finger (setting touch_ui, on here; launcher_view.cpp "touch"): pages pulled and gliding (g_games_page, the
  list's text g_notes_page), a tap selects, on the selected one starts; the mosaic 15 x 4 (60 games since Neon, TxK, Deflex and Hover Bovver 2); the view and version buttons.
  WITH NO PAD CONNECTED (lview::Fingers; setting test_fingers = 1 / 0 tries either anywhere): a row of buttons with words in
  place of the pad's hints (ButtonRow), the same in the high scores panel; a pad plugged in brings the hints back.
- ONLINE HIGH SCORES (2026-12-27): src/android/net_android.cpp calls LauncherActivity.web (Java's https; the INTERNET
  permission). While the phone's keyboard covers the menu, the name typed shows in the menu's heading (menu.cpp `covered`).
  Android's focus highlight is off on our picture: it made it pale after a key or a pad (ProgramActivity.plain).
- Saves, settings, logs and Game Files: Android/data/org.llamasoftmuseum/files on the phone (linked into files/app); an
  update keeps them, uninstalling deletes them.
- EVERY MENU BY FINGER (src/menu_touch.h, one for all of them; bigger rows): a value stands between two buttons (- + for a
  number, < > for a choice; menu_look.h `fingers`, drawn only with no pad connected), - / + held go on stepping; a drag pulls
  the list itself and it glides on, the selection left where it was (`free`) until a pad's press; a tap beside closes.

- The older menus (Lightsynth's, Tempest's, Defender 2000's, Trip-A-Tron's): src/android/menu_finger.h, included in each (menu_touch.h joined to them).
- PortActivity: Frogacuda's Gridrunner++ (grpp_enhanced), built by its own CMakeLists (build.sh `port`), with touch and
  Back of its own; ours in it: --volume (third_party/patches).
- Native Tempest 2000: one renderer, Direct3D 11's; src/tempest/d3dlite is the slice of it that it uses, on SDL's GPU
  interface (Vulkan); app/shared_texture.h shares the pictures with SDL's renderer. T2KN_GPU = there is one.
- Back opens each program's menu by its own key (shim.cpp MenuKey).

- TOUCHHLE (tools/android/build_touchhle.sh; build.sh calls it): an SDL 2 program beside our SDL 3 - its Java half is
  renamed org.libsdl2.app (build-android/java-sdl2). It draws with desktop OpenGL 2.1, as on a PC: gl4es (third_party/gl4es
  + our patch) turns that into OpenGL ES 2.0; src/gl4es.rs keeps one gl4es state a context. TouchHLEActivity: the three wide
  games are wide, the upright ones turn with the phone, the Goat Ups and Caverns of Minos stay upright without a
  controller, and then the phone's own tilt steers (with one, its stick is the tilt). No pad of
  ours on the screen: they are touch games. Back = the game's own; twice = the launcher.

- ADD GAME FILES: android::TakeFiles copies the picked files into Game Files on a thread; gamefiles::Sort says what each
  is (Report::what); the launcher's panel names those of no use and why (not the version needed / a disc image not
  complete / nothing of ours / not readable) and takes our copies of them away - and the spare copy of a disc (no hard links
  there). Tempest 3000's disc is known by what is on it, any name, on the PC too (gamefiles.cpp T3kDisc); no offer to
  compress an .iso on Android (no libsndfile). The launcher's panels take a finger (lview::PromptHit).

## THE MUSEUM (started 2026-12-31; a test app only, not in a release)
- src/museum on Godot's own Android library (third_party/godot/android/godot-lib.4.8.stable.template_release.aar, from the
  release, checked against SHA512-SUMS.txt; get_third_party.sh does not fetch it yet) as one activity of our app: android/museum
  (MuseumActivity, process :museum). In the app only with gradle -Pmuseum. The launcher's "Walk the museum" starts it.
- Build: `bash tools/museum/export_android.sh` (its scripts -> the .apk's assets: the library refuses --main-pack), then gradlew
  -Pmuseum -PtestApp. Its files go beside the player's: Android/data/<app>/files/museum/files = a release's Collection/museum/files
  with packed_phone (`python -I tools/museum/tex_phone.py`: ETC2 / EAC, surfaces and models 512, 251 MB) in packed's place. Copy them as one tar:
  adb push of the 1,988 files stalled on the phone.
- LIVE GAMES: src/android/exhibit_host.cpp (libexhibit.so, a program) loads lib<program>.so and calls its SDL_main - no window, no
  Java: SDL is given a JavaVM that answers nothing, nativeSetupJNI and nativeResume called as SDLActivity would. The museum's
  starter.gd here() turns a PC program and its arguments into it. SIGTERM is not enough to end one (SDL takes it): SIGKILL.
- Fingers: touch_pad.gd, a pretend pad (number 6) while no real one is there. Android's Back = the pad's.
- A phone starts as the Deck does, at Low, 70 % (museum_menu.gd on_phone).
- MEMORY (S24, 7.4 GB, ~2.3 free): lmkd ended it at ~3 GB before its first picture. A view given another size, a texture replaced:
  the old one's memory goes only when a frame is drawn, and all was built before the first: main.gd _breathe. Now ~1.3 GB on the
  card, still ~3.8 GB in all while it loads. Measure: --x=memcheck, texsteps; tests on a PC: --x=phone,phonetex,touchpad.
- THE GAMES DRAW ON THE PHONE'S CHIP with no window: SDL's offscreen driver on EGL's default display (patches/sdl/0003), opengles2; what
  each says: userdata/logs/exhibit_<program>.log. The VLMs are given Museum/sky_beat.wav to hear (Android lets no program hear another).
- LOADING 45 -> 12 s, its peak lower: freed memory handed back at once (libmuseum_mem.so, mallopt), four worker threads. Also for a phone: three
  pictures in the swapchain (the CPU and the GPU at once), the far CRT look for every recorded screen, 3D at 60 % (50 since).
- SEEN on the S24 (2026-12-31): the smoke walk (--x=smokewalk) through all 26 places, twice, never closed: 28 - 92 a second. HOT: the second
  walk, at 39.5 C, had 13 places under 40 a second, the first 4 (not shown to be the heat alone). The owner's own walk: sound and looks good.
- PACE AND HEAT (Options > Display > Pace; Cooler = 30 to start with): the games keep their own speed at 30 (retro8's sound timed; the others by
  their code). At the lawn, 30 a second: the card 17.9 -> 12.2 ms a picture by 3D at 50 %, CRT++ for the played game alone (crt_look.gd `light`),
  no highlights but on polished things (main.gd _phone_light); skin 40.2 -> 39.9 C over 80 s, before 36.7 -> 38.9 and climbing.
  LAMPS ARE THE REST (4 - 5 ms there), but fading them at 22 m made the lawn dark and the Zone one flat colour: only past their
  reach + 20 m. What costs what on the phone: --x=novsync,perfaudit_2,auditonly_phone. Its chip changes speed as it warms: compare within a run.
- AN EXHIBIT'S WINDOW IS NOT HIDDEN HERE (exhibit.h kWindowFlags; 2026-12-31): SDL on Android throws away all that is drawn
  to a hidden window (SDL_render.c DONT_DRAW_WHILE_HIDDEN), so whatever drew through SDL's renderer sent one black picture
  and no more: VLM-2 (the dark tunnel), the VLM, Super Gridrunner measured on the emulator, the others by the same flag. A
  new exhibit takes its flags from there.
- VLM-2 CRASHED on the phone (effect 51 and others): its feedback read past the end of the last picture, unnoticed on a PC.
  It reads as the Nuon's DMA does now (FbRead: black there); all 152 effects draw the same as before on the PC, and the
  same in ARM code. To port to C:\Lightsynth.
- A CORE BY ITS BARE NAME (Psychedelia's VICE) was not found: the linker reads LD_LIBRARY_PATH at a program's start only, so
  exhibit_host sets it and starts itself again.
- NEON with no window: SDL's offscreen driver has no Vulkan surface here, so its renderer is made without a window and draws
  into a texture (neon_native.cpp); SDL_VULKAN_LIBRARY=libvulkan.so (the driver asks for Linux's name). No CRT++ for the synths there.
- THE SYNTHS PERFORM TO MUSIC and hear nothing here: starter.gd here() gives the VLMs, Psychedelia, Colourspace and the
  showcase Trip-A-Tron Museum/sky_beat.wav.
- THE MUSIC BOX: libmusicbox.so, a plain program (its main, no SDL); it answers on its output, so exhibit_host leaves that
  alone. Tempest 3000's two tunes made on the phone by it; the music picker itself not tried yet.
- THE WHOLE SCREEN, under the camera too: MuseumActivity (cut-out mode ALWAYS, the bars hidden at each focus) AND Godot's
  --edge_to_edge --fullscreen; either alone left a strip or the navigation bar.
- SEEN 2026-12-31: all ten Atari ST disks, Pong and Classic Defender's cabinets, the six light synths of the holodeck, one
  picture or more each; two more walks of all 26 places, nothing closed (30 - 60 a second; the phone at 38 - 40 C).
- THE ZONE AND THE HANDHELDS (2026-12-31): Tempest 3000 draws with Vulkan alone, and there is no window to give it: shim.cpp
  makes its renderer without one, drawing into a texture (t3k only: the others do as well on OpenGL ES, for less). The Pocket
  PC: Deflex and Hover Bovver 2 are our src/pocketpc with a museum link of its own (starter.gd here()); Gridrunner++ has its
  own libSDL3.so, which keeps SDLActivity's calls to itself - exhibit_host.cpp picks them up from RegisterNatives; never told
  it was in front, it waited for ever at its first event (patch grpp 0006 for the rest). The iPad: touchHLE's SDL 2 has the
  same offscreen fix (patches/sdl2), its own files are unpacked to app/touchhle by MuseumActivity (an exhibit has no assets:
  patch touchhle 0072).
- THE VITA AND THE MEMORY: the museum holds ~2.7 GB in the void, Neon and VLM-2 some more; TxK's emulator on top had Android
  close the MUSEUM (LOW_MEMORY). On a phone they are put to rest first, TxK starting 1.5 s later (Exhibit.alone, vita.gd).
- SEEN (2026-12-31, one picture or more each): Tempest 2000, 2500 and 3000, Defender 2000; the Pocket PC's three games; all nine of the iPad's;
  TxK on the Vita. Not played by hand yet.
- THE LAWN AND THE MUSIC (2026-12-31, on the S24): the lawn mown by touch, both views; every album's first and last track
  made (0.2-0.9 s each; --x=warp9,musicevery); "the PC's sound" is not offered (Android lets no program hear another).
- BY FINGERS (touch_pad.gd): BACK (was MENU: the prompts' own word), R3, and a d-pad while something needs one (main.gd
  _wants_dpad), kept clear of the panels and the theatre's strip. Text 150 % to start with, the panels x 1.17 more (ui.gd big).
  A test that is to be touched: no --quit-after (hands_off).
- THE PROCESSOR'S SHARE (2026-12-31): the museum's own thread was most of the heat, the graphics chip a quarter to a half busy. Instructions a
  frame at 30: the lawn 35.7 -> 22.6 M, the Jaguar 43.7 -> 28.1, the bedroom 38.1 -> 10.8. What it was: the touch buttons, the prompt and
  the cartridges' tags drawn anew every frame (now when they change); 62 resting CRTs told to rest; files looked for and the screen's rate
  asked every frame; room 8 run whole from down the hall (every 8th frame: _room8_turn); 200 lamps gone through (every 4th:
  _lamps_keep); 16 loops' sounds decoded unheard (screen.gd: at rest out of earshot, 16 m on a phone); the Zone's films (11 ms of the
  worker threads: Museum\loops\phone, `python -I tools/museum/film_small.py --phone`, copied with the rest). A walk at 40 C,
  no limit: 11 of 26 places at 60 (was 5), 5 under 40 (was 9).
- MEASURING IT: the test copy may be watched by simpleperf (manifest: profileable). Count instructions, not ms: the chip's clock moves with its
  heat. Godot's names: its release page's debugsymbols_android_release.zip. The scripts by function: Godot's own profiler on the PC
  over --remote-debug (--x=phone,touchpad).
- THE SLOW ROOMS (2026-12-31), instructions a frame at 30 and the card's ms: the arcade 70.2 -> 26.6 M, 10 -> 6.8 ms; the foot of the Zone's
  stairs 38.1 -> 24.4 M; the second views (doorways, CRTs) of the holodeck 3.1 -> 1.9 ms, the Tower's door 3.8 -> 2.5, the second room
  4.6 -> 3.4. How: the arcade's two nearest cabinets in view move, the rest hold their last picture (arcade.gd _pick_moving), its films
  smaller; the corridor's video wall at rest from inside the arcade; the Zone's films from half way up the stairs (room4.gd _below);
  a doorway's view at the visitor's 50 % (main.gd door_view); a 1280-wide CRT nobody plays, and Psychedelia's wall, at 800
  (crt_look.gd LIGHT_W); Neon's half view without MSAA; simpler shapes from further off made as a model loads (look.gd _lods: the
  arcade 0.73 -> 0.17 M triangles, 1.8 s of loading in all, some of it on the workers). --x=perfaudit_24,audittris: whose triangles they are.
- STEADY 60 (2026-12-31): the swings were not the phone's clocks but Godot's frame pacer (Swappy): by default it picks the rate itself, a
  busy moment dropped it to 40 or 30 (25.0 / 33.3 ms, rooms of unlike work alike) and it stayed there, the card at its lowest clock.
  project.godot: window/frame_pacing/android/swappy_mode=0, the rate we ask for (Engine.max_fps). Four walks in turn on a warm phone (37 -
  38 C, --x=maxfps60): 23 and 23 of 26 places at 60, none under 40; the old way 16 and 8. Android's performance hints: not needed so far.
- THE MEMORY (2026-12-31, Android's heap profiler on the S24: 3.18 GB in all; it writes 1.6 of that to its swap):
  - 800 MB: Godot keeps an unpacked copy (re-spirv) of every shader with specialization constants. Our patch keeps them packed, unpacked for each
    pipeline: third_party/patches/godot, `bash tools/museum/build_godot_android.sh` -> godot-lib.llamasoft.aar, taken by gradle when it is
    there. (Left to the driver instead: the same memory, but not what it compiled before.)
  - THE LOADING, the second patch: the compiled pipelines were saved cut short, with a size that made the next start refuse them, so nearly every
    start compiled them all again (14 s and more between its first two frames). Now whole, every 300 frames if any are new. `--verbose` before the
    "--" says "Startup PSO cache"; 11 MB is all of them. The first start after an install still compiles them (about 30 s to the hall, then 12).
  - With both, the S24: 3.19 -> 2.30 GB at the hall; 26 places drawn, 25 at 60.
  - ~340 MB: Samsung's driver, the shaders and pipelines themselves. Fewer kinds of material is the only way there.
  - 390 MB of the card's (measured on the PC as a phone, 2340 x 1080): the CRTs' glow levels while asleep (crt_look.gd _glow_size), five doorways' views
    while shut (main.gd _door_views_rest). A 3D view keeps far more than its size, once drawn.
  - Measuring: --x=memcheck (the views by maker), memcheck,memparts (the museum taken apart). A PC UNPACKS ETC2: with phonetex its textures read
    4 - 8 times too large. `perfetto` with heapprofd works on the test app (it is profileable).
- A REAL PAD (Bluetooth): the owner's long play, 2026-12-31: "very good indeed overall". What it found, fixed the same evening:
  - NATIVE TEMPEST 2000 / 2500 looked like the Jaguar's: SDL's GPU renderer wants a Vulkan surface, a windowless program has none, and the
    game fell back to Original graphics (its log says so). src/android/shim.cpp WithoutWindow: made without a window, as Tempest 3000's.
  - VLM-2 choppy in the holodeck (7 - 22 a second): the same, its HD picture was drawn on the processor. Now on the chip: 26 - 29 of 30.
  - THE IPAD'S GAMES at half speed on Cooler: they step once a picture and were held to the 30 ticks. Patch 0073 + ipad.gd tick_hz: told 30,
    the game keeps its own 60 and a picture goes with each tick. Measured 56 - 60 (--x=warp14,ipadup,ipadgame0,ipadfps,maxfps30).
- TxK'S CORE WITH PATCHES 0013 / 0014 (the web's shatter, the CPU optimisations always on; 2027-01-01): on the museum's Vita at 30, the title
  and its demo, TxK's process took 95 - 111 % of a core, 130 - 173 % before (3 starts with, 2 without, S24). Not played by hand yet.
- OPEN:
- GRIDRUNNER++ 1.3.0 (2026-12-31; its frames timed by the screen's own reports): it asks its activity for the screen's rate
  (PortActivity.gameRefresh); as an exhibit the museum's ticks pace it instead.
- The licences: tools/licences.py --edition=android-museum (make_assets.py --museum asks for it). No filmbox in the app: no theatre films, no FFmpeg.

## THE MUSEUM'S FILES (2026-12-31)
- Not in the .apk (Godot and the scripts add ~28 MB to it): 530 MB of their own, fetched by the launcher the first time "Walk the
  museum" is pressed. src/android/museum_files.cpp; the zip reader it shares with the PC's updater: src/update/fetch.cpp.
- `python -I tools/museum/phone_files.py <a release's Collection/museum/files> v<version>` -> dist/LlamasoftMuseum-Android-museum-<version>.zip
  and the list the .apk carries (build-android/museum/list/museum_files.tsv: size, SHA-256, place in the zip, the release's tag). packed_phone in
  packed's place, a film's phone copy under the film's own name (929 -> 666 MB unpacked).
- A RELEASE: the PC museum package, phone_files.py, `build_apk.sh --phone --release --museum`; THE ZIP GOES ON THE GITHUB RELEASE THE TAG NAMES.
  Nothing changed since the list there: the tool keeps it, its zip the older release's - keep that list (it is not in git: KEEP build-android/museum/list,
  or a new zip must go up) and never take an old zip off its release.
- On the phone: the app's own folder, museum/files + files.tsv; what is on its way in museum/getting. A new version fetches what changed alone. Files put by
  hand in Android/data/<app>/files/museum/files are used first, unchecked (tests).
- Tested on the S24 with `python -I tools/android/museum_files_check.py` (offline, the line cut 3 times, a damaged piece, stopped, killed half way), and a
  pretend next version: 11 of 511 MB fetched, a file gone taken away. Not tested: GitHub itself, a full phone, mobile data.

## Tests
- `python -I tools/android/check_games.py mino_goatup ...` = the iOS games.
- `python -I tools/android/resume_check.py [--on=emulator-5554] [id ...]`: a game kept through the screen off / on and Home /
  the icon (pictures in logs\android\resume: LOOK at them, a "put your cartridge here" box passes too).
- An update over an app signed with the debug key: sign with it (LLAMASOFT_ANDROID_KEY=C:/none for gradlew).
- tools/android/phone.sh (source it: shot, tap, key, log, crashes); `python -I tools/android/check_games.py` starts every
  offered 8-bit version on each running emulator -> logs\android\games. "still" = its picture did not change: a
  title screen. BLACK can be the moment between two screens: look again.
- THE WAY IN (2027-01-01): 3D Labyrinth never showed here - its start state was made by OS.execute of retro8.exe; now Starter.run
  (labyrinth.gd begin). Every earlier test said nointro. Try it: no nointro, a new --userdata; eight or so presses to the hall.
- The emulator: AVDs museum, museum2, museum3 in C:\Android\avd; `emulator -avd museum -no-window -gpu host`.
- FASTER: an x86_64 package (gradlew -Pabi=x86_64, after build.sh x86_64; not with MSYS_NO_PATHCONV set) runs the games at
  full speed; the ARM one is translated. Two fingers: sendevent on /dev/input/event2, with a pressure (else it hovers).
  Files the app writes are read at /data/media/0/... (through /sdcard a shell sees an old copy).
- A controller without one: `adb shell uinput FILE` (json; button codes as numbers).

## Found
- A GAME STAYS WHILE THE PHONE IS OFF OR ELSEWHERE (2026-12-29; the owner's phone: Gridrunner iOS was over after the
  screen had been off). touchHLE ended itself when put aside. Now (patch 0071) the game hears what iOS would tell it
  (most pause themselves: Gridrunner is on its pause screen), its settings are saved, OpenAL Soft is held, and SDL sleeps
  until the app is back. With it: OpenAL Soft's OpenSL driver crashed going on after a pause
  (third_party/patches/openal-soft, put in by build_touchhle.sh; cargo does not watch vendor/, so it touches build.rs);
  the emulator's driver forgets the bound renderbuffer with the surface (picture stood still: bound again in
  get_renderbuffer_size); SetupActivity laid over a running game goes away at once. Android may still end the app itself
  when it wants the memory: then the launcher starts afresh.
- THE STICK'S THUMB FIRED AND SPUN THE CLAW (Tempest 2000, 3000; the owner's phone, 2026-12-24): SDL gives the first
  finger to a game as a mouse too - its state, not only the events shim.cpp drops -, so a slide was a spinner and a touch its
  button; the hold then "slowed to a stop": the half-pushed stick alone was left. Games set SDL_HINT_TOUCH_MOUSE_EVENTS
  to 0 now (LM_PollEvent; a real mouse still plays), and the Tempests have a stick of their own (Stick::Quick: full on after
  ~3.5 mm). Held still in play on two emulators: the claw goes round and round, nothing fired.
- 8-BIT GAMES AT 4 FRAMES A SECOND on the emulator: shim.cpp's LM_GetKeyboardState read the clock at every key the game's
  own scan asked for (Iridis Alpha: thousands a frame). It asks only while a key is latched now.
- IRIDIS ALPHA STALLING under a thumb: Enhanced turns part of a push into pulses, and a thumb is never quite straight or
  full. The Eight stick sends a whole push, snapped (input_log: 44 frames R without a gap under a wobble; it was pulsed).
- THE PICTURE CUT OFF AT THE RIGHT / STRETCHED WIDE, touches beside the buttons (Tempest 2000, Defender 2000 on the
  owner's phone, never on an emulator): SDL's swapchain kept a size from before the window settled
  (third_party/patches/sdl/0002; logcat says "swapchain made for ... made again" when it is put right). The first
  version of that patch compared the window with the size last NOTED, not the one the swapchain was MADE at: a change
  while a swapchain was being made slipped through, and native T2K (it makes one more, for its vsync, late in its slow
  start) still lost its right side on the phone. Reproduced by really changing the screen's size (`wm size`) about 0.9 s
  after the program's process is there; now each acquire compares with the size it was made at.
- TOUCHHLE ON GL4ES: glCopyTexImage2D leaves gl4es a texture without a size (drawn white: TexImage2D + CopyTexSubImage2D
  instead); an array's pointer comes back with its buffer's address in it (touchHLE's own drawing has a vertex array set of
  its own: AppArrays); LIBGL_FBOFORCETEX=0; the games bind framebuffer names nobody made (-1: Minotaur Rescue), which has
  to make them; the emulator forgets a bound renderbuffer when the window turns (bound again before its storage).
- A Rust library here: link libc++_static / libc++abi alone - the whole sysroot folder brings a static libc, a crash at load.
- End a program with _exit: exit() destroys locks Android's drawing threads still use - an abort, counted as a crash.
- `am start --esa` splits at commas: "\," inside single quotes, and the \ arrives (TouchHLEActivity takes it out).
- APP_SHORT_COMMANDS is needed for VICE on Windows (the link line is too long), and its linker.list is added to, not
  remade, after a failed run: every symbol twice. build_cores.sh deletes it.
- Os.setenv does not reach native code under ARM translation: App.environment sets everything again through SDL.
- `adb shell input tap` is shorter than a frame: touches are held 100 ms at least.
- VULKAN CHECKS NO ADDRESSES: a buffer read past its end is 0 in Direct3D 11 / 12 and may hang the GPU here - and HLSL's
  "a ? Load(x) : b" loads whichever way a goes. VLM-2's warp did (vlm2_replay.comp.hlsl At): clamp first, then choose.
- SPIR-V keeps a shader's own entry name (d3dlite reads it out of the program).
- A second phone and long runs: the PC must not go to sleep under the emulators.
