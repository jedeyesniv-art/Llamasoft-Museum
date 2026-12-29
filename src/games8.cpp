// games8.cpp - see games8.h.
// The Bootleg Llamasoft Collection's 8-bit versions. Started 2026-12-06 from the Gridrunner Collection's table: every
// game first as an emulated version (VICE) - the reference each native "enhanced" port is checked against - then its
// native ones (the game's own 6502 code on our machines, src/native) as they're made. The per-version rules below
// (pass clock, free routines, player position, skips ...) are filled in per native port; empty = the defaults.
#include "games8.h"

#include <cstring>
#include <iterator>

namespace games8 {

namespace {
// VIC-20: every game here loads at $1201 (an 8K expansion at $2000); VICE's "auto" sizes the expansion from the
// program. PAL machines (the UK releases).
const std::vector<std::pair<const char*, const char*>> kVic = {{"vice_vic20_model", "VIC20 PAL"},
                                                               {"vice_vic20_memory_expansions", "auto"}};
// Unexpanded (programs at $1001): "auto" gives Metagalactic Llamas an expansion and it drops to READY (NOTES.md "The
// downloads of 2026-12-13").
const std::vector<std::pair<const char*, const char*>> kVicBare = {{"vice_vic20_model", "VIC20 PAL"},
                                                                   {"vice_vic20_memory_expansions", "none"}};
// 8K expansion, named: Rox III's program at $1201 isn't BASIC to "auto" (its BASIC is at $2401: BasicStart).
const std::vector<std::pair<const char*, const char*>> kVic8K = {{"vice_vic20_model", "VIC20 PAL"},
                                                                 {"vice_vic20_memory_expansions", "8kB"}};
// C64: PAL; joystick port 2 (Batalyx's manual: "ONLY plug your joystick into Port 2"; Hellgate, Mama Llama and
// Revenge read $DC00). AMC and Hover Bovver are packed - their port is still to be checked in play.
const std::vector<std::pair<const char*, const char*>> kC64 = {{"vice_c64_model", "C64 PAL auto"},
                                                               {"vice_joyport", "2"}};
// Port 1: Laser Zone (player 1 on port 1, player 2 on port 2; its title starts on port 1's fire, which the KERNAL's
// keyboard scan reads as Space).
const std::vector<std::pair<const char*, const char*>> kC64Port1 = {{"vice_c64_model", "C64 PAL auto"},
                                                                    {"vice_joyport", "1"}};
}  // namespace

const std::vector<Version>& All() {
  // Images: the owner's folders in the repo root (C64\, Vic\); the release keeps the same folders in game\.
  static const std::vector<Version> v = {
      // Andes Attack (1982, VIC-20): andesatk.prg, 11776 bytes at $1201. (No disassembly by mwenge.)
      {"andes_attack_vic20", "andes_attack", "Andes Attack (VIC-20, emulated)", System::Vic20,
       {"Vic/andesattack-vic20.zip"}, kVic},
      // Native: vic20lite (8K expansion). Our disassembly (disasm/andesattack_vic20.asm).
      {"andes_attack_vic20_native", "andes_attack", "Andes Attack (VIC-20)", System::Vic20,
       {"Vic/andesattack-vic20.zip"}, {}, false, {}, true, 1},
      // Abductor (1982, VIC-20): abductor.prg, 3584 bytes at $1001 (unexpanded), SYS 4112; md5 3f34982e...; title
      // "ABDUCTOR (C)1982JCM", no crack text. The owner's download (2026-12-13), Vic/abductor-vic20.prg. Emulated only
      // so far.
      {"abductor_vic20", "abductor", "Abductor (VIC-20, emulated)", System::Vic20, {"Vic/abductor-vic20.prg"},
       kVicBare},
      // Native: vic20lite (unexpanded).
      {"abductor_vic20_native", "abductor", "Abductor (VIC-20)", System::Vic20, {"Vic/abductor-vic20.prg"}, {}, false,
       {}, true, 1},
      // Traxx (1982, VIC-20): traxx.prg, 11777 bytes at $1201-$4000 (8K), SYS 8192; md5 2d12e798...; "LLAMASOFT
      // PRESENT TRAXX", no crack text. The owner's download (2026-12-13), Vic/traxx-vic20.prg. Emulated only so far.
      {"traxx_vic20", "traxx", "Traxx (VIC-20, emulated)", System::Vic20, {"Vic/traxx-vic20.prg"}, kVic, false, {},
       false, 1, true},   // (PAL only: its 25 x 30 screen at origin 9 / 26 runs off an NTSC VIC-20's, as Hellgate's)
      // Native: vic20lite (8K expansion).
      {"traxx_vic20_native", "traxx", "Traxx (VIC-20)", System::Vic20, {"Vic/traxx-vic20.prg"}, {}, false, {}, true, 1,
       true},
      // Rox III (1983, VIC-20, 8K): Llamasoft's own 1996 emulator image (Retro Gamer 12's coverdisc; owner 2026-12-14),
      // Vic/roxiii-vic20.prg: 6767 bytes at $1201, SYS 4621 -> an unpacker that puts the game in and RUNs it - in memory
      // the same game as Juan A. Maestre's transfer of his tape we used before ($1200-$3FFF identical; his
      // "8k rox iii.prg", a raw image needing POKE44,36:RUN, kept in quarantine\roxiii-vic20-maestre.prg).
      {"rox_iii_vic20", "rox_iii", "Rox III (VIC-20, emulated)", System::Vic20, {"Vic/roxiii-vic20.prg"}, kVic8K},
      // Native: vic20lite (8K expansion).
      {"rox_iii_vic20_native", "rox_iii", "Rox III (VIC-20)", System::Vic20, {"Vic/roxiii-vic20.prg"}, {}, false, {},
       true, 1},
      // Laser Zone (1983): VIC-20 lzrzone.prg (8466 bytes at $1201), C64 Laser_Zone (6689 bytes at $0801, packed).
      // The first native port (VIC-20 first). No disassembly by mwenge: ours.
      {"laser_zone_vic20", "laser_zone", "Laser Zone (VIC-20, emulated)", System::Vic20,
       {"Vic/laserzone-vic20.zip"}, kVic},
      // Native (emulation++): the same program on our 6502 in vic20lite (8K expansion, as Matrix VIC-20's).
      {"laser_zone_vic20_native", "laser_zone", "Laser Zone (VIC-20)", System::Vic20, {"Vic/laserzone-vic20.zip"}, {},
       false, {}, true, 1},
      {"laser_zone_c64", "laser_zone", "Laser Zone (Commodore 64, emulated)", System::C64,
       {"C64/laserzone-c64.zip"}, kC64Port1},
      // Native: c64lite. Packed: a BASIC SYS 2080 -> $0820 depacker (on the stack page and $0300) -> the game at
      // $8000-$95FF. The sticks: $DC00,X by player (port 1 = player 1).
      {"laser_zone_c64_native", "laser_zone", "Laser Zone (Commodore 64)", System::C64, {"C64/laserzone-c64.zip"}, {},
       false, {}, true, 1},
      // Attack of the Mutant Camels (1983, C64): AMC, 12481 bytes at $0801. mwenge: attackofthemutantcamels.
      {"amc_c64", "amc", "Attack of the Mutant Camels (Commodore 64, emulated)", System::C64,
       {"C64/amc-c64.zip"}, kC64Port1},
      // Native: c64lite; mwenge's commented source (referencettackofthemutantcamels\src\c64).
      {"amc_c64_native", "amc", "Attack of the Mutant Camels (Commodore 64)", System::C64, {"C64/amc-c64.zip"}, {},
       false, {}, true, 1},
      // Atari 8-bit (1983): a game of its own, not the C64's - a jet over scrolling pyramids against double-size
      // sprite camels, shields, a camel radar, hyperwarps between waves. mwenge's reference/attackofthemutantcamels/
      // orig/aomc.xex (10429 bytes: one segment $3000-$58B0, run $2E0; md5 ed957c78...; no crack text in it),
      // copied as Atari8/amc-atari8.xex (2026-12-11). Emulated only (atarilite is Gridrunner's machine so far).
      {"amc_a8", "amc", "Attack of the Mutant Camels (Atari 8-bit, emulated)", System::Atari8,
       {"Atari8/amc-atari8.xex"},
       {{"atari800_system", "800XL (64K)"}, {"atari800_internalbasic", "disabled"}, {"atari800_ntscpal", "PAL"}}},
      // Native: atarilite (the .xex loaded as DOS would; players / missiles, the wide playfield, HSCROL).
      {"amc_a8_native", "amc", "Attack of the Mutant Camels (Atari 8-bit)", System::Atari8, {"Atari8/amc-atari8.xex"},
       {}, false, {}, true, 1},
      // Hellgate (1984): VIC-20 hellgate.prg (10241 bytes at $1201; mwenge: hellgate), C64 "Hellgate" (7512 bytes at
      // $0801). The C64 zip also holds "Hellgate_T" (6919 bytes loading at $8B1F - a trainer or a part, to check);
      // the owner wants only the clean original, so the member is named.
      {"hellgate_vic20", "hellgate", "Hellgate (VIC-20, emulated)", System::Vic20, {"Vic/hellgate-vic20.zip"}, kVic,
       false, {}, false, 1, true},   // (PAL only: its 25 x 30 screen at origin 10 / 24 runs off an NTSC VIC-20's)
      // Native: vic20lite (8K expansion); mwenge's commented source (reference\hellgate).
      {"hellgate_vic20_native", "hellgate", "Hellgate (VIC-20)", System::Vic20, {"Vic/hellgate-vic20.zip"}, {}, false,
       {}, true, 1, true},
      {"hellgate_c64", "hellgate", "Hellgate (Commodore 64, emulated)", System::C64, {"C64/hellgate-c64.zip"}, kC64,
       false, {}, false, 1, false, "Hellgate"},
      // Native: c64lite. No disassembly by mwenge (his is the VIC-20's): ours.
      {"hellgate_c64_native", "hellgate", "Hellgate (Commodore 64)", System::C64, {"C64/hellgate-c64.zip"}, {}, false,
       {}, true, 2, false, "Hellgate"},
      // Hover Bovver (1984, C64): Hover_Bovver, 11238 bytes at $0801. mwenge: hoverbovver.
      {"hover_bovver_c64", "hover_bovver", "Hover Bovver (Commodore 64, emulated)", System::C64,
       {"C64/hoverbovver-c64.zip"}, kC64Port1},   // (its stick: port 1 - LDA $DC00,X with X = 1)
      // Native: c64lite; the owner's file (packed twice: it unpacks to mwenge's program - disasm/hoverbovver_decode.md).
      // Fire on the title opens the options; the start key (F7 for this game) starts the lawn.
      {"hover_bovver_c64_native", "hover_bovver", "Hover Bovver (Commodore 64)", System::C64,
       {"C64/hoverbovver-c64.zip"}, {}, false, {}, true, 1},
      // Atari 8-bit (1984): "Hover Bovver.atr" (15120 bytes, boot disk; md5 49881b10...), the owner's download from
      // Jeff's own site (2026-12-13; his approval) - its title was rewritten by a cracking group ("THE J.R.P.A.
      // PRESENTS ... DISTRIBUTED BY THE COCAINE BBS"), kept as it is. Atari8/hoverbovver-atari8.atr. Emulated only.
      {"hover_bovver_a8", "hover_bovver", "Hover Bovver (Atari 8-bit, emulated)", System::Atari8,
       {"Atari8/hoverbovver-atari8.atr"},
       {{"atari800_system", "800XL (64K)"}, {"atari800_internalbasic", "disabled"}, {"atari800_ntscpal", "PAL"}}},
      // Native: atarilite (the boot disk; players / missiles).
      {"hover_bovver_a8_native", "hover_bovver", "Hover Bovver (Atari 8-bit)", System::Atari8,
       {"Atari8/hoverbovver-atari8.atr"}, {}, false, {}, true, 1},
      // Revenge of the Mutant Camels (1984, C64): RevOTMC, 38916 bytes at $0801. mwenge: revengeofthemutantcamels.
      // PAL only: on an NTSC machine its raster chain ($60 / $D8 / $F8) never draws the landscape, the camel or the
      // sprites (VICE NTSC: the score lines and stars only).
      {"rmc_c64", "rmc", "Revenge of the Mutant Camels (Commodore 64, emulated)", System::C64, {"C64/rmc-c64.zip"},
       kC64, false, {}, false, 1, true},
      // Native: c64lite (mwenge's commented source: reference\revengeofthemutantcamels\src).
      {"rmc_c64_native", "rmc", "Revenge of the Mutant Camels (Commodore 64)", System::C64, {"C64/rmc-c64.zip"}, {},
       false, {}, true, 2, true},
      // Return of the Mutant Camels (1987, C64; Mastertronic MAD; "Revenge II", its tape file "R.M.C.2" - owner 2026-12-11:
      // "Mutant Camels 2"): Ric64's C64 Tape Archive's tap (archive.org ric64s-c64tapearchive, md5 0dc9fd02...),
      // C64/romc-c64.tap. Played from C64/romc-c64.prg: the game as the tape's turbo leaves it, made by
      // tools/romc_extract.py (the tape loads for ~5 minutes; the prg, $0801-$FF36 unpacked, starts at once - it
      // relies on autostart's RAM injection, so never tape = true here). mwenge:
      // returnofthemutantcamels (his orig/ is Rollin Hand's crack). NOTES.md "Mutant Camels 2".
      {"romc_c64", "romc", "Return of the Mutant Camels (Commodore 64, emulated)", System::C64, {"C64/romc-c64.prg"}, kC64},
      // Native: c64lite (the prg injected as VICE's autostart does, under the I/O and the KERNAL too); stick port 2
      // ($DC00). mwenge's reference/returnofthemutantcamels/src/romc.asm (Rollin Hand's crack: the game's RAM the same).
      {"romc_c64_native", "romc", "Return of the Mutant Camels (Commodore 64)", System::C64, {"C64/romc-c64.prg"}, {},
       false, {}, true, 2},
      // Ancipital (1984, C64): the owner's ancipital.d64 is a compilation disk (Dropzone first - autostart loads it
      // and hangs - then Ancipital, Danger Mouse, Jet Power Jack, Hypra Load): not a clean original. Instead
      // mwenge's reference/ancipital/orig/ancipital.prg (44236 bytes at $0801), copied as C64/ancipital-c64.prg
      // (2026-12-06; his orig files match the owner's images byte for byte where both exist).
      {"ancipital_c64", "ancipital", "Ancipital (Commodore 64, emulated)", System::C64, {"C64/ancipital-c64.prg"},
       kC64},
      // Native: c64lite (disasm/ancipital_decode.md: packed, SYS 2061 -> LaunchGame $4000; stick port 2).
      {"ancipital_c64_native", "ancipital", "Ancipital (Commodore 64)", System::C64, {"C64/ancipital-c64.prg"}, {},
       false, {}, true, 2},
      // Sheep in Space (1984, C64): no clean original found - the owner's two downloads were Airwolf Team's crack (its
      // intro and 3 trainers) and a d64 holding exactly mwenge's reference/sheepinspace/orig/sheepinspace.prg (38926
      // bytes at $0801, md5 07e00875...): HCR's crack, "CRACKED BY .HCR." on the title, no trainers. Its SYS 64738
      // resets the machine and the KERNAL starts it from its CBM80 signature at $8004. Owner 2026-12-10: ship the HCR
      // crack (the second exception after Iridis Alpha's), copied as C64/sheepinspace-c64.prg.
      {"sheep_in_space_c64", "sheep_in_space", "Sheep in Space (Commodore 64, emulated)", System::C64,
       {"C64/sheepinspace-c64.prg"}, kC64},
      // Native: c64lite (mwenge's commented source: reference\sheepinspace\src; stick port 2).
      {"sheep_in_space_c64_native", "sheep_in_space", "Sheep in Space (Commodore 64)", System::C64,
       {"C64/sheepinspace-c64.prg"}, {}, false, {}, true, 2},
      // Metagalactic Llamas - Battle at the Edge of Time (1984, C64; Aaron Liddiment and Jeff Minter): the owner's
      // GameBase MLLAMAS_04750_01.zip (uncracked, no trainers) - its T64's one program (8240 bytes at $0801, crunched:
      // SYS 2059, md5 18c244d3...) copied as C64/metagalacticllamas-c64.prg. (mwenge's metallama is the VIC-20 game.)
      {"metagalactic_llamas_c64", "metagalactic_llamas", "Metagalactic Llamas (Commodore 64, emulated)", System::C64,
       {"C64/metagalacticllamas-c64.prg"}, kC64},
      // Native: c64lite (stick port 2).
      {"metagalactic_llamas_c64_native", "metagalactic_llamas", "Metagalactic Llamas (Commodore 64)", System::C64,
       {"C64/metagalacticllamas-c64.prg"}, {}, false, {}, true, 2},
      // VIC-20 (1983): its own game - mets.prg, 3586 bytes at $1001 (unexpanded), SYS(4111); md5 6de67e67..., the
      // same as mwenge's reference/metallama/orig/metallama.prg (his commented source: reference\metallama\src).
      // The owner's download (2026-12-13), Vic/metagalacticllamas-vic20.prg. Title "F1:LEVEL 00  F7:BEGIN".
      {"metagalactic_llamas_vic20", "metagalactic_llamas", "Metagalactic Llamas (VIC-20, emulated)", System::Vic20,
       {"Vic/metagalacticllamas-vic20.prg"}, kVicBare},
      // Native: vic20lite (unexpanded).
      {"metagalactic_llamas_vic20_native", "metagalactic_llamas", "Metagalactic Llamas (VIC-20)", System::Vic20,
       {"Vic/metagalacticllamas-vic20.prg"}, {}, false, {}, true, 1},
      // Mama Llama (1985, C64): Mama_Llama, 47650 bytes at $0801. mwenge: mamallama.
      {"mama_llama_c64", "mama_llama", "Mama Llama (Commodore 64, emulated)", System::C64,
       {"C64/mamallama-c64.zip"}, kC64, false, {}, false, 1, true},   // (PAL only: on NTSC the title's splits break)
      // Native: c64lite (disasm/mamallama_decode.md: packed, SYS 2074 -> $4000; a raster chain at $20 / $60 / $A0 -
      // fine X scroll, extended colour from line 160, sprites 5-7 reused from line 96; stick port 2; F1 enters a level).
      {"mama_llama_c64_native", "mama_llama", "Mama Llama (Commodore 64)", System::C64, {"C64/mamallama-c64.zip"}, {},
       false, {}, true, 2, true},
      // Batalyx (1985, C64): Batalyx, 36163 bytes at $0801 (+ the manual, batalyx.txt). mwenge: batalyx.
      // Known to be bugged (owner): disasm/batalyx_decode.md (B1-B4). PAL only: on NTSC AMC II, Iridis Base and Cippy
      // overrun the frame - half speed, their splits lost every other frame (B1).
      {"batalyx_c64", "batalyx", "Batalyx (Commodore 64, emulated)", System::C64, {"C64/batalyx-c64.zip"}, kC64, false,
       {}, false, 1, true},
      // Native: c64lite (disasm/batalyx_decode.md): six sub-games, each run by a raster-IRQ chain once a frame (PAL); the
      // splits and AMC II's sprite multiplex need the per-line VIC (sprites by line). Stick port 2. Fixes (Enhanced):
      // NativeFixes.
      {"batalyx_c64_native", "batalyx", "Batalyx (Commodore 64)", System::C64, {"C64/batalyx-c64.zip"}, {}, false, {},
       true, 2, true},
      // Iridis Alpha (1986, C64): a tape (iridis-alpha.tap). mwenge: iridisalpha + iatheory. The legendary crash in
      // the bonus stages (owner): reproduce, find, fix in the native port. The owner's zip is cut short (95 KB of
      // ~155 KB): mwenge's reference/iridisalpha/orig/iridisalpha.prg (a 1995 crack) until 2026-12-14; now the
      // uncracked tape (Retro Gamer 12's coverdisc: C64/iridisalpha-c64.tap) as one .prg by tools/iridis_extract.py
      // (owner 2026-12-14: "the best version possible") - the same game and bytes (the bug at $BFFF too), no intro.
      {"iridis_alpha_c64", "iridis_alpha", "Iridis Alpha (Commodore 64, emulated)", System::C64,
       {"C64/iridisalpha-c64.prg"}, kC64, false, {}, false, 1, true},
      // Native: c64lite (disasm/iridisalpha_decode.md): frame-locked by raster IRQs (PAL); the planets' splits and the
      // star-field / lower-planet sprite multiplex need the per-line VIC. Stick port 2. The bonus-stage crash: NativeFixes.
      {"iridis_alpha_c64_native", "iridis_alpha", "Iridis Alpha (Commodore 64)", System::C64,
       {"C64/iridisalpha-c64.prg"}, {}, false, {}, true, 2, true},
      // Jeff's own demos, from Llamasoft's 1996 emulator set (Retro Gamer 12's coverdisc; owner 2026-12-14: add them).
      // Emulated only. Syncro: "Syncro 9" (Syncro Demo 1.prg, 17922 bytes at $0801) and Syncro II "2D!" (Syncro Demo
      // 2.prg, 3601 bytes) - Batalyx's Syncro II. Taurus / Torus: the "fractal sound structure demo from Iridis"
      // (Torus Demo 1.d64: TORUS_80.C64) and "Taurus / Torus Two" (Torus Demo 2.d64: TAURUS31.C64) - each disk's one
      // program taken off as C64/torus-demo1/2-c64.prg (2800 / 3635 bytes at $0801).
      {"syncro_c64", "syncro", "Syncro (Commodore 64, emulated)", System::C64, {"C64/syncro-demo1-c64.prg"}, kC64},
      {"syncro_c64_native", "syncro", "Syncro (Commodore 64)", System::C64, {"C64/syncro-demo1-c64.prg"}, {}, false, {},
       true, 2},
      {"syncro_ii_c64", "syncro_ii", "Syncro II (Commodore 64, emulated)", System::C64, {"C64/syncro-demo2-c64.prg"},
       kC64},
      {"syncro_ii_c64_native", "syncro_ii", "Syncro II (Commodore 64)", System::C64, {"C64/syncro-demo2-c64.prg"}, {},
       false, {}, true, 2},
      {"torus_c64", "torus", "Taurus / Torus (Commodore 64, emulated)", System::C64, {"C64/torus-demo1-c64.prg"}, kC64},
      {"torus_c64_native", "torus", "Taurus / Torus (Commodore 64)", System::C64, {"C64/torus-demo1-c64.prg"}, {}, false,
       {}, true, 2},
      {"torus_two_c64", "torus_two", "Taurus / Torus Two (Commodore 64, emulated)", System::C64,
       {"C64/torus-demo2-c64.prg"}, kC64},
      {"torus_two_c64_native", "torus_two", "Taurus / Torus Two (Commodore 64)", System::C64,
       {"C64/torus-demo2-c64.prg"}, {}, false, {}, true, 2},
      // Psychedelia (1984, C64) on our own machine, for THE MUSEUM's far wall (owner 2026-12-15: "the main full-fat
      // psych with the cool pixels", not Batalyx's). Its tile is still the Lightsynth Collection's psychedelia.exe:
      // no tile takes this row. The program off the collection's disk by tools/psychedelia_extract.py.
      {"psychedelia_c64_native", "psychedelia_museum", "Psychedelia (Commodore 64)", System::C64,
       {"C64/psychedelia-c64.prg"}, {}, false, {}, true, 2},
      // ---- Retro Gamer 12's coverdisc (2004: Llamasoft's own 1996 images; added 2026-12-14, owner) ----
      // Deflex V (1981, VIC-20, unexpanded): "Deflex V.prg", 3172 bytes at $1001, md5 3c80ad06...; all BASIC,
      // "(C) JEFF MINTER 1981".
      {"deflex_v_vic20", "deflex_v", "Deflex V (VIC-20, emulated)", System::Vic20, {"Vic/deflexv-vic20.prg"},
       kVicBare},
      {"deflex_v_vic20_native", "deflex_v", "Deflex V (VIC-20)", System::Vic20, {"Vic/deflexv-vic20.prg"}, {}, false,
       {}, true, 1},
      // Ratman (1982, VIC-20, 8K): "Ratman.prg", 5507 bytes at $1201, md5 778e5383...; SYS 4621 (an unpacker);
      // "(C) JEFF MINTER 1982 ... FROM LLAMASOFT!".
      {"ratman_vic20", "ratman", "Ratman (VIC-20, emulated)", System::Vic20, {"Vic/ratman-vic20.prg"}, kVic8K},
      {"ratman_vic20_native", "ratman", "Ratman (VIC-20)", System::Vic20, {"Vic/ratman-vic20.prg"}, {}, false, {},
       true, 1},
      // 3D Labyrinth (1982, VIC-20, 8K): "3D Labyrinth.prg", 8226 bytes at $1201, md5 24f23a50...; SYS 4623:RUN (an
      // unpacker, then its BASIC); "(C) JEFF MINTER", the Llamasoft llama while it builds a maze.
      {"3d_labyrinth_vic20", "3d_labyrinth", "3D Labyrinth (VIC-20, emulated)", System::Vic20,
       {"Vic/3dlabyrinth-vic20.prg"}, kVic8K},
      {"3d_labyrinth_vic20_native", "3d_labyrinth", "3D Labyrinth (VIC-20)", System::Vic20,
       {"Vic/3dlabyrinth-vic20.prg"}, {}, false, {}, true, 1},
      // Blitzkrieg (1982, VIC-20, unexpanded; added 2026-12-15, owner): the owner's download (2026-12-13,
      // Vic/blitzkrieg-vic20.tap, md5 f29543ce...), a plain three-file ROM-loader tape - "BLITZKREIG BY LLAMASOFT
      // SOFTWARE (C) JEFF MINTER 1982" (the tape's spelling; once Bomb Buenos Aires). All BASIC. Played from the game
      // off the tape as one program (tools/blitzkrieg_extract.py -> Vic/blitzkrieg-vic20.prg: a line 0 does the
      // loader's POKEs, the characters at $1C00), as Iridis Alpha's: the tape in VICE runs its loader and title, then
      // loads the rest at the tape's speed (VICE warps only the first file) - about 4 minutes.
      {"blitzkrieg_vic20", "blitzkrieg", "Blitzkrieg (VIC-20, emulated)", System::Vic20, {"Vic/blitzkrieg-vic20.prg"},
       kVicBare},
      {"blitzkrieg_vic20_native", "blitzkrieg", "Blitzkrieg (VIC-20)", System::Vic20, {"Vic/blitzkrieg-vic20.prg"}, {},
       false, {}, true, 1},
      // ---- ZX Spectrum (Fuse, 48K): Jeff's own Spectrum games (Retro Gamer 12's coverdisc = Llamasoft's 1996 set;
      // added 2026-12-15, owner). Snapshots (.z80, version 1: a 48K machine). Emulated. ----
      // Super Deflex (1982): "Super Deflex.z80", md5 1dc0eb1f...
      {"super_deflex_zx", "super_deflex", "Super Deflex (ZX Spectrum, emulated)", System::Spectrum,
       {"ZX/superdeflex-zx.z80"}, {{"fuse_machine", "Spectrum 48K"}}},
      {"super_deflex_zx_native", "super_deflex", "Super Deflex (ZX Spectrum)", System::Spectrum,
       {"ZX/superdeflex-zx.z80"}, {}, false, {}, true, 1},
      // Headbangers Heaven (1983): "Headbangers Heaven.z80", md5 5e4b3e98...
      {"headbangers_heaven_zx", "headbangers_heaven", "Headbangers Heaven (ZX Spectrum, emulated)", System::Spectrum,
       {"ZX/headbangersheaven-zx.z80"}, {{"fuse_machine", "Spectrum 48K"}}},
      {"headbangers_heaven_zx_native", "headbangers_heaven", "Headbangers Heaven (ZX Spectrum)", System::Spectrum,
       {"ZX/headbangersheaven-zx.z80"}, {}, false, {}, true, 1},
      // Defenda (1982, VIC-20, 8K): "Defenda.prg", 11776 bytes at $1201-$3FFF, md5 2746c049...; a BASIC title
      // ("DEFENDA IS NOW LOADING", the points table), then SYS 7424. Andes Attack's earlier form.
      {"defenda_vic20", "defenda", "Defenda (VIC-20, emulated)", System::Vic20, {"Vic/defenda-vic20.prg"}, kVic8K},
      {"defenda_vic20_native", "defenda", "Defenda (VIC-20)", System::Vic20, {"Vic/defenda-vic20.prg"}, {}, false, {},
       true, 1},
      // Rox 64 (C64): "Rox 64.prg", 5628 bytes at $0801, md5 0d619def...; SYS 2080; "ROX 64 BY JEFF MINTER".
      {"rox_64_c64", "rox_64", "Rox 64 (Commodore 64, emulated)", System::C64, {"C64/rox64-c64.prg"}, kC64},
      {"rox_64_c64_native", "rox_64", "Rox 64 (Commodore 64)", System::C64, {"C64/rox64-c64.prg"}, {}, false, {}, true,
       2},
      // ---- The Gridrunner Collection's (folded in 2026-12-14 from C:\Gridrunner @ 56f0664; files in Gridrunner\) ----
      {"gridrunner_c64", "gridrunner", "Gridrunner (Commodore 64, emulated)", System::C64, {"Gridrunner/gridrunner-c64.zip"},
       {{"vice_c64_model", "C64 PAL auto"}, {"vice_joyport", "1"}}},
      // Native (emulation++): the original program (mwenge's reference/gridrunner/orig/gridrunner.prg, 8449 bytes: a
      // relocator at $080D copies the game to $8000) on our 6502 in c64lite; joystick port 1 ($DC11).
      {"gridrunner_c64_native", "gridrunner", "Gridrunner (Commodore 64)", System::C64,
       {"Gridrunner/gridrunner-c64.prg"}, {}, false, {}, true, 1},
      // VIC-20: the HES cartridge (owner's choice over Jeff's tape original, gridrunner-vic20.zip, 2026-11-28 - it starts
      // at once and feels better). 4 KB at $A000, "A0CBM" autostart: the tape program assembled at $A000 - 94%
      // identical once relocated; differs in its start-up, title ("BY JEFF MINTER! (C) 1982 H.E.S."), a dozen small
      // patches and 512 more bytes. A .prg loading at $A000 is attached as an $A000 cartridge by vice-libretro.
      // (Its own id, so the tape version's save states never load into it.)
      {"gridrunner_vic20_cart", "gridrunner", "Gridrunner (VIC-20, emulated)", System::Vic20,
       {"Gridrunner/gridrunner-vic20-cart.prg"},
       {{"vice_vic20_model", "VIC20 PAL"}, {"vice_vic20_memory_expansions", "none"}}},
      // Native (emulation++): the same cartridge on our 6502 in vic20lite (the machine's real ROMs, VICE's copies).
      {"gridrunner_vic20_native", "gridrunner", "Gridrunner (VIC-20)", System::Vic20,
       {"Gridrunner/gridrunner-vic20-cart.prg"}, {}, false, {}, true, 1},
      {"gridrunner_a8", "gridrunner", "Gridrunner (Atari 8-bit, emulated)", System::Atari8, {"Gridrunner/gridrunner-atari8.zip", "gridrunner.xex"},
       {{"atari800_system", "800XL (64K)"}, {"atari800_internalbasic", "disabled"}, {"atari800_ntscpal", "PAL"}}},
      // Native (emulation++): the same disk booted on our 6502 in atarilite (an 800XL with AltirraOS); joystick 1.
      {"gridrunner_a8_native", "gridrunner", "Gridrunner (Atari 8-bit)", System::Atari8,
       {"Gridrunner/gridrunner-atari8.zip"}, {}, false, {}, true, 1},
      {"matrix_c64", "matrix", "Matrix (Commodore 64, emulated)", System::C64, {"Gridrunner/matrix-c64.prg"},
       {{"vice_c64_model", "C64 PAL auto"}, {"vice_joyport", "1"}}},
      // Native (emulation++): the same program on our 6502 in c64lite (as Gridrunner's); joystick port 1 ($DC01).
      {"matrix_c64_native", "matrix", "Matrix (Commodore 64)", System::C64, {"Gridrunner/matrix-c64.prg"}, {}, false,
       {}, true, 1},
      {"matrix_vic20", "matrix", "Matrix (VIC-20, emulated)", System::Vic20, {"Gridrunner/matrix-vic20.zip"},
       {{"vice_vic20_model", "VIC20 PAL"}, {"vice_vic20_memory_expansions", "auto"}}},
      // Native (emulation++): the same program (matrix.prg, $1201: an 8K expansion at $2000, SYS 8192) on our 6502 in
      // vic20lite - booted by the real ROMs, put in RAM at READY and RUN typed.
      {"matrix_vic20_native", "matrix", "Matrix (VIC-20)", System::Vic20, {"Gridrunner/matrix-vic20.zip"}, {}, false,
       {}, true, 1},
      // Matrix C16 (Aaron Liddiment's 1986 conversion; our file has a 1988 crack header "CST"): its start copies the
      // program to $FD00 down, sized by the end-of-load pointer $9D/$9E - so a Plus/4 (64K) and a real LOAD (as a tape;
      // VICE's libretro build injects a .prg into RAM, leaving $9D/$9E unset, and it hangs after RUN).
      {"matrix_c16", "matrix", "Matrix (C16 / Plus/4, emulated)", System::C16, {"Gridrunner/matrix-c16.zip"},
       {{"vice_plus4_model", "PLUS4 PAL"}, {"vice_joyport", "1"}}, true, {}, false, 1, /*pal_only*/ true},
      // Native (emulation++): the same program on our 6502 in c16lite as a Plus/4 (64K: its relocator copies it under
      // $FD00), the end-of-load pointer $9D / $9E set as a LOAD sets it; joystick port 1. PAL only (as VICE's).
      {"matrix_c16_native", "matrix", "Matrix (C16 / Plus/4)", System::C16, {"Gridrunner/matrix-c16.zip"}, {}, false,
       {}, true, 1, /*pal_only*/ true},
      {"voidrunner_c16", "voidrunner", "Voidrunner (C16, emulated)", System::C16, {"Gridrunner/voidrunner-c16.zip"},
       {{"vice_plus4_model", "C16 PAL"}, {"vice_joyport", "1"}}},
      // Native (emulation++): the same program (= mwenge's original) on our 6502 in c16lite (a C16: 16K, the real
      // ROMs); joystick port 1.
      {"voidrunner_c16_native", "voidrunner", "Voidrunner (C16)", System::C16, {"Gridrunner/voidrunner-c16.zip"}, {},
       false, {}, true, 1},
      // Voidrunner C64 reads joystick port 2 (the C16 one port 1). PAL only: on an NTSC C64 its raster IRQ's once-a-frame
      // work (colour bars, sound, joystick read) runs every other frame - the bars blink at 30 Hz.
      {"voidrunner_c64", "voidrunner", "Voidrunner (Commodore 64, emulated)", System::C64, {"Gridrunner/Voidrunner_C64_EN.zip"},
       {{"vice_c64_model", "C64 PAL auto"}, {"vice_joyport", "2"}}, false, {}, false, 1, /*pal_only*/ true},
      // Native (emulation++): the same tape's program on our 6502 in c64lite (the real ROMs); joystick port 2.
      {"voidrunner_c64_native", "voidrunner", "Voidrunner (Commodore 64)", System::C64,
       {"Gridrunner/Voidrunner_C64_EN.zip"}, {}, false, {}, true, 2, /*pal_only*/ true},
      // (sgr_amiga, Super Gridrunner on PUAE, dropped 2026-12-15 (owner): the core isn't built here and the tile runs
      // sgr.exe's own Amiga. retro8's Amiga support went with it in the 2026-12-15 cleanup.)
  };
  return v;
}

const Version* Find(const std::string& id) {
  for (const Version& v : All())
    if (id == v.id) return &v;
  return nullptr;
}

const char* TileOf(const char* game) {
  static const std::pair<const char*, const char*> kShared[] = {
      {"defenda", "andes_attack"}, {"torus_two", "torus"}, {"rox_64", "rox_iii"}};
  for (const auto& [g, t] : kShared)
    if (std::strcmp(game, g) == 0) return t;
  return game;
}

const char* CoreDll(System s) {
  switch (s) {
    case System::C64: return "vice_x64sc_libretro.dll";
    case System::Vic20: return "vice_xvic_libretro.dll";
    case System::C16: return "vice_xplus4_libretro.dll";
    case System::Atari8: return "atari800_libretro.dll";
    case System::Spectrum: return "fuse_libretro.dll";
  }
  return "";
}

std::vector<std::string> ImageExts(System s) {
  if (s == System::Atari8) return {".atr", ".xex", ".atx", ".cas"};
  if (s == System::Spectrum) return {".tzx", ".tap", ".z80", ".sna"};
  return {".prg", ".t64", ".d64", ".tap", ""};
}

// Zoom boxes: measured per version with tools/content_box.py once its game is in (none yet: the whole picture).
bool FillBox(const Version& v, int pic_w, int pic_h, Box* box) {
  static const struct { const char* id; Box box; } boxes[] = {
      {"gridrunner_c64", {320, 200, 0, 0, 320, 184}},          // 23 rows: the bottom zapper's is the last
      {"matrix_c64", {320, 200, 0, 0, 320, 184}},
      {"gridrunner_c64_native", {384, 272, 32, 36, 320, 184}},  // (c64lite's picture: the screen at 32, 36)
      {"matrix_c64_native", {384, 272, 32, 36, 320, 184}},
      {"matrix_c16_native", {384, 272, 32, 36, 320, 200}},   // (25 rows: the C16's grid is 2 rows taller)
      // 22 characters of 16: the zapper's lane on the left, the grid to the right edge - 16 black on the right to
      // balance it, and 5 above and below (owner); past the picture is black. The HES cartridge moves the screen
      // when play starts (LDA #$03 / STA $9000 at $AE01: the VIC's horizontal origin, NTSC 5 / PAL 12 by the KERNAL),
      // off VICE's borderless window - so VICE keeps a border (FillBorder) and the box is where the play screen is
      // (measured by matching the banner and grid against the native picture): NTSC small border 396 x 220, the
      // screen at 6, 18 (the title one column right, as on a TV); PAL (full border 448 x 284) would put it at -8, 48 -
      // half the zapper's lane is past the picture (a PAL VIC-20 with this NTSC cartridge: past the TV's edge).
      {"gridrunner_vic20_cart", {396, 220, 6, 13, 368, 178}},
      {"gridrunner_vic20_cart", {448, 284, 32, 43, 368, 178}},   // PAL with CartFixes (origin 10): measured
      // (vic20lite's picture, 248 lines: play's screen at 16, 32 - a column left of the title's. GitHub #11: the row was
      // still for a 232-line picture, so the machine's standard box was taken, and the zapper on the left was cut off)
      {"gridrunner_vic20_native", {416, 248, 16, 27, 368, 178}},
      {"matrix_vic20_native", {416, 248, 32, 32, 352, 184}},   // (the whole 22 x 23 screen, as VICE's borderless)
      {"gridrunner_a8", {336, 240, 8, 24, 320, 176}},           // (the 320 x 192 playfield's top 22 rows)
      {"gridrunner_a8_native", {336, 240, 8, 24, 320, 176}},    // (atarilite's picture: as atari800's)
      // Hellgate VIC-20: its 25 x 30 screen in VICE's uncropped PAL picture (FillBorder "disabled")
      {"hellgate_vic20", {448, 284, 32, 20, 400, 240}},
      // Traxx VIC-20: the same size, origin 9 / 26 (a step left, two lines down)
      {"traxx_vic20", {448, 284, 24, 24, 400, 240}},
      // Rox III moves its screen down on NTSC (its PAL origin: NtscBugFixes) - the box holds it either way: fixed, its
      // screen 30 lines from the box's top and 26 from its bottom; dropped (bug_fixes off), its ground just inside
      {"rox_iii_vic20", {448, 284, 24, 24, 400, 240}},
      // Ratman: play's 28 rows (origin 15 on NTSC with its fix, 28 on PAL: 20 lines above the KERNAL's either way) and
      // the title's 23 (the KERNAL's place) - one box holding both
      {"ratman_vic20_native", {416, 248, 32, 12, 352, 224}},
      {"ratman_vic20", {400, 234, 32, 2, 352, 224}},    // (VICE's whole NTSC picture: measured)
      {"ratman_vic20", {448, 284, 48, 28, 352, 224}},   // (PAL)
      // Hellgate C64: the game uses 35 of the 40 columns, from the left - centred on them
      {"hellgate_c64", {320, 200, 0, 0, 280, 200}},
      // Ancipital: its score line is the screen's first line and its walls its last / outer ones - the CRT's curvature
      // (corners ~1% out, a 2-pixel soft edge) took their tops off (owner 2026-12-10): 8 pixels of black all round
      {"ancipital_c64_native", {384, 272, 24, 28, 336, 216}},
      // (Return of the Mutant Camels opens the top and bottom borders: the camel heads above the score from line 25, a
      // wave's "BEAST......." under the ground to line ~271 - kept)
      {"romc_c64_native", {384, 272, 32, 10, 320, 250}},
      {"ancipital_c64", {320, 200, -8, -8, 336, 216}},
  };
  for (const auto& b : boxes)
    if (*b.id && std::string(v.id) == b.id && b.box.pic_w == pic_w && b.box.pic_h == pic_h) { *box = b.box; return true; }
  return false;
}

uint16_t NativeFreeRoutine(const Version& v) {
  // Gridrunner VIC-20 (the HES cart): DrawLasers ($A445, entered by JMP from MaybeFireBulletsAndLasers at $A43C)
  // redraws the 17-cell vertical beam - each cell's screen address found by adding 22 a row in a loop - for every cell
  // the horizontal beam moves: through a sweep the game gets ~37 main-loop passes a frame instead of ~75, some frames
  // 1-7 (the ship and droids all but stop, then lurch). Same in VICE: it's the original's.
  if (std::string(v.id) == "gridrunner_vic20_native") return 0xA445;
  // Matrix VIC-20: the same in AnimateCamelsAndLaserZaps - every step of the horizontal laser's head redraws the
  // 19-cell vertical beam ($2683, b2683 in mwenge's disassembly; reached by JMP / branch inside it, so free until its
  // RTS), and the final step clears the beam and scans the whole grid for pods: through a sweep ~25 passes a frame
  // instead of ~68, some frames 9.
  if (std::string(v.id) == "matrix_vic20_native") return 0x2683;
  if (std::string(v.id) == "matrix_c64_native") return 0x86DF;   // (the C64's b86DF: the same routine, 19 rows)
  if (std::string(v.id) == "matrix_c16_native") return 0x16FF;   // (the C16's: the same routine, 21 rows)
  return 0;
}

constexpr int kVr16Pass = 205;   // (the pass log: 209 cycles a pass on average over busy PAL play, 199 NTSC; median 98)
// Matrix C64 at 90% (owner, 2026-12-04: "the enemies are hard to keep up with" - measured: the original's speed, ours
// within 4% of VICE; the squads step a cell every 2 frames). Every other version: the original's.
double NativeSpeed(const Version& v) { return std::string(v.id) == "matrix_c64_native" ? 0.9 : 1.0; }

// Deflex V (all BASIC: disasm\deflex_v_vic20.bas): the ball steps once a pass of lines 200-300, which take as long
// as BASIC does - and with moving targets every DF + 1 passes the target is moved (GOSUB 4000: several times a pass's
// cost), so the ball hitched (owner 2026-12-14). Paced at line 200, each pass the mean of the last 64.
bool NativePassLine(const Version& v, uint16_t* line, int* cycles) {
  if (std::string(v.id) == "deflex_v_vic20_native") {
    *line = 200;
    *cycles = 20000;
    return true;
  }
  // Blitzkrieg (2026-12-15): the bomber steps a cell a pass of lines 200-300 - its own delay loop (line 270, shorter
  // each wave) and, with a bomb in the air, GOSUB 2000 twice (two rows of the bomb, its hits) - so it hitched while a
  // bomb fell. Paced at line 200, each pass the mean of the last 64.
  if (std::string(v.id) == "blitzkrieg_vic20_native") {
    *line = 200;
    *cycles = 60000;
    return true;
  }
  // The Spectrum's (zxlite: T-states; the ROM's BEEP keeps its own time): Superdeflex's play loop (lines 300-700, Sid a
  // cell a pass - longer passes where a bat or the laser BEEPs), Headbangers Heaven's (500-700: the hammers and Chico).
  if (std::string(v.id) == "super_deflex_zx_native") {
    *line = 300;
    *cycles = 600000;
    return true;
  }
  if (std::string(v.id) == "headbangers_heaven_zx_native") {   // (from line 600, where it reads N / M: Chico's steps
    *line = 600;                                                 // even - from 500 the work before 600 varies)
    *cycles = 750000;
    return true;
  }
  if (std::string(v.id) == "rox_64_c64_native") {   // (its play loop, lines 300-500: owner 2026-12-14, "not smooth")
    *line = 300;
    *cycles = 40000;
    return true;
  }
  return false;
}

bool NativePassIrqFree(const Version& v) {
  const std::string id = v.id;
  return id == "laser_zone_c64_native" || id == "hover_bovver_c64_native" || id == "ancipital_c64_native";
}

bool NativePassClock(const Version& v, uint16_t* pc, int* cycles, bool* follow, uint16_t* exit) {
  if (follow) *follow = false;
  if (exit) *exit = 0;
  // Gridrunner VIC-20 (the HES cart): the main loop at $A208 (9 JSRs, JMP $AF57 -> JSR $AF2C, JMP $A208). Measured
  // over 5000 frames of busy play, the laser's redraw free: 216 cycles a pass typically, 228 on average (74 passes an
  // NTSC frame, 97 a PAL one) - 1 in 100 over 900, some 3,600 - 14,000.
  if (std::string(v.id) == "gridrunner_vic20_native") {
    *pc = 0xA208;
    *cycles = 228;
    return true;
  }
  // Gridrunner Atari 8-bit: MainGameLoop $3543 (9 JSRs, JMP back; everything steps by passes - the ship every 144,
  // the zappers 288, the droids 160, the laser's head 32). Over 6000 frames of busy play (two seeds), NTSC and PAL
  // alike: 370 cycles a pass on average (median 339; UpdatePods' screen scan up to ~3,000) - 51 passes an NTSC frame.
  if (std::string(v.id) == "gridrunner_a8_native") {
    *pc = 0x3543;
    *cycles = 370;
    return true;
  }
  // Matrix VIC-20: MainGameLoop $2343 (7 JSRs, JMP back; everything steps by passes - the ship and zappers on
  // frameControlCounter, 256 passes round). Measured over 5300 frames of busy play, the laser's redraw free: 254
  // machine cycles a pass on average, NTSC and PAL alike (66.7 passes an NTSC frame, 87 PAL); median 235.
  if (std::string(v.id) == "matrix_vic20_native") {
    *pc = 0x2343;
    *cycles = 254;
    return true;
  }
  // Matrix C64: MainGameLoop $83C4. Over 5300 busy frames, the laser's redraw free: the game's own work 188 cycles a
  // pass on average (median 171), NTSC and PAL alike - the KERNAL IRQ's time left out: c64lite keeps it real (it
  // grows several-fold while the stick is held: joystick port 1 reads as keys - the game slows as on the hardware).
  if (std::string(v.id) == "matrix_c64_native") {
    *pc = 0x83C4;
    *cycles = 188;
    return true;
  }
  // Matrix C16 (Aaron Liddiment's conversion): its main loop $135D (8 JSRs: the C64's 7 + a colour cycle). Over
  // 10,600 busy PAL frames (two seeds), the laser's redraw free: 297 cycles a pass on average (median 269), the same
  // on both seeds - fixed, as the C64's.
  if (std::string(v.id) == "matrix_c16_native") {
    *pc = 0x135D;
    *cycles = 297;
    return true;
  }
  // Voidrunner C64: its main loop $6350 (4 JSRs - ships every 64 passes, shots 24, enemies 48 - and the life-over
  // check). Very uneven: median 98 cycles a pass, 1 in 100 over 2,300 (the enemy batch: up to 15,948), 1 to 80
  // passes a frame. A pass's cost follows how much is alive (2 to 3 times over a game), so no one share fits: a
  // fixed one ran busy play 13-17% fast or slow by seed. The share follows the game (c64lite: the mean of the last
  // 384 passes, starting at 222) - the original's speed, busy or not, evenly paced. The enemy batch passes reach
  // ~25,000 cycles (every 288 passes in a full field) - all in the share (c64lite: following, a pass is out of the
  // loop only past 60,000 cycles or at the exit, $6361: the life's or level's end - its time real from there).
  if (std::string(v.id) == "voidrunner_c64_native") {
    *pc = 0x6350;
    *cycles = 222;
    if (follow) *follow = true;
    if (exit) *exit = 0x6361;
    return true;
  }
  // Voidrunner C16 (the original the C64 one converts): its main loop $3310 (the same 4 JSRs - ships every 96 passes,
  // shots 32, enemies 48), as uneven; the share follows the game as the C64's (starting at kVr16Pass) - its enemy
  // batch passes ~16,000 cycles every 288 passes, in the share too; the exit $3321 (playerIsAlive set).
  if (std::string(v.id) == "voidrunner_c16_native") {
    *pc = 0x3310;
    *cycles = kVr16Pass;
    if (follow) *follow = true;
    if (exit) *exit = 0x3321;
    return true;
  }
  // Laser Zone VIC-20: no frame timing at all - everything counts main-loop passes ($2150; $3C counts each pass down
  // from $A0, the stick is read and the guns step once a 161-pass cycle). Passes cost 253-284 cycles mostly, 1300-2600
  // when busy (~2%): a cycle took 2.71-3.26 frames (busy screens slower). Average in play 306 (busy_replay, 20000
  // frames, NTSC): every cycle 2.90 frames.
  if (std::string(v.id) == "laser_zone_vic20_native") {
    *pc = 0x2150;
    *cycles = 306;
    return true;
  }
  // Laser Zone C64: the same - flat out, counting passes of its main loop ($8349: $0E counts 44 passes between stick
  // and collision reads, the guns a pixel a read). Passes 118 cycles mostly, mean 136 in play; ~101.3 a frame (NTSC),
  // 89-115 as the screen gets busy. The clock's value is set so a frame has that mean (sprite DMA aside: c64lite
  // scales the share by it).
  // Andes Attack VIC-20: flat out (the KERNAL IRQ stays on); main loop $1E00 (23 JSRs). Passes ~1130-2770 cycles,
  // ~once in 15 frames a 15000-16000 one (the screen copied from the terrain map: s_1C00) - 3 to 15 passes a frame,
  // 11.51 on average in play (NTSC): 1447 (16965 / 11.51 less the IRQs, which the pass clock adds on top).
  if (std::string(v.id) == "andes_attack_vic20_native" || std::string(v.id) == "defenda_vic20_native") {   // (Defenda: the same code)
    *pc = 0x1E00;
    *cycles = 1447;
    return true;
  }
  // Metagalactic Llamas VIC-20 (mwenge: reference\metallama): MainGameLoop $11CA - five JSRs and WaitALittleWhile (a
  // ~330-cycle delay), flat out; every mover counts passes (shots 16, the barrier 32, the llama a half cell 80, spiders
  // a27 - by the level). Passes 418 cycles mostly, up to ~11500 (spiders redrawn): 10-33 a frame, the original ~2.5x
  // faster on a quiet screen than a busy one. 21.38 a frame on average in busy play, level 1 (NTSC): 16965 / 21.38.
  if (std::string(v.id) == "metagalactic_llamas_vic20_native") {
    *pc = 0x11CA;
    *cycles = 793;
    return true;
  }
  // Abductor VIC-20 (disasm\abductor_vic20.asm): the main loop at $1108 never waits for the frame - every move counts
  // passes (the ship 256, its shot 96, aliens 2 x $34). Passes 222 cycles mostly, up to ~6200: 46-80 a frame, 71.4 on
  // average in busy play (NTSC): 16965 / 71.4.
  if (std::string(v.id) == "abductor_vic20_native") {
    *pc = 0x1108;
    *cycles = 238;
    return true;
  }
  // Traxx VIC-20 (disasm\traxx_vic20.asm): the main loop at $2250 never waits either - everything moves on one beat of
  // $0E x $0D passes. Passes 222 cycles mostly, up to ~7100: 229 on average in busy play.
  if (std::string(v.id) == "traxx_vic20_native") {
    *pc = 0x2250;
    *cycles = 229;
    return true;
  }
  // Hellgate VIC-20: flat out (MainGameLoop $1E96: 4 JSRs, each counting its own countdown down a pass); its IRQ
  // (colour pulse) chained to the KERNAL's. Passes mostly 81 cycles, a few to ~7000-23000: 24-48 a frame, 33.91 on
  // average in play (NTSC). The share: 16965 / 33.91 = 500 (measured: the IRQs add nothing on top here).
  if (std::string(v.id) == "hellgate_vic20_native") {
    *pc = 0x1E96;
    *cycles = 500;
    return true;
  }
  // Hellgate C64 (the VIC-20's code ported): MainGameLoop $548A; passes 12.81 a frame natively in play (NTSC; 8-18),
  // ~1.6% under VICE's (its title loop's counter: 36.8 a frame against 37.4) - the clock gives VICE's ~13.0.
  // Attack of the Mutant Camels: MainGameLoop $1500 (flat out; the IRQ only times the camels' legs); passes 22.06 a frame
  // natively in play (NTSC; 16-27), ~1.3% under VICE's (the per-pass counters $28 / $13) - the clock gives ~22.35.
  // Revenge of the Mutant Camels (PAL only): main loop j93F7 ($93F7: four JSRs, flat out; the raster IRQs - ~26% of the
  // CPU - scroll and animate); 50.95 passes a frame natively in random play (48-60), as VICE's (its per-pass counter
  // $34: 0.998) - the clock keeps that, evenly.
  // Hover Bovver: main loop j9082 ($9082: five JSRs and a ~640-cycle delay, flat out; the IRQs free -
  // NativePassIrqFree: the KERNAL's scan grows while the port-1 stick is held, as it reads the keyboard's lines).
  // Natively 15.40 passes a frame in random play (11-20); VICE (decode sheet) 15.0-15.7 steering and mowing, 18.7 with
  // the stick let go - the clock keeps play's rate (the chasers no longer quicken ~20% when you let go).
  // Ancipital: the clock on the game's STEP (b45C0, $45C0: one every 192 passes of the idle loop j45B5), the IRQ
  // free (it moves the enemies every frame - real time). VICE NTSC: 1.51 steps a frame in busy play (1.37-1.95 by
  // the load: 0-3 in any one frame); by the room timer (a step each) VICE 1.501 in play, native unpaced 1.480. Share
  // 9430 (between 9273: 1.541 and 9673: 1.439 - noisy: the runs' play differs).
  if (std::string(v.id) == "ancipital_c64_native") {
    *pc = 0x45C0;
    *cycles = 9430;
    return true;
  }
  // Sheep in Space: main loop j865A ($865A: five JSRs, each counting its own divider down a pass), flat out; the raster
  // IRQs (4 bands: two scrolled, sprites 4-7 reused in three) take ~63% of the CPU in play. Passes 0-19 a frame; by its
  // per-pass counters a3D (/9) and a4C06 (/32), in the same scripted play, VICE 6.90 a frame, native unpaced 7.06
  // (8.08 before c64lite counted the reused sprites' DMA line by line). The clock: the unpaced mean, evenly (the
  // pass log: 6.77 unpaced, 6.75 at 725).
  if (std::string(v.id) == "sheep_in_space_c64_native") {
    *pc = 0x865A;
    *cycles = 725;
    return true;
  }
  // Metagalactic Llamas C64 (a VIC-20 port: its sound written to the VIC-20's registers in RAM, the IRQ turning them
  // into SID): main loop j4756 ($4756: five JSRs and a short delay, s48C0), flat out; the IRQ (once a frame, line 0)
  // moves sprites 3-7 on their own timers. By its per-pass counter $14 (/56) in the same scripted play: VICE 21.44
  // passes a frame, native unpaced 21.74 (1.4% fast); at 787 cycles a pass 21.38 - VICE's, evenly (VICE has frames
  // with no pass at all: a few slow passes - the clock spreads them).
  if (std::string(v.id) == "metagalactic_llamas_c64_native") {
    *pc = 0x4756;
    *cycles = 787;
    return true;
  }
  // Return of the Mutant Camels: main loop j24CC ($24CC: a $40-pass spawn divider, s28D9 - the enemies' per-sprite
  // countdowns, a step at zero - and s2E0B, its per-pass counter $2E09), flat out; the raster IRQ chain (p0A69: five
  // handlers - player, scroll, border opening) ~45% of the CPU. A pass's own work is even: median 1112 cycles (p5 883,
  // p95 1138). By $2E09 in the same scripted play (frames 1000-2200): VICE 8.61 passes a frame, native unpaced 8.71
  // (1.2% fast). The clock (its share scaled by the frame's sprite DMA) at 1190: 8.61 - VICE's, evenly.
  if (std::string(v.id) == "romc_c64_native") {
    *pc = 0x24CC;
    *cycles = 1190;
    return true;
  }
  if (std::string(v.id) == "hover_bovver_c64_native") {
    *pc = 0x9082;
    *cycles = 1045;
    return true;
  }
  if (std::string(v.id) == "rmc_c64_native") {
    *pc = 0x93F7;
    *cycles = 271;
    return true;
  }
  if (std::string(v.id) == "amc_c64_native") {
    *pc = 0x1500;
    *cycles = 637;
    return true;
  }
  if (std::string(v.id) == "hellgate_c64_native") {
    *pc = 0x548A;
    *cycles = 1196;
    return true;
  }
  if (std::string(v.id) == "laser_zone_c64_native") {
    *pc = 0x8349;
    *cycles = 159;   // (the KERNAL IRQ free - NativePassIrqFree: 16095 NTSC CPU cycles a frame / 101.3)
    return true;
  }
  return false;
}

std::vector<CartFix> CartFixes(const Version& v) {
  // Gridrunner's HES cartridge (a US, NTSC release) moves the screen one column left when play starts: LDA #$03 /
  // STA $9000 at $AE01 - the NTSC KERNAL's origin 5 less 2. On PAL (origin 12) that 3 throws it far left (half the
  // zapper's lane and the banner's G past even VICE's full picture): PAL gets 12 - 2 = 10 (owner 2026-11-29).
  // (the native version too: the zoom box then fits both)
  if (std::string(v.id) == "gridrunner_vic20_cart" || std::string(v.id) == "gridrunner_vic20_native") return {{0xAE02, 0x03, 0x0A}};
  return {};
}

uint16_t BootSkip(const Version& v, bool* hold_fire) {
  const std::string id = v.id;
  *hold_fire = false;
  if (id == "batalyx_c64_native") return 0xC021;   // TS_Loop2: the decruncher (~1500 frames of border flashing) done, the title up
  // (Iridis Alpha: $0127, the 1995 crack's intro, until 2026-12-14 - the uncracked tape's program shows its own title
  // from the first frame: nothing to skip. With the address kept it fast-forwarded 6000 frames of the title for nothing.)
  return 0;
}

uint16_t BootSkipLine(const Version& v) {
  // Rox 64 (owner 2026-12-14: "skip the C64 load screen"): READY / RUN and its set-up (sprites READ from DATA) to the
  // title's wait for S (line 20140)
  if (std::string(v.id) == "rox_64_c64_native") return 20140;
  return 0;
}

bool SceneSkipLines(const Version& v, uint16_t* lo, uint16_t* hi) {
  // Rox 64's landing (GOSUB 5000 from line 160, a new game: the descent, the thrusters, PLANETFALL, the meteor
  // warning - ~40 s; owner 2026-12-14: "press A to skip it")
  if (std::string(v.id) == "rox_64_c64_native") {
    *lo = 5000;
    *hi = 5510;
    return true;
  }
  // Blitzkrieg's title (GOSUB 8000: the rules, then FORDL=1TO6000 - ~6 s - and a siren sweep; again after each game's
  // "R"): A skips the wait.
  if (std::string(v.id) == "blitzkrieg_vic20_native") {
    *lo = 8040;
    *hi = 8060;
    return true;
  }
  return false;
}

bool BasicStart(const Version& v, BasicStartRule* out) {
  // (Rox III's raw image needed POKE44,36:RUN - $2401 the first line, link $2427, line 1, DEF ... - until 2026-12-14:
  // Llamasoft's own file starts itself. The machinery stays for the next image that needs it.)
  (void)v; (void)out;
  return false;
}

bool SlowerOnPal(const Version& v) {
  // (measured: Laser Zone VIC-20 ~58 passes a frame NTSC = 3470 a second, ~75 PAL = 3760: 8% faster on PAL; AMC C64's
  // mountain steps a second at full speed VICE 11.95 NTSC / 11.50 PAL, native 12.75 / 12.05). AMC Atari 8-bit: its
  // vertical-blank handler scrolls, reads the stick, moves the camel and checks collisions once a frame - full speed
  // 8 pixels a frame on both (atari800): 479 a second NTSC, 399 PAL (2026-12-11).
  // Hover Bovver Atari 8-bit: its title and play step once a frame (the same frames on both, atarilite 2026-12-13) -
  // PAL's 50 a second the slower; and a UK game's colours are PAL's.
  return v.system == System::C64 || std::strcmp(v.game, "amc") == 0 ||
         (v.system == System::Atari8 && std::strcmp(v.game, "hover_bovver") == 0);
}

bool MusicSwitchOf(const Version& v, MusicSwitch* out) {
  // Mama Llama: a118D <> 0 = the player (j64FD) silences voices 1-2 and returns - all its music (title, map, waves) off,
  // the sound effects (voice 3, their own code) on. The game's M key (in a wave) flips it.
  if (std::string(v.game) == "mama_llama") {
    *out = MusicSwitch{0x118D, 0xFF, 0x00, 0x64FD, {0xAD, 0x8D, 0x11}};   // (j64FD: LDA $118D)
    return true;
  }
  // Ancipital: the tune is voices 2-3's beat (s4E90 in the IRQ: s4E52 / s4E71 each return at once while a5FF7 <> 0);
  // the sound effects are their own. The game's D key flips it (s5E01).
  if (std::string(v.game) == "ancipital") {
    *out = MusicSwitch{0x5FF7, 0x01, 0x00, 0x4E57, {0xAD, 0xF7, 0x5F}};   // (s4E52 + 5: LDA $5FF7)
    return true;
  }
  return false;
}

std::vector<RamFix> PadTexts(const Version& v) {
  std::vector<RamFix> out;
  // (a fixed-length ASCII string in the game's data: the old words and the new, padded with spaces)
  auto text = [&](uint16_t addr, const char* was, const char* now) {
    const size_t n = std::strlen(was);
    RamFix f{addr, std::vector<uint8_t>(was, was + n), std::vector<uint8_t>(n, ' ')};
    for (size_t k = 0; k < n && now[k]; ++k) f.fixed[k] = uint8_t(now[k]);
    out.push_back(f);
  };
  // (a row of the C64's screen at $0400 in screen codes - the ROM font's: letters 1-26, the rest as ASCII)
  auto row = [&](int r, int col, const char* was, const char* now) {
    auto sc = [](char ch) { return uint8_t(ch >= 'A' && ch <= 'Z' ? ch - '@' : ch); };
    const size_t n = std::strlen(was);
    RamFix f{uint16_t(0x0400 + r * 40 + col), {}, {}};
    for (size_t k = 0; k < n; ++k) {
      f.was.push_back(sc(was[k]));
      f.fixed.push_back(sc(k < std::strlen(now) ? now[k] : ' '));
    }
    out.push_back(f);
  };
  // Jeff's Taurus / Torus demos (keys read from $C5: Space, Z X C V, F1 - each acts once, then waits for the key's
  // release): the pad's buttons named over the keys (retro8 ScreenPadFor: LB Space, X Y B A = Z X C V, RB F1).
  if (std::string(v.game) == "torus" || std::string(v.game) == "torus_two") {
    row(13, 0, "SPACE=AUTO ON/OFF  KEYS Z,X,C,V FOR OSCS", "LB/SPACE:AUTO X Y B A/ZXCV:OSCS 1,2,3,4 ");
    if (std::string(v.game) == "torus")
      row(15, 0, "TEXT DISPLAY ON/OFF PRESS THE F1 KEY....", "TEXT DISPLAY ON/OFF: PRESS RB OR F1.....");
    else
      row(15, 0, "PRESS F1 TO SEE THE NEW WEIRD DISPLAY...", "PRESS RB OR F1: THE NEW WEIRD DISPLAY...");
  }
  // Deflex V's moving targets question (line 3040's text in the program): the pad's A / B (Y / N still work)
  if (std::string(v.game) == "deflex_v") text(0x189D, "(Y/N)", "(A/B)");
  // Syncro II's demo: F1 starts (the pad's Start), F7 steps the skill (Y); the level digit (column 38) stays.
  if (std::string(v.game) == "syncro_ii") row(20, 0, "  F1: START   F7: SKILL   ", " START/F1:GO  Y/F7:SKILL  ");
  if (std::string(v.game) == "mama_llama") {
    // The map's key lines (s4D... -> rows 22-24, 31 characters each: f4E09-f4EE2). Its font has no punctuation (those
    // codes are pictures): "X OR F1 ..."; "DEVICE" dropped where the line would overflow, from all four alike.
    text(0x4E09, "F1  CANNOT ENTER THIS LEVEL    ", "X OR F1 CANNOT ENTER THIS LEVEL");
    text(0x4E28, "F1  ENTER CURRENT LEVEL        ", "X OR F1 ENTER CURRENT LEVEL");
    text(0x4E47, "F3  PLANT RETROGENESIS DEVICE  ", "Y OR F3 PLANT RETROGENESIS");
    text(0x4E66, "F3  COLLECT RETROGENESIS DEVICE", "Y OR F3 COLLECT RETROGENESIS");
    text(0x4E85, "F3  NOT ACTIVE    NO RETROS    ", "Y OR F3 RETROGENESIS NOT ACTIVE");
    text(0x4EA4, "F5  PLANT ANTIGENESIS DEVICE   ", "B OR F5 PLANT ANTIGENESIS");
    text(0x4EC3, "F5  COLLECT ANTIGENESIS DEVICE ", "B OR F5 COLLECT ANTIGENESIS");
    text(0x4EE2, "F5  NOT ACTIVE    NO ANTIS     ", "B OR F5 ANTIGENESIS NOT ACTIVE");
  }
  return out;
}

std::vector<RamFix> EnhancedPatches(const Version& v) {
  if (std::string(v.game) == "batalyx") {
    return {
        // Syncro II's "sphere halted" strobe (owner 2026-12-13: "turn those into a throb"): sA88C paints border and
        // background aA8BB for a frame, then black for aA8B9 (2-9) frames, aA8B8 (9-40) times - 5-25 Hz, full
        // screen. Its LDA aA8BB ($A8A5) -> LDA #$00: the game's timing as it was, the screen kept black; bx_view
        // draws the colour as a slow capped pulse while aA8B8 runs.
        {0xA8A5, {0xAD, 0xBB, 0xA8, 0x8D, 0x20, 0xD0}, {0xA9, 0x00, 0xEA, 0x8D, 0x20, 0xD0}},
    };
  }
  if (std::string(v.game) == "rox_iii") {
    // Hits as drawn (rox20_view HitAsDrawn): the missile's test (line 3000) sees only the cell it steps to. The view sets
    // $FB while the two are drawn touching, and the missile's next step then lands on the rock:
    //   3000 POKEPM,32:PM=PM+DM:CM=CM+DM:IFPEEK(251)THENPM=PC
    //   3005 IF(PEEK(PM)AND248)=80THEN4000   (the same test, shorter: 80-87)
    // The rock's pace: each row waited out in FORR=1TODL*3 at lines 215-240, a turn of it ten times as long with a missile in
    // the air - it crawled and leapt as one fired (owner 2026-12-29: "bounce as they fall ... really hard to predict"). The view
    // keeps the time instead ($FC, rox20_view RowFrames): 215 goes, 240 IFPEEK(252)=0THEN216.
    // Its room: line 2050's remark; the lines between move up. In and out only between games (ApplyEnhancedPatches).
    return {
        {0x2895,
         {0xA3, 0x28, 0xD7, 0x00, 0x81, 0x52, 0xB2, 0x31, 0xA4, 0x44, 0x4C, 0xAC, 0x33, 0x00, 0xB1, 0x28, 0xD8, 0x00, 0x8B, 0x46,
         0x49, 0xA7, 0x8D, 0x33, 0x30, 0x30, 0x30, 0x00, 0xCA, 0x28, 0xDC, 0x00, 0x50, 0xB2, 0xC2, 0x28, 0x31, 0x39, 0x37, 0x29,
         0x3A, 0x8B, 0x50, 0xB3, 0xB1, 0x36, 0x34, 0xA7, 0x32, 0x30, 0x30, 0x30, 0x00, 0xD8, 0x28, 0xE6, 0x00, 0x8B, 0x46, 0x49,
         0xA7, 0x8D, 0x33, 0x30, 0x30, 0x30, 0x00, 0xEA, 0x28, 0xEB, 0x00, 0x8B, 0x4C, 0x4C, 0xA7, 0x4C, 0x4C, 0xB2, 0x30, 0x3A,
         0x89, 0x31, 0x30, 0x30, 0x00, 0xF0, 0x28, 0xF0, 0x00, 0x82, 0x00},
         {0xA3, 0x28, 0xD8, 0x00, 0x8B, 0x46, 0x49, 0xA7, 0x8D, 0x33, 0x30, 0x30, 0x30, 0x00, 0xBC, 0x28, 0xDC, 0x00, 0x50, 0xB2,
         0xC2, 0x28, 0x31, 0x39, 0x37, 0x29, 0x3A, 0x8B, 0x50, 0xB3, 0xB1, 0x36, 0x34, 0xA7, 0x32, 0x30, 0x30, 0x30, 0x00, 0xCA,
         0x28, 0xE6, 0x00, 0x8B, 0x46, 0x49, 0xA7, 0x8D, 0x33, 0x30, 0x30, 0x30, 0x00, 0xDC, 0x28, 0xEB, 0x00, 0x8B, 0x4C, 0x4C,
         0xA7, 0x4C, 0x4C, 0xB2, 0x30, 0x3A, 0x89, 0x31, 0x30, 0x30, 0x00, 0xF0, 0x28, 0xF0, 0x00, 0x8B, 0xC2, 0x28, 0x32, 0x35,
         0x32, 0x29, 0xB2, 0x30, 0xA7, 0x32, 0x31, 0x36, 0x20, 0x20, 0x00}},
        {0x2B1A,
         {0x40, 0x2B, 0x02, 0x08, 0x50, 0x4D, 0xB2, 0x50, 0x4D, 0xAA, 0x44, 0x4D, 0x3A, 0x8F, 0x49, 0x46, 0x50, 0x45, 0x45, 0x4B,
         0x28, 0x50, 0x4D, 0x2D, 0x34, 0x34, 0x29, 0x3D, 0x33, 0x32, 0x54, 0x48, 0x45, 0x4E, 0x32, 0x33, 0x35, 0x00, 0x69, 0x2B,
         0x07, 0x08, 0x47, 0x32, 0xB2, 0xAB, 0x37, 0x31, 0xAC, 0x28, 0x4D, 0x47, 0xB2, 0x37, 0x37, 0x29, 0xAB, 0x36, 0x38, 0xAC,
         0x28, 0x4D, 0x47, 0xB2, 0x37, 0x38, 0x29, 0xAB, 0x36, 0x35, 0xAC, 0x28, 0x4D, 0x47, 0xB2, 0x38, 0x39, 0x29, 0x00, 0x8F,
         0x2B, 0x0C, 0x08, 0x50, 0x4D, 0xB2, 0x50, 0x4D, 0xAB, 0x44, 0x4D, 0x3A, 0x97, 0x50, 0x4D, 0x2C, 0x4D, 0x47, 0x3A, 0x43,
         0x4D, 0xB2, 0x50, 0x4D, 0xAA, 0x33, 0x33, 0x37, 0x39, 0x32, 0x3A, 0x97, 0x43, 0x4D, 0x2C, 0x32, 0x00, 0xA1, 0x2B, 0x11,
         0x08, 0x4D, 0x53, 0xB2, 0x32, 0x33, 0x35, 0x3A, 0x97, 0x53, 0x32, 0x2C, 0x4D, 0x53, 0x00, 0xAF, 0x2B, 0x16, 0x08, 0x46,
         0x49, 0xB2, 0x31, 0x3A, 0x89, 0x32, 0x33, 0x35, 0x00, 0xE5, 0x2B, 0xB8, 0x0B, 0x97, 0x50, 0x4D, 0x2C, 0x33, 0x32, 0x3A,
         0x50, 0x4D, 0xB2, 0x50, 0x4D, 0xAA, 0x44, 0x4D, 0x3A, 0x43, 0x4D, 0xB2, 0x43, 0x4D, 0xAA, 0x44, 0x4D, 0x3A, 0x8B, 0xC2,
         0x28, 0x50, 0x4D, 0x29, 0xB2, 0xB1, 0x38, 0x30, 0xAF, 0xC2, 0x28, 0x50, 0x4D, 0x29, 0xB3, 0x38, 0x38},
         {0x32, 0x2B, 0x02, 0x08, 0x50, 0x4D, 0xB2, 0x50, 0x4D, 0xAA, 0x44, 0x4D, 0x3A, 0x20, 0x20, 0x20, 0x20, 0x20, 0x20, 0x20,
         0x20, 0x20, 0x20, 0x00, 0x5B, 0x2B, 0x07, 0x08, 0x47, 0x32, 0xB2, 0xAB, 0x37, 0x31, 0xAC, 0x28, 0x4D, 0x47, 0xB2, 0x37,
         0x37, 0x29, 0xAB, 0x36, 0x38, 0xAC, 0x28, 0x4D, 0x47, 0xB2, 0x37, 0x38, 0x29, 0xAB, 0x36, 0x35, 0xAC, 0x28, 0x4D, 0x47,
         0xB2, 0x38, 0x39, 0x29, 0x00, 0x81, 0x2B, 0x0C, 0x08, 0x50, 0x4D, 0xB2, 0x50, 0x4D, 0xAB, 0x44, 0x4D, 0x3A, 0x97, 0x50,
         0x4D, 0x2C, 0x4D, 0x47, 0x3A, 0x43, 0x4D, 0xB2, 0x50, 0x4D, 0xAA, 0x33, 0x33, 0x37, 0x39, 0x32, 0x3A, 0x97, 0x43, 0x4D,
         0x2C, 0x32, 0x00, 0x93, 0x2B, 0x11, 0x08, 0x4D, 0x53, 0xB2, 0x32, 0x33, 0x35, 0x3A, 0x97, 0x53, 0x32, 0x2C, 0x4D, 0x53,
         0x00, 0xA1, 0x2B, 0x16, 0x08, 0x46, 0x49, 0xB2, 0x31, 0x3A, 0x89, 0x32, 0x33, 0x35, 0x00, 0xCC, 0x2B, 0xB8, 0x0B, 0x97,
         0x50, 0x4D, 0x2C, 0x33, 0x32, 0x3A, 0x50, 0x4D, 0xB2, 0x50, 0x4D, 0xAA, 0x44, 0x4D, 0x3A, 0x43, 0x4D, 0xB2, 0x43, 0x4D,
         0xAA, 0x44, 0x4D, 0x3A, 0x8B, 0xC2, 0x28, 0x32, 0x35, 0x31, 0x29, 0xA7, 0x50, 0x4D, 0xB2, 0x50, 0x43, 0x00, 0xE5, 0x2B,
         0xBD, 0x0B, 0x8B, 0x28, 0xC2, 0x28, 0x50, 0x4D, 0x29, 0xAF, 0x32, 0x34, 0x38, 0x29, 0xB2, 0x38, 0x30}},
    };
  }
  return {};
}

std::vector<RamFix> NtscBugFixes(const Version& v) {
  // Rox III (owner 2026-12-14: "at the start of a level the ground sits above black space, then when hit the whole
  // ground drops"): its BASIC never sets the screen's vertical origin until a landing's shake - POKE36865,39 then 38
  // (line 1020) - and the ending's 37 / 38 (lines 9011-9044): PAL's values (38 = the PAL KERNAL's own). On NTSC the
  // KERNAL's is 25, so the first landing dropped the screen 26 lines for good. On NTSC: 25 / 26 / 24 (the same shake
  // about the screen's own place). The unpacked BASIC's text, the same addresses on VICE and vic20lite.
  // Ratman (2026-12-14) the same: its title (lines 1005, 10000) POKE36865,38 - PAL's own, 26 lines low on NTSC, its
  // last lines past the picture - and play (lines 30, 1080) 28 rows from 28, PAL's 10 steps up to fit them: on NTSC
  // 15, so its 28 rows end inside NTSC's frame (from 28 its floor and rats ran off the bottom).
  struct Poke { uint16_t addr; char pal[3]; char ntsc[3]; };
  static const Poke kRox[] = {
      {0x298A, "39", "26"}, {0x299E, "38", "25"}, {0x3079, "37", "24"}, {0x30CF, "38", "25"},
      {0x312E, "37", "24"}, {0x3184, "38", "25"}, {0x31E9, "37", "24"}, {0x323F, "38", "25"}};
  static const Poke kRatman[] = {{0x26A0, "28", "15"}, {0x2BFE, "38", "25"}, {0x2D5C, "28", "15"}, {0x314C, "38", "25"}};
  // Blitzkrieg (2026-12-15) the same: its crash shakes the screen with POKE36865,38 / 37 (line 5000): PAL's - on NTSC
  // the picture dropped 13 lines and stayed there. The tape's program (emulated) and ours (native: line 0 before it,
  // 34 bytes on) - whichever is in RAM matches.
  static const Poke kBlitz[] = {{0x1516, "38", "25"}, {0x1539, "37", "24"}, {0x1538, "38", "25"}, {0x155B, "37", "24"}};
  const std::string game = v.game;
  const Poke* pokes = game == "rox_iii" ? kRox : game == "ratman" ? kRatman : game == "blitzkrieg" ? kBlitz : nullptr;
  const size_t n = game == "rox_iii"      ? std::size(kRox)
                   : game == "ratman"     ? std::size(kRatman)
                   : game == "blitzkrieg" ? std::size(kBlitz)
                                          : 0;
  if (pokes) {
    std::vector<RamFix> out;
    for (size_t k = 0; k < n; ++k) {
      const Poke& p = pokes[k];
      // (with the "36865," before it, so only this poke's digits)
      RamFix f{uint16_t(p.addr - 6), {'3', '6', '8', '6', '5', ','}, {'3', '6', '8', '6', '5', ','}};
      f.was.insert(f.was.end(), p.pal, p.pal + 2);
      f.fixed.insert(f.fixed.end(), p.ntsc, p.ntsc + 2);
      out.push_back(f);
    }
    return out;
  }
  return {};
}

std::vector<RamFix> BugFixes(const Version& v) {
  const std::string game = v.game;
  if (game == "rox_64") {
    // A start-of-game race (disasm\rox_64_c64.bas): the title parks every sprite at (0, 0) (line 20120), line 140
    // switches sprites 0-6 on (POKEV+21,127) and only some statements later does line 5010 move the lander (sprite
    // 6) away. If the raster passes lines 1-21 in between, the lander collides with the sprites under it and the
    // latch ($D01E: line 230's POKEV+30,0 doesn't clear it - only a read does) holds bits 0 and 6 - the first check
    // (line 340) then reads "MOON BASE DONE IN" before a rock has fallen. Line 140's "V=53248:CO=7:" is dead (V is set
    // at line 20, CO again at line 160): it becomes "POKEV+12,168:", the lander's own column, before the switch-on.
    // Rocks touched at the top line not counted (2026-12-29): a rocket's last step is at Y = 50. Its collision there is
    // cleared by line 340's own look for the lander's, and the next step (line 6010) takes the rocket away without asking.
    // Lines 330 + 340 are one, keeping what they read: 330 POKEVO,S/2:C=PEEK(V+30):IF(CAND65)=65THEN10000. Line 6010 goes to
    // a new 6150 past the top: IF((CORPEEK(V+30))ANDN)<NTHENPOKERY,0:FI=0:POKEWA+14,0:RETURN - else on into 6200, the hit.
    // (Its room: line 7507's remark; lines 6010-7507 move up to it, their links with them.)
    // A rocket in flight as the base goes (10040) or the mission is aborted (4500) was still flying (FI = 1) in the next
    // game and blew up its first rock: FI=0 in place of a POKE the next line does again.
    // Lines move, so these go in and out between games alone: retro8_main.cpp ApplyBugFixes.
    return {{0x0D74,
             {0x56, 0xB2, '5', '3', '2', '4', '8', ':', 'C', 'O', 0xB2, '7', ':'},
             {0x97, 'V', 0xAA, '1', '2', ',', '1', '6', '8', ':', ' ', ' ', ' '}},
            {0x0F43,
             {0x4F, 0x0F, 0x4A, 0x01, 0x97, 0x56, 0x4F, 0x2C, 0x53, 0xAD, 0x32, 0x00, 0x6A, 0x0F, 0x54, 0x01, 0x8B, 0x28, 0xC2, 0x28,
              0x56, 0xAA, 0x33, 0x30, 0x29},
             {0x6A, 0x0F, 0x4A, 0x01, 0x97, 0x56, 0x4F, 0x2C, 0x53, 0xAD, 0x32, 0x3A, 0x43, 0xB2, 0xC2, 0x28, 0x56, 0xAA, 0x33, 0x30,
              0x29, 0x3A, 0x8B, 0x28, 0x43}},
            {0x17FC,
             {0x25, 0x18, 0x7A, 0x17, 0x4D, 0x59, 0xB2, 0x4D, 0x59, 0xAB, 0x38, 0x3A, 0x8B, 0x4D, 0x59, 0xB3, 0x35, 0x30, 0xA7, 0x97,
              0x52, 0x59, 0x2C, 0x30, 0x3A, 0x46, 0x49, 0xB2, 0x30, 0x3A, 0x97, 0x57, 0x41, 0xAA, 0x31, 0x34, 0x2C, 0x30, 0x3A, 0x8E,
              0x00, 0x50, 0x18, 0x84, 0x17, 0x97, 0x52, 0x58, 0x2C, 0x4D, 0x58, 0x3A, 0x97, 0x52, 0x59, 0x2C, 0x4D, 0x59, 0x3A, 0x45,
              0x52, 0xB2, 0x30, 0x3A, 0x97, 0x48, 0xAA, 0x31, 0x34, 0x2C, 0x32, 0x35, 0x35, 0xAB, 0x4D, 0x59, 0x3A, 0x97, 0x56, 0x4F,
              0x2C, 0x31, 0x35, 0x00, 0x68, 0x18, 0x89, 0x17, 0x8B, 0x28, 0xC2, 0x28, 0x56, 0xAA, 0x33, 0x30, 0x29, 0xAF, 0x4E, 0x29,
              0xB2, 0x4E, 0xA7, 0x36, 0x32, 0x30, 0x30, 0x00, 0x6E, 0x18, 0xD4, 0x17, 0x8E, 0x00, 0x93, 0x18, 0x38, 0x18, 0x45, 0x52,
              0xB2, 0x31, 0x3A, 0x97, 0x57, 0x41, 0xAA, 0x31, 0x34, 0x2C, 0x30, 0x3A, 0x50, 0x54, 0xB2, 0x50, 0x54, 0xAA, 0x41, 0x57,
              0xAC, 0x31, 0x30, 0x30, 0x3A, 0x89, 0x37, 0x35, 0x30, 0x30, 0x00, 0xC0, 0x18, 0x58, 0x1B, 0x97, 0x48, 0x2C, 0x36, 0x3A,
              0x97, 0x56, 0x4F, 0x2C, 0x31, 0x35, 0x3A, 0x97, 0x56, 0xAA, 0x31, 0x2C, 0x30, 0x3A, 0x97, 0x52, 0x59, 0x2C, 0x30, 0x3A,
              0x4E, 0x48, 0xB2, 0x4E, 0x48, 0xAA, 0x31, 0x3A, 0x97, 0x57, 0x41, 0x2C, 0x31, 0x32, 0x39, 0x00, 0xD3, 0x18, 0x5D, 0x1B,
              0x8B, 0x48, 0x49, 0xB2, 0x31, 0xA7, 0x97, 0x56, 0xAA, 0x31, 0x36, 0x2C, 0x33, 0x32, 0x00, 0x0D, 0x19, 0x62, 0x1B, 0x81,
              0x58, 0xB2, 0x31, 0x35, 0xA4, 0x30, 0xA9, 0xAB, 0x2E, 0x33, 0x3A, 0x97, 0x56, 0xAA, 0x31, 0x30, 0x2C, 0x53, 0x58, 0x3A,
              0x97, 0x56, 0xAA, 0x31, 0x31, 0x2C, 0x53, 0x59, 0x3A, 0x97, 0x56, 0x4F, 0x2C, 0x58, 0x3A, 0x97, 0x56, 0xAA, 0x32, 0x39,
              0x2C, 0x33, 0x32, 0x3A, 0x97, 0x56, 0xAA, 0x32, 0x33, 0x2C, 0x33, 0x32, 0x00, 0x3F, 0x19, 0x6C, 0x1B, 0x97, 0x56, 0xAA,
              0x31, 0x30, 0x2C, 0x53, 0x58, 0x3A, 0x97, 0x56, 0xAA, 0x31, 0x31, 0x2C, 0x53, 0x59, 0xAA, 0x34, 0x3A, 0x97, 0x56, 0x4F,
              0x2C, 0x58, 0x3A, 0x97, 0x56, 0xAA, 0x32, 0x39, 0x2C, 0x30, 0x3A, 0x97, 0x56, 0xAA, 0x32, 0x33, 0x2C, 0x30, 0x3A, 0x82,
              0x20, 0x58, 0x00, 0x55, 0x19, 0x76, 0x1B, 0x97, 0x56, 0xAA, 0x31, 0x31, 0x2C, 0x30, 0x3A, 0x46, 0x49, 0xB2, 0x30, 0x3A,
              0x89, 0x32, 0x30, 0x30, 0x00, 0x95, 0x19, 0x4C, 0x1D, 0x99, 0x22, 0x13, 0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x11,
              0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x9C, 0x53, 0x43, 0x4F, 0x52, 0x45, 0x3A,
              0x22, 0x3B, 0x50, 0x54, 0x3B, 0x22, 0x9D, 0x20, 0x20, 0x20, 0x9F, 0x50, 0x41, 0x4E, 0x49, 0x43, 0x53, 0x3A, 0x22, 0x3B,
              0x50, 0x41, 0x3B, 0x22, 0x9D, 0x20, 0x22, 0x3B, 0x00, 0xAB, 0x19, 0x51, 0x1D, 0x99, 0x22, 0x20, 0x20, 0x9C, 0x48, 0x49,
              0x47, 0x48, 0x3A, 0x22, 0x3B, 0x53, 0x43, 0x28, 0x31, 0x29, 0x00, 0xC4, 0x19, 0x52, 0x1D, 0x43, 0x24, 0xB2, 0x22, 0x9C,
              0x22, 0x3A, 0x8B, 0x44, 0x41, 0xB3, 0x31, 0x30, 0xA7, 0x43, 0x24, 0xB2, 0x22, 0x96, 0x22, 0x00, 0xEB, 0x19, 0x53, 0x1D,
              0x58, 0xB2, 0xB8, 0x28, 0x30, 0x29, 0x3A, 0x8F, 0x20, 0x41, 0x56, 0x4F, 0x49, 0x44, 0x53, 0x20, 0x47, 0x41, 0x52, 0x42,
              0x41, 0x47, 0x45, 0x20, 0x43, 0x4F, 0x4C, 0x4C, 0x45, 0x43, 0x54, 0x49, 0x4F, 0x4E},
             {0x14, 0x18, 0x7A, 0x17, 0x4D, 0x59, 0xB2, 0x4D, 0x59, 0xAB, 0x38, 0x3A, 0x8B, 0x4D, 0x59, 0xB3, 0x35, 0x30, 0xA7, 0x36,
              0x31, 0x35, 0x30, 0x00, 0x3F, 0x18, 0x84, 0x17, 0x97, 0x52, 0x58, 0x2C, 0x4D, 0x58, 0x3A, 0x97, 0x52, 0x59, 0x2C, 0x4D,
              0x59, 0x3A, 0x45, 0x52, 0xB2, 0x30, 0x3A, 0x97, 0x48, 0xAA, 0x31, 0x34, 0x2C, 0x32, 0x35, 0x35, 0xAB, 0x4D, 0x59, 0x3A,
              0x97, 0x56, 0x4F, 0x2C, 0x31, 0x35, 0x00, 0x57, 0x18, 0x89, 0x17, 0x8B, 0x28, 0xC2, 0x28, 0x56, 0xAA, 0x33, 0x30, 0x29,
              0xAF, 0x4E, 0x29, 0xB2, 0x4E, 0xA7, 0x36, 0x32, 0x30, 0x30, 0x00, 0x5D, 0x18, 0xD4, 0x17, 0x8E, 0x00, 0x8A, 0x18, 0x06,
              0x18, 0x8B, 0x28, 0x28, 0x43, 0xB0, 0xC2, 0x28, 0x56, 0xAA, 0x33, 0x30, 0x29, 0x29, 0xAF, 0x4E, 0x29, 0xB3, 0x4E, 0xA7,
              0x97, 0x52, 0x59, 0x2C, 0x30, 0x3A, 0x46, 0x49, 0xB2, 0x30, 0x3A, 0x97, 0x57, 0x41, 0xAA, 0x31, 0x34, 0x2C, 0x30, 0x3A,
              0x8E, 0x00, 0xAF, 0x18, 0x38, 0x18, 0x45, 0x52, 0xB2, 0x31, 0x3A, 0x97, 0x57, 0x41, 0xAA, 0x31, 0x34, 0x2C, 0x30, 0x3A,
              0x50, 0x54, 0xB2, 0x50, 0x54, 0xAA, 0x41, 0x57, 0xAC, 0x31, 0x30, 0x30, 0x3A, 0x89, 0x37, 0x35, 0x30, 0x30, 0x00, 0xDC,
              0x18, 0x58, 0x1B, 0x97, 0x48, 0x2C, 0x36, 0x3A, 0x97, 0x56, 0x4F, 0x2C, 0x31, 0x35, 0x3A, 0x97, 0x56, 0xAA, 0x31, 0x2C,
              0x30, 0x3A, 0x97, 0x52, 0x59, 0x2C, 0x30, 0x3A, 0x4E, 0x48, 0xB2, 0x4E, 0x48, 0xAA, 0x31, 0x3A, 0x97, 0x57, 0x41, 0x2C,
              0x31, 0x32, 0x39, 0x00, 0xEF, 0x18, 0x5D, 0x1B, 0x8B, 0x48, 0x49, 0xB2, 0x31, 0xA7, 0x97, 0x56, 0xAA, 0x31, 0x36, 0x2C,
              0x33, 0x32, 0x00, 0x29, 0x19, 0x62, 0x1B, 0x81, 0x58, 0xB2, 0x31, 0x35, 0xA4, 0x30, 0xA9, 0xAB, 0x2E, 0x33, 0x3A, 0x97,
              0x56, 0xAA, 0x31, 0x30, 0x2C, 0x53, 0x58, 0x3A, 0x97, 0x56, 0xAA, 0x31, 0x31, 0x2C, 0x53, 0x59, 0x3A, 0x97, 0x56, 0x4F,
              0x2C, 0x58, 0x3A, 0x97, 0x56, 0xAA, 0x32, 0x39, 0x2C, 0x33, 0x32, 0x3A, 0x97, 0x56, 0xAA, 0x32, 0x33, 0x2C, 0x33, 0x32,
              0x00, 0x5B, 0x19, 0x6C, 0x1B, 0x97, 0x56, 0xAA, 0x31, 0x30, 0x2C, 0x53, 0x58, 0x3A, 0x97, 0x56, 0xAA, 0x31, 0x31, 0x2C,
              0x53, 0x59, 0xAA, 0x34, 0x3A, 0x97, 0x56, 0x4F, 0x2C, 0x58, 0x3A, 0x97, 0x56, 0xAA, 0x32, 0x39, 0x2C, 0x30, 0x3A, 0x97,
              0x56, 0xAA, 0x32, 0x33, 0x2C, 0x30, 0x3A, 0x82, 0x20, 0x58, 0x00, 0x71, 0x19, 0x76, 0x1B, 0x97, 0x56, 0xAA, 0x31, 0x31,
              0x2C, 0x30, 0x3A, 0x46, 0x49, 0xB2, 0x30, 0x3A, 0x89, 0x32, 0x30, 0x30, 0x00, 0xB1, 0x19, 0x4C, 0x1D, 0x99, 0x22, 0x13,
              0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x11,
              0x11, 0x9C, 0x53, 0x43, 0x4F, 0x52, 0x45, 0x3A, 0x22, 0x3B, 0x50, 0x54, 0x3B, 0x22, 0x9D, 0x20, 0x20, 0x20, 0x9F, 0x50,
              0x41, 0x4E, 0x49, 0x43, 0x53, 0x3A, 0x22, 0x3B, 0x50, 0x41, 0x3B, 0x22, 0x9D, 0x20, 0x22, 0x3B, 0x00, 0xC7, 0x19, 0x51,
              0x1D, 0x99, 0x22, 0x20, 0x20, 0x9C, 0x48, 0x49, 0x47, 0x48, 0x3A, 0x22, 0x3B, 0x53, 0x43, 0x28, 0x31, 0x29, 0x00, 0xE0,
              0x19, 0x52, 0x1D, 0x43, 0x24, 0xB2, 0x22, 0x9C, 0x22, 0x3A, 0x8B, 0x44, 0x41, 0xB3, 0x31, 0x30, 0xA7, 0x43, 0x24, 0xB2,
              0x22, 0x96, 0x22, 0x00, 0xEB, 0x19, 0x53, 0x1D, 0x58, 0xB2, 0xB8, 0x28, 0x30, 0x29}},
            {0x12DB,
             {0x97, 0x56, 0x4F, 0x2C, 0x30},
             {0x46, 0x49, 0xB2, 0x30, 0x20}},
            {0x1C2D,
             {0x97, 0x57, 0x41, 0x2C, 0x30, 0x3A},
             {0x46, 0x49, 0xB2, 0x30, 0x3A, 0x20}}};
  }
  if (std::string(v.id) == "metagalactic_llamas_c64_native") {
    // A shot past a spider's corner (owner 2026-12-28: one "appeared to go through the spider and not hit it"). A shot
    // steps a whole cell diagonally and hits what is in the cell it lands on: between two cells it passes the corner of a
    // third, 2-5 pixels from a spider there - for every four spiders shot, one. Those at the spider's own half of its
    // cells (its picture is 9 lines of the 16: the upper two cells in phases 1-2, the lower two in 3-4 - 2-3 pixels off)
    // are hits. At the end of a shot's step that hit nothing (s495C, $4A9E: LDA $0384 / CMP #$15) a routine in the unused
    // $03A0 looks at the two cells passed. Ours only: the emulated version stays as it was.
    return {
        {0x03A0,
         std::vector<uint8_t>(61, 0x00),
         {
          0xAD, 0x80, 0x03, 0x85, 0x02, 0xAD, 0x85, 0x03, 0x85, 0x03, 0x20, 0xC0, 0x03,   // its new column, its old row
          0xAD, 0x81, 0x03, 0x85, 0x02, 0xAD, 0x84, 0x03, 0x85, 0x03, 0x20, 0xC0, 0x03,   // its old column, its new row
          0xAD, 0x84, 0x03, 0x4C, 0xA1, 0x4A,   // back: LDA $0384
          0x20, 0x39, 0x45, 0x38, 0xE9, 0xB0, 0xC9, 0x20, 0xB0, 0x12, 0x4A, 0x4A, 0x45, 0x07, 0x29, 0x02, 0xD0, 0x0A,   // what is there: a spider ($B0-$CF)? its near half
          0xA5, 0x07, 0x20, 0xF7, 0x4C, 0x68, 0x68, 0x4C, 0x26, 0x4A, 0x60}},   // hit: the game's own s4CF7, the shot gone (j4A26)
        {0x4A9E, {0xAD, 0x84, 0x03, 0xC9, 0x15}, {0x4C, 0xA0, 0x03, 0xC9, 0x15}},
    };
  }
  if (std::string(v.id) == "metagalactic_llamas_vic20_native") {
    // Shots through the spiders (owner 2026-12-28: "several shots went right through"). Ours only: the emulated version
    // stays as it was. A routine in the unused $0390 on:
    // - A shot steps a cell diagonally and looks at the cells its three pieces land on alone: a spider beside the step -
    //   most often one that has just come down past the shot - or one come onto the trail's last cell (rubbed out with it)
    //   lived, the shot drawn 0-4 pixels from it. Those are hits: is a spider ($1C-$1E, $28, $29) at $02 / $03 - then the
    //   game's own hit ($1670), the shot gone ($1470). At the end of a step that hit nothing ($14DD) the two cells passed,
    //   before a step ($13F9) the trail's end.
    // - A spider on its web is drawn, then its row counted on ($15B2): until it is drawn again it is a row above the one
    //   the hit looks for ($174D) - the shot was gone, the spider lived. Found there too, its row put back.
    return {
        {0x0390,
         std::vector<uint8_t>(105, 0x00),
         {
          0x20, 0x48, 0x10, 0xC9, 0x1C, 0x90, 0x14, 0xC9, 0x1F, 0x90, 0x08, 0xC9, 0x28, 0xF0, 0x04, 0xC9, 0x29, 0xD0, 0x08,
          0x20, 0x70, 0x16, 0x68, 0x68, 0x4C, 0x70, 0x14, 0x60,
          0xAD, 0x80, 0x03, 0x85, 0x02, 0xAD, 0x85, 0x03, 0x85, 0x03, 0x20, 0x90, 0x03,   // its new column, its old row
          0xAD, 0x81, 0x03, 0x85, 0x02, 0xAD, 0x84, 0x03, 0x85, 0x03, 0x20, 0x90, 0x03,   // its old column, its new row
          0xAD, 0x84, 0x03, 0x4C, 0xE0, 0x14,   // back: LDA $0384
          0xAD, 0x82, 0x03, 0x85, 0x02, 0xAD, 0x86, 0x03, 0x85, 0x03, 0x20, 0x90, 0x03, 0x4C, 0x03, 0x14,   // the trail's end
          0xBD, 0x9F, 0x1B, 0xC5, 0x03, 0xF0, 0x12, 0xBD, 0xBF, 0x1B, 0xD0, 0x0E, 0xBD, 0x9F, 0x1B,
          0x38, 0xE9, 0x01, 0xC5, 0x03, 0xD0, 0x04, 0x9D, 0x9F, 0x1B, 0x60, 0x4C, 0x45, 0x17}},   // the spider's row, or the one above on its web
        {0x14DD, {0xAD, 0x84, 0x03, 0xC9, 0x13}, {0x4C, 0xAC, 0x03, 0xC9, 0x13}},
        {0x13F9, {0xAD, 0x82, 0x03, 0x85, 0x02}, {0x4C, 0xCC, 0x03, 0x85, 0x02}},
        {0x174D, {0xBD, 0x9F, 0x1B, 0xC5, 0x03, 0xD0, 0xF1, 0x60}, {0x4C, 0xDC, 0x03, 0xC5, 0x03, 0xD0, 0xF1, 0x60}},
    };
  }
  if (game == "andes_attack" || game == "defenda") {
    // Aliens blown up by nothing (2026-12-29; the same code in both, disasm\andesattack_vic20.asm): the laser's test (s_250E)
    // finds an alien's place on the screen by counting on from $1000, but its sum (s_25D7) is one short: a column left of the
    // alien - and for one in the first column, 255 on instead of 1 back: it died when a beam was some 11 rows below. Counted from
    // $0FFF, one more: the alien's own cell.
    return {{0x2521, {0xA9, 0x10, 0x85, 0x19, 0xA9, 0x00, 0x85, 0x18}, {0xA9, 0x0F, 0x85, 0x19, 0xA9, 0xFF, 0x85, 0x18}},
            {0x25D7, {0x18, 0x69, 0x40, 0xE5, 0x02, 0x60}, {0x18, 0x69, 0x42, 0xE5, 0x02, 0x60}}};
  }
  if (game == "laser_zone" && v.system == System::C64) {
    // The bottom gun shot itself (GitHub #16; VICE the same): its diagonal sprite ($3040) has a stray dot at its top right
    // corner, six rows above the gun - byte $3042 is 01 - and the gun's own diagonal shot crosses it: any sprite collision
    // ($D01E bit 0) is the gun's death. The side gun's sprite has none, its shots pass clear. The dot goes. (Matched with
    // the empty rows under it and the gun's first two.)
    return {{0x3040,
             {0x00, 0x00, 0x01, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0x08, 0x00, 0x00, 0x06, 0x00, 0x40},
             {0x00, 0x00, 0x00, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0x08, 0x00, 0x00, 0x06, 0x00, 0x40}}};
  }
  if (game == "laser_zone" && v.system == System::Vic20) {
    // The title's stick moves the whole picture ($2F5E-$2F81: DEC / INC $9000 / $9001 - to centre it on a 1983
    // television), for good: a push up or down on the way into a game cut the score or the guns off (GitHub #15). Our
    // picture is always centred: JMP $2F82, past the four of them.
    return {{0x2F5E, {0xA5, 0x39, 0x29, 0x01, 0xF0, 0x03, 0xCE, 0x01, 0x90}, {0x4C, 0x82, 0x2F, 0x01, 0xF0, 0x03, 0xCE, 0x01, 0x90}}};
  }
  if (game == "matrix" && v.system == System::Vic20) {
    // The same on Matrix's title: the stick down / right steps $9001 / $9000 on, round and round ($3963-$3984: mwenge's
    // TitleScreenCheckJoystickKeyboardInput) - play then ran off the picture's edge. JMP $3985, past the two of them.
    return {{0x3963, {0xA5, 0x0D, 0x29, 0x02, 0xF0, 0x0B, 0xEE, 0x01, 0x90}, {0x4C, 0x85, 0x39, 0x02, 0xF0, 0x0B, 0xEE, 0x01, 0x90}}};
  }
  if (game == "abductor") {
    // The ship's reach (owner 2026-12-14: "we can't reach the human on the far left ... impossible to save it"):
    // shots leave from the ship's own column ($80 = $07), and the ship is held to columns 1-19 ($1175 CMP #$00 /
    // $1192 CMP #$14) - but the humanoids stand at columns 0, 4 .. 20, so a lone ship could never shoot the alien
    // carrying off the first or the last. The limits are the twin ship's ($08 = 2: drawn from a column left of $07 to
    // two right), so: a lone ship 0-20, the twin 1-19 as before. Two small routines in the VIC's unused $02A1-$02D4
    // (A = $07 kept on the stack; only A and the flags change, as the CMPs did), the two checks jumping there.
    return {
        {0x02A1,
         std::vector<uint8_t>(52, 0x00),
         {0x48, 0xA5, 0x08, 0xC9, 0x02, 0xF0, 0x08, 0x68, 0xC9, 0xFF, 0xF0, 0x0B, 0x4C, 0x98, 0x11,   // left: lone $FF,
          0x68, 0xC9, 0x00, 0xF0, 0x03, 0x4C, 0x98, 0x11, 0x4C, 0x8E, 0x11,                           //   twin 0: back
          0x48, 0xA5, 0x08, 0xC9, 0x02, 0xF0, 0x08, 0x68, 0xC9, 0x15, 0xF0, 0x0B, 0x4C, 0x98, 0x11,   // right: lone 21,
          0x68, 0xC9, 0x14, 0xF0, 0x03, 0x4C, 0x98, 0x11, 0x4C, 0x96, 0x11}},                         //   twin 20: back
        {0x1175, {0xC9, 0x00, 0xD0, 0x1F}, {0x4C, 0xA1, 0x02, 0xEA}},
        {0x1192, {0xC9, 0x14, 0xD0, 0x02}, {0x4C, 0xBB, 0x02, 0xEA}},
    };
  }
  if (game == "batalyx") {
    return {
        // B2: Syncro II's key check (sAA8D) sets selectedSubGame to $0F on any key - '5' there relaunched Syncro
        // (held: over and over). LDA #$0F / STA $40D9 -> NOPs.
        {0xAAAA, {0xA9, 0x0F, 0x8D, 0xD9, 0x40}, {0xEA, 0xEA, 0xEA, 0xEA, 0xEA}},
        // B4: the title's poster swap runs with the ROMs out ($01 = $34) and RAM's NMI vector 0: RESTORE then jumped
        // to $0000. -> $4CE9 (the game's own RTI stub).
        {0xFFFA, {0x00, 0x00}, {0xE9, 0x4C}},
        // B3: Iridis Base's two message waits ($43DA "STAND BY FOR SEQUENCE TRACE", $4408 the sequence's end: LDA
        // $5028 / BNE back, up to $C0 ticks) never called CheckSubGameSelection $4B69 - keys 1-6, F7 and the game
        // timer's end waited for the message. A stub in Syncro II's dead code (sAA00 is entered after sA326's CPX #$08
        // / BNE / RTS: Z always set, its BNE $AA03 never taken): JSR $4B69 / LDA $5028 / RTS ($4B69 resets the stack
        // whenever it acts) ...
        {0xAA03, {0xA5, 0xC5, 0xC9, 0x04, 0xD0, 0x22, 0xA2}, {0x20, 0x69, 0x4B, 0xAD, 0x28, 0x50, 0x60}},
        // ... and each wait's LDA $5028 -> JSR $AA03.
        {0x43DA, {0xAD, 0x28, 0x50, 0xD0, 0xFB}, {0x20, 0x03, 0xAA, 0xD0, 0xFB}},
        {0x4408, {0xAD, 0x28, 0x50, 0xD0, 0xFB}, {0x20, 0x03, 0xAA, 0xD0, 0xFB}},
    };
  }
  if (game == "mama_llama") {
    return {
        // The start-up race (owner 2026-12-10: the title / map black on Lemon64's shots, purple here): j40E5 installs
        // the raster IRQ (s41E3: line $20, band 0) while the mode a6D24 still says "in a level" (j4000 -> s0F40
        // stores 0); s558D sets the title mode ~25 cycles later. An IRQ in between runs the level's band 0 - $D021 =
        // f42EB ($04, purple: nothing on the title or map sets it back) and the level's decor sprites 5-7. A real
        // machine almost never lands there (25 cycles of a frame); our boot (VICE's and c64lite's, the same every
        // time) did on PAL every time. Fix: the title mode set before the IRQ goes in - a trampoline in dead code
        // ($1191-$11DD, never run: profiled through boot, title, map, a level) ...
        {0x1191, {0xB1, 0x8D, 0x12, 0xD4, 0x4C, 0xBE, 0x64, 0xA0},
         {0xA9, 0x02,               // $1191 LDA #$02
          0x8D, 0x24, 0x6D,         //       STA $6D24 (a6D24: the title)
          0x4C, 0xE3, 0x41}},       //       JMP s41E3
        // ... and j40E5's JSR s41E3 ($4147) -> JSR $1191.
        {0x4147, {0x20, 0xE3, 0x41, 0xA9, 0x10, 0x8D, 0x1C, 0xD0}, {0x20, 0x91, 0x11, 0xA9, 0x10, 0x8D, 0x1C, 0xD0}},
        // The map's key lines offered moves the game refuses (owner 2026-12-11): s4F01 won't plant a retroGenesis on
        // an antiGenesis square (home type 6) nor an antiGenesis on a retroGenesis one (type 7), but the lines (b4DAA:
        // Y = home's type) said "PLANT ..." there. Their stock checks (LDA a4CFA / LDA a4CF9, then BEQ to "NOT
        // ACTIVE") -> JSRs to two routines in the same dead code ($1199 / $11A4): the stock, or 0 on the refused type.
        {0x4DC3, {0xC0, 0x07, 0xF0, 0x0A, 0xAD, 0xFA, 0x4C, 0xF0, 0x0A}, {0xC0, 0x07, 0xF0, 0x0A, 0x20, 0x99, 0x11, 0xF0, 0x0A}},
        {0x4DDE, {0xC0, 0x06, 0xF0, 0x0A, 0xAD, 0xF9, 0x4C, 0xF0, 0x0A}, {0xC0, 0x06, 0xF0, 0x0A, 0x20, 0xA4, 0x11, 0xF0, 0x0A}},
        {0x1199, {0x00, 0x20, 0xBC, 0x69, 0xB1, 0x20, 0x8D, 0x7A, 0x63, 0xC8, 0xB1},
         {0xC0, 0x06,          // $1199 CPY #$06 (home has an antiGenesis)
          0xF0, 0x04,          //       BEQ +4
          0xAD, 0xFA, 0x4C,    //       LDA a4CFA (the retroGenesis stock)
          0x60,                //       RTS
          0xA9, 0x00, 0x60}},  //       LDA #0 / RTS ("NOT ACTIVE")
        {0x11A4, {0x20, 0x20, 0xC3, 0x69, 0xC9, 0xFF, 0xF0, 0x12, 0xAA, 0xBD, 0xD2},
         {0xC0, 0x07, 0xF0, 0x04, 0xAD, 0xF9, 0x4C, 0x60, 0xA9, 0x00, 0x60}},   // (the same for antiGenesis: type 7)
    };
  }
  if (game == "iridis_alpha") {
    return {
        // The bonus-stage crash (decode sheet 8; iatheory "The Byte that Broke"): $BFFF lost in mastering - LDX #$07
        // (A2 07) read as LDA $A907,X (BD 07 A9), leaving an unbalanced PHP: losing the bonus phase (8th wall hit)
        // crashed on "SORRY!! NO BONUS!!". Matched with $BFF9-$C005 round it (not the packed data before the unpack).
        {0xBFF9,
         {0xCE, 0xF8, 0xBF, 0xF0, 0x01, 0x60, 0xBD, 0x07, 0xA9, 0x08, 0x8D, 0xF8, 0xBF},
         {0xCE, 0xF8, 0xBF, 0xF0, 0x01, 0x60, 0xA2, 0x07, 0xA9, 0x08, 0x8D, 0xF8, 0xBF}},
        // Reappearing enemies (iatheory "Reappearing Enemies"): a new game never reset the active wave pointers
        // (activeShipsWaveDataLo/HiPtrArray, $4871-$4884), so the last game's waves (often licker ships) came back in
        // the first wave of the next. Fixed by restoring the 20 bytes as loaded (the book's loop writes past the
        // tables) before PrepareToLaunchIridisAlpha. The routine lives in UpdateAttackShipDataForNewShip's dead
        // part ($4E21-, mwenge: "never reached because Byte 10 is never set" - checked: byte 10 is 0 in all 173 wave
        // records, nothing writes there): its byte-10 test becomes JMP MaybeQuicklyGravitatesToGilby ($4E73).
        // This entry first: the hook below jumps into it.
        {0x4E1B,
         {0xA0, 0x0A, 0xB1, 0x40, 0xF0, 0x52, 0xDE, 0x8D, 0x48, 0xD0, 0x4D, 0x85, 0x44, 0x88, 0xB1, 0x40,
          0x85, 0x43, 0xA0, 0x0B, 0xB1, 0x40, 0x9D, 0x8D, 0x48, 0xBC, 0x83, 0x48, 0xBD, 0x7B, 0x4B, 0xAA,
          0xB1, 0x43, 0xC9, 0x80, 0xF0, 0x29, 0xB1, 0x43},
         {0x4C, 0x73, 0x4E, 0xEA, 0xEA, 0xEA,   // $4E1B JMP $4E73 (+ padding)
          0xA2, 0x13,               // $4E21 LDX #$13
          0xBD, 0x2F, 0x4E,         //       LDA $4E2F,X
          0x9D, 0x71, 0x48,         //       STA $4871,X
          0xCA, 0x10, 0xF7,         //       DEX / BPL $4E23
          0x4C, 0x94, 0x40,         //       JMP PrepareToLaunchIridisAlpha
          0x78, 0x78, 0x78, 0x78, 0x00, 0x00, 0x78, 0x78, 0x50, 0x50,    // $4E2F: Lo as loaded
          0xA0, 0xA0, 0xA0, 0xA0, 0x00, 0x00, 0xA0, 0xA0, 0xA0, 0xA0}},  //        Hi
        // The new game's JMP PrepareToLaunchIridisAlpha ($407E) -> JMP $4E21.
        {0x4076,
         {0xA9, 0x0F, 0x8D, 0x18, 0xD4, 0x20, 0x81, 0x40, 0x4C, 0x94, 0x40},
         {0xA9, 0x0F, 0x8D, 0x18, 0xD4, 0x20, 0x81, 0x40, 0x4C, 0x21, 0x4E}},
    };
  }
  return {};
}

const char* FillBorder(const Version& v, bool ntsc) {
  if (std::string(v.id) == "gridrunner_vic20_cart") return ntsc ? "small" : "disabled";
  // Hellgate VIC-20 moves its 25 x 30 screen (origin 10 / 24): VICE's crop keeps the standard 22 x 23 window - the
  // whole picture instead, FillBox picks the game's screen out of it (Traxx and Rox III the same)
  if (std::string(v.id) == "hellgate_vic20" || std::string(v.id) == "traxx_vic20" || std::string(v.id) == "rox_iii_vic20" ||
      std::string(v.id) == "ratman_vic20")   // (Ratman: 28 rows in play)
    return "disabled";
  return "maximum";
}

int StickPulse(const Version& v) {
  (void)v;
  return 4;   // (per-version values as they're measured)
}

float StickEightWay(const Version& v, uint8_t (*peek)(uint16_t)) {
  // Batalyx's Iridis Base (selectedSubGame $40D9 = 2; owner 2026-12-13: diagonals missed): each vector is answered
  // with the exact bits (s5254: $DC00 & $1F against the vector, fire as needed) at each of its counts - a part push's
  // pulses flickered an axis (or both) off, a diagonal short of 45 degrees came as mostly the one axis.
  // Syncro II ($40D9 = 4; owner 2026-12-13): the cursor's clicks (retro8 SyncroCursor) from the 8 directions held
  // steady, and the spin's direction exact.
  // Hallucin-O-Bomblets ($40D9 = 0; owner 2026-12-13: "too many diagonals when trying to go horizontal"): the droid
  // fires the way the stick leans, every frame, and is thrust the other way - the pulsed stick let a near-axis push's
  // small part through as the odd diagonal shot. Narrower diagonals (40 degrees; the axes 50) so straight is easy.
  if (std::string(v.game) == "syncro_ii") return 50;   // (Jeff's Syncro II demo: the same cursor as Batalyx's)
  if (std::string(v.game) != "batalyx") return 0;
  const uint8_t g = peek(0x40D9);
  if (g == 2 || g == 4) return 50;
  if (g == 0) return 40;
  return 0;
}

bool StickDigital(const Version& v, uint8_t (*peek)(uint16_t)) {
  // The drawing ones: the cursor goes the way the stick leans, at its speed.
  if (std::string(v.game) == "psychedelia_museum") return false;
  if (std::string(v.game) == "batalyx" && peek && peek(0x40D9) == 5) return false;   // (its Psychedelia)
  return true;
}

bool PlayerPos(const Version& v, uint16_t* x_addr, uint16_t* y_addr) {
  const std::string id = v.id;
  if (id == "gridrunner_c64" || id == "gridrunner_c64_native") {   // previousX/YPosition (the ship's cell)
    *x_addr = 0x0B;
    *y_addr = 0x0C;
    return true;
  }
  if (id == "gridrunner_vic20_cart" || id == "gridrunner_vic20_native") {   // oldXPos / oldYPos (the ship's cell)
    *x_addr = 0x08;
    *y_addr = 0x07;
    return true;
  }
  if (id == "voidrunner_c64" || id == "voidrunner_c64_native") {   // the lead ship's column / row (slot 0)
    *x_addr = 0x659C;
    *y_addr = 0x65A0;
    return true;
  }
  if (id == "voidrunner_c16" || id == "voidrunner_c16_native") {
    *x_addr = 0x3558;
    *y_addr = 0x355C;
    return true;
  }
  if (id == "gridrunner_a8" || id == "gridrunner_a8_native") {   // previousX/YPosition
    *x_addr = 0x81;
    *y_addr = 0x82;
    return true;
  }
  if (id == "matrix_c64" || id == "matrix_c64_native" || id == "matrix_vic20" || id == "matrix_vic20_native") {   // previousShipX/YPosition
    *x_addr = 0x0A;
    *y_addr = 0x0B;
    return true;
  }
  if (id == "matrix_c16" || id == "matrix_c16_native") {   // ($16 / $17: the C16 conversion's previousShipX/YPosition)
    *x_addr = 0x16;
    *y_addr = 0x17;
    return true;
  }
  return false;
}

// The ship-motion setting (games8.h).
bool ShipMotion(const Version& v, const char** key, const char** def) {
  const std::string g = v.game, id = v.id;
  if (g == "gridrunner" || (g == "matrix" && id != "matrix_c16_native")) {
    *key = "ship_motion", *def = "steps";
    return true;
  }
  if (id == "laser_zone_vic20_native" || g == "hellgate" || id == "metagalactic_llamas_vic20_native") {
    *key = "ship_motion_others", *def = "smooth";
    return true;
  }
  return false;
}

// Matrix C16 enhanced: everything but the zappers drawn as the game draws it, from run-ahead's picture - and the game
// moves a lot in a frame (a shot ~20 px), so a wrong guess shows: ship steps shown then taken back in 800 busy frames
// 19 at run-ahead 3, 1 at 1, 0 at 0. Owner (2026-12-02): 1 "feels best".
bool OwnRunAhead(const Version& v, const char** key, int* frames) {
  if (std::string(v.id) == "matrix_c16_native") {
    *key = "run_ahead_matrix_c16";
    *frames = 1;
    return true;
  }
  return false;
}

// Matrix C16: the name entry ($2D2C..) shows "TIME" at $0E6F (screen codes 84 73 77 69); its loop reads the stick
// many times a frame, so a 1-frame press moves the cursor once (right: ~6 frames a move) or changes the letter once
// (up / down: 8 frames, scrolled). The grid stick held a push 8 frames (the ship never moves there): 2 moves (owner).
bool TapScreen(const Version& v, uint8_t (*peek)(uint16_t)) {
  const std::string id = v.id;
  if (id == "matrix_c16" || id == "matrix_c16_native")
    return peek(0x0E6F) == 84 && peek(0x0E70) == 73 && peek(0x0E71) == 77 && peek(0x0E72) == 69;
  return false;
}

bool NativePilot(const Version& v) {
  return std::string(v.id) == "voidrunner_c64_native" || std::string(v.id) == "voidrunner_c16_native";
}

// Voidrunner C16: the background dots (UpdateOscilloscopeState, $1028 - the star tile's dot effects, nothing else)
// stepped by the play IRQ's JSR at $31A9 (CheckInputAndPlaySound) once a frame - at 60 Hz NTSC, "really fast"
// (owner). It writes (mwenge's disassembly, lines 105-520) its own variables $1015-$12D7, the tile $3C78-$3CF7
// (startOfDynamicCharset) and zpFA - and $FF15 = 0, which it does either way. GetRandomValue's pointer $1171 is
// shared with the sound (PlaySomeSounds, CheckJoystick1): left to advance as ever. Skipping the call instead freed
// its IRQ time for the main loop: the game ran faster (~800 bytes of RAM apart after 3000 frames). The title's call
// ($2C4E) is left alone.
bool NativeSlowable(const Version& v, SlowRule* rule) {
  if (std::string(v.id) == "voidrunner_c16_native") {
    *rule = {0x31A9, 0x31AC, {{0x00FA, 0x00FA}, {0x1015, 0x1170}, {0x1172, 0x12D7}, {0x3C78, 0x3CF7}}, 4};
    return true;
  }
  return false;
}

// Voidrunner C64: out of the main loop ($6350) for the title, the start of a game and each level (~24 s: "ENTER
// <name> LEVEL", the wipe, the field, the formation flying in - delay loops and IRQ countdowns), a death
// ($4F02 != 0 until the explosion is over: not skipped - fire is held through deaths) and GAME OVER (the lives
// digit $6534 = $2F, "0" - 1: not skipped, it goes back to the title).
// After the explosion the death path takes the lives digit down (DEC $6534 at $6390) and replays the formation's
// arrival (~2 s: not skipped - measured 60-100 frames out of play); the level-complete path leaves it alone.
bool Skip(const Version& v, SkipRule* rule) {
  if (std::string(v.id) == "voidrunner_c64_native") {
    *rule = {0x4F02, 0x6534, 0x2F, 0x45C0};   // ($45C0: set with $4F02 = 2 by the level's end, $45AC; cleared at $63A8)
    return true;
  }
  // Voidrunner C16 (mwenge's names): playerIsAlive $1F29 (non-zero: this life is over - killed, or the level done),
  // LivesLeftText $34EE (the digit: $2F after the last), levelIsComplete $15CC; the death path DECs the digit at
  // $335E and replays the formation's arrival (RestartLevel).
  if (std::string(v.id) == "voidrunner_c16_native") {
    *rule = {0x1F29, 0x34EE, 0x2F, 0x15CC};
    return true;
  }
  return false;
}

const char* SystemName(System s) {
  switch (s) {
    case System::C64: return "Commodore 64";
    case System::Vic20: return "VIC-20";
    case System::C16: return "Commodore 16";
    case System::Atari8: return "Atari 8-bit";
    case System::Spectrum: return "ZX Spectrum";
  }
  return "";
}

}  // namespace games8
