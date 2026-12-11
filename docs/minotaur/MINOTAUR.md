> Folded into the Bootleg Llamasoft Collection 2026-12-11: this is Minotaur Project Remastered's own CLAUDE.md as it
> stood then (paths are C:\Gridios's). Here: third_party/patches/touchhle (the fork as patches, fetched and applied by
> tools/get_third_party.sh), tools/minotaur/build_touchhle.bat -> build\touchhle\touchHLE.exe, src/minotaur (the
> launcher's table, options and menus), Minotaur\ (the IPAs and pictures, not in git). PORTING-NOTES.md and FACTS.txt
> beside this file are its notes. The repo's CLAUDE.md "Minotaur Project" section says how it fits here.

# Minotaur Project PC ports

Goal: get all 9 Llamasoft Minotaur Project games running well on Windows, each
standalone, then (last) a launcher that packages them together.

**Minotaur Project Remastered (MPR)** is the project name and the one play
folder: `C:\Gridios\Minotaur Project Remastered\MPR HLE Port` holds all eight
touchHLE exes (Caverns of Minos, Deflex, Five A Day, Goat Up, Goat Up 2,
Gridrunner, Minotaur Rescue, Super Ox Wars), one shared
`touchHLE_options.txt` (a line per app ID), the log and `touchHLE_sandbox`
(saves split by app ID), plus the Minotron 2112 Windows beta in its own
`Minotron 2112` subfolder. The launcher will go one level up, in
`Minotaur Project Remastered`. Each exe still runs on its own (e.g. handed to
a friend): it writes its options if missing, adds its own line to a shared
file that lacks one, and uses its built-in options if the folder can't be
written. The old per-game folders are deprecated: nothing plays from them,
but they keep the originals (IPA, `.tar`, `.md5`) the builds read. The
Minotaur Rescue Windows beta stays in `C:\Gridios\MinotaurRescue`.

| Game | How | Status |
|---|---|---|
| Gridrunner | touchHLE fork, `Gridrunner\Gridrunner.exe` | done |
| Minotron 2112 | native D3D9 beta + `tools\d3d9-limiter` proxy | done |
| Minotaur Rescue | native D3D9 beta + `tools\d3d9-limiter` proxy | done |
| Five A Day | touchHLE fork, `Five A Day\FiveADay.exe` (bezel, audio fix) | done |
| Deflex | touchHLE fork, `Deflex\Deflex.exe` (landscape, ambient bars) | done (crash fix and stick off the paddles: commit 8e765ed9) |
| Super Ox Wars | touchHLE fork, `Super Ox Wars\SuperOxWars.exe` (splash-art bezel, analog stick via `--icade-analog`) | done (analog stick: commit 059d5e5f) |
| Caverns of Minos | touchHLE fork, `Caverns of Minos\CavernsOfMinos.exe` (wall-texture edge bars, `--minos-pad`, tilt on the right stick) | done (commit 33d1c3c7; the OpenFeint crash fix confirmed by long play, 2026-10-31; the pause/RT bug at low shield or fuel fixed in 20361e30) |
| Goat Up | touchHLE fork, `Goat Up\GoatUp.exe` (`--goat-pad`, tilt type C on the left stick, `--starfield-bars`) | done (commit 4cbcf0f4) |
| Minotaur Rescue (iOS) | touchHLE fork, `Minotaur Rescue iOS\MinotaurRescue.exe` (`--rescue-pad`: the beta's TOUCHY stick finger + per-screen buttons; `--rescue-turn-fix`; the `--ambient-bars` glow on the title and menus, black bars in play; separate from the beta's `MinotaurRescue` folder) | done (commits fd7df226, 429f8874, d92f6f07) |
| Minotron 2112 (iOS) | touchHLE fork, `MPR HLE Port\Minotron2112.exe` (`--minotron-pad`: left stick analog move via a patch of the iCade movement block, right stick aims in 8 via the game's iCade fire bits; left-stick pointer + A outside play; Back per screen, an iCade press on the INFO text pages; ambient glow, black in play/pause) | done (commits a65b5df0, 4de5eddf: game over, stale iCade bits in the save, `--record-scores` on OpenFeint boards 650464-652114). Made because the beta needs the DirectX June 2010 runtime (d3dx9_42 + registered XACT), so it failed from the zip on PCs without it. The launcher runs it (launcher 8f12bbd); the package ships it instead of the beta, which stays in the play folder only |
| Launcher | Rust + SDL2, `launcher\` -> `Minotaur Project Remastered\MinotaurProjectRemastered.exe`; words in `launcher_text.txt` beside it; iPad picture from `launcher\tools\make_launcher_assets.py`; settings passed to the touchHLE games as `--windowed`, `--plain-bars`, `--no-enhancements` (fork commit 9e3df285, which also moved quits from B to Back) | done; own private repo in `launcher` (3dc891b; high scores 5e0f0b9 with fork 850aa6c4: `--record-scores`, `--player-name=`), never pushed. High scores for all 9 games (fork 4e2f82d6, 94b07040; launcher 12941e3, fb19a71; Minotron now via `--record-scores` on the iOS port), see PORTING-NOTES "High scores". Shareable package `C:\Gridios\Package\Minotaur Project Remastered.zip` (2026-10-27, rebuilt 2026-10-31 with the iOS Minotron and a standard zip writer; fresh-install tested on this PC, see PORTING-NOTES "Package") |
| Goat Up 2 | touchHLE fork, `Goat Up 2\GoatUp2.exe` (`--goat2-pad`: a stick pointer on the menus, tilt on the left stick in play; `--volume=0.5`, `--starfield-bars=warp`, `--trim-edges=2`) | done (commits 1541c025, 4fa5b63b; the level editor is untested, the user isn't interested in it) |

**Savepoint 1.2 (2026-10-31):** git tag `mpr-1.2` in the fork (b9a3156f) and the launcher (8f12bbd), `Package\Minotaur Project Remastered 1.2.zip`, and a full backup in `C:\LlamasoftBackups`. Since 1.1: the Minotron iOS port, and a left-stick pointer with A to touch (Start for the old A shortcuts) on the menus and pause of Minotron, Rescue (c4d63d9d) and Minos (b9a3156f). Gridrunner keeps its buttons (the user checked: not needed). Five A Day, Goat Up and Super Ox Wars don't need it.

**Steam Deck and the public build (2026-10-31):** every game runs on the Steam Deck under Proton since fork c6a53ab8 (a Mesa matrix-mode crash). A second package, `Package\Minotaur Project Remastered (bring your own games).zip`, ships no IPAs: players put theirs in a `Games` folder (fork 71122a5c `external_game`, launcher 0444d24; build with `-Public` on `refresh-play-folders.ps1` / `build-single-exe.ps1` / `make-package.ps1`). See PORTING-NOTES "Public build".

**Public GitHub release (2026-11-02, with Llamasoft's permission; the user doesn't want it publicised):** `jedeyesniv-art/MinotaurProjectRemastered` (README, art, release `v1.2` with both zips; `v1.3` 2026-11-14, tag `mpr-1.3`; `v1.4` latest since 2026-11-29 (the phone touchscreen), tag `mpr-1.4` (fork abd25100, launcher cc6398f), zips also as `Package\Minotaur Project Remastered 1.4*.zip`; the user edits that README on GitHub too, so fetch before pushing) and the fork's source (MPL-2.0) at `jedeyesniv-art/MinotaurProjectRemastered-touchHLE`, pushed from `C:\Gridios\Release\fork-publish`: a copy of the fork with the author email rewritten to the GitHub no-reply address and an "unofficial, AI-assisted, not touchHLE's" notice in its README. `touchHLE-src` itself keeps push disabled and is never pushed upstream. To publish fork updates, bring new commits into `fork-publish` with the same email rewrite; never push anything showing the user's hotmail address. The launcher source stays private.

**Touch remote (2026-11-28, fork 3b0180ba):** `--touch-remote` on all nine games' play-folder lines: a phone on the same Wi-Fi opens `http://<PC IP>:8765/` and is the game's touchscreen (real multi-touch, blind, rings on the PC); "turn on tilt" switches to HTTPS and the phone's tilt replaces the accelerometer. Confirmed all working, tilt included, on Android (iPhone untried). Since 2026-11-29 (launcher cc6398f, fork abd25100) it's the launcher's "Phone as touchscreen" setting, with a QR code beside each game's title: the launcher serves the page (an iPad home screen to start games, a two-tap "quit game") and passes the phone through to the game on port 8767. In the 1.4 packages. See PORTING-NOTES "Touch remote".

**Next steps: see `ROADMAP.md`** (Steam art built, waiting on the user's try).

**Sound sweep (2026-10-31):** the tiny pops on high notes in every game were the games' mixers reading past the end of a memory block; `--alloc-padding=16` on all nine (fork d9eef2c2) fixed them, and the user heard every game "clean as a whistle". See PORTING-NOTES "Gotchas" for how to measure a game's sound.

**Local achievements (done 2026-10-31):** `--record-achievements` (fork c9169e61, e80b94b9) records unlocks of 8 games in `touchHLE_achievements.txt` and shows an in-game banner; the launcher lists them per player (3784c01). Names live in `launcher_text.txt`. Details in PORTING-NOTES "Achievements".

**Two-player mode (v2, done 2026-10-31):** "2 Players" in the launcher's dock: two iPads, each game in its player's half on that player's pad (fork `--two-player`, `--pad`, `--window-rect`; launcher 9bc170b). Details in `TWO-PLAYER-PLAN.md` ("As built").

**Read `PORTING-NOTES.md` before starting or tuning a game.** It holds the engine
knowledge, screen-check recipes, presentation techniques, per-game settings
and gotchas.

## Rules

- **Play folder:** every game plays and tests from the MPR HLE Port folder
  (above), with the shared options and saves there. Never make the user run
  things from `touchHLE-src` or `tools`. Option changes go in its shared
  `touchHLE_options.txt` (the `touchHLE-src` copy is the dev/commit one, and
  files an option names, like a bezel or texture, need a copy there too for
  dev runs; don't commit those copies).
- **Single exes:** every touchHLE game's exe has the game, touchHLE's files,
  its options and the files they name built in (`build-single-exe.ps1`), so
  the exe alone runs anywhere. Every exe has the whole shared options file
  built in. Files next to the exe win over the built-in copies, so option
  edits in the play folder work at once; the next build of a game builds
  them in. `build-single-exe.ps1` writes the exe into the MPR folder.
- **Testing:** the user tests anything that needs input (pad, menus, mouse).
  Automated runs are fine for boot, logs and screenshots, and for checking
  the composed screen with desktop captures (`tools\grab_desktop.py`). Hand
  over a build with a short list of exactly what to try.
- **Private fork:** `touchHLE-src` is on branch `private/gridrunner-es2`, with
  push disabled. touchHLE forbids AI-written code, so never push, upstream or
  file issues from it. Commit with a "Private fork: ..." subject once the user
  confirms something works.
- **OpenFeint, Game Center, Facebook, online scores:** keep them disabled or
  dummied out; never make them work. touchHLE fakes the `OpenFeint*`/FB
  classes automatically, but not the other `OF*` OpenFeint classes, which can
  crash mid-game: use `--fake-classes=OF` for any game that has them.
- **Rescue-style scope:** changes for one game stay in that game unless asked
  (per-game profiles or options, not global behaviour changes). New fork
  features go behind an option, off by default; existing defaults (e.g. the
  fixed upright CoreMotion answer) stay as they are for other games.
- **Refresh the package after every patch:** whenever a shipped file changes
  (an exe, the launcher, `launcher_text.txt`, the options, Minotron's
  `d3d9.dll`), commit it and run
  `powershell -ExecutionPolicy Bypass -File tools\make-package.ps1`, which
  rebuilds `C:\Gridios\Package\` and its zip from the play folder (the
  user's rule, 2026-10-27). If the change reaches the public build (a game
  exe, the launcher, the text or options), also rebuild that game with
  `-Public` and run `make-package.ps1 -Public`.
- **Saves and originals are sacred:** never delete the `(iPad container).tar`,
  `.md5`, decrypted `.ipa`, `touchHLE_sandbox` or AppData copies. Look before
  overwriting.

## Working with the user

- The user has good presentation ideas (Super Ox Wars' Mega Drive splash
  bezel, Minos' wall bars and wall texture). Take them seriously, do the
  measuring and maths, and say plainly when an idea needs a different route.
- **Motion sickness:** a still texture beside a scrolling picture made the
  user motion sick. Anything drawn beside the picture must be plain, glow
  with it, or move with it (Minos' bars track the scroll).
- Before handing over presentation work, look at it yourself: run fullscreen,
  capture the desktop, view the contact sheet, zoom on the joins. When an
  approach keeps leaking artefacts after two tunings, step back and find a
  design that can't leak (Minos: averaged colour + the game's own texture,
  not copies of live pixels).
- Give the user full control maps per screen in one message; they reply
  with complete answers and screenshots, which made Deflex and Minos work
  first time.

## House standard for every port

- Fullscreen by default, borderless, with the bars beside the 4:3 picture
  filled by one of the user's favourite styles (details in PORTING-NOTES,
  "Presentation"). **F11 / Alt+Enter** toggles a plain portrait window.
  - **A bezel** made from the game's own art (`--bezel=`, a generator script
    in `tools`): sprites (`make_fiveaday_bezel.py`) or the splash screen
    (`make_superoxwars_bezel.py`). Portrait only so far.
  - **`--ambient-bars`:** a glow of the picture's own colours, bright beside
    it (Deflex, whose shifting colours suit it better than art).
  - **`--edge-bars` (+ `--edge-bars-texture`):** the bars continue the
    picture's own side walls: their averaged colour with the game's wall
    texture over it, scrolling with the picture (Caverns of Minos). A game's
    pad module can switch to the glow on screens where walls don't fit.
  - **`--starfield-bars`:** falling stars on black, copied from the game's
    own starfield (Goat Up; the user called it "completely perfect").
    `=warp`: white stars flying out of the picture's centre in 3D, measured
    from the game's own (Goat Up 2; "stunning"), denser than the game's at
    the user's request.
  - If a game leaves garbage lines at the picture's edges, `--trim-edges=N`
    blackens N screen pixels on each side in fullscreen (Goat Up 2: 2).
- Mouse pointer hides after 2 s still (`--hide-cursor`, default on in the fork).
- Pad: left stick moves (iCade or a virtual finger); **A** starts / taps;
  **Start** pauses and unpauses (usually a tap on the in-game pause icon);
  **Back** (not B: the user's daughter presses B by accident, Nintendo
  style) taps Exit/Quit on the pause screen, and quits the game from the
  title or main menu only. **Esc** does the same as Back. **B** is only
  "back" on harmless pages (info pages, level select), which take Back too;
  it does nothing in play (Deflex: a paddle). Extra screens (info pages,
  difficulty) get buttons the user picks (Minos: X = INFO, d-pad =
  difficulty -/+, A = MORE, B = DONE). Minotron 2112 (the beta) stays native.
- When both sticks are in use, the main held action goes on **RT**, analog by
  pulse width (Minos' thrust).
- Correct speed (60 fps on the user's 120 Hz screen), offline, no popups, and
  4:3 / iPad aspect.
- Clean audio. At the end, sweep every game's sound (the user found Super Ox
  Wars crunchy late; `--audio-resampler`, see PORTING-NOTES "Gotchas").
- Tilt stays available (mouse right-drag). If tilt is part of play (Minos
  aims with it), map it to the right stick (`--right-stick-tilt`), after
  asking how the iPad is held and turned.

## New touchHLE game: checklist

1. Get the decrypted IPA. All nine games' iOS versions are now in their
   folders (Rescue and Minotron in `... iOS` ones). For more, see
   `tools\ipad\dump-app.sh` (iPad 2 at 192.168.0.147, root password
   `alpine`, SSH access approved by the user; details in PORTING-NOTES
   "Tools").
2. Static look: unzip the IPA to the scratchpad and run
   `python -I tools\machinfo.py <App binary>` (frameworks, GL imports, ObjC
   classes) and `python -I tools\objc_methods.py <App binary>`. Note:
   - `iCadeReaderView` and the app's `stateChanged:`/`buttonDown:` handlers:
     disassemble them (`tools\disasm.py`, `arm` for ARM code) to learn which
     iCade bits the game reads; buttons may thrust or select
     (`--button-to-icade`).
   - `OF*` classes besides `OpenFeint*`: add `--fake-classes=OF` up front.
   - Motion: `sharedAccelerometer` / `accelerometer:didAccelerate:`
     (UIAccelerometer) or `CMMotionManager accelerometerData` (CoreMotion,
     which the fork answers with a fixed upright device unless
     `--right-stick-tilt`).
   - The atlas (`<name>.png`, decode with `tools\cgbi.py`): sprites for a
     bezel, and any wall/floor textures (bottom rows in Minos).
3. Add `<bundle id>: --device-family=ipad --dpi-aware --screenshot-every=6` to
   `touchHLE-src\touchHLE_options.txt` and run
   `.\build-and-run.ps1 -App "C:\Gridios\<Game>\<Game> (decrypted).ipa" -Seconds 40`
   (PowerShell; the path must be absolute, since it runs from `touchHLE-src`).
   Read `run.err.log`, then view `touchHLE-src\touchHLE_screenshot_N.bmp`
   (move them to the scratchpad afterwards). Attract modes often play a demo
   and visit the menus by themselves: useful reference frames.
4. Fix whatever stops it in the fork. Usually a missing ObjC method or
   function: add it where similar ones live. (Super Ox Wars and Minos
   needed none.) If it runs but shows little and logs nothing, see
   PORTING-NOTES "Silent stalls" (Goat Up 2's was `rand()`).
5. `powershell -ExecutionPolicy Bypass -File tools\make-play-folder.ps1 -Folder "<Game>" -Ipa "<Game> (decrypted).ipa" -Exe <Name>.exe -Options "<bundle id>: ..."`
   (a generic exe with touchHLE's files beside it, quick to iterate on) and
   hand it over to play, with movement and A already mapped if iCade makes
   that easy. Once it works, add the game to `build-single-exe.ps1` and
   `tools\refresh-play-folders.ps1` so it becomes a single exe.
6. **Ask the user for screenshots and the control map in one go:** title,
   main menu, any extra pages (info, settings), gameplay (showing the pause
   icon), pause screen, end-of-level or game-over screen, plus how each is
   used on the iPad (including tilt: how it's held and how far it turns) and
   which pad button should do what on each. Their screenshots land in the
   play folder (copy them to the scratchpad to work on). Positions they give
   as "% down" are of the whole 16:9 screen, not the game picture: always
   measure on the cropped screenshots (Super Ox Wars' START was 73%, not 80%).
7. Controls:
   - Simple games: `--stick-to-icade` (if iCade), `--button-to-touch` /
     `--landscape-button-to-touch` and `--exit-button=Back` with a per-game
     screen check in `src\gridrunner.rs` (Super Ox Wars).
   - Games whose buttons mean different things on different screens: a pad
     module like `src\deflex.rs` (no iCade: held touches, a stick pointer) or
     `src\minos.rs` (iCade kept for the stick, per-screen taps, A as the iCade
     button except where a screen needs a tap, RT pulses, a per-frame hook).
     Menus with many buttons: a drawn stick pointer with A to touch, shown
     only on those screens (`src\goat2.rs`; the user liked it).
   - Measure colour boxes on the user's screenshots and our captures; see
     PORTING-NOTES "Screen checks". Log each press with the screen it saw.
8. Presentation: pick a style with the user (see PORTING-NOTES
   "Presentation"); generator scripts go in `tools`, their output in the play
   folder. Check the result with `tools\grab_desktop.py` (and
   `tools\grab_pairs.py` for anything that moves) before handing over.
9. Commit when the user confirms, and rebuild that game's single exe. Leave
   the other games' exes alone: they're tested and working, and a rebuild
   only risks them. Rebuild another game only when a change affects it
   (a shared default, a bug fix it needs), and ask first. Run
   `tools\refresh-play-folders.ps1` (about 10 minutes, in the background)
   only when the user asks, e.g. before packaging the launcher, then
   boot-check each exe. Update the status table and PORTING-NOTES.

## Build quick reference

- Fork build: PowerShell, not Git Bash. `build-and-run.ps1` sets
  `CMAKE_GENERATOR=Ninja` and `CMAKE_POLICY_VERSION_MINIMUM=3.5` and builds
  `target\release\touchHLE.exe` (generic, about 1 min incremental). To build
  without running: the same env vars, then `cargo build --release` in
  `touchHLE-src` (log to `C:\Gridios\build.log`).
- Single exes: `build-single-exe.ps1 -Folder "<Game>"` (default Gridrunner)
  stages the game in `touchHLE-src\embedded` and builds with the
  `embedded_game` feature into `touchHLE-src\target-single`, leaving the
  generic exe alone; about 1.5 min each. The game's icon comes from its IPA
  (`tools\make_game_icon.py`); Gridrunner keeps `res\gridrunner.ico`.
  `tools\refresh-play-folders.ps1` does all of them.
- D3D9 proxy: `tools\d3d9-limiter\build.bat`, then copy `d3d9.dll` next to both
  beta exes.
- Backup: double-click `Backup Gridrunner.bat` (zips everything to the chosen
  folder, last used `C:\LlamasoftBackups`).
