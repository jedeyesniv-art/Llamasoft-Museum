# Llamasoft Museum - plan

Two arms: THE COLLECTION (nearly finished: packaging, the updater, art) and THE MUSEUM (every area blocked in and
working; a visual overhaul may be next). Findings are in NOTES.md; the museum's write-ups, by place, in
docs/museum/MUSEUM.md; how things got here is in git history.

## The launcher in Steam (2027-01-01, committed; the owner: works; for 1.4.3; NOTES.md Starting and leaving the Steam games)
It stays in Steam now, and steps out only while a Steam game runs. The pads it is for, each: browse, one of our games,
a Steam game and back, the museum - the Steam Controller in Steam; an Xbox pad and a DualSense, in Steam and outside.

## The museum (owner's idea 2026-12-15; every area blocked in and working, 2026-12-17)
A 3D museum as a fourth way in (beside Grid / Mosaic / List), Godot 4.8 (src/museum), its games the launcher's own
programs on their saves, each linked as an exhibit. Everything below is committed (d0f140e: the resting point before
a possible visual overhaul - most rooms are still block-outs). The write-ups: docs/museum/MUSEUM.md, BY PLACE (its
section numbers below): each place's Now, then its history.

### HEART OF NEON (2026-12-30; MUSEUM.md HEART OF NEON, NOTES.md HEART OF NEON'S MUSIC)
Built: the holodeck's tab, the trailer, the visitor's own copy of the film, seven tracks, the player's own music folders. FOR
THE OWNER TO TRY: the pad, the sound with the film. Open: a Deck, VR; "what's new" lines at the release.

