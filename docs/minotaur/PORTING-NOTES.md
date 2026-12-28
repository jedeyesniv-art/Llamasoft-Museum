# Porting notes (reference)

Read on demand: when starting a new game, tuning controls, screen checks or
presentation, or working on the D3D9 betas. The rules and checklist are in
`CLAUDE.md`.

## Jeff's iOS engine (Gridrunner, Five A Day, Deflex, Super Ox Wars, Caverns of Minos)

- OpenGL ES 2.0, the same ~51 GL calls. The fork's ES2-on-GL2 layer runs it.
  Files: `UiTheme.xml`, `NeonResources.xml`, textures as CgBI PNGs
  (`tools\cgbi.py` decodes them). Each game has one 512x512 atlas named
  after it (`tp.png`, `sf.png`, `minos.png`) plus a `_chars` font atlas.
- Portrait, iPad build (except Deflex, landscape). Use
  `--device-family=ipad`. Frames are 768x1024 (Gridrunner 768x1029), one
  pixel per point. Screen-check coordinates are in these portrait points.
- **iCade support** (`iCadeReaderView`): `--stick-to-icade` drives movement
  with no patch. The log line "A view took keyboard input (e.g. an iCade
  reader)" (and in some games "iCade became active") confirms it. What the
  game does with iCade varies, so disassemble its handler (see "Controls").
  Gridrunner and Super Ox Wars have `--icade-analog` (a code patch of the
  game's iCade velocity block, per-game layouts in `src\gridrunner.rs`:
  Gridrunner 1.02 at 0x40416, Super Ox Wars at 0x41a68). Other games on
  this engine may have the same block: find the stores to the iCade state
  (`stateChanged:`), then its reader.
- **Pause screen** (shared look in Gridrunner/Five A Day/Super Ox Wars): a
  **rainbow-heart pause icon at the top centre** (~384, 135-150). Tapping it
  pauses and unpauses. Under it: an OpenFeint leaf (does nothing), an
  **Exit sign** (~384, 635) and a TOUCH/TILT control button. Minos has its
  own (PAWS / UNPAWS / QUIT buttons).
- **Title/menu text** is drawn in the engine's pixel font. Positive text
  detection (two lines together) is the reliable "this is the menu" test. A
  missing pause icon is NOT (see Five A Day).
- **Attract modes** run a demo game and visit the menus by themselves, so a
  40 s `--screenshot-every` boot gives reference frames of several screens.
- **OpenFeint:** touchHLE fakes classes named `OpenFeint*` (and FB*, ad
  SDKs); calls return nil and the game carries on. The rest of OpenFeint
  (`OF*`: OFHighScoreService, OFOfflineService... 406 classes in Minos) is
  real code that finds OpenFeint's settings null and crashes (Minos,
  mid-game: null read at 0x8 in `+[OFOfflineService getFormattedAppVersion]`
  called from the run loop, likely a score report at a cavern's end).
  `--fake-classes=OF` fakes them all; Minos boots and plays fine with it. If
  a game has OF* classes, add it from the start. dyld warnings about
  CFNetwork/NSURL error-domain constants come from that dead code and are
  harmless.
- **Motion:** games use UIAccelerometer (`sharedAccelerometer`,
  `accelerometer:didAccelerate:`) or CoreMotion (`[CMMotionManager
  accelerometerData]`, polled; Minos). The fork's CoreMotion always reports
  an upright portrait device, on purpose, so orientation-only games stay
  upright; only `--right-stick-tilt` changes that. By default touchHLE tilts
  the device with the **left** stick (even with `--stick-to-icade`, so
  steering also tilted) and drives a touch cursor with the right stick.
- Pre-existing harmless log noise: `__cxa_atexit` TODOs, AudioSession TODOs,
  the `UIProxyObject` IBFirstResponder TODO, one `glGetError() returned
  0x502` at startup (Minos).

## Controls

- **Learn the game's iCade use by disassembly.** `objc_methods.py` lists the
  app delegate's `stateChanged:` / `buttonDown:` / `buttonUp:`; disassemble
  them (`disasm.py <bin> <start> <end> arm` for ARM code; Thumb is the
  default). In Minos, `stateChanged:` stores the iCade bitmask (up 1, right
  2, down 4, left 8, buttons A-H 0x10-0x800) at an ivar (+0xc84) and the
  game polls it; disassemble the whole binary as ARM to a file and grep for
  that offset to find the readers and which bits they test.
- iCade sends one letter per press and one per release: joystick up/right/
  down/left `w/e`, `d/c`, `x/z`, `a/q`; buttons A-H `y/t`, `h/r`, `u/f`,
  `j/n`, `i/m`, `k/p`, `o/g`, `l/v`. `--button-to-icade=BTN,N` makes a pad
  button iCade button N. Pad modules type letters through
  `uikit::handle_text_input`.
- **Pad modules** (`src\deflex.rs`, `src\minos.rs`): `--deflex-pad` /
  `--minos-pad` make the window report controller buttons as
  `Event::PadInput`; the module recognises the screen on each press and
  taps (holding the touch while the button is held), quits, or (Minos) holds
  the iCade button. Esc acts as B. `minos::frame` runs every presented frame
  (from `eagl.rs`) for things that need polling: RT, and every 10 frames the
  screen check that switches bars.
- **Analog trigger on a digital action** (Minos' RT thrust): pulse width over
  8 frames, held 1-8 frames in proportion to the pull (off below 0.08, solid
  above 0.92). Only acts if the pull starts in play, so a half-pull can't
  repeat-select in menus. A and RT share the one iCade button, so letting go
  of one doesn't cut the other.
- **Tilt on the right stick** (`--right-stick-tilt[=DEGREES]`, default 40):
  the user holds the iPad upright and turns it like a steering wheel, so the
  device reports gravity (sin a, -cos a, 0) for both CoreMotion and
  UIAccelerometer, a from the right stick's left/right (or a mouse
  right-drag). It also turns off the right-stick touch cursor and left-stick
  tilt. The flat-device tilt model can't express a wheel turn: ask how the
  iPad is held.
- `--disable-analog-stick-tilt-controls` doesn't stop stick tilt when there's
  no real accelerometer (the stick is read anyway); use `--right-stick-tilt`
  or check `get_acceleration` in `window.rs`.

