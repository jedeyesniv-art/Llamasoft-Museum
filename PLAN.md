# The Bootleg Llamasoft Collection - plan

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
  F3 / F5 with the legend rewritten, Y = F7 abort in a wave). Map cursor: one push = one step, the arrows glide (NOTES). Wave picture: the scroll's -14/-6/-6/+2 drawing fixed (row latch), sprites no longer over the side borders (all C64 natives; NOTES). In-between pictures on a 60 Hz+ display (as Iridis Alpha): done - owner's look to come. Menu: Music on / off (the game's own switch). "Finally playable" (owner 2026-12-11: make the most controversial Llamasoft game more playable, on our native one - the game's own code, not a remake): 1. twin-stick KillDroid DONE (Enhanced menu "KillDroid": right stick flies it, left stick runs / jumps / sits, at once; NOTES.md "Mama Llama: the twin-stick droid") - owner's pad test to come. 2. the map's pick a square DONE (Enhanced menu "Map: pick a square"; d-pad = our highlight from home, A = the route replayed backwards as the game's slides; the free move out of home made on arrival; NOTES.md "Mama Llama: pick a square") - owner's pad test to come. 3. the map's readout DONE (the highlighted square's planet, gravity, aliens of 57, and what A would cost, in the game's own font; NOTES.md "Mama Llama: the map's readout") - owner's look to come. Later: a real pause, wave hints, rewind. Later: transparency (alien counts, penalty warnings, a real pause, wave hints), rewind. How to play: docs/howto/mama_llama.md (2026-12-10; from the original book - C64/mamallama-manual.pdf,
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

## Next
1. Batch 2: the bigger C64 games (mwenge's disassemblies: Ancipital, the Camels, Batalyx, Hover Bovver, Iridis
   Alpha, Mama Llama). Generalise retro8's native wiring as it goes (emu::kC64 ... bind
   Gridrunner's views by name; Gridrunner's views src/native/gr*/mx/vr* are still compiled as templates - drop each
   once unneeded).
2. Covers / art for the 10 games (tools/make_covers.py; real covers / scans where available). 8-bit covers DONE 2026-12-11 for 12 of the 13 panels (NOTES.md "The 8-bit games' covers"): Return of the Mutant Camels still without one; Mama Llama's and Metagalactic Llamas' scans small.
3. Launcher: shelves by era / machine; tiles for the other collections (bundled collections\<name>\). Steam panels:
   DONE 2026-12-08 - all 9 Llamasoft games on Steam, the 4 with helpers started here with their collections' DLLs
   (owner: not through their launchers); NOTES.md "The Steam games". Then remove the dormant Gridrunner-only code.
   Llamasoft on the Atari FOLDED IN 2026-12-08 (owner: this repo is the new home): its sources here, its 11 games
   as 10 panels (Camels STE / TT one panel) with covers and our menu in every game; NOTES.md "Llamasoft on the
   Atari". Next for it: the owner's pad test; release packaging of Atari\ and d2k_art; Lightsynth still starts
   the Atari release's llamatron.exe (until it is folded in too).
4. Then each other game natively, one at a time, in an order the owner picks.
5. Check: joystick ports of AMC, Hover Bovver, Laser Zone C64 (packed: try in play);
   C64 Laser Zone's F7 "JOYSTICKS 1" option.
6. Hunt the rest of the 8-bit catalogue: mwenge has Sheep in Space, Metagalactic Llamas, Return of the Mutant
   Camels (reference\), and AMC for the Atari 8-bit (reference\attackofthemutantcamels\orig\aomc.xex). List first,
   owner picks. Owner 2026-12-11: SKIP Rox, Abductor, Traxx (bad); Metagalactic Llamas VIC-20 (too like the C64);
   Amiga versions (too like the ST); DOS Llamatron 2112 (ours better); Mutant Camels '89 (leave it to the Jeff
   Minter Story); pre-Llamasoft ZX81 games; Unity (doesn't exist). Defenda = Andes Attack (owner's belief).
   Atari 8-bit AMC: NOT Gridrunner (owner thought so) - mwenge's aomc.asm is a camel game of its own: jets, shield,
   camel radar, scrolling pyramids, hyperwarp between waves, difficulty "FER SURE" ... "4REAL COOL", title "YAK THE
   HAIRY PRESENTS LLAMASOFT'S CLASSIC BLAST"; 10429 bytes vs the Atari Gridrunner's 4370. Added 2026-12-11 as amc_a8 (emulated, PAL
   by default: slower) on the AMC panel - NOTES.md "Attack of the Mutant Camels, Atari 8-bit". To do: owner's pad test.
7. Deflex / Hover Bovver 2 (PC 2000): SHIP (owner 2026-12-08). Done 2026-12-08: pcvm, our ptc.dll (fullscreen
   fitted portrait, pad, exact 33.3 fps, our Back menu) - NOTES.md. Waiting for the owner's pad test (Start = End,
   owner). Covers: tools/make_covers.py compose_pcvm (the games' own play frames + logos), 2026-12-08.
8. Packaging: tools/package_collection.ps1 still Gridrunner's - adapt (play folder
   C:\JohnGames\BootlegLlamasoftCollection; release = one bundle with every collection). Also tools/steam_art.py,
   github_art.py, more_art.py, launcher_sounds.py, README / licences.

## Known bugs in the originals (owner, 2026-12-06)
- Iridis Alpha: legendary crash bug in the bonus stages - reproduce on VICE first, find the cause in the 6502 code
  (mwenge's disassembly + iatheory), fix it in the native port (Enhanced mode); decide whether "original" keeps it.
- Batalyx: known to be bugged too - find out which bugs (research + play), same approach.

## Open questions
- Final name. Launcher look (Gridrunner's for now).
- Order of the native ports after Laser Zone.
- Steam titles: 9 panels (2026-12-08; owner prunes). MORE LLAMASOFT now only our other collections.
