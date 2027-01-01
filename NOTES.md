# Llamasoft Museum - notes (findings, measurements, why things are as they are)

The machinery (retro8, the native machines, glide, run-ahead, the pass clock, the launcher) comes from the Gridrunner
Collection: C:\Gridrunner\NOTES.md explains it. This file holds what is new here.

## Contents (2026-12-17; the sections in order - search for one by its name)
The game files in the repo's folders; Images; vic20lite additions; Native Laser Zone VIC-20; c64lite additions;
Native Laser Zone C64; Laser Zone C64: the title's options on the pad;
Laser Zone: the pad's help, the C64 guns' glide; Native Andes Attack VIC-20; Native Hellgate VIC-20 and C64;
Native Attack of the Mutant Camels; AMC: the ship's glide; c64lite: fine X scroll, 38 columns, row latch;
Native Revenge of the Mutant Camels; Revenge of the Mutant Camels: sprites glide; Native Hover Bovver;
Hover Bovver: the options screen's pad keys, the mower scene's skip; Native Ancipital;
Ancipital: in-between pictures; Ancipital: pad keys and the music switch; Ancipital: a margin in zoom;
lr_host: the core's keyboard callback; c64lite: the rest of the VIC's per-line picture; Native Mama Llama;
Mama Llama: the purple title was a start-up race; Mama Llama on the pad; Mama Llama: the title's settings on the pad;
Mama Llama: the wave's picture; screen, enemy and llamas appear to move at a low frame rate"); Mama Llama: music off;
New C64 images; "Revenge of the Mutant Camels 2"; "Mutant Camels 2" = Return of the Mutant Camels;
The 8-bit games' covers; Per-game CRT settings, 8-bit games; Native Return of the Mutant Camels;
Native Sheep in Space; Native Metagalactic Llamas; Native Batalyx; Native Iridis Alpha;
Owner decisions after batch 2; Deflex and Hover Bovver 2; The Steam games; The Minotaur Project, folded in;
Llamasoft on the Atari, folded in; Attack of the Mutant Camels, Atari 8-bit; Mama Llama: the twin-stick droid;
Mama Llama: pick a square; Mama Llama: the map's readout; Joystick ports in play; Mama Llama: the devices made clear;
Mama Llama: the map's clock and penalties; Mama Llama: the droid's input made analog; Mama Llama: a real pause;
Mama Llama: the wave hints; Return of the Mutant Camels: its cover; The downloads of 2026-12-13;
Native versions of the 2026-12-13 games; The catalogue; The list view; Favourites and shelves; The grid view;
The mosaic and its icons; The filter and sort; The Gridrunner Collection folded in; The Retro Gamer 12 coverdisc;
The coverdisc's early games, native; Three tiles merged, three games added; Superdeflex: the pad and the intro;
The credits page; The game files folder; DualSense support; Master volume for every game; The new games native;
The Lightsynth Collection folded in; The Tempest Collection folded in; Syncing from the original collections;
Minotaur Rescue VR; Packaging

## The game files in the repo's folders (not in git; moved here from CLAUDE.md 2026-12-16)
Where each 8-bit / PC image came from. The release finds them by content (res/gamefiles.tsv, "The game files folder").
| File | Contents | Notes |
|---|---|---|
| Vic/andesattack-vic20.zip | andesatk.prg | |
| Vic/hellgate-vic20.zip | hellgate.prg | |
| Vic/laserzone-vic20.zip | lzrzone.prg | first native port |
| Vic/abductor-vic20.prg | abductor.prg (owner's download 2026-12-13) | unexpanded |
| Vic/traxx-vic20.prg | traxx.prg (owner's download 2026-12-13) | 8K |
| Vic/roxiii-vic20.prg | Llamasoft's own 1996 image (Retro Gamer 12 coverdisc; owner 2026-12-14) | 8K; starts itself; the same game as J. A. Maestre's transfer we had (quarantine\roxiii-vic20-maestre.prg) |
| Vic/blitzkrieg-vic20.tap | Blitzkrieg (owner's download 2026-12-13): Llamasoft's three-file tape | in VICE its loader runs, ~4 min |
| Vic/blitzkrieg-vic20.prg | the game off that tape by tools/blitzkrieg_extract.py (+ the loader's POKEs as line 0) | used (emulated + native) |
| ZX/superdeflex-zx.z80, ZX/headbangersheaven-zx.z80 | Superdeflex (1982), Headbangers Heaven (1983): Jeff's own Spectrum games (Retro Gamer 12 coverdisc = Llamasoft's 1996 set) | added 2026-12-15 (owner); emulated (Fuse) + native (zxlite) |
| Vic/metagalacticllamas-vic20.prg | mets.prg = mwenge's metallama/orig | unexpanded |
| C64/amc-c64.zip | AMC | Attack of the Mutant Camels |
| C64/rmc-c64.zip | RevOTMC | Revenge of the Mutant Camels |
| C64/ancipital-c64.zip | ancipital.d64 | a compilation disk (Dropzone first): not used |
| C64/ancipital-c64.prg | mwenge's orig/ancipital.prg | used |
| C64/sheepinspace-c64.prg | mwenge's orig/sheepinspace.prg | used: HCR's crack (no clean original found; owner 2026-12-10) |
| C64/metagalacticllamas-c64.prg | MLLAMAS.T64's program (GameBase, uncracked) | Metagalactic Llamas C64 |
| C64/romc-c64.tap | Return of the Mutant Camels ("Mutant Camels 2", "Revenge II"), Ric64's tape archive | uncracked Mastertronic tape ("Mutant Camels 2" below) |
| C64/romc-c64.prg | the same game taken off that tape by tools/romc_extract.py | used (the tape takes ~5 minutes to load) |
| C64/syncro-demo1-c64.prg, syncro-demo2-c64.prg, torus-demo1-c64.prg, torus-demo2-c64.prg (each off its one-file disk) | Jeff's Syncro and Taurus / Torus demos (Retro Gamer 12 coverdisc) | added 2026-12-14 (owner); native (c64lite) |
| Vic/deflexv-vic20.prg, 3dlabyrinth-vic20.prg, ratman-vic20.prg, defenda-vic20.prg; C64/rox64-c64.prg | Deflex V (1981), 3D Labyrinth, Ratman (1982), Defenda (Andes Attack's earlier form), Rox 64 (Retro Gamer 12 coverdisc) | added 2026-12-14 (owner); native; Space Zap left out (no credit) |
| C64/iridisalpha-c64.tap | Iridis Alpha's whole original tape (Retro Gamer 12 coverdisc) | uncracked |
| C64/iridisalpha-c64.prg | the same game taken off that tape by tools/iridis_extract.py | used (owner 2026-12-14; the 1995 crack kept as quarantine\iridisalpha-c64-1995crack.prg) |
| C64/batalyx-c64.zip | Batalyx + batalyx.txt (manual) | |
| C64/hellgate-c64.zip | Hellgate, Hellgate_T | which is clean: to check |
| C64/hoverbovver-c64.zip | Hover_Bovver | |
| C64/iridisalpha-c64.zip | iridis-alpha.tap | TRUNCATED (95 KB of ~155 KB): not used |
| C64/laserzone-c64.zip | Laser_Zone | |
| C64/mamallama-c64.zip | Mama_Llama | |
| C64/mamallama-manual.pdf | the instruction book (gamesdatabase.org's scan, 6 pages) | read for docs/howto/mama_llama.md |
| Atari8/amc-atari8.xex | mwenge's orig/aomc.xex | Attack of the Mutant Camels, Atari 8-bit (its own game; emulated) |
| Atari8/hoverbovver-atari8.atr | "Hover Bovver.atr" from Jeff's site (owner 2026-12-13: his approval) | JRPA's crack title kept; emulated |
| deflex-windows.zip | Deflex (PC, OpenPTC) | ships; iOS Deflex is in the Minotaur Project |
| hover-bovver-2-...-windows.zip | Hover Bovver 2 (PC, OpenPTC) | ships |
| Gridrunner/ (from C:\Gridrunner) | gridrunner-c64.zip / .prg, gridrunner-vic20-cart.prg, gridrunner-atari8.zip, matrix-c64.prg, matrix-vic20.zip, matrix-c16.zip, voidrunner-c16.zip, Voidrunner_C64_EN.zip, super-gridrunner-amiga.zip | as there (docs/gridrunner/GRIDRUNNER.md); Super Gridrunner ST reads Atari\Llamatron ST.msa |

Psychedelia and Colourspace came with the Lightsynth Collection (their files in Lightsynth\).

## Images (2026-12-06)
- mwenge's reference/<game>/orig/ files equal our images byte for byte for AMC, Hellgate VIC-20, Mama Llama and Revenge
  of the Mutant Camels. Hover Bovver differs (ours 11238 bytes, his 16449).
- Ancipital: the owner's ancipital.d64 is a compilation disk (DROPZONE first - autostart loads it and hangs - then
  ANCIPITAL + ANC1, TU, DANGER MOUSE + DM1/DM2, JET POWER JACK, HYPRA LOAD). We use mwenge's orig/ancipital.prg.
- Iridis Alpha: the owner's zip is cut short (95 KB of ~155 KB); we use mwenge's orig/iridisalpha.prg.
- Hellgate C64's zip holds "Hellgate" (7512 bytes at $0801, reads $DC00) and "Hellgate_T" (6919 bytes at $8B1F - not
  yet checked); the version names its member "Hellgate" (Version::member).
- VIC-20 programs all load at $1201: the 8K expansion.

## vic20lite additions
- $900F (screen / border colour, reverse) recorded per raster line through each frame: a change mid-frame shows on the
  lines drawn after it (Laser Zone's death flash is stripes: it rewrites $900F in a loop while the picture is drawn).
  Whole lines only: VICE's stripes are a little slanted (changes mid-line). No change in a frame = the picture as before.
- --pcprof for VIC-20 (vic20lite::SetPcProfile). Note: F0 must be >= 1 (the profile starts after frame F0 - 1).

## Native Laser Zone VIC-20 (started 2026-12-06)
Our disassembly: disasm/laserzone_vic20.asm (not in git; mwenge has none of Laser Zone). Remake it:
  python -I tools/busy_replay.py logs/lz/busy.csv 700 30000 3
  build\retro8.exe --game=laser_zone_vic20_native --headless --frames=30001 --userdata=logs\lz\ud_prof
    --replay=logs\lz\busy.csv --pcprof=1:30000:logs\lz\prof.csv --ramdump=3000:logs\lz\ram3000.bin
  python -I tools/trace_dis.py logs/lz/ram3000.bin logs/lz/prof.csv 1000 33FF disasm/laserzone_vic20.asm 2000
(2841 instructions, 2114 seen running.)
- The program: a BASIC loader (POKEs, the title text) then SYS 8192 -> $2000 (clears the screen, row pointers at
  $0350 / $0368) -> $2FE7. Screen $1000 (22 x 23), characters $1400 ($9005 = $CD), character 0 = blank. The IRQ is
  the KERNAL's own ($EABF): no interrupt of the game's.
- Main loop $2150 (12 JSRs, then $30F9: the CTRL key pauses - $028D bit 2 - then JMP $2150). No frame timing at all:
  everything counts passes. $3C counts each pass down from $A0 (s_2306; s_19B2 reloads it at $FF): a 161-pass cycle.
  Routines run on its odd / even passes or when it reaches given values. Random seed: the raster line ($9004 -> $46 at
  $213E, at each game's start) - so two machines never play the same game unless started at the same raster line.
- Cell helpers: s_204D (column $02, row $03 -> screen pointer $00/$01), s_205C (put char $04, colour $05 there),
  s_206F (read the char there).
- The stick: s_2183 (VIA2 PB / VIA1 PA), result in $39 (bit 0 up, 1 down, 2 left, 3 right; fire tested as
  $39 & $89 == $89 / $86 == $86 - s_22F8 / s_22FF). Read only when $3C == 1 (j_21BB): once a 161-pass cycle.
- The guns move in half cells, at most one half step a cycle:
  bottom gun row 19, column $35 (0..17, wraps), phase $36 (1 = in the cell: char $03; 2 = half right, chars $04 $05);
  side gun column 19, row $37 (1..18, wraps), phase $38 (1: char $06; 2 = half up, chars $08 above + $07).
  Firing: $3A / $3B = $FF (chars $16 / $17), only from a whole cell, the gun stays put; cleared when $3C reaches 0.
  Colour 1. Lanes: column 20 = the side ruler (char 1, colour 6), row 20 = the bottom ruler (char 2, colour 6).
- Death: a ~45-frame flash (stripes), BAD NEWS ZONE GUNNER blinking (~50-frame period) - delay loops.
- Everything moves in half cells: whole = one glyph, half = a PRE-SHIFTED PAIR that is the thing's other animation
  frame (aliens' faces, shots' waggling tails), not the whole glyph shifted (the guns' pairs are exact shifts).
  Shots: 4 slots of (a, b, type, phase) at $0340 (count $3F, packed down when one goes - s_248F); types 1/3 a = column,
  2/4 a = row; phase 2 = halfway back toward where it came from. 1 up $09 ($0B + $0A below), 2 left $0C ($0E + $0D
  right), 3 up-right $18 ($1B + $19 down-left), 4 down-left $1C ($1E + $1D up-right). Moved by j_23A4 (types 1/2) and
  j_256D (3/4).
  Aliens: 32 heading right (x $1EFF+k, y $1F1F+k, state $1F3F+k, k 1..32) and 32 heading down ($1F5F/$1F7F/$1F9F).
  State $0p on their way: right p2 whole $10, p1 half right $11 + $12; down p2 whole $13, p1 half down $14 + $15 (a
  half step ~9 frames). $8p: reached a gun's lane, running along it at half speed (~17.5 frames): right-heading ones
  up column 19 (p1 whole $3A, p2 $3B + $3C below), down-heading ones right along row 19 (p1 whole $3D, p2 $3E + $3F).
  $4p: exploding ($41..$4E, cleared at $4F; s_186B / s_1936 every 128 passes - $49).
  A shot that hits an alien blanks its cell at once; the alien's slot is cleared up to ~7 frames later.

### Checked against VICE (2026-12-06, NTSC)
- Speed: the death sequence (all delay loops) lines up within a frame: flash 45 / 44 frames, text 160 / 161 frames
  after it, blink period 49-50, last hold 110 / 111.
- Sound: per-second RMS equal (the title tone 5663 vs 5666; in play within a few %).
- Picture: the same screens (VICE's is cropped to the 352 x 184 screen; ours has the border).
- Our boot is ~80 frames quicker (the program is put in RAM at READY; VICE loads it).

### Pace (pass clock)
Passes in play: 253-284 cycles mostly (~58 a frame NTSC), ~2% cost 1300-2600 (busy moments); a 161-pass cycle took
2.71-3.26 frames (p1-p99), mean 2.90. Pass clock $2150 / 306 cycles (the mean in play): every cycle 2.90 frames.
With the stick held (frames between gun steps): original 2 x82, 3 x310, 1 x1 (quiet screen: faster than average);
even 2 x35, 3 x350 = 2.90 exactly.

### Picture (lz20_view)
Every thing (2 guns, 4 shot slots, 64 alien slots) tracked in half cells (glide unit 4) at each main-loop pass; its
cells hidden and its glyph drawn at the track: the whole glyph, or the pair placed so its halfway point is at the track
(the animation stays the game's). Shots are matched to their tracks by kind and nearness (the table packs down).
Guns: ship_motion steps (default) or smooth; aliens and shots always glide. Left as the game drew it: whatever the
screen doesn't show as the thing (exploding, overdrawn); blank cells are taken as "mid-redraw" for one thing, for one
frame, only if the last picture showed it; nothing is drawn unless the main loop ran in the last half frame (the death
sequence clears the screen with the tables still full).
Check (temporary all-steps switch, run-ahead 0, 19000 frames of busy play): identical to the original picture except 4
single frames where a thing lingers one frame (an alien just hit, a cell just taken by a new shot).

### To watch in the owner's pad test
- The stick is read once a cycle (~2.9 frames): our pulsed analog stick (stick.h, StickPulse 4 frames) may land
  unevenly on those reads - a light push may feel irregular. Measure with input_log + --replay if it does.
- PAL vs NTSC: the game runs flat out, so on a PAL VIC-20 (1.108 MHz) it is ~8% faster than on NTSC (1.023 MHz) - the
  collection's default is NTSC 60 Hz (video = ntsc). Jeff's original was a UK (PAL) release: owner to choose.

## c64lite additions (2026-12-06, for Laser Zone C64)
- Sprites: drawn into the picture (expansion, multicolour, sprite 0 on top, $D01B behind the picture's foreground -
  a per-pixel mask the characters set, and glyphs a renderer draws with DrawGlyph; RenderScreen's `under` hook runs
  between the characters and the sprites). The registers as at the frame's end (no multiplexing within a frame).
  First line Y + 1, X - 24 = the screen's column.
- Collisions $D01E / $D01F: worked out line by line up to the raster line when read (and to the frame's end), as the
  VIC sets them while it draws; cleared by the read. Sprite-background: the screen's lines with the display on, the
  characters' set pixels (multicolour %10 / %11).
- Sprite DMA: the CPU loses 2 cycles per sprite per line it's shown on (border included) + ~2.7 per run of sprites
  fetched together; from the registers at the frame's start. Measured on VICE x64sc with a flat-out counting loop
  (logs\cyc; sprites 42 lines tall): one sprite 4.8 cycles a line, 0+1 6.6, 0+4 9.2, 7+0 9.65, all eight 17.7; ours
  within a cycle a line. Without it Laser Zone's explosion ran 79-80 frames against VICE's 83.
- The pass clock's share scales with the frame's sprite DMA (a fixed fraction of the frame whatever the sprites);
  SetPassIrqFree: under the pass clock the IRQs take no machine time (per version: games8 NativePassIrqFree).
- --pcprof for C64. (NB: the collection's video = ntsc applies to the VICE versions too: compare like with like.)

## Native Laser Zone C64 (2026-12-06)
Our disassembly: disasm/laserzone_c64.asm (not in git):
  python -I tools/busy_replay.py logs/lz64/busy.csv 900 20000 5
  build\retro8.exe --game=laser_zone_c64_native --headless --frames=20001 --userdata=logs\lz64\ud_prof2
    --replay=logs\lz64\busy.csv --pcprof=1:20000:logs\lz64\prof.csv --ramdump=3000:logs\lz64\ram3000.bin
  python -I tools/trace_dis.py logs/lz64/ram3000.bin logs/lz64/prof.csv 8000 9FFF disasm/laserzone_c64.asm 8000
- Packed: BASIC SYS 2080 -> a depacker at $0820 (running on the stack page and $0300) -> the game at $8000-$95FF.
  Screen $0400, characters $2000 ($D018 = $18), multicolour.
- Joysticks: $DC00,X by player - player 1 on PORT 1 (the VICE version too: kC64Port1). The title waits for a key
  ($C5: $3C Space - port 1's fire as the KERNAL's keyboard scan reads it - starts; F1 / F3 / F5 / F7 the options).
- Main loop $8349 (6 JSRs, no frame timing): flat out. $0E counts 44 passes between reads of the sticks ($0D / $11)
  and the collisions ($13 = $D01E, $14 = $D01F); the guns (sprites 0 bottom, 1 side) move a pixel a read. A gun's
  sprite-sprite collision ($13 & 3) -> j_8990: the explosion (6 sprites flying out, delay loops) - its length
  checks the speed: VICE 83-84 frames, ours 82-83 (NTSC both). The zone message: 106 / 106.
- Aliens: 2 x 2 character blocks, 16 slots: x $1200+i, y $1300+i, state $1400+i (bit 0 frame, $80 heading down, $40
  along a gun's lane at half speed, $10 / $20 exploding). They step a whole cell (~10 frames; ~20 along a lane);
  the two frames are animation (both centred), not shifts. Slots keep x / y after the alien's gone (a third of
  samples). The block: c, c+1 below, c+2 right, c+3; c = $48 / $4C, $50 / $54.
- $D01B = $FF (set on the title): every sprite behind the characters.
- Pace: passes 118 cycles mostly, mean 136 in play; 101.3 a frame (89-115). The KERNAL IRQ costs 219 cycles, or
  ~1800 while port 1's fire is held (Space in its keyboard scan): under the pass clock that swung the pace 12% -
  so IRQs are free (NativePassIrqFree) and the clock is 159 (16095 NTSC CPU cycles / 101.3): 101-102 every frame.
- Picture (lz64_view): the aliens glide (tracked by cells at $8349, the block's cells hidden, its 4 characters drawn
  at the track under the sprites); the same safeguards as lz20_view. In steps (temporary switch) identical to the
  original picture over 11001 frames of busy play. Sound: per-second RMS as VICE's.
- Palette: VICE's default differs from c64lite's Pepto (as in the Gridrunner Collection): same pixels, other RGB.

## Laser Zone C64: the title's options on the pad (owner 2026-12-14)
"Options on the menu screen that we can't get with the pad": F1 SOLO / COMPETITION (row 9, text from $0572), F3
INDIVIDUAL / CO OPERATIVE (row 11, $05C2), F5 LEVEL 1-9 (row 13, $061D), F7 JOYSTICKS 1-2 (row 15, $066D) - j92A1
reads $C5, steps one, waits for the key's release. retro8 (both versions, any setting): an arrow in column 4 beside
each (column 1 beside PRESS FIRE TO BEGIN, where it starts); up / down move it (held: repeats), A on an option types
its key (held until its text changes), A on BEGIN is fire as before. The font's '>' is a thin bar, so the arrow is our
glyph (a solid triangle) in code $7F of the charset at $2000 (blank, unused on the title and in play) while the title
shows, its bytes put back when it goes. Checked native + emulated: F7 -> 2, F5 twice -> 3, back down, A -> play.
- The second joystick (owner: "both, right stick and a second pad"). s8363 reads $DC00 + $0F into $0D (the bottom gun:
  left / right, fire) and $DC00 + $10 into $11 (the right-hand gun: up / down, fire); 0 = port 2, 1 = port 1. j9070:
  SOLO both 1; COMPETITION with JOYSTICKS 2, player 2's turn both 0; CO OPERATIVE $0F 1 / $10 0 (a gun a stick; F3 to
  co-op sets JOYSTICKS 2 itself). Until now nothing reached port 2: co-op's right-hand gun was dead, and player 2's
  turn with two joysticks had no control. retro8 LaserZoneSecondStick (both versions; the core's RetroPad port 1 =
  VICE's other joyport, lr::SetButtons2; native c64lite port 2):
  - a second controller connected: port 2 = its left stick / d-pad (plain 8-way) and its fire buttons; the first pad
    stays player 1's (pads::HoldCurrent: auto doesn't follow the last-used pad while two are connected);
  - else co-op: port 2 = the first pad's right stick, fire on RB / RT (which then fire only that gun - A etc. the bottom
    gun's); a port-2-only turn: the first pad itself.
  StickDirections keeps one pulse state (player 1's), so stick 2 reads plain 8-way. Checked co-op, native and emulated:
  right stick up / down moves the right-hand gun, the left stick only the bottom gun. A second pad: not tested here.

## Laser Zone: the pad's help, the C64 guns' glide (owner 2026-12-08)
The owner's test: on the VIC-20 often only one gun fires (usually after moving the other); the diagonal shot works
only now and then, in both versions; the C64 guns jitter. The game's own rules (both disassemblies):
- VIC-20: the guns take turns to fire - side, bottom, side ... - one turn every 2 pass cycles (~5.8 frames), with up
  to 4 shots on screen (s_254F). A gun's shot needs it in a whole cell (phase $36 / $38 == 1: j_2347 / j_2372): a
  gun left half-way (phase 2) loses its turns until it's moved on. Moved in half cells, a gun stops half-way about
  half the time - the original's own behaviour, not the port's (the pulsed analog stick only made it likelier).
- The diagonal, both versions: the stick read seeing fire + up + right (bottom gun: $3A = $FF on the VIC-20 - from a
  whole cell only, else it steps right first; C64: sprite pointer $07F8 $C0 -> $C1) or fire + down + left (side gun:
  $3B; $07F9 $C2 -> $C3) locks the gun: it stays put and its shots go diagonally (VIC-20: s_268E turns the shot into
  type 3 / 4, one cell on). Kept while fire is held (VIC-20: cleared at $3C = 0 with fire up). The other gun moves on
  the same directions meanwhile (up moves the side gun too). VIC-20 reads the stick every ~2.9 frames, C64 ~2.3 a frame.
- Why it seemed random on our pad: Enhanced's analog stick pulses each axis on its own (stick.h) - below a full 45
  degree push, up and right are seldom held on the same read. Scripted (stick 0.33 / -0.47 held, then fire): it never
  locked in 6 tries on either machine.

Enhanced only (retro8_main.cpp LaserZoneAssist; Enhanced off, the emulated versions: as the original):
- Diagonals: fire held and the stick in the up-right / down-left 8-way sector (45 degrees wide) -> both directions
  held in full. Same test: locks within 0-1 frames on the VIC-20; C64 at once (delays only where the game itself
  pauses).
- VIC-20, guns rest on whole cells: a gun let go half-way is carried on in its last direction until its phase reads 1
  (one more half step; at most 9 frames; not while locked). Light nudges (5 frames, 0.45): before, 5 of 9 / 3 of 8
  stopped half-way (bottom / side); after, 0 of 8 / 0 of 8. A light nudge = one whole cell.
- C64 guns' jitter: the guns move 1 pixel a stick read, shots 2 - every 44 passes, 2.3-2.7 reads a frame, so a held
  gun moved 3, 3, 2 pixels a frame (traced). lz64_view now tracks the 8 sprites at every pass and glides each between
  reads (the glide = the reads' measured interval, $0E reloaded to $2C marks a read), drawn in a 4x finer picture
  (c64lite::RenderScreenFine: the screen without sprites, made finer, then the sprites at quarter-pixel offsets,
  behind the foreground per machine pixel). Measured over 3000 frames of the busy replay: drawn steps 2.66-2.67 pixels
  every frame (the game's 2 / 3). Jumps over 4 pixels (wraps, new shots) are placed at once; not while the main
  loop isn't running (the explosion: as the game has it).

## Native Andes Attack VIC-20 (2026-12-06)
Our disassembly: disasm/andesattack_vic20.asm (not in git):
  python -I tools/busy_replay.py logs/aa/busy.csv 900 30000 7
  build\retro8.exe --game=andes_attack_vic20_native --headless --frames=30001 --userdata=logs\aa\ud_prof
    --replay=logs\aa\busy.csv --pcprof=1:30000:logs\aa\prof.csv --ramdump=3000:logs\aa\ram3000.bin
  python -I tools/trace_dis.py logs/aa/ram3000.bin logs/aa/prof.csv 1000 3FFF disasm/andesattack_vic20.asm 1C00 1D00
- andesatk.prg: 11776 bytes at $1201 (8K expansion), BASIC SYS -> $1D00 (set-up) -> main loop $1E00 (23 JSRs).
  Screen $1000 22 x 23 (VIC_MEMPTR $CD: characters $1400), colour $9400. Rows 0-19 the playfield, 20-22 the status.
- The landscape: a map at $3200 + window + row * $B0 (20 rows; colour = character & 7); $02 = the window's left column,
  $41-$D9 wrapping (153 columns). s_1C00 copies the window to the screen: ~15000 cycles, most of a frame - the
  original tears while it runs, and the ship (redrawn after it) vanishes for that time.
- The tick: each pass s_1F49 counts $0C down; at 0 ($0B passes: the speed, $30 slowest; stick right / left) the
  window steps ($02 +/- 1, the direction $06) and the screen's copied; nearly every routine runs only on that tick
  ($0C == 1): the whole game moves once a step (~4 frames at the slowest).
- The ship: 3 x 2 characters ($AA-$AF one way, $B1- the other: s_1E71; colours 6 6 7 / 2 2 3) at the screen pointer
  $07 / $08; moves about the screen by cells on the tick. Objects: aliens / llamas $227A + 4k (x a map column),
  shots / bombs $269F + 4k (x a screen column). Sticks: s_1F11 (VIA2 PB bit 7 + VIA1 PA), $0A.
- Pace: flat out, the KERNAL IRQ on. Passes ~1130-2770 cycles, a 15000 one on copies: 3-15 a frame, 11.51 on average
  (NTSC). Pass clock 1447 (16965 / 11.51 less the IRQs): 11-12 every frame, 11.54. Deaths (the colour flash s_2D4D,
  delay loops) 69-70 frames, as VICE's (NTSC both).
- Picture (aa20_view): from the live screen (the laser and the explosions are drawn and wiped inside long passes);
  the camera (the window, unwrapped) and the ship glide behind, a step lasting $0B passes; each playfield row is
  shifted for the window it shows (old or new while the copy runs: whichever the row matches on the map), the
  column scrolled in drawn from the map; the ship's cells show the map, the ship drawn opaque (as its cells are) at
  its glided place - steady through the copies. A window step not yet sampled glides from its pass (a copy of the
  track); the loop stopped longer than a step + 1 frame: the plain screen. Checked with the glides off (temporary
  switch): identical to the original but for its torn / ship-less copy frames and half-turned ships. Smooth: the
  landscape moves 2 VIC pixels every frame (the original 8 every ~4).
- More glide (owner 2026-12-14, on Defenda - the same code, so both games): the aliens / llamas (slots of 4 at $227A:
  x = map column - $40, y, state, the character under; $17 of them; written into the map by s_22E0 / s_2316) each
  glided in world columns (the camera's count + its screen column), drawn at their glided place less the camera's,
  their cells showing the character under ($227D) - one not showing as the map has it (exploding) left as drawn.
  The ship's turn (several cells a step) glided too (max 6 cells; more is a new life: placed). The ship is drawn
  see-through: the original's cells are opaque, a black box over the hills. Measured (Defenda, 300 frames): ship
  jumps of 6+ px 19 -> 0 but the turn's sweep (~6 px a frame, its first frame the glyph's change), aliens 2 px a frame.

## Native Hellgate VIC-20 and C64 (2026-12-06)
mwenge's commented source: reference\hellgate\src\hellgate.asm (its labels below); his orig/hellgate.prg = ours.
- hellgate.prg 10241 bytes at $1201 (8K expansion). Screen $1000, 25 columns ($9002 = $19), blanked with $20.
- MainGameLoop $1E96: CheckJoystickInput, PlayBackgroundSounds, CheckFireBullets, UpdateEnemyPositions - each
  counting a countdown down a pass (a1D <- a1A80: the bullets; a26 <- a1A81: the enemies, each with its own count
  f3EE0 <- f2274[type]). Flat out: passes mostly 81 cycles, 24-48 a frame, 33.91 on average in play (NTSC); the
  counters' rates as VICE's (a26 0.99, the IRQ's a21 1.00). Pass clock 500 (= 16965 / 33.91: here the IRQs add
  nothing on top): 33-35 every frame.
- Laserheads: bottom (a12, a13) $61, top (a10, a11) $64, half flag a19 (right: $62 + $63, $65 + $66); left
  (a16, a17) $67, right (a14, a15) $6A, half flag a18 (down: $68 + $69, $6B + $6C). The halves are the whole glyph
  shifted 4 pixels. Bullets: 16 slots (bulletColorArray $3FA0 = cells left, group $3FB0: 0 up 1 down 2 right 3
  left, x $3FC0, y $3FD0, phase $3FE0, glyph $3FF0: $75 / $77 vertical, $71 / $73 horizontal; phase 1 = glyph+1 =
  the glyph shifted 4 pixels on). Enemies: 32 slots (type f3E00, x $3E20, y $3E40; glyph enemyArray[type] $80 $85
  $8A $8F $94: whole g, half pairs g+1 + g+2 across, g+4 + g+3 down - another animation frame, not a shift).
- Picture (hg20_view): all three tracked in half cells at $1E96; laserheads and bullets drawn as their whole glyph
  at the track, enemies as their pair about it (found on the screen round the slot's cell); types 1 (exploding),
  6, 7, 9 (the goat), $10 left as the game draws them. Checked with everything in steps (temporary switch): 36 of
  7001 frames differ, each a single frame where the game had erased a thing and not yet redrawn it (we keep it).
- C64 (Hellgate, 7512 bytes at $0801, BASIC "2080 SCI 666"; joystick port 2): the VIC-20's code ported - the same
  zero page, the same tables ($3E00-$3FFF) and glyph codes; 40 x 25 screen at $0400 (characters $2000, $D018 =
  $18), colours $D800. Its code's tables: a1A80 $5083, a1A81 $5084, f2274 $5868, enemyArray $59DF; MainGameLoop
  $548A. Our disassembly: disasm/hellgate_c64.asm (busy replay logs/hg64/busy.csv seed 13, --pcprof 1:20000,
  --ramdump 3000; trace_dis 4000 6FFF). "Hellgate_T" in the zip: packed data loading at $8B1F (a crack's part) -
  not used.
- C64 pace: 12.81 passes a frame natively in play (8-18). The title's busy loop counts ~1.6% slower than VICE's
  (36.8 a frame against 37.4; not chased - Laser Zone C64 matched to 0.4%: something of this game's, its IRQ chain
  perhaps); the start sequence's frames match. Pass clock 1196: 12.99 a frame (VICE's rate).
- One view for both (hg_view.cpp; hg20view / hg64view): a Mach table for the screen and the code's tables. A thing
  that's moved in the pass running at the picture (the C64's passes are long: UpdateBullets has a delay per empty
  slot) has its step started from that pass on a copy of its track - else it was drawn half a cell back. Steps check:
  VIC-20 25 of 7001 frames differ, C64 176 - each a single frame where the original shows a thing erased or half
  redrawn (we keep it). Sound per second as VICE's (both machines).

- C64 SOUND "STUTTERS" AT LEVEL CHANGES / DEATHS (GitHub #23, 2026-12-28): the original's, nothing changed. $6277 sweeps voice 3
  $E0-$FF 15 times, each quieter: a ~1.5-frame beep, then the screen redrawn in silence, every 150 ms. The game writes the
  VIC-20's sound registers in RAM and the KERNAL IRQ (~60 a second, $6F44) copies them to the SID: a beep is caught by one,
  two or three IRQs - 20 to 75 ms long, unevenly. VICE's: the same gaps (150-165 ms) and lengths (20-80); run-ahead on or
  off gives the same samples. Could be evened (the SID given each write at once, as the VIC-20 hears it): the owner's call.

## Metagalactic Llamas VIC-20: shots through the spiders (2026-12-28)
- The owner: "several shots went right through the spiders". Six scripted games of 20000 frames (mll20_view's LogCells with
  --enemylog: every shot and spider cell): 598 spiders shot, ~490 slipped past, most drawn 0-4 pixels from the shot, some on it.
  Two faults of the original's: a shot looks at the cells it lands on alone (diagonal steps: a spider come down past it, or
  onto the trail's end, lives); and a spider on its web is a row above the row its hit looks for, half the time - the shot
  gone, the spider alive (138 -> 6). Both in games8::BugFixes, the enhanced version only: 1125 shot, nothing nearer than 6
  pixels slips past (as drawn since the spiders glide: 4). The game is easier for it. Three games of 60000 frames ran clean.
- "Substantially easier than the C64: one spider at a time" (the owner): the original's. Level 1, no firing, VICE / ours: on
  screen 1.02 / 1.05, two or more 29% / 30% of the time; the C64's 3.18 / 3.07, 81% / 79%. A spider comes every $26 updates
  (32 on level 1, one fewer a level and for every four shot) and takes ~28 to come down its web.
- THE WEBBED SPIDERS STEPPED (the owner; the others glided): half a row an update, $1D at a row then $1C at the next, but the
  row is counted on right after $1D is drawn - the view looked for it a row too low and left it as drawn, half the time.
  mll20_view: both frames known, half cells, each step as long as its update ($27 passes; falling and walking too); $1D
  drawn a line lower (its body sits 3 lines down, not 4); the thread's end goes with the spider; Def.fine. Half a pixel a
  frame all the way down.
- THE LASER CAME APART WHERE IT TURNED (the owner): ours - its three diagonals glided each by itself, sideways or straight up
  at a bounce. Now one beam sliding along the path its head took (mll20_view: Beam; cellview::Def.paint: a view's own
  drawing). The barrier is drawn whole (the shot rubs its cells out, the game puts them back up to 32 passes later) and 3
  lines higher, where the shot turns (its dashes are lines 3-4 of the row, the shot turns at line 0). The picture alone.
- "BONUS" EMPTY IN PLAY (the owner): the original's. It is the last web bonus, not a total: a web shot through ($1683) puts
  its hundreds at $1FD9 (more the higher the spider) and adds them to the score; $1813 then runs the number through 7
  colours down to black, one a spider update (~1 s on level 1). Nothing changed.

## TxK in Game Files, Space Giraffe + the overlay (a reddit report, 2026-12-28)
- TXK: the sorter knew one dump of the European TxK, file by file; the American one, another dump or a .pkg + licence -
  all of which txk.exe plays, and which the launcher's own help asked for - was passed over in silence. Now (gamefiles.cpp
  PlaceTxk*): a folder with eboot.bin + sce_sys\param.sfo naming PCSB00494 / PCSE00397, any name -> Tempest\<title ID>;
  TxK's .pkg and its licence -> Tempest\ (the licence under the package's name; a corrected key replaces it). A Vitamin dump
  is not taken (Vita3K refuses it: the help says so). Still not looked into: zips.
- SPACE GIRAFFE ("had to disable the helper", "turning the Steam overlay off fixed it"): not reproduced. Here, Steam's
  gameoverlayrenderer.dll loaded in both: with the helper 60 presents/s, borderless; without it it starts too. The helper
  needs no Visual C++ runtime. Waiting on the player's sg_helper.log / SGPCLogFile.txt (beside the game).

## Native Attack of the Mutant Camels (C64) (2026-12-06)
- AMC (12481 bytes at $0801); mwenge's commented source: reference/attackofthemutantcamels/src/c64/amc.asm (labels
  below are his). Joystick PORT 1 (the VICE row too: kC64Port1 - on port 2 fire didn't start it).
- MainGameLoop $1500, flat out (17 JSRs; no frame sync). The IRQ only counts down camelFrameRate (the camels' back
  legs every 16 IRQs) and goes on to the KERNAL. MainHyperDriveLoop (between sectors) is a second flat-out loop.
- Sprites: ship (0, moved 2 px every 8 passes: shipMoveCounter $13), camel (3-6: camelX $42 = camelPositionMinor -
  landPositionMinor, in 2 px), spit, bullets - already near smooth (2 px about a frame). Left to c64lite.
- The mountains: screen rows 11-14 ($05B8 on, colour 8). DrawLandscape $1196 writes row r from landscapeRow0..3
  ($21FF $2227 $224F $2277, entries 1..40): column c = entry landscapePosition ($10) - 39 + c, wrapped - a rotation of
  the 40 entries round the 40 columns. MoveLandscape steps $10 by one (+1 flying right) then redraws: 8 px every ~3.3
  frames at full speed (NTSC), faster in the hyperdrive.
- View (amc_view.cpp): observes DrawLandscape (both loops reach it); the position unwrapped as a glide track. A row is
  drawn from its table at the glided place (cells round the edges: c64lite::DrawGlyphClipped, new - DrawGlyph kept to
  screen columns) while every cell shows the table's entry at the game's position or the one before (DrawLandscape
  part way) and one colour. Measured: 2-3 px every frame (original: 8 then 0, 0 / 0, 0, 0), with run-ahead too; turns
  ease out and in; each frame's offset is the logged glide offset exactly.
- Pace: 22.06 passes a frame natively in play (16-27), ~1.3% under VICE's ($28 camelSpeedCounter 0.983, $13 0.990).
  Pass clock $1500 / 637: 22.37 a frame. Sound per second as VICE's.

## AMC: the ship's glide (owner 2026-12-10: "the ship movement especially is not smooth")
- UpdateShipPosition writes the ship's sprite every 8 passes (shipMoveCounter $13; pass clock 637 cycles: ~3.3 writes
  a PAL frame). Y moves a pixel a write while the stick is held (CheckJoystickInput at gameTimer 2): 3, 3, 4 px a
  frame. X = shipXPosition x 2 moves 2 px when the speed / turn changes shipXOffset: 2, 2, 2, 2, 0 px a frame while
  turning, 6 / 8 in the turn's sweep.
- amc_view now samples all 8 sprites at every pass of MainGameLoop $1500 and MainHyperDriveLoop $25C3 (c64lite::
  AddSyncPc - more sync addresses; c64lite::Pc tells the observer which) and glides X and Y as separate tracks (they
  step at different rates), each lasting its axis's measured interval (smoothed half and half; a gap over 3 frames is
  a pause), drawn by RenderScreenFine (4x) - as lz64_view's guns. Moves over 8 px are placed at once.
- Measured (quarter pixels a frame, picdump + numpy bbox): Y 12-14 (was 12 / 16), turning 6-7 (was 8 / 0), sweep
  24-28 (was 24 / 32). look=original: unchanged picture. 9000 frames of busy play with run-ahead: fine.

## c64lite: fine X scroll, 38 columns, row latch (2026-12-06)
- RenderInto now honours each line's $D016: bits 0-2 (fine X scroll - the characters start that far right, the
  background before them) and bit 3 clear (38 columns: border over the screen's first 7 and last 9 pixels). BgFore
  (sprite-background collisions) takes the scroll off too. Needed by RMC (and Iridis Alpha, Mama Llama).
- SetRowLatch(on) (state: shown_ch / shown_cl / shown_rows): each character row's codes taken when the raster reaches
  its bad line (51 + 8 row + ($D011 & 7) - 3); a screen / colour RAM / $D018 / $D011 write first takes the rows reached
  so far - so a row rewritten behind the raster shows the change from the next frame, as on the VIC. Off by default (the
  views' checks are made against the frame-end screen); on for RMC.

## Native Revenge of the Mutant Camels (C64) (2026-12-06)
- RevOTMC (38916 bytes at $0801); mwenge: reference/revengeofthemutantcamels/src/revengecamels.asm. Port 2.
- PAL ONLY (both rows): on NTSC its raster chain never draws the landscape, camel or sprites (VICE NTSC showed the
  score lines and stars only); c64lite NTSC drew it but the skyline's wrap frames jumped (8 then -7).
- Raster IRQs ($60 / $D8 / $F8 by a1E) set $D016's fine scroll a1F for the skyline band and 0 below; the work at the
  bottom IRQ steps a1F 7..0 every 2 frames and at the wrap shifts screen rows 14-19 left a cell. So the skyline moves
  1 px every 2 frames - in PAL native matches VICE exactly (200 frames: 1, 0, 1, 0 ...). No view needed.
- Main loop j93F7 ($93F7: s8FB0 s95B9 s9444 s96FC), flat out, ~74% of the CPU (the IRQs ~26%): 50.95 passes a frame
  natively in random play (48-60); its per-pass counter $34 runs at 0.998 of VICE's. Pass clock $93F7 / 271: 51.00.
  Sound per second as VICE's.

## Revenge of the Mutant Camels: sprites glide (owner 2026-12-10, in-between pictures)
- The bottom IRQ (b8BFD) writes the sprite registers once a frame (j925F, done at j88F7 $88F7) from tables updated
  just after it: set A X f1F3F+X / Y f1F4F+X (X = sprite + 1) - or, for a sprite with f1F87+X <> 0, set A and set B
  (f1F47+X / f1F57+X) on alternate frames (a30; $FF = set B's frame writes nothing). Most things step every OTHER
  frame (an enemy 4 px, the camel's jump 12-15 lines): 25 Hz motion. (In 8600 frames of play only sprite 0 had
  f1F87 = $FF; no set B seen.)
- rmc_view.cpp (new; RMC had the plain view): a glide track per sprite and set, sampled at j88F7. A step seen in
  picture P (floor(clock) + 1) glides from P - 1 for the frames since the thing's last step (1 or 2) - the display
  runs up to a frame behind the machine, so it knows P while drawing P - 1 to P. Drawn 4x finer (RenderScreenFine).
  Over 24 px: at once.
- Measured at 5 pictures a frame, with and without run-ahead: an enemy 0.4 px every picture (was 4 px every 10th
  picture), the camel's jump 0.5-0.6 lines a picture, steering 0.4 px. At a step's own picture the thing is halfway
  (up to a frame behind the original look). 9000 frames of varied play: no faults.
- THE CAMEL'S STUTTER (GitHub #22, 2026-12-28): the main loop steps it every ~2.5 frames, its registers are written every
  OTHER frame (sprite 0's f1F87 = $FF): every fifth step two frames late - VICE the same. rmc_view now takes its place from
  the game's own ($1E40 x 2, $1E50) at j93F7, an axis a track, each step as long as its steps lately take; the registers
  while the main loop is stopped (a life lost: another routine moves it). Still pictures between two moves the same way,
  two scripted games: sideways 634 -> 23, up / down 1066 -> 13; no new jumps.
- glide::PosAt at exactly a glide's start gives its end, and run-ahead's reconcile asks at whole-frame clocks: glides
  stamped at whole frames jumped back and forth with run-ahead on. The view stamps them 1e-4 earlier.
- The skyline (owner 2026-12-10): the IRQs run at $90 (a1E = 1: $D016 fine X = a1F - the band, lines $90-$D7),
  $D8 (fine X 0) and $F8 (b8BFD: sprites, a1F stepped 7..0 every 2 frames; at -1 back to 7 with rows 14-19 moved a cell
  left, shown from the next picture by the row latch). (The $60 in the start-up code is only the first IRQ's line.)
  So 1 px every 2 frames: a 2-then-3 refresh rhythm at 60 Hz. rmc_view samples X = a1F - 8 x wraps where the band's
  IRQ ends (j88E4 with a1E = 1), glides it like a sprite, and has the band's lines drawn shifted by the glided X less
  the game's - c64lite SetFineRowShift (new: RenderScreenFine moves a picture row's screen pixels by a fraction of a
  pixel, before the sprites; the side border drawn over after), only while the band's $D016 is the sample's.
  Measured (pictures 4x finer, 4 a frame, run-ahead on): every skyline row 0.5 fine pixels a picture across 25 frames
  and a wrap, each picture exactly the last one moved (no seam at the wrap). The ground's top lines (in the band) move
  too - flat colour.
- HITS AS DRAWN (owner 2026-12-28: "some hit issues"; the principle: HITS AS DRAWN above / droids.h). s9A9C tests the shot
  (sprite 1) against each enemy ~4 times a frame: $44 ($D01E, read once a frame, all the sprites' bits together) must have
  both, and the enemy be in a box 40 pixels before the shot to 6 after, 20 lines up to 3 down. rmc_view answers it instead, from
  the picture: the two sprites' own pixels, where they are drawn, at least 4 on each other (HitTest at $9AB3 puts the shot in the
  box or out of it, HitDone at $9B14 puts it back; the IRQ in between gets the shot's own place). Hits that were not touching
  go too: here both halves of the owner's idea are possible. The camel's own collisions: untouched.
  - A new shot leaves the camel within the frame the last one hit, its track still at the enemy: one shot counted 2-5 times.
    It counts only once drawn (shot_over), and glides from its own place.
  - Scripted, original -> ours: first zone (5 games of 7000 frames) shots drawn through an enemy 27 -> 0, hits 112 -> 156, of
    them not touching 33 -> 0; zones 1-20 (3500 frames each) 38 -> 0, 218 -> 316, 59 -> 0. Zones 5 and 17 near three times the
    hits: enemies that take several. Run-ahead 0 / 3: the same RAM.
  - JEFF'S OWN FIX, May 2021 (mwenge's source, which has it: $9AB3 and $9ABC LDA $44 -> LDA #$FF; the comment at $C000 is
    above other code): the box alone. Through: 27 -> 1, but hits 112 -> 282 and none drawn touching when it hits. Not used; it is
    not in our image (the 1992 file). The emulated version is as it was.
- droids::g_as_drawn is on in the smooth look alone (every game with it: it was on with look = original too).

## Native Hover Bovver (C64) (2026-12-06)
- The owner's Hover_Bovver (packed twice; unpacks to mwenge's program - disasm/hoverbovver_decode.md, an agent's
  read-only decode sheet). Stick on PORT 1 (the VICE row fixed too). Fire on the title -> options; F7 starts: the start
  key is F7 for this game (StartKey), held 30 frames from a tap (the options screen reads keys every ~15 frames).
  The VICE version still can't start: lr_host has no keyboard callback for vice-libretro (PLAN).
- Play starts ~frame 2707 of a scripted run (fire 700, F7 1300: the player-one screen and Jim's intro walk first).
- Main loop $9082, flat out (a ~640-cycle delay a pass). Native 15.40 passes a frame in random play (11-20); VICE
  15.0-15.7 steering, 18.7 stick let go (the KERNAL scan reads the port-1 stick as keyboard lines). Pass clock
  $9082 / 1045, IRQs free (NativePassIrqFree): 15.40 a frame, 15-16 every frame.
- View (hb_view.cpp): the mower (a35 / a36: sprites 1 and its rider 0) and the chasers X = 1..a57 ($1F00 / $1F10 + X:
  sprite X + 1) as glide tracks in 2-pixel units (y halved), each step's glide its known length (mower $45 - 8 a32
  passes; chasers a50 x f8FF1[X]) x the measured frames a pass. Drawn through c64lite::SetSpriteDrawOffset (new: a
  view's draw offset per sprite - registers and collisions untouched): the glided place less the game's. Only while
  the main loop runs. Measured, right held at top speed: original 2, 2, 2, 2, 4 px a frame; smooth 2, 3, 2, 2, 3 ...;
  the same with run-ahead.

## Hover Bovver: the options screen's pad keys, the mower scene's skip (owner 2026-12-10)
- Options screen (j7CDE: row 10 "USE F1,3,5 TO SET VALUES.. F7 TO START", row 13 "ENTRY LAWN: 1   PLAYERS: 1
  STICKS: 1" - digits $0615 / $0622 / $062E; reads $C5, then waits ~15 frames and reads again, so a held key steps
  again). retro8 HoverBovverOptions: while row 13 reads "ENTRY LAWN:", the pad's X / Y / B (raw buttons, whatever
  their binding) hold F1 / F3 / F5 until that digit changes (one step a press; 40 frames at most) and aren't fire
  there; A (fire) or Start = F7 as before. Both versions, Enhanced on or off (it's how the screen is driven).
- The text (HbOptionsText, each frame, once the game's row 10 is there): row 10 cleared, row 11 "X/F1 ... Y/F3 ...
  B/F5" over the values, row 16 "A OR F7 TO START" - the game's own font (it has /). Native: rows 11 / 16 white
  (c64lite::PokeColor, new). VICE: screen RAM through lr::SystemRam; its colour RAM isn't reachable, so those rows
  keep the colour there (light green) - readable.
- The skip (WatchSkip, native, Enhanced, skip_intros): a fire press begun in Jim's mower scene (s8743) or the
  "PLAYER ONE" tune before it (s8236 waits for the tune), let go, fast-forwards to the main loop $9082. "In it": the
  return address in the live stack (above c64lite::Sp, new): $8708 (from j8672, $8706: a game / player's turn),
  $8702 (s8236 from $8700), $98CF (after a caught mower, $98CD - deeper in the stack: $01F1-2). Measured: from the
  banner 887 frames skipped, from the scene after a catch 739; no skip on the title, options, game over or initials.
  Test option --padbtn=F:a|b|x|y[:len] (a raw pad button).

## Native Ancipital (C64) (2026-12-06)
- C64/ancipital-c64.prg (mwenge's orig; packed: SYS 2061 -> LaunchGame $4000); port 2. Decode sheet (agent):
  disasm/ancipital_decode.md. Native plays as VICE (title, rooms, the strobe FX).
- The raster IRQ (line 257, once a frame) moves the enemies, falls, momentum - smooth already. The main loop j45B5
  runs a STEP every 192 passes (b45C0 $45C0); the player's walk is in the step: 2 px every other step on a floor,
  1 line a step on a side wall - uneven (VICE: 0, 1 or 2 units a frame).
- Pace: the clock on the step ($45C0), IRQs free. By the room timer (a5D68: one a step) in play: VICE 1.501 steps a
  frame, native unpaced 1.480; share 9430 (9273 gave 1.541, 9673 1.439 - noisy, the runs' play differs).
- View (anc_view.cpp): the walk as glide tracks (X: f40E4 2-px units; Y: f40EC lines) at each step while standing
  (f447A, a13, a47C1, a5E56 all 0; sprite 0 on); sprite 0 drawn offset by the glided place less the shadow table's
  (SetSpriteDrawOffset; clamped to 4 px), the step running now started on a copy. (A first try measured from the VIC
  registers put the player 150 px off - dropped.) Walking left: original -2,-2,-2,0,-2 ... px a frame (a stop every
  5-7 frames); smooth -1,-2,-2,-1,-2 ...

## Ancipital: in-between pictures (owner 2026-12-10)
- The IRQ (line 257) moves the enemies, falls, momentum and the death's scatter once a frame, so a 60 Hz+ display
  repeated a picture every few refreshes. anc_view now samples the sprite registers at j40B0 ($40B0: the IRQ's moves
  done, s412E's copy written; observer in the IRQ). c64lite draws the frame-end registers, so the sample is the
  picture just made: filed under floor(clock) + 1. Each sprite is drawn from its place in the previous picture towards
  this one's (RenderScreenFine, 4x finer), only when both pictures have it on, the step is at most 16 px, and the
  registers now are the sample's. Not while the wall-bash shake runs (a1C != 0, the jolt kept) and not the player while
  it walks (the walk glide as before). At a picture's own moment it is exactly the game's.
- Measured at 5 pictures a frame: an enemy at 2 px a frame moves 0.4 px every picture; a fall's 1-line steps 0.2;
  the death's scatter 2 px a picture evenly. Run-ahead (default on) the same. At the first frame of a fall the
  frame-end register can differ from the sample (the shown picture is then the game's: a step of up to ~1 px).

## Ancipital: pad keys and the music switch (owner 2026-12-10)
- In a room (a5E56 0, or $1D while the hint shows), both versions, Enhanced or not (retro8 CurrentScreenPad):
  X = H, the room's hint (s5E01: H pauses - a5E56 = $1D - waits for H's release, shows the hint, then waits for any
  key's press and release: X again; a 6-frame press each time); LB = D, the music (the game waits for D's release:
  let go once a5FF7 flips - one press, one flip, however long held). X isn't fire in a room (A / B / RB / RT are).
  B (opens the doors, then kills you) and the left arrow (quit) stay keyboard only.
- The title (a5E56 = 1, set by sC800; game over also sets 1 but reads no keys), 2026-12-13: X = F3, DIFFICULTY ON
  EASY / HARD (a5E57 2 / 3: the game start loads a5E58 / a5E59 from f5E5A,X), Y = F1, STROBO FX ENABLED / DISABLED (aC9AA).
  sC8DE reads $C5 once a pass (~5.3 frames) with no wait for the release, so a held key flips the byte every pass:
  the pad's key lets go once the byte flips (one press, one flip). Checked headless, both versions (X held 30 frames:
  one flip).
- Menu Music on / off (games8 MusicSwitchOf): the tune is voices 2-3's beat (s4E90, every 6 IRQs) through s4E52 /
  s4E71, which return at once while a5FF7 <> 0 - held at 1 once LDA $5FF7 is at $4E57. Loudness (RMS a second):
  native 1230-1610 -> 3-9; VICE 1180-2030 -> 5-20 once loaded (its first seconds, before the game's code, are the
  same either way). The sound effects stay (the start's ~2000 in both).

## Ancipital: a margin in zoom (owner 2026-12-10: "cutting off the top few pixels")
- The game draws on the screen window's very first line (the score row: picture rows 36-235 = exactly the 320 x 200
  window, nothing outside) and its walls on the outer columns. Zoom filled the display's height with it, and the CRT's
  curvature (default 0.02: the corners ~1% out, a 2-pixel soft edge) took the tops of the score line off. games8
  FillBox: 8 pixels of black all round (native {384, 272, 24, 28, 336, 216}, VICE {320, 200, -8, -8, 336, 216}).
  Checked in a 1280 x 720 window with the CRT on, both versions.
- Other games with text on the first line would show the same; none reported yet.

## lr_host: the core's keyboard callback (2026-12-06)
- vice-libretro takes ordinary keys only through RETRO_ENVIRONMENT_SET_KEYBOARD_CALLBACK (retro_keyboard_event ->
  retro_key_event_state); lr_host now keeps the callback and, each frame before retro_run, sends every key whose held
  state (the host's keyboard function: --key, the start key, the window's keys) changed. --key now reaches $C5 in
  VICE: Hover Bovver's options screen starts on F7 (checked: the lawn is up by frame 2500).
- c64lite::Peek reads RAM under $D000-$D3FF (not the VIC): views read VIC registers with c64lite::VicReg (new). Found
  when Hover Bovver's chasers (tested on $D015) weren't glided and Ancipital's register-based reference was 150 px off;
  both views now use VicReg. Chasers checked: offsets of 1-2 px between their steps (every ~2.3 frames).

## c64lite: the rest of the VIC's per-line picture (2026-12-06)
- Kept per line now: $D011 and $D024 too (kLineRegs 8; RowReg k 6 / 7). RenderInto per line: $D011 bit 4 off ->
  border colour; bit 3 off (24 rows) -> border over screen lines 0-3 / 196-199; Y fine scroll (bits 0-2, 3 usual) ->
  the screen's lines shifted down (bg above the first row); bit 5 bitmap (hires: screen code nibbles; multicolour:
  bg / hi / lo nibble / colour RAM; base $D018 bit 3); bit 6 extended colour (64 chars, background by the code's top
  2 bits from $D021-$D024); ECM with bitmap or multicolour = black (invalid). Checked: Laser Zone C64's 301 frames of an
  earlier dump byte-identical; AMC's scroll measure unchanged.
- SetSpriteLines(on): the sprite registers ($D000-$D010, $D015 $D017 $D01B-$D01D, $D025-$D02E) and the 8 pointers kept
  per line (spr_lines; a write to one first fills the lines so far - and works the collisions out to there); drawn as
  the VIC shows them: a sprite's display starts the line after its Y matches, runs 21 rows (42 expanded) with each
  line's registers, stops when disabled - so a sprite reused lower down (a multiplexer) is drawn there too. On for
  Mama Llama, Batalyx, Iridis Alpha (retro8 at start).

## Native Mama Llama (C64) - first steps (2026-12-06)
- PAL ONLY (both rows): VICE NTSC draws the title's splits wrong (black background). Native row on port 2.
  (2026-12-10: the black was RIGHT - the purple was a start-up race, below. PAL-only still stands on the level IRQ's
  NTSC overrun - decode sheet 2 - not yet checked on VICE NTSC in a level.)
- Native follows VICE PAL: title (multiplexed llamas), fire -> map, F1 -> the level's materialising effect, the level
  (ECM landscape, the llamas); with no input the enemies take the llamas in ~250 frames and it's back to the map (VICE
  the same). The status band behind "X1 9 ..." / SCORE flips red / purple EVERY FRAME ($D024 from f42FE[a4983 & 1]) in
  VICE and native alike - the game's own 25 Hz flicker, kept.
- Pace: left as the original's (no pass clock). In a level the IRQ takes ~61% of the CPU (band 2's scroll / wrap copy)
  and the main loop j41D7 runs 70-150 passes a frame in a 4-frame pattern; its own work is ~71 cycles a pass, so an even
  share would change nothing that matters - the swing is the IRQ's real time, which must stay (decode sheet 6).
  (--passlog's frame column is c64lite's clock - machine frames since its start - not the host frame.)
- ml_view: the jump glides. Mama's offset f46AD (signed: 4 lines a step, then 3, 2, 1; a step every ~2-3 frames) and the
  kids' a46AE / a46AF tracked at every pass (glide unit 1, up to 4 a step: glide::Observe's new max_step); sprites 5-7
  drawn at the glided Y less the Y band 1 gave them ($4977-$4979) - only their showings from line 90 down (sprites 5-7
  are the top band's decor above: SetSpriteDrawOffset's new from_line). Mama's top edge in a jump: original -4,0,0,-4,..;
  smooth -1,-1,-2,0,-2,-1,-2,-1. Kid X (2 px steps, the speed spread's jumps up to 16 px) left as is.
- (Fixed on the way: the by-line sprite drawing had the Y offset's sign reversed.)

## Mama Llama: the purple title was a start-up race (owner 2026-12-10)
- The owner's Lemon64 shots (title, map) are BLACK with "DEVISED BY ... THE HAIRY" and "BY JEFF MINTER" down the
  sides; ours (VICE PAL and native alike) were purple, without that line, half the side text, and the level's decor
  sprites (blue scythe figures) on the title.
- Cause: j40E5 calls s41E3 (raster IRQ at line $20, band 0) while a6D24 ($6D24) still says "in a level" (j4000 ->
  s0F40 stores 0); s558D (which holds the title loop: it only returns on fire) sets the title mode 2 ~25 cycles later.
  An IRQ in that window runs the level's band 0: $D021 = f42EB = 4 (purple) - the title / map IRQ (j4A42) never
  writes $D021 - and s465D puts up the decor sprites. A real machine almost never lands there (25 cycles a frame);
  our boots are the same every time and did on PAL every time (NTSC missed it: that's why VICE NTSC looked "black" -
  the black was right; the PAL-only reason above is the level IRQ's NTSC overrun, decode sheet 2).
- Fix (games8::BugFixes, setting bug_fixes, every version): a trampoline in dead code $1191 (LDA #$02 / STA $6D24 /
  JMP s41E3; $1191-$11DD never ran in a --pcprof of boot, title, map, a level) and j40E5's JSR s41E3 at $4147 ->
  JSR $1191. Checked: VICE and native title / map black as Lemon64's; bug_fixes=off: purple again; a level as before.

## Mama Llama on the pad (owner 2026-12-10)
- retro8 PadKeyPresses / CurrentScreenPad (shared with Hover Bovver's options now): per game and screen a table of
  pad button -> key, held until a watched byte changes (or a cap), and the buttons that aren't fire there. Both
  versions, Enhanced on or off. By Mama Llama's mode a6D24 ($6D24):
  - title (2): X = Space, the next preset (4 frames: s5889's ~9-frame delay follows). W / S / G / R / A / N (each
    setting) stay keyboard only.
  - map (1): X = F1 enter (watch $6D24), Y = F3 retrogenesis, B = F5 antigenesis (watch cell 99, $7DFF): a held F3
    planted then collected again ~4 frames later (j4A9C's delay, then s4F01 reads $C5 again) - one action a press now.
    X / Y / B aren't fire there (fire + a direction rotates a row / column: A). Start = F1 as before.
  - a wave (0): Y = F7 abort (watch the aborts a6E9C, cap 30). NB F7 doesn't leave the wave: s498A spends an abort
    and opens the warp node (a4A41 = $81, "WARP NODE NOW ACTIVE") - walk a llama into it. Refused with no aborts
    left, in warp mode already, or paused. A 10-frame F7 can miss (keys read every 80 passes, slow under the IRQ).
- The map's key lines (8 strings of 31 characters, f4E09-f4EE2, chosen by cell 99's state) rewritten as games8::
  PadTexts (always applied; matched byte for byte): "X OR F1 ENTER CURRENT LEVEL", "Y OR F3 PLANT RETROGENESIS",
  "B OR F5 COLLECT ANTIGENESIS" ... - the font has no punctuation ($2C-$3F are pictures), and "DEVICE" went from
  all four plant / collect lines (one overflowed).
- Checked natively: Y planted once (retros 4 -> 3, cell $43 -> $79; X then "CANNOT ENTER" - the game's rule for a
  cell with a device), X entered a clean cell, Y aborted (aborts 6 -> 5, warp on), X stepped one preset. VICE: the
  legend and X entering. Hover Bovver's options still step 3 / 2 / 2.
- (Earlier "a 5-frame Start didn't enter": wrong - it did; the shot caught the map after the idle llamas died.)
- The map's cursor (owner 2026-12-10: "hard to pick a square on purpose ... will jump a square sometimes"). s4A84:
  the row arrow (left, a4A83: up / down) and the column arrow (bottom, a4A82: left / right), 0-9, wrapping; fire + a
  direction slides that row / column a cell (j4B65 / j4C21). The devices always go on cell 99 (bottom right) and
  travel with their cell. The game steps at once, then pauses (j4A9C, X = $30 x 256: ~3.1 frames) and reads again -
  held, a step every 4-5 frames: a push a little long went a square too far (and Enhanced's pulsed analog stick made
  it erratic).
  - Input (retro8 MamaMapStick, Enhanced, mode 1 only): a push = a 2-frame pulse = one step / one slide; held:
    repeats after 14 frames, then every 6. One axis (d-pad first; else the stick past 0.5, its larger axis). Run-ahead
    asks it again per predicted frame (CtrlAheadButtons, its state saved / restored with the grid stick's) - else the
    prediction held the push through the pause and showed a second step for a frame. Measured: 5 flicks = 5 steps,
    60 frames held = 9, a stick push = 1, fire + push = row 9 slid one cell.
  - Look (ml_view): a4A82 / a4A83 tracked at the map loop b6D16 and at j4A9C (the pause: no passes for ~3 frames),
    glided 16 px a cell; while the screen shows both arrow blocks where the game has them ($60-$63 / $64-$67), those
    cells are drawn as the game's blank block ($68-$6B, same corner) and the arrows drawn at the glided place.
    Measured: a flick 1, 8, 11, 14, 15, 16, 17 px over 6 frames; held ~3 px a frame with 1-2 frame rests. Slides of
    rows / columns are still whole-cell jumps (as the game).

## Mama Llama: the title's settings on the pad (owner 2026-12-10)
- The six settings (s5756 draws them at rows 17 / 19 / 21, labels from columns 10 and 23; a byte each per play mode
  $5755: WARPTIME $586B, SHIELDS $5870, GEN RATE $5875, REGEN $587A, ABORTS $587F, NOGOES $5884). Keys W S G R A N
  (s5889) only step UP, wrapping past the top (9; NOGOES 7) to 1.
- retro8 MamaTitleArrow (both versions, always): the title font's own arrow $21 in column 9 / 22 of the chosen one
  (rewritten every frame: Space's redraw blanks column 22). MamaTitleStep: the stick / d-pad move it (a push once, held
  a menu's repeat; up / down in a column, left / right across). RB = the setting's key until its value changes (the
  PadKey table rebuilt with the chosen one); LB = its value set to two below first (1 -> the top), so the key's step
  up lands one below. RB / LB / X aren't fire on the title.
- Tested (native + VICE): down, right -> ABORTS; RB 6 -> 7, LB -> 6 -> 5 (40-frame holds: one step); NOGOES 4 -> 1
  -> 7 (LB) -> 1 (RB); the game stays on the title.

## Mama Llama: the wave's picture (owner 2026-12-10: "backgrounds scroll choppily, glitches at the edge of the
## screen, enemy and llamas appear to move at a low frame rate")
Measured in a wave, walking right (scroll speed 6 = 6 px a frame; logs: $12 column, $11 half, $0E fine X):
- The scroll's DRAWN step went -14, -6, -6, +2 (repeating) though the game's position moved 6 every frame. The band-2
  IRQ (line 160) shifts the landscape rows 3-12 a character when the fine scroll wraps - after the raster has shown them;
  we drew the whole screen from memory at the frame's end, so those rows showed a frame early at the old fine scroll.
  Fix: c64lite's row latch (the rows as the raster showed them, as RMC / Iridis Alpha) on for mama_llama. Now -6 every
  frame, as VICE.
- Sprites drew over the side borders (the mountains, enemies coming on): c64lite painted the 38-column border, then
  the sprites over it. Now CoverBorder repaints the side border after the sprites (both render paths), per line from
  that line's $D016, inside the display's lines only - the top / bottom border is a flip-flop that games open (Laser
  Zone's llamas above / below the play area, Batalyx's camel under the title): a first try that covered it per row hid
  those, so it's left as drawn. Mama Llama: 26,750 sprite pixels in the side borders over 51 frames -> 0. Every C64
  native game changes only in its side borders (shots with --set=border_covers=0 / 1, 14 per game): sprites sliding on
  / off, which a C64 hides.
- Not faults (VICE the same): the block rows' colour cycles through $D023 every 2 frames (f42EE: 0, 6, 2, 4, 5, 3,
  7, 1, ... - black for 2-4 frames); the enemies move every frame (enemy X / Y at $496C / $4973 each frame), the
  llamas stay put on screen (walk frame $46B0 every ~1.7 frames: the game's own).
- Between pictures (owner 2026-12-10: "let's see if we can add the in-between frames"), ml_view, look = smooth: a 50 Hz
  picture on a 60 Hz+ display repeated one every few refreshes (the landscape's 6 px steps juddered). Now, as ia_view:
  - each picture's state is sampled at j42C8 (every IRQ band's end) with a05 = 0 - band 0's work done, line ~32-45 of
    its frame, labelled floor(clock) + 1: the scroll S = 8(H - 38) - a0E (H = a12 * 2 + a11; screen column c shows map
    half H - 38 + c - found by matching dumps: 0 mismatches but column 39 walking right, which the game leaves a copy of
    38: s43FC draws the new column at 39, then s4365 copies 1-39 down), unwrapped (the map is 4096 px), and $D000-$D010,
    $D015 (sprites 0-3 enemies placed by band 0, 4 the zapper from band 2 before, 5-7 the mountains);
  - the landscape rows 3-12 drawn from the map (page a25 + map row, offset $43E1 + map column, the byte's lo nibble * 4
    + $40 + half * 2 (+1 lower row), colour hi nibble) at S between the two pictures (c64lite::SetTextRowFn), while
    the sample found the screen holding the map (a check each sample, 390 cells: false only for ~55 frames as a wave's
    landscape materialises - drawn as the game has it then). From the map, the left edge's a0E-pixel gap has its column
    and column 39 its own cells;
  - sprites 0-4 between their two places (a step over 24 px: as the game); the mountains at the in-between S: they
    step 2 px a wrap (s4636 / s4648), so x + 2W is constant (W = H - 38 = (S + a0E) / 8) and the view draws
    x + 2W - (S + 4) / 4 - at a picture's own moment within a pixel of the game's;
  - the llamas keep their jump glide (main-loop observer); kids' spacing, walk frames, ground stripes: the game's.
  Needed c64lite: four extra sync addresses (was two). Measured, 5 pictures a frame: landscape 1, 2, 1, 1, 1 px a picture
  (6 a frame; walking left at 4 a frame 2, 1, 2, 1), mountains 1 px every 3-4, an enemy 1-2 px easing; run-ahead the
  same; at a frame's own moment the picture is the game's (but the mountains, <= 1 px). 8,750 busy frames (waves, map,
  deaths) with run-ahead: no faults.

## Mama Llama: music off (owner 2026-12-10: "a toggle to the menu to turn the music off? It's so bad!")
The game has its own switch: a118D <> 0 and the player (j64FD, from the IRQ every 2nd frame - title, map, waves)
silences voices 1-2 and returns before any of its work (voice 3's music too); the sound effects are their own code on
voice 3. Its M key (in a wave) flips it (b54FA). Menu SOUND > Music (on / off; games8::MusicSwitchOf, both versions):
off holds $118D at $FF each frame once the player is in memory ($64FD = LDA $118D); back on sets 0 once, then leaves it
to the game (M works with music on). Measured (RMS): native title 4230 -> 4, a wave 2667 -> 144 (the effects); VICE
title silent from its 2nd second (a little music gets out as it starts), effects in the waves.

## New C64 images (2026-12-10): Sheep in Space, Metagalactic Llamas
- The owner's downloads, copied to quarantine\ and read there (never run from Downloads):
  - SHEEPINS_06760_02.zip (GameBase): SHEEPINS.T64, one 25216-byte crunched program - Airwolf Team's crack, its
    intro ("AIRWOLF TEAM PROUDLY PRESENTS SHEEP IN SPACE +3") then a trainer menu ("HIPPY TRAINER ACTIVATED"); 3
    trainers per its VERSION.NFO. Not used.
  - Sheep_in_Space_1984_Llamasoft.d64 (disk "LLAMASOFT", one file SHEEPINSPACE, 154 blocks): 38926 bytes, md5
    07e00875576b77784e457b862849787e = mwenge's reference/sheepinspace/orig/sheepinspace.prg. HCR's crack: "CRACKED
    BY .HCR." on the title; a BASIC line SYS 64738 resets the machine and the KERNAL starts the game from its CBM80
    signature at $8004 (mwenge: "somehow execution passes to j8000"). No trainers seen.
  - MLLAMAS_04750_01.zip (GameBase): MLLAMAS.T64, one 8238-byte program at $0801 ("Cracked: none, trainers 0"),
    crunched (SYS 2059: a decruncher copied to $0100). Metagalactic Llamas - Battle at the Edge of Time, C64, by
    Aaron Liddiment and Jeff Minter (mwenge's metallama is the VIC-20 game). Plays in VICE: title (F1 the start
    level, F5 one player, F7 two), then the game.
- Owner 2026-12-10: Sheep in Space ships as HCR's crack (the second exception after Iridis Alpha's - no clean original
  found, and mwenge's disassembly is of it): C64/sheepinspace-c64.prg, versions sheep_in_space_c64 (VICE) and
  sheep_in_space_c64_native (c64lite, plain view, port 2), its launcher tile after Ancipital.
- Both versions boot to the title and play. Its opening screen (the "CRACKED BY" one) goes on to the options screen
  on F1 / F7 (fire does nothing there); the options screen ("GAME PLAY OPTIONS..PRESS FIRE TO START", F1 players,
  F3 planetbuster charge, F5 entry level; j7BA5, s7BCB; s78D0 waits for the key's release) starts on fire.

## "Revenge of the Mutant Camels 2" (TOSEC [b]) - unusable (2026-12-11)
- The owner's download "Revenge of the Mutant Camels 2 (19xx)(Llamasoft)[b].zip" (in quarantine\rmc2\): one 774832-byte
  .tap with its "C64-TAPE-RAW" header at byte 493056, not at 0 - two tapes spliced. After the header (declared size
  653885, 281756 present): another tape's CBM blocks, names "REVS" and "DANGEROUS" - not Llamasoft. Before it: 493056
  bytes of turbo pulses (~$2E / ~$5A) with no leader, no CBM header and no loader, starting mid-stream.
- No 12-byte run of RevOTMC (474 samples) or AMC (130) appears in that turbo part's bit stream (either bit order):
  it is not either game stored plainly. With no loader it can't be loaded or identified further. Not added; needs a
  clean copy. (The game it names: see "Mutant Camels 2" below.)

## "Mutant Camels 2" = Return of the Mutant Camels (C64, 1987) (2026-12-11)
- Owner 2026-12-11: "It's Mutant Camels 2 specifically". Return of the Mutant Camels: Mastertronic (MAD, GBP 2.99),
  reviewed in Zzap! #30 as "Revenge of the Mutant Camels II", AKA "Revenge II"; title screen "RETURN OF THE MUTANT
  CAMELS - A YAK PRODUCTION - MUSIC TRAD. PERUVIAN, ARR. BY BEM"; its tape's CBM file is "R.M.C.2". (Not the 2001 PC
  game Revenge of the Mutant Camels II, nor Mutant Camels '89.)
- Copies looked at: archive.org has only cracks ([cr RH], [cr 1001], [cr 1001 FBR], [cr Trianon], d64 [h 1001]);
  zimmers.net's .prg is Idefix / Trianon's; mwenge's reference/returnofthemutantcamels/orig/romc.prg is Rollin Hand's
  (intro "ROLLIN HAND - THE MASTER CRACKER", then a trainer menu "REVENGE II FROM MASTERTRONIC - CRACKED AND TRAINED BY
  ROLLIN HAND", F1 / F3 / F5 infinite lives / energy / creds, F7 start). Hidden Palace's Zzap! Sampler demo (level 26
  only): its file is missing. Infinite Frontiers lists the game, no link.
- USED: Ric64's C64 Tape Archive (archive.org ric64s-c64tapearchive, "R/Return Of The Mutant Camels.tap"): TAP v1,
  751600 bytes, md5 0dc9fd02a08f44d3b0425583c0a551ae, staged via quarantine\romc\ as C64/romc-c64.tap. CBM header
  "R.M.C.2" (+ a 299-byte boot block), then a turbo loader (code at $02A8; screen blank while loading). In VICE
  (romc_c64) the title is up by frame ~18000 (about 5 minutes of real-speed turbo load: autostart's warp ends when the
  loader leaves ROM).
- Checked against the crack: RAM at the title after the tape load (frame 19990) vs. Rollin Hand's after F7 (frame
  2990): $0800-$CFFF equal but for $0800 (1 byte), $47F8, $CF4C and 33 bytes at $A588-$A61D (live state under the
  BASIC ROM); the rest is zero page / stack / I/O. So the tape is the uncracked game, and mwenge's disassembly applies.
- The load (2026-12-11): the tape's boot (CBM header + boot block, code at $02A8: fills $0800-$CFFF, then LOAD's
  vector $0330 -> $0378) leaves "JSR $FFD5 x3, JMP $C000" in screen memory at $0400. Its turbo: CIA2 timer A one-shot
  of $01E6 cycles per pulse (bit = timer ran out), bytes of 10 bits; 256-byte game blocks to $E000-$FEFF (VICE frames
  ~2650-4850) and $0801-$CFFF (~4950-18304), with small blocks into the loader's own code ($03xx) between them - so a
  plain decode of the pulses doesn't give the game, and VICE does the loading instead. $FF00-$FFFF is never loaded
  (VICE's power-up RAM there differs run to run). The last stub ($03BD) returns as LOAD does (CLI, X/Y = $D000).
  The game starts between frames 18310 and 18312 (the NMI vector $0318 = $C031).
- C64/romc-c64.prg (romc_c64 plays it): tools/romc_extract.py runs retro8 headless on the tap, takes RAM at frame 18310,
  checks the moment (the $0400 boot code there, $0318 not yet the game's) and writes the game's memory UNPACKED: a
  63288-byte prg, $0801-$FF36 ($D000-$DFFF zeros: the tape never loads there). Both our loaders put a prg straight
  into RAM, under the I/O and ROMs too (VICE autostart: "direct RAM injection", mem_inject -> mem_ram; c64lite:
  InjectProgram), so it lands as the tape left it. (A real KERNAL LOAD would write the I/O registers: not for tape
  mode.) Its first 55 bytes are the start: BASIC 10 SYS2061, a mover, code copied to $0340 that (SEI, $01 = $34) puts
  the game's own $0801-$0837 back from $FF00 (never loaded by the tape), $01 = $37, $0800 = 0, CLI, JMP $C000. Same
  output every run: image md5s $0801-$CFFF 8a084dff..., $E000-$FEFF 76092b23...; prg md5 1a5310845fbafe1fdb87c6c05bacb233.
  (First try, 2026-12-11: a 51 KB run-length-packed prg unpacking itself - ~170 frames of black screen; it also had to
  unpack with $01 = $34, as its data crossed $A000 and with BASIC in it read the ROM. Replaced by the unpacked one.)
- Checked: the title at frame ~150, right after VICE's start-up screen - no wait of the game's own; RAM at the title
  vs the tape's: $0800-$CFFF equal but for 56 bytes at $A096-$A695 (live state, as against the crack), the rest zero
  page / stack / I/O and the RAM under $D000 (power-up junk on the tape run); fire on the title opens the wave
  select, then the wave plays.
- Launcher tile (2026-12-11): panel "romc" after Iridis Alpha, "1987 - C64 - MUTANT CAMELS 2", "LLAMASOFT -
  MASTERTRONIC", accent the title camel's yellow-green (208, 222, 107); no cover yet (as the other 8-bit panels).
- Native: see "Native Return of the Mutant Camels" below.

## The 8-bit games' covers (2026-12-11)
- art/panels/<id>.png from tools/make_covers.py (the inlay's front, fitted whole on its own blurred copy); sources in
  art/scans8 (git-ignored, as the Atari scans), first downloaded to quarantine/covers:
  - archive.org "zzap-sizzlers-collection-iigremlin" (a C64 GameBox inlay archive, 300 dpi, 4300-6900 px wide):
    Ancipital (AncipitalLlamasoft.zip), Batalyx (the disk inlay), Hellgate C64, Hover Bovver, Iridis Alpha (Inlay01;
    Inlay04 is the instructions), Revenge of the Mutant Camels, Sheep in Space. It also has Gridrunner, Matrix,
    Psychedelia, Yak's Progress (a compilation) and "Advance / Attack of the Mega Camels".
  - Everygamegoing (everygamegoing.com/<inlal_front | covl>/<machine>/<publisher>/tapes/<Name>-000.jpg: the whole inlay
    / the front): AMC C64 (3303 x 2147 inlay), Laser Zone C64 (2555 x 1647); Mama Llama (254 x 384) and Metagalactic
    Llamas (484 x 700) fronts only - small, to replace when better turn up. Also there: Laser Zone VIC-20 (389 x 462),
    Hellgate VIC-20, the Atari 8-bit Mastertronic AMC front (400 x 632: art/panels/amc_a8.png,
    shown while that version is chosen - 2026-12-13).
  - TheGamesDB (its "Andies Attack", VIC-20): Andes Attack's front, 448 x 643 (Llamasoft's green two-tone print).
- Laser Zone and Hellgate: the C64 inlays (the sharp scans; the VIC-20 ones are small). fbox = the front within the
  inlay (fractions), read off a 5% grid.
- No cover yet: Return of the Mutant Camels (Mastertronic / M.A.D., 1987) - not in the archive, Everygamegoing,
  Giant Bomb (blocked) or MobyGames (blocked to scripts). MobyGames (game 31018) likely has it: fetch by hand.

## Per-game CRT settings, 8-bit games (owner 2026-12-11)
- The settings menu's CRT section starts with "Settings for": All games / This game only. retro8's CrtKeyMap
  (settings::SetKeyMap, new in src/settings.cpp: Str / Num read the mapped key, falling back to the plain one while it is
  missing; Set / Save write the mapped one): "crt_per_game" is always "<game>.crt_per_game" (the panel's game id, so
  every version of a game shares it); with it 1, every crt* key - the look Off / CRT+ / CRT++ and all the sliders, CRT++'s
  too - is "<game>.<key>" in retro8_settings.txt. A game set to its own starts from the shared values and keeps only
  what is changed; back to All games, its own values stay in the file for next time. Checked: a test program on
  settings.cpp (save / read / other game / back), and retro8 runs (romc's own look off, Sheep in Space the shared CRT++).
  The launcher and the Atari programs: unchanged (no map set).
- 2026-12-14 (owner: "CRT++ settings unique to each game ... I just changed it for Abductor but it also changed it for
  Gridrunner V20" - the choice was still All games): ALWAYS per game now - every crt* key is "<game>.<key>", the
  "Settings for" choice gone. The shared keys left in an older file are only the starting point for a game not yet
  changed. The owner's build\userdata\retro8_settings.txt: the CRT++ sliders and glow tuned in Abductor moved to
  abductor.* (and abductor.crt = 2); the shared crt = 2 kept as every other game's start. (The Atari programs keep
  theirs per game already; sgr.exe and d2k.exe each have their own settings file.)
- 2026-12-14 (owner: "our default CRT++ values are a little high ... leave the ST and the games I've adjusted alone"):
  the shared defaults (src/crt.cpp, src/crt_menu.cpp: retro8, the launcher, sgr.exe where its file lacks a key) are
  trails 0.20 / trail length 0.20 (were 0.9 / 0.4). Untouched: llamatron.exe's (src/atari: its own defaults and the
  per-game looks), d2k.exe's (its own crt.cpp; the owner's tuning in its file), sgr.exe's written defaults (0.1 / 0.1),
  and the games the owner has tuned in retro8 (abductor.*, gridrunner.*: their own keys).
  Then built in (owner: "yes, build them in"): settings::SetBuiltIn (src/settings.cpp) - a mapped key's built-in value,
  read after its saved one and before the plain key's; retro8's CrtBuiltIn holds the owner's Abductor and Gridrunner
  tunings (every key from the owner's file), so a fresh install starts with them. d2k.exe's own defaults are now the owner's
  0.10 / 0.30. Checked by a test on settings.cpp: built-in over shared, saved over built-in.
- Defender 2000 didn't start fullscreen: d2k.exe's default was windowed (--fullscreen=0) and the launcher passes no
  flag, so until the game's own setting was saved it opened in a window (its log: the setting written a minute into the
  run, by F11 / the menu). Default now fullscreen, as retro8 / sgr.exe / llamatron.exe; set after the renderer, as
  theirs.

## Native Return of the Mutant Camels (C64) (2026-12-11)
- romc_c64_native: c64lite on C64/romc-c64.prg (the tape's game, injected as VICE's autostart does), stick port 2
  ($DC00; the game reads no keys at all). mwenge's reference/returnofthemutantcamels/src/romc.asm (Rollin Hand's crack:
  the game's RAM the same - its labels below). The emulated version is now hidden behind it in the launcher.
- Raster IRQ p0A69: five handlers a frame at lines $00 / $46 / $80 / $DA / $F9 (f09D0, a05; f0A5F / f0A64):
  $00 b0AA2 (25 rows, sky colour, the top band's sprites - s0B81: the camel heads, Y $18-$25), $46 b0C95 ($D016 fine X
  = a08: the clouds, screen rows 4-8; the play's sprites from the tables f3180.. - s0CF6), $80 b0E7F (fine X = a09 +
  multicolour: the statues, rows 13-20; s0B1B rotates the ground), $DA b0CB7 (fine X 0, the ground's colour), $F9
  b0A76 (24 rows - the border-opening trick - then the game's own work: s1091 scroll, s1578 stick, ...).
- The border: dropping to 24 rows at line 249 means the VIC's vertical border flip-flop never sets, so the sky runs on
  into the top border (the camel heads live there) and the ground into the bottom one (a wave's "BEAST......." is
  drawn there in sprites). VICE shows it with its crop off. c64lite::SetBorderFlipFlop (new, on for romc only): the
  flip-flop line by line from each line's $D011 (set at 251 / 247 by RSEL, cleared at 51 / 55 with DEN; twice round
  the frame for line 0's state); open lines get the background and the idle byte ($3FFF, $39FF with ECM) between the
  side borders, sprites shown; closed lines cover sprites too. Off: the old rule, other games unchanged.
- Sprites: SetSpriteLines + the row latch on (the top band reuses sprites; without sprite lines the heads were
  missing). Matches VICE (crop off) in shots but for VICE's default palette.
- Scroll (s1091, in the $F9 handler): a08 down a pixel every frame (-1: 7 and $D018 EOR #$30 - the screens at
  $4400 / $4800 swapped; the other holds the clouds a cell on), a09 down when a08 is odd (every other frame). The
  ground: s0B1B rotates $6020-$603B (chars 4-7, rows 21-24, raster lines 219-246) in 7 groups of 1..7 lines, group X
  every f0A15+X frames (counter f0A0E+X) by f0A1C+X ROLs: 1/8, 1/4, 1/2, 1, 2, 3, 4 pixels a frame, moving left
  (per-line change measured: lines 223-224 every 2 frames, 225 on every frame; 219-222 have the camel over them).
- Main loop j24CC ($24CC: a $40-pass spawn divider, s28D9 - each enemy sprite's countdowns, a step at zero - and
  s2E0B, the per-pass counter $2E09), flat out; the IRQs ~45% of the CPU. A pass's own work: median 1112 cycles (p5 883,
  p95 1138). By $2E09 in the same scripted play (frames 1000-2200): VICE 8.612 passes a frame, native unpaced 8.71;
  pass clock $24CC / 1190 (the share is scaled by the frame's sprite DMA): 8.613.
- romc_view (smooth look), sampled at b0A76 ($0A76, in the IRQ: a08 / a09 still this frame's): a track per sprite and
  band (top: showings from lines 0-$46, read at line $30; play: below, read at $F0), stepped at the sprite's average
  speed (Sheep in Space's StepEven), 4 x finer through SetSpriteFineOffset; the clouds' and statues' places (fine X -
  8 x wraps) glided as rmc_view's skyline, their lines shifted (SetFineRowShift) where $D016 has the sampled fine X;
  the ground's groups: frames since their last rotation (f0A15+X - f0A0E+X) - the lines drawn right by the pixels
  still to come, sliding to the game's place over the group's period (none while a58 or a08DE stop the scroll).
  Measured at 5 pictures a frame (quarter pixels a picture): clouds 1, 1, 1, 1, 0 (was 4 every 5th picture), statues
  1, 0, 1, 0, 0 (was 4 every 10th), ground groups 1-2 1 every 5th / every other picture (was 4 every 20th / 10th),
  4-6 2-4 every picture (was 8-16 every 5th); the hearts 0-1 every picture (was ~3 px every 5th). 9000 frames of
  random play with run-ahead 3: no faults. Enhanced off: the original picture.
- c64lite (all views): RenderScreenFine's row shift fills its gap from the display window's edge pixel - in 38-column
  rows it took the side border's, a sliver of border colour at the left edge (Sheep in Space, RMC too).
- Pad: Start is fire for this game (both versions; its title and wave select start on fire). Zoom box (32, 10,
  320 x 250): the heads above the score and the bottom border's message kept.
- The CRT (src/crt.cpp and the Atari's two copies): the mask's stripes were placed by the window's size, but the
  shader's uv runs over the picture - here (a narrow picture, 1225 of 1920 pixels) a stripe every 1.57 pixels, beating
  into broad vertical bands of colour. Now the picture's own size on the screen (view x the logical scale): sky spread
  across the width 15 / 14 / 23 -> 0 / 0 / 0. Every game whose picture is narrower than its window had it, faintly.
- To do: the owner's look and pad test.

## Native Sheep in Space (C64) (2026-12-10)
- Matches VICE PAL in shots (title, options, play). Display: the raster IRQ (p80D2 -> j83D0) runs four bands a frame at
  lines $41 / $70 / $B1 / $E9 (f83C8): $41 and $B1 set $D016's fine X to a21 (the ceiling, rows 2-5, and the ground,
  rows 19-22), $70 / $E9 set it to 0; sprites 4-7 are reused in the first three bands (sets f443C/a4440,
  a4460/a4468, f4448/a444C: X in 2-pixel units, s834D), sprites 0-3 written at $E9 for the next frame (a4460..);
  at $E9 the scroll steps a21 by a24 (0-7 px a frame; a23 = 1 left) and past a cell copies rows 2-5 / 19-22 a cell
  (s8485 / s855B - this copy can run on to line ~46 of the next frame). Main loop j865A (five JSRs with dividers),
  flat out; the IRQs take ~63% of the CPU in play.
- c64lite: sprites reused down the screen now count their DMA line by line (SpriteDmaCycles from each line's
  registers with SetSpriteLines; it counted the frame-start registers - one use of each sprite). This took Sheep in
  Space's main loop from ~11% fast to ~2% (by its per-pass counters a3D /9 and a4C06 /32 in the same scripted play:
  VICE 6.90 a frame, native 7.06; it was 8.08). Mama Llama, Batalyx and Iridis Alpha (the other sprite-lines games,
  none on a pass clock: their logic is in the IRQs, a tick a frame) - after 3000 frames of the same scripted play the
  old and new counts leave 8-15 RAM bytes different (their main loops' own counters): their pace is as it was.
- Settings: sprite lines and the row latch on (the $E9 copy moves the rows after they're shown); a pass clock at
  j865A, 725 cycles a pass (the unpaced mean, evenly: 6.75 a frame against 6.77 by the pass log); Start = F7.
- Pad: on the opening screen A is F7 too (it says nothing, but the options screen says PRESS FIRE); on the options
  screen X / Y / B = F1 / F3 / F5, each press once (released when $05DE / $062E / $067E changes), and the rows
  rewritten "X OR F1..PLAYERS IN GAME", "Y OR F3..PLANETBUSTER CHARGE", "B OR F5..GAME ENTRY LEVEL" (its font's dot
  is $1C; "/" is the ceiling's tile) - both versions, the game's own row colours kept (VICE's too).
- sis_view (smooth look): sampled at b8414 ($8414, the $E9 IRQ's start; at b8449 the copy's run-over filed samples
  under the wrong picture): each band's sprite registers as c64lite's sprite lines had them this frame (lines $4C /
  $7B / $BC), a glide track per sprite and band (4 + 4 x 3), RMC's Step (a step seen in picture P glides from P - 1
  over the frames since its last, 1-2); drawn 4 x finer through a new c64lite::SetSpriteFineOffset (RenderScreenFine
  with sprite lines: each showing's fractional offset, asked when it starts). The scroll: a21 as the picture showed
  it plus the last frame's step (a23 / a24), glided, the ceiling's and ground's lines shifted by SetFineRowShift.
  Measured at 5 pictures a frame: the ground at full speed (7 px a frame) 5, 6, 5, 6, 6 fine pixels a picture (was
  28 every 5th); an enemy 3-4 (4 px frames), 5 (6 px frames), 9-10 (12 px) - its uneven 4 / 6 / 12 steps and its
  one-frame vanish every 6 frames are the game's (the original look shows the same). At whole frames the picture is
  the original look's exactly; 9000 frames of scripted play with run-ahead: no faults.
- Owner 2026-12-10: the enemies' uneven steps evened (StepEven): each sprite's steps glide at the speed they've lately
  averaged (per-frame distance, 0.7 / 0.3), from where it shows, over at least a frame and at most 2.5; a step after a
  stop of more than 2.5 frames (the sheep let go) glides over one frame, as before; a sprite the game blinks off for a
  frame or two keeps its track (it carries on from where it shows). The enemy that went 4 / 6 / 12 px a frame: 3-6 fine
  pixels a picture, changing gently (was 3-4, 5, 9-10), across its blinks too. Sprites now show up to a couple of
  pixels behind the game, so at whole frames the picture is no longer exactly the original look's. 9000 frames of
  scripted play with run-ahead: no faults.
- Owner 2026-12-13 (level 2's fast enemies "not very smooth"): many showings of sprite 7 were drawn with no glide
  at all - the game's own 6 / 8 px a frame. s834D (a band's sprite X / Y) builds the $D010 bit with Y + 1 ROLs, and
  for sprite 7 the bit falls out (mask 0): its X's top bit is never written there and changes part-way through a
  band, so read at the band's sample line ($7B ...) it was often the band before's (a parked 480), the track's X 256
  over the showing's and FineOffset refused it. Now a band sprite's X is read at its showing's first line (y + 1):
  7000 frames of scripted level 2 play (entry level 2, every frame drawn), on-screen showings refused 297 -> 11 (the
  sheep's respawns: its track too far off). That enemy in pictures (5 a frame, 4 x): 0.75-1.5 px a picture as it
  slows (its left edge moves with its animation frames; its one-frame blinks are the game's). The fastest one (~12.5
  px a frame, steps of 10-18) was already gliding: 2.25-2.75 px a picture. 9000 frames with run-ahead: no faults.
  Tests: retro8 --picdump=F0:F1:N:\\.\NUL draws every picture headless without writing them.

- Owner 2026-12-10: Metagalactic Llamas added - C64/metagalacticllamas-c64.prg (the T64's program as is), versions
  metagalactic_llamas_c64 (VICE) and metagalactic_llamas_c64_native (c64lite, plain view, port 2), its tile after
  Sheep in Space. The pad's Start holds F5 for it (StartKey: its title's F1 is the start level, F5 one player).
  Both versions start on Start and play. The native's full treatment is to do.

## Native Metagalactic Llamas (C64) (2026-12-10)
- No disassembly existed for the C64 game (mwenge's metallama is the VIC-20 one): ours is disasm/metagalacticllamas_c64.asm
  (tools/trace_dis.py over a RAM dump at frame 3000 and a PC profile of frames 10-3990 of scripted play, $4000-$6000,
  extra entries $5CBD (IRQ) and $5944 (NMI); not in git, as the other listings).
- A VIC-20 port: the game writes its sound to the VIC-20's registers ($900A-$900E, plain RAM here) and the IRQ (p5CBD,
  once a frame at raster line 0) turns them into SID writes; the play field is characters, eight sprites over it.
  The IRQ also moves sprites 3-7 (s5D68): per sprite an X countdown $1010+X (reload $1020+X) and a Y one $1018+X
  ($1028+X); at zero X steps a unit (2 pixels: $1000+X, ASL; direction $1030+X), Y a line ($1008+X, $1038+X) - every
  2-5 frames. Sprites 0-2 (the llama, its shots) are written by the main loop (j4863: sprite $32 at $36 / $35).
- Main loop j4756 ($4756: s476B, j5064's check, s48D3, s4AA9, s4E73, the short delay s48C0), flat out; the IRQ ~4% of
  the CPU. Counters $14 (/56), $1A, $20 (/16), $1B (/$27). Death: j5212 waits on $1A40 (the IRQ's flash).
- Pace: by $14 in the same scripted play VICE 21.44 passes a frame, native 21.74 (1.4% fast). Pass clock at $4756,
  787 cycles: 21.38.
- mll_view (smooth look): the sprite registers sampled at each frame's end (c64lite's observer with no sync address,
  its frame observer), a glide track per sprite and axis; an IRQ sprite's step glides over its own period (the
  reload: even), a main-loop sprite's over its steps' recent average gap (1-4 frames); 4 x finer (RenderScreenFine).
  At 5 pictures a frame: a saucer (2 px every 3 frames) 0 / 1 fine pixels a picture alternately (was 8 every 15th
  picture), the llama ~0.7 a picture (was 2 px every 2-3 frames). The glides start a frame before their step's picture,
  so a thing shows up to its period behind the game (run-ahead covers the llama). 9000 frames of scripted play: no
  faults. The characters stepped as the game draws them (the spiders and weevils glide since 2026-12-28, below; the shots still do).
- The title's scrollers (rows 10-14: the high scores, the message) take $D016's fine X = $55 from the IRQ at line $82;
  the IRQ at $AA steps $55 and at a wrap moves those rows a cell (j5F2F) - just after they're shown: drawn from the
  frame's end, every 8th frame they jumped 8 pixels (the original look too; owner 2026-12-10 saw it). Row latch on
  (as Sheep in Space): 1 pixel a frame through every wrap.
- Pad: on the title fire did nothing - A = F5 (one player, as Start), X = F1 (the start level), Y = F7 (two players);
  row 16 gets "X OR " before "F1:START AT LEVEL 01" (the level's digits stay put), row 18 becomes
  "A OR F5:1 PLAYER     Y OR F7:2 PLAYERS" (its font: space $00, letters $20 + n, digits $10 + n, ":" $1A) - both
  versions. The high score's name: on the stick too since (below).

- THE SPIDERS AND WEEVILS GLIDE (2026-12-28, GitHub #21): they are characters, 18 slots stepped by s4AA9 (mll_view.cpp's
  head has the states). Read at the main loop's top; each step a glide over the ticks to the next, centred: within a pixel of
  the game's place 98% of the time (2 falling). In play a spider ~0.45 pixels a picture, a falling one ~0.7, a weevil 0.2-0.3;
  no blinks in 4 x 9000 frames. c64lite::SetFrameObserver: the sprites' call at a frame's end beside the main loop's.
- SHOTS PAST A SPIDER'S CORNER (owner 2026-12-28: one "appeared to go through the spider and not hit it"): a shot steps a cell
  diagonally and hits what is in the cell it lands on. In four scripted games no shot was ever lost inside a spider's cells,
  but about one passed a corner for every four hits, 2-5 pixels from its picture. Those at the picture's own half of the
  cells (2-3 pixels) are hits now: games8::BugFixes, a 61-byte routine at $03A0 off $4A9E, the game's own s4CF7 doing the
  hit. After: none under 4 pixels. The enhanced version alone; setting bug_fixes off puts the original's code back.
- High-score name on the pad (2026-12-10, both versions): the entry (s_57B0 / j_5820) keeps the name at $1100
  (screen codes = ASCII - $20, $0E the dots), the next slot in $57, and reads the KERNAL's GETIN ($20-$5A, DEL, RETURN
  ends; 20 at most; the game's own TIME countdown). MllNameStick puts keys in the KERNAL buffer ($0277, count $C6):
  stick up / down = DEL + the next / previous letter (A-Z, 0-9, space), right = the letter again in the next slot, left
  = DEL, A or Start = RETURN (a fire held from the game waits for its release); a push once, held a menu's repeat
  (14, then every 6). Row 10's "PLEASE TYPE YOUR NAME <MAX 20>" (column 5) becomes "STICK SPELLS IT  A ENDS IT"
  (column 7). The keyboard still types. Tested (high scores poked to 0): up, up, right, down, right, left, A -> "BA" in
  the table, native and VICE.

## Native Batalyx (C64) (2026-12-06)
- Row batalyx_c64_native: port 2, PAL only (decode sheet B1: AMC II / Iridis Base / Cippy's IRQ chains overrun an
  NTSC frame - half speed and flicker). The packed file runs natively (its decruncher, then LaunchBatalyx).
- The title and all six sub-games (keys 1-6) come up as in VICE PAL. Logic ticks match: in AMC II and Iridis Base the
  zero-page counters $D0 / $D1 change exactly as often as VICE's over 600 frames (the foreground loops' counters
  don't - they only poll keys; Iridis's $17 runs 1.46x as often natively: the CPU left to the foreground differs).
- No pass clock: every sub-game is a tick a frame in its raster IRQs (decode sheet: keep the IRQs' real time).
- Bug fixes (new: games8::NativeFixes, applied each frame by retro8 while Enhanced and setting bug_fixes = on; put
  back when off): B2 Syncro II's sAA8D `LDA #$0F / STA $40D9` ($AAAA) -> NOPs ('5' in Syncro no longer relaunches it);
  B4 RAM $FFFA/B 00 00 -> $4CE9 (RESTORE during the title's poster swap no longer jumps to $0000). B3 (Iridis Base's
  message waits ignore keys for up to a few seconds): fixed 2026-12-13 (owner) - see below.
- B3 fixed (2026-12-13, games8 BugFixes): Iridis Base's waits $43DA ("STAND BY FOR SEQUENCE TRACE", ~215 frames) and
  $4408 (the sequence's end, ~155) spin on $5028 without CheckSubGameSelection $4B69. Any key clears the message
  (s5029, in the IRQ) so a tap in the STAND BY wait got through, but a tap in the $4408 wait cleared that message
  and the game put up STAND BY straight away - the tap lost; and the game timer's end (a4CE8) waited for both. Stub
  at $AA03 (Syncro II's sAA00 past its BNE, never taken: sA326 returns only through CPX #$08 / BNE / RTS, Z set):
  JSR $4B69 / LDA $5028 / RTS; each wait's LDA $5028 -> JSR $AA03. Tested native (fixes on / off): a 1-frame tap of
  2 at frame 2150 in the $4408 wait (enter with 3, fire, no answers: the sequence fails at ~2073) -> AMC II at once /
  never; a4CE8 poked at 2300 in the STAND BY wait -> the game over within 5 frames / after the message (~2443). VICE:
  the bytes patched / restored. A 12000-frame run switching sub-games with LB: no faults.
- Iridis Base's stick (owner 2026-12-13: diagonals not picked up): s5254 checks $DC00 & $1F against the vector (8
  directions, fire as the middle box asks) at each count - the exact bits. Enhanced's stick (stick::Speeds + Pulse:
  curve 3, each axis pulsed by its share) gave a part push mostly nothing: held 56 frames (the stored stick $10),
  45 deg at 70% up+right 16 / none 40; 35 deg at 70% none 30, right 14, up 10, up+right 2; 30 deg at 75% none 24,
  right 20, up 8, up+right 4; up at 60% none 48. Now games8::StickEightWay (Batalyx with $40D9 = 2, both versions,
  Enhanced) -> stick::EightWay (new): on past 0.45 (off under 0.32), the angle's 8 sectors with diagonals 50 deg wide,
  8 deg stickiness - all six pushes their exact direction every frame (native and VICE). The d-pad as before; the
  other sub-games keep the pulsed stick.
- Hallucin-O-Bomblets' stick (owner 2026-12-13: "too many diagonals when trying to go horizontal"): the droid fires
  the way the stick leans and is thrust the other way, so the pulsed stick's odd frame of the small axis was a
  diagonal shot. StickEightWay now returns the diagonals' width (0 = not this screen): Iridis Base and Syncro II 50,
  Hallucin-O-Bomblets ($40D9 = 0) 40 (axes 50: straight within 25 deg). Input log, 90 frames held at 0.9 (the old
  stick as AMC II still has it -> now): 10 deg off right R 70 / UR 12 / U 1 / none 7 -> R 90; 20 deg R 58 / UR 24 /
  U 8 -> R 90; 30 deg UR 42 / R 40 -> UR 90; 55 deg UR 51 / U 31 -> UR 90. VICE the same.
- Syncro II's strobe as a throb (owner 2026-12-13: "intense strobe flashes ... turn those into a throb"): when a sphere
  is halted (sA6E7 -> sA8BC) sA88C paints border + background colour aA8BB for one frame, then black for aA8B9 (2-9)
  frames, aA8B8 (9-40) times - measured (aA8B9 = 5, 30 times): full-screen red one frame in six, about 8 Hz.
  games8::EnhancedPatches (new: native, applied while the smooth look is drawn - Enhanced + look = smooth - and put
  back otherwise): $A8A5 LDA aA8BB -> LDA #$00 / NOP, the game's timing kept, the screen black. bx_view DrawThrob:
  while aA8B8 runs, the picture's black pixels glow aA8BB's colour in a 40-frame (1.25 Hz) cosine pulse, capped at 35%,
  in over 6 frames and out over 20 (border red peak 36 of the flash's 104; never a frame over 50). Look = original
  and VICE: the game's strobe as it is.
- Syncro II's cursor clicks (owner 2026-12-13: "very fast ... add some clickiness"): sA405 reads $DC00 every 3 ticks
  and moves the brackets a square per direction held: 16-17 squares a second. retro8 SyncroCursor ($40D9 = 4,
  Enhanced, native and VICE; run-ahead's frames the same): without fire a push is a 3-frame pulse (exactly one read:
  one square), held it repeats after 15 frames then every 9 (5.6 a second); with fire the stick goes through as it
  is (the spin); after fire the stick must rest before the cursor moves (no stray step). The stick is the 8-way one
  (StickEightWay also for $40D9 = 4). Measured: taps one square each; held right 0,1 (15 frames),2,3... every 9;
  fire + right 30 frames then held: no move till a fresh push. 6000 frames of stick, fire and switches: no faults.
- bx_view: Syncro II's spheres (sprite n = sphere n; X = fA58D in 2-px units, moved every 2nd tick by fA5D8; the
  registers written at line $F0 for the next frame) glide: tracked at IncrementAndUpdateRaster $4246 - inside the IRQ:
  c64lite::SetObserverInIrq (new; the observer had skipped IRQ code) - from the registers just written, a step 2 frames;
  drawn at the glided X less the X the frame's line 100 had (c64lite::SpriteRegAt, new). Sphere 1's left edge: original
  0,-6,0,-6; smooth -3,-3,-3,-3. Selected sub-game $40D9 counts from 0 (Syncro = 4).
- Everything else in Batalyx moves every tick already; AMC II's ship Y (4 px on 2 ticks of 3) left as is for now.
- Sub-game switcher on the pad (2026-12-10, owner's design; both versions, Enhanced or not): held RB pauses (frames
  not run) and shows src/radial.cpp's ring of the six names (a quarter of the screen high, upper right of the middle,
  over the picture pixel-crunched - 6-pixel blocks, dimmed); the left stick / d-pad points, letting go of RB types
  that key 1-6 (until $40D9 changes or 40 frames). LB = the next sub-game. RB / LB are not fire in Batalyx. Screen from
  the raster chain's first handler ($410A/$4116 index 0): title $C055, sub-games $AB82 $6196 $4413 $08F4 $A342
  $78C5; anything else (loading, game over) - off. No F7 on the pad (owner: quit from our menu). Tested headless
  (--padbtn rb, new) native and VICE: title -> AMC II, LB -> Iridis, RB unpushed = no change, picks to Cippy and
  Psychedelia.
- Title and Psychedelia buttons (2026-12-10, both versions; PadKey through CurrentScreenPad, BxTexts rewrites the
  lines): title X = F1 the level (watch $C003), Y = F3 the strobe ($412F); rows 8 / 10 / 12 now read "RB OR KEYS 1-6
  ...", "X OR F1 FOR LEVEL:", "Y OR F3 FOR STROB..." (from column 2; the game's level digit and ON / OFF stay put).
  Psychedelia: X = S symmetry, Y = C cursor speed, B = F1 colour (it ignores a held key: 6-frame taps); row 20 "KLINGE
  MODE  X OR S  Y OR C  B OR F1". X / Y (and B in Psychedelia) not fire there. Tested both versions: a 40-frame hold
  = one step each (level 1 -> 2, strobe ON -> OFF, symmetry one on, cursor speed 2 -> 3, colour 11 -> 12).
- In-between pictures for every sub-game (2026-12-10, bx_view, rewritten from a table kCfg): sampled at the start of
  each sub-game's logic handler, in the IRQ (HB $AB82, AMC II $61ED, Iridis $454A, Cippy $0920, Syncro $A342) - the
  sprites as the lines above it showed them (those starting lower - AMC's scanner below $BC, Iridis below $C0, Cippy
  below $C4 - are the next frame's already: left), and the scroll's place as shown. Drawn 4 x finer.
  - Sprites: a step seen in picture P glides from P - 1 over the frames since that sprite's last step (1, or 2 for
    Syncro's spheres' X). AMC's ship and Syncro's cursor queue their steps (StepQueue: each over the gap the steps
    average, after the last one; seeded with the usual gap - 1.5 / 3 - after a stop, a lone tap over a frame).
  - AMC II's horizon (up to ~45 pixels a frame - the decode sheet's "hardware-smooth" was wrong at 50 Hz): a 40-column
    ring f9660 + $28 per row (screen column c = ring (c - a60DD) mod 40; place 8 x a60DD + a6217), drawn at the glided
    place through c64lite's text-row hook plus the fine row shift for the fraction.
  - Iridis Base's landscape (a pixel every 2 frames: place a0E - 8 x a0D) and Cippy's corridor (up to 7 a frame:
    a09FD - 8 x (16 x a0CF8 + a0CF7)): the rows as shown, moved by the glided place less the shown one (under 8
    pixels: the gap is under the 38-column border). Cippy's ceiling colours cycle frame to frame (the game's).
  - Syncro II's cursor (character $42 brackets at columns 4c + 3 / + 7, rows 4r .. + 2): hidden in the picture,
    drawn at the glided square in the `under` hook (machine pixels, before the sprites - whole pixels).
  Measured at 5 pictures a frame: AMC horizon 38-40 fine px every picture at full speed; ship climb 0.5-0.75; Cippy's
  corridor 5-6 fine px a picture, each in-between picture an exact shift of its frame's; Syncro cursor held 2.7 px a
  picture (it jumped 32 every 3 frames). Frame-end pictures = the original look in all six (3 moments each; Iridis can
  be half a pixel behind where its 2-frame step glides). A 12000-frame run switching sub-game 17 times, run-ahead on:
  no faults. Psychedelia: painted cell by cell - as drawn.
- Row latch now on for Batalyx: AMC II's $BC handler copies the horizon's rows at the new offset after they're shown -
  the original look drew next frame's characters at this frame's fine X (a frame ahead). (Iridis Base's landscape copy
  in its $C0 handler is after its rows too.) All six sub-games checked by eye in the smooth look.
- Owner 2026-12-13, AMC II:
  - "All the camels on the same space of the scanner": the game's. s6506 places a camel at ~((world hi << 4) | (lo
    >> 4)) - a scanner pixel for 16 world units (32 screen pixels) - and the three walk as a convoy: 3-15 scanner
    pixels apart, their expanded sprites overlapping. Native = VICE exactly (camel world X f6455 / f6458 and scanner
    X f64F8 the same at the same moments); the smooth look's scanner = the original look's (below $BC: not glided).
  - Ship "not completely smooth": its X (4 px every tick while it turns) and Y (4 px on 2 ticks of 3) shared one
    StepQueue, so X's every-tick steps set the gaps (1) and Y went 0.8, 0.8, 0 px a picture in a diagonal; straight
    up / down it wobbled 0.50 / 0.58. Now the ship's Y is its own track (Game::ship_y): each step queued over a fixed
    1.5 frames (the first after a stop over 2 - over 1 the queue ran dry half a frame when the next step came 2 ticks
    later), and X glides tick by tick (Step; after a stop over 1 frame, not 2: it was 0.4, 1.2, 0.8). Measured at 5
    pictures a frame, run-ahead off: diagonal X 0.80 / Y 0.53 every picture, climbs 0.53, starts 0.40 then 0.53, X
    starts 0.80 at once. With run-ahead a new stick direction eases in from ~1.56 px a picture (its correction). A
    12000-frame run with run-ahead, switching sub-game 14 times, flying and firing: no faults.

## Native Iridis Alpha (C64) (2026-12-06)
- Rows: iridis_alpha_c64 (VICE) and iridis_alpha_c64_native (c64lite, port 2), both PAL only. Image: C64/iridisalpha-
  c64.prg = mwenge's orig/iridisalpha.prg - a 1995 tape CRACK (DeadBeat/The Sharks intro; decode sheet 1): fine for
  the work, NOT for shipping (clean originals only) - a clean tape image is still to find.
- Native follows VICE PAL: the crack's intro, fire -> title, fire -> play (the planets, the star field's bands, the
  lower planet mirrored, the HUD). The KERNAL jiffy clock ($A2) steps exactly as VICE's: one frame IRQ a frame. No pass
  clock (frame-locked by raster IRQs; decode sheet: keep the IRQs' real time).
- The bonus-stage crash (decode sheet 8): RAM $BFFF BD (lost in mastering) -> A2, as a NativeFixes entry matched on
  $BFF9-$C005 (never the packed data); under Enhanced / bug_fixes. CHECKED IN PLAY: --poke=1600:5509:1
  (bonusPhaseEarned) in play -> "STAND BY TO ENTER BONUS PHASE", the bonus phase; no input -> 8 wall hits by frame
  2609 -> "SORRY!! NO BONUS!!": fixed, seven rows of licker ships, then back to the game by frame 3000; bug_fixes=off,
  one row, then the machine stops dead (no CPU work at all after: a jam opcode) - the legendary crash.
- ia_view (smoothing pass 2, 2026-12-06): ONE timeline for everything. The frame work ends at $6C6B either ~0.1 into a
  machine frame or ~0.9 (short work, e.g. attract) - either way it shows in the NEXT picture: each sample is filed under
  picture floor(clock + 0.5) + 1, its glides start at that picture's frame - 1, and the view draws the moment
  clock (= N - 1 + alpha: between pictures N - 1 and N; at alpha 1 exactly the game's picture N). Glides are read at
  clock - 1e-6 (glide::PosAt exactly at a glide's start returns its END: the next picture's place - a sawtooth).
  - Planets (the big one: 11-25 px a frame at 50 Hz, a 60 Hz display showed every 5th frame twice): U = 8 * texture
    index - fine (texture rings $8000 + layer * $400, 984 cells; one pointer for both planets). Upper row 7 + k = layer k,
    cell i at x = 8i - U; lower row 15 - k = layer k mirrored (cell X = index ptr + 39 - X, | $C0, fine 7 - f). The rows
    are redrawn from the textures at U between the two pictures (c64lite::SetTextRowFn, new: a view's row at its own
    fine X with cells -1..40), only when the row's $D016 matches the newest picture's scroll (title, bonus: untouched).
  - Ships / bullets (sprites 1-6; upper tables X $67C7+i, MSB $67E1+i bit i, Y $67FB+i; lower $67CF+i, $67E9+i, $6803+i):
    tracked by their place on the planet (X + U upper, X - U lower) - the world-locked part moves with the planet
    exactly, their own steps glide (a jump of > 40 px is placed). A showing is matched by sprite and its Y register.
  - Gilby: Y $760C (upper showing), $107 - Y (lower, mirrored, when the lower planet is on); glides over 1-2 frames.
  - Star bands: as before (each band's X, Y register names the band), now on the same timeline (was a frame behind).
  - Checked: shots (alpha 1) equal look=original's picture but the star streaks (ia_cmp.py); --picdump 5 / frame: upper
    planet -4/-5 px every picture (original: 0,0,0,0,-22), ships 1-3 px steps with no hitch at frame boundaries, gilby
    take-off 63 -> 51 and descent to 111 in even 0.5 px steps (4 / frame), same with run-ahead 2.
- c64lite ROW LATCH now on for Iridis Alpha (accuracy fix, both looks): its frame work rewrites the planet rows from line
  ~181, after they're shown, so the picture (screen RAM at the frame's end) had the NEXT frame's characters at THIS
  frame's fine scroll - the landscape jittered a cell. With the latch, the rows are as the raster fetched them.
- Test start: native fire is button b (a = the attract demo only); --press=400:b:30 starts a game (level 0), play by ~600.
- Second bug fix (iatheory bugs.tex "Reappearing Enemies"; owner OK'd 2026-12-06): a new game never reset the active
  wave pointers ($4871-$4884: activeShipsWaveDataLo/HiPtrArray, label = *-2), so the last game's waves (licker ships)
  came back in the next game's first wave. BugFixes: the new game's JMP PrepareToLaunchIridisAlpha ($407E) -> a
  routine at $4E21 that copies the 20 bytes as loaded back, then jumps on (the book's own fix loops X 0-15 from
  the *-2 labels: writes past both tables - not used). $4E21-$4E72 = UpdateAttackShipDataForNewShip's dead part
  (byte 10 is 0 in all 173 wave records - checked; no stores into it); its byte-10 test ($4E1B) -> JMP $4E73.
  CHECKED: planet2Level7Data ($1968) planted in the tables on the title, fire: on -> level 1's pointers once the game
  starts; off -> still $1968 (VICE frame 2000, native frame 1200; scratch test ia_waves.py, logs\ia_waves). The
  book's third item ("A Sort of Cheat": F1 twice in attract mode plays the random level) is kept as is.
- Pad keys (2026-12-13; CurrentScreenPad, the screen by the frame IRQ $0314): title $08EE X = Space (easy / hard,
  difficultySelected $4001 - HARD: the landscape's scenery kills, difficultySetting at $6431's check); game $6B52
  Y = Space (the progress chart, progressDisplaySelected $60EF; fire leaves it); Made in France $41E0 LB / RB = N / M
  (the deflectors - the real keys place $4D / $4E; mwenge's comments have them swapped), Y = Space (snake speed).
  Start is F1 already (pause in / out: pauseModeSelected $40D0). Q (quit) not on the pad: our menu. Checked
  headless: X flips $4001 both ways; Y -> $60EF 1, fire -> 0; F1 -> IRQ $41E0, LB / RB -> one deflector each, F1 ->
  back to $6B52.
- Energy warning (owner 2026-12-13: "a red pulse perhaps when the ship is within 10% of death"; setting
  ia_energy_warning, ENHANCED menu, default on; native smooth look): the bars (InitializeEnergyBars) are
  currEnergyTop $53B4 / currEnergyBottom $53B5 = the last cell's index on rows 22 / 23 from column 3 ($0773 / $079B),
  its character $80 full .. $87 an eighth: E = 8 * index + 8 - (char - $80), 1-64 (one less: depleted, one more:
  overload). The flying gilby by setToZeroIfOnUpperPlanet $4F57 (found: the byte after two RTS, 8 references). In
  danger at E <= 6 or >= 59; only in play (IRQ $6B52; not attractModeCountdown $7EE1, progress $60EF, gilbyHasJustDied
  $40D2, levelRestartInProgress $59B9). ia_view DrawWarning: the border (and 10 px into the picture, fading) tinted red
  in a cosine pulse, period 30 frames at the zone's edge down to 12 one step from death, peak 0.45-0.85; in over 4
  frames, out over 12. Measured (border pixel's red, every 3rd frame): untouched E 30 - none; poked E 5 (drained to
  3) - peaks 145, 182, 178 every ~24 frames; E 64 (to 62) - 216 every 12, then slower; setting off - none.
- Was "not done", now done (smoothing pass 2, above): the gilby's landing / take-off Y, the ships' own steps, the
  50 Hz -> 60 Hz judder of the planet scroll (decode sheet 5). Still per-frame only: the bonus phase's vertical scroll
  (smooth at 50 Hz; on a 60 Hz display it would want the same in-between treatment).

## Owner decisions after batch 2 (2026-12-06)
- Iridis Alpha ships as the crack (owner: "like ancient roman graffiti at this point"): no tape hunt.
- Bug fixes for everyone: games8::NativeFixes -> BugFixes, per GAME (every version, native or VICE), applied each frame
  by retro8's ApplyBugFixes into the native RAM or VICE's (lr::SystemRam, 64K) - setting bug_fixes alone (on by
  default), Enhanced no longer matters. Checked: Iridis Alpha's lost bonus phase back to the game with the fix in VICE
  and native, Enhanced on and off; bug_fixes=off: VICE crashes to READY., native stops dead. Batalyx's bytes in VICE
  RAM fixed with Enhanced off. --poke now writes VICE's RAM too (tests).
- Video = auto (new default; menu "Auto (PAL 50 Hz)" / "Auto (NTSC 60 Hz)"): the slower standard per game
  (games8::SlowerOnPal: the C64 games PAL, VIC-20 NTSC). Measured: Laser Zone VIC-20 ~58 passes a frame NTSC (3470 a
  second) / ~75 PAL (3760): PAL 8% faster (its 1.108 MHz CPU, no VIC cycle stealing). C64: PAL leaves ~935k CPU
  cycles a second against NTSC's ~963k after bad lines (3% slower flat out; per-frame work 17% slower); AMC's mountain
  steps a second at full speed: VICE NTSC 11.95 / PAL 11.50, native 12.75 / 12.05. The five C64 games that were NTSC
  (Laser Zone, Hellgate, AMC, Hover Bovver, Ancipital) checked on PAL, VICE and native: all play.
- To look at: AMC native's mountains ran ~6% faster than VICE's in that 20 s of full-speed flight (the even pace is
  the average pace, VICE's slows when busy) - the pass clock was set to the average passes a frame in random play.
- NB the byte-change rate script (rate.py style: zero-page bytes' changes per frame) misleads when a counter wraps
  or the game sits in a pause: count a known counter in play instead.

## Deflex and Hover Bovver 2 (PC, 2000) - pcvm, our ptc.dll (2026-12-08)
- Owner 2026-12-08: they SHIP (CLAUDE.md). Both are Pocket PC games on Llamasoft's thin "Llamasoft Virtual Machine"
  (splash: "PocketPC version 0.9"; the exe's own window class "easyce" = the EasyCE library), the same layer in both.
  The originals still run on Windows 11, in a 480x640 window (DirectDraw, OpenPTC 1.0's ptc.dll + Hermes).
- Traced (a logging proxy ptc.dll forwarding to the real one, by ordinal): one console opened 480x640 16-bit (565)
  with option "Windowed output" (Hover Bovver 2 also "disable key buffering"), title "Llamasoft Virtual Machine"; one
  240x320 surface, each frame lock / unlock / copy to the console / update. Nothing else of PTC's is called (the exe
  imports ~100 ordinals: the C++ wrapper's inline methods). Input never goes through PTC:
  - GetAsyncKeyState: VK 1 / 2 (mouse buttons = the stylus; Deflex: left / right deflector), arrows (held), Space,
    End, Home, Insert, Tab (edge flags: the Pocket PC's hardware buttons). Hover Bovver 2: Space = dog (readme), End
    = quit a game; its "Set up controls" screen waits for any of the five and shows a code that is never set on PC
    (0x433734 only cleared) - cosmetic, it can't trap anyone.
  - The stylus position: GetCursorPos - GetWindowRect(console window) (y - 26: the caption), then x * 240 /
    GetClientRect width (0x4093A6 Deflex). Hooked so the game sees our pointer in its 480x640 space.
  - Frames: mark = GetTickCount at the frame's start (Deflex 0x402D97), then spin on another call site (0x402DB2)
    until 30 whole ms have passed (cmp eax,1Eh) - 33.3 fps meant; Windows' 15.6 ms tick gave ~32.
  - Its own window (CreateWindowExA "easyce" 240x320 WS_VISIBLE at 0,0) is the Pocket PC template's; the game uses
    the console's window after (0x40144D).
  - Sound: PlaySoundA / sndPlaySoundA (one at a time, as it was).
- pcvm (src/pcvm/pcvm.cpp, tools/build_pcvm.bat -> build\pcvm\ptc.dll, 32-bit cl as the Revolution helper): the C API
  on the original's ORDINALS (src/pcvm/ptc_ordinals.txt = its export table; tools/gen_ptc_def.py makes ptc.def +
  ptc_stubs.inc: what pcvm.cpp doesn't define returns 0). Window: ours, borderless fullscreen (F11 / Alt+Enter),
  Direct2D: the picture fitted to the height (aspect kept, never stretched), sharp (nearest to the next whole
  multiple, then linear down) or whole multiples only. A render thread draws every refresh (vsync) - presenting in
  the game's thread added the vsync wait to its 30 ms frame (32.2 fps measured); the thread also polls the pad
  (XInput), so the crosshair moves at the display's rate.
- Hooks (the exe's IAT, in DllMain): GetAsyncKeyState (pad + script + the real keyboard / mouse only while our window
  is in front; mouse buttons only over the picture), GetCursorPos / GetWindowRect / GetClientRect (our pointer),
  CreateWindowExA / ShowWindow / UpdateWindow (the easyce window never shown), GetTickCount (QPC; the spin's call
  site learnt by return address, the mark = any other site; the spin naps 0.5 ms until mark + 28.75 ms, then answers
  at once), PlaySoundA / sndPlaySoundA (mute for tests). Measured: 33.33 fps both games, ~10% of a core.
- Pad defaults (pcvm.txt pad_<a|b|x|y|lb|rb|start|ls|rs|up|down|left|right|lt|rt> = key[+key], stick = arrows /
  pointer): Deflex - both sticks the pointer (crosshair drawn while the pad moved it last; the mouse's arrow hidden),
  D-pad nudges it slowly, A / LT = left deflector, B / RT = right. Hover Bovver 2 - left stick / D-pad = arrows, A =
  dog + a tap at the crosshair (its menus are tap-only; a tap in play did nothing seen), right stick = the crosshair.
  Start = End (quit a game in progress; owner 2026-12-08). Home / Insert / Tab: keyboard only.
- Deflex, owner 2026-12-14: the deflectors on A / X (side by side; was A / B), LB / RB and LT / RT too - A, LB, LT the
  left mouse button's, X, RB, RT the right's; B nothing. In a level (pcvm InPlay: its score bar's dark blue (0, 0, 66)
  at y 306, x 30 / 100 / 150 - no menu has it; the level's start screen does) there's no pointer: our crosshair isn't
  drawn and the mouse's arrow is hidden. The arrow (owner: "the mouse cursor still appears"): shown only for 2 s
  after the mouse moves, windowed or fullscreen, never in a level or while the pad points - the render thread works it
  out each refresh and posts WM_APP + 1 when it changes (Windows asks WM_SETCURSOR only on a move: a resting arrow used
  to stay up). Checked with GetCursorInfo through a run: hidden from the start, shown 0.6 s after a 5-pixel nudge,
  hidden 2 s later, hidden all through the level.
- Hover Bovver 2, owner 2026-12-14 ("hide the cursor and check the controls"): in a level (InPlay: its gauges' red
  left ends at (6, 293) / (6, 303) - the level's start screen has the labels on black) no crosshair and no arrow, as
  Deflex (not its guides). Controls as its readme (arrows = the mower, Space = the dog, End = quit a game): left stick
  / D-pad the mower, A the dog (+ a tap), Start = End, right stick the crosshair; now the LEFT stick points too on its
  menus (tap-only: player, level, "touch sheepie"), the mower again in a level; the D-pad stays the arrows everywhere
  (its "Set up controls" screen waits for one). Checked with GetCursorInfo through a run: hidden from the start and
  in the level after a nudge; a screen grab in the level: no crosshair, no guides.
- Hover Bovver 2's level end (from its code; owner's report "mowed all the lawn but it kept going" = a missed tile):
  the lawn is 30 x 36 tiles (map object 0x43f3d8 = {tiles, ?, ?, stride}; a tile's low byte under 4 = uncut grass);
  0x40f6b6 counts the grass into 0x4358a4 at a level's start, the mower's cut (tile -> 0xff11) takes one off; the level
  loop (0x41556d) ends when that count is under 1 (or every object is inactive, or 0x4408b8 is set). The level number
  is 0x4408a0 (50 levels, then "llongyfarchiadau!"); "LEVEL %d" is drawn once into a layer that stays up all level.
  Test probe in pcvm_test.txt: probe=N logs the count, the uncut tiles and timers every N frames; probe_mow=F mows the
  lawn at frame F (probe_leave=n leaves n tiles; probe_count sets the count). Checked: count = the lawn always; 3 tiles
  left keeps a level going. Guides in the black
  either side (as Deflex V's): "LB / A" over a "/", "RB / X" over a "\\" (the owner's correction from play: my first
  guess from frame shots had them the other way round), sized to the bars, none under 40 pixels. Checked in screen grabs of a run: guides in play, none on the menus.
- Launcher: Kind::Program "deflex" / "hover_bovver_2" (target = the zip, found as the 8-bit images are); PreparePcvm
  unpacks it into userdata\<id>\ (once; again when the zip is newer; hst.txt = the high scores kept), copies
  pcvm\ptc.dll over Llamasoft's, writes pcvm.txt (WritePcvmSettings: fullscreen, integer_only, pointer_speed, volume
  = master). host_menu: our Back menu over it, with a DEFLEX / HOVER BOVVER 2 section (pcvm_fullscreen, pcvm_scale,
  pcvm_pointer_speed) - pcvm.txt written on Resume and read again by pcvm when its window is back in front.
- Tests: pcvm_test.txt (read after pcvm.txt, never written by the launcher): fast = 1 (virtual clock, 1 ms a
  GetTickCount call: hundreds of frames a second), hidden = 1, mute = 1, quit = N, shots = F:file.bmp,...,
  script = file ("<frame> key <name> down|up", "<frame> tap <name>", "<frame> point <x> <y>" in 240x320, "quit").
  Not deterministic run to run (something else seeds its randomness). Taps checked: Deflex menu -> player ->
  difficulty -> level -> play; Hover Bovver 2 menu -> player -> level -> cutscene -> play (mower on arrows).

## TxK silent for a whole session, now and then (2026-12-30; core patch 0011)
- Seen once on Android, in the shared core: its tables of open files (std::map) were changed by several of the game's
  threads without a lock; the sound loader's file was lost as the trophy set opened (sceIoRead 0x80010051 in txk.log, no
  "opened port" after it) and the game never opened its sound. Now locked; 24 starts of 24 with sound. The Windows
  core was built again with it the same day (all 12 patches; the old one also lacked 0009, the jukebox's TxK music). To build
  it: `set PERL=C:\Tempest2k\third_party\strawberry\perl\bin\perl.exe`, tools\tempest\build_vita3k.bat (about 1300 steps),
  copy build_vita3k\bin\Release\vita3k_libretro.dll to third_party\tempest\cores and build\tempest. Still without it: the
  Mac's core, C:\Tempest2k.
- Windows had the bug: with four copies at once on one system folder (slow files), 6 silent starts of 36 with the old core
  (all 79 files opened, no "opened port"), 0 of 36 with the new; a folder each: 0 of 64 with either. (One shared folder also breaks
  whole starts now and then, old core or new: a fault of such a test, not of a player's one copy.)
- NOT ALL OF IT: straight after, with the new core, 2 of 4 copies on one system folder were silent again (sceNgsVoiceLockParams
  0x804A0002, the sound thread never loaded SCE_SYSMODULE_NGS) and a third read bad addresses at the same moment (thread 6, pc
  0x81000804 / 0x8100ca78): a second race at the start, its cause not found. In 16 more starts on one folder, 1 was silent; in 40 with two programs reading the
  same files, all had sound. Never seen with one copy on a folder of its own.

## Deflex and Hover Bovver 2 without Windows - src/pocketpc (2026-12-30; on Android, later Linux)
- pocketpc.exe = the same two programs on our own 386 + x87 (x86.cpp, an interpreter), the ~65 Windows calls and the
  OpenPTC ones answered in vm.cpp, SDL around it (main.cpp: pcvm's controls, plus fingers). The zip is read as it is;
  the games' hst.txt goes to userdata\<id>\ (they write it after each finished game and at their own EXIT).
- CHECKS: `python -I tools/pocketpc/check_x86.py <the two exes>` - each of the 14,951 distinct instructions in them against
  Unicorn (left over: 3 denormals its harness flushes, one FPREM1 where Unicorn's remainder is the bigger one).
  `python -I tools/pocketpc/check_games.py [--pure]` - both games played by a script with the same clock on this PC's
  own processor (pcvm: fast, tick0 - GetTickCount is what seeds their chances) and on ours: all pictures the same.
- Two loops were 90 % of the work (unoptimised builds: 30 instructions a pixel): the 32 x 32 turning backdrop and the
  sprite blitter. They run in our C++ (vm.cpp UseOurs; --pure: not): 16-19 ms a frame -> 1.5 / 3.5 on the PC.
- "In a level" = its level loop is among the callers (0x414970 Deflex, 0x4156EC Hover Bovver 2). pcvm goes by colours,
  and takes Deflex's level select (it has the score bar) for play.

## The Steam games (launcher panels, 2026-12-08)
Every Llamasoft game on Steam gets a panel after the PC games, in release order (owner 2026-12-08: bring your own;
A starts it through Steam, A on one not installed opens its store page). App IDs (the owner's Steam library):
Space Giraffe 27800, Gridrunner Revolution 27810, Minotaur Arcade Volume 1 (Gridrunner 2018) 906110, Tempest 4000
688140, Polybius 906120, Moose Life 1342740, Akka Arrh 2005680, Llamasoft: The Jeff Minter Story 2236680, I, Robot
2932910. Programs waited for (Game::steam_exe): SpaceGiraffePC, GridRunnerRev_PC, MinotaurArcade, Tempest4000
(Win10 / Win7-8), Polybius, Project-A (Akka Arrh), llamasoft (the Jeff Minter Story - our launcher's name too:
lwin::FindProcess skips our own process), Project-I (I, Robot); Moose Life unknown (not installed here: no wait).
- Helpers (owner: started HERE, not through the other collections' launchers): kSteamHelpers - the Tempest
  Collection's "Space Giraffe helper\d3d9.dll" and "Tempest 4000 helper\xinput1_4 / xinput1_3.dll" (into both Win10
  and Win7-8), the Gridrunner Collection's grrev\d3d9.dll and ma\d3d11 + opengl32.dll. HelperDir: the bundle's
  collections\<Collection>\<folder>, else the collection's play folder beside ours, else \JohnGames\<Collection>
  (development). Copied only when missing in the game's folder or OLDER there (CopyIfNewer: the other launchers -
  or their dev builds - may have put a newer one; the owner's Revolution had a newer d3d9.dll than its play folder's).
- AKKA ARRH AND I, ROBOT: OUR HELPER (2026-12-18; owner: their intro videos and warnings skipped, "one of the many
  enhancements this whole megaproject can give" - the museum's arcade uses the same): build\introskip\xinput1_4.dll
  (src/introskip, cmake/introskip.cmake), a kSteamHelpers row each - GLFW loads xinput1_4.dll by name, ours is found
  beside the program first; the pad goes straight to System32's. Their starts are their own code (TIMED screens from
  Assets\Literals\*.dds - Epilepsy_*, Atari, Atari 50, the Llamasoft logos; no video files, no switch), so
  src/intro_skip.h (the shared kit; the museum's stand-in includes it too) runs the game's CLOCK fast: its
  QueryPerformanceCounter import x12 from its load until 24 / 13.5 s of its own time after its first SwapBuffers,
  then the normal rate (the time gained kept); its sound muted meanwhile. Museum runs: Akka Arrh's title at 4 s (was
  22), I, Robot's at 2.5 (was 13). Setting skip_intros (the launcher's settings: "AKKA ARRH, I, ROBOT") ->
  introskip.txt beside the program before each start ("skip_intros = 0": as they are; no file - started from Steam
  itself - skipped). Tried first: keys posted to the window (their keyboard is DirectInput's: never seen) and the
  pad's A (skips the logos, not the warnings; one press too many starts play). Polybius left as it is (owner: "very
  short"; it times its start by no clock it imports). NOT YET SEEN started from the launcher through Steam.
- Ported from the Tempest launcher: Space Giraffe's flavour (Acid / Nuxx on Up / Down: ver_sg -> sg_helper.txt),
  Tempest 4000 under Proton (Tracks_xwma renamed away: its WAV music; a copy from elsewhere run from Win7-8).
- Settings files in the game folders (grrev_helper.txt, gr2018_launch.txt, sg_helper.txt) are written by whichever
  launcher starts the game. SeedCollectionSettings: once, ours take the other launchers' values (grrev_* / gr2018_*
  from the Gridrunner Collection's launcher_settings.txt, sg_flavour -> ver_sg from the Tempest Collection's).
- Our menu: the Gridrunner Collection's Revolution / 2018 sections, "games from outside Steam" picks for the four
  (kPickOwn / kSteamAgain + helper index); Back over Revolution / 2018 opens our menu (host_menu), as there.
- MORE LLAMASOFT: only our other collections now (tools/more_art.py; more.png's pictures spread over the panel).
- Covers: sg / t4k the Tempest Collection's art/panels, grrev / gr2018 the Gridrunner Collection's (copied); the
  rest from Steam's library capsules (make_covers.py fit; Polybius has none: its hero + store capsule).
- Tests: LAUNCHER_DRY_URL=1 llamasoft.exe --autostart=<id> --shot=x.bmp (helpers prepared, steam:// printed, no wait).
  Untested: a real start of each (owner: ask before starting a Steam game on the owner's screen), the Deck.

## The Minotaur Project, folded in (2026-12-11)
- Source: upstream touchHLE ca1de89c + 64 patches (the fork's 64 commits minus its CLAUDE.md one - upstream's
  CLAUDE.md is a link to AGENTS.md, the patch didn't apply; MPR's notes are docs/minotaur instead - plus ours, 0065:
  --userdata=DIR and --launcher-menu). After fetching, the tree equals C:\Gridios\touchHLE-src (line endings aside)
  but for that file. dynarmic needs Boost in vendor/boost (not a submodule): 1.81.0, the fork's. Build: cargo in
  build\minotaur-target (first build several minutes), the exe + dylibs + fonts to build\touchhle (NOT build\minotaur:
  on Windows that is the same name as the game folder Minotaur\, which the launcher looks for up the tree).
- Testing touchHLE from a script: send its stdout to a FILE - a pipe left unread fills and the game blocks after
  dyld's warnings (no picture, no screenshots). --screenshot-every=S writes into the current folder (build\touchhle).
- Each game: Minotaur\<name>.ipa + MPR's option line (src/minotaur/minotaur.cpp), our settings appended (volume x
  its own level - Goat Up 2 0.5 -, dead zone, tilt, Rescue's steering, look -> --plain-bars, enhancements ->
  --no-enhancements, fullscreen / --windowed, --touch-remote), --userdata=userdata\minotaur, --launcher-menu.
- Our menu over it (launcher host_menu): Resume, the game's Back (F7 posted to its window after the resume: the
  pause screen's Exit / quit on the title), Restart (applies the settings), its settings, the shared ones, Return to
  launcher. Checked by script (--autostart=mino_fiveaday --game-menu-at=14): Five A Day fullscreen with its bezel,
  the menu over it; Minotron with the phone on: the QR code of http://192.168.0.222:8765/ beside the menu and the
  game's log "on the phone, open http://192.168.0.222:8765/". Windows asks once to let touchHLE.exe on the network.
- Covers: tools/minotaur/make_icon_covers.py -> art/panels/mino_*.png, each game's own icon from its IPA (the largest
  square Icon*.png / iTunesArtwork, CgBI-decoded by tools/minotaur/cgbi.py, from MPR) on a blurred copy of itself, iOS 4
  corners, the gloss only where the game asked for it. Rescue and Super Ox Wars have 512 px artwork; the rest 114-144
  px (Gridrunner scaled by nearest neighbour: pixel art; Goat Up's icon is itself a soft CRT picture).
- The QR code: Nayuki's qrcodegen (third_party/qrcodegen, MIT); the address from a UDP socket's local end (no packet).

## Llamasoft on the Atari, folded in (2026-12-08)
- Owner: "I would like the Atari work to happen in this project. This will be the new home for everything as we fold
  it in". Copied from C:\LlamatronRecomp at its commit 215f3b6 (git archive: tracked files only): src -> src/atari,
  res -> res/atari, Tools -> tools/atari, crt-shaders -> res/atari/crt-shaders, art -> art/atari, CLAUDE.md ->
  docs/atari/ATARI.md (it has raw CR characters inside some lines: edit byte-safely), the other .md files ->
  docs/atari, licenses -> licences/ATARI-THIRD-PARTY-NOTICES.txt, third_party/virtualjaguar and miniaudio (vendored
  there too). Musashi: tools/get_third_party.sh at 313ebf1b (its submodule's commit). SDL: ours (the same 3.4.16).
- Build: cmake/atari.cmake (its CMakeLists from the Musashi part on, paths moved; the .rc files take ATARI_VERSION
  3.0.1 - its version carries on). Changed in its code: machine.cpp's include of SDL's debug font (one more ../),
  games.cpp SearchRoots also looks in <ancestor>\Atari (our game folder), main.cpp takes a plain --from-launcher
  (= ours), tools/atari/smoke_all.ps1 finds the repo two levels up and skips the 512K Camels' D-Bug disk when
  absent. Smoke test on our build: all 10 games to play at 50 a second (Defender 2 60), no crash.
- Game files: Atari\ (the release's game\ folder, copied from C:\JohnGames\LlamasoftOnTheAtari\game: the disks, the
  .jag, Trip-A-Tron\, docs\; plus d2k_art\, which build copies next to d2k.exe). Its Private\ (zips, the D-Bug
  disks, manual PDF, unpacked files) stays in C:\LlamatronRecomp for now; Atarimania's scans copied to
  art/atari/scans, the owner's CRT title captures (its logs\steamshots\own) + our frames to art/atari/captures.
- The menu (owner: "new-look settings menus to match the other games"): src/atari/blmenu.cpp / .h = src/menu.cpp /
  .h made by tools/atari/make_blmenu.py (namespace blmenu; settings through SetStore - llamatron's are numbers;
  the Buttons rows through SetBinds = its remap; an Info row kind). settings_menu.cpp UseBootleg (main: plain
  --from-launcher or =bootleg), BuildBootlegPage from its own table: Resume; GAME (volume, even out volumes, save
  slot / save / load with the slot's time); CONTROLS (rumble, button names, Buttons = the remap's functions;
  Trip-A-Tron's pad controls to read in a fold); the game's own rows; ENHANCED (remaster, run-ahead, STOCK ST /
  FALCON); PICTURE (fullscreen, exclusive fullscreen, the CRT look - per game as before - and the CRT+ / CRT++
  sliders in folds); Return to launcher. Accents per game (BootlegAccent = the launcher's panel colours). Save
  doesn't close the menu (a toast says how it went); load does. Tests: --menu-at=N --menushot=K:<bmp>, MENU_ALL=1
  (windowed; --frames doesn't count while the menu is open). Defender 2000 (d2k.exe) already had our menu's layout.
- Launcher: kAtariGames (id, program, file), panels in release order after Iridis Alpha: Andes Attack (ST),
  Trip-A-Tron, Super Gridrunner, Defender II, Photon Storm, Llamatron, Revenge of the Mutant Camels (editions 1 MB
  STE / TT Megamix: --program=REVSTE1M.TOS / REVTT.TOS), Hardcore, Llamazap, Defender 2000 (d2k.exe <jag>
  --userdata=userdata\atari\defender2000). Saves: userdata\atari (llamatron.exe's layout). MORE LLAMASOFT no longer
  lists the Atari collection.
- Covers (tools/make_covers.py): box fronts for Andes Attack, Super Gridrunner, Photon Storm (scans, fitted) and
  Defender 2000 (flattened from the boxed photo, cut above the cartridge); compose_atari for the rest - the title
  capture on top, the disk scan (or a play frame) below, on a blurred copy of the title.
- Not done: the owner's pad test; release packaging (Atari\, d2k_art); master volume from the launcher (llamatron
  keeps its own VOLUME); the old Atari repo / its GitHub (owner's call); Lightsynth's Trip-A-Tron still uses the
  Atari release.

## Attack of the Mutant Camels, Atari 8-bit (2026-12-11)
- Owner thought it was Gridrunner renamed: it isn't. mwenge's reference/attackofthemutantcamels/orig/aomc.xex (10429
  bytes, one segment $3000-$58B0, run address via $2E0, md5 ed957c78...; no crack text) - copied as
  Atari8/amc-atari8.xex. Title "YAK THE HAIRY PRESENTS LLAMASOFT'S CLASSIC BLAST", options: blasters (players),
  difficulty (FER SURE ... 4REAL COOL), "beast blasting bullet potential". Play: a jet over smoothly scrolling green
  pyramids and a striped ground, a giant camel (double-size player sprites) walking on it, a camel radar row under
  JETS / SHIELD (collisions cost shield), hyperwarp between waves. Its own code, not the C64 game's.
- Version amc_a8 (emulated, Atari800 800XL, BASIC off, video auto = PAL) on the AMC panel's Up / Down (2 of 2).
  Screenshots: logs/amc_a8/ (a8_title, a8_play2-4; aa_play2 = Andes Attack VIC-20, c64_play = AMC C64).
- PAL / NTSC (2026-12-11): its VBI handler (aomc.asm VerticalBlankInterruptHandler) scrolls the pyramids, reads the
  stick, checks collisions and moves the camel once a frame; the main loop (GamePlayLoop) runs free. Measured (pyramid
  band shift between shots 2 frames apart, frames 900-1500, stick held right): full speed 8.00 pixels a frame on
  both = 479 px/s NTSC, 399 PAL (17% slower). (The NTSC run's two slow stretches were collisions knocking the jet
  back - shield 8 -> 6.) So PAL: games8::SlowerOnPal names amc_a8. tools: scratchpad script, not kept.
- To do: its stick feel on the pad; a
  native port would need atarilite generalised beyond Gridrunner (its view is Gridrunner's).

## Mama Llama: the twin-stick droid (owner 2026-12-11)
- Owner: "keep the Llama on the left stick with up jump and down sit, then control the droid on the right stick.
  whenever we're engaging that it would be in Fire mode. We'd have to be able to fire and move separately." The start of
  "Finally playable" Mama Llama (PLAN.md), on the native version only (Enhanced on; setting ml_droid, Enhanced menu
  "KillDroid": Twin-stick (default) / Original).
- How: the game reads port 2 ($DC00) at ten fixed places (found as AD 00 DC in mwenge's rebuilt mamallama.prg - the
  same addresses as the decode sheet): $4550 fire (every 80 passes: a496A, the droid on - s4947 refuses while the
  llamas sit), $457B / $45D4 left / right (speed), $4594 jump, $45A9 / $490F sit, $531A / $5355 the zapper's up-down /
  left-right (IRQ, s5244: its velocity), $4A8A the map, $56F2 the title. c64lite::SetJoystickAt gives port 2 a second
  stick seen only by reads from listed instructions (the PC is the instruction + 3 when its operand is read). In a wave
  (a6D24 = 0) retro8's MamaTwinStick gives $4550 / $531A / $5355 the right stick (past the dead zone: fire + its
  direction, 8-way) and the rest the left stick with fire never pressed - so the llamas' jump / sit checks
  (AND #$11 / #$12, CMP #$10: "fire not held") pass while the droid flies. Fire (A) with the right stick idle: the
  original control (fire + the left stick fly the droid). The map and title: untouched.
- The droid keeps its own feel: the stick changes its velocity by 1 every few frames (keys X / C, Z / A), the
  spring back to the centre on letting go.
- Checked (wave 1, a118E poked to 2 = the game's pause so the llamas live; scratchpad ml_twin.py): right stick up-left
  -> a496A = 1, the droid to X 32 / Y 48 (the corner) and held there; meanwhile the left stick turned Mama round
  (speed 6 -> 3, direction flipped) and up jumped her (a14 = 1, f46AD 236..206) with the droid still held out - not
  possible in the original. Let go: the droid springs back. Original setting: the right stick does nothing.
  Not yet tried on a pad. (Without the pause the llamas die from ~frame 660 and their controls stop: the death,
  not ours.)

## Mama Llama: pick a square (owner 2026-12-11)
- Owner: "Direct square grid picking ... with the dpad with a cell highlight of our own. It would begin on the home
  square and the player could move it to where they want, but still need to avoid the nogo squares. Selecting it would
  then make the grid shuffle everything down to the lower right, basically the route we took in reverse." Native,
  Enhanced, setting ml_pick (Enhanced menu "Map: pick a square", default on). retro8 MamaPickStep; drawn by
  mlview::SetPick / DrawPick.
- The game's slides (s4A84): fire + left / right slides the row under the row arrow (a4A83) - right: j4B65's first
  half, cell i <- i - 1 - and fire + up / down the column under the column arrow (a4A82) (j4C21); the four grid arrays
  f7C70 / f7CD4 / f7D38 / f7D9C (index row * 10 + col) move together. After each, s4FED: cell 99's type ($7DFF & $70)
  = $50 (No Go) -> INC a4FEC (the penalties used; NOGOES ends the game). So the rule is simply "a slide that leaves a
  No Go on home costs one" (the book's two cases are both that).
- Ours: the d-pad moves a highlight (a menu's repeat, wrapping), from home each time the map comes back; stepping back
  onto the last square takes the step off the route. Drawn as a 2-pixel white box edged black, the route as white
  dots edged black. A alone: the route replayed backwards - each step's row (left / right step) or column (up / down)
  slid one the other way, which brings the picked square one step back along it. A slide: the game's arrow put on that
  row / column (its old block blanked with $68-$6B as s4B3E does; poked twice in case a pass was part-way through
  s4AE0), fire + the direction 2 frames, 4 let go; then the picked square's bytes must be in the route's previous
  square, else it's done again (up to 20 times, then the pick is dropped). Run-ahead's predicted frames see no stick
  during it (CtrlAheadButtons). The left stick still moves the arrows and A + it slides by hand; the d-pad no longer
  moves the arrows.
- What costs: a slide of row 9 or column 9 that pushes a No Go into home - so a route over a No Go on the home row /
  column drags it through home (the picked square follows behind it); one elsewhere on the route is only moved along.
- Back from a wave its No Go sits on home, and every slide that doesn't move it would cost: the free move ("rotate it
  out first") is made on arrival - home's row slid right (cell 98 comes home), or if 98 is a No Go and 89 isn't, its
  column down. Done when home's bytes change; a No Go coming home with it costs, as by hand.
- Checked (scratchpad ml_pick.py, from the title: map from ~frame 230): 3 left + 2 up, A -> cell 76's bytes
  (170, 240, 33, 36) in 99 after five slides, arrows left on column 6 / row 9. $7DFF poked to $53 before the map: on
  arrival the row slid right, the No Go to cell 90, penalties still 4. Cell 98 poked a No Go, route 2 left, A: the No
  Go through home (penalties 4 -> 5) and on to 90, the picked square home. Not yet on a pad.

## Mama Llama: the map's readout (owner 2026-12-11)
- With pick a square on: the highlighted square's details drawn by mlview (DrawReadout) right of the grid under DANGER
  - screen rows 18-21 from column 23, empty on the map - with c64lite::DrawGlyph in the map's own font (screen codes:
  A-Z 1-26, digits $30-$39: the "8" / "4" beside the device icons use them). Nothing written to the machine.
- From the grid arrays: f7D9C bits 4-6 the type - 0 Inca City (llama), 1 Egyptian City (camel), 2 Lunar Colony
  (rocket), 3 Rock City (note), 4 Inca Homeworld (planet), 5 No Go, 6 antiGenesis, 7 retroGenesis (f6D96: their
  characters $40-$5C; the initial grid's rows 0-4 are these types) - and f7D38 the aliens: s50C9 adds one to every
  square but types 5-7 now and then; at $39 (57) the square becomes $57, a No Go; the colour is f7D38 / 8 (its low
  nibble, f6D9F). For a retroGenesis square f7D38 is the device's slot (b5138), so no count is shown.
- Lines: name; gravity (the book's); "ALIENS n OF 57" (light red from 48, the last colour step); and with a route,
  "A BRINGS IT HOME" or "COSTS n PENALTIES": the replay's slides done on a copy of the types, one for each that leaves
  a No Go on home (s4FED's rule). No Go: "NO GO / CANNOT ENTER"; devices: "ANTIGENESIS / NO BREEDING",
  "RETROGENESIS / WEARING IT DOWN".
- Checked: cell 98 poked a No Go, one step left: "INCA HOMEWORLD / REDUCED GRAVITY / ALIENS 7 OF 57 / COSTS 1
  PENALTY"; on up two: "LUNAR COLONY ... ALIENS 22 OF 57 / COSTS 1 PENALTY"; A: the penalty taken (as the pick test),
  Lunar Colony home. (logs/ml_pick/readout.png)

## The 8-bit games' digital stick (owner 2026-12-24: "too easy to drift into a diagonal", the Defender-likes most)
- Why: Enhanced's pulsed stick gives each axis its own share of the frames, so there was no straight zone at all: a full
  push 8 degrees off right pressed up too 8 frames in 55, 15 off 13, 20 off 20, 28 off 28 (every such game the same).
- Now stick::EightWay (Batalyx's Iridis Base had it) for every 8-bit game without a stick of its own (the grid games,
  Voidrunner's direct control): retro8 StickDiagonals. The straight directions 60 degrees wide (stick_straight), the
  diagonals 30, a held direction sticks 8 degrees past its edge; on past 0.45, off under 0.32 (stick_inner + 0.21 / 0.08).
  Full speed or nothing, as a joystick: the light push's slow pulses are the Analog choice (menu: "Stick (this game)",
  stick_mode_<game>). Analog by default: Psychedelia, Batalyx's Psychedelia (games8::StickDigital). Batalyx's three
  measured screens keep their widths (StickEightWay). The emulated versions too; Enhanced off: the plain 45-degree stick.
- Measured (input_log, --stick): a hold wandering +-25 degrees round right for 180 frames: right throughout (the pulsed
  stick strayed 14 times); a sweep 0 to 90: right, up-right for 20 frames of 62, up. Laser Zone's fire + diagonal
  (LaserZoneAssist) reads the stick itself: as it was.

## Joystick ports in play (PLAN step 5, checked 2026-12-11)
- All three read PORT 1 and both versions are set so (games8 kC64Port1 / native joy_port 1; decided 2026-12-06 from
  the code). Checked now in play, each version started and the stick held right / left against a run with none
  (scratchpad ports.py / ports2.py; shots in logs\ports):
  - Laser Zone C64: s_8363 reads $DC00,X (X = $0F player 1 = 1: port 1) -> $0D; bit 2 (left) DEC SP0X, bit 3 (right)
    INC - the bottom gun, which WRAPS ($D1 -> $19, $18 -> $D0): held 60 frames right it ran off the right edge and
    came round on the left (looks backwards in a still; it isn't). VICE and native alike.
  - Attack of the Mutant Camels: the jet flew right and the landscape moved on, VICE and native.
  - Hover Bovver: started with pad A (its options screen: A = F7); once play begins (native ~frame 2400 with A
    pressed through the intro) right / left move the mower each way and it mows (score 1 -> 10). VICE: its right and
    left runs differ from each other and from none (its own pace reached Jim's mower scene, the mower below the
    picture) - read, but less plain to see.
- Laser Zone C64's title options (s_92A1, keys by $C5): F1 ($04) SOLO / COMPETITION, F3 ($05) INDIVIDUAL /
  CO OPERATIVE (to co-op also sets JOYSTICKS 2), F5 ($06) LEVEL 1-9, F7 ($03) JOYSTICKS 1 / 2 ($066D, '1' <-> '2';
  s_93B6 -> $42). JOYSTICKS 1 (the default): one player on port 1 works both guns. Nothing to change.

## Mama Llama: the devices made clear (owner 2026-12-11)
- How they work (s4F01 the keys, s50C9 breeding, both from the code - more than the book says):
  - Only on the home square: F3 (Y) plants / collects a retroGenesis, F5 (B) an antiGenesis; the device then travels
    with its square. A device square can't be entered (the F1 line: CANNOT ENTER). Stock a4CF9 antis (8), a4CFA retros
    (4), shown as the digits at $04BC / $0674 beside their icons.
  - Planting saves home's type byte and aliens in the device's slot (retro f4FCC / f4FD4, anti f4FDC / f4FE4; 8
    slots, $FF free), puts the slot number in the square's aliens byte (f7D38 + 99 = f7D9B) and the type $79 / $6A.
    Collecting puts them back.
  - Time passes only in waves: s50C9 runs from s612C (a wave's loop) - not on the map, not while paused (a118E).
    Every a54B2 calls (the GEN RATE table f5987) a breeding tick: +1 alien on every square but types 5-7 (at 57 ->
    $57, a No Go); then every retro slot's saved aliens -6 (a5175 = 6 passes); at 0 the square comes back with 1 alien
    and the device to stock.
  - So: retroGenesis turns a near-57 square into a 1-alien one over a few waves; antiGenesis parks a square at its
    count. Both hidden: the counts aren't shown anywhere.
  - The key lines offered refused moves: "PLANT RETROGENESIS" on an antiGenesis home (s4F01 refuses type 6) and
    "PLANT ANTIGENESIS" on a retroGenesis one (type 7).
- Done (owner: "all 5"; with pick a square on, native, Enhanced):
  1. The readout on a device square: its device, the square under it (the saved type), "ALIENS n FROZEN" /
     "ALIENS n FALLING" (the slot's saved count, live), and with no route "DONE AT 1 ALIEN" / "B FIRST TO ENTER".
  2. Tips beside the device icons (rows 6-7 under the antiGenesis, 12-13 over the retroGenesis, 9-10 between, columns
     27-39 - empty on the map): on a planet "B FREEZES IT / NO BREEDING", "Y DRAINS IT / 6 A TICK" (or "NO ... LEFT"),
     between them "TIME PASSES / IN WAVES ONLY", or "NEARLY 57 / DRAIN IT" (yellow) from 40 aliens with a retro in
     stock; on a device square "B / Y TAKES IT BACK" and "NOT ON A ... SQUARE" for the other.
  3. Small live counts on every device square: a 3 x 5 digit font on black, bottom right (not under the box).
  4. The key lines (games8::BugFixes, every version): b4DAA's stock checks LDA a4CFA ($4DC7) / LDA a4CF9 ($4DE2) ->
     JSR $1199 / $11A4 (dead code after the purple-title trampoline): CPY #6 / #7 -> 0, else the stock - so "NOT ACTIVE"
     on the refused type. Their texts (PadTexts) now "Y OR F3 RETROGENESIS NOT ACTIVE" / "B OR F5 ANTIGENESIS NOT
     ACTIVE" (the old "NO RETROS" / "NO ANTIS" was wrong on a refused type; the stock digit shows an empty one).
  5. Direct plant (owner: "Direct Plant then shuffle that tile back to the home square ... the player needs to then
     choose a new tile, moving the white picker from the Home square again"): Y / B with a route = the route's
     slides (as A), then F3 / F5 typed on the square come home (MamaPickStep's g_pick_key, until $7DFF changes or 12
     frames) - planted, or its own device collected. Only where the game would act, and not on a No Go (the game
     would, pointlessly). While a route is drawn or slides run, the map's own Y / B / X keys are off
     (CurrentScreenPad - MamaPickHolds); with no route Y / B are the game's F3 / F5 at home as before.
- Checked (scratchpad ml_dev.py): 3 left 2 up, Y: the square home with a retroGenesis (aliens 33 saved, retros 4 -> 3),
  the highlight home; the B line then "ANTIGENESIS NOT ACTIVE". One left, B: that square home, an antiGenesis on it
  (8 -> 7), the retro square slid on to cell 90; up two, B: another (6). Right one (wrapping to 90), Y: the
  retroGenesis square home and collected - Lunar Colony, 33 aliens, retros 4. Shots: logs/ml_pick/devices.png.
  The retro countdown itself is the game's (only in waves) - not run here.

## Mama Llama: the map's clock and penalties (owner 2026-12-11)
- The clock (s5454 every map pass, j545A also forced after every move - j4A9C): a5452 counts $20 passes = a tick;
  a59F6 counts a5453 ticks (WARPTIME: f5973[setting] = 4/6/8/16/24/32/48/56/96 for 1-9) = a step; a5451 0-8 and
  a5450 rows 2-17 = 144 steps, drawn in the strip's LEFT column (screen column 23, chars $70 + a5451 - the strip's
  colour key is the two columns right of it). a5450 = $12: game over (j6E9D). s5420 refills it on every arrival at the
  map (j6C.. b6CBF). Measured natively (PAL, idle map): a tick ~1.62 frames - the first mode (WARPTIME 2: 6 ticks a
  step) runs out ~1390 frames = ~28 s after the first step; 144 x a5453 x 1.62 frames: WARPTIME 1 ~19 s, 2 ~28 s, 3 ~37 s, 4 ~75 s, 9 ~7.5 min. A move forces one tick
  but its delay loop (~3.6 frames, no passes) would have cost ~2 idle: moving is no dearer than waiting.
- Penalties: b6CBF also sets a4FEC = a1032 on every arrival (a1032 = (NOGOES EOR 7) + 1: NOGOES 1 -> 7 ... 7 -> 1);
  s4FED +1 per costly slide; b4DF4.. a4FEC = 8 -> game over. So NOGOES is per visit (the how-to said per game:
  corrected). The strip's 8 icons: a No Go icon for each used.
- The readout (mlview DrawReadout): row 0 "PENALTIES LEFT n" (8 - a4FEC; red at 1), row 1 "TIME LEFT n SECS"
  (((steps left - 1) x a5453 + a59F6) x 1.62 / 50; MINS from 100 s; red from 10), columns 23-39 above the strip; and
  a route whose cost reaches the penalties left says "ENDS THE GAME". Checked: an idle map's readings at frames 300 /
  700 / 1100 / 1500 (with slides made between) all foretold the end at frame 1636-1649; it ran out by 1690.

## Mama Llama: the droid's input made analog (owner 2026-12-11)
- Owner: "can the pure input from the pad be true analog rather than a digital 8-way input? ... The droid movement is
  made of inertia by design ... 1-1 stick/droid input would be boring" - so the input only; the movement stays the
  game's (to be tuned separately).
- The game (s5244, the IRQ once a frame) reads the droid's stick only now and then. With fire held: Y when a54B3 is 1
  (j52E8 -> b5314, reloaded from a54B5 = YI), X when a5382 is 1 (j5344 -> b534F, a54B4 = XI). Held there: that
  velocity +-1 (to +-10 Y, +-8 X). Then j5259 moves it; at the screen's edge it's put back and that velocity zeroed.
  (Fire up: both counters count in j5259 and the spring pulls toward $60.)
- MamaTwinStick (setting ml_droid = analog, the new default; "twin" = the 8-way input, "original"): on a frame whose
  IRQ will read an axis (its counter 1 before the frame) that axis's direction is given in the stick's share of those
  reads - the component past the dead zone (0-1), by an error accumulator (no noise; reset when let go). Any angle and
  any push reach the game's own acceleration; full = the 8-way input exactly.
- Checked (MLDROID log, removed): pushed / reads = wanted share at (1,0) 1.00, (0.62,0) 0.50, (0.43,0) 0.25, 30 deg
  0.87 / 0.50, (-0.5,0.866) 0.50 / 0.87, (0.3,0.3) 0.17 / 0.17. Motion (paused wave, droid drifting right at +3, 40
  frames left): full turns and reaches -6 at the left edge in ~36 frames; half coasts to the right edge, then builds
  to ~-4; light never past -3.
- (Owner 2026-12-11, after playing: the movement is good, kept as the game's for now.) Was next: the movement itself - XI / YI (the acceleration periods; the keys X / C, Z / A), top speeds, the
  spring - "challenging and still have some of the wild character of the original".
- Game over (owner 2026-12-11: "on the game over screen our text still shows"): j6E9D sets a6D24 = 1 too, so our
  readout, box and picker took it for the map. mlview::OnMap() also wants the clock column's strip character
  ($70-$78 at screen row 17, column 23; game over clears it to a space) - the drawing and MamaPickStep use it.
  Checked: an idle map run out to game over (frame 1900) shows the game's screen alone; the map at 1000 unchanged.

## Mama Llama: a real pause (owner 2026-12-11)
- The game's P only makes the aliens harmless (border red; all still moves). Ours: in a wave (a6D24 = 0), the pad's
  Start function toggles a pause - the frames not run (as Batalyx's RB switcher: MamaPauseStep beside BxSwitchStep,
  both in the window loop and headless), "PAUSED / START TO CARRY ON" on a dark band. Any version, Enhanced or not
  (it changes nothing in the game). Start's own key (F1) is held back in a wave (it does nothing there anyway).
- Checked: headless, Start at frame 700 and again at 900 - frames 700-902 not run (no RAM dumps there), play carried
  on from where it stopped; window shot logs/ml_pause/win.png.
- Found on the way (for the wave hints): **ZAP is the square's alien count** - s5038 decrements f7D9B (cell 99 of
  f7D38) and at 0 makes the square $57 (No Go) and opens the gate (s49B9). A wave's enemy records: lo f7C70 / hi
  f7CD4 per square (cell 99: f7CD3 / f7D37 -> a5F48 / a5F49, s5ED2). Each record ~$28 bytes, a state machine run by
  s612C: +$16 next state when the droid hits it (f5C78 bit 2; ZAP -1 first if byte 0 bit 7), +$24 when it touches a
  llama (bit 3; ZAP -1 if f5C7C bit 5), +$18 / $1A / $1C on f5C78 bits $20 / $10 / $40, +$1E when its lifetime
  (+$09) ends, +$20 a timer (+$0A), +$26 a sound, +$27 $Dn the sprite bank.

## Mama Llama: the wave hints (owner 2026-12-11)
- A wave = a tree of alien states (40-byte records; the 100 roots at $7000-$7F.. and $A000-$BFFF, shared states
  among them), each run by s612C. Fields: +$00 bit 7 = a hit costs ZAP; +$01-$04 sprite / colour / flags (s5FCC);
  +$05 / $06 start X / Y; +$09 time to live (f5C80); +$0A drop period (f5CB8); +$0B hurts the llama it touches;
  +$0C-$12 movement; +$13 f5C74 (bit 3: it hits other aliens; bit 6 homing on Y; ...); +$14 a condition mask (all
  set: s60B3 drops one); +$15 the wave's (root only); next-state pointers hi/lo: +$16 hit, +$18 over / under its
  llama (same column, bit $20 j5E67), +$1A level with it (bit $10), +$1C landed (bit $40, b5D08), +$1E time up
  (0 = gone), +$20 dropped alien (s60B3), +$24 touched a llama; +$22 f5C7C (bit 7: the droid can't hit it - only
  aliens with +$13 bit 3, s6370 / b63B5; bit 5: touching a llama costs ZAP; bit 4: Mama doesn't turn round);
  +$26 sound; +$27 $Dn sprite bank (s51ED).
- ZAP (f7D9B = the square's count) goes down only in s5038: a hit on a +$00-bit-7 state with a +$16 pointer, or a
  touch on a +$22-bit-5 state with a +$24 pointer.
- mlview::HintFor(cell): breadth first from the root to the nearest ZAP, in two lines (13 characters each): the first
  step (SHOOT ONCE / WAIT A WHILE / WHEN OVERHEAD / WHEN LEVEL / WHEN LANDED / AFTER A TOUCH; THEY DROP; TO ZAP) and
  the way (SHOOT / TOUCH / COLLIDE, THEM or DROPS - DROPS when the way passes a dropped alien; SHOOT ONCE + shoot =
  THEN AGAIN). The map's middle tip (rows 9-10, cyan; "NEARLY 57" still first), and the pause screen (native).
- All 100 waves of a start-of-game grid have a way (34 shoot, 10 drops-then-shoot, 6 shoot twice, 6 wait-then-shoot,
  ... 25 patterns: scratch ml_waves2.py over a map RAM dump).
- Checked in play (headless, a wave forced onto the home square by poking its root into $7CD3 / $7D37 before F1):
  cell 3's (TO ZAP / SHOOT THEM) - the droid swept around: ZAP 28 -> 26; without the droid: 28 throughout. Cell 13's
  (TO ZAP / TOUCH THEM; they hover at Y 96) - no droid, the llamas standing: 28 throughout; running and jumping:
  28 -> 17. Shots: logs/ml_hint/tips.png (the map), logs/ml_pause/win2.png (the pause).

## Return of the Mutant Camels: its cover (2026-12-11)
- The owner saved MobyGames 31018's front (the site blocks scripts): Mastertronic's "Revenge II" box, the ST release
  (its "ST Programs" badge) - the same painting as the C64 tape's. art/scans8/romc_st_front.jpg (not in git);
  tools/make_covers.py "romc" (fit) -> art/panels/romc.png. Checked in the launcher (panel 12).

## The downloads of 2026-12-13 (quarantine\new2026-12-13\, checked in VICE / atari800)
- Booted with temporary retro8 entries (removed again), headless shots at a few frames each.
- rmc2-st.zip: "Revenge 2/AUT_008.MSA" = LSD / WAS (Not Was) Compacted Disk No. 8, a crack compilation (Breakout,
  Gold Runner, Major Joy, Q-Ball, Backlash, Ninja Mission ...). Its REVENGE2.WAS (43991 bytes, WAS-packed) is listed
  in its menu as "Revenge of the Mutant Camels": the ST Revenge we have (1 MB STE .stx, TT Megamix, the 512K D-Bug 28
  REVENGE.TOS in C:\LlamatronRecomp\Private), not a sequel ("2" = the packer's name). Not used.
- abductor-vic20.zip: abductor.prg, 3584 bytes at $1001 (unexpanded), SYS 4112; md5 3f34982e... Title "ABDUCTOR
  (C)1982JCM", no crack text. Clean.
- blitzkrieg-vic20.zip: blitzkreig.tap (TAP v1, VIC-20), plain ROM-loader tape, recorded twice: BLITZKREIG ($1001-
  $115E, BASIC loader: "BLITZKREIG BY LLAMASOFT SOFTWARE (C) JEFF MINTER 1982", LOADs the next two), BLITZKREIG 2
  ($1C00-$1DFF, characters), B 3 ($1001-$19CC, the BASIC game: Vulcan bomber, "flatten the enemy's capital").
  Checksums: pass 1's second copy of B 3 and pass 2's first are bad, the other two good and identical - a real VIC
  recovers. Reaches "DEGREE OF DIFFICULTY (1-5)" (~frame 12000 at tape speed). Clean.
- deflex-vic20.zip: DEFLEX.PRG, 3172 bytes at $1001, BASIC ("(C) JEFF MINTER 1981", "DEFLEX V"): instructions,
  skill 1-20, moving targets, bats on N / M. Clean. (Not the 1983 PC / iOS Deflex.)
- meta-llamas-vic20.zip: mets.prg, 3586 bytes at $1001, SYS(4111). Metagalactic Llamas Battle at the Edge of Time,
  VIC-20 version (its own build; we have the C64 one). Needs NO expansion: VICE's "auto" (kVic) gives it one and it
  drops to READY; "none" (PAL or NTSC) boots to "(C) 1983 LLAMASOFT  F1:LEVEL 01  F7:BEGIN"; 3K jams at $800A.
- roxiii-vic20.zip: Juan A. Maestre's transfer of his original (Spanish) tape: "8k rox iii.prg" (11202 bytes at
  $1201, 8K), the same in RoxIII.d64, a screenshot, the tape cover. Its README: POKE44,36:RUN (BASIC at $2401; the
  original tape's loader did that). With 8K + typed POKE: "LLAMASOFT!!! PRESENTS... ROX III ... PRESS 'RETURN'".
  Clean; autostart needs the POKE (inject it, or a start-up keyboard buffer).
- traxx-vic20.zip: traxx.prg, 11777 bytes at $1201-$4000 (8K), SYS 8192: "LLAMASOFT PRESENT TRAXX ... F1 NO.
  PURSUERS F3 SPEED F5 NO. PLAYERS ... PRESS FIRE TO BEGIN". Clean.
- hoverbovver-atari8.zip: "Hover Bovver.atr" (boot disk, 128-byte sectors) - a CRACK: the title reads "THE J.R.P.A.
  PRESENTS...HOVER BOVVER.. DISTRIBUTED BY THE COCAINE BBS ... JRPA (C) 1984 LLAMASOFT SOFTWARE". Plays to its
  title with the mower. Needs a clean copy (or the owner's exception, as Sheep in Space).
- ADDED (owner 2026-12-13: the VIC-20 games and Atari Hover Bovver - "it's from Jeff's site so has his approval";
  skip the BASIC games Deflex and Blitzkrieg): versions abductor_vic20 (kVicBare), traxx_vic20 (kVic),
  rox_iii_vic20 (kVic8K), metagalactic_llamas_vic20 (kVicBare), hover_bovver_a8; panels abductor, traxx, rox_iii.
  Each boots and plays headless: Abductor and Traxx start on fire, Metagalactic Llamas VIC-20 on Start = F7 ("F7:BEGIN";
  F5 / F7 C64-only rules made so), Rox III on Start = RETURN ("PRESS 'RETURN'"), Hover Bovver A8 fire = options,
  Start = START.
- Rox III's POKE44,36:RUN: games8::BasicStart + retro8 ApplyBasicStart - once $2401 holds its first line, $2B/$2C =
  $2401; 30 frames on, if BASIC is back at READY ($3A = $FF; autostart's RUN ran the old start), RUN typed into the
  keyboard buffer ($0277 / $C6). xvic's system RAM is 32K (WritableRam wants 64K - the hook reads the core's own).
- Atari 8-bit START: the Atari800 core reads F2 as OPTION, F3 SELECT, F4 START (libretro/platform.c); StartKey gave
  F2 (OPTION: it stepped Hover Bovver's PLAYERS). Now F4 for the core, F2 kept for atarilite (its F2 = START). AMC A8
  starts on fire as before.
- Covers (2026-12-13): tools/make_covers.py abductor / traxx / rox_iii (fit). Everygamegoing's VIC-20 tape fronts
  (covl/vic20/llamasoft/tapes/Abductor-000.jpg 243 x 342, Traxx-000.jpg 322 x 480 - small; its inlay for Abductor
  says "(C) JEFF MINTER 1983", the game's title 1982) -> art/scans8/abductor_vic20_front.jpg, traxx_vic20_front.jpg.
  Rox III: not on Everygamegoing; the Spanish Indescomp inlay in Juan A. Maestre's zip ("Macronics" on its front),
  the front cut right of the spine (fbox 0.39-0.995). No Atari 8-bit Hover Bovver on Everygamegoing.
- Per-version covers (owner 2026-12-13: the VIC-20 cover for Metagalactic Llamas too): the launcher shows
  art/panels/<version id>.png ("_native" left off) while that version is chosen, else the game's (launcher.cpp
  ViewEntries). metagalactic_llamas_vic20.png from Everygamegoing's VIC-20 front (340 x 409).

## Native versions of the 2026-12-13 games (owner: "native versions for all remaining games ... check for hidden controls")
- Shared fixes (port back to C:\Gridrunner by hand):
  - vic20lite KeyDown: the matrix was read transposed (RETURN read as "4" ...); now kMatrix[col][row]. Laser Zone
    VIC-20's CTRL pause was hit by it. Added RamW(), ScreenCols(), ScreenRows().
  - atarilite: players / missiles (DMA, single / double line, GRACTL), collisions (+ HITCLR), PRIOR (bits 1/2/4/8,
    fifth player, multicolour), narrow / wide playfields, HSCROL, register writes within 16 cycles of a visible
    line's start reach that line (colour bars under DLIs), .xex loading (a one-sector boot disk whose trap at $0706
    loads the segments, runs INITAD, RUNAD), NMIST as ANTIC (the VBI clears the DLI bit and back - the OS tests the
    DLI bit first: with both set it ran the DLI path only and Hover Bovver's deferred VBI never ran: its title froze
    at $314C waiting for $CD), CONSOL bits read 0 where 1 was written (the OS writes 8 every frame: Hover Bovver's
    "CPX #6" for START), OPTION held only through the boot (AMC's title reads it as "players"), atari800's PAL
    palette (kPalettePal: measured from the core - a .xex painting COLBK = n on line n, read back - for PAL runs: AMC's
    sky is red there, as the core's).
  - cell_view (src/native/cell_view.*): a generic VIC-20 smooth view - objects found in the game's RAM, drawn at
    gliding positions, their cells blanked (or shown with the char / colour they cover: Glyph.under); Obj.always /
    Obj.col for a BASIC game's blinking rock. Per game a small file: mll20 / abd20 / trx20 / rox20_view.cpp.
- Metagalactic Llamas VIC-20 (metagalactic_llamas_vic20_native): mwenge's metallama source fits it byte for byte.
  Main loop $11CA: pass clock 793 cycles (even pace: 21-22 passes a frame, was 10-33). Tracks the llama, the
  barrier, 3 shots, 22 spiders. Its title: F1 steps the level, F7 begins - X / A (the row says " X:" / " A:").
- THE SHIPS SMOOTHED (owner 2026-12-23; measured picture by picture):
  - Blitzkrieg's bomber moves ~0.6 of a VIC pixel a frame: drawn in whole ones it went 1, 0, 1, 1, 0. cellview::Def.fine:
    the VIC-20 picture made 4x finer (vic20lite::Refine; 2x for the museum's raw pictures) and the things drawn at
    quarter pixels (DrawGlyphFine). Def.slack 1.25: glides a quarter longer than the steps, so the longer passes while
    a bomb falls are no stops. Now 0.58-0.61 every frame, 0.49-0.57 with a bomb falling (the game itself is slower then).
  - Traxx's bike: ship_motion's default "steps" (still four frames, a cell on the fifth); ship_glides + fine: 1.6 a frame.
  - AMC C64's ship: flying was even already; the TURN wasn't: the game puts it 16 px over at once, run-ahead added more,
    ~30 px in one picture, then a stall. amc_view.cpp's g_turn_lag: ~10 px a frame at most, eased into the sweep's 6.5.
    (There is no VIC-20 AMC in the Collection: "AMC for the Vic" was taken as the C64's.)
- Abductor (abductor_vic20_native): our disassembly disasm/abductor_vic20.asm. Main loop $1108, pass clock 238
  (46-80 passes a frame NTSC, 71.4 on average). Ship ($16 row, $07 col, half steps via $09; the twin ship), shots
  ($11 / $80-$83, twin $12 / $84-$88), 6 humanoids ($70+2k), 16 alien slots ($033C + 5k). Reads no keys.
  - Owner 2026-12-14 "smoother ship and enemy movement ... very jerky": measured frame by frame - the aliens (2-3 px a
    frame descending) and humans (carried 1.5, falling 4) already glided; the ship didn't: ship_motion's default
    "steps" draws the player's steps as the game makes them - here a half cell every ~3.6 frames, and its half-step
    drawing ($28 / $29) is the ship 3 pixels over, not 4 (steps 3, 5, 3, 5: a wobble). Now the ship glides whatever
    ship_motion says (cellview::Def.ship_glides) and its half step is drawn as the whole ship ($24) 4 pixels over
    (Obj.draw_ch / draw_dx): 1 VIC pixel a frame, even.
  - The far-left human (owner: "impossible to save it"): THE GAME'S BUG. Shots leave from the ship's column ($80 =
    $07) and a lone ship was held to columns 1-19 ($1175 CMP #$00 / $1192 CMP #$14), the humans stand at 0, 4 .. 20:
    the first and last could never be shot free (only the twin ship, firing a column either side, reached them). The
    limits are the twin's (drawn from $07 - 1 to $07 + 2). games8::BugFixes: two routines at $02A1 / $02BB (the VIC's
    unused $02A1-$02FF; zero on both machines) - a lone ship 0-20, the twin 1-19 - the checks jumping there. Checked
    native and emulated: held left 0 (off: 1), held right 20 (off: 19).
  - Autofire (owner 2026-12-14: "let's make A autofire"; Enhanced): the game fires when fire is down, its latch $10
    clear and no shot in flight ($11 = 0 - one shot at a time, ~1 s to cross an empty screen); firing sets $10 until
    fire is let go ($1288). retro8 ReadPad lets go of held fire whenever $10 is set: the next shot leaves the moment the
    last one ends. Checked: A held 2 s - 2 shots (off: 1).
- Traxx (traxx_vic20_native, and the emulated one now): PAL only - its 25 x 30 screen at origin 9 / 26 runs off an
  NTSC picture; boxes for both. Player at $2600 (+ under char $2602 / colour $2608), chasers at $2300 + 5k.
  Main loop $2250, pass clock 229. Hidden: the options screen's F1 / F3 / F5 (pursuers, speed, players) - X / Y / B,
  its row says so.
- Traxx: how it plays (owner 2026-12-14: "I don't get this one" - "a red line ... paints with us for 5-6 squares but
  then it turns off"). IT'S ABOUT DRAWING BOXES (docs/howto/traxx.md; the launcher's info panel: catalogue::HowTo).
  The runner paints the rail red ($2608 = 2: the colour left behind; 7 = yellow); s27C0 counts the cells drawn ($2604,
  positions kept at $279E) - at 12 ($0C) the line is wiped (j2880 / s2841: every cell back to 7, a noise, count 0).
  Stepping onto red (s27F8): at counts 3 / 7 / 11 onto a corner char ($27B8: $4F $56-$59) = a box closed (j2A44: +30,
  $17 boxes - 36 ($24) ends the level, j2EEE; corner bonus checks); anywhere else the line is wiped. Each level starts
  with a red stretch to build from. The pursuers ($2300 + 5k) can't be killed (touching = j2B91, a life). Checked: from
  the start, right to the corner, up, left, down onto the start's red at a corner - closed (count 11 -> 0, 30 points,
  the outline stays red).
- Traxx's moving: j2620 - the runner moves a cell a step only while the stick is held, only the ways the char under it
  ($2602) allows ($50 up / down, $51 left / right, a junction by the table $2348: char, up, right, down, left) masked
  with the stick ($0A: 1 up, 8 right, 2 down, 4 left); its last way $2603 (0-3 up right down left). A push it can't take
  there stops it dead. The early turn (native, Enhanced; retro8 TraxxEarlyTurn; owner: keep it): a push it can't take
  yet keeps it going its last way while that's open, the turn taken at the crossing; let go - it stops; a dead end - it
  stops. Checked: right, then up pushed two cells short of a crossing - on: to the crossing, up the rail; off: stopped.
- Rox III (rox_iii_vic20_native): a BASIC game (93% of the time in ROM) - the native runs its BASIC on vic20lite
  (disasm/rox_iii_vic20.bas, tools: scratchpad detok). The view reads BASIC variables (MBF floats: PC the rock's
  address, PM the missile's, SD its colour, FI firing) and draws the rock / missile gliding while lines 200-240,
  2000-2070, 3000-3030 run. Keys: V / B / N fire up-left / up / up-right, any other key = Panic (3 a game), RETURN on
  the title (line 9560). Pad: X = V, A and Y = B, B = N, RB = Space (Panic), A = RETURN on the title.
  - Its window box (owner 2026-12-14: "when a rock hits the ground we get a sudden zoom which cuts the bottom off"):
    the game pokes the PAL vertical origin ($9001 = 38, line 6 on; 37 / 39 for the landing shake, line 1020) on any
    machine, so on NTSC (our default) its screen sits 26 lines below the KERNAL's and the native version's standard
    box (32, 32, 352 x 184) always cut off the ground and base - the landing's shake and flashes moved the picture in
    it. retro8 FillBox: Rox III native gets its screen where it is, with 4 lines spare each way for the shake.
  - THE GAME'S BUG on NTSC (owner: "at the start of a level the ground sits above black space, then when hit the whole
    ground drops"): its BASIC never sets $9001 until the first landing - POKE36865,39 then 38 (line 1020), the
    ending's 37 / 38 (9011-9044) - PAL values (38 = the PAL KERNAL's). On NTSC the KERNAL's is 25: the first landing
    dropped the screen 26 lines for good. games8::NtscBugFixes (setting bug_fixes, NTSC only): the unpacked BASIC's
    digits ($298A $299E $3079 $30CF $312E $3184 $31E9 $323F, the same on VICE and vic20lite) 39 / 38 / 37 -> 26 / 25
    / 24: the shake about the screen's own place. retro8 ApplyBugFixes now reaches xvic's RAM (its low 32K, mapped
    straight; was skipped: < 64K). Checked through a game: the ground's row steady (2 lines on a landing), native and
    emulated; bug_fixes off: the drop, as Jeff's game did on an NTSC VIC.
- Atari 8-bit AMC (amc_a8_native) and Hover Bovver (hover_bovver_a8_native): atarilite + plaina8view (the whole
  picture as atarilite draws it; P/M move a frame at a time already). Hover Bovver A8 now PAL (SlowerOnPal: its
  title takes the same frames on both). Compared frame by frame with the core: titles, play, lawns, colours.
  - AMC A8's title (mwenge aomc.asm TitleScreenInputLoop): OPTION = players, SELECT = difficulty, stick right =
    bullet power, fire starts. Pad: X / Y (rows marked "(X)" / "(Y)" at columns 36-38). No keys read in play.
  - Hover Bovver A8's options ($50D4): fire = entry lawn, OPTION = players, SELECT = sticks, START plays. Pad: X / Y;
    row 10 rewritten "FIRE: LAWN  X: PLAYERS  Y: STICKS" once the game has typed it out. In play ($4C1D, from the
    main loop $3FA9): P pauses until a key (left to our menu's pause), M flips $BB = the tune on / off (LB, as
    Ancipital's music). The key routine runs only in the play loop (a press between lawns waits for the next).
- retro8: A8Start / A8Select / A8Option (atarilite F2 / F3 / F4, the core F4 / F3 / F2); --pcprof for atarilite.
- AMC A8's SMOOTH LOOK (owner 2026-12-20: "It looks great but doesn't play very smoothly. Particularly movement on the
  ship"): amca8_view (Native kA8Amc). Measured (scratchpad amca8.py / amcsmooth.py, logs\amca8): the game moves the
  pyramids (HSCROL + the five rows' LMS, in its DLI), the camel, the shots and the jet's climb / dive (4 lines) once a
  50 Hz frame - shown as they were, every third picture of a 150 Hz display moved 2-4 px and the others not; and the
  jet's drift across the screen (currentXPosition $CA, HPOSP0 / HPOSM0 below the radar's DLI) 2 colour clocks every
  256 passes of its free-running GamePlayLoop ($1DA6 UpdateShipDirectionAndSpeed: steps 1.27-1.71 frames apart, ~1.45)
  - 2, 2, 0 a frame, lurching. (mwenge's aomc.asm addresses are where the code runs - the .xex loads at $3000 and the
  game moves it down.) Now: atarilite keeps the frame before's scan lines (g_prev_lines: run-ahead's Snapshot carries
  them, a save state doesn't) and RenderTween draws the last frame with each row changed; the view puts every row
  between the two frames by the picture's place in the frame: the scrolled rows shifted back along their move (HSCROL -
  LMS x 4, modulo the pyramids' 176-clock period), each player / missile between its two HPOS values (where drawn, a
  move of 24 clocks or less), the jet's rows (40 on) moved up / down between its two frames' top rows and placed across
  by a glide of its steps (glide.h, sampled each pass at $1DA6). Measured: the pyramids 1 px a picture (were 2 every
  third), the jet's drift ~1 px a picture (was 4 px, then pauses), its climb 1-2 lines a picture (was 4 a frame); at a
  frame's end the picture is the machine's own but the jet's glide (<= 34 px differ, 2071 frames). The Enhanced
  switch / look = original: the machine's picture. Not smoothed: the striped ground's bands (they step a line at a
  time anyway). The museum's screen gets it too (retro8 --exhibit draws the same picture).

## The catalogue (2026-12-14; src/catalogue.cpp, owner: release order + dates, machine / series filters)
- One row per launcher game: its releases here (machine, label, date as precise as its source, the source), series
  tags, a note for the info line, and a first release elsewhere when earlier (Space Giraffe: Xbox 360, 2007). The
  launcher's panels are sorted by its order; the info line ("1983 - VIC-20 - C64") is catalogue::Detail (the year of
  the first release anywhere). `llamasoft --catalogue=<file>` writes the table + Check()'s problems (exit 2 if any).
- Sources: Wikipedia "Jeff Minter" Games list (years, 8-bit + ST) and the games' own articles; App Store dates of the
  nine iOS games from blog.gingerbeardman.com/2021/03/08/playing-old-llamasoft-iphone-and-ipad-games/; Steam's
  appdetails API (release_date) for the Steam titles; Eurogamer "Gridrunner Revolution out now" (2009-09-29);
  Atarimania (Llamazap 1993); our own files: Hardcore's title "YAK 1992", deflex.exe / HoverBovver.exe PE build
  dates 2002-04-21 / -22. Jeff's own history (minotaurproject.co.uk lshistory1-8, via archive.org) stops in 1982.
- Changed from the launcher's old strings: Rox III 1983 -> 1982; Hover Bovver C64 1984 -> 1983 (Atari 8-bit 1984);
  Hardcore 1991 -> 1992; Deflex / Hover Bovver 2 PC 2000 -> 2002; Gridrunner iOS 2011 -> 2012 (now after Caverns of
  Minos); Gridrunner Revolution 2010 (Steam) -> 2009 (PC); Defender 2000 dated 1996-02-14 (North America).
- The year shown and sorted by is the FIRST release anywhere (owner 2026-12-14: "the initial release year rather than
  this PC release"): Space Giraffe 2007 (Xbox 360), Polybius 2017 (PS4 / PS VR, 9 May per Wikipedia, the 10th per
  the PlayStation Store; Steam 2018-12-21). Deflex and Hover Bovver 2: Pocket PC first, PC the same year - 2002
  (Wikipedia; Sockmonsters "Clearly Minter"; their PC programs built April 2002) - not the late 90s (the Pocket PC
  itself launched in 2000; no earlier date found). Gridrunner++ was PC only (too slow on the Pocket PC: Jeff's
  Gridrunner history, minotaurproject.co.uk): 2002. Tempest 4000, Moose Life, Akka Arrh, I Robot, The Jeff Minter
  Story: released on all their machines together.
- Order within a year, 1982-1987 (owner 2026-12-14): "Llamasoft: The Jeff Minter Story"'s playable games as IGN's
  list gives them (ign.com/playlist/igneditorial/lists/llamasoft-the-jeff-minter-story-playable-games-list; the owner
  pasted it - IGN refuses fetches). Ours in its order: Rox III, Abductor, Gridrunner, Andes Attack | AMC, Laser Zone,
  Matrix, Hover Bovver, Metagalactic Llamas | Revenge, Hellgate, Sheep in Space, Ancipital | Mama Llama, Batalyx |
  Iridis Alpha | Return of the Mutant Camels, Voidrunner | Super Gridrunner, Llamatron. Not in it: Traxx (kept after
  Laser Zone), the demos. Also there and not here: 3D, Centipede (ZX), Deflex (1981), Rat Man, Superdeflex, Bomber
  (Blitzkrieg), Turboflex, Rox, Headbanger's Heaven, Psychedelia, Colourspace, AMC '89, Tempest 2000. It agrees with
  our years (Rox III before Abductor: 1982).
- STILL IN DOUBT (owner / a better source): Rox III (Wikipedia only); Hover Bovver C64 1983 vs 1984; Super Gridrunner
  ST 1989 (old string; Wikipedia: Amiga 1989, ST 1991 - but there is a boxed ST release); Andes Attack ST 1988 (old
  string, no source found); Revenge ST 1991 (Wikipedia's Revenge article: 1992); Llamazap 1993 (Atarimania) vs 1995
  (Wikipedia list); Polybius's first release (PlayStation VR) not entered - only Steam's 2018-12-21. Months for the
  8-bit / ST games: none found; within a year the table keeps a hand order.
- Series tags (draft; owner 2026-12-14: Sheep in Space, both Attack of the Mutant Camels games and Llamazap are
  Defender-likes too): Mutant Camels, Gridrunner, Tempest (T4000, Space Giraffe), Defender-likes (Andes Attack x2,
  Attack of the Mutant Camels C64 + Atari 8-bit, Sheep in Space, Defender II, Llamazap, Defender 2000), Robotron-likes (Llamatron, Minotron), Hover Bovver,
  Goat Up, Deflex, Light synths, Minotaur Project, Atari (published with Atari).

## The list view (2026-12-14; launcher_view.cpp ListBody, owner's idea 3)
- Left: every game under its year heading (catalogue order; MORE LLAMASOFT under ELSEWHERE), its machines at the
  row's right (short: VIC-20 C64 A8 ST FALCON JAGUAR PC iOS; STEAM for the Steam games), the selected row lit in the
  game's colour, a scroll bar, "N OF 47" top left. Right: the cover (3:4, glow frame), the logo or else the title in
  the pixel font (fitted, two lines at most), the maker, the catalogue's lines (note, each machine's date, first
  release elsewhere, series), the version (X) with "K OF N", status; a Steam game's setup help under the cover.
  Behind it all: the selected game's backdrop and moving background, as the strip.
- Pad / keys: Up / Down move (the pad's d-pad or stick held repeats after 0.4 s, every 70 ms), Left / Right jump to
  the previous / next year's first game, X (key X) = next version, LT / RT (key V) = list <-> strip (saved: view).
  The strip keeps Up / Down for versions, X as well. The warp on start comes out of the list's cover.

## The games' documents in the List view (2026-12-23; src/launcher_docs.cpp, launcher_view.cpp ListBody)
Owner: "The launcher has its text showing in the List view, could we add the docs to that also?" The museum's own files
(tools/museum/documents.py -> Museum\documents): a row of small pages between the facts and the text. LS / D goes to
them, Left / Right picks, A opens, B back; a tap opens one. The reader has the museum's controls (LB / RB pages, LT / RT
zoom, a stick moves, B back; mouse: drag, wheel). The cover is smaller where a game has documents (0.46 of the panel, not
0.62) to leave the text its room.
- The pages are WebP: libwebp's decoder (v1.6.0, third_party/libwebp, fetched) in the launcher alone. Read on a thread;
  each page is kept with its halves, as SDL's renderer has no mipmaps and a big scan drawn small would shimmer.
- Where: museum\files\documents in a museum edition (one copy for both programs), documents\ in the Collection alone.
- The prime marks the font lacks are swapped for plain quotes. Tests: --script (d, back, wheel+, doc<N>); the smoke
  check launcher/documents.

## Favourites and shelves (2026-12-14; launcher.cpp Shelves / OnShelf / Favourites, launcher_view.cpp ShelfBar)
- Favourites: Y (key F) adds / removes the game in focus (settings: favourites = ids, comma-separated); a gold star
  after its title in the list, "* FAVOURITE" in the panel, stars around the strip's info line. Not the links.
- Shelves: LB / RB (keys Page Up / Down), round: ALL (every game, no links), FAVOURITES (skipped while empty), each
  machine with a game (VIC-20, C64, ATARI 8-BIT, ATARI ST, FALCON, JAGUAR, PC, iOS - the catalogue's releases; PC =
  our PC games, not Steam's), STEAM, MORE (MORE LLAMASOFT: the 4 links - our other collections and Frogacuda's
  OpenMinotaur, A opens the page; was one promo panel + an overlay list). Saved: shelf. A machine shelf sorts by that
  machine's release year (Metagalactic Llamas under 1984 on C64) and, on the way in, switches each game's chosen
  version to that machine's. The bar sits under the title in both views (scrolls when it outgrows 80% of the width).
- Covers are fitted, never stretched (FitIn): a cover not quite 3:4 (Rox III's tape) shows black edges; the links'
  wide pictures sit in the middle of the frame (no reflection in the strip).
- Add to Steam: a Back-menu button under LAUNCHER (was Y); shown when Steam and the collection's steam art exist
  (art\steam - none yet: packaging).
- Tests: llamasoft --set=key=value (in memory, e.g. --set=shelf=m2 --set=favourites=laser_zone) with --select / --shot.

## The grid view (2026-12-14; launcher_view.cpp GridBody, owner's idea 1)
- 3:4 cover tiles, columns = the window's shape x 3.4 (6 on 16:9, 5 on 16:10, up to 8), two full rows between the
  shelf bar and the band; it scrolls only as far as needed to show the selected row (eased), a scroll bar when the
  shelf has more than two rows. Each tile: its cover fitted, the year chip (top left), the favourite star (top
  right), a frame in the game's colour; the selected one grows 6% and glows (eased); can't-start ones greyed.
- The band along the bottom: the title (or a star after it), the info line + maker; at the right the version (X,
  "K OF N"), the status and a Steam game's setup help.
- Pad: d-pad / stick move a tile (Left / Right run on into the next row), Up / Down a row (down from the row above a
  short last row: the last tile); held: repeats after 0.4 s, every 0.12 s. LT / RT (key V) = Grid -> List -> Strip
  (round; setting view = grid | list | strip, default grid; also in the Back menu).

- 2026-12-17 (owner): the band at the bottom (InfoBand, shared with the mosaic) half its height ("dead space"):
  BandTop = 0.868 h, title u * 1.4, the version's count beside it; a game with setup help grows the band upward over
  the tiles. The covers come down to the band: two full rows and the top of a third (15% of a cover; the cap
  th = (view - 2.6 gap) / 2.15), scrolled a whole row at a time (the selection's row first or second on screen).

## The mosaic and its icons (2026-12-14; launcher_view.cpp MosaicBody, tools/mosaic_icons.py, owner's idea 2)
- Square tiles, columns = the window's shape x 5.6 (10 on 16:9), five rows on screen: 46 games at once today. Each
  tile: art\icons\<id>.png fitted with a margin (128 px or less = pixel art: scaled sharp, NEAREST; bigger = smooth),
  else the middle of its cover. Selected: grows 14%, glows; the grid's band along the bottom (InfoBand, shared).
- Icons (owner 2026-12-14: a sprite from the game, usually the player's; iOS = its iOS icon; modern = its Windows
  icon; Gridrunner games = the ship icons of their covers): tools/mosaic_icons.py rebuilds them all (or named ids):
  - 8-bit: retro8 headless, keys / fire to get into play, --shot, the sprite cut out at a seed point (the shape of
    non-background pixels; options: same colour / a given colour / a set of colours + outline, gap, box). Recipes:
    Andes Attack, Abductor, Rox III, Laser Zone (the gun), AMC (the ship), Traxx (the runner), Blitzkrieg (owner 2026-12-23: the flag on a building), Hover Bovver (Gordon),
    Revenge (the camel), Ancipital, Sheep in Space (the sheep), Iridis Alpha (the Gilby), Return of the Mutant Camels (the camel, by its colour in a box: the statues share
    it), Metagalactic Llamas (owner: the spider dropping from its web - F5 starts a 1-player game).
  - From the covers (art/panels, owner's picks): Hellgate (its play is only guns): Cerberus's middle head; Batalyx
    (six games in one): the goat; Mama Llama: Mama's face.
  - Atari ST: llamatron.exe --program=... --headless --press --shot: Llamatron (the llama), Revenge STE (the camel:
    its yellows / browns + grey outline), Andes Attack ST (owner 2026-12-14: the ship carrying a llama, facing
    right - tools/andes_st_icon.py: the title's ship sprite without its exhaust flame + the llama off the owner's
    capture of play, art/atari/captures/andes_st_llama_carry.png (git-ignored), sampled on the ST grid in the game's
    llama orange / yellow, placed as captured, the whole mirrored; the demo never carries one), Photon Storm (the ship: --press=N:mleft clicks start a game, GET READY shows it alone), Trip-A-Tron
    (the llama picture of its title panel, kept whole). Owner's picks 2026-12-14: Defender II = the ship shooting (A
    = fire, tapped; frame 2044, its beam just off the nose; black + lone stars cleared); Hardcore = a red can of
    the "ZONE ONE" spelled in cans after A on the title (a crop: red is the box's commonest colour, which the
    cutter took for the background); Llamazap = the title picture's llama (A at frame 300; the player is a ship).
  - Defender 2000 (d2k.exe, owner: a humanoid): 2000 mode (Start through the menus), one walking at frame 2750,
    cut from the rendered ground by its colours (greys, blues, skin; lone pixels dropped). The art pack
    (Atari\d2k_art) has no humanoid.
  - Gridrunner games: art/ships (copied from the Gridrunner Collection): Super Gridrunner, Revolution, 2018.
  - iOS: each IPA's biggest icon (tools/minotaur's reader), iOS's rounded corners.
  - Windows: the program's biggest icon (a small PE resource reader): Deflex / Hover Bovver 2 from their zips, the
    Steam games from their installed programs (Steam's libraryfolders.vdf + appmanifest). Moose Life isn't
    installed here: cover crop until it is (run the tool again).
- Fixes (owner 2026-12-14): every ship faces right - Attack of the Mutant Camels, Defender II and Photon Storm were
  caught facing left: mosaic_icons.py FACE_RIGHT flips them as they're saved. Defender II's crop moved (204, 74): its
  run now plays differently from the first capture (repeatably; the ship higher), the old crop was empty. Voidrunner's
  cover ship ("red like old blood"): VIVID colour x1.9, brightness x1.55 -> (210, 66, 31) and (94, 251, 34). Syncro II:
  an orb crossing the squares - a 56 x 56 piece of the demo's screen, frame 1100 (SPRITES recipes take crop= now).
- Icons, round 3 (owner 2026-12-14): Rox III = its up-right missile (character 78 of its set at $1400, green as in
  flight - lines 2040 / 3020; mosaic_icons.py CHARS); Gridrunner / Matrix greens saturated (VIVID x1.9; Matrix's VIC
  teal-green taken to hue 140 so it reads green); Deflex V = black with a white bat ("<": 78 over 77) and ball (81)
  drawn from the VIC-20 character ROM (GLYPHS - its ball and targets start somewhere random, a fixed crop of a shot
  missed them); Laser Zone = the C64 gun (multicoloured, cut off the floor at frame 1100); Defender 2000 = its ship
  firing, frame 2300, cut off the sky's gradient row by row (each row's sky from right of the ship), flipped right;
  Defender II zoomed to the ship and its muzzle flash (crop 227, 74, 258, 88); Iridis Alpha = the lander (Gilby on its
  legs, frame 2500).
- Deflex V's colours (owner 2026-12-14: "from a bright white to a more sedate black"): PICTURE > Colours, Original /
  Inverted (deflex_colours) - retro8 swaps the VIC's black and white in the picture as it's shown (the game's screen is
  white, POKE 36879,25, its ball and numbers black), every other colour as it is; native and emulated alike. Checked in
  window shots: native in play black with the brown ball; emulated, its question screen black.
- Syncro and Syncro II open 1985 (owner: before Batalyx).
- Syncro II demo: Batalyx's Syncro II cursor clicks (retro8 SyncroCursor: a push = one square, held repeats after
  0.3 s; fire passes the stick for the spin) and its 8-way stick (games8 StickEightWay 50) - the demo's s0B7E is the
  same cursor code (reads $DC00 every 3 ticks). Checked: a 6-frame tap one square, 60 frames held six.
- Taurus / Torus demos: no hidden keys - both read only $C5 (three places, also checked in the running RAM: the code
  runs 17 bytes above the file's addresses): Space, Z X C V, F1 and "no key". The joystick isn't read, so the d-pad
  and both sticks step the oscillators too (owner: "map to the sticks"): up 1, right 2, down 3, left 4 (retro8
  PadDirections -> kPadUp..kPadLeft in their ScreenPadFor table). Checked: each push one step.

- 2026-12-17 (owner: "recentre the icons so there is good space around them"): the six rows are sized from 90% of the
  space between the shelves (0.11 h) and the band, and centred in it - an even margin above and below.

## The filter and sort (2026-12-14; launcher.cpp install_filter_menu / reload_games, owner's pad map: Start)
- Start (Tab on the keyboard) opens FILTER AND SORT, our menu's panel (gold): SHOW - Shelf (the LB / RB shelves),
  Series (the catalogue's), Decade (1980s ... 2020s), Hide games that can't start here; ORDER - Sort by, View; Clear
  the filter and sort. Start again (or B / Back) closes it. Every choice is a setting (shelf, filter_series = the
  series' bit, filter_decade = "1980", sort, view, hide_missing) and applies at once behind the panel: the launcher
  remakes its list when filter_now() differs from what it was made with (a new shelf presets its machine's versions,
  as LB / RB do). Start no longer starts a game (A does).
- (owner 2026-12-14) The filter panel comes out from the RIGHT (menu::SetRightSide, set while it's open; the settings
  stay on the left; blmenu remade). B with a filter in use - a shelf other than All (the one shown), a series, a
  decade, hiding - clears it back to All (the sort stays; "Filter cleared - all games"); B again quits. The hint row
  says "B  ALL GAMES" while it would clear (lview::SetBClears).
- Sorts: release (oldest first, the default), newest, A to Z (a leading "THE " ignored), recently played, most
  played (ties: release order). MORE LLAMASOFT's links stay last whatever the sort. Each game's list heading follows
  the sort (Game::group -> lview Entry::group): the year; the letter; PLAYED TODAY / THIS WEEK / THIS MONTH /
  EARLIER / NOT PLAYED YET; PLAYED ONCE / 2 - 4 / 5 - 19 / 20 OR MORE TIMES. Left / Right in the list jump a heading
  (the hint says YEAR / LETTER / GROUP).
- Plays: played_<id> = "<count> <unix time>", counted when a game starts from the launcher (go()). None before
  2026-12-14.
- A filter that leaves nothing shows the whole shelf, the note saying NOTHING MATCHES - ALL SHOWN. The filter / sort
  in use shows at the top right (gold): "MUTANT CAMELS   1980S", "A TO Z".
- Test: llamasoft.exe --filter opens it (screenshots); --set=sort=az etc.

## The Gridrunner Collection folded in (2026-12-14)
Owner: "import all of the Gridrunner games from that collection"; copied from C:\Gridrunner at its commit 56f0664
(tracked files, no history), laid out as the Atari fold (CLAUDE.md). Its own notes: docs/gridrunner.
- Gridrunner (VIC-20 cart, C64, Atari 8-bit), Matrix (VIC-20, C64, C16) and Voidrunner (C16, C64): their games8 rows
  (files "Gridrunner/...") and per-version rules (FillBox, NativeFreeRoutine, CartFixes, PlayerPos, OwnRunAhead,
  TapScreen, NativePilot, NativeSlowable, Skip, NativeSpeed, NativePassClock, FillBorder) merged in; the views'
  later fix (Gridrunner 012d1d2) applied to src/native. They run on OUR vic20lite / c64lite / c16lite / atarilite,
  so this collection's machine fixes reach them (owner 2026-12-13). All eight native versions boot and play headless.
- PAL / NTSC: the Gridrunner Collection defaulted to NTSC; here video = auto picks the slower (games8::SlowerOnPal),
  so their C64 versions now start PAL (GR C64 measured 51 passes a frame PAL = 2550 a second, 45 NTSC = 2700).
  Owner 2026-12-14: "Keep PAL, it follows the rule" - no exception for the Gridrunner games.
- Super Gridrunner: sgr.exe (src/gridrunner/sgr), one tile, X = ST / Amiga; llamatron.exe no longer offers it (its
  disk picker too). sgr's disk search widened (SearchDirs; the launcher's SgrDirs the same) to reach Atari\Llamatron
  ST.msa and Gridrunner\super-gridrunner-amiga.zip. Musashi: the Atari fold's library (same m68kconf.h / state code).
- Gridrunner++ (Frogacuda's Enhanced Edition): third_party/grpp (copied from C:\Gridrunner's fetched tree; the
  fetch script has it), tools/gridrunner/build_grpp.bat -> build\grpp. A PC tile (2002), X = Standard / Arse on Fire.
- Steam fixes: GR2018 (build\ma) and Revolution (build\grrev) built here; kSteamHelpers' collection "" = ours
  (<folder>\ next to the launcher) instead of collections\GridrunnerCollection.
- Gridrunner iOS: the Minotaur Project's tile only (its look - colour, background - moved to mino_gridrunner);
  GriosArgs, its menu and help removed.
- res/utf8.manifest (the Gridrunner Collection's 2026-12-06 fix: paths with accents) now in llamasoft, retro8, sgr.
- mwenge's gridrunner / matrix / voidrunner disassemblies: reference/ (copied; the fetch script has them).

## The Retro Gamer 12 coverdisc (2004; the owner's ISO, mounted on V:, audited 2026-12-14)
Its 8-bit set carries Jeff's 1996 readme ("considered by Llamasoft to be in the public domain", YaK 1/12/96): it is
Llamasoft's own emulator set - the same one our zips came from - not clean masters: several are cracks Jeff passed on.
Copies (spaces -> _) in quarantine\rg12\ (vic20, c16, c64, atari8, spectrum; not in git). Tools: the scratchpad's
audit*.py (program hashes / shared bytes), states compared in memory (C64MEM), pictures through retro8.
- Byte for byte ours: VIC-20 Abductor, Andes Attack, Hellgate, Laser Zone, Metagalactic Llamas, Traxx ("Rraxx"),
  Matrix (the disc's "Attack of the Mutant Camels.prg": Matrix's US name); C16 Matrix, Voidrunner; C64 Ancipital
  (the same compilation d64), Batalyx, Metagalactic Llamas; Atari 8-bit Gridrunner, Hover Bovver; AMC A8 (our xex
  inside a boot ATR).
- Same game, other packing (the code in memory 98-100% ours): C64 AMC, Hellgate (unpacked, "COPYRIGHT: LLAMASOFT
  1984"), Hover Bovver, Laser Zone, Mama Llama; Sheep in Space (the same HCR crack, packed).
- Worse than ours (crack intros): C64 Gridrunner (Nostalgia), Matrix (BOB/UK Indy; a "MATRIX DOX" program too),
  Voidrunner (Hotline 13-05-87), Return of the Mutant Camels (Trianon "Revenge II"); Revenge C64 (a "legal copy made
  by Dr Byte and KBR" message in place of ours).
- New to us: VIC-20 Defenda (Andes Attack under its Defender name: lander / mutant / bomber / pod / baiter; 95% our
  bytes), Gridrunner tape (unexpanded; ours is the cart), Rox III (6769 bytes, "Llamasoft presents" - not the 8K
  transfer we use), Ratman (1982), 3D Labyrinth, Space Zap, Deflex V, Psychedelia; C16 Gridrunner (Mucsi
  "compackted" crack), Hellgate, Laser Zone (Aaron Liddiment's 1986 conversion), Psychedelia; C64 Rox 64, Iridis
  Alpha's whole tape (loads to the clean title, no crack intro), Syncro / Torus demos, Psychedelia; Atari 8-bit
  Matrix (HES's "Attack of the Mutant Camels", G. Lenard's translation), Revenge of the Mutant Camels (S. A.
  Riding's conversion), Colourspace; Spectrum: 11 (Gridrunner, Matrix, Laser Zone, Metagalactic Llamas, Rox III,
  Traxx, Voidrunner, Super Deflex, City Bomb, Headbangers Heaven, Psychedelia) - not run yet.
- PC Remakes: five installers (Ancipital, Gridrunner, Hover Bovver, Iridis Alpha, Revenge II) by IDIGICON Limited
  - remakes, not Llamasoft's; not opened. PC Demos: Deflex, Gridrunner++, Hover Bovver 2 demos (we have the full ones).
- Extras: Nature of the Beast (Llamasoft's newsletter, 13 volumes scanned, 84 jpgs), the Llamasoft Archive site
  (history, Revenge 64, sprite base ...), Retro Gamer reviews (AMC, Ancipital, Hover Bovver), 390 game shots
  (Ancipital, Mama Llama), logos and art, Mama Llama mp3s.
- Owner 2026-12-14: no conversions (C16 / Atari 8-bit ones by others stay out). Taken from the disc:
  - Iridis Alpha: the UNCRACKED tape (C64/iridisalpha-c64.tap) -> C64/iridisalpha-c64.prg by tools/iridis_extract.py
    (the tape loads ~3 min even warped). The same game as the crack (its $4000-$7FFF, $9000-$CFFF and the bonus
    graphics under the KERNAL as mwenge's assembled source; $BFFF's bug on the tape too, so games8::BugFixes and the
    native port work unchanged - both checked: fixes in place, title, fire -> play). The loader's last block at
    $0810 (NMI -> $4000 by a CIA2 one-shot) starts the game, as on the tape; the crack had kept the same code.
    No intro now: the title straight away. The crack: quarantine\iridisalpha-c64-1995crack.prg.
  - Rox III VIC-20: Llamasoft's own image (packed, SYS 4621; in memory $1200-$3FFF the same as Maestre's transfer).
    games8::BasicStart's POKE44,36:RUN no longer needed (the rule returns false; the machinery kept). The emulated
    version's picture: FillBorder disabled + a FillBox (its screen sits lower, as Traxx's: the ground and base were
    cut off - with the old image too).
  - Jeff's demos as four tiles (emulated): Syncro ("Syncro 9"), Syncro II ("2D!"), Taurus / Torus, Taurus / Torus
    Two (fractal sound, "from Iridis"; tagged light synths). Covers: their title screens on a 900 x 1200 panel
    (tools/demo_covers.py; owner 2026-12-14); mosaic icons: the yellow Syncro humanoid for both Syncros, the pink
    Taurus creature for both Torus demos (tools/mosaic_icons.py).
  - NATIVE (2026-12-14, owner: "polish them up as well as possible"): *_c64_native rows on c64lite + plain64view
    (all four draw with hardware sprites over characters: nothing to glide). The Torus disks' single programs taken
    off as .prg (both versions load those). Compared with VICE frame by frame: the same pictures (Syncro's platforms
    are a two-frame animation swapped in its character set at $2400 - a run can catch either; the RAM matches).
    Controls (their code read): Syncro reads only the stick (port 2) and fire. Syncro II: F1 ($C5 = 4) leaves the
    attract mode ($1093 = 0; the pad's Start), F7 ($C5 = 3) steps the skill $10F6 (wraps at 8 to 1) - pad Y; then the
    stick in port 2. Torus / Torus Two read only keys ($C5, a tap each, waiting for the release): Z X C V step
    oscillators 1-4 = pad X Y B A, Space auto on / off = LB, F1 the text / "weird" display = RB (retro8 ScreenPadFor).
    Their prompt rows rewritten (games8::PadTexts row(): C64 screen codes): Torus row 13 "LB/SPACE:AUTO X Y B A/ZXCV:OSCS
    1,2,3,4" (the font's "-" is an arrow), row 15 "...PRESS RB OR F1"; Syncro II row 20 " START/F1:GO  Y/F7:SKILL". Checked: the presses step
    the oscillator digits, toggle auto and the text display; Y steps the skill 3 -> 4; Start clears $1093.
  - Abductor and Traxx: the disc's are byte for byte ours.
  - Space Zap (VIC-20): left out - no credit anywhere in its program, no title; Midway's 1980 arcade game's layout.

## The coverdisc's early games, native (owner 2026-12-14: "native treatment for all please, with control checks")
Five games, each Jeff's own (its own text says so), each a tile with an emulated and a native version:
Deflex V (VIC-20 unexpanded, "(C) JEFF MINTER 1981": the first Deflex), 3D Labyrinth (8K, "(C) JEFF MINTER", 1982
by Wikipedia's maze list; The Jeff Minter Story lists "3D" first of all), Ratman (8K, "(C) JEFF MINTER 1982"), Defenda
(8K, "BY JEFF MINTER": Andes Attack's earlier form - its own tile, owner), Rox 64 (C64, "ROX 64 BY JEFF MINTER"; 1983
by gamescrobbler.com, The Jeff Minter Story's "ROX" between Andes Attack and AMC). Files: Vic/deflexv-vic20.prg,
3dlabyrinth-vic20.prg, ratman-vic20.prg, defenda-vic20.prg, C64/rox64-c64.prg (from V:\, not in git). Listings:
disasm\<id>.bas (detok of RAM dumps). Covers: their title screens (tools/demo_covers.py, now with the machine's own
pixel shape from retro8's aspect; 3D Labyrinth's text-only title replaced by the llama over GENERATING MAZE..);
icons (tools/mosaic_icons.py): Ratman (with his floor: black on the dark tile vanished), Defenda's ship, Rox 64's
module, Deflex V's bat and ball, 3D Labyrinth's corridor.
- Loading: 3D Labyrinth's unpacker (SYS 4623) sets VARTAB from $AE / $AF - the KERNAL LOAD's end pointer, which our
  injection never set ("?FORMULA TOO COMPLEX"). vic20lite and c64lite InjectProgram now set $AC-$AF as LOAD does
  (every native version run 1500 frames after: all fine).
- Smooth views: Ratman (rat20_view: his 2-3 x 5 block of $41-$6F in rows 17-21 about XX, lines 500-700 and 13000;
  kept through the redraw - G$ then R$ - so the glide isn't lost; checked: one VIC pixel every ~3 frames, a column a
  ~25-frame pass; the rats are the machine code's, scanned on the screen: not followed). Deflex V (dfx20_view: the
  ball, char 81 at S; a cell every ~5 frames, glided evenly). Rox 64 (rox64_view, c64lite's observer: the sprites'
  registers sampled once a pass - the BASIC back at line 300 - X and Y being written statements apart; the rock
  ~1 pixel a frame). Defenda: Andes Attack's view and pass clock (the same main loop at $1E00). 3D Labyrinth: plain
  (it redraws the whole view each move).
- Controls (each listing read; checked with scripted presses, pictures and RAM):
  - Ratman: stick and fire (its SYS 7914). Title: A = P (play), X = I (info); each info page's key on A (N, I, N, P).
  - 3D Labyrinth (keys only: I J K M): d-pad / sticks = I / J / K / M (forward, left, right, back), Y = "?" the map
    (typed: LSHIFT + /), A = B on its title pages, M at line 127. "ANY PARTICULAR MAZE (1-18)?" (owner 2026-12-14):
    up / down pick the number typed at it (starting blank = the game's random maze; kept for next time), A enters
    it (retro8 PickNumbers, Deflex V's skill picker made general).
  - 3D Labyrinth's drawing (owner 2026-12-14: "massively speed up draw speed so it's instant ... a persistent space
    rather than drawn in"): vic20lite::SetFreeLines - BASIC lines run in no machine time (the CPU runs, the clock
    and the VIAs stand still; capped at 400 frames' cycles a frame). Enhanced: the view (lines 2-26, 28-78: walls,
    far wall, graffiti, a turn's clear) and the maze's making (85-98). Measured: a step and a turn drawn in one frame
    (original: 210 / 166 frames of drawing). The map (99-106) keeps its delays ("maps take up time!"). TI$ stands
    still while a view is made: the time at the exit counts the player's own time only.
  - Deflex V (keys only): the skill INPUT - a number typed at it (10, or the last chosen), up / down step it (deleted
    and typed again; held: repeats), A enters it (owner 2026-12-14; retro8 DeflexSkill); moving targets A = Y / B = N,
    its question shown "(A/B)" (games8::PadTexts); in play LB / A / X / left = N, RB / B / right = M (its bats: N
    pokes "/" at the ball and M "\\", flipped at once as the ball is on them - what stays is N's "\\", M's "/");
    A = Space at "press a key", RETURN at 1190. Control helpers (owner 2026-12-14; retro8 DeflexHelpers): in play
    (lines 200-650, Enhanced), each side bar shows its bat in the VIC's own character, big, "LB / A" over a "/", "RB / B"
    over a "\\" - the bat each pokes, before the ball flips it (owner: that flip is the bounce chosen) (sized to the bar; none when the picture fills the width).
  - Deflex V's hitch (owner 2026-12-14): the ball steps once a pass of lines 200-300 (BASIC's own speed, ~41,700
    cycles); with moving targets every DF + 1 passes the target is moved too (GOSUB 4000: ~140,000) - that pass held
    the ball up. vic20lite::SetPassLine: a pass clock for BASIC games, a pass starting when BASIC reaches line 200
    ($39 / $3A), its share the mean of the last 64 passes (~51,500 with moving targets at skill 10): every step evenly
    spaced at the original's average speed (pace = even; games8::NativePassLine). The Game speed setting slows it, here
    down to 50% (the game's TI$ clock - its score - runs on: slower play, longer times).
    Across vs up / down (owner 2026-12-14: "horizontal moves much quicker ... slowing down horizontal would be best"):
    a step is a cell either way, but a cell shows ~1.66 times wider than tall, so a step across now gets 1.66 times
    the pass's share (vic20lite::SetPassStretch, asked as each pass starts; dfx20view_PassStretch reads D: +/-1).
    Measured: across 5.7 -> 9.7 frames a cell, up / down ~6 - the same speed on the screen either way.
  - Defenda: stick and fire as Andes Attack; X = F1 (the skill level, watched at $10EC), Y / RB = F7 (smart bomb:
    checked, a lander gone and 150 points). Its BASIC opening (DEFENDA IS NOW LOADING .., WAIT 198,1) wants a key:
    Start / A = Space there, and Start's fire is held back on it (VICE takes no key while fire is held).
  - Rox 64 (keys only: V B N fire left / up / right, Space the panic): X = V, A / Y = B, B = N, RB = Space (checked:
    each rocket, panics 3 -> 2); title A = S, the name INPUT A = RETURN, "new game" A = Space. Each key held 10
    frames (the BASIC reads once a pass; 4 was missed). Its "A TO ABORT" is the keyboard's A (left there).
- Bug fixes (bug_fixes):
  - Rox 64's smoothness (owner 2026-12-14: "not smooth at all between the missiles and the rocks"): (1) an even pace -
    c64lite::SetPassLine, a BASIC-line pass clock as vic20lite's (line 300; the mean of the last 64 passes): a pass
    with a rocket in flight (GOSUB 6000 twice) no longer runs longer than one without; Game speed 100-50% for it.
    (2) rox64_view drew a rocket that had moved since the pass's sample (it moves at lines 315 and 410) where the
    register had it - a 16-pixel jump ahead for a frame, twice a pass; now always at its glided place. (3) glide.h
    PosAt: a picture at a glide's very start showed its end (clock == t0 - common once passes start on frame
    boundaries): now its start (every view). Measured (400 frames, 4 rockets): rocket 1.8-2.7 px every frame (was
    jumps of 12-17 px; the original 7 px every ~5 frames); the rock glides at its own (sub-pixel) rate.
  - Iridis Alpha's start-up fast-forward dropped (2026-12-14): it aimed at the 1995 crack's intro ($0127); the
    uncracked tape's program has its title up from the first frame, so it ran 6000 frames of the title and gave up.
    Checked: title at once, fire -> play (native and emulated).
  - Rox 64's start (owner 2026-12-14): (1) the load screen skipped - games8::BootSkipLine: retro8's start-up
    fast-forward (quiet, full speed) runs until BASIC is on the title's wait (line 20140), past READY / RUN and the
    set-up (DATA into sprites); (2) A skips the landing (GOSUB 5000 from line 160: the descent, the thrusters,
    PLANETFALL, the meteor warning, ~40 s) - games8::SceneSkipLines 5000-5510: an A press there fast-forwards
    (quiet) until BASIC leaves those lines. Both Enhanced + skip_intros. Checked: title at frame 2; A at the
    landing -> play with the score bar, rockets fire after.
  - Rox 64: a start-of-game race - "MOON BASE DONE IN" before a rock fell (line 140's dead V=53248:CO=7: made
    POKEV+12,168: - the lander moved off (0, 0) before the sprites are switched on; games8::BugFixes).
  - Ratman on NTSC (as Rox III; games8::NtscBugFixes): its title POKE36865,38 (PAL's own: 26 lines low on NTSC) and
    play's 28 rows from 28 (PAL's place for them; on NTSC the floor and rats ran off the bottom) -> 25 / 15. It
    unpacks itself (an LZ unpacker from SYS 4621 at line 239, copying back from what it has written): a fix made
    mid-unpack was copied into other lines (?UNDEF'D STATEMENT IN 10095) - Ratman's fixes wait for its BASIC to run.
  - Pictures: Ratman's box holds play's 28 rows and the title's 23 (native {416, 248, 32, 12, 352, 224}; VICE given
    its whole picture, FillBorder disabled: NTSC {400, 234, 32, 2}, PAL {448, 284, 48, 28}). Checked in window shots.

## Three tiles merged, three games added (owner 2026-12-15: "make the list square again, and get us closer to complete")
- MERGED (one tile, the versions on X): Defenda on Andes Attack's tile, Taurus / Torus Two on Torus's, Rox 64 on Rox
  III's ("ROX III / ROX 64"). games8::TileOf maps a game to the tile it shares; its version ids, saves, settings and
  per-game rules are unchanged. A tile holding more than one game names each version "DEFENDA - VIC-20" (launcher.cpp
  VersionLabel); each keeps its own cover (art/panels/<version id>.png: defenda_vic20, rox_64_c64, torus_two_c64).
  Their icons and catalogue rows went (the tile's own stay; Rox III's row gained the C64, 1983).
- Blitzkrieg (VIC-20, 1982; Spectrum Computing: first Bomb Buenos Aires, renamed Blitzkrieg; City Bomb on the
  Spectrum). The owner's download of 2026-12-13 (quarantine\new2026-12-13\blitzkrieg-vic20: blitzkreig.tap, md5
  f29543ce...) -> Vic/blitzkrieg-vic20.tap. Three files, every one with a good copy, both passes the same: BLITZKREIG
  ($1001-$115D, the BASIC loader: POKE56,28:CLR - BASIC's top under the characters -, POKE788,194 / POKE37150,2 - STOP
  and RESTORE off -, its title "BY LLAMASOFT SOFTWARE (C) JEFF MINTER 1982", POKE36869,255, LOAD"",1,1, then LOAD /
  RUN typed into the keyboard buffer), BLITZKREIG 2 ($1C00-$1DFE, the characters), B 3 ($1001-$19CB, the game).
  (The headers' end addresses are one past the last byte.) In VICE the tape runs its loader and title, but VICE warps
  only the first file: ~4 minutes. Played from tools/blitzkrieg_extract.py's one program (Vic/blitzkrieg-vic20.prg,
  md5 649f19d1...): the game with a line 0 "POKE56,28:POKE45,238:POKE46,25:CLR:PRINTCHR$(8)" (the loader's top of
  BASIC; its end of program as LOAD leaves it - our loaders set it to the file's end, $1E00, the screen), relinked,
  the characters at $1C00. Both versions play from it (emulated = VICE autostart, native = vic20lite).
  - The game (disasm\blitzkrieg_vic20.bas): the bomber crosses and drops a row each pass; any key drops a bomb
    (PEEK(197), one at a time); flatten the city to land; crash into a building = game over. Two questions first
    (line 6100's GET, 1-5): difficulty (D2 = 7 - n: how many floors a bomb takes, at most) and entry level (the
    buildings' height). Pad (retro8 CurrentScreenPad / PickDigit): the questions - up / down step a digit shown at
    the cursor (written into screen RAM; GET shows nothing till a key), A types it (each keeps its last); play - A /
    B / X = Space; game over (5150) - A = RETURN, Y = R (the rules). Start = RETURN.
  - NTSC (video auto = NTSC on the VIC-20): the crash's shake POKE36865,38 / 37 is PAL's (as Rox III's and Ratman's)
    - on NTSC 25 / 24 (games8::NtscBugFixes, at the tape's addresses and ours: line 0 moves it 34 bytes).
- Superdeflex and Headbangers Heaven (ZX Spectrum 48K, Jeff's own; World of Spectrum's "original releases" of
  Llamasoft: Bomber, Headbangers Heaven, Psychedelia, Rox III, Superdeflex + two graphics utilities). From the
  coverdisc's 1996 set (quarantine\rg12\spectrum): Super_Deflex.z80 (md5 1dc0eb1f...) -> ZX/superdeflex-zx.z80,
  Headbangers_Heaven.z80 (md5 5e4b3e98...) -> ZX/headbangersheaven-zx.z80. Version-1 snapshots (48K), clean titles
  ("LLAMASOFT PRESENTS... SUPERDEFLEX (C) JEFF MINTER 1982"; "JEFF MINTER PRESENTS... A GAME FOR THE HEAVY METAL
  FIEND"). Both BASIC (disasm\*_zx.bas by tools/basic_list.py); emulated (Fuse: tools/build_cores.sh builds it by default
  again from 2026-12-15). The pad goes by PPC (23621, the line running):
  - Superdeflex: guide Sid the Silly Space Invader to the prizes by putting bats in his path - N a "/", M a "\"
    (line 510's INKEY$, 1000-1020) - nine levels, Grud the droid, lasers, land mines, the llama after 10 bats with
    no hit. Its title and "WHICH LEVEL ... 1 TO 9" both wait in GOSUB 2500 (a tune: INKEY$ read once a note, 0.2-0.4
    s): A types ENTER then 1, each held 30 frames - from the title straight into level 1 (the keyboard picks 2-9).
    Play (lines 200-2499): "\" (M) on A / X / LB / left, "/" (N) on B / RB / right (Deflex V's). Its INPUT pages,
    "PRESS ENTER" (7720), a name for the table (3720): A = ENTER. Start = ENTER.
  - Headbangers Heaven: Chico carries money bags from the right of the screen to a stack on the left (N / M, line
    600's INKEY$ each pass) under falling heavy metal hammers; head blows score, body blows knock him out, the red
    hammers (aspirin) ease the pain. Left / right hold N / M while held (PadKey cap -1: a held key, new 2026-12-15).
    Title (6510): A = B (begin), Y = I (the story). Initials (1850): A = Space. Start = B.
- Covers: were title screens; since 2026-12-23 (owner: "a consistent look ... period accurate, based on the Andes Attack
  cover perhaps", official ones first) - sources in art/scans8, first downloaded to quarantine/covers/early:
  - Real fronts: Superdeflex (World of Spectrum's Superdeflex_2.jpg; the first tape had Llamasoft's stock llama inlay),
    Headbangers Heaven (Spectrum Computing's HeadbangersHeaven_2.jpg) - tools/make_covers.py. Ratman (zimmers.net's
    Rat Man.jpg, 205 x 304: one ink on a card, as Andes Attack's; Lemon20's 2x is that one upscaled, its small words
    garbled) - tools/early_covers.py puts its tones back, the scanner's rainbow smears gone.
  - Blitzkrieg: its real inlay is the stock llama one, the name only typed on the spine (Lemon20's scan): the cut-off
    right edge from Superdeflex's copy of the same print, the name set where that one has it (ours).
  - Deflex V, 3D Labyrinth: OUR DRAWINGS (tools/early_covers.py: a lit scene made ink by engraver's lines). Found only:
    VIC-Soft's plain "DEFLECT" label, dK'tronics' typed label shared with Rox III.
  Icons: tools/mosaic_icons.py (the bomber; Sid on his grey, as Ratman on his floor; Chico).

## Superdeflex: the pad and the intro (2026-12-15, owner: "not smooth at all yet, the intro sprites are jerky"; "I
for info, let's map that to X"; the level "up/down and lock it in with enter"; side helpers "like our other deflexes")
- The llama (GOSUB 1900: two frames, 6 rows tall, a cell a step ~every 7 frames; a frame takes BASIC ~3 frames to
  PRINT): glided as the cell view's second thing (sdfx_view.cpp Llama) in the title (5510 / 5530), the friendly llama
  (1500) and the name entry (3700). While one frame is being printed the last whole one is drawn and the new one's
  cells hidden - which needed more than the cell view's 24 cells a thing (now 80, Obj::kMaxGlyphs).
- Title, level, instructions' end all wait in GOSUB 2500; told apart by the GOSUB stack (SdfxCaller: ERR_SP + 2, 3
  bytes a call - line, statement - most recent first; sticky while a GOSUB / RETURN is under way, or the button table
  flickered and dropped a held key). Title (8010): A = ENTER, X = I. Level (8040): SdfxPickLevel - up / down 1-9 (the
  native draws it in its screen at the "1 TO 9" row's column 8, red; every version in the side bar), A types the
  digit (held 30 frames: the music reads a key once a note).
- Side helpers (SdfxHelpers, Enhanced): M's "\" left (LB / A), N's "/" right (RB / B) - the bat as the game prints it
  in front of Sid, the bounce he takes (it flips after). Play's lines only (not 1500-1999: the title runs the llama).
- ONE PRESS, ONE BAT (owner 2026-12-28: "we get two paddles in succession which breaks the game"): the key was held a fixed 8 frames
  and line 510 reads INKEY$ once a pass, some passes shorter: 20 of 180 scripted presses (native) put two. Now held till the bat is
  there (SdfxBatTaken: BASIC's "batman" has changed, or lines 1000-1020 run), 25 frames at most: none. And presses were lost while
  the loop was in line 4000 (the lasers) or 7000s (Grud), taken for another screen: SdfxInPlay, the side helpers' test too.
- Tests: --padbtn now takes up / down / left / right. Window pictures (--winshot) count the display's frames (the
  monitor's rate), presses the game's 50 Hz ones.

## The credits page (2026-12-15, owner: "a credits page with history and context ... a full accounting of where
everything comes from")
- res/credits.txt (copied beside the launcher by the build; plain text to edit: "# " title, "## " heading, "### " a
  smaller one, "- " bullet, indented lines carry a bullet on, blank lines between paragraphs): an unofficial-archive
  statement, forty-five years of Llamasoft (from the catalogue's sourced dates), where each group of game files came
  from (from this file's notes, ATARI.md, the Tempest / Lightsynth READMEs' credits), the people, the software
  underneath (each third_party licence checked in its own file), this collection.
- The launcher: Back > Credits (lview::DrawCredits: a panel in the launcher's look, wrapped pixfont text; the sticks,
  d-pad, arrows, wheel, PgUp / PgDn / Home / End scroll; B / A / Back / Start / Esc close). --credits[=N]: open at
  start, N pixels down (tests). Smoke run: launcher/credits-top and -end.
- For packaging (DONE 2026-12-22: tools/licences.py): the licences folder was still the Gridrunner Collection's (THIRD-PARTY-NOTICES.txt names grios and
  only its parts): every part's licence text and source must be gathered there. Nuance (NUON, Tempest 3000) has its
  own licence: no redistribution for profit, only the unmodified official package - to be checked against what the
  release ships.

## The game files folder (2026-12-15, owner: "one folder with all roms and bios, dump and the launcher deals with them")
- res/gamefiles.tsv (tools/gamefiles.py table; copied beside the launcher by the build): every file a tile needs -
  kind (ship / byo / bios), size, CRC-32, and its place in the library (the layout the programs already search: Vic\,
  C64\, ZX\, Atari8\, Gridrunner\, Atari\, Lightsynth\, Minotaur\, Tempest\, the two PC zips - from the repo's
  root here, the release's folder there). 980 files: ship 797, byo 176 (Tempest 2000 / 3000, TxK Vita, the VLM),
  bios 7 (Vita firmware, the Jaguar CD's VLM, VLM-2's nuon.zip, Neon's dashboard). The 8-bit images: those retro8's
  versions use (retro8 --list). Not in it: development leftovers (VLM2\'s extraction, Atari\Trip-A-Tron, the seeds).
  Remake it after adding or changing a game file.
- The launcher (src/gamefiles.cpp): at every start, in the background, it looks through the game files folder ("Game
  Files" in the library's root - made with a README on the first start - or the setting game_files, chosen with
  SDL's folder picker: Back > Game files), knows each file by size + CRC-32 (only files of a size in the table are
  read; a cache in userdata\gamefiles_cache.tsv), and puts a hard link where the table says (a copy across drives). A
  file already there is left alone (a different one: logged, counted as a clash). New ones: "GAME FILES: N PUT IN
  PLACE" and the tiles looked at again. The missing-file help on the tiles now names the Game Files folder.
  --sort-game-files: once, then quit (tests). Checked: renamed files in odd folders (a .jag as t2k.bin, an .msa two
  folders down) land under their right names as hard links; the bring-your-own folder (183 files, 517 MB) sorts into
  an empty release in 2 s (258 places: some files are wanted in two), again in 0.35 s from the cache.
- tools/gamefiles.py byo OUT: the bring-your-own files (byo + bios) copied into OUT with a README, for the owner to
  zip for friends (--all: every file). check DIR: what the launcher would find there.
- Not yet: files inside a zip in the folder (only whole files are known: a zip is known as itself); other dumps of a
  game than ours (another T3K disc image, another ST disk) - the table knows our files only.
- Smoke run: Colourspace ST starts on a random preset; some (preset 7, symmetry V, shape A) draw nothing for 20 s and
  more while its performer plays on - about one run in four. FOR THE LIGHTSYNTH COLLECTION (its program). The check
  now runs 3500 frames with four pictures and passes a blank run if it ended cleanly.

## DualSense support (2026-12-15, owner: "DualSense where we can")
- Reading: every SDL program of ours (launcher, retro8, sgr, llamatron, D2K) already read a DualSense / DualShock 4
  through SDL (Cross = south = our A, and so on; rumble where a program has it: llamatron, sgr). The two that read
  XInput only never saw one: pcvm (Deflex / Hover Bovver 2's ptc.dll) and mrvr_helper (Minotaur Rescue VR). Both now
  read a PlayStation pad straight from HID: src/pshid.h (header only, Windows only; hid.dll / setupapi.dll loaded at
  run time; a thread reads the reports; DualSense, Edge, DualShock 4, USB and Bluetooth - full and short reports, as
  SDL's HIDAPI drivers lay them out), used when no XInput pad is in use (a DualSense that Steam Input also shows as
  an XInput pad is read once). The touchpad's click is Back there too. Decoding checked against made-up reports of
  each layout (no PlayStation pad here): the owner's test with a real one to come.
- The names shown: src/padnames.cpp (in `common`; D2K builds it too): pads::Say fills {A} {B} {X} {Y} {LB} {RB} {LT}
  {RT} {LS} {RS} {START} / {Start} {BACK} / {Back} with the names on the pad used last (pads::Track; HandleEvent
  calls it): PlayStation - the face symbols (pixfont \x03..\x06: cross, circle, square, triangle), L1 R1 L2 R2 L3
  R3, OPTIONS, CREATE; Nintendo - by what is printed (south is B), L R ZL ZR + -; else Xbox's. Setting button_names
  (auto | xbox | playstation | nintendo) forces one (tests: --set=button_names=playstation). Through it: the menu's
  help, labels, values, titles and Buttons rows (controls::ButtonName / ButtonsFor), the launcher's hint line,
  shelf bar, version line and messages, retro8's Deflex side helpers, pause line and Batalyx ring, D2K's menu help.
  llamatron's blmenu (make_blmenu.py) takes its names from its own remap::UiText through blmenu::SetSay - and its
  PlayStation glyphs (glyphs.h \x01..\x06) are now turned into pixfont's: they were drawn as the menu's section
  arrows before.
- Not changed: the game screens we rewrite in the machines' own fonts (Hover Bovver's "X OR F1", Batalyx's rows,
  Metagalactic Llamas', Mama Llama's tips) keep Xbox letters - those fonts have no PlayStation symbols. The Tempest /
  Lightsynth / Gridrunner-PC programs (their originals; GR2018's mods already read a DualSense: dualsense_glfw.h),
  touchHLE (SDL2 reads it), the Steam games (Steam Input).

## Starting and leaving the Steam games (2027-01-01; owner-tested)
- RUN BY STEAM, THE LAUNCHER STAYS IN STEAM (since 1.4.3): Steam Input, the Steam button and the overlay work in it and in
  our games. 1.4.1 and 1.4.2 left Steam at the start: the Steam Controller then had Steam's desktop layout (413080 in
  logs\controller_ui.txt: keyboard and mouse) while SDL read the pad itself too, and no Steam button (owner, 2027-01-01).
- ONLY FOR A STEAM GAME does it step out (lwin: THE LAUNCHER RUN BY STEAM): started while Steam counts us as running, the
  game got Steam's overlay opened in the launcher, and the pad stayed with it after the game (ClientUI, 769). Explorer
  starts a second launcher outside Steam (--steam-game= --back-to= --after=; its log launcher_steam.log; no pads opened)
  and the first quits; the second waits for Steam to let go (the registry's RunningAppID), starts the game through Steam,
  waits for its end, has Steam start us again (steam://rungameid/<ours>) and quits; what it has to say goes over in the
  setting steam_return. Not under Proton. Tried and dropped: starting the games' programs ourselves - no Steam Input, no overlay.
- STARTED OUTSIDE STEAM: one launcher throughout; the pad read directly, the Steam games through Steam.
- Measured with real Steam, Gridrunner Revolution, both ways (the pad connected: a Steam Controller): about 3 s from the
  game's end to the launcher in front. The pads to be tried by hand: PLAN.md.
- steam://launch/<id>/0 (no "which one" question, no "Launching..." window); Gridrunner 2018 keeps rungameid (the
  player's DirectX / OpenGL / VR choice), as does everything under Proton.
- Polybius, Moose Life: their start dialog answered by src/introskip's xinput1_4.dll from start_choice.txt (one start;
  the helper deletes it; settings polybius_start, moose_start). The museum puts its own xinput1_4.dll there: each copies
  its own when it differs.
- A press seen twice (the mosaic moved two tiles after Polybius; not reproduced): the same button from another pad
  within 80 ms is dropped.
- A BLUETOOTH DUALSENSE in its full report mode (0x31: Steam or any program may switch it, until it is turned off) gives
  DirectInput nothing. src/ps_dinput.h: Space Giraffe's and Revolution's helpers read it from HID, as an Xbox pad; with
  Steam Input's virtual pad there, only if that one stays silent.
- SILENT GAMES: Windows keeps a program's volume between runs, so the museum's 0 outlasted it (Space Giraffe, Minotaur
  Arcade). Put back as the museum goes and at the next start: sg_volume.txt, src/session_level.h.
- Revolution's title a still picture (the ox) though "3.0": most likely a bad Media\shaders.bin, the game's compiled
  shaders. It is rebuilt when the graphics card's ID in %APPDATA%\GridRunnerRev\globalsettings.dat (16 bytes at 0x20)
  doesn't match; how it went bad is not known.

## Master volume for every game (2026-12-15, owner: "yes let's do master volume now")
- One source: the launcher's menu, SOUND: "Master volume (every game)" (master_volume, 0-150%) and "Even out the
  games' loudness" (even_loudness), in userdata\launcher_settings.txt. How each program gets them:
  - read from that file directly (volume::Init): retro8 (every 8-bit version), sgr.exe (Super Gridrunner).
  - on the command line, --master / --even: llamatron.exe (Llamasoft on the Atari: a gain on top of its own squared
    "volume"; --even over its volume_normalise; passed on to d2k.exe as it was) and d2k.exe (Defender 2000).
  - in their own folder's userdata\launcher_settings.txt, set before each start (ShareVolume: our two keys, the file's
    other lines kept): the Tempest programs (tempest\userdata: t2k, t2k_native, t3k, txk, the TxK PC beta's helper)
    and the Lightsynth ones (lightsynth\userdata: psychedelia, colourspace, vlm, lightsynth.exe) - their sources
    unchanged (their volume.cpp reads those keys for their own launchers). Checked: Psychedelia logs master 0.50.
  - Neon: --neon_audio_volume (percent, 100 at most: its own limit).
  - the Minotaur games (touchHLE's volume) and Deflex / Hover Bovver 2 (pcvm.txt): already.
  - Minotaur Rescue VR: mrvr_helper.txt volume=, set on FMOD's master channel group after FMOD starts
    (FMOD_System_GetMasterChannelGroup / FMOD_ChannelGroup_SetVolume; FMOD Ex: the C++ System is the C handle).
- Not reached (they need their originals' change first, CLAUDE.md): Trip-A-Tron and Colourspace ST (tripatron.exe:
  only its own "volume" - C:\Lightsynth), Gridrunner++ (no volume option - a patch in C:\Gridrunner). The Steam games
  keep their own volume. The light synths' music is the PC's own (loopback): nothing of ours to turn down.
- Checked: llamatron at --master=0.5 records at exactly half the level (rms 1291 -> 645).
- Evening out: src/volume.cpp had 16 of the 82 8-bit versions measured; the other 64 now too (tools/loudness_8bit.py:
  100 s of busy random play, A every 4 s, frames 600-6000, BS.1770). All to k8Bit (-23 LUFS). Most come down (the
  VIC-20 ones ~9-11 dB); Hover Bovver A8 comes up 7.9 dB, AMC A8 0.7, Superdeflex 0.3. 3D Labyrinth has no sound
  (left at x1). Batalyx: random play stays on its quiet title - LB (the next sub-game) at frame 400 for the native;
  the emulated one (never shown: the tile runs the native) takes the native's level.
- The smoke run: the light synths' checks (pictures that follow the music) pass while at least one picture is drawn -
  Colourspace and Colourspace ST had each failed once on a blank moment; Colourspace ST has two pictures now.

## The new games native (2026-12-15, owner: "give these new games native versions to make them as smooth as possible")

### Blitzkrieg (VIC-20): blitz20_view
- Pass clock at line 200 (the bomber's loop, 200-300; the mean of the last 64 passes, starting at 60000 cycles): the
  pass had its own delay (line 270) and, with a bomb falling, two GOSUB 2000s - it hitched while a bomb fell.
- blitz20_view (cell_view): the bomber's three pieces (cells P+1..P+3, characters 60-62) and the bomb (PB, 46), read
  from BASIC's variables; all `always` (BASIC erases, then draws). Step times guessed 12 / 6 frames until measured (a
  glide only learns from gaps under 2.5 x its guess). The bomb's two uneven moves a pass still show as a short hold
  every 16 px (a lead in the cell view could take it out).
- Space held 24 frames for A / B / X in play (6 was shorter than a pass: taps missed). A skips the title's wait (8040-8060).

### zxlite: a 48K Spectrum of our own (src/native/zxlite.*)
- Z80: floooh/chips' z80.h (zlib licence; tools/get_third_party.sh fetches third_party/chips @ 7ef8776f). Fuse's z80
  is GPL: not linked into retro8 (Fuse stays a DLL core for the emulated versions).
- The ROM: Fuse's copy of the 48K ROM (Amstrad: free to distribute with emulators), copied to build\roms\zx by CMake.
- The machine: 69888 T-states a frame (50.08 Hz), the interrupt held 32 T-states at the frame's start (IM 1), memory
  contention (6,5,4,3,2,1,0,0 from T 14335, 128 T of each 224-T line, 192 lines) and the ULA port's; keyboard on port
  $FE (8 half-rows; PC cursor keys / backspace = CAPS SHIFT + 5-8 / 0), the border, the beeper (bit 4, integrated over
  each 48 kHz sample, a DC-blocking high-pass), Kempston on $1F. Fuse's palette (normal 0xC6, bright 0xFF). The picture:
  256 x 192 in a 32 / 24 border (320 x 240).
- .z80 snapshots v1 / v2 / v3 (48K pages 8, 4, 5; ED ED n b runs).
- Checked against Fuse: the titles the same, Superdeflex's steps at the same frames (gaps 1/7/2/7 both), the beeper's
  peaks the same (rms ~35% higher: our high-pass).
- Its pass clock is a BASIC line's, as vic20lite's (PPC, 23621): the ROM's BEEPER ($03B5-$03F7) runs in real time
  outside the shares, so a tone keeps its pitch and length.
- For views: NumVar (BASIC's variables: one-letter / long names, FOR loops; strings and arrays skipped), CellShows /
  CellInk / RenderScreen / DrawGlyph (the cell view's screen: a cell "shows" a character when its 8 bytes are the
  character's in the game's font (CHARS) or UDGs), TimeNow (the observer's clock), SetMarkPc / MarkTime (the clock at a
  routine's opcode fetch).
- A string's change moves BASIC's variables (the interpreter deletes and re-makes it at the end): for a moment one
  isn't found. Views keep the last values read.

### The cell view on two machines
- cellview::Screen (cell_view.h): the machine's text screen as function pointers; nullptr in a Def = the VIC-20's
  (every VIC-20 view unchanged: the smoke run's pictures the same), cellview::kZxScreen (zx_screen.cpp) the Spectrum's.
- Glyph.ink (a piece's own colour: Chico's head vanished a frame while the game's PRINT had set the cell's character
  but not its colour) and Glyph.hide_only / Obj::Hide (cells hidden where the screen shows them, never drawn: a thing's
  old cells the game hasn't erased yet).

### Superdeflex native: sdfx_view
- Pass clock at line 300 (Sid's loop, 300-700; ~9 frames a pass on level 1).
- Sid (the ball, "O" in the game's font, OVER 1): at (by, bx), glided a cell a pass; his old cell (oy, ox) hidden
  until line 500 erases it. He blinked off a frame or two every step (erased at 500, drawn at 600); now he glides
  about 1 px a frame. A bounce (two cells, an L) glides straight. Only in play's lines (300-960, 1000-1020, 4000-4520,
  7000-7150).

### Headbangers Heaven native: hbh_view
- Pass clock at line 600 (where it reads N / M), not 500: from 500 the work before 600 varies (hammers printed at
  random), so Chico's steps came 9.5 and 14.5 frames apart in turn; from 600 every step is a pass apart.
- Chico: 3 x 3 cells at rows 16-18 from px, two poses by st (2: a / bcd / hgf, 1: a / ecf / egi), the bag "+" at px+3
  while cash; each piece in its colour (INK 6 / 5 / 3 / 4); his hidden cells show "*" in black ink (as the game
  erases him); his old cells (ox) hidden, either pose, until line 1050 redraws him.
- The hammers: BRIGHT attributes (the screen is all "*", black on black). The routine at USR "a" + 46 ($FF86: clear
  row 20's attributes, then rows 0-19 each moved down a row where bright - one landing on a coloured cell clears both)
  runs once a pass at line 510. Drawn here above their cells, coming down to them: the lift starts at 8 px (plus what
  was left) at the routine's start (SetMarkPc) and falls to 0 over the measured time between moves (a slow average) -
  no jump when a move comes early or late; a long pass shows as a short hold.
- Only in play's lines (500-700, 1000-1190, 2000-2020, 3500, 5000-5030).

## The Lightsynth Collection folded in (2026-12-14; C:\Lightsynth at f5ea498, owner's choices in CLAUDE.md)
- Copied as the other folds (tracked files, no history): src/ -> src/lightsynth (tripatron/, neon/, neonrev/ under it),
  res/ -> res/lightsynth, tools/ -> tools/lightsynth, Art/ -> art/lightsynth, licenses/ -> licenses/lightsynth, its
  CLAUDE / PLAN / README / CMakeLists / build.bat / .gitignore -> docs/lightsynth. Its third_party not copied: SDL and
  miniaudio are ours, miniz from virtualjaguar's libchdr, the vice x64 core from tools/build_cores.sh (x64 now in its
  default list). Game files: C:\Lightsynth\Private -> Lightsynth\ (git-ignored; its NeonRev research notes left).
  Every program looks in Private\ AND Lightsynth\ up the tree (Trip-A-Tron only takes a Lightsynth\ holding a
  Trip-A-Tron\: another of the name - C:\Lightsynth itself - made its disk search walk a whole repo and crash).
- Build: cmake/lightsynth.cmake -> build\lightsynth\ (psychedelia, colourspace + the two cores, vlm, vlm2,
  lightsynth.exe, Trip-A-Tron\tripatron.exe on its own Musashi build). Neon Rev's 32-bit d3d9.dll: its build.bat from
  ours -> build\lightsynth\Neon Rev. Neon: src\lightsynth\neon\Tools\package_portable.ps1 (ReXGlue codegen of
  dash.xex, trim.py, lite.py, the trimmed build -> neon\dist\Neon; cmake copies it to build\lightsynth\Neon). Its
  ReXGlue SDK (a build tool: codegen + headers; neon.exe carries none of its runtime) was COPIED from
  C:\Lightsynth\neon\third_party (owner); tools/lightsynth/get_neon_sdk.sh + build_neon_sdk.bat would fetch and
  build it (pinned commit + the 11 patches, 0001-0010 from GalagaRecomp) - never run.
- Checked: our builds against Lightsynth's, frame for frame headless (Psychedelia, Colourspace, VLM, VLM-2,
  Trip-A-Tron, Colourspace ST); neon_core.xex identical; Neon Rev's dll the same size. Neon runs as the tile starts it.
- The tiles (src/lightsynth/ls_tiles: the table; launcher.cpp only adds rows + three hooks): Psychedelia (1984),
  Colourspace (1985), Colourspace ST (1986), Trip-A-Tron (1988, moved off llamatron.exe: tripatron.exe
  --program=TRIP.PRG), the VLM (1995), VLM-2 (2000, new machine NUON), Neon (2005, new machine XBOX 360), Neon Rev
  (2009: Gridrunner Revolution's date; needs it installed), the Lightshow (2026). Each keeps its own CRT look: its
  own code and defaults, its settings in lightsynth\userdata (shared with the show). Neon Rev and the Lightshow run
  through lightsynth.exe --from-launcher (--run=nrev / --lightshow): hosted, it quits when they end (checked: an 8 s
  show quit back by itself; NOTE the show includes Neon Rev, so it starts Gridrunner Revolution off-screen - its
  folder put back as it was).
- Info panel (list view): each synth's history card (its launcher's, copied by script) and its manual
  (Lightsynth\manuals\<prog>.txt: csp, cst, neon, trip), word-wrapped under the facts; the right stick scrolls.
- Drop: nuon.zip / NUON.CD / nuon.bin -> vlm2.exe --install=; dash.xex -> neon.exe --neon_install=; a zip tries both
  (lstiles::Drop, its output in userdata\logs\<id>_install.txt). Not tried here (both installed already).
- Art: covers = Lightsynth's panels (C:\Lightsynth\Art\panels, 1200x1600 -> 900x1200); icons = its Windows icons
  (res/lightsynth/icons, tools/mosaic_icons.py LIGHTSYNTH; Colourspace ST: tripatron's; Trip-A-Tron keeps the
  owner's llama). Colours: Lightsynth's launcher's.

## The Tempest Collection folded in (2026-12-14; C:\Tempest2k at fccbe2e, owner's choices in CLAUDE.md)
- Copied as the other folds (tracked files, no history; tp copy script): src/ + tests/ -> src/tempest (tests/ under
  it), cmake/ -> cmake/tempest, res/ tools/ docs/ art/ -> <x>/tempest, its CLAUDE / NOTES / PLAN / REMASTER /
  AUTOMATION / README / CMakeLists / build.bat / .gitignore / .gitattributes -> docs/tempest; third_party/virtualjaguar,
  NuanceResurrection, miniz, libsndfile -> third_party/tempest; its patches -> third_party/patches/sdl and
  tempest-vita3k-libretro.
- ARCADE TEMPEST DROPPED (owner: "It's Tempest but not Llamasoft"): t81_*.cpp, its MAME core, patches and build_mame.sh
  removed after copying; tempest.zip not kept.
- SDL: its GPU renderer patch (vertex uploads append within a command buffer; no mid-picture stalls in native T2K)
  applied to OUR SDL (patch -p1: git apply inside our repo silently skips paths outside the cwd) and in
  tools/get_third_party.sh. Our programs all share it.
- Build: cmake/tempest.cmake -> build\tempest\ (t2k, t2k_native, t3k, txk + its tests in ctest). Its Virtual Jaguar
  differs from Defender 2000's in 4 files (tom/gpu.c/h, m68000/m68kinterface.c/h): VJCore.cmake read, its targets
  renamed tvj_core / tvj_libchdr, included - both copies build. vita3k_libretro.dll copied from C:\Tempest2k's build
  (identical hash) into third_party/tempest/cores (git-ignored); tools/tempest/get_vita3k.sh + build_vita3k.bat would
  remake it. lr_host.cpp uses vice-libretro's libretro.h (the standard header; every name it uses is there).
  Helpers (32-bit, build.bat): sg d3d9.dll, t4k xinput1_3/1_4, txkpc xinput1_3 -> build\tempest\sg, t4k, txkpc; our
  Space Giraffe / Tempest 4000 tiles now take them from there (were the Tempest play folder's).
- build.bat: every 32-bit helper now runs in its own cmd - vcvars32 over and over overflowed the command line and the
  later helpers failed silently (exit 255; Neon Rev's had not been built by build.bat since the Lightsynth fold).
- Game files: the play folder's game\ (C:\JohnGames\TempestCollection, copied read-only) + vita_firmware -> Tempest\.
  Each program also looks in <repo>\Tempest (THREE folders up: SDL_GetBasePath ends in a slash).
- Tiles (src/tempest/tempest_tiles: versions, needs, start, cards - the Tempest launcher's code): TEMPEST 2000 (X:
  NATIVE t2k_native.exe / JAGUAR t2k.exe / TEMPEST 2500 --t2500), TEMPEST 3000 (t3k.exe), TxK (PS VITA txk.exe / PC
  BETA / PC BETA VR: Frogacuda's TxKLauncher.exe, our helper copied into its game copy, Wine overrides, start log in
  build\tempest\userdata\logs). Each version's status comes from ttiles::Missing (a tile with no status so X can
  still switch). Cards (its INFO text) in the info panel, Space Giraffe's and Tempest 4000's too. Catalogue: T2K 1994
  Jaguar, T3K 2000 Nuon, TxK 2014-02 PS Vita + PC beta 2015-01 (new machine PS VITA).
- Checked: t2k headless (cartridge from Tempest\), native T2K 20 s, t3k's scripted check (the .nuz; its menu), TxK to
  its score table headless (its first run here crashed once - heap corruption after 30 ticks - and never again, a
  fresh system\ included), ctest 6/6 (t3k_disc_warm now given Tempest\Tempest 3000.nuz: it reads the disc). Not
  tried: the PC beta / VR (a window on the owner's screen), the helpers in their Steam games.
- Space Horse (owner 2026-12-14): TEMPEST 2500 left Tempest 2000's versions for a tile of its own, "t2500" (TEMPEST
  2500: SPACE HORSE, by Frogacuda and jedeyesniv, PC, December 2026 - our bonus mode; series Tempest + Light synths).
  Inside tempest_tiles it is still t2k's version t2500 (SpaceHorse() maps it: t2k_native.exe --t2500, the cartridge
  + VirtualLightMachine.jag needed). Its info page ("how it works mixing T2K and VLM1") from the Tempest NOTES of
  2026-12-09: the VLM behind the web, fed by the music, a random effect a web (Y swaps; vetoed effects never), the
  claw on the VLM's d-pad (34 of 81 effects follow it), see-through web, the black hole warp, credits. A saved
  ver_t2k = t2500 falls back to NATIVE.
- Mosaic icons (owner: "use the claws"): each game's lives claw, cut from in-play shots by
  tools/tempest/claw_icons.py into art/claws (T2K native with the CRT off at 1280x960; T3K --check-combat at
  1600x1200 with one life left - two lives overlap; TxK headless, yellow keyed off the web). Space Horse: T2K's claw
  solid in magenta-to-acid-green with a pink bloom over cyan / magenta rings (tools/mosaic_icons.py do_space_horse).
- Owner's saves (2026-12-14, "copy my Tempest saves over"): C:\JohnGames\TempestCollection\userdata copied (read
  only) into build\tempest\userdata, where every Tempest program looks by default: settings, T2K / native T2K
  eeproms, save states, T3K progress / scores / settings, TxK (vita3k\ux0 savedata) and its PC beta (txk_pc, settings,
  states), the scores backup. Left out: arcade Tempest's settings and MAME folder, the old launcher's settings, logs,
  .bak files and the Syncthing sync-conflict copies. 170 files, 330 MB.
  THE PLAY FOLDER had none of it (packaging gives no userdata; owner 2026-12-19: TxK PC showed levels 1-3). Copied
  from build\tempest\userdata into C:\JohnGames\LlamasoftMuseumCollection\tempest\userdata that day, nothing
  overwritten but TxK PC's debug_savedata.dat (the old one: logs\play_folder_before_saves_2026-12-19): the eeproms,
  T3K progress / scores, T2K states, TxK's Vita save + scores backup + txk_settings. Not the TxK PC states (a state
  loads only where the data folder's path is as long as the saving one's) nor the other settings.
- T3K disc compression offer (owner 2026-12-14): the Tempest launcher's, in ttiles::DiscOffer (t3k_compress.cpp +
  stb_vorbis built into llamasoft.exe; libsndfile_x64.dll from build\tempest). Starting Tempest 3000 with an .iso /
  .mdf / .img and no .nuz (the first of the game folders with either): "compress?" (A yes, B no = never again:
  t3k_offer_compress), the progress (B cancels), then "delete the image?" (t3k_offer_delete), then the game. Back menu:
  "Compress the Tempest 3000 disc" while an image is uncompressed (asks again, starts nothing). Test switch
  --disc-test=<answers> [--disc-shots=<prefix>] (y / n / c; exits instead of starting the game).
  Checked with C:\Tempest2k's .iso copied to build\tempest\game (removed after): yy - 743 MB -> 195.5 MB in 33 s,
  t3k_disc_warm_test passes on it (19 tracks, warm = cold), the .iso deleted, the game would start; the result is the
  owner's .nuz to the byte except the Ogg pages' serial numbers and checksums (random per encode); yc - cancelled,
  only the .iso left; n - the game starts, never asked again; only the .nuz there - no question. (C:\JohnGames\TempestCollection\userdata,
  not copied).
- Mosaic (owner 2026-12-14): 12 columns x 6 rows on 16:9 - all 66 games on one screen, no scrolling. Grid and mosaic
  take their columns from the width as on 16:9 even on 16:10 / 4:3 ("deeper, not narrower"): max(w/h, 16/9).

## Syncing from the original collections (2026-12-14; CLAUDE.md "where bugs get fixed")
- tools/sync_from.py + tools/sync/collections.json (per collection: repo, synced commit, map of its folders to ours,
  by_hand = parts merged into shared code here, dropped = not brought over). --coverage checks a map against the
  original's files at the sync point: tempest 1682 mapped / 5 by hand / 8 dropped (arcade Tempest); lightsynth 415 /
  338 (its third_party: ours); gridrunner 62 / 180 (its shared src, native, games8 = this repo's template) / 15
  dropped (art sources, grios); atari 565 / 8. Every file is classified.
- How it applies: the original's COMMITTED changes since 'synced', one file at a time with paths rewritten, applied
  with git apply --3way. The original's version of each file is first written into our object store (git hash-object
  -w; a loose object, nothing committed) so the three-way merge works on files we edited here (otherwise git falls
  back to a plain patch and refuses on overlap). Clean -> 'synced' moves to the original's HEAD; otherwise conflicts
  / by-hand files listed, then --mark. Patches kept in logs\sync.
- Tested on scratch clones (C:\Tempest2k and this repo, cloned; neither touched): a fix to t3k_main.cpp (a file we
  edited) merged beside our edit; a new file came over; CMakeLists went to the by-hand patch; a fix to the very line
  we changed came out as an ordinary <<<<<<< ours / theirs conflict.

## Minotaur Rescue VR (2014 PC beta, folded in 2026-12-14)
- Yak & Giles's Oculus Rift DK1 demo, PC BETA 1.01 (credits "March 2014"; exe built 9 May 2014, for the Blackpool 2014
  show). The owner's copy in Minotaur\MinotaurRescueVR (not in git). 32-bit, D3D9 + D3DX9_43, FMOD; ASLR (addresses
  below are the file's, base 0x400000). Licence CC BY-NC-ND 3.0 (shipping: the owner's call).
- Our helper: src/minotaur/mrvr/mrvr_helper.cpp -> build\mrvr\d3d9.dll (tools/minotaur/build_mrvr.bat, from build.bat);
  the launcher's tile (src/minotaur/mrvr/mrvr.cpp) copies it beside the exe and writes mrvr_helper.txt (fov, shot).
  Log: mrvr_helper.log beside the exe. MRVR_TEST=x,y[,rx] = a held stick for scripted runs (and a per-second log).
- Found in the exe:
  - View: yaw float at 0x444050, pitch at 0x443ffc (what the mouse moves, 1/360 rad per pixel; pitch clamped
    +-1.539 there only). The cursor sits at x = pi - yaw, y = -pitch. Flat / Rift view: byte 0x443f9f (1 = Rift, P
    toggles). Q: WM_CHAR 'q' frees sound and D3D and quits.
  - Camera: PerspectiveFovRH, 80 deg vertical in the flat view (1.3963), 125.9 in the Rift's.
  - astShip (vtable 0x4326d4, update slot 1 = 0x40e590): control mode at ship + 0x193d, from engine + 0xd6b per level
    (engine = ship + 0xf7). 0 / 1 gaze (the ship chases the cursor: the "elastic"), 2 rotate and thrust, 3 the PS Vita's
    stick: the pad block at engine + 0x368 (floats +2 / +6 the left stick, buttons +0x146), never filled on PC;
    heading = the stick's direction, thrust a constant 0.1 (0x43158c, loaded at 0x40f06f), auto fire. Ship x / y are
    angles on the sphere (doubles +4 / +0xc, velocity +0x1c / +0x24, angle +0x5c; 3D position +0xd3/db/e3 - the view
    points at minus it). Mode 2's height band (+0x1965 / 0x1969: 0.96 / -0.66) does not bind mode 3.
  - Where things are drawn (0x4122b0 / 0x412740): at x2 = x plus the world's spin (engine + 0xd67, a float), y2 = y
    (the ship's: + 0x111 / 0x119), 3D r (sin x2 cos y2, sin y2, cos x2 cos y2) - drawn turned half a turn about X:
    from the view it is at Seen(x2, y2) = (cos y2 sin x2, -sin y2, -cos y2 cos x2), where the cursor puts the middle
    of the view (x = pi - yaw, y = -pitch). In the stick mode the ship's update turns the spin against its sideways
    speed (0x40e921: spin -= ratio * x velocity): the ship stays put and the world turns under it. A camera following
    x itself turned as well - the "camera loses the ship" moving sideways (owner 2026-12-14). Top speed: ship + 0x198d
    (0.02).
  - Fire (0x40dea0): toward the cursor (engine + 0x39c / 0x3a0, from ship + 0x111 / + 0xc).
  - Trails (ship, rocks, shots): 0x412920, a point sprite per trail position sized 24 (0x432ee0, loaded at 0x41296d)
    down to 0; the shader halves it to pixels. basicShot's vtable 0x432734 (draw slot 2).
    THE SHOTS' SIZE GOES WITH THE PICTURE'S (2026-12-27, owner: in the museum "our player bullets are too thick ...
    2-3x too big"): pixels whatever the picture's size, and shot = 4 was chosen at 2160 lines; the museum's picture is
    1080 at most - twice as thick. Now the setting x the picture's lines / 2160 (g_shot_lines; the log says it).
  - pcursor (vtable 0x4324fc, update slot 1) runs every frame, menus and play: the helper's per-frame hook.
  - Things: x / y / depth doubles at +4 / +0xc / +0x14, their speeds at +0x1c / +0x24 / +0x2c; state at +0xfb.
    astRock (vtable 0x43249c, update 0x416b80): state 2 comes in from depth 9 at 0.015 a frame to its settled depth
    (+0x1941, a float, 6.9-7.2 x 0.15 = about 1.05, the ship's shell), then state 1 flies, its update turning x / y
    at the edges and never touching depth; each rock's update counts itself into engine + 0x42e / 0x432 (the level
    waits for them). Saved speeds at +0x194d / 0x1955 / 0x195d (depth 0 at spawn), put back by its slot-10 routine.
  - Owner 2026-12-14, a stuck level (3?): no rocks or minotaurs on screen, the level never ending. Read from the
    running game: two rocks in state 1 with depth speeds 0.012 / 0.006 at depths 370 / 204, going out. What gave them
    the speed is not found yet (no rock code sets it). The helper now hooks the rock's update: a flying rock with a
    depth speed or more than 0.5 off its settled depth is put back there (logged "stray rock put back", 20 at most;
    rocks sit a few hundredths either side of it in play - a split's pieces keep their parent's).
    Owner 2026-12-15, stuck again: two small pieces (radius 0.03) flying out at depths 227 / 370 (speeds 0.013 /
    0.021), settled depth 0.014 - a freed shot's value at +0x1941 (the fire routine writes 0.014 there): a piece's
    fields are never set, it keeps what the heap left (the guard trusted only settled depths 0.5-2 and let them go).
    Now a flying rock with a settled depth off the shell gets 1.05 (7 x 0.15), its depth speed and saved depth speed
    (+0x195d, restored when hit) cleared.
  - astShip states (+0xfb, its update 0x40e590): 0 flying; 1 dying; then a life off (engine + 0x3d2; engine + 0x14
    set = no loss, and no hits) and 2: back at the view's middle (x = -spin, y = 0), out from depth 0 to its shell, then
    0; 3 = game over (engine + 0xd66 = 1). Slot 9 = 0x40e1f0, its hit routine (thiscall, the other thing; ret 4):
    a collision sets state 1. Owner 2026-12-14: game over is not play for the helper (its options are picked by
    looking: the stick moves the view again); the camera follows the ship in state 2 too (it stood still, then swung
    across to the ship: "we rotated through the field"); 2 s invincible on flying again (2 -> 0): slot 9 skipped, the
    ship blinking (slot 2 skipped 5 frames in 10).
  - Menus pick by gaze: confirmSelector (vtable 0x4330b4, update 0x415630; "RETURN" at game over) reads the cursor at
    engine + 0x39c / 0x3a0 - the same fields our helper fills with the ship's aim; the ship still updates at game
    over, so the aim is now written only in states 0 / 2 (game over's RETURN was unpickable). The stick's look off
    play 0.018 a frame (was 0.03, "super twitchy"). Thrust curved: 0.1 x (0.1 + 0.9 t^2.2) of the push past the
    dead zone (was 0.25 + 0.75 t; half a push 30%, was 60%).
  - Triggers (owner 2026-12-14): LT brakes, RT boosts, both through the top speed (ship + 0x198d; the game scales the
    speed down to it at 0x40eb71 and the like): base x (1 - LT) x (1 + 0.4 RT^2), 5% dead zone each. A full LT holds
    the ship still while the stick still turns it (mode 3's heading is the stick's). Braking lowers the cap at most
    0.15 x base a frame below the speed (about 1/3 s from full to still). Info panel: catalogue::HowTo
    "mino_rescue_vr" (the controls).
  - Menus compare the cursor's x (pcursor + 4, from the yaw) with their items' x unwrapped. Play's camera can leave
    the yaw a whole turn round (the owner's high score screen: cursor x 6.148, the letters -0.55..0.55: nothing
    pickable). Off play the helper now keeps the cursor's x within a half turn of 0, and its stick look no longer wraps
    the yaw. The cursor's x is -pi - yaw (read live): the first version moved the yaw the wrong way - each frame a turn
    further out, the yaw running away (-85000, 750 a second: the view "pulling left", game over's RETURN out of reach
    again; owner 2026-12-15). Now whole turns are added to the yaw, all at once.
  - Sound (owner: each minotaur pickup silent and the whole mix cut for about half a second): OUR bug. astShip's
    vtable (0x4326d4) has slots 0-9 (9 = 0x40e1f0, the hit routine); the dword after it, 0.3f at 0x4326fc, is a
    float constant - the pickup grunt's volume (0x4187ed). The invincibility hook had been put in "slot 10", writing a
    pointer there: the grunt (0.43 s) played at volume 2.9e29 and deafened the mix. Now slot 9 (and invincibility
    works: it never had). Found by logging the game's play (0x408920: thiscall id, x, y, z, volume, ?; ret 0x18).
    Sound map: ids 0-3 minoget 1-4, 4/5 boom, 6 lvlend, 7 exp06, 8 mirrorkill, 9 warpout, 10 amen,
    11 bigsaucerloop, 12 om, 13-16 grunt 1-4, 17 slam, 18 saucer_fire, 19 cowMoo, 20 monster, 21 gameover, 22-25 hit,
    26 select, 27 sonar, 28 bonus, 29 mindthegap, 30 shipstart, 31 moretea, 32 astland, 33 tada (the table at
    0x441fc8). The sound object ([0x443bc0]): +0 count, +0xc per-sound counts (at most 6 each), +0x10c 64 channel
    slots, +0x30c their ids; freed by FMOD's END callback (0x4088f0 -> 0x4083e0). FMOD starts with 32 channels
    (0x410764); the helper gives it 256 and 128 real voices, and frees any slot whose channel stopped once a second
    (guards; the owner's logs showed at most 18 playing, no virtual voices).
  - Saucers (owner 2026-12-15: one they "cannot shoot", and flying through it killed neither): saucer's vtable 0x4324c8
    (update 0x418e70, hit slot 9 = 0x4189c0: the explosion, its loop sound stopped). Collisions are one routine,
    0x412000(A, list, scale, filter): the 3D positions (+0xd3, three doubles) nearer than (A + 0x98 + B + 0x98) x scale
    -> A's slot 9 (B), B's slot 8 (A). Rocks and saucers test engine + 0x19 (the shots; scale 1); the ship tests
    engine + 0x25 (rocks, minotaurs, saucers - all made into it at 0x40ca65) and + 0x1d, scale 0.95. Radii: thing
    default 0.045 (0x432770; ship, shots), rocks 0.03-0.105, the saucer 0.015 (0x432f68, also the enemy bullets'; set
    at 0x4168e4). Read live: the saucers at the ship's shell (depth 1.041 vs the shots' 1.050), its depth = +0x1954 -
    0.3 x the swoop +0x1958; shots ~0.01 a step, moved twice a frame (no tunnelling). So a hit needed a shot within
    0.06 (3 degrees) of its middle - the original's gaze aim put shots exactly where you looked; the pad's heading
    can't. The helper now makes the saucer's radius 0.045 (the fld at 0x4168e4 repointed; the radius is read only by
    the collision test, never drawn).
- What the helper does (owner 2026-12-14): starts in the flat view; FOV 80 on the menus (laid out for it), kept at 80
  in play too (setting fov; 80 the owner's choice from their zoom, 2026-12-14); pad: mode 3 fed an iOS-like eased heading (turn 0.2 a frame, the short way) and a thrust from
  the push (dead 0.2, 25-100%); top speed 60% of the game's times the speed setting (owner: "reduce the top speed by
  around 40% and then have a slider"); shots fired where the ship points; the camera follows the ship where it is
  drawn (Seen(x2, y2), from the game's eye - LookAtRH's: it moves a little with the view, a head on a neck) in 3D on
  a light spring, no pole limit (owner: "moving freely around the sphere looks awesome"), as yaw / pitch the nearer of
  the two ways to write it, counter-rolled by the yaw's swing near a pole; the right stick rolls the camera (a roll in
  the projection) and its up / down zooms (the field of view 30-100, up in; owner 2026-12-14; kept between games in mrvr_helper_zoom.txt beside the exe;
  R3 levels and unzooms); the left stick's screen directions go onto the sphere at the ship (x2 / y2), the
  player's own rolling since the stick was pushed left out until it is let go, so rolling never turns the ship (owner:
  as old Resident Evil cameras); the crosshair hidden in play (setting crosshair, default off: pcursor's draw, vtable
  slot 3); menus: the left stick moves the view (look at an option, then OK; setting invert). Shots' trail 4x
  (setting shot). The pad takes over once used; mouse gaze play is unchanged without it. The helper reads
  mrvr_helper.txt again when it changes.
- Borderless fullscreen (owner 2026-12-14): the game asks Direct3D for exclusive fullscreen at the desktop's size; the
  helper (IDirect3D9::CreateDevice, IDirect3DDevice9::Reset, vtable slot 16 each) makes it a windowed device in a
  borderless popup over the whole monitor, the picture at the monitor's size and the flat camera's shape from it.
  MRVR_EXCLUSIVE=1 leaves the game's own.
- Our menu over it (Back / Esc, as the other hosted games): Ship (top speed 0.25-1.5x, default 0.5: the owner's -
  30% of the game's own), View (invert up / down, crosshair,
  field of view 40-100, default 80, shot trails 1-6x): mrvr_* settings, written to mrvr_helper.txt on Resume. Return to launcher
  sends the game its Q (it ignores WM_CLOSE): it quits in about a second.
- Checked by script (MRVR_TEST): the ship within ~10 px of the middle flying sideways, up over a pole and on sideways
  past it; the speed cap (0.012); the menu over the game (--autostart=mino_rescue_vr --game-menu-at=12).

## Packaging (2026-12-17)
- The name (owner): LLAMASOFT MUSEUM (2026-12-23: "The" dropped - presumptuous) - the umbrella; the launcher = its Collection, the 3D walk = its museum.
  src/collection.h (kName, kExe = LlamasoftMuseum.exe). Two editions: `tools/package_collection.ps1 -Edition
  collection` (C:\JohnGames\LlamasoftMuseumCollection) and `-Edition museum` (C:\JohnGames\LlamasoftMuseum; needs
  build\museum\museum.exe - the Godot export, not made yet). -Release: dist\release\<name>\ + a dated zip, only the
  "ship" game files; refuses owner files / other game files.
- The play folder mirrors build\ (the launcher finds every program beside itself): the top exes, then cores system
  roms d2k_art grpp grrev ma touchhle mrvr lightsynth tempest pcvm, less build leftovers (*.pdb *.obj *.lib *.exp
  *.res *_test.exe), logs, every userdata\ (programs make their own), tempest\system (txk.exe links the Vita firmware
  in from Tempest\vita_firmware at start), tempest\build_txkpc, lightsynth\Neon\game (Neon's core: taken from the
  dashboard at start) and puae. Game files: each ONCE, a hard link to the repo's, in library\ (owner 2026-12-17: "tidy it into a library
  folder") at the table's paths (library\Vic\, Atari\, Tempest\, Lightsynth\, Minotaur\ ...). The first version put
  them in Game Files\ too, and at the top among the programs (Tempest\ = tempest\ on Windows): each file twice once
  copied to the Deck, owner: "over 2gb ... messy". Game Files\ (top) is empty, for files added later; the launcher
  sorts them into library\ (src/gamefiles.cpp: Top() = the play folder / the repo root; LibraryRoot() = Top\library
  in a play folder, the repo root in a build). Every program looks in library\ beside its own search places (retro8
  FindImage, llamatron / sgr / the launcher's AtariDir + SgrDirs + PcvmZip, minotaur::Dir, each Lightsynth and
  Tempest program, tempest_tiles / ls_tiles); the repo build is unchanged. A rerun keeps the play folder's userdata
  folders and Game Files\. Explorer counts a hard link's size at each name: on this disk the folder adds only its
  programs. THE MUSEUM still finds its files from the repo root (exhibit.gd / main.gd / ipad.gd / room4.gd:
  res://../..): the museum edition needs library\ there.
- Checked from the play folder (2026-12-17, library\): 1.3 GB as copied; --sort-game-files: nothing missing; retro8
  (VIC-20, Atari 8-bit, Spectrum), llamatron, sgr (ST, Amiga), psychedelia, vlm, vlm2, tripatron, t2k, txk each found
  its file in library\ and ran; the smoke run (the repo build) 102 ok.
- The play folder is synced with the Deck by Syncthing (owner 2026-12-17): a refresh deleted the whole folder and so
  its .stfolder (Syncthing's marker; put back). package_collection.ps1 now removes only what it makes (the exes, the
  programs' folders, art\ sounds\ steam_art\ library\ licences\ README.txt); everything else at the top stays -
  .stfolder / .stignore / .stversions, Game Files\, userdata\ - and the userdata\ folders inside the programs'
  folders are set aside and put back as before.
- The Deck (owner 2026-12-17): T2K ran 4:3 - t2k_native.exe reads fullscreen from tempest\userdata\settings.txt with 0
  as its default; the Tempest Collection's own launcher writes that file with fullscreen = 1, but folded in it never
  runs, so a fresh play folder started T2K as its 960 x 720 window (the Deck scaled it to fit). tempest_tiles Prepare
  now adds fullscreen = 1 when the file has no fullscreen line (a choice made with F11 is kept). Our fold's gap, not
  the original's: nothing to port back.
- Missed at first (owner's test: "game files needed for many games"): the launcher's own FindImage (its 8-bit tiles'
  check, a twin of retro8's) - library\ added. llamasoft.exe --list-tiles=F now writes each tile's status (5th column:
  "" = ready, + [missing ...]): the play folder's check - 0 not ready (an empty folder: 63 "game files needed").
- The art: tools/steam_art.py (was Gridrunner's): our own llama (a solid silhouette, 24 x 22 cells) and 5 x 7 letters on
  a dark orange field (170, 70, 20), each cell row with a scanline (its lower 40% at 70%) - the owner's brief: minimalist,
  in the spirit of 3D Labyrinth's Llamasoft flag. Steam tiles, flag_1600x1000.png, res/collection.ico. --edition=
  collection adds THE COLLECTION.
- THE LAYOUT (owner 2026-12-22: "clean up the play folder and structure it as best you can"): the top holds
  LlamasoftMuseum.exe, README.txt and Game Files\; everything else is in Collection\ (src/collection.h kInside), laid
  out as build\ is, so no program but the launcher knows. The launcher alone looks inside (gamefiles::Inside: base =
  Collection\ when its gamefiles.tsv is there); gamefiles::Top = the launcher's folder, for Game Files\; the museum:
  paths.gd top() / launcher(). Kept over making the exe a stub: Steam entries keep their path, no second process. SAVES
  FROM THE OLD LAYOUT: the packaging script moves every userdata\ inside; the launcher does the same at its start
  (never over one that is there) - the Deck's, should it start before Syncthing is done. Left out of museum\files now:
  film\ (1.9 GB of raw frames), models\src and the models as downloaded beside their museum\ copies.
- THE LICENCES (2026-12-22): tools/licences.py makes the folder: a table of every part (PARTS), each text from the
  part's own copy (or licences\texts here), touchHLE's from the program (--copyright: as built it is GPL 3, its source
  MPL 2), the museum's models from licences\models.tsv (author + link, read out of the files themselves). Nuance is NOT
  shipped (t3k.exe is native; no NUON DLL): its odd licence doesn't touch us. MRVR is CC BY-NC-ND 3.0.
- Open: SOURCE_URL in tools/licences.py (the public repository); github_art.py / more_art.py still Gridrunner's; the museum's export (its
  repo paths - Cippy, the artwork - packed).

## The launcher's overhaul (owner 2026-12-19; PLAN.md has the summary)
- THE BRIEF: base the look on the Steam key art (tools/steam_art.py: the minimalist sprite llama, rust red, scanlines);
  red / white the default, other colourways for sections, black or dark grey to break areas up; "a guide for the
  Museum, a sort of master codex"; "clean, readable, quick to navigate"; "lose the neon and rainbow theme and go for
  something more timeless and restrained, like a Nintendo product"; keep the icons, the Steam-like grid and the
  directory listing, lose the wide view (= the Strip of covers).
- THE ANSWERS (28 questions, the recommended option unless said): background rust red everywhere; clean sans
  throughout; scanlines on the red areas only; colourways mark areas of the launcher; first view Mosaic; game text on
  a page per game on a button; the look reaches the launcher's menus + the in-game menu of our games + Tempest /
  Lightsynth menus (as a theme the launcher passes, made in their originals); still and quiet; tap selects, tap again
  starts; touch on icons, shelves, footer buttons (menus stay pad / keys); all views loop both ways; reopens on the
  same shelf, game and version last STARTED; text = one Markdown file per tile, a short line + a few paragraphs,
  versions inside, OUR PAD AND KEYBOARD ONLY for controls (not the original machine's), plain curator with sources;
  every tile gets text; documents = manuals / inlays / instruction sheets + Llamasoft's own writing (NOT box art /
  adverts, NOT magazine press), from the known archives, gathered now and decided per document later; the library
  only gets its place; codex page = versions each startable + a screenshot or two + a facts box (NOT the game's
  settings); covers kept in new frames; old look removed; title = llama mark + "Llamasoft Museum"; the
  museum's door a fixed header button; the museum's plaques from the short line, wired in later; mock-ups first;
  subagents yes for text and documents; order QoL, look, text on a new branch.
- THE SMALL THINGS (2026-12-19, src/launcher.cpp + launcher_view.*):
  - The Strip view removed (enum, StripBody, the settings' choice); a saved view = strip shows the Mosaic. Default
    view mosaic (was grid).
  - Looping: a fresh press at an edge goes round - Mosaic / Grid: Left at the first game = the last, Right at the
    last = the first, Up in the top row = the foot of that column (the last game if the last row is short there), Down
    in the last row = the top of its column; List: Up at the first = the last and back. A HELD direction stops at
    the edge (no spinning round).
  - Opens on the game started last: setting last_game (saved in go()); the shelf, filter and version were kept
    already. No last_game (a first start), or it is not on the shelf shown: game 1. Was: Laser Zone, from the
    Gridrunner Collection's launcher - also after every shelf change, now the shelf's first game.
  - Touch / mouse: SDL gives a touch as the mouse. lview records what each Draw put where (AddHit: games in all
    three views, the shelf names, LB / RB beside them, the hint row's parts - HintRow, one function for the three
    views now); lview::HitAt. A tap (press and release on the same thing, no drag) on a game selects it, on the
    selected game starts it; a shelf name goes to that shelf; hint parts do what their button does. A drag of a
    row's height / the wheel moves the selection a row (the views follow the selection: no free scroll yet). The
    mouse pointer shows when a real mouse moves and hides at a key / pad press. Menus, the filter and the credits
    are not touched by it. NOT TRIED: a real finger on the Deck, a real mouse by hand.
  - Tests: llamasoft.exe --userdata=DIR (new: the launcher's own settings and logs there; before, every scripted run
    wrote build\userdata) and --script=<frame>:<what>,... (keys up / down / left / right / a / x / lb / rb / v, taps
    game<N> / shelf<N> / hint<N>; prints "state: sel N id ... shelf ... view ..."). Checked: Mosaic up 0 -> 60,
    left 0 -> 71 -> right 0, Grid up 0 -> 66, List up 0 -> 71 -> down 0, taps on game 5 / 7, shelf 3, the view and
    shelf hints, last_game = traxx -> sel 12, view = strip -> Mosaic. Smoke: the launcher's pictures approved again
    (they were from before the rename, on Laser Zone); the strip check and its pictures removed.
- THE TEXT, FIRST DRAFT (2026-12-19): docs/games/<tile id>.md for all 76 tiles (72 + the four links), by six
  drafting agents (8-bit A / B, Atari + PC, light synths, Tempest + Steam, Minotaur), format docs/games/README.md.
  tools/games_text.py: check (headings, Summary <= 110, Plaque 40-60 words, pad tokens, files vs the tile list),
  join (docs/games/ALL.md, ~69,000 words, in tile order), tocheck (docs/games/TO-CHECK.md: 407 points).
  CHECKED BY ME: the format (all 76 pass), every tile has a file, and against the code - the 8-bit default buttons
  (retro8 InstallControls: A / B / X / RB / RT fire, Start the start key), Andes Attack ST's thrust (remap.cpp: A /
  LT), and five Controls sections read through. CORRECTED: the second 8-bit batch's "original" versions said "in the
  VICE emulator" - the tile offers only the native version (launcher.cpp erases an emulated version with a native
  twin); "original" = Enhanced off. NOT CHECKED line by line: the other 70 Controls sections, the history.
  FOUND BY THE AGENTS: (1) the 8-bit games' keyboard is the machine's own (retro8: only Esc and F11 are ours), so
  "our keyboard" has nothing to describe there - the pages say a pad is needed, or give the machine's keys for the
  keyboard-only BASIC games (owner to decide the wording); (2) Jeff Minter's History of Llamasoft could not be
  fetched by any agent (llamasoft.co.uk timed out, archive.org copies not fetchable): the history rests on
  Wikipedia, C64-Wiki, Atarimania, the manuals we hold - no Minter quotation from the web anywhere; (3) catalogue
  years that disagree with outside sources: Andes Attack ST 1988 / 1989, Super Gridrunner ST 1989 / 1991, RMC ST
  1991 / 1992, Llamazap 1993 / 1995, Deflex + HB2 2002 (exe built April 2002) / 2000 (CLAUDE.md), Matrix VIC-20 and
  Gridrunner Atari 8-bit 1983 / 1982, the VLM 1995 / 1994, Syncro 1985 / 1984?; (4) possibly no pad button for
  Laser Zone's electro bolt, Gridrunner's title level select, Hellgate's F3 (players) - to look at in the games;
  (5) owner's calls: a text for More Minotaur Project at all (its maker did not want it publicised), GoatUp 2's
  level editor (untested, expected to fail: say so or hide it), Defender II's publisher (launcher "ARCADIA", ST News
  "ARC"), whether VirtualLightMachine.jag is bring-your-own.

### The restyle, first pass (2026-12-19)
- The mock-ups agreed (the header the shelves' darker red to the top; black at the bottom; the museum's door on R3).
- src/sansfont (shared kit): Inter built into the program (tools/sans_font.py -> src/sansfont_data.cpp, four weights
  cut to Latin + a few symbols, ~40 KB each; needs fontTools), read by stb_truetype (src/stb_truetype.h, copied from
  touchHLE's vendor folder), one small texture per glyph and size. Rich() draws {A} / {LB} as pills; Titled() turns
  the old look's capitals ("ATTACK OF THE MUTANT CAMELS") into written words - the launcher's and the menus' strings
  are still stored in capitals. No pads dependency (SetSay), so llamatron's blmenu can use it.
- src/launcher_view.cpp rewritten (the old one is in git up to this date): Field() = the red with scanlines, the
  header + shelves in the darker red, a black band with the game in focus and the hints; the three views, the
  prompt, the credits page, the starting screen. SetMotion and the per-game accent no longer do anything.
- src/menu.cpp's Draw rewritten in the same look (SetAccent kept, ignored); tools/atari/make_blmenu.py and
  cmake/atari.cmake follow (llamatron builds sansfont). Seen: the launcher's menu and filter, retro8's menu.
  NOT looked at yet: llamatron's and sgr's menus, the Deck's 1280x800, a PlayStation pad's glyphs.
- Tests: tap / loop script as before (same results); smoke run 102 passed headless; the launcher's five window
  pictures CHANGED as intended and NOT yet re-approved (the owner has not seen the look).
- Documents: the agent finished - quarantine\documents\INDEX.tsv (289 rows; 232 files, 133 MB; hashes checked
  against the files: no mismatch) + REPORT.md. For the owner to go through.

### The Deck: no launch options (2026-12-23)
- Owner: "the command line arguments Steam Deck needs to run Steam Games. Can we automate that process at all?" src/wine_prefix.*
  (its head: how): before a Steam game starts, HKCU\Software\Wine\AppDefaults\<exe>\DllOverrides is written into that game's
  own steamapps\compatdata\<app>\pfx\user.reg. Not while its Wine runs (/proc/<pid>/environ names its folder). The file as it
  was: user.reg.before-museum, once. Fallback: the panel's old "setup needed" line, only when the writing failed.
- From the sources (Proton 9 / 10 / experimental's `proton` script, Valve's wine ntdll/unix/loadorder.c): the order is
  WINEDLLOVERRIDES, then the exe's AppDefaults key, then the general one. Proton itself puts d3d9 / d3d11 / dxgi = n in the
  variable (DXVK): Space Giraffe, Revolution and Neon Rev should not have needed the option at all (not tried without).
  A change of Proton keeps user.reg, except going back to an older one (the prefix made anew: written again next start).
- No prefix before a game's first start from Steam: that start is without the fixes; the panel says so.
- Tempest 4000 (xinput_proxy.cpp RanOtherBuild): Steam starts Win10, whose music is xWMA (silent under Proton); our DLL in it
  starts Win7-8 and waits - Proton ends everything when the program it started ends. T4K_TEST_WINE=1 = that on Windows.
- TEMPEST 4000'S MUSIC (2027-01-01, issue #35 "lower quality"; xinput_proxy.cpp THE MUSIC): each track is there twice, xWMA at
  48 kbit/s (cut at 13 kHz; what Windows plays, both builds) and ADPCM WAVs at 385 (Win7-8's folder). Both builds play both:
  the WAVs when the first xWMA won't open. The helper answers the opens (xWMA "not there", the WAVs from Win7-8's folder):
  no file moved, no change of build. 760 MB of memory for 360. Setting t4k_music_wav. Measured by recording the game alone
  (WASAPI process loopback): the title 17 dB more at 15-19 kHz.
  Its three soundtracks: [game + 0x20ec] 0 / 1 / 2 = its own / MOD / TxK's (tracks 26 on), a hidden Y steps it, on the level select
  ALONE (it needs [game + 0x10284], cleared as play starts; tried in play: nothing); the helper draws
  "PRESS Y TO CHANGE MUSIC" there with the game's own text routine, in its six languages (xinput_proxy.cpp SelectLineC), 0 at
  every start; setting t4k_soundtrack puts ours in the constructor. Tests: T4K_TEST_ENDING=99999 keeps Steam out,
  T4K_TEST_SAVES, T4K_TEST_PAD=4:a,5:a,9:y; only one copy of the game runs at a time.
  THE MOD SET IS TEMPEST 2000'S: the cartridge's 7 modules rendered by musicbox against all 38 tracks (semitone
  spectrograms): wierd = TitleM, temp20 = DigitalTerrorM, floaty = GlideControlM, reggadelia = 2000DubM, tune4 = MindsEyeM,
  temp16 = ConstructiveDemolitionM, thrash5 = UltraYakM (0.93 - 0.99, same pitch and speed). The other 6 are not on the cartridge.
  TO PORT BACK to C:\Tempest2k (the helper, and the two choices in its launcher).
- TEMPEST 4000'S WEB LINES, THIN IN PLAY: THE GAME'S OWN (2027-01-01, owner: leave it). The same share of the screen at 1080p
  and 4K; level 1's base width 0.021 in play, 0.041 in the level select, which also seems to draw a glow round every line;
  in play the web fades in to 80% over more than 10 s.
- A copy from outside Steam: the key in our own prefix (PrepareOwn), not WINEDLLOVERRIDES - set in us it never reached it.
- Tests: launcher/proton in the smoke run (tests/wine_prefix_test.cpp: a made-up Deck). The README had T4K's option wrong
  (no Win7-8 swap) and left out Akka Arrh and I, Robot.

## THE UPDATER (2026-12-23: src/update, tools/release_manifest.py, tools/update_check.py)
- A GitHub release = per edition its one zip, files-<edition>-<version>.tsv (every file: size, SHA-256, where its data
  lies in the zip) and latest-<edition>.tsv (the version, the notes from res/changes.txt, the list's SHA-256); tag
  v<version>. package_collection.ps1 -Release makes them (dist\, dist\v<version>\). The launcher asks for
  releases/latest/download/latest-<edition>.tsv and fetches the changed files alone, by Range out of the zip (GitHub
  does that: tried on a public release, 2026-12-23). The pretend 1.0.0 -> 1.0.1: 5.4 of 1619 MB, 4 s to the new launcher.
- Only a release has Collection\installed.tsv: a build or a test folder never looks (the play copy is a real release
  since 2026-12-28: 1.1.2's installed.tsv and README put in, its 3,794 files checked against the release's list). Settings:
  look_for_updates. Off entirely while src/collection.h kReleases is "".
- Touched: only files of the two lists, never userdata\ or Game Files\ (update::Allowed); a file of the player's own
  where a new one goes is kept as <name>.yours; one gone from the new version goes only if it is as it was installed.
- THE INSTALL can be undone at every step: new files wait in Collection\update\ (flat names), checked; journal.tsv is
  written first; a file is replaced by a hard link to the old and one rename over it (a running program too), so
  LlamasoftMuseum.exe is never missing - two renames left a moment without it. The old files stay until the new
  launcher has drawn 60 pictures (update::Started). Else the old one, still running unseen, puts them back (Watch),
  or the next start does (Recover). userdata\logs\update.log says what happened.
- update_check.py (smoke: launcher/update, 30 s): a pretend GitHub with redirects - the line cut, damaged, no pieces of
  files, offline, a changed list, a file in use, a version that crashes, the power gone at each of the 19 steps.
  By hand: llamasoft.exe --releases=ADDRESS in a folder with installed.tsv (--script words: update, menu).

- "LlamasoftMuseum.exe IS IN USE" (GitHub #2, 1.1.2): MoveFileEx over the running launcher refused on that player's PC
  (not here; which Windows: not known). Swap's second way: the running file renamed to a third name in update\, the new
  one put in the free place; update.log has the error's number. Tests: --no-replace (renamed, tried, renamed_crash).
  A 1.1.2 or older that fails cannot fetch this fix by itself: one download by hand.
- 1.4.1 UNDID ITSELF when the launcher had been started from Steam (2027-01-01): its first start left Steam (LeaveSteam:
  a second copy, the first quits) and the second copy took that for a version that never came up. 1.4.2: not while
  update::Pending (gone again in 1.4.3: it no longer leaves Steam at the start). update_check.py has a stand-in launcher and can't see such a thing: BEFORE EVERY RELEASE
  `python -I tools/rehearse_update.py <last> <new> collection|museum [--steam] [--gone]`, with and without --steam.
- A release with nothing new for Android: dist\v<version>\latest-android.tsv = the last one that had (its tag says where the
  .apk is) - it must be on every release, or the phones get no answer.
- WINDOWS DEFENDER AND 1.4.0 (2027-01-01; later that day its T4K helpers and ptc.dll too): signatures 1.469.68.0 call its Collection\grrev\d3d9.dll Trojan:Win32/Wacatac.H!ml
  (a machine-learned guess; the zip is our own build, byte for byte) and remove it when it is read. 1.4.1's: no threats
  (MpCmdRun -Scan -ScanType 3 -File <folder> -DisableRemediation: do it for each release). 1.4.0 -> 1.4.1 rehearsed with
  the file gone: fine; there but unreadable: "in use", nothing changed. A rehearsal needs flash_note_seen = 1 in its
  settings, or the notice takes the script's press.

## TXK VITA'S "TRANCE ONE" (2026-12-28; the Tempest Collection's #50, fixed there and here)
- One damaged frame in TranceOne.at9 (levels 73-80), 131 s in: the Vita core tried it for ever, a 21 ms scrap repeated.
  Core patch 0008 (tempest-vita3k-libretro) goes on from the next block. The new vita3k_libretro.dll (C:\Tempest2k's
  build) is in third_party/tempest/cores. How it was measured: C:\Tempest2k\NOTES.md.
- Its tilt (PR #54, off by default) and the other commits since 323fdeb are not synced here.

## ONE LOOK FOR EVERY MENU (2026-12-28; GitHub #7: "consistent across all games"; here only, not in the originals)
- src/menu_look.h draws them all: each menu copy (src/menu, src/tempest, src/lightsynth, src/atari/d2k, llamatron's and
  Trip-A-Tron's lsmenu, Neon Rev's) keeps its items, settings and input and hands its rows over. A painter puts them on
  the screen: menu_look_sdl.h (SDL), nr_sans (Neon Rev: Direct3D 9, one letters' texture). The games' accent colours are
  no longer shown. tools/sync/collections.json lists the copies "by hand", so a sync can't bring the old look back.
- Buttons are named after the pad in use in all of them (pads::Say; padnames_auto.cpp where settings are numbers only),
  except Neon Rev's (Xbox names).
- Native T2K drew its menu inside the picture's 960 x 720: now in the window's own pixels. TxK PC's is drawn by the
  processor (25 a second at 4K): only when it looks different (menu::Picture) - 116.
- Neon's emulated test build (src/lsmenu.cpp, ImGui) keeps the old look: never shipped. The synths' readouts too.
- Pictures: --menu=all --winshot=N:f.bmp (t2k, t3k, txk, d2k, retro8), --menu=F --frameshot (synths), MENU_ALL=1
  --menu-at --menushot (llamatron, tripatron), T2KN_MENU=N, NEON_MENU_ALL=1 --neon_menu_frame, neonrev.txt menu_at.
  Neon Rev by hand: neonrev_bat.txt must be in the game folder, or our DLL takes the run for a leftover and leaves.

## GITHUB ISSUES 4-11 (2026-12-28, one player's; measured picture by picture with --picdump)
- Ratman (#8): XX changes at lines 509 / 510, he is drawn at 604-605, half a pass later: the view took XX at once - 14 px
  back, then 30 on, each step. Now OX until he is drawn. Blitzkrieg (#9): the old pieces, not yet POKEd over, stood beside
  the glided bomber 5 frames in 15: hidden. Both: BASIC's line number read half written is no longer "out of play".
- Traxx (#10): the bike's new cell is painted at once, a cell ahead of the gliding bike: painted as far as it has come
  (cell_view Obj.was_col). cellview::Def.memory: what a view remembers, in the snapshots (run-ahead).
- Gridrunner VIC-20 (#11): its zoom box was still for a 232-line picture (248 now), so never used. PAL: the cartridge's
  origin fix for the native version too.
- TxK Vita's spinner (#5, #6): an open web runs 0 .. [G+0x2f9c] - 1; claw states 2 (flying in) and 3 (leaving) take it too.
- The museum's sticks (#4): main.gd stick() - a dead zone from which the push starts at zero; Options > Controls.

## GITHUB ISSUES 12-16 (2026-12-28, the same player's; measured picture by picture with --picdump)
- Laser Zone C64 (#16): AN ORIGINAL BUG (VICE the same). The bottom gun's diagonal sprite has a stray dot (byte $3042 = 01),
  its own shot crosses it, and any sprite collision kills the gun. games8::BugFixes clears the byte. A diagonal shot can
  still destroy your OTHER gun: the game's design.
- Laser Zone VIC-20 (#15): the title's stick moved $9000 / $9001 (Jeff's centring for a TV). BugFixes jumps past it
  ($2F5E). With bug_fixes = off it moves as before. The title's later flashes fall a little earlier: the smoke pictures
  changed in the flashing text alone (off: the same as before).
- Headbanger's Heaven (#14): the hammers' machine code takes most of a frame, and pictures made part way mixed moved and
  unmoved ones: the old positions are drawn until it is done. ~9,400 steps measured, all 0 or +1 pixel.
- Ratman (#13): only he was followed. Rats and arrows have no table, so Scan() finds them on the screen as the game does and
  keeps a slot for each; the Hand of God is taken at each turn's waiting line. Rat: 8 px a pass -> 0.5-0.75 a frame, none
  back. (The arrows seen by setting DF: they come only after the first wave.)
- Deflex V (#12): the skill level is a delay in every pass (line 232), so a step takes ~2 to 8 frames; the glide was told 3
  and never measured the long ones. The step's time is now the pass clock's own share (vic20lite::PassLineFrames).
  Levels 1, 5, 10, 20: no still frame while the ball moves. The game's speed is as it was.

## THE SAME BUGS ELSEWHERE (2026-12-28; owner: "anything else we might have missed"; tools/motion_sweep.py)
All 42 native versions filmed in scripted play, the kinds of bug in GitHub #4 - #16 looked for:
- Matrix VIC-20's title: the stick down / right moved $9001 / $9000 for good, as Laser Zone's (#15): BugFixes, $3963. No
  other VIC-20 game's machine code moves the picture while it runs (every RAM image searched for stores to $9000 / $9001).
- Hellgate, both: the goat (type 9) and the spokes (6) were "left as drawn": glided. The game has the spokes' $9B / $9C the
  wrong way round (ball on three quarters of a cell, back one): put right in the smooth look alone. The spokes were tested
  by putting one in the enemy table (later levels have them). The pieces of an explosion still step.
- Quarter pixels for the Spectrum (zxlite::Refine): Headbanger's Heaven (hammers 0.75 a picture, were 1, 1, 0) and Super
  Deflex (levels 1, 3, 5, 7, 9 measured); Rox III too.
- LEFT: Revenge C64's camel hangs 1-2 frames in a jump now and then: the game's own table stands still 3-4 frames when it
  is busy; hiding it would delay the jump. Matrix's deflected shots (half a cell in under a frame). Ships in steps: the
  ship_motion setting (since: smooth but for Gridrunner and Matrix). Game speed 0.5: single pixels every few frames in games not drawn finer.
- The mouse in Tempest 2000 / 4000 / TxK PC goes in ahead of the games' own edge check, 3000's as the stick: read, not run.
- NOT LOOKED FOR: other deaths by one's own shot (#16's kind) - it needs each game's rules; later levels, two players.

## MATRIX C16 SMOOTH, THE RESPAWN FLICKER, SHIPS IN STEPS (2026-12-28; GitHub #18, #19)
- Matrix C16 (mx_view.cpp Config::centred; owner: "keep steppy movement on the ship", enemies and shots smoother "while
  trying to ensure it's accurate"). The first try (2026-12-02) trailed: droids up to a cell behind the one the game hits, the
  ship from another moment than its shots. Now the ship and the laser are the game's own characters, as before; a droid's
  step is glided half to its cell, half on toward the next (a body segment: the one in front's cell; a head: its state,
  $3800, as the C64's $89DF), so it is never far from its cell; a cameloid along the line through the game's own two
  halves of a step; a shot along its column at its flight's speed. A shot one's array entry closes up: the tracks with it.
  Measured at a frame's end against the game's screen: shots 0 px off, droids 4 px or less in 99% (median 2), cameloids
  median 1.2 - 1.5. Between frames the picture is up to a frame older, as everywhere.
- Cameloids, all three: the glide's first guess (2 frames a cell) was too short for the slow levels (speed 7: 5 - 10 frames), so
  they slid and waited, as Deflex V's ball (#12): now by the level's speed (cameloid_unit; stills 35% -> 4% on the C64).
- The respawn's flicker (#19): a picture is drawn up to a frame behind the game; a jump inside that frame showed the thing
  at its old place on a screen that already had the new one. glide.h: a jump shows at once (PosAt, CellAt) - every game.
- ship_motion is Gridrunner's and Matrix's alone (steps); Laser Zone VIC-20, Hellgate, Metagalactic Llamas VIC-20 have
  ship_motion_others (smooth) - a new name, as every settings file already says ship_motion = steps (games8::ShipMotion).
- Test: --enemylog=<file> also writes <file>.mx, Matrix's things as drawn and where the game has them (with --picdump=..:nul).
  Cameloids without playing to level 4: poke C16 $43 $42 $44 $40 $41 = 20 6 6 speed speed (C64 / VIC-20 $34 $32 $33 $2F $30).

## MATRIX C16, AFTER THE OWNER PLAYED 1.1.4 (2026-12-28; owner: level 8 "blipped for a frame and everything went strange and
then popped back", a trailing droid "between the two rows ... rapidly switching between two sprites")
Reproduced by scripted games on the real levels' settings (level N's column of the nine tables at $308D, 20 bytes each, poked over
level 1's before the start), the drawn places logged (--enemylog, .mx: kind 9 = a droid's expected and real cell, 10 = the grid).
- The low droid: a squad right behind another was expected to drop a row at every step, its way taken - but the game steps the
  droids from the last number to the first, so the one ahead has gone by then (FreeFor); the same behind a cameloid going its way.
  Expected right in 98.5 - 99.7% of steps; droids riding off their row: 513 cases in 12 games -> 10.
- The squad thrown a cell and sliding back: a droid shot, the game renumbers those behind, and Reconcile eased by number: now
  from the nearest shown (all three Matrix versions; Close too, which also finds the gone one when the rest stepped in the same pass).
- The whole grid back a pixel for one picture, about 1 in 1000 on the diagonal levels (since the grid was smoothed, 2026-12-03):
  a frame ended inside the game's turn of the pattern: the pattern before it is drawn. And the grid in bursts for some seconds
  after a start or a death: its speed's average now takes a new speed after two alike.
- A game standing still (a ship lost) held droids half a cell off: they settle back.
- GRIDRUNNER (C64, VIC-20, Atari) had the renumbering too: glide::CloseUp / CorrectSquad (glide.h), shared with Matrix.
- A squad's last droid is rubbed out (the grid drawn over it) just before it is drawn in its next cell: a frame ending between
  left it out of the picture - Gridrunner C64 115 - 181 times in 9000 frames, Matrix 8 - 18. Drawn on (g_seen: in mid-pass), and
  the front one, already drawn a step ahead, hidden. Droids jumping > 5.5 px in two games: C64 333 -> 64, VIC-20 73 -> 41, Atari 23 -> 8.
  What is left: the game's laser or a pod passing over a droid.
- VOIDRUNNER keeps its enemies in fixed slots: no renumbering. Two crossing rub each other out, 1 - 12 frames, no usual length:
  the game's own; kLookHold (2 frames) stays (3.2 only moved which gaps show).
- Tests: --enemylog=F writes F.mx for all of these (glide::g_log; kind 12 = a thing not drawn, its cell's character).

## HITS AS DRAWN: GRIDRUNNER AND MATRIX (2026-12-28; owner: "if it looks like a hit, it's a hit")
- MEASURED (14 scripted games of 8000 frames a version, run-ahead 0; "missed" = a shot that hit no droid, drawn <= 6 px from one,
  centre to centre): Gridrunner C64 70 missed to 470 hits, Matrix C64 69 / 560, VIC-20 105 / 585. By the game's own cells: 12, 6, 10.
  So ours: a droid drawn sliding in from its last cell, up to a cell behind the one the game hits - shot at where it had left.
- THE PICTURE: droids centred on their cell (half a step to it, half on to the next: Matrix C16's way, now droids.h's
  StepCentred / Next, all six versions). The next cell guessed right in 98.8 - 99.6% of steps. (Fully AHEAD was dropped in 2026-11: they dodged.)
- THE HIT (droids.h Hit; each view's HitAsDrawn): in the pass before the shot's own step, a droid the shot is drawn on (within
  4.5 px across, 5 down) is put in the shot's column, the shot in the same cell; the game's own hit follows (score, seed, sound).
  Setting hits_as_drawn (Enhanced menu "Shots hit"; default on; the smooth look alone). Off: the same games to the hit as before.
- NOT the shot put in the droid's cell (the first version, 5 px across): the seed then lay in the column beside the line of fire
  (owner, firing from one spot: "many seeds to the left and right of our shots"). Seeds one column either side of a still, firing
  ship, now / by the original's rule (6 games): Gridrunner C64 17 / 16, VIC-20 24 / 23, Atari 30 / 28; Matrix C64 9 / 7, VIC-20 5 / 5,
  C16 4 / 5. (A few there are the original's own.)
- Off -> on (10 games of 8000 frames): hits Gridrunner C64 342 -> 370, VIC-20 421 -> 474, Atari 212 -> 235; Matrix C64 396 -> 469,
  VIC-20 422 -> 485, C16 452 -> 501. Missed though drawn <= 4 px: 19 -> 2, 14 -> 6, 12 -> 0; 12 -> 1, 21 -> 5, 3 -> 0.
- A DROID TURNED BY A SHOT (the original's rule: a head whose next cell holds the shot drops a row and turns) is still there; hit after
  the turn, off -> on: Gridrunner C64 3 of 36 -> 8 of 40, Matrix C64 7 of 40 -> 15 of 40, VIC-20 8 of 48 -> 23 of 47.
- Left alone: a shot that touches a squad still coming in on Matrix's top row (the game's rule: not hit), grazes of 5 - 6 px, our own
  ship's death, cameloids and the other enemies (they still trail on the C64 / VIC-20).
- Run-ahead 0 and 3 end with the same RAM (all six). Tests: --enemylog's .mx has "S" lines: the shot and every droid, as the game has them.
- The owner after playing all six: "more fair now, less punishing". One cluster of dropped frames in Gridrunner VIC-20: not explained (its
  frames run in 1.5 ms at most over 48000 scripted ones, the drawing not timed; nothing in Windows' log). Since then every retro8
  game's log says "dropped frames": when, how many, the longest and where its time went (DropLog, retro8_main.cpp).

### Abductor, Laser Zone C64, Hellgate too (2026-12-28; owner: "the main games this could apply to otherwise")
- MEASURED (10 scripted games of 8000 frames a version, --enemylog; "missed" = no hit though the shot's INK was drawn <= 4 px from an
  enemy's middle), the original's rule -> ours: Abductor 61 -> 23 missed, 444 -> 664 hits; Laser Zone C64 8 -> 0 (<= 8 px, its aliens
  being 16 wide: 78 -> 0), 354 -> 378; Hellgate
  VIC-20 69 -> 14, 775 -> 995; C64 72 -> 18, 806 -> 991. Hits a shot (the games last longer too): 15.5 -> 19.2%, 4.1 -> 4.4, 6.1 -> 7.0,
  6.7 -> 7.4. Seen among those left: enemies come into being behind a bullet, near misses of Hellgate's small spokes, alien steps in Abductor.
- LASER ZONE VIC-20: LEFT ALONE - 5 missed to 341 hits (24 games): half-cell steps, and a shot looks at both its cells.
- ABDUCTOR (abd20_view): aliens a cell a step, drawn up to a cell behind: now centred (cellview Def.next: the next cell read from the
  wave's path / the dive, as $1651 does). HitAsDrawn at $13 = 2 (the loop counts it down before the shots look): the alien into the
  shot's column, the shot ($81 / the twin ship's $86) into its row. $33 / $39, a shot fired from half way, has its ink 3 px right: InkX.
- LASER ZONE C64 (lz64_view): the alien blocks centred (Next: on, or along the lane toward the gun). Its hit is the VIC's
  sprite-to-character collision, noted in $14, then the block the sprite's corner is in: HitAsDrawn ($12 = 1, not when $0E = 1 reads
  the collisions anew) puts the sprite on the block and its bit in $14 (c64lite::PokeVic). Reach 8.5 px: at 7 a shot
  went through an alien's antennae. (The alien stays on the screen while it explodes: the original's.)
- HELLGATE (hg_view, both): picture as it was (half-cell steps: 4 px behind at most). The original finds a bullet's enemy by the
  enemy's OWN cell alone, though half way it is drawn over two: bullets went through the other half. HitAsDrawn ($1D = 1): the bullet
  into the enemy's own cell. Bullets' ink: $77 3.5 px left, $73 3.5 low (Ink). A spoke is its ball: reach 3 across, 4 along.
- An enemy the screen has lost for a step (another's old cell blanked over it, a bullet through it) still counts.
- The original's, left: in Abductor an alien beside one just hit is wiped for ~3 - 4 frames (the explosion's blanks).
- Run-ahead 0 and 3: the same RAM (4 versions, 2 games each).

## Saves from the older collections (2026-12-26; owner: "we do have some dedicated players")
- WHAT: the launcher's Back menu, "SAVES FROM AN OLDER COLLECTION" (Windows only): a button for each older collection
  found beside our folder or one above (save_import::Find: a folder with userdata\ and the collection's programs,
  never one of ours), and "Choose its folder". src/save_import.*: plain std::filesystem, no launcher code.
- THE MAP (the programs and file names are the same, only the folder differs): Llamasoft on the Atari userdata\ ->
  userdata\atari\; Gridrunner Collection userdata\ -> userdata\; Tempest Collection userdata\ -> tempest\userdata\.
- WHAT COMES: the games' own saves by name (the table in save_import.cpp) - score files, cartridge memories, T3K's
  scores / progress, TxK's Vita save + trophies + score backup, TxK PC's save, Gridrunner++'s scores, every *.state.
  NOT: settings (ours differ), logs, caches, .bak files, Trip-A-Tron's folder (it lives with the light synths here),
  arcade Tempest (dropped), Gridrunner iOS (a Minotaur tile here, other saves).
- A FILE WE HAVE: the same -> counted; ours newer or as new -> left; ours older -> kept as <name>.before-import, then
  replaced. A copy keeps its date, so a second import changes nothing.
- SAVE STATES carry their format, and one from another version is refused by its program (nothing worse). With the
  owner's own folders: LOAD - Defender 2000's four, Tempest 2000 (Jaguar) slot 1, native T2K slot 1 ("State loaded"),
  Andes Attack and Llamazap (ST: "state test: load ... ok"); REFUSED - Voidrunner C64 native's two (c64lite's state is
  the machine's struct, grown here since the fold: size check). C16 Voidrunner / Matrix: no failure reported, not
  looked at further.
- TESTS (logs\save_import): llamasoft --import-saves=FROM,TO,OUT (TO stands in for our folder; OUT = the counts) -
  Tempest 20 files, Gridrunner 6, Atari 12, a second run all "same"; the Lightsynth Collection and our own Collection\
  refused; ours-newer kept, ours-older backed up and replaced; .bak and settings left. The cartridge memories and T3K's
  files unchanged after t2k / t2k_native ran on them. The panel: --script=N:saves<K>. Smoke: 106 passed.
- NOT TESTED: the scores seen on a game's own screen (T3K, TxK, Gridrunner++, the ST games), TxK PC's save and its
  states, the folder dialog by hand, the menu section opened, a result with every kind of save in the panel.

## THE HIGH SCORES (2026-12-27; owner: "keep high scores for every game")
- The panel (src/launcher_scores.*): Back > High scores, or H; the selected game's boards, LB / RB the other games with
  scores on the shelf, left / right its boards. It only reads: (1) the score log, (2) userdata\minotaur\
  touchHLE_scores.txt (--record-scores; the board names are Minotaur Project Remastered's), (3) the tables the games save
  themselves - shown whole, the makers' names too (they have no dates). llamasoft --list-scores=<file> = every board.
- The formats (all checked on real files): SCORES.YAK (Llamatron) 10 x 8 digits + 8 letters; HISCROES.YAK (Andes) 8 x 8 + 3
  + a byte; PSHIGHS.GNU (Photon Storm), HISCORES.COW (Super Gridrunner), D2SCORES.DAT (3 tables of 10) rows of 8 + 3;
  YAKKY.DA (Llamazap) from $A0, 5 x 8 digits as bytes + 20 letters + 4; Defender 2000's eeprom: a word, 3 modes x 4 x
  (long, 6 letters); Tempest 2000's eeprom: from byte $24, 10 x (3 letters + a byte, the score low word first), the
  worst first, word 63 = $6510; TxK (Vita and PC beta): boards SCOREL0; hst.txt (Gridrunner++, Hover Bovver 2): the first
  ten "name hex" pairs.
- Not kept yet: Hardcore and the ST Revenge (no score file seen), Deflex (PC: no file found), T2500's own tile, Minotaur
  Rescue VR, the Steam games (their own leaderboards). Torus has no score.
- THE SCORE LOG (src/scores.*, userdata\scores.tsv; the format is in scores.h): a line a run, the last line of a run id
  counts. retro8 (src/scores8.*) reads the digits off the game's screen memory after each real frame (never a
  run-ahead one): believed after 10 frames unchanged (a carry reads low, even 0), a fall to 0 = a new game, written
  after 5 s without a point, at a new game, a restart, a state loaded and on leaving. Notes: enhanced (else the board says
  original), state, speed= (slower than we ship it). The emulated versions too.
- The 8-bit rules (scores8.cpp), four kinds: digits on the screen (kRules; `second` = player two's beside them); players
  who take turns at one score line (kTurns: Revenge, Metagalactic Llamas C64, Hover Bovver - each player a run of their
  own, player two's marked); Iridis Alpha's sum (kAlso: a score a planet, both counted over into the final one at the
  end, so the sum is right at any moment); BASIC's variables (kBasic: Blitzkrieg, Ratman, Rox III, Rox 64, Super Deflex,
  Headbangers). Deflex V and 3D Labyrinth are TIMES (T$ once the game is won; note "time", the least first; the
  Labyrinth has a board a maze).
- BEWARE THE HIGH SCORE: Laser Zone C64's first rule read $0448, which is the high score; score 1 is $0560. A check of
  the log against the same address can't see it: look at a picture, and for "again" in score_check (back to 0).
- A new 8-bit game: tools/score_find.py <version id> (random play, the digits that climb) and a row in scores8.cpp;
  the launcher finds it by itself. tools/score_check.py checks the log against memory dumps, decoded on their own there
  (smoke: scores8/1-3). Ten games score nothing in random play: there a score is put in the native version's memory
  (SETS). Their emulated twins are unproven by a run: batalyx, blitzkrieg, deflex_v, 3d_labyrinth, mama_llama, rox_64,
  super_deflex, syncro, syncro_ii, traxx (same program, same addresses).
- Not known: Hellgate's, the Sheep's, AMC's, Traxx's and Laser Zone's player two were only read, not played by two.
- ONLINE (src/scores_online.*, server/scores - its README.md: how it goes up and is looked after). Tab-separated text both
  ways. A player = a random key in userdata\scores_online.txt (the server keeps its SHA-256, shows 12 letters of it to know
  "you" by). Sent from the launcher only: at its start, after a game, when the scores page closes; the best run a board,
  if better than the last sent; not a run from a save state, slowed down, player two's or under another name. Setting
  online_scores (off), player_name (also --player-name for the iOS games; retro8 reads it out of
  launcher_settings.txt). Boards have fixed names (BoardsOf in launcher_scores.cpp -> make_boards.py -> boards.js: a new
  game = make it again and deploy). Not checked for cheating beyond the most a score can be.
  Try it: node server/scores/local.mjs 8787; llamasoft --scores=http://127.0.0.1:8787. Smoke: scores_online.
- DEFLEX (iOS): ONE TOTAL (owner 2026-12-29: 52 boards a level each were "overwhelming and meaningless"): the best of each level
  added up, one row a player with how many levels, everywhere (panel, glance, online). The levels' own lines stay in
  touchHLE_scores.txt. Online it is the game's own Total board (802141: the game was never seen to send it), which the
  server took already; its old level boards are no longer shown, and refused once the server is deployed again.
- THE GLANCE (owner 2026-12-27: score chasing; launcher_scores.cpp Look -> lview::SetGlance): the selected game's best
  scores in the grid's and mosaic's bar, one at a time (4.5 s, faded; the chosen version's boards first), and the chosen
  version's top three in the List's panel. Read after 0.3 s on a game; the online best only with sharing on, asked for
  after 0.8 s (an answer is kept 2 minutes). Games with their own tables say "Score to beat" (their made-in names).
  Holding the pad's Y opens the panel; a tap is the favourite, on letting go. The List's panel: a small cover, facts,
  scores, one row of buttons (version, documents, scores), then the text; LS opens the documents' row over the text.
- If runs are ever to be checked: the native machines are deterministic - the same input twice gave the same 64K at frame 5900 (Gridrunner
  C64 and Atari, Laser Zone VIC-20, Matrix C16; one PC) - so a run can be checked by replaying its input.

## HITS AS DRAWN: THE OTHER 8-BIT GAMES LOOKED OVER (2026-12-28; owner: "this fix for Camels might apply to more things")
- ATTACK OF THE MUTANT CAMELS C64, fixed. $1878 wants the frame's sprite collisions ($95 & $7A) to be exactly the shot + sprite 3 or the
  shot + sprite 4 (the camel's upper half); the camel's own sprites touch each other in some steps, and a shot can cross the seam: neither
  matched, the shot went through. amc_view HitTest: the shot drawn on 3 / 4 by 4+ pixels -> $95 as the game wants it, put back at the miss
  ($188A). Half the original's own hits are the next shot
  at the ship's nose on the last one's collision: kept (without them it was harder). ONE SHOT, ONE HIT: the test runs ~6 times a
  frame; at first ours scored on every one by the camel (score steps of 2, runs of 20 frames), and the hardware's collision of
  the same shot scored again: two frames between a hit of ours and any other. 8 games of 6000 frames, off -> on: shots flying
  on through the body 36 -> 5, points 244 -> 359, never more than 1 a hit but 3 times, longest run 5 both. The legs (5, 6) never
  count: the game's rule. sprite_touch.h: the pixels two sprites have on each other as drawn (shared with rmc_view).
- VOIDRUNNER C64 / C16, a small one: 32 shots in ~1260 through an enemy that can be shot, 22 with ours; those from our
  picture (type 8, gliding in) 14 -> 2. vr_smooth.h HitAsDrawn. The rest: an enemy just hit, not redrawn yet. NB most enemies take
  several shots (types 8 > 9 > A > B > C > 3): count type changes, not enemies gone. C16: same code, its hits not counted.
- NOTHING DONE: Iridis Alpha (a box every frame: 5 grazes in 82; count the planet played alone), Batalyx AMC II (9 through, 322
  hits), Sheep in Space (1 through something that can be shot), Return of the Mutant Camels (no collision hardware read; but see below),
  Ancipital ("no shots" was wrong: below). Mama Llama (done since: below): 23 of ~150 touches with the zap on do nothing, all at an edge: its box is 16 lines
  about double-size sprites; steered, so left. The other six (Return, Andes Attack, Defenda, AMC Atari, Traxx, Rox): below.
- MEASURED 2026-12-29 (10 scripted games of 8000 frames each, run-ahead 0; --enemylog logs all three), then fixed:
  - ANDES ATTACK / DEFENDA: the laser through an alien without a hit 3 and 2 times, to 93 and 113 hits with a beam by the alien: no
    fix needed. But a bug of the ORIGINAL's: s_250E looks a column left of the alien, and for one in the screen's first column
    counts 255 cells on instead of -1 (s_25D7, then INC $18 from Y = $FF): the alien dies when a beam is ~11 rows below, 13
    columns along. 21 of 122 and 19 of 140 hits.
  - RETURN: a hit = the boxes from both sprites' top left corners (s1F53, sizes f3248 / f3250; called at $1FE3). Drawn on an enemy
    (4+ pixels, 2+ pictures) without a hit: the ball (shape $E6, box 5 x 5) 7, to 264 hits; the camel ($E2, the BEASTIE weapon, box
    10 x 10 though drawn 24 x 21) 65, to 298; the giant ($58) 0, to 14. An enemy of size 0 can't be shot (explosions): not counted.
  - FIXED, Andes Attack / Defenda (games8::BugFixes, so the emulated versions too): the count starts at $0FFF and goes one more - the alien's
    own cell. Hits with no beam near at the left edge 40 -> 0 (both games); through an alien 5 -> 5.
  - FIXED, Return (romc_view HitAsDrawn, setting hits_as_drawn): at $1FE1, s1F53's answer in A, a "no" becomes "yes" if the shot is drawn on
    the enemy by 4+ pixels (c64lite::LoadA). Not the shot kinds that fly on after a hit (f1896 = 2, 3: they would hit more often), nor a
    sprite just moved elsewhere. Off -> on, same scripts: camels through 72 -> 1, balls 7 -> 2; hits camel 301 -> 385, ball 209 -> 310 (the
    games go differently). Run-ahead 0 and 3: the same RAM (3 games each); the original look = the setting off.
- MEASURED 2026-12-29 (10 scripted games each: AMC and Traxx 14000 frames, the Rox games 24000):
  - AMC ATARI: clean. It does read the collision hardware (M1PL, $D009 -> $E7 each VBI): 129 contacts seen at a frame's end, all hurt the camel.
  - ROX III: 2 missiles clearly through a rock (3+ pixels on it, 2+ pictures), 33 hits: rock and missile change places diagonally.
  - ROX 64: none missed in flight, ~50 hits; 17 touched a rock on the rocket's last step at the top line (Y = 50): line 340's PEEK(V+30) clears that
    collision, and the next step takes the rocket away unasked. Also: a rocket in flight when the base is lost is still there (FI = 1) as the
    next game starts, and the first rock blows up by itself (7 times).
  - TRAXX has no shots; by its cells no pursuer changed places with the runner. But both glide up to a cell behind: of 104 catches 67 came with
    the two still drawn more than 8 px apart (17 at most), then the plain screen: they snap together. The original's rule, our picture.
  - FIXED, the same day (the same games again):
    - TRAXX (cell_view Def.caught, trx20_view Met): the main loop stopped by a catch, the glides go on to their ends (a step, ~5 frames), then the
      game's own spin. All 104 catches now meet (0 px); the picture alone: the game's RAM is the same with either look.
    - ROX 64 (games8::BugFixes, setting bug_fixes, the emulated version too): lost at the top line 17 -> 1; first rocks blown up by nothing 7 -> 0.
      Its BASIC lines move (6010-7507, their links too), so it goes in or out only between games (retro8 ApplyBugFixes): a change of the
      setting in play waits for the title.
    - AMC Atari left as it is; Rox III: the next lines.
- ANCIPITAL (2026-12-29; 16 scripted games of 14000 frames, 63 of the 100 rooms, run-ahead 0; --enemylog logs it), before -> after:
  - HITS: a shot counts when $D01E has both sprites AND they are less than 16 units of x (32 px) and 16 LINES apart (s5586) - a sprite is 21
    lines high. Touches without a hit 37 -> 6 (hits 542 -> 548). "Shots hit" (hits_as_drawn): anc_view sets that limit, $55AE, to 21, and back to 16
    for off / Look = original. NOT done: the player's touch has the same box (s54C1, $54ED): 86 of 784 pass unseen, all by an edge - most
    would hurt. (Not misses: ~170 frames after key B, s51B2 not run.)
  - THE WALK: glided from step to step it wobbled against the steps. Now drawn between pictures like every other sprite, and the ~2% of
    pictures with no step or two are spread over the next few (anc_view Pic.lag; a47BF: which way it walks). Frames at an even 2 px: along
    floors 89% -> 98% (the game's own 97.5%), side walls 59% -> 95% (94%). Falls and enemies: as they were.
  - Run-ahead 0 and 3 end with the same RAM.
- HELLGATE'S PIECES (2026-12-29; hg_view PIECES, both machines): the four pieces of an enemy closing in (type 1) or blown up ($10) went half a
  cell at a time; now one glide an explosion (2 x $3EA0+i - $3EC0+i half cells out), the four drawn on their diagonals. Out: 0 or 4 px a
  frame -> 2-3; in: 4 or 8 -> ~7. Drawn only while the main loop runs (else they hung over "LASERHEADS DESTABILISED"). Picture
  only: the RAM ends the same as with Look = original. Still in steps: the laserheads' own trails, the spinning droids (they stay put).
- MAMA LLAMA'S ZAP (2026-12-29; ml_view ZapAsDrawn, "Shots hit"): $D01E says the KillDroid touches something, then a box (s63F9) decides: in truth under
  32 px across and 16 lines, of sprites 21 high or 42 doubled. At $63EE a "no" with 4 pixels or more on each other as drawn becomes a hit
  (A = $FF). 8 scripted waves of 5000 frames, off: 27 of the 83 checks with a drawn touch refused; on: none. Enemy against enemy asks the
  same box: left. Off = Look original to the byte.
- THE ROX GAMES AGAIN (2026-12-29; owner: "missed presses sometimes, glitchiness in the rocket and rock scrolling and some missed hits"; 8 scripted
  games of 16000 frames each, before -> after):
  - PRESSES: a key was held 4 frames (Rox III) / 10 (Rox 64); Rox III looks at the keys once a turn of its loop, slower than that at times: 250
    of 1001 presses with nothing in the air lost -> 12 of 543 (the rest as a rock lands). Now held until its rocket has gone (BASIC's FI goes to 1) or its
    Panic is spent (NS / PA), up to 30 frames (Panic 16): a press just before the last rocket ends, or as a rock blows up, counts too; a
    new press takes the place of a waiting one (retro8 RoxTaken, ScreenPad.latest). Both versions.
  - ROX III'S MOTION (rox20_view): the missile glided over 2 frames and stood 3-7 (its steps come 5-9 apart, never measured): now a third longer than
    the measured step, stops 5070 -> 154.
    SNAPS to the cell, both at once: lines 500 and 1000-1005 (a row's end, a star) were not "in play"; CURLIN and the float variables read
    half written (two bytes, five bytes: a sample can fall between) - out of play only after a third of a frame, a far-off cell only once it
    has stood 0.12 of one.
  - ROX III'S ROCKS (owner, the same day: "bounce as they fall ... really hard to predict"): the game moves a rock a row and a FRACTION of a column a
    step and shows whole cells - down, down, a jog aside -, and each row was a delay loop whose turn takes ~10 times as long with a missile in
    the air: 25-5 frames a row without one, 160-15 with. Now drawn on its true line (cell_view Obj.placed, rox20_view RockAt), and the view keeps the
    rows' time ($FC; line 215 gone, 240 IFPEEK(252)=0THEN216: games8::EnhancedPatches): 16 + 3 x DL frames (NTSC; RowFrames is
    the one number to tune), firing or not. ~300 rocks: within 0.01 px of a straight line, 0.25 px a frame at the top to 0.5, never
    back; a fall 5 s (the original's: ~2.7 with no missile, ~11 with one always up). Look = original: the game's own.
  - ROX 64'S MOTION (rox64_view): whole pixels at ~0.7 a frame juddered: drawn at quarter pixels (RenderScreenFine); a rocket sampled at each of its two
    moves a pass, not one.
  - HITS AS DRAWN, both ("Shots hit"): Rox III $FB + line 3000 / 3005 (games8::EnhancedPatches, in and out between games), 2 pixels on each other;
    Rox 64 c64lite::TouchSprites, 4 pixels, above the lander only. Touches without a hit: Rox III 1 -> 0; Rox 64 4 -> 2, both beside the base.
    Missiles past a corner, no pixel touching: still a miss (8 in Rox III).
- Tests: --trace on a native C64 game: D000-D03F = the VIC's registers, D100 + 8*i + j = the pixels sprites i and j had on each other in
  the last frame (c64lite::PairPixels). The view's clock (--enemylog) is NOT the frame number (AMC: 116 ahead);
  hits_as_drawn is read as pictures are drawn: headless, give --picdump=..:nul too or it stays on.

## AMC ATARI: THE SHIP'S STICK (2026-12-29; owner: "horizontal movement is too fast, the acceleration is so hard to control")
- Not ours: native = emulated (a speed step every ~5.7 frames, 0 - 9, top speed in under a second). The game's own: let go, it keeps its speed
  (the C64's slows to a stop); 8 px a frame at the top to the C64's ~3.2; only 0 / 2 / 4 / 6 / 8 px a frame.
- EVERY TAP COUNTS (amca8_view EveryTap; native, Enhanced on): it reads left / right once a speed step ($1DD0), so shorter taps were lost
  (2 frames: 4 of 6). A push let go before the read is put back in STICK0 for it, once. Taps of 1 - 6 frames: all read, one step each;
  a held stick the same as before. Offered, not taken: slowing when let go, as the C64.

## TxK (Vita): the warp drifts (2026-12-30)
The owner: the warp between levels stayed centred; on a Vita it pushes you off. Cause: the warp's update (eboot 0x81022aea)
adds, a frame, 0.05 x stick + 0.15 x TILT (G+0x208 / +0x210 = sceMotionGetState's accelerometer in g, mean of ten reads;
y against G+0x7f9c), and our console lay perfectly still. (docs/tempest/NOTES.md's "one other field" of WARP DRIFT was this;
its writers at 0x810244b2 are the claw's +0x208, another object.) Fix: txk_main.cpp WarpLean - in the warp (claw state 5) the
game is given an unsteady pair of hands through the accelerometer; its own code pushes. Setting warp_drift (menu Controls >
Warp drift: Off / Light / Normal / Strong; the strength is a judgement, the pushes the PC beta's). A pad's real tilt, when
on, takes its place. The game sees both axes the other way round from what the host hands over.
Test: TXK_WARPLOG=1; a level ends at once with --poke=F:810EC748:01 (G+0x7eb8). In --press, `b` is the Vita's Cross and `a`
Circle; Start wants 20 frames, about frame 1300 headless.

## HEART OF NEON'S MUSIC, AND THE PLAYER'S OWN (2026-12-30)
- Seven tracks of the film's soundtrack (Tony Longworth and d0kk = Paul Docherty, with their permission) ship: Music\Heart of Neon (git-ignored),
  "ship" rows in gamefiles.tsv, so library\Music in both editions and Android (+49 MB). ONLY THOSE SEVEN: the album is sold
  (tonylongworth.bandcamp.com); tools/gamefiles.py stops at any other track there.
- src/musicbox/own_music.*: Game Files\Music\<album>\ - mp3, flac, ogg, wav - is an album in every music player (the museum's
  and the light synths'). Game Files\Music\Heart of Neon joins the shipped seven (the same title twice: once), in track order.
  Titles from the tags, else the file's name. It is built as C++17 too (Neon Rev): no u8string.

## GITHUB ISSUES 3, 32 (2026-12-31)
- #3 THE MUSEUM'S FLOOR MARKS are Llamasoft's sheep (docs/museum/MUSEUM.md section 3).
- #32 GAMES NOT INSTALLED ARE DIMMED in every view: a Steam game with no install counted as ready (A opens its store page), and so did
  a game whose chosen version's file is missing (launcher.cpp ViewEntries). Test: LAUNCHER_NO_REGISTRY=1 = a PC without Steam.

## GITHUB ISSUES 24, 27-31 (2026-12-31)
- #31 RETURN OF THE MUTANT CAMELS' SCORE: we read $32C0, the stage's own, 0 again at each stage. The game's total is $CDCF (10 digits;
  sCDD9 adds a finished stage's to it, sC917 clears it for a new game). Scores kept before this are single stages'.
- #28 HEADBANGERS HEAVEN: the title's hammer and Chico glide (hbh_view.cpp: lines 8030-8080); his death (6000) shows the pose last drawn
  whole - the view drew the pose of `st`, which that loop leaves alone, over the game's other one: twice the limbs, two bags.
- #30 TxK (VITA) WITH A MOUSE OR TRACKPAD HAD NO LANE CLICKS (pad and touch: fine). The game plays tik.wav where its own step
  changes int(position) (0x8102381a); MouseClaw wrote the position. Now it sets the claw's speed (+0x38) for one frame and the
  game steps: the same distance (0.0625 / 0.3127 a frame asked 0.0625 / 0.3125), its own click and pitch. Counting clicks: the call's volume
  poked to 1.0 (--poke=5:81023828:49F29910 --poke=5:8102382C:C3F68070) and tik.wav searched for in --wav. Several txk.exe
  started at the same moment: some record no sound at all - start them seconds apart.
- #29 LONG TEXT IN THE LAUNCHER rolls: sans::Roll (sansfont.h) - cut with an ellipsis for 2 s, then round and round. Used for the
  list's panel and picked row, the bottom bar, the score tables, a document's title. Text that fits is drawn as before.
- #27: docs/museum/MUSEUM.md (LEFT BY ITS OWN MENU). #24: docs/atari/D2K.md (THE MODE MENU).
- Open: #26 (Steam games outside Steam / Linux), #25 (Heart of Neon in the launcher: only without a new mosaic tile).