### THE PC WALK'S FIXES (2026-12-26, committed c9f844c, the play folder has them; MUSEUM.md THE 22:34 WALK, section 16 LEAVING A GAME)
FOR THE OWNER TO TRY (the pad run of 2026-12-28, then the release): TxK PC VR at its own speed at 120 Hz (was 2x);
Minotaur Rescue VR smooth; Llamatron on the ST without the museum's frame rate sliding; held Back and L3 at the arcade's
cabinets (they heard neither); Polybius - L3 pauses / plays on, Back held 4 s with the wobble gets out; the Panopticon's
hold 0.4 s. OPEN: Tempest 4000 "no music" in the Zone - not reproduced (its sound measured through title and play).
CLASSIC DEFENDER IN THE ARCADE (2026-12-27, NOT committed; MUSEUM.md section 12 CLASSIC DEFENDER ON A DEFENDER CABINET):
the north row's second Defender plays Defender 2000's Classic, straight in (d2k.exe --classic), on the player's own
Defender 2000 saves. TO TRY: a top-ten score's name entry (the pad: fine, owner).
MINOTAUR RESCUE VR'S SHOTS (2026-12-27, NOT committed): their size follows the picture's lines (they were twice as thick
in the museum's 1080 picture as on the 2160 screen they were set on). TO TRY: in the holodeck, and from the launcher.
GRIDRUNNER VR / MOOSE LIFE (2026-12-27, NOT committed; MUSEUM.md section 13 GRIDRUNNER VR: ONE A; MOOSE LIFE'S PAUSE):
the holodeck presses A once for Gridrunner (its title and level select are the player's); Moose Life pauses on Start
and on L3, jumps on X / Square or B (the stand-in puts them into the game's own buttons). TO TRY: the jump.
RELEASED: v1.0.0, public (2026-12-27); v1.0.1 the same day (the VR runtime below) - the updater's first real update; v1.1.0 the same day too:
high scores, on this PC and online; v1.1.1: Android (online scores, buttons for fingers, its updater), native T2K's sensitivity
(NOT in C:\Tempest2k yet); v1.1.2: iOS touch round the picture, the holodeck's games in VR. ASKED FOR: the museum on Android - first a test app, its hall alone with recorded screens (owner to say).
Owner 2026-12-27: the second PC is the release itself; the known hitches are fine.

THE LIGHT SYNTHS' MUSIC PLAYER (2026-12-29; docs/lightsynth/LIGHTSYNTH.md The music player): the games'
own music in every light synth's menu and in the Lightshow (Y), as in the museum; 10 games now (Defender 2000, Llamazap,
Space Giraffe, Gridrunner Revolution added). TO TRY: by hand with a pad; Android.
Tempest synced again, to v2.1 (9ec1e6d): its Mac app and jukebox came along, unused here.

TEMPEST SYNCED to the Tempest Collection's v2.0.12 (24e5b94; 2026-12-29; docs/tempest/NOTES.md): T2K's Infinite
Superzapper is infinite; T3K's "Sheepie save" cheats and TxK Vita's Tilt, both off by default; T4K's card says how to reach
Configure Keyboard (hold Shift). Its macOS code came along, unused here (no Mac build of the museum). In the window code
"not Windows" there means "no T2KN_GPU" here: Android has its own renderer. TO TRY: the Sheepie save and Tilt by hand.

GITHUB ISSUES (2026-12-28, committed; NOTES.md GITHUB ISSUES 4-11): fixed #2, #4, #5, #6, #8, #9, #10, #11. TO TRY: the
museum's sticks (dead zone 20 %, Options > Controls), Ratman, Traxx, TxK Vita with a real mouse. #3 done
(2026-12-31: the floor marks are Llamasoft's sheep), #32 done (games not installed are dimmed). #7 done (committed; NOTES.md ONE LOOK FOR EVERY
MENU): every game's menu in our look, here only.
1.1.3 PUBLISHED (2026-12-28): dist\ (zips, .apk, v1.1.3\), its text logs\notes113.md, the issue replies
logs\replies113.md; the update from the real 1.1.2 rehearsed (both editions, Android). TO TRY: the menus with a pad, TxK PC's in a headset, Android's.
TxK VITA'S "TRANCE ONE" (committed; NOTES.md; the owner heard it play on).
1.1.4 PUBLISHED (2026-12-28): that and GitHub #12 - #19 (committed; NOTES.md GITHUB ISSUES 12-16); its text
logs\notes114.md, the replies logs\replies114.md. TO TRY (the test folder): Ratman's rats, arrows and Hand of God, Deflex V
at a slow level, Headbanger's Heaven's hammers, Laser Zone C64's diagonal shots, Hellgate's goat and
spokes, Matrix VIC-20's title. Then a hunt for more of the same in every native 8-bit game (NOTES.md THE SAME BUGS ELSEWHERE;
tools/motion_sweep.py). #17 is fixed by that. #18 (Matrix C16's enemies
and shots glide; the ship in steps) and #19 (the respawn's flicker) fixed too (NOTES.md MATRIX C16 SMOOTH). ship_motion:
steps for Gridrunner and Matrix, smooth for the others (owner 2026-12-28). TO TRY: Matrix C16 above all.
AFTER 1.2.0 (for 1.3.0): Android has Neon (tried on the owner's phone: 60) and, TO TRY, Deflex + Hover Bovver 2 (src/pocketpc); TxK (Vita): 60 on the owner's phone; its lock found and fixed, level 7 reached without one (ANDROID.md; the Mac's host had the same fault). The Windows Vita3K core wants core patch 0011 (NOTES.md: TxK silent).
1.2.0 PUBLISHED (2026-12-30; rehearsed from the public 1.1.6, both editions and Android): its text logs\notes120.md. NOT TRIED BY HAND YET:
the app on a phone, Neon with several pads, most of the hit fixes, the theatre on the Deck and in a headset.
1.1.6 PUBLISHED (2026-12-29; rehearsed from 1.1.5): its text logs\notes116.md. Shots hit what they are drawn on (NOTES.md HITS AS
DRAWN), AMC Atari's taps, Super Deflex's paddles, the Metagalactic Llamas VIC-20 laser; the owner has played them. NEXT, if
wanted: hits measured everywhere (2026-12-29; Return, Andes Attack, Defenda, Traxx's catches, Rox 64 fixed for the next release; then both Rox games' presses, motion and hits; Ancipital's shots and walk; Hellgate's explosions; Mama Llama's zap); a look for oddities in the
8-bit games. (Packaging: nothing else running - a smoke run beside it held a file and the zip came out short.)
1.1.5 PUBLISHED (2026-12-28; rehearsed from 1.1.4): its text logs\notes115.md.
Metagalactic Llamas VIC-20 (committed; NOTES.md): shots no longer go through the spiders, the
webbed ones glide. TO TRY: that.
IN IT (committed; NOTES.md MATRIX C16, AFTER THE OWNER PLAYED 1.1.4): a droid riding between rows, squads thrown a
cell for a moment, the grid's one-picture snap: fixed; in the test folder. TO TRY: levels 7 and 8.
Then Gridrunner (all three) and Matrix: droids vanishing for a picture, squads thrown (committed; same section). TO TRY: Gridrunner C64.
Metagalactic Llamas C64 (GitHub #21; committed; NOTES.md Native Metagalactic Llamas): the spiders and weevils glide, shots
that graze a spider hit it. TO TRY: that. Reply: logs\reply21.md.
Revenge C64 (GitHub #22; committed; NOTES.md THE CAMEL'S STUTTER): the camel moves evenly. TO TRY: that. Hellgate C64's sound
(#23) is the original's: the owner's call whether to even it. Replies: logs\reply22.md, reply23.md.
TxK in Game Files (reddit; committed; NOTES.md TxK in Game Files): any dump / the US one / .pkg + zRIF now taken. Space Giraffe's
helper + the Steam overlay: not reproduced, waiting on the player's logs.

### THE MUSEUM IN VR (2026-12-23, committed; MUSEUM.md section 16 THE MUSEUM IN VR)
Owner: "implement it as best we can, and let users tell us of any issues" (no headset here). Every room, seat, handheld and
VR game in a PC headset (OpenXR), with its controllers or a pad: the launcher's Back > "Walk the museum in VR
(experimental)", or museum_vr.bat. Seen only as two simulated views: NEVER RUN IN A HEADSET. Ask a tester for
userdata\logs\museum.log (its "vr:" lines) and launcher.log ("VR runtime:").
FIRST REPORT (2026-12-27, in 1.0.1; MUSEUM.md THE FIRST REPORT): a Quest 3 on Steam Link not found - the launcher now
gives VR programs SteamVR's OpenXR runtime when SteamVR is running. CONFIRMED by them: found,
walked, played. SECOND REPORT (2026-12-27; MUSEUM.md THE SECOND REPORT): TxK's two eyes did not fuse - the holodeck's four
games never had their headset look (fixed), and TxK now sends both its eyes (real depth). In 1.1.2 (2026-12-28);
simulated headset only: ASK THE TESTER. Open: Polybius stays on its cabinet; the way in is left out; the other VR games'
pictures are one eye's.

### THE STRANGER'S PASS (2026-12-22, committed e0094c2; the play folder has it)
After a review of the whole museum as a newcomer meets it (MUSEUM.md section 16 THE STRANGER'S PASS). Done, seen in
scripted pictures only (logs\cards), FOR THE OWNER TO WALK: look the usual way on a fresh install; L3 = "Close" (a game)
/ "Leave" (a place) everywhere; the prompts' sentences out; the spaces' real titles on the ten warps and the boards; a
controls card once on a fresh save (the hall blurred; again from Options > Controls); {Y} About it at every game's
spot - the launcher's text on a card, the handhelds put by there; LB / RB / Y small over the handhelds' icons.
Not done there: {Y} at Space Giraffe's TV, the bedroom's disks, the holodeck's panel.
THEN (committed 34063c0): Space Giraffe, Revolution, Tempest 4000 started from their exes on a PC too - Steam's launch
screen had covered the museum when it was itself started from Steam (MUSEUM.md NO START THROUGH STEAM) - FOR THE OWNER
to try from Steam / Big Picture.

### BEFORE THE RELEASE (the review of 2026-12-22, the owner's calls the same day)
DONE 2026-12-22 (committed; the play folder has it): the play folder's layout (LlamasoftMuseum.exe, README.txt, Game Files\, Collection\ =
everything else; NOTES.md "Packaging"); licences\ made by tools/licences.py; the Zone's television our own model
(tools/museum/crt_tv.py); the lawn's music our own piano 78 of the plain morris tune, the jungle a public domain
recording from Tambopata, Peru (tools/museum/sounds.py). FOR THE OWNER: hear both, look at the set, start the
Collection from Steam on the Deck once (its saves move inside by themselves).
DONE 2026-12-22 (committed; the play folder has it): a new save's lawn whole from the start (Museum\lawn,
tools/museum/lawn_seed.py); the museum's smoke walk (smoke_all.py museum/walk: 26 places, src/museum/smoke_walk.gd).
Seen then: the defender_2 and photon_storm checks differed from their pictures twice running, then matched again, the
program the same (a shot, a wave: the play, not the drawing) - cause not found.
DECIDED: the Atari mark on the arcade's wall stays and ships (a cultural artefact; fair use). The ropes at games not
bought stay as they are.
TO DO, the release:
- RELEASE PREP (2026-12-26, not committed): the licences gone over - every program, DLL and font in the play folder
  has its row in tools/licences.py (30 / 36 / 31 parts: collection / museum / android, no text missing); the notices
  now name the documents and magazine pages too. README.md (new, the repo's front page):
  the feature list, headlines first, a gap at its top for the owner's intro.
- THE REPOSITORY (2026-12-26): github.com/jedeyesniv-art/Llamasoft-Museum, made PRIVATE and empty, the remote "origin"
  here; NOTHING PUSHED. Set for it: tools/licences.py SOURCE_URL, src/collection.h kReleases (the updater is on in a
  release from now), the version 1.0.0. History checked before publication: no game files, no personal details, the
  no-reply address alone. AT THE RELEASE: main brought up to android, pushed, the repository made public, the
  release v1.0.0 with both zips and dist\v1.0.0\.
- THE DECK'S LAUNCH OPTIONS: GONE (2026-12-23, committed; NOTES.md "The Deck: no launch options"). The launcher
  writes Proton's setting itself. UNTRIED ON THE DECK - the owner: clear each game's launch options in Steam, start each
  twice (Tempest 4000 last: does its music play?); then userdata\logs\launcher.log ("Proton told ours first") and
  Win10\t4k_autostart.log. Ported back 2026-12-25: xinput_proxy.cpp (Tempest). TO PORT BACK: ls_launcher.cpp LLAMASOFT_WINE_SET.
- THE DECK'S 11:33 WALK (2026-12-26): no launch options needed, Tempest 4000's music plays, the museum's games start,
  performance good. Space Giraffe and Revolution "framey": a third of their pictures never left the helper - fixed
  (MUSEUM.md THE 11:33 WALK; 400 -> 600 of 600 in the PC's copy of the fault), not committed. PROVEN on the Deck the
  same day (owner: both games, "better framerate confirmed"). TO PORT BACK: nothing (src/exhibit_d3d9.h is ours).
- THE DECK'S LAST PASS (2026-12-23; MUSEUM.md THE 14:21 WALK): the void with the iPad, the pictures that
  never reached the screen, Space Giraffe at double speed outside the museum on a 120 Hz screen. PROVEN on the Deck the
  same day (60 throughout). Ported back 2026-12-25: sg\d3d9_proxy.cpp g_max_fps 60 (Tempest).
- THE GOAT UPS START ON TILT (2026-12-23: patch 0067, docs/minotaur/PORTING-NOTES.md). Goat Up: "perfect" (owner, on the Deck).
- The fact checks: gone over 2026-12-23 against the documents (Jeff's own writing, the inlays, the newsletters): the
  corrections are in; TO-CHECK.md keeps the points nothing here settles (310, nearly all small). {Y} is now
  the smart bomb in Laser Zone C64 (the Commodore key) and Andes Attack (F7): to try on a pad.
- A second PC: AMD or Intel graphics, and a slow one for the first start's probe.
- Known hitches: Goat Up's start, Neon's start near the tunnel's end, the arch.
TO DO, the visit:
- Real films for the hall and the second room (32), played by the owner: films of the games' own pixels, nothing lost
  (MUSEUM.md THE FILMS OF THE GAMES' OWN PIXELS). ALL 32 ARE IN, in the play folder (23 Dec); batches 1 and 2 seen by
  the owner on the PC and the Deck (22 Dec: "comparable to previous perf but looking much better"). ALL FOUR BATCHES
  SEEN (owner 2026-12-26: through both rooms many times, "both look and run well").
  THE DECK'S SLOW FRAMES THERE (2026-12-26, from the 11:33 and 16:06 walks' logs): the hall and the second room hold 60;
  the one bad stretch is the Sheep corridor into the second room's doorway (36 - 50 frames over 20 ms in 10 s, both
  walks). Its cause: the corridor's 1280 x 960 film copied picture by picture on the museum's thread - now made on the
  film's worker (MUSEUM.md THE FILMS OF THE GAMES' OWN PIXELS; here 1.63 -> 0.50 ms a frame), not committed. ON THE
  DECK (16:31, 16:33): halved - the corridor 4 / 22 (were 36 / 41), the room's first 10 s 17 / 24 (were 39 / 50). The
  16:38 walk: the corridor 2; the room's first 10 s 30, the drawing's as the plaza comes into view (the log's "the N
  over 20 ms:"). Owner: "not quite locked, but ... very good" - LEFT THERE. Not committed.
  Super Deflex's film stays on its title ON PURPOSE (the owner's): leave it.
- The games' documents in the info panel: ALL IN (owner 2026-12-23): 146 documents, 65 games (MUSEUM.md A GAME'S
  DOCUMENTS). All of them ship, whoever published them (owner 2026-12-23).
- DONE 2026-12-23, to try on a pad: look speed (pad, mouse) and field of view in Options > Controls; Credits in the
  menu (MUSEUM.md section 16).
- Fine as they are (owner 2026-12-23): the sound, no clicks on the panels, screens one can walk through. No era title cards.
- THE BEDROOM'S SECOND PASS (2026-12-26, committed 4f725e4; MUSEUM.md section 6 THE SECOND PASS, section 7 THE STAIRS'
  SECOND PASS): Artex fans on the ceilings, real Zzap! 64 covers in the bin (1, 8, 18), framed Zzap reviews along the
  landing (read close), real period books, the stairs' wooden bannisters turning to neon at the half; the stairs'
  blip traced to the VLM started two and three times - once now. WALKED on the PC and the Deck (owner: "very happy with it"; the
  stairs: one VLM start, 22 frames over 20 ms in the first 10 s, worst 31 ms - were up to 67 and 72). Left: the desk, wardrobe and bin still boxes.
- Second passes left: the holodeck. (The VLM-2 tunnel and the Tower are final: owner 2026-12-23.)
- {Y} About it at Space Giraffe's TV, the bedroom's disks, the holodeck's panel (if wanted).
IDEAS, the next level:
- DONE 2026-12-23: THE GUIDE BOOK (Start / G; guide_book.gd, MUSEUM.md section 16): a page a room, its map, llama
  stamps, warps. Seen by the owner ("SO COOL"); to try on the Deck.
- DONE 2026-12-23: COME BACK WHERE YOU LEFT ({X} at the way in; come_back.gd, MUSEUM.md section 16). For the owner to
  try on a pad.
- A codex page in the launcher and a plaque by every game, all from docs/games (one text for both).

### RESUME HERE (2026-12-22 - the Steam Deck work; branch museum-overhaul; last commit 89139ad, nothing pushed;
### the play folder has the newest build, 102 smoke checks ok)
NOT COMMITTED (offered: all together once the walk goes well; the owner to say): the Deck held to 60, Medium at 85 % its first
settings; all the museum's Steam games set up for the Deck - Space Giraffe, Revolution, Akka Arrh, I, Robot, Tempest
4000 are the new ones; the fixes after the first walk with them (MUSEUM.md THE FIRST WALK WITH THEM).
1. THE OWNER'S NEXT WALK ON THE DECK (tested on the PC only, acting as a Deck):
   - Tempest 4000: walk away from it - its music must stop (15 s at the most); its speed right (it was 15% slow).
   - Space Giraffe: it waited for a window message that never came - posted now. Akka Arrh whole, I, Robot sharp, its
     resolution menu alive: the size in their saves (MUSEUM.md THE SECOND WALK WITH THEM; each made to fail here first).
   - Revolution was 31-42 a second there: its pictures now go in turns and by a thread of their own, Space Giraffe's too,
     Tempest 4000's by the thread (MUSEUM.md, the same place). Walked 2026-12-22:
     60 a second, "the performance actually held up".
   - The Deck's menu lists the Steam games played until the museum quits: Steam's own counting, not games left running
     (MUSEUM.md, THE 09:45 WALK). Goat Up loaded in 2.1 s on the 10:03 walk.
   - Their own saves and controls: walked 2026-12-22 15:31, good. The edits after it (R3 full screen, the Vita's
     views, the holodeck's X panel) walked too, 15:57's log clean. FOR THE NEXT WALK: Goat Up from the ramp's bay (walked
     2026-12-22: place and speed good; the head follows the goat again, no rails there), the nine
     room boards (the owner may edit docs/museum/BOARDS.md: then boards.bat, export, package), the handhelds' panels on their left (MUSEUM.md THE RAMP).
2. READ ITS LOGS (play folder, userdata\museum): room4_t4k\helper.log ("the watch: ... it was at" = where T4K froze;
   "600 frames, N late" = its cost), room6_sg\ and room7_grr\helper.log ("its shader compiler", "no picture for"),
   arcade_akka / arcade_irobot\vrexhibit.log; userdata\logs\museum.log ("d3dx9_40.dll unpacked", or NOT).
3. Then commit; then Goat Up's start hitch (57-134 ms, cause not known), the ~150 ms one as Neon starts near the
   tunnel's end, the hall's dips; glfix.cpp ported back to C:\Gridrunner src/ma.
The last commit: Goat Up / Gridrunner 2018 on the Deck (Wine DLL overrides,
have.gd DECK_STEAM, vrclient fallback, the launcher dialog no longer hidden, an unlinked copy ended, the OpenGL-beta
check), the GL fix's Mesa trigger (glfix.cpp - TO PORT BACK to C:\Gridrunner src/ma), sync_nudge.gd (the Deck's logs
come by themselves now), the stand-in's THIN + THIN ON THE DECK (full speed at the museum's 60: both games 120 a
second on the Deck), vr_game.gd's SHADER from the camera (not SCREEN_UV), the head taken once per frame.
GRIDRUNNER'S PICTURE SHRINKING INTO THE LOWER LEFT: FIXED (owner, on the Deck: "the shrink is gone"). Instancing2.vert
(in 001.larch) takes a vec4 from a float; Mesa refuses it, NVIDIA doesn't. glfix.cpp mends it (TO PORT BACK with the
rest). Made to fail here (MA_GLFIX_MESA=1) the PC shrinks the same: 28 times in 6500 pictures, mended 0 (MUSEUM.md THE
DECK'S 20:32 WALK). The swap test and the flash watch
(its logs, its pictures) are out.
THE VOID ON THE DECK: Neon's cloud cut down and its heavy presets on a budget (MUSEUM.md THE VOID ON THE
DECK, THE HEAVY PRESETS): the owner to walk it; then the hall's dips, Goat Up's start.
Also open: Goat Up flattened after the owner zoomed in its own pause (the stick, Y paused) - keep the stick from it
while paused? (owner's call); Gridrunner is at 90 steps a second,
Goat Up at 120 (vr_game.gd _game_hz; owner: "90 feels right but goatup is good as is"); then
POLYBIUS (the arcade) AND MOOSE LIFE (the holodeck) ON THE DECK: DONE (owner: "both run well on the deck"), 120 steps a
second, any shader the driver refuses said in vrexhibit.log (MUSEUM.md POLYBIUS AND MOOSE LIFE ON THE DECK).

### WHERE WE ARE (2026-12-19, end of the session; branch museum-overhaul, all committed to deafbc0, nothing pushed)
THE SECOND PASS, the arcade as the bar (owner: the arcade "feels genuinely real", the others must reach it), room
by room in the order of the walk. Each was built from scripted pictures, shown to the owner, tuned, committed:
- DONE: the hall (cbb08bd), the Sheep corridor + the bend's mirror floor (0ac548a), the second room (33bdd66), the
  Tempest Zone's dry ice + the music box + the lightsynth panels in the tunnel and the void (260871a), the void
  bigger (039b1b6) and its fixes (deafbc0: two Neons, 14 games' sprites adrift, the Tower only its doorway from
  outside with the game's stars in its floor, glass catwalks, the tunnel's warps).
- NOT YET GIVEN A SECOND PASS: the bedroom (the overhaul's model already), the holodeck. The owner picks the next room.
- FRAME RATE, THE HALL TO THE SECOND ROOM (2026-12-20, uncommitted): slow frames on the walk 578-745 -> 93-129 of
  ~5,430 (MUSEUM.md section 1). Left: the plaza walking east (GPU-bound, ~7.3 ms at 4K; only GI off clears it) and the
  arch (~40 frames at 10.6 ms).
- OPEN, SMALL: Space Giraffe / Revolution music (xWMA) not in the music box; the Zone's desk still its own copy of
  synth_desk.gd's steps; the Vita's glass glares in the hands; Goat Up's load on the 38 m bridge not timed; the
  void's panel words are ours (to be read by the owner).
- HOW A PASS GOES: parse-check (a broken script opens grey windows), scripted pictures into logs\hall2, report
  plainly what was only seen in pictures, commit when the owner says. Each room's notes: MUSEUM.md, its section.

### THE OVERHAUL (owner 2026-12-17: "it looks like a 90s videogame and not a real space"; branch museum-overhaul)
The plan in full: docs/museum/OVERHAUL.md (MUSEUM.md section 16 has the kit, the numbers and each stage's notes).
OWNER 2026-12-18 on stage 0: "that looks excellent indeed, we will keep that" - the bedroom is the model.
- 2 THE HALL - DONE FOR NOW (owner 2026-12-18, walked and tuned; its cost down a quarter): an arcade cathedral - a nave from the door to
  the Gridrunner wall under a neon grid, the ten screens big in the aisles, the lawn in a daylight crossing under a
  pixel sky with the house on the right, a parade of giant sprites, deep teal walls (MUSEUM.md section 3).
  The bedroom's SKY (2026-12-18): Trip-A-Tron outside the open curtains, played by its own music mode to
  Museum\sky_beat.wav (python -I tools/museum/sky_beat.py), its light in the room. For the owner to walk.
  NEXT ROOM: the bedroom's corridor on.
- THE SECOND ROOM'S SECOND PASS - BUILT 2026-12-19, FOR THE OWNER TO WALK (MUSEUM.md section 5): old stone
  (great irregular flags in depth, weathered walls, dust), the dust blown into the corridor, the night's
  mist, the Peruvian rainforest very quietly.
- THE HALL'S SECOND PASS - BUILT 2026-12-19, FOR THE OWNER TO WALK (the arcade as the bar; MUSEUM.md section 3;
  seen in scripted pictures only): the sky a CRT with drifting clouds; a low sun through the opened roof - shafts
  in the air, the clouds' shadows on the lawn, long tree shadows; haze, dust; pools down the nave in place of a
  wash; pilasters, skirting, benches, fittings (hall_set.gd); a reverb and the air's sound. 5.6-6.3 ms GPU at 4K.
  CALLS: the shafts' strength, the sun's side, the bars' lines across the played lawn, the sound by ear.
- THE ARCADE - BUILT 2026-12-19, FOR THE OWNER TO WALK (MUSEUM.md section 12; seen in scripted pictures only): a
  run-down arcade - confetti carpet, peeling walls, a broken tile ceiling, mostly dead neon (real tubes), one sick
  fluorescent, haze; dead cabinets under real cloth dust sheets, dust, notices, rubbish; ATARI painted over its two
  machines; Polybius in a nook in the south-east corner with its half-scrubbed stain. CALLS: the light level; how
  plain the stain is; the Atari mark on the wall (a trade mark) before shipping. 7.4 ms GPU at 4K (was ~3).
- THE TEMPEST ZONE - BUILT 2026-12-18, FOR THE OWNER TO WALK (MUSEUM.md section 7): VLM-2 flat on the dome; the dome
  set by places (stairs / Jaguar / T4K the VLM, round T3K VLM-2); the lightsynths' panel on X (effects, settings, save
  / reset the room's look); a light show to the tune's beat (beams, lasers, mist, the floor's web; no strobe);
  the stairwells railed and lit; the CRT model under a black cloth; Jaguar cartridges with labels. CALLS: the TV
  model's licence (Sketchfab Standard, not CC) before shipping; the zones' sizes; the cloth's hem.
- 2 THE SHEEP CORRIDOR AND THE SECOND ROOM - BUILT 2026-12-18, the owner's first notes done, TO WALK AGAIN: the tunnel
  6 m (a new film, flown one way); Colourspace as a film flowing left round the bend behind Cippy; the room an Andean
  plaza at night - stone terraces, niches, a dusty slate court, four carved Warp Gate heads, Psychedelia as its main
  light; the doorway in stone; the board the whole inlay front under a leaning shaft; the Panopticon's rise staged,
  its games loading as the walls come up (MUSEUM.md sections 4, 5).
- 0 THE LOOK PROVED - DONE AND KEPT: global illumination (SDFGI), real surfaces, shadowed lamps. The
  bedroom rebuilt as a real 1980s room (warp "The bedroom"); the house's paper and carpet up the Tempest stairs.
- 6 THE BACK MENU - DONE, the owner to try: the new look (Inter, the pad's glyphs), Options in sections, Graphics
  item by item (GI, shadows, AA, FSR 1 / 2, 3D resolution), frame limit, vsync, master volume, eleven warps.
- NEXT, in order: 1 the kit on every room (the hall first: it is the most "videogame"); 2 the rooms one by one (the
  2007 living room, the arcade's dust and grime + cloth dust sheets, the galleries); 3 art from the games on the
  walls; 4 the words (res/museum/texts, the owner's to edit); 5 prompts with glyphs, the lightsynths' control panels;
  7 sound.
- For the owner to judge on the walk: the bedroom's light level and the streetlamp's strip; the tone curve (Filmic
  kept: AgX washed the signs out); the Tempest Zone with music (scripted runs show the dome as a flat wash, so its
  balance is untouched); a frame limit of 30 with a game playing; FSR 2 on the CRT pictures and the lightsynths.

### The map (`museum.bat`, or the launcher's Back > "Walk the museum"; warps in the museum's menu)
- 2 The way in: 3D Labyrinth, live, into its corner in 3D (labyrinth.gd). Works.
- 3 The first hall: the Gridrunner VIC-20 wall (six versions on X), ten screens, the Hover Bovver lawn (main.gd,
  screen.gd, lawn.gd). Works; its films are 30 s placeholders.
- 4 The Sheep in Space corridor: its vault the screen. Works.
- 5 The second room: Colourspace round the bend, Psychedelia live, six screens, the Batalyx Panopticon (room2.gd). Works.
- 6 The bedroom: the ST, ten disks, the CRT model (room3.gd). Works.
- 7 The Tempest Zone: the VLM / VLM-2 dome in depth, T2K at the Jaguar and on the sign, T3K and T4K stations, the
  cartridges (Defender 2000, T2500 / Space Horse) (room4.gd, station.gd). Works.
- THE BACK HALF, REBUILT 2026-12-18 AS TWO SECTIONS (owner: "condense into two stronger sections"), FOR THE OWNER TO
  WALK - seen in scripted pictures only; nothing tried with a pad:
- 8 The way down: the stairs, the VLM-2 tunnel as a snake that changes effect in thirds (room5.gd). Works.
- 9 THE VOID (2002 - 2014): the landing with the handhelds in columns of light, glass catwalks, Neon before and behind (room6.gd, void_set.gd). Works.
- 10 The living room: an island without walls; ONE SCREEN, TWO GAMES - Space Giraffe and Gridrunner Revolution as
  icons, left / right picks, A plays; L3 leaves it running 10 s, twice closes it (room6.gd). Icons seen; Steam untried.
- 11 THE TOWER (2017 - now), at the catwalk's end (the far shore's hall gone, 2026-12-18): Goat Up VR on a column
  where the game's tower really stands (measured), its stars over the walls; a ramp round to 5 m (room7.gd,
  vr_game.gd). Goat Up seen live.
- 12 Off the ramp's top: the corridor (a gallery now: corridor_set.gd - the Neon video wall, the sci-fi door) and the
  arcade (room8.gd, arcade.gd). Built 2026-12-19; the owner to walk it.
- 13 The holodeck at the corridor's end (vr_game.gd, holo_panel.gd): the new panel (programs, light synths on the
  great screen, the room, music), the play spot, L3 pause / twice to end. Built 2026-12-19; no pad yet.
- 14 The handhelds: the Pocket PC (Deflex, Hover Bovver 2, Gridrunner++ opening out to widescreen), the iPad, the
  Vita - one table, 2.5 x size there; L3 away, RB / LB walking go round them (pocketpc.gd, inventory.gd).
  CALLS: the tunnel's effects (23 and 77 are a first pick); the Tower's light level; the arcade at the ramp's top
  or partway up; the Vita's screen (not reproduced: a screenshot wanted). The tunnel's floor is a mirror now. TO MEASURE: the void with a handheld's game on.

### For the owner to try with the pad (scripted runs only so far)
- The bedroom's disk box and the three mouse-built disks; the Panopticon's menus; the lawn (sleep / wake with a
  paused game).
- The Tempest Zone: the lightsynths' controls on X, T3K / T4K played, the Vita's TxK. NEW 2026-12-19 (not walked,
  not heard): dry ice, beams that light the fog; the panel's MUSIC tab (the music box: every game's music read
  live, as albums; "The PC's sound") and THE ROOM's Dry ice / Lasers / Spotlights switches. THE VOID bigger (2026-12-19, not walked): the handhelds
  hang in columns of light with panels, the living room a turned fragment of a 2008 flat, a 38 m bridge to the
  Tower; adrift far out, the sprites of the games the visitor has, as models; the Tower seen from outside only
  through its doorway, the game's stars in its floor; glass catwalks; two Neons (MUSEUM.md 9 - 11). The same panel now in
  the VLM-2 tunnel (X: THE VLM / VLM-2 / THE ROOM / MUSIC; VLM-2 still its look) and the void (X: NEON's presets /
  MUSIC) - synth_desk.gd; not walked. Next: Space Giraffe / Revolution (xWMA), musicbox.exe in the package, the
  Zone's own desk moved onto synth_desk.gd / music_player.gd (it keeps its older copy of the same steps).
- Space Giraffe played (a real pad plugged in), sitting in the armchair, the iPad (RB, the pocket, its games).
- Revolution played, and leaving its hall (Explorer no longer over the museum); Goat Up with Revolution both running.
- THE KEYBOARD STAYS IN THE MUSEUM (2026-12-18, src/exhibit_front.h, every helper): Space Giraffe and Revolution
  started and put away, in and out of Goat Up's Tower a few times - the museum keeps the front throughout, the pad
  never reaches the window behind. If it slips: the museum's log ("the keyboard LOST at ...") and the game's helper
  log ("the front: <who> took it") say who took it (MUSEUM.md section 10).
- THE FIRST HALF'S WALK FIXES (2026-12-18, MUSEUM.md "THE MUSEUM'S OWN THREAD"): T3K / T2K played and the climb into
  the Tempest Zone at full rate; the second room's screens lit from the Sheep corridor; the bedroom's door frames; no
  Trip-A-Tron through the zone's floor.
- THE QUICKER ONES (2026-12-18, MUSEUM.md "QUICKER ONES"): LT zoom walking; Space Giraffe's frame over Neon on view
  changes; Goat Up starting from the bridge, its tower 2 m up, played from anywhere in the Tower, the head slowly following
  the goat up and down; the doorway's floor;
  Gridrunner++ opened out; the handhelds' yellow highlight (LB / RB, Y out, L3 away).
- THE VR GAMES' EVEN PACE (2026-12-18): Goat Up at an even 60 (every second frame), lighter ones every frame; Goat Up
  ready ~1.5 s after the bridge; no more "already running" boxes. Feel Goat Up, then the holodeck's (the arcade's
  three are flat games: their own steady pace - below).
- THE ARCADE: its games start only when played (A), their films until then; stepping back closes them. Polybius's
  screen now lies in its cabinet's well. Their pace: the museum 120 and a new picture every frame (Polybius was ~100);
  every take() game's delay can come down again now (T2K, T3K, Revolution, Space Giraffe: feel them).
- POLYBIUS, THE HAUNTED CABINET: play it - 5 s in (30 later) you're pulled inside; L3 pauses (fly about), A back
  behind the ship, L3 in the pause x7 quickly breaks out. Judge: the standing view, the lean in, the head behind the
  ship (tilt, field of view), the flight's speed, the pull-out's violence. 2026-12-19 fixes to feel: the whole glass
  its screen, play at its true speed on any screen (its frames on its own clock, 120 a second), Start as its pause;
  Moose Life's speed too (same engine).
- AKKA ARRH, I, ROBOT: their warnings and logos run through fast (title in 2-4 s), in the arcade AND from the
  launcher (our xinput1_4.dll helper beside the Steam games; settings: "AKKA ARRH, I, ROBOT"). Start each from the
  launcher (not yet seen through Steam), and check the pad in play.
- The arcade's four games and their sound; the holodeck's Moose Life and TxK in play, their pause, their sound.
- A real pad plugged in while a linked program runs (the ignore hint is untested with one).

### Calls for the owner
- TAM.ogg as TxK's menu theme (the void's music) - by ear.
- The VLM in depth's knobs; Neon's (the cloud or the flat-in-a-dome fallback; the layer sheets).
- The Neon Rev wall's colours (filmed in silence: a take with music?); VLM-2's effect 51 on the dome.
- The "Between the consoles" panels' words (only our notes' facts so far).
- The visual overhaul: its scope, room by room.

### Next
0. THE STEAM DECK'S PERFORMANCE (owner 2026-12-20: "technically light and impressive all round"; MUSEUM.md THE
   STEAM DECK, THE PERFORMANCE LOG, THE CRT DRAWN BY THE MUSEUM). Done: the performance log, repeats sent as a header,
   the hall's screens' CRT drawn by the museum (Gridrunner played: the museum 84 -> 44 % of a core); the lawn's Hover Bovver (147 -> 5 MB/s) and Batalyx's box on it too; the Tempest Zone's VLM ticked at ~60, its picture 320 x 240 (on two cores 86 -> 112 fps).
   THE ZONE STILL ~20 FPS ON THE DECK (owner 2026-12-21): the log now splits the whole frame and reads the Deck's
   processor program by program; the menu can switch the Zone's light machine off. The Deck's log: the films (33-44 ms
   a frame) and, T3K played, its and VLM-2's pictures (scripts 12 ms). Done: small films on the Deck, films held out
   of sight, VLM-2 at ~30 behind a played game, T3K / T4K read on a thread (MUSEUM.md THE DECK'S LOG SAID SO).
   OWNER 2026-12-21 on the Deck: "significantly better, 80-90 fps in the zone now and T3k playing well". Then each
   room's update only where it is needed (MUSEUM.md ROOMS ONLY WHERE NEEDED). Owner: "improving"; then fixed
   (MUSEUM.md THREE FROM THE DECK): Psychedelia's error box (its file was missing from the table), the hitch from the
   tunnel into the void (warmed at the start), the iPad at half speed (the tick's rate). Owner: "ipad works better
   now and Psych shows on the wall", but the second room slower and "still a large stutter entering the Neon Void"
   (the log: a 3.5 s frame there, Linux swapping). Done (MUSEUM.md THE PACKED TEXTURES): Psychedelia on the
   museum's CRT (529 -> 11 MB/s), the textures packed (tools/museum/tex_pack.py) and CRT++'s passes only while
   used - the GPU's memory 5.4 -> 2.0 GB; the log reads the Deck's memory and swapping. Owner (the Deck held at 60):
   the void still stutters, the Sheep corridor ~20 at first, the hall ~40 in its middle. Done (MUSEUM.md THE DECK'S
   NEXT LOG): the void's and the Tower's portals without GI (+314 -> +32 MB at the door), games started off the
   museum's thread, Deck copies of the hall's, the corridor's and the bend's films. Then (owner: "the main hall
   still dips to around 40"; the second room's floor "grainier"): the Deck's films never on (fixed), the hall's
   lamps' shadows no longer redrawn every frame (the clouds), the floor's packed maps (MUSEUM.md THE HALL, AGAIN).
   Owner's 13:35 walk: the hall 58-60 fps, "running quite well now". Then: Deck copies of the corridor's and Space
   Giraffe's films; museum.log times the starts and every frame over 50 ms (MUSEUM.md THE DECK'S 13:35 WALK) -
   Owner's 14:00 walk (85% 3D resolution, mostly 60; TxK PC VR loads): the tunnel's A gone, its effects earlier,
   its walk 30% slower; the Tempest programs' controller toast (only the museum's pad seen); the holodeck panel
   closer; TxK PC VR's eyes the window's size, read a frame late, ended at once (MUSEUM.md THE DECK'S 14:00 WALK) -
   FOR THE OWNER on the Deck. The hitch at every game's start: the museum's programs now started by build\starter.exe
   (Wine forked the whole museum for each; MUSEUM.md THE STARTER) - owner's 15:05 walk: no slow frame at any start.
   T2K native slow with broken sound, TxK PC VR slow (both ~30 a second): the games told the museum's real rate (60,
   not the screen's 90), T2K paced by it, TxK given its fixed 60-tick clock and the bridge's sleep skipped (MUSEUM.md
   THE DECK'S 15:05 WALK). Owner's 15:30 walk: T2K "much improved", all good; TxK "a lot of input lag" (half its
   pictures repeats) - its clocks now on the museum's ticks, its copy flushed (THE DECK'S 15:30 WALK) - FOR THE OWNER.
   Goat Up on the Deck: runs under Wine, its picture right (the GL fix widened - TO PORT BACK to the Gridrunner
   Collection, glfix.cpp); at the museum's 60 it keeps its 120 steps (THIN); the Deck's 18:43 walk: still 58 a second
   (its hidden window waited for the screen) - now never swapped, DwmFlush at once, the clock at 120, the frames not
   read not drawn if it falls short (THIN ON THE DECK) - FOR THE OWNER: full speed? (vrexhibit.log "the game's
   frames"); 19:10: both at 120 - Goat Up flattened after a zoom in its own pause - FOR THE OWNER; 19:43: Gridrunner's
   picture shrinking to a corner - the game draws it so (20:22: change_04.bmp, at deaths); a shader Mesa refuses, fixed (owner: "gone"); then the other Steam games the
   same way (have.gd DECK_STEAM). The logs' scan request works (18:43).
   Next if needed: the bedroom's sky live at the stairs' foot, the pictures loaded outside look.gd (~100 MB).
   To come back to: the other retro8 exhibits (the 3D Labyrinth ...), the hall's
   draw calls, the native T2K's stuttering intro on the Deck, a Deck run's museum_perf.log to judge each by.
1. The visual overhaul, if the owner calls it (MUSEUM.md has each room's Now to start from).
2. Real film recordings (`record.bat`, title screen to title screen) for the hall's screens and the second room.
3. The museum edition: exported and packaged (2026-12-20: tools/museum/export.ps1, paths.gd, museum\files; checked
   from a scratch play folder; one play folder for both editions; the Tempest music made at the first start).
   Its credits are in res/credits.txt (2026-12-20).
4. Smaller: a font for Label3D; the master volume in Godot; Polybius's VR version for a real headset.

### Small things open (each place's Now in MUSEUM.md has its own)
Colourspace's disk label; panel years that are guesses (the Atari / Matrix wall versions, the demos); the two
Psychedelia smoke pictures to bless; C64\psychedelia-c64.prg into res/gamefiles.tsv; the VIC-20 / C64 models to
place; the Panopticon's faces show Batalyx's bottom rows, and leaving it loses the game; T2K's title too fast in our
emulator, the logo film's seam, the T2K tunes by ear (rmodtracker vs the Jaguar); Gridrunner
C64 native's ~7 ms title frames (the same in retro8 alone).

### Not yet
VR (the museum in a headset); shared memory / in-process hosting instead of TCP; a sharper CRT picture on the wall
(a shared GPU texture, or the shaders in Godot).
- Ports: 47802 the Labyrinth, 47810+ the wall's versions, 47860-47871 the iPad, the rooms SCREEN_PORT + 20 .. 82
  (main.gd setup: room8 + 64, the arcade + 80 .. 83), 47905 Goat Up (47984-48010 are Sunshine's on this PC).

## The collection (nearly finished)
- THE 8-BIT GAMES' STICK IS DIGITAL, 60-degree straight zones (2026-12-24; NOTES.md "The 8-bit games' digital stick") -
  FOR THE OWNER, on a real pad and the Deck: Iridis Alpha, Ancipital, AMC, Andes Attack, Sheep in Space; any game that
  misses its slow light push goes back by its menu (or for everyone: games8::StickDigital).
Everything is in: every 8-bit game native (emulated original + native port), the five collections folded in (Atari,
Minotaur, Gridrunner, Lightsynth, Tempest), the Steam tiles, Deflex / Hover Bovver 2, the launcher's grid / mosaic /
list views with shelves, favourites, filter + sort, the credits page, the game files folder + bring-your-own tool,
DualSense, master volume, the smoke run and the shared kit. NOTES.md has a section for each.

THE NAME (owner 2026-12-17; "The" dropped 2026-12-23): LLAMASOFT MUSEUM - the launcher is its Collection, the 3D walk its museum; two
editions ship (the Collection alone; the Collection + the museum). Pad feel: good unless the owner says otherwise.

### THE LAUNCHER'S OVERHAUL (owner 2026-12-19; branch launcher-overhaul, off museum-overhaul)
"The main thrust of this release": the Collection as the museum's guide, a master codex - clean, readable, quick,
restrained ("like a Nintendo product"); the neon and the rainbow go. The owner's answers (NOTES.md "The launcher's
overhaul" has them in full):
- LOOK: the Steam key art's rust red everywhere, cream text, scanlines on the red areas only; black / dark grey for
  bars, panels, the selection. A clean sans throughout (Inter, as the museum's signs). Still and quiet: no moving
  background, no glow, short crisp moves. A colourway per AREA (red = the games; others for the library, settings /
  menus, More Llamasoft, the museum's door). Header: the llama mark + "Llamasoft Museum", "Collection" beneath;
  the museum's door a fixed button there (absent in the Collection-only edition). Covers kept, new frames. The old
  look is removed, not kept as a setting.
- VIEWS: Mosaic (the first start's), Grid, List. The Strip is gone.
- A CODEX PAGE per game on a button: description, controls, versions (each startable), a screenshot or two, a
  facts box, its documents (IN THE LIST VIEW 2026-12-23: LS / D, src/launcher_docs.cpp - for the owner to try). A still starts the game from the views.
- REACH: the launcher's menus, our shared in-game menu (src/menu), and the Tempest / Lightsynth menus through a
  "museum" theme added in their originals (their own sessions) and passed by this launcher only.
- TEXT: docs/games/<tile id>.md for all 72 tiles (games, synths, Steam tiles, links): a one-line summary, a plaque
  paragraph for the museum, 2-3 paragraphs, versions inside, OUR pad + keyboard controls only, sources listed,
  unsure facts marked. Plain curator's voice, British spelling. A script joins them into one document to read.
- DOCUMENTS: manuals / inlays / instruction sheets and Llamasoft's own writing, from the known archives, through
  quarantine\, into Documents\ (not in git) with a table (what, where from, whose, ship yes / no / ask). All
  of them ship (owner 2026-12-23: "include all scans regardless of origin"). The library (launcher + museum) is later.
- HOW: mock-up pictures first (4K and 1280x800: Mosaic, Grid, List, a codex page, a menu), code after the owner's
  marks. Subagents allowed for the text and the document hunt (every file checked before the owner sees it).
- ORDER: 1 the small things - DONE 2026-12-19, for the owner to try (looping in every view, touch / mouse on
  games, shelves and the hint row, opening on the last game started, the Strip removed, Mosaic the default);
  2 mock-ups - FIRST SET MADE 2026-12-19, FOR THE OWNER TO MARK UP (python -I tools/launcher_mockup.py ->
  logs\launcher_mockup: mosaic / grid / list / codex / menu at 4K, 1080 and the Deck, colourways.png) - AGREED
  2026-12-19 ("largely very good indeed"; the header the shelves' darker red, one colour to the top; black kept at
  the bottom; the museum's door on R3 and About on a stick click are fine); 3 the restyle - STARTED 2026-12-19, FOR
  THE OWNER TO LOOK AT: the three views, the prompts, the credits page and the starting screen (src/launcher_view.cpp,
  rewritten), and the shared menu (src/menu.cpp -> the launcher's menus and every game of ours that uses the kit;
  llamatron's blmenu remade). The text kit: src/sansfont (Inter built in, stb_truetype; tools/sans_font.py makes the
  data). STILL IN THE OLD LOOK: D2K's own menu copy, llamatron's lsmenu, the Tempest / Lightsynth menus (the theme,
  in their originals), touchHLE's menu, pixfont users inside games (toasts, CRT menus). NOT BUILT YET: the codex
  page (About on a stick click), the colourways beyond the museum's door, the exe icon / start-up screen.
  The text (docs/games, format in its README.md): first draft of all 76 written 2026-12-19, partly checked. The
  documents (quarantine\documents\INDEX.tsv + REPORT.md): one agent, still running.
- THE OWNER'S CALLS ON THE TEXT (2026-12-19): the codex page shows PAD controls when a pad is connected and KEYBOARD
  controls when none is (the files keep both); Defender II's publisher is ARC; GoatUp 2's level editor - leave it;
  Frogacuda is credited ONCE, on the Credits page with his GitHub link (T2K, T3K, TxK PC, Gridrunner++) - Jeff has
  the primary credit everywhere, the rest in the notes (a file's Versions / In this collection), not in summaries,
  plaques or by-lines.
- TO CHECK LATER (pad buttons the text's drafting found possibly missing): Laser Zone's electro bolt, Gridrunner's
  title-screen level select, Hellgate's player count (F3).

### Next
1. Packaging (NOTES.md "Packaging"). Done 2026-12-17: the name in the programs (src/collection.h:
   LlamasoftMuseum.exe), the art (tools/steam_art.py: our llama on dark orange with scanlines - Steam tiles, flag,
   res/collection.ico), tools/package_collection.ps1 -Edition collection -> C:\JohnGames\LlamasoftMuseumCollection
   (1.3 GB; the game files once each in library\, Game Files\ empty for additions; every kind of program checked
   from it). NEXT: the
   owner's Deck test of that folder; the museum edition (Godot export of src/museum into build\museum\museum.exe +
   its paths - Cippy, the artwork, the game files in library\ - packed); github_art.py,
   more_art.py; then (owner's word) the first push.
2. THE UPDATER is built (2026-12-23; NOTES.md THE UPDATER) and on in a release (2026-12-26: kReleases, SOURCE_URL and
   the version 1.0.0 are set; res/changes.txt has its line). Open: a real
   GitHub release, and the Deck (Proton) - not tried on either.
3. The owner's art call: the flag / tiles (art\steam\flag_1600x1000.png) - a start to build on.

### Small things open
- Master volume misses Trip-A-Tron / Colourspace ST and Gridrunner++ (their originals' change first) and the Steam
  games.
- Minotaur: achievements in the launcher (to check: listed as to do 2026-12-11; the scores are in).
- The game files folder: files inside zips. Lightsynth: Colourspace ST's blank starting presets.
- Hellgate C64's zip: "Hellgate_T" not checked (we use "Hellgate"). Catalogue dates still in doubt (NOTES.md "The
  catalogue"). Mama Llama's and Metagalactic Llamas' cover scans are small.
- The shared kit, when worth it: D2K's menu (an older copy of src/menu) onto the shared one; llamatron's crt has
  per-game looks the shared crt lacks.
- A clean machine's Neon build: tools/lightsynth/get_neon_sdk.sh (fetches + builds ReXGlue: never run - ask first).

### Later
- ONLINE SCORES FOR THE TEMPESTS AND THE REST (looked at 2027-01-01; the owner: later, maybe). Their tables are read here but
  never sent: they hold the makers' scores too, and don't say if a cheat was on. T2K / T3K: log each run as retro8 does (the live
  score: T2K $C980, T3K $800DC240), cheats, save states and speed noted. TxK and the nine with tables of their own: the
  launcher compares the table before and after a game. Then make_boards.py and a deploy.
- HIGH SCORES (owner 2026-12-27; NOTES.md THE HIGH SCORES). BUILT: Back > High scores (H) - the Minotaur
  games', the tables 12 other tiles save, and every 8-bit game (all but Torus, which has no score). FOR THE OWNER TO TRY:
  the panel on the pad, real runs, a two-player game. ONLINE (owner 2026-12-27: yes, Cloudflare, cheating no worry): built
  and tested on this PC - the player's name, server/scores, sharing and everyone's boards (8-bit + Minotaur). UP since 2026-12-27
  (llamasoft-museum-scores.jedeyesniv.workers.dev, the owner's Cloudflare account; tested with made-up players, since
  deleted; its admin key: userdata\scores_admin.txt). The owner shares from the play folder: works. The scores show in all three
  views (the glance: NOTES.md) - in 1.1.0. Later: the games with their own tables
  (their made-in names left out), the museum's arcade. ANDROID: online too, with buttons for fingers, and an updater of its own (1.1.1: a
  release needs latest-android.tsv beside the .apk).
- Deck testing once the build is cleaner.
- THE LIGHTSYNTHS' THEATRE, BUILT 2026-12-29 (MUSEUM.md section 13 THE THEATRE): the first of the
  three below - the curved screen, the black mirror floor, X = the controls strip from anywhere, the music box by itself.
  Then (same day) the views - Dome, Tunnel, Depth - and the LIGHTSHOW in the holodeck. Then sparks, haze, the liquid
  floor, two high seats and flying. Then the old three played with everything they have: pad, keyboard, mouse (MUSEUM.md THE OLD THREE). Still to come: two
  synths mixed by hand, sets. To try: the Dome and Tunnel in a headset, the show on the Deck (two synths at once). FOR THE OWNER, with a pad: the size and tilt
  of the screen (SEAT), the strip, Neon with the whole pad and with 2 - 4 controllers (made-up pads so far; Neon's own
  window too - neon_native.cpp, to be ported back to C:\Lightsynth by hand), Psychedelia (now the Lightsynth Collection's, with presets), Trip-A-Tron's pad.
- THE HOLODECK AS THE LIGHTSYNTHS' ROOM (owner 2026-12-27, AFTER THE RELEASE: "the perfect viewing environment for the
  lightsynths ... immersive and impressive, allowing maximum user flexibility, from view to controls to choosing effects
  and music"; a live mix of two). On a side branch, in this order:
  1. THE ROOM IS THE PICTURE: views on the glass panel, any synth in any - Screen (as now), Dome (all round and
     overhead, mirrored at the seam; the one for VR), Tunnel, Depth (vlm_stack.gd) and Cloud (neon_cloud.gd) moved in.
     The picture lights the room (the floor mirrors it, the grid takes its colour). A free-flying eye; a slow drift.
  2. TWO DECKS: two synths awake, A and B, blended by the museum's own shader (no synth changed) - crossfade, add,
     difference, one keyed by the other's brightness; or split in space (A the dome, B the floor / the depth inside
     A). The pad plays one deck, a button swaps; the crossfader on the triggers if every synth leaves them free (TO
     CHECK), else the X desk; a fade on the beat. Both hear the same music (the music box, the PC's sound).
     The Deck: Neon + a second synth may not hold 60 - perhaps one heavy deck there.
  3. SETS: a whole look (decks, effects, blend, view, music) saved by name; a mode that performs itself between sets.
- X-RAY VIEW (owner 2026-12-27: "that sounds crazy" - later): the machine shown while a native game plays, from our
  disassemblies - its sprites, character set, raster splits, the routine running by name.
- ANDROID, STARTED 2026-12-24 (branch `android`; docs/android/ANDROID.md): one app, 56 tiles - the launcher and every
  game but the Windows / Steam ones, Neon and TxK -, touch controls / controllers. The first 56-tile version runs well on the owner's phone.
  The iOS games run on our own touchHLE, good on the phone (owner): OpenMinotaur is out. FOR THE OWNER, on the phone:
  Tempest 2000's picture and touch menu (fixed again 2026-12-24); the launcher by finger; the gesture stick and the buttons
  each game shows (2026-12-24: ANDROID.md, touch.*).
  The release key is made (2026-12-26: ANDROID.md THE KEY; the owner keeps a copy); no updater in the app. To port back by hand:
  the changes to src/tempest, src/lightsynth (VLM-2's shader fix among them; its .msl.h is not remade), src/gridrunner.
- PORTING (owner 2026-12-15: after the polish): Linux first, then Android - each program also as a library with an
  entry point (desktop keeps its exes), a small platform layer (from Lightsynth's mac_proc.h), shaders cross-compiled
  (SDL_shadercross: DXIL + SPIR-V + Metal), CMake presets, PORTING.md. Tempest / Lightsynth programs ported without
  touching their sources where possible (else in their originals first).

### Decided against (so they aren't re-added)
- Catalogue (owner 2026-12-11 / 12-13): Amiga versions (too like the ST); DOS Llamatron 2112 (ours is better);
  Mutant Camels '89 (left to the Jeff Minter Story); pre-Llamasoft ZX81 games; Unity (doesn't exist); the ST "RMC2"
  (a crack disk's Revenge we have); Space Zap (no credit); Jeff's Spectrum Rox III and Psychedelia (here on other
  machines) and the Retro Gamer coverdisc's conversions by others. Rox III, Abductor, Traxx, Metagalactic Llamas
  VIC-20, Deflex V and Blitzkrieg were skipped at first and added later (owner).
- Arcade Tempest; retro8's Amiga (PUAE) row (the tile runs sgr.exe); Mama Llama's rewind ("not so useful in this
  game"). (The flash warning was here: built 2027-01-01, once, at the first start. Save import from the older collections was here: built 2026-12-26,
  src/save_import.h.)
