# The Android app (branch `android`, started 2026-12-24)

The launcher and the programs it starts as ONE app. Owner: "The most important aspect is the Launcher and as many games
as we can bring"; touch controls that can be turned off, real controllers, "a controller is advised". The museum is not
in it. PLAN.md says what is next.

## Now
- In: the launcher (all three views, its menu, filter, documents, credits, sounds) and the 28 8-bit tiles, 41 native
  versions, with the CRT looks. Seen on the emulator only (Android 15): x86_64, and the phone's ARM build under the
  emulator's translation. NOT YET ON A PHONE: speed (run-ahead, CRT++), sound delay, the feel of the touch controls.
- Not offered (the launcher leaves out what the app has no program for): everything else, until its program is ported.
- Can't come: the Steam games, Deflex / Hover Bovver 2 for Windows, Minotaur Rescue VR (Windows programs).

## Build
Tools, once: C:\Android\sdk (platform 35, build-tools 35, NDK 27.2.12479018), C:\Android\jdk (JDK 21).
- `bash tools/android/build_cores.sh` - the VICE / Atari800 cores (once; needed by the emulated versions only)
- `bash tools/android/build_apk.sh --phone` -> build-android\LlamasoftMuseum.apk (64-bit ARM). Without --phone: the
  emulator's x86_64 too. --no-games: without the game files. --no-documents: without the manuals (135 MB).
- Signed with this PC's debug key: a phone takes an update only from the same key. A release needs a key of its own.
- Shaders changed: `python -I tools/build_shaders.py` (Windows) AND `python -I tools/build_spirv.py` (Android).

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
- Saves, settings, logs and Game Files: Android/data/org.llamasoftmuseum/files on the phone (linked into files/app); an
  update keeps them, uninstalling deletes them.
- menu.cpp: menu::Finger (tap a row, its value's left half steps down, drag scrolls, a tap beside closes); bigger rows.

## Tests
- tools/android/phone.sh (source it: shot, tap, key, log, crashes); `python -I tools/android/check_games.py` starts every
  offered 8-bit version on each running emulator -> logs\android\games. "still" = its picture did not change: a
  title screen. BLACK can be the moment between two screens: look again.
- The emulator: AVDs museum, museum2, museum3 in C:\Android\avd; `emulator -avd museum -no-window -gpu host`.
- A controller without one: `adb shell uinput FILE` (json; button codes as numbers).

## Found
- APP_SHORT_COMMANDS is needed for VICE on Windows (the link line is too long), and its linker.list is added to, not
  remade, after a failed run: every symbol twice. build_cores.sh deletes it.
- Os.setenv does not reach native code under ARM translation: App.environment sets everything again through SDL.
- `adb shell input tap` is shorter than a frame: touches are held 100 ms at least.