- **Red highlight menus** (`src\menu_focus.rs`, 2026-11-14): a pad module
  calls `menu_focus::set(env, Some((screen_id, &rects, first)))` from its
  screen check (rects in view points, measured with a blob script on the
  user's screenshots), `menu_focus::frame` every frame and
  `menu_focus::handle_button` first in `handle_input` (A taps the focused
  rect's centre, held; d-pad moves). The window turns stick pushes into moves
  while focus is on (`set_menu_focus`; no iCade directions or stick paddle
  events then) and `draw_menu_focus` in `present.rs` tints the rect: multiply
  (1, 0.45, 0.45) then add pulsing red (the user turned down a border; a
  stronger multiply hid cyan text). Check placement with a fullscreen
  `grab_desktop.py` capture.
- **B quits from splash pages** in every game; `--quit-button=B` for the
  non-pad games (only ever quits, via the same screen checks as
  `--exit-button`).

## Screen checks

`read_screen_pixels(env, (x, y, w, h))` reads a rect of the presented frame in
screen points (RGBA, rows bottom-up). `fraction(pixels, test)` gives the share
passing a colour test. Simple games dispatch per bundle id in
`src\gridrunner.rs` (`screen_button_action`: `Quit`, `Tap((x, y))` or
`Nothing`); pad modules have their own `recognise()` returning a screen enum.

Recipe for a new game:
1. Get reference frames: our `--screenshot-every` captures (attract/title,
   often menus and a demo too), plus the user's screenshots. The user's are
   3840x2160 with the 4:3 picture centred; crop the middle `H*768/1024` wide
   and resize to 768x1024 (a ruler-marked contact sheet helps place boxes).
2. In Python (PIL), sample the colours, then measure the fraction for
   candidate boxes on every reference frame (a script printing a table of
   frames x boxes). Pick boxes and thresholds with a wide margin (e.g. 0.3
   vs 0.08).
3. Quit only on positive evidence of the title/menu. Make "do nothing" the
   default. Log the measured fractions or screen on each press (`log!` to
   touchHLE_log.txt), so misfires can be diagnosed from the user's log.
4. Order matters: check screens whose features also appear elsewhere first
   (Minos: pause before play, since pause shows the HUD; menu before info,
   since both have the blue corner buttons). Use features that don't change:
   Minos' HUD text flashes green/cyan, but the left ends of its Shield and
   Fuel bars are always solid green.

| Game | Pause (tap Exit) | Quit (title) |
|---|---|---|
| Gridrunner | neutral grey Exit sign (290,582,188,100) > 0.35, tap (384,633) | solid blue START! box (200,780,370,100) > 0.4 |
| Five A Day | blue-grey Exit sign (290,590,188,100) > 0.3 (`|r-g|<14`, `b-r` 12-45, r 65-130), tap (384,639) | purple LOCAL HISCORE (160,740,400,30) > 0.06 AND lavender TOUCH TO PLAY (214,838,346,30) > 0.08 |
| Super Ox Wars | pale EXIT GAME (285,590,195,100) > 0.08 (max 70-235, min >= 0.6 max: the sign is see-through and pulses; 0.12-0.79 with it, <= 0.05 without), else wait up to 0.6 s; tap (382,641) | grey START (200,700,370,95) > 0.25, OR logo blue (275,240,80,60) > 0.3 AND red (400,240,75,60) > 0.3 |
| Goat Up | blue RESUME (250,370,270,100) AND QUIT (250,805,270,95) > 0.3, tap QUIT (384,853) | menu box borders (24,360,12,630) and (734,360,10,630) bright > 0.35 (colours cycle; 0.57-0.96) |
| Goat Up 2 | Exit sign: dark grey face (40-70, neutral) > 0.3 AND light grey letters (125-175) > 0.06 in (280,585,210,110); tap Exit (384,638). Not RESET: it blinks every 0.25 s | title: bright green BUCK! (60,60,560,450) > 0.1, or the attract strip's right border (750,905,14,70) lit > 0.05; game select: blue MODE (695,55,45,60) > 0.3 (checked after the level select's green PLAY, since BACK sits there too) (all in `goat2.rs`) |
| Caverns of Minos | white UNPAWS (200,370,370,120) > 0.15 AND QUIT (250,785,270,120) > 0.12 | title: red bar (250,812,260,25) > 0.5 AND purple ground both corners; menu: blue difficulty - (5,520,60,90) AND NEW GAME (5,770,60,80) > 0.4 (all in `minos.rs`) |

## Presentation

All drawn by `src\gles\present.rs` (`present_frame`), called from
`eagl.rs`'s present for GL games. Bars are the space beside the centred 4:3
picture (1110 px each side on the user's 3840x2160 screen).

- **Bezels** (`--bezel=FILE`, 3840x2160 PNG next to the exe, portrait only):
  generator scripts in `tools` read the IPA directly. From sprites
  (`make_fiveaday_bezel.py`: game-blue sky, a cloud fringe along the picture
  edges, falling fruit; `atlas_sprites.py` numbers an atlas's sprites) or
  from the splash screen (`make_superoxwars_bezel.py`: `Default@2x.png`
  turned a quarter counter-clockwise and halved, so the title reads up both
  panels like Mega Drive box art; each half scaled to the full height and
  cropped to keep the title, with a 60 px dark fade beside the picture).
- **Ambient glow** (`--ambient-bars[=edge,smoothing,near,saturation]`,
  default 0.45,0.4,1.5,1.8): a 32 px smoothed copy of the picture stretched
  behind it, brighter and more saturated beside it (`GLOW_FRAGMENT_SHADER`).
  Shaders are built with `build_program` in `present.rs`.
- **Edge bars** (`--edge-bars=POINTS`): one colour, the average of the
  picture's outermost POINTS on both sides over the whole height, sampled
  every frame (`sample_edge_bar_colours` in `eagl.rs`, two
  `read_screen_pixels` strips) and eased over 0.4 s (`draw_edge_bars`).
  Averaging both sides keeps the bars symmetrical (per side, Minos' title
  came out lopsided). A pad module can switch them off for a screen
  (`Window::set_edge_bars_off`), and then `--ambient-bars` shows instead.
- **Edge bars texture** (`--edge-bars-texture=FILE,POINTS_PER_TEXEL`): the
  game's own wall texture tiled over the bars, multiplied by the colour
  (MODULATE), after dividing the colour by the texture's average (the
  sampled average is the base colour dimmed by the flecks; dividing undoes
  it, the user's idea). It scrolls with the picture: each frame the edge
  strips' brightness down the screen is matched against the last frame's
  (normalised correlation over shifts up to 20 rows, refined with a
  parabola; `best_shift`), the shifts add up, and the texture's v offset
  follows. A match under 0.6 keeps the last speed for up to 10 frames.
- **Starfield** (`--starfield-bars`, Goat Up): `Starfield` in `present.rs`,
  kept per context in `EAGLContextHostObject` (taken out and put back each
  present). Stars live in game points (picture 1024 high) across both bars,
  drawn as a generated soft dot (solid core, linear fade, like the atlas's
  "starfield star" sprite), MODULATE-tinted, additive, one viewport per
  bar. Measured on the game with `--screenshot-every=0.25` and blob
  tracking: 33 per 768x1024 points, sizes 5-14 pt wide x1.3 tall,
  brightness 0.2-0.55, 9 colours, speed 37 + 283*u^2 pt/s, falling
  straight down, new random star at the top when one leaves the bottom.
- **Warp starfield** (`--starfield-bars=warp`, Goat Up 2): the game's
  background is a 3D starfield flying out of the picture's centre (384,515
  measured, the middle). Measured by tracking stars on the game select
  (`--screenshot-every=0.05`, the static menu masked out, nearest-neighbour
  tracks with predicted motion): each track fits true perspective (1/r
  linear in time) 4x better than a zoom; stars appear about 14 s from the
  viewer, sideways spread about +-1400 points-seconds (a square), round soft
  white dots growing from 3.7 to 12 pt and 63% to full brightness as they
  near. `WarpStar` in `present.rs` simulates that (drawn sizes = measured /
  0.8, as the blobs were thresholded at 60/255) and draws the stars that
  fall in the bars; a star leaving the picture flies on through them. A
  Python simulation matched the game's speed at every radius. The game's
  density (45 stars, about 42 in the picture) left about 2.4 in the bars;
  the user asked for +50% twice: 102.
- **Trim edges** (`--trim-edges=PIXELS`): after the picture, paints PIXELS
  screen pixels black at its left and right edges (only with bars), for a
  garbage line Goat Up 2 sometimes shows there; checked with a full-res
  capture (the outermost 2 of columns 1110-2729 at 4K black).
- **Tried and dropped** (Minos): carrying the live edge strip out in
  mirrored tiles, even cleaned by a median-vote shader (3 samples across x 5
  rows down, distance tolerance). Explosions, wall hits, clouds and floating
  text are partly see-through over the wall, so they always leaked into the
  bars and repeated across them. Don't copy live pixels into the bars.
- **Checking it:** `--screenshot-every` has only the game's frame. Run the
  exe fullscreen in front and use `tools\grab_desktop.py` (DPI-aware 4K
  captures, saved at 1920x1080); zoom into the join between bar and picture.
  For motion, `tools\grab_pairs.py` grabs pairs back to back and compares
  how far the wall and the bar moved (Minos: within a pixel in 13 of 14).

## Per-game touchHLE settings (play folder `touchHLE_options.txt`)

- **Five A Day** (`uk.co.llamasoft.tp`): `--device-family=ipad --dpi-aware
  --sharp-scaling --stick-to-icade --deadzone=0.18 --button-to-touch=A,384,512
  --button-to-touch=Start,384,150 --exit-button=Back --fullscreen
  --bezel=fiveaday_bezel.png`. Needed fork fix: `+[NSThread mainThread]`.
  Widescreen was tried and dropped: the engine stretches a fixed 768-wide
  world over any surface (one `WorldViewProj`, `gl_Position = pos0 *
  WorldViewProj`). Un-stretching in the shader is possible, but untested:
  the game probably draws little beyond its 768-wide edges, so it was judged
  not worth it.
- **Deflex** (`uk.co.llamasoft.deflex`): landscape, same engine, no iCade,
  OpenFeint/GameKit faked. Needed fork fix:
  `+[UIView setAnimationTransition:forView:cache:]` (effect skipped; Goat
  Up needs it too). `--screenshot-every` frames come out sideways in
  landscape (the raw portrait renderbuffer). Options: `--sharp-scaling
  --ambient-bars --deflex-pad --disable-analog-stick-tilt-controls
  --fullscreen`. `src\deflex.rs`: per-screen actions (title, level select,
  play, pause, end of level, told apart by colour boxes in landscape
  points), touches held while a button is held, and a stick-driven pointer
  with A to drag on the level select. Sharp scaling in landscape needed the
  centre-rotation fix in `present.rs`. The game strobes (PLAY pulses, a
  pressed paddle flashes red and grows, the field shows through), so single
  frames failed their colour test: the pointer dropped mid-drag, Back
  stopped quitting and paddle presses went missing. Fix: `recognise_held`
  keeps the last recognised screen for 1.5 s while the check sees nothing
  it knows, plus a looser blue for PLAY. Use the same for any game whose
  presses need a colour match in play. That hold has a cost: presses just
  after a screen changes still act on the old screen (mashing the stick as
  a level ended tapped NEXT), so the stick no longer works the paddles
  (fork 8e765ed9; paddles are X/B, d-pad, shoulders, triggers, stick
  clicks). The same commit fixed a crash: a stick paddle held as the level
  select appeared was never lifted (the pointer takes the stick over), and
  the next press put the finger down twice, which `ui_touch.rs` asserts on
  when another touch is held. Pad modules that hold touches must lift a
  held one before pressing it again.
- **Super Ox Wars** (`uk.co.llamasoft.sf`): portrait, no fork fixes, iCade.
  On the iPad you drag the ship. Attract (oval logo, cycles score/story
  pages over a demo) -> any touch -> menu (grey START button, centre
  384,748) -> play -> pause (rainbow heart 384,135 unpauses; EXIT GAME sign
  382,641). Options: `--stick-to-icade --deadzone=0.18
  --button-to-touch=A,384,748 --button-to-touch=Start,384,135
  --exit-button=Back --audio-resampler=bsinc24 --fullscreen
  --bezel=superoxwars_bezel.png`, plus `--icade-analog=0.15,1` (commit
  059d5e5f; the user: "absolutely perfect"). Don't use `--stick-to-swipe`
  here: the game's touch path trails the finger, which felt slidey.
  Controls confirmed perfect by the user. B
  does nothing on the attract pages other than the logo one (A, then B).
  Fixed later (commit 180928e1): B missed EXIT GAME over the purple floor
  (the sign's grey takes the floor's tint; the attract demo shows the sign
  too, over every floor, which made good reference frames); and the audio
  was crunchy: its AudioUnit mix is 11025 Hz 16-bit mono and OpenAL Soft's
  default resampler is linear, so `--audio-resampler=bsinc24`. The game's
  own mix is hot and hard-clips ~0.006% of samples in big moments (it would
  on the iPad too).
- **Caverns of Minos** (`uk.co.llamasoft.minos`): portrait, no fork fixes to
  boot, real OpenFeint compiled in. Thrust/Gravitar-style: STEER (bottom
  left) and THRUST (bottom right) touch zones, fire automatic, its direction
  from tilt. Title -> cavern + difficulty menu (info pages from INFO) ->
  play -> pause (PAWS 385,597, faint and fading; UNPAWS 384,428; QUIT
  384,846). Menu taps: difficulty - (60,567) / + (708,567), INFO (90,978);
  info DONE (90,978), MORE (678,978). Options: `--sharp-scaling
  --stick-to-icade --deadzone=0.18 --minos-pad --right-stick-tilt
  --fake-classes=OF --edge-bars=10 --edge-bars-texture=minos_wall.png,2.6
  --ambient-bars --fullscreen`. Pad: left stick steers (iCade), right stick
  aims (wheel, 40 degrees), A or RT thrusts (RT analog), A selects in menus
  and is MORE on info pages, B quits from title/menu, DONE on info, QUIT
  when paused; Start pauses/unpauses; X INFO and d-pad difficulty on the
  menu. Bars: every cavern has a 28-32 pt wall down both screen edges, whose
  colour changes through the game; the atlas's 16x16 white tile with 20
  grey flecks at 192 (0.753, mean 0.981) is drawn tinted at 2.6 pt per
  texel (fitted to a frame, correlation 0.63), so a clean wall averages
  0.981 of its base, exactly as measured. `tools\make_minos_wall_tile.py
  <ipa> <png>` extracts it (atlas 18,435-34,451). The glow takes over on the
  menu and info pages (blue side buttons). The atlas also has brick and
  grass tiles: if later caverns use them, the bars keep the right colour but
  show flecks. Open: the user is to play through a cavern end, game over and
  hiscore to confirm the OpenFeint fix. Confirmed: the user played it
  extensively (2026-10-31) with no crash; the bug they found then: pause
  and RT stopped once the Shield/Fuel bars changed colour (play was told by
  the bars' green ends); play is now told by the green labels (fork
  20361e30).
- **Goat Up** (`uk.co.llamasoft.Goat`, v1.01): portrait, universal, same
  engine (atlas `goat.png`, font `chars.png`), no fork fixes to boot. No
  iCade reader: touch only, plus CoreMotion (`EAGLView.motionManager`) and
  real OpenFeint (`--fake-classes=OF`). Menu: MORE INFO, OpenFeint leaf,
  CONTROL TYPE-A box (MOVE strip left, JUMP right), TOUCH TO START box with
  bests. A fresh save shows How To Play, then plays a game by itself; GOAT
  OVER shows this-game/lifetime stats. Control types: A = left half a
  virtual stick (about an inch of thumb for full speed), right half jump
  (tap short, hold long); B = flipped; C = tilt (about 20 degrees each way,
  wheel-style like Minos), touch anywhere to jump. Pause: faint blue ghost
  sign (384,185); pause screen RESUME (384,420), QUIT (384,853). Menu taps:
  MORE INFO (200,440), CONTROL TYPE (384,643), TOUCH TO START (384,875);
  info MAIN MENU (170,962), MORE INFO (648,962). Options: `--sharp-scaling
  --fake-classes=OF --goat-pad --left-stick-tilt=20 --deadzone=0.12
  --starfield-bars --fullscreen`. `src\goat.rs`: type C on the left stick, A
  holds a touch at the bottom right (690,960) to jump; menu A START, X
  CONTROL TYPE, Y MORE INFO, B quits; info A MORE INFO, B MAIN MENU; Start
  pauses/resumes; B QUITs when paused. The info pages' buttons flash
  colours, so they're found by shape (lit top/bottom edges, dark strip
  inside). All confirmed by the user (commit 6afa7d07). Bars:
  `--starfield-bars` (commit 4cbcf0f4) in place of the glow; the user
  asked for a black starfield like the game's background and confirmed it.
  The game scrolls vertically as the goat climbs, but its stars don't
  follow the scroll (they fall at their own speeds, no sideways drift), so
  the bar stars ignore it too.
- **Goat Up 2** (`co.uk.llamasoft.Grunt`, v1.0, binary "GoatUp 2"): portrait,
  same engine (atlas `grunt.png`, font `grunt_chars.png`), Game Center (not
  available, fine), no OpenFeint. Plays four built-in games of 20 levels
  plus a level editor (MODE: EDIT GAMES; EXPT/IMPT/NAME/EDIT, a TERMINAL),
  which the user doesn't care about and is untested; the fork has no
  CoreText (the game imports `CTLineDraw`), so expect a panic there. Fork
  fixes (commit 1541c025): Darwin `rand()` (the built-in games are
  `DEFAULT_0..3`, XOR-scrambled with `srand(0xf105513b)` + `rand()`; see
  "Silent stalls"), `UIWindow setRootViewController:`,
  `cStringUsingEncoding:` terminator, printf `%-Nd` (a fresh save). Screens:
  title (BUCK! sign, TOUCH TO BEGIN; the attract demo plays levels and also
  shows the play HUD) -> SELECT GAME (MODE toggles PLAY/EDIT GAMES; arrow
  per game) -> level select (BACK 717,97; arrows; PLAY 384,920) -> play
  (faint pause heart 384,150) -> pause (heart again to unpause; RESET
  384,410 toggles red/yellow and doesn't restart the level, probably back
  to the last restart point; Exit 384,638; control type 384,840, cycling
  TILT and two TOUCH types; the game remembers it). End-of-level screens
  pass with a touch. Options: `--sharp-scaling --audio-resampler=bsinc24
  --volume=0.5 --goat2-pad --left-stick-tilt=20 --deadzone=0.12
  --starfield-bars=warp --trim-edges=2 --fullscreen` (the mix is very loud;
  the user asked for half; bars in "Presentation", commit 4fa5b63b). `src\goat2.rs`: the pointer (`Window::set_pad_cursor_enabled`,
  Deflex's) on game select, level select and anything unrecognised, with A
  touching through the window; play: A holds a touch at (690,960) to jump,
  Start the heart; pause: Start heart, Y RESET, B Exit, X control type;
  title A begins, B quits; game select B quits; level select B BACK. When
  the pointer comes on, held touches are let go (A's release would go to
  the pointer). All confirmed by the user. iCade: `stateChanged:` stores
  the mask at +0xc84 like Minos, but its readers weren't traced; not
  needed.
- **Both Goat Ups start on the tilt** (2026-12-23): a new save of either is on
  a touch type, which no pad can steer. `goat.rs` `start_on_tilt` sets it at
  every start when `--left-stick-tilt` is on: a word of the save block
  (`getSaveData`: byte 80 in Goat Up, 3208 in Goat Up 2; 0 / 1 touch, 2 tilt).
  RB = X (control type) and LB = Y too: the museum's iPad keeps X and Y.
- **Minotaur Rescue, iOS** (`uk.co.llamasoft.minorescue`, 1.0, binary "Mino
  Rescue") and **Minotron 2112, iOS** (`uk.co.llamasoft.minotron`, 1.01,
  binary "Minotron"): pulled from the iPad 2026-10-26 into `Minotaur Rescue
  iOS` and `Minotron 2112 iOS` (kept apart from the Windows betas' folders).
  Both universal, landscape only (Info.plist), min iOS 3.0, the same ES2
  engine (armv6 + armv7, both decrypted), UIAccelerometer, real OpenFeint
  2.7.5 (about 500 `OF*` classes: `--fake-classes=OF`), Game Center, and an
  11025 Hz Audio Unit mix (`--audio-resampler=bsinc24`). Both booted with no
  fork fixes and play their attract demos; their NSLog output appears in
  `run.err.log` ("Mino Rescue[0] Strength 2", "BLOW UP!"). Rescue is done
  (commit fd7df226, single exe), with `--rescue-pad --rescue-turn-fix
  --disable-analog-stick-tilt-controls` added to the options below. Rescue: atlas
  `spacewars.png`, no iCade, one-finger control ("stroke screen gently to
  control ship"). Rescue's pad (`--rescue-pad`, `src
escue.rs`): the
  beta's touch_stick finger ported with its ini tuning (dead 0.2, curve 2,
  start 0.25, release 0, area 0.55-0.97 x 0.55-0.95; speed
  `--rescue-touch-speed`, default 1 screen height/s) plus taps per screen;
  the iOS version pauses on a double tap of the sun (scheduled over 11
  frames), and play looks like the attract demo, so it's tracked as state
  (START on the level select until a menu shows). Text pages from INFO are
  known by their green deer BACK icon (bottom right, tapped by A/B); the
  stick scrolls them with a drag finger. Game over is a tap: A in play
  taps the middle. Ship steering: the
  touch code (0xf078) stores each finger's drag vector from where it went
  down; the ship update (0x3f330) sets the heading to atan2(-dy, dx) - pi/2
  and eases the angle toward it, but its wrap for a difference over pi is
  `2pi - diff` (should be `diff - 2pi`), so turns across "pointing left"
  went the long way round: the twitch on left nudges (the beta twitches the same way; not checked in its code).
  `--rescue-turn-fix` patches that one vsub at 0x3f228 (armv7). A new
  touch's drag vector starts at zero, and atan2 of zero steers the ship
  right until the touch moves, so the pad finger makes its first move in
  the same frame it goes down (a late first move swung left nudges
  round). Any virtual finger for a game that steers by drag vector needs
  this. Bars: the glow on the title and menus, black in play, pause and
  the attract demo (`Window::set_ambient_bars_off`, from the pad module;
  the noisy starfield made a messy glow). Screen checks in play must
  survive colourful explosions: a yellow one passed for the info screen
  once (lost stick, B quit), so menus also need the purple band under
  their headers and play ends only on two checks running. Minotron: atlas `minotron.png`. Ported 2026-10-31 (fork a65b5df0,
  `--minotron-pad`, `src\minotron.rs`; single exe `MPR HLE Port\Minotron2112.exe`)
  because the Windows beta needs the DirectX June 2010 runtime (it imports
  `d3dx9_42.dll` and creates XACT through COM, which needs the runtime's
  registration), so it failed from the zip on other PCs. The game has full
  iCade twin-stick code (armv7, ARM): the iCade word is at `[engine + 0x34]
  + 0xc94` (engine = `[player + 0x164]`), the CONTROL setting (ADAPTIVE /
  RIGHT / LEFT HANDED: which touch moves) at +0xc98. With no aim touch,
  iCade buttons aim: 0x10 left, 0x100 right, 0x40 up, 0x80 down, pairs for
  diagonals (touch aim is squared to the same 8 directions, so nothing is
  lost); the right stick, snapped to 8 sectors, sets them in the word. The
  joystick bits set the player's velocity (f64 at +0x9c / +0xa4) to +-0.006
  in a block at 0x5f4d4-0x5f544, replaced with a host call that sets it from
  the left stick (capped at 0.006 like touch). The player update runs behind
  the menus too (they have a live demo), so screens are told by colour
  (table in `minotron.rs`; play needs the score bar's yellow LEVEL AND
  magenta LIVES: LEVEL alone once passed on an INFO text page). Outside play
  a left-stick pointer, A touches (the user's choice over buttons). Back:
  quit from the main menu, BACK on info/level select, QUIT GAME on pause,
  and an iCade button press elsewhere, which leaves the three INFO text
  pages (they have no button; any iCade button or left/right leaves them).
  Start pauses (taps the score bar at 512,20) and unpauses. `--ambient-bars`
  glow on menus, black in play and pause. The user: gameplay "feels
  perfect".
- **Gridrunner** (`uk.co.llamasoft.gridrunner`): its built-in options come from
  `tools\gridrunner_options.txt`, and the live copy is
  `Gridrunner\touchHLE_options.txt`. iCade + analog patch
  (`--icade-analog=0.1,1.485`: top speed raised 10% from 1.35 at the
  user's request, 2026-11-10, fork adaa97bf), Start/Y/dpad
  button-to-touch, RB rotates to landscape (retro mode; was Back until quits moved to Back), bezel,
  `--move-to-margin` HUD, `--nearest-textures --smooth-render-textures`.
  Rebuilt 2026-10-25 21:53 with F11, hide-cursor, the audio fix, the
  landscape sharp-scaling fix and the screen-button refactor (later rebuilt
  for commit 048beac5: render textures go crisp in retro landscape, because
  the retro screen is one stretched render texture). Rebuilt 2026-10-26 for
  commit 1541c025, which includes the Minos commit's (33d1c3c7) rework of
  shared code it uses (the text-input path that carries iCade letters, the
  presenter) and Darwin `rand()`, and again for 4fa5b63b. The user checked
  its controls: perfect, leave them alone. Commit 0417b6f3 (asked for by
  the user): X also taps the mode button (Y already did), and Back cycles
  iOS, C64 (landscape left) and VIC-20 (landscape right) with
  `--rotate-three-ways`. The game draws its VIC-20 version upside down for
  landscape right (on the iPad too), so `--upright-landscape-right` shows
  and maps it as landscape left. Oxtended Mode (the old in-app purchase:
  VIC-20/C64 versions, pure/casual modes) is permanently unlocked in 1.2,
  which has no StoreKit; its "locked" flag at 0x6cd20 is only ever 0.

## touchHLE fork: private options (see `OPTIONS_HELP.txt`)

- Input: `--stick-to-icade`, `--button-to-icade=BTN,N`, `--icade-analog`,
  `--button-to-touch=BTN,x,y`, `--landscape-button-to-touch`,
  `--button-to-rotate`, `--exit-button=BTN`, `--retry-button=BTN`,
  `--mouse-to-swipe`, `--right-stick-tilt[=DEGREES]`,
  `--left-stick-tilt[=DEGREES]`; pad modules `--deflex-pad`, `--minos-pad`,
  `--goat-pad`, `--goat2-pad`.
- Presentation: `--bezel`, `--ambient-bars`, `--edge-bars=POINTS`,
  `--edge-bars-texture=FILE,POINTS`, `--starfield-bars[=warp]`,
  `--trim-edges=PIXELS`, `--move-to-margin`, `--sharp-scaling`,
  `--nearest-textures`, `--smooth-render-textures`, `--hide-cursor=SECONDS`
  (default 2), F11 / Alt+Enter (always on).
- Compatibility: `--fake-classes=PREFIX,...` (more classes to fake, e.g. OF).
- Audio: `--audio-resampler=NAME` (Audio Unit output; bsinc24 for low rates),
  `--volume=FACTOR` (Audio Unit output gain, 0-1).
- Debugging: `--perf-log=FILE` (F9 marks), `--screenshot-every=SECONDS`
  (BMPs in the working folder); the environment variable `TOUCHHLE_GAME_LOG`
  prints Goat Up 2's own debug log (see "Silent stalls").

Options files must have no BOM (write with `UTF8Encoding($false)`).

## Silent stalls (runs, draws a little, logs nothing)

Goat Up 2 showed only its starfield, with no errors, and ignored touches.
What found it, in order of usefulness:
- **The engine's own debug log.** Jeff's engine calls a printf-style log
  function everywhere (in Goat Up 2 four 8-byte empty stubs at 0x3ce54...,
  `push {r1,r2,r3}; add sp,#0xc; bx lr`, called with a format string in
  r0). Pointing them at a host function prints the game's narration
  (`goat2::apply_log_patch`, behind `TOUCHHLE_GAME_LOG`; copy it for
  another game, finding the stub by its callers' strings). Goat Up 2's
  went silent right after "MSTO" (main screen turn on).
- **Count the draw calls per frame** (a temporary dump in `glDrawArrays`):
  two draws (starfield to an offscreen texture, texture to the screen)
  meant rendering worked and the game had nothing else to draw.
- **A selector trace** (temporary: print each selector the first time
  `objc_msgSend_inner` sees it) shows what the app asks UIKit for, but only
  first sends.
- **Compare against the iPad's save** (in `(iPad container).tar`, read
  only): the save held the built-in levels as plain text where ours had
  garbage, which pointed at the unscrambling in `-[EAGLView loadDefault]`:
  `srand(0xf105513b)` then each word XORed with `rand()`. XORing the shipped
  file with the iPad's plain text gave the exact `rand()` sequence, which
  matched Darwin's (FreeBSD `do_rand` without weak seeding: Park-Miller
  16807 with Schrage's method, the `unsigned long` context divided
  unsigned, so seeds above 2^31 work as on the iPad). touchHLE had its own
  xorshift. Fixed in `libc\stdlib.rs`: every game now gets iOS's sequence.
  Any other libc function whose exact output a game depends on (`random`,
  hashing, float formatting) could cause the same kind of stall.
- `tools\click_window.py` scripts mouse clicks into a dev run (past the
  title, into a level, onto the pause screen) with `--screenshot-every`;
  it showed Goat Up 2's RESET blinks and is a toggle.

## Speed slider (`--speed-adjust`, 2026-11-14)

`src\speed.rs`: a factor (tenths, 5-15) per app ID in `touchHLE_speed.txt`
beside the exe, applied in `gridrunner::icade_analog` (acceleration and top
speed) and Minotron's `tick` (`SPEED * PAD_SPEED * factor`). Pause is seen by
`gridrunner::pause_showing` (the `--exit-button` sign checks, portrait only)
or `minotron::paused`, held 1 s (Super Ox Wars' sign pulses); LT/RT presses
(polled, `Window::left_trigger`) step it only then. The card is drawn by
`eagl.rs` with `present::draw_card` (bottom 4%, 60% wide portrait, 40%
landscape to clear Minotron's QUIT GAME), text via
`achievements::render_card`. The user's chosen speeds were baked into the
options as the new 100%.

THE PROMPT ONLY WHEN PAUSED, AND ONLY WITH A CONTROLLER (2026-12-28, patch 0070): particles in Super Ox Wars passed for
its EXIT GAME sign in play (seen once in a minute's play). Now the game itself must say it is paused too: a byte of the
game struct, 1 = paused (Gridrunner +0xc4, Super Ox Wars +0xcd2: found by comparing the struct in play and paused;
`Layout.paused`), Minotron by its player update, which stops (`speed::in_play`). Without a controller no prompt: it is the
stick's speed, a finger moves the ship itself.

## Fingers beside the picture (`--outside-touches=L,T,R,B`, 2026-12-28, patch 0069)

On a phone the bars are a third of the screen; a touch that began there was dropped (no window under it). Now it lands at
the nearest spot at least L,T,R,B points in from the picture's edges, and moves by as much as the finger does from there
(`window.rs` `shift_finger`; real fingers only, not the mouse or the touch remote). The values are each game's, in
`src/minotaur/minotaur.cpp`: where no button of its is, on any screen.
- Minotron 40,300,40,170 and Rescue 40,300,40,210: the menus' middle band; not the score bar (pause).
- Deflex 90,655,90,113: every spot of a side bar is that side's paddle, just above PLAY / RETRY / NEXT.
- Caverns of Minos 40,890,40,129: STEER / THRUST, between NEW GAME and INFO / HISCORES.
- The rest 40,1010,40,8: the bottom edge, for the bar above too (Goat Up's PAUSE sign reaches the top edge).
Tried in play on the emulator: all nine, two thumbs at once in Minotron and Deflex, Super Ox Wars with the phone sideways. Not
tried: Gridrunner's C64 / VIC-20 modes (turned: right and bottom win), a PC touchscreen.

## Touch remote (`--touch-remote`, 2026-11-28, fork 3b0180ba)

A phone or tablet on the same Wi-Fi is the game's touchscreen, blind (no
picture on the phone). The user on Gridrunner: "works SO WELL".

- `src\touch_remote.rs` serves `touch_remote.html` (built in with
  `include_str!`) on port 8765 (`--touch-remote=PORT` to change), on
  `0.0.0.0`, so Windows asks once per exe to allow it on the network. The log
  gives the address (`http://<PC IP>:8765/`; this PC 192.168.0.222).
- Touches: the page sends `d|m|u id,x,y ...` (fractions of the picture as
  the player sees it) over a hand-made WebSocket; the window drains them in
  `poll_touch_remote` into `FingerId::Remote` touches via `view_to_app`, so
  rotation and landscape follow the display. Down/up pairs are kept
  consistent; a disconnect lifts its fingers. The PC sends `v W H` when the
  picture's shape changes; the page reshapes (and says "turn your phone").
- Rings on the PC (`present.rs`, after the virtual cursor): the user had
  them halved in size and opacity; now radius 11 px per 768 of picture
  height, white at 25%.
- Tilt needs HTTPS (phone browsers hide motion from plain pages). The same
  port sniffs the first byte (0x16 = TLS) and answers HTTPS with rustls
  (`ring` backend, no aws-lc build tools) and a self-signed certificate
  from rcgen, saved as `touchHLE_remote_cert.txt` beside the exes (shared by
  all games, so the phone's warning is accepted once; remade if the PC's
  IP changes). It holds a private key: git-ignored, and `make-package.ps1`
  copies an explicit list, so it never ships. The page's "turn on tilt"
  goes to `https://`; iPhones need a tap for permission.
- The page sends `t x y z`: gravity in iOS convention (x right, y up, z out
  of the screen, in g; flat on its back = (0,0,-1)), turned into the screen
  frame with `screen.orientation.angle`. iPhones report that sign already,
  Android the reverse (decided by user agent). `Window::phone_acceleration`
  turns it into the device's axes; it wins in `get_acceleration` and in
  CoreMotion's `acceleration` while fresh (0.5 s), over any pad tilt.
- Tested by script on this PC (touch, multi-touch, HTTPS, tilt reception;
  round trip 0.04 ms plain, 0.36 ms TLS). **The user confirmed everything
  working, tilt included, on Android (2026-11-28).** iPhone untried (its
  sign convention and the self-signed wss are the risks).
- ~~On all nine games' lines~~: since 2026-11-29 it's the launcher's
  setting (below), off the options lines.

**Through the launcher (2026-11-29, launcher cc6398f, fork abd25100; the
user: "perfect").** Settings, "Phone as touchscreen" (`phone=` in
`launcher_settings.txt`, off by default), with a QR code of
`http://<PC IP>:8765/` beside each touchHLE game's title. The phone only
ever talks to the launcher (`launcher\src\phone.rs`): port 8765, HTTP and
HTTPS (sniffed, rustls + rcgen, the games' own `touchHLE_remote_cert.txt`
in MPR HLE Port, so one certificate warning). It serves the fork's
`touch_remote.html` (`include_str!` from `touchHLE-src`, so they never
drift) with `phone_menu.html` added: an iPad home screen (wallpaper
`assets\phone_wallpaper.jpg` from `make_launcher_assets.py
--phone-wallpaper`, the nine icons) while no game runs; `/menu.json` gives
`playing` and the games, `/play?i=N` starts one (the main loop takes it as
an A press on that icon). Games get `--touch-remote=8767`, and the
launcher pipes `/ws` to `127.0.0.1:8767` (the fork takes tilt on plain
connections too). A two-tap "quit game" in the page's bar: `/quit`, the
launcher posts WM_CLOSE to the game's window (the fork exits cleanly,
"User requested quit"), kills it after 8 s. Not in two-player mode (the
server stops). Why: the first try (games serving the page themselves) left
the phone loading forever on the launcher screen, since Windows Firewall
drops requests to a closed port. Windows asks once per folder to let the
launcher on the network. Ping on the page reads up to a timer tick (15.6
ms) more than touches take (the game-to-phone side is polled). Test with
`MPR_PHONE_LOCAL=1` (listens on 127.0.0.1, no firewall prompt).

## Rescue handling (2026-11-14, the user: "perfect")

`craft::run` (0x3f0c4): position += velocity; velocity *= friction
(+0x74/+0x7c); then new = velocity + gravity + drag x thrust (6.0) / (mass 12
x 1000), the drag being each finger's offset from where it went down
(`controlBlock::processJoyMove`, normalised coordinates); new replaces the
velocity only if under the top speed (0.01, +0x904), so at top speed sideways
thrust was thrown away. The angle (+0xec) eases to the drag's heading by 0.08
a frame (constructor literal 0x40040) and was never wrapped. Options:
`--rescue-direct-stick[=POINTS]` (finger held at stick x POINTS from the
touch area's centre), `--rescue-keep-speed` (0x3f2d8 block calls
`craft_tick`, which clamps instead), `--rescue-turn-speed=F`;
`--rescue-turn-fix` also wraps the angle there.

## Minos sound log (2026-11-14, open)

`TOUCHHLE_MINOS_SOUND_LOG=1` (or `Minos sound log.bat` in the play folder)
logs every `AudioSystemPlaySample(sample, volume, loop)` (0x4c4c8) with the
caller and what the mixer does with it. The mixer (`InAudioMixer`, ARM):
32 voices, per-sample `maxinstance` from NeonResources.xml (restarts the
oldest copy when full), steals a voice only if the first busy one has a
higher priority value. `setGroup:`/`stopSample:` are never called. Files load
raw (no resampling): `landing3.wav` and `bigexplo.wav` are 44.1 kHz in an
11 kHz mix, so they play 4x slow (on the iPad too). A scripted cavern run:
every request accepted. Sample numbers = order in NeonResources.xml.

## Gotchas

- **Tiny pops on high notes = a mixer reading past the end of a block**
  (2026-10-31): Llamasoft's mixers read a little past what they're given;
  with the fork's tightly packed allocator that was the next block's data.
  `--alloc-padding=16` (all nine games) leaves zeroed space after every
  block. To measure a game's sound: `TOUCHHLE_DUMP_AUDIO=file` saves its
  Audio Unit samples (11025 Hz mono 16-bit in Rescue, plus `file.slices`);
  `ALSOFT_CONF` pointing at an ini with `[general] drivers=wave` and
  `[wave] file=...` records OpenAL's output instead of playing it (silent,
  so tell the user). The log says "Audio unit underrun" when the queue runs
  dry.
- **A new fork option in the shared options file breaks every exe built
  before it:** they reject the unknown option and stop before the game
  loads (no log). Add an option to a game's line only once that game's exe
  is rebuilt (2026-10-31: `--record-achievements` stopped Rescue,
  Gridrunner, Minotron and Deflex from the launcher until rebuilt). The
  packages carry their own copy of the options, so refresh them together.

- **A crash with no log:** `touchHLE_log.txt` starts fresh each run, so a
  crash is usually overwritten by the next run. Windows keeps a dump in
  `%LOCALAPPDATA%\CrashDumps\<Exe>.<pid>.dmp` (Event Viewer, Application
  log, has the time). Rust's panic message is still in its memory: search
  the dump for `panicked at` (Deflex's was `ui_touch.rs:146`). A fault in
  `VCRUNTIME140.dll` with these dumps is usually the panic unwinding.
- Don't redirect `build-single-exe.ps1`'s output to `build.log`: it writes
  that log itself, cargo then can't open it and doesn't run, and the script
  copies the last single build (another game!) over the exe.
- Build from PowerShell. In Git Bash, `/usr/bin/link` shadows MSVC's link.exe.
- Rust `log!` / `echo!` can't be a bare match-arm expression; wrap it in
  `{ ...; }`. A temporary per-frame `echo!` is a quick way to see what a
  per-frame feature measures (run without `--fullscreen`, read `run.log` /
  `run.err.log`); remove it before committing.
- Screenshots of touchHLE: use `--screenshot-every` for the game's frame.
  PrintWindow hangs on its GL window. For the composed screen, see
  "Presentation"; non-DPI-aware PowerShell CopyFromScreen only gets the
  top-left 1920x1080 of the 4K screen. Anything on top (the user's terminal,
  the NVIDIA overlay) shows in desktop captures.
- Attract modes zoom and pan, so a mid-zoom frame looks like a rendering bug.
- The user's screenshots are 3840x2160 with the game picture centred:
  portrait = middle `H*768/1024` wide, landscape = middle `H*1024/768` wide,
  then resize to 768x1024 / 1024x768 points. They save into the play folder.
- Text edits: Python with exact replace and an assert count (check line
  endings first; `d3d9_limiter.c` is LF). When splicing a block between two
  `index()` anchors, make sure the end anchor comes after the start one (a
  wrong anchor duplicated half of `minos.rs`); grep the file's outline after.
- Python scripts: write longer ones to a scratchpad file (Write tool) and run
  them; heredocs break on quoting. Use raw strings for paths with
  backslashes (docstrings too). In Windows PowerShell,
  `"text".Split("multi-char")` splits on each character: use `IndexOf`.
- Scratch files go in the session scratchpad, not `C:\Gridios`.
- `$p.Kill()` failing with "Access is denied" means the process had already
  exited, usually a panic: read `run.err.log`.
- Crunchy/gritty audio (not dropouts) in a low-rate AudioUnit game: OpenAL
  Soft resamples with linear by default; `--audio-resampler=bsinc24` fixes
  it (Super Ox Wars). To tell the causes apart, dump what the game renders
  (append `processed_data` in `render_audio_unit` to a file, temporarily)
  and check it for clipping and gaps. Five A Day and Minos sound fine to the
  user as they are: leave them unless the end-of-project sweep finds
  otherwise.
- Audio crackle or dropouts in AudioUnit games: the fork keeps 80 ms queued
  and renders it in at least 4 slices (`audio_unit.rs`). Low-rate synths (Five
  A Day and Minos ask for 11025 Hz) used to fit in one slice and ran dry ~12x
  a second. To diagnose, log OpenAL source restarts (state != PLAYING before
  SourcePlay) and the gaps between `render_audio_unit` calls.

## D3D9 betas (Minotron 2112, Minotaur Rescue)

Jeff's own 2011 Windows test builds (32-bit, D3D9 + d3dx9_42, DirectInput 8,
XACT), gifted with his blessing; the user has beta keys. Everything is done
by `tools\d3d9-limiter\d3d9_limiter.c`, a d3d9.dll proxy next to each exe,
configured by `d3d9_limiter.ini` (commented). Per-game behaviour lives in its
`PROFILES[]` table, keyed by exe name.

- **Speed:** a Present-hook frame limiter (fps=60). The games step once per
  Present.
- **Display:** a 4:3 back buffer as tall as the monitor, letterboxed;
  borderless fullscreen; F11/Alt+Enter; the game's own Alt+Enter and window
  moves are blocked. GetClientRect, ScreenToClient, ClientToScreen and WM_SIZE
  are rewritten so the game sees its back-buffer size.
- **portable=1:** working dir = the exe folder, SHGetFolderPathW redirected, so
  saves sit next to the exe. **offline=1:** WinHttpConnect fails, so no update
  popup.
- **xinput_pad=1:** the first controller is presented as "Controller (XBOX 360
  For Windows)" and filled from XInput (the games know only five 2011 pads).
  The pad is neutral while the game isn't focused.
- **back_button, menu_hints, badges:** screen recognition by colour boxes (a
  StretchRect to 720x540 every 15 frames; GetRenderTargetData). Badges are
  GDI-drawn into cached D3DPOOL_DEFAULT surfaces, then StretchRect. **Never
  use D3DX's DrawText:** it deadlocked the game's render thread.
- **Rescue TOUCHY:** fake_touch (SM_DIGITIZER), plus touch_stick, a virtual
  finger from the left stick (touch_* tuning keys in the ini).
- **Window titles:** a CreateWindowExW hook. **auto_pause:** works in Minotron
  (it presses Back); Rescue ignores the pad in the background (off there).
- Saves are written during play, not at quit, so a B quit is safe.
- For a Steam Deck, the proxy needs `WINEDLLOVERRIDES="d3d9=n,b"`.
- **Steam (2026-10-27):** with the launcher added to Steam as a non-Steam
  game, Steam's overlay (`gameoverlayrenderer.dll`) is in Minotron too and
  adds its own virtual pad (vendor `28de`), whose DirectInput object has
  Steam's vtable, not dinput8's. The proxy kept one set of originals for
  its device hooks, so hooking that pad replaced dinput8's and the game's
  input setup hung (no pad, no Alt+F4). Now the originals are kept per
  vtable, the game is offered only the one controller the proxy fills in
  (others would reach it raw: Steam Controller B closed the pause menu
  itself), and that one gets every connected XInput pad merged. Debug with
  `log=1` in a `d3d9_limiter.ini` beside the exe.
- **Tidy folders (2026-10-26):** each profile carries its game's settings
  (`.settings`, e.g. Rescue's TOUCHY tuning), used wherever the ini doesn't
  set a value, so the ini is optional and was moved out. `debug_log=0` (both
  built in) sends the game's `<Game>_DEBUG.txt` to NUL through
  CreateFileA/W import hooks (the betas link the C runtime statically).
  Each folder is now the exe, `d3d9.dll`, the `.larch` (the game's own data
  container), the saves (`Minotron\` + `minotron_savedata.dat`;
  `MinotaurRescue\` + `gamestate.dat`) and `Originals\` (Jeff's installer
  leftovers and the old ini, untouched). Rebuilding: copy `d3d9.dll` to both
  folders; no ini needed.

## Minotaur Project Remastered (the shared play folder)

`C:\Gridios\Minotaur Project Remastered\MPR HLE Port`: the 8 touchHLE single
exes, one `touchHLE_options.txt` (a line per app ID, every exe has the whole
file built in), `OPTIONS_HELP.txt`, one `touchHLE_log.txt` (last run only) and
`touchHLE_sandbox` (one subfolder per app ID), plus `Minotron 2112\` (the
Windows beta: exe, d3d9.dll, .larch, saves). Fork behaviour for single exes
(`src\embedded.rs`, `src\paths.rs`, `src\lib.rs`):
- options file missing: the built-in one is written; present but without this
  app's line: the built-in line is appended (CRLF kept);
- still no line for the app: the built-in options are used directly;
- the exe's folder can't be written (Program Files): options, log and saves go
  to `%LOCALAPPDATA%\Minotaur Project Remastered`; a failed log file no
  longer panics.
Tested: shared folder, empty folder (all 8 lines written), a missing line
(appended), a write-denied folder.

`C:\Gridios\tools`)

- Play folders: `make-play-folder.ps1` (a new game's first folder: generic
  exe plus touchHLE's files), `..\build-single-exe.ps1 -Folder` (one game as
  a single exe; its list of games names each exe and IPA),
  `refresh-play-folders.ps1` (the generic dev exe, then every single exe; add
  each new game to both lists), `make_game_icon.py <ipa> <ico>` (the exe's
  icon from the game's largest Icon*.png). How it's built in: the
  `embedded_game` feature; `build.rs` lists every file staged in
  `touchHLE-src\embedded` (generated `embedded_files.rs`, by relative path)
  and uses `embedded\game.ico` for the icon; `src\embedded.rs` serves them
  through `ResourceFile`, `load_user_image` (bezels, wall textures) and the
  built-in `game.ipa`, and writes `touchHLE_options.txt` and
  `OPTIONS_HELP.txt` next to the exe when missing; saves go next to the exe
  wherever it's started from (`user_data_base_path`). One font (Liberation
  Sans) stands in for all of them: the games draw their own text.
- Static analysis: `machinfo.py` (Mach-O frameworks, GL imports, ObjC
  classes), `objc_methods.py` (ObjC methods with addresses and ivars; Thumb
  methods print at odd addresses), `disasm.py <bin> <start> <end> [arm]`
  (capstone; Thumb by default; names imported functions at calls, e.g.
  `_objc_msgSend ['sharedApplication']`, following movw/movt/add pc/ldr to
  selectors, classes and strings; a whole `__text` dump to a file is quick
  to grep), `cgbi.py <in> <out>` (iOS PNGs).
- Dev runs: `click_window.py` (scripted clicks, see "Silent stalls").
- Presentation: `atlas_sprites.py` (number an atlas's sprites),
  `make_bezel.py`, `make_fiveaday_bezel.py`, `make_superoxwars_bezel.py`,
  `make_minos_wall_tile.py`, `grab_desktop.py` and `grab_pairs.py` (checking
  the composed screen and its motion).
- Other: `record-performance.ps1`, `ipad\` (SSH helpers: `ipad.sh`,
  `dump-app.sh`; password in `IPAD_PASSWORD`, which is the default `alpine`
  (the user keeps it; set it inline, e.g. `IPAD_PASSWORD=alpine
  tools/ipad/dump-app.sh "<Folder>" <ID>`); find app IDs with
  `ipad.sh 'ls -d /var/mobile/Applications/*/*.app'` (the iPad has no `wc`).
  If SSH times out, the iPad's Wi-Fi has dozed: ask the user to wake it,
  and to set Auto-Lock to Never while copying. Apps installed there were
  already decrypted (cryptid 0) for every game so far; the iPad runs iOS 7.1.2 with
  tar/openssl/otool but no plutil), `d3d9-limiter\`. Decrypting a new app:
  Clutch on the jailbroken iPad 2 (notes in `New Text Document.txt`).

## High scores (all nine games, confirmed 2026-10-27)

Every game's scores go into `MPR HLE Port\touchHLE_scores.txt`, one line per
score, separated by tabs: Unix time, app ID, board ID, score, player. The
launcher shows them per game, with board names from `launcher_text.txt`
(`board <id>: name`, `levels:` for Deflex's 52 levels, `times:` for boards
in hundredths of a second, shown as h:mm:ss.cc). Each game's options line
has `--record-scores`; the launcher adds `--player-name=` (and sets
`MPR_PLAYER_NAME` for Minotron).

- **OpenFeint games** (Deflex, Five A Day, Goat Up, Minos, Rescue): the faked
  `[OFHighScoreService setHighScore:...forLeaderboard:...]` is recorded
  (`src\scores.rs`). Minos only posts when it beats the best for that
  difficulty; the others post every game over.
- **Scores on quit** (Goat Up, Minos, Rescue, Five A Day): Back on the pause
  screen fills the Neon engine's post-score request (command byte, score,
  category) with the running score, and the game posts it on the next frame
  as at game over. The game object is `*(Neon_Internals::gg_cRect) + 0x148c`
  (a symbol in every binary); the offsets per game, found from each game's
  own game-over code, are in `RUNNING_SCORES`. Five A Day's score is in a
  play object found by its pointer back to the game object. Deflex is
  skipped (it posts a finished level's score). The Game Center trio
  doesn't need it (the user's call).
- **Game Center games** (Gridrunner, Super Ox Wars, Goat Up 2): the Neon
  engine queues scores as bits (15 and up) in its state (`+0xc90`, Goat Up 2
  `+0xaf0`); `minoViewController runSubmitter` gives up when `noGC` is set.
  When a score bit is next, the fork clears `noGC` for that call, catches
  `reportScore:forCategory:` sent to the nil `gameCenterManager`, records
  it, restores `noGC` and calls the game's own `scoreReported:`.
- **Minotron 2112 (beta)**: the d3d9 proxy's `scores=minotron2112` (in its
  profile) watches the game's debug log (already sent to NUL) through a
  `WriteFile` hook and records each `Request of assign score, table T,
  score S` line, table T as the board, in `..\touchHLE_scores.txt`.
- **Boards**: found in each binary's post-score table (OpenFeint:
  `postScore:withCategory:`'s table of IDs; Game Center: `runSubmitter`'s
  `setCurrentLeaderBoard:` strings). Gridrunner's order matches the game's
  own headings (PURE, CASUAL, VIC-20, C=64 + gr_survival). Guesses not yet
  confirmed: Rescue's 2nd game (Deep Space Madness), Super Ox Wars' ox
  order (lb1 Caprichoso, lb2 Garantido, lb3 both, lb4 pure), and Minotron's
  tables 1-7 (assisted, simplified, hard, then the "end" ones; table 0 =
  Standard is confirmed).

## Achievements (local, 2026-10-31)

`--record-achievements` (on for every game but Goat Up 2, which has none)
catches the unlocks the games send to their dead OpenFeint/Game Center:
- OpenFeint (`--fake-classes=OF`): the faked `+[OFAchievement
  achievement:]` leaves its ID, the `unlock` / `unlockAndDefer` /
  `updateProgressionComplete:andShowNotification:` (100%) sent to the nil
  it returned records it (`objc\messages.rs` hooks).
- Game Center (Gridrunner, Super Ox Wars): `runSubmitter` bits 0-9, let
  through by `scores.rs`; the ID arrives with the nil
  `submitAchievement:percentComplete:`.
Lines in `touchHLE_achievements.txt`: Unix time, app ID, achievement ID,
player (tabs). A new one shows the banner (title from `../launcher_text.txt`,
the game's `app:` section). OpenFeint names come from the IPA's
`openfeint_offline_config.xml`; Rescue's from Exophase in ID order (a
guess); Gridrunner's and Super Ox Wars' are placeholders.

## Package (shareable zip, 2026-10-27; Minotron iOS 2026-10-31)

`C:\Gridios\Package\Minotaur Project Remastered\` (staged) and its `.zip`
(109 MB). It holds the launcher, `launcher_text.txt`, a `README.txt`, and
`MPR HLE Port` with the 9 single exes (Minotron is the iOS port since
2026-10-31; the Windows beta needed the DirectX June 2010 runtime and failed
on a friend's PC, so it's no longer shipped), `touchHLE_options.txt` and
`OPTIONS_HELP.txt`. Left out: saves (`touchHLE_sandbox`), scores, the log
and `launcher_settings.txt`. The launcher and the touchHLE exes link the
VC++ runtime dynamically, so the VS redist's `vcruntime140.dll` (beside the
launcher) and `vcruntime140.dll`, `vcruntime140_1.dll`, `msvcp140.dll` (in
MPR HLE Port) ship beside them; a fresh run loads those, not System32's.
Nothing else to install (README). The zip is written entry by entry through
.NET with forward-slash names and folder entries: some versions of
Compress-Archive name entries with backslashes, which Linux unzips as files
called `MPR HLE Port\Deflex.exe` (the user saw that once).
`python -I tools\zipcheck.py <zip>` checks names, folder entries and CRCs.
Fresh-install test: unzipped (2026-10-31 with `tar`) to an empty folder,
every exe booted, saves and logs stayed in that folder, nothing in AppData.
Not covered on this PC: a machine without the VC++ runtime. Rebuild it with
`tools\make-package.ps1` after every patch (it keeps the staged README).

**Steam Deck (2026-10-31, fork c6a53ab8):** the package runs under Proton
(11.0-2 and Experimental). Mesa (radeonsi) there returns 0 for
`glGetIntegerv(GL_MATRIX_MODE)` in the ES2 present path, which tripped
`glMatrixMode`'s assertion on every game's first frame (the splash showed,
then a crash). The present now falls back to MODELVIEW and logs the first
few GL errors it sees ("GL error ... at present"). All nine games launch on
the Deck. Package rebuilds wipe `Package\Minotaur Project Remastered`
(saves included): test from an unzipped copy elsewhere.

**Fresh saves and Goat Up:** a fresh Goat Up 2 save starts on a touch
control type (save byte 0xc88 is 0; TILT is 2), where the stick does
nothing; Goat Up 1's fresh save showed TYPE-C here but the user saw the
same on the Deck. The user chose notes in `launcher_text.txt` (X for type
C / TILT) over seeding saves (launcher b957055).

## Public build: players bring their own IPAs (2026-10-31)

`Package\Minotaur Project Remastered (bring your own games).zip` (50 MB),
staged in `Package\Public\Minotaur Project Remastered` (its README, with a
"Your games" section and the version list, is kept from there). The user
confirmed it works. Same launcher, options and art (the user chose to keep
the bezels, wall texture and icons); only the IPAs are left out.
- Fork `external_game` feature (71122a5c, `src\embedded.rs`): the exe holds
  `game_id.txt` (app ID, CFBundleVersion, name) instead of `game.ipa`, and
  plays the first IPA with its app ID in `Games` beside the exe, `Games` one
  folder up (beside the launcher) or the exe's folder, any file name. A
  different version logs a warning and runs (the code patches check their
  bytes first). None: a message box naming the game, version, app ID and the
  folder.
- Launcher (0444d24): a `Games` folder beside it switches the public mode
  on: missing games are dimmed with a note in the panel, A looks again
  before saying it's missing, and a different version (vs `MADE_FOR` in
  `src\main.rs`) gets a note. Without the folder nothing changes, so one
  launcher serves both packages.
- Build: `tools\refresh-play-folders.ps1 -Public` (or
  `build-single-exe.ps1 -Folder X -Public`; version from
  `tools\ipa_version.py`) builds into `touchHLE-src\target-public` and
  writes the exes to `C:\Gridios\Public build\MPR HLE Port`, never the play
  folder; then `tools\make-package.ps1 -Public`. Refresh both packages after
  a patch that affects them.
