# The Llamasoft Museum - plan

Two arms: THE COLLECTION (nearly finished: final polish, packaging) and THE MUSEUM (about half blocked out: spikes
done, rooms being built). Findings are in NOTES.md; the museum's write-ups in docs/museum/MUSEUM.md; how things got
here is in git history (PLAN.md before 2026-12-16 kept the batch-by-batch record).

## The museum (owner's idea 2026-12-15)
A 3D museum as a fourth way in (beside Grid / Mosaic / List): a white minimalist hall, the games as giant moving
pictures that light the room, exhibits made from the native ports' live state, VR later. Godot 4.8 (src/museum).
Spikes worked out on Fable; THE ROOMS ARE NOW BUILT ON OPUS (owner's plan). Everything below is committed.

### The walk so far (`museum.bat`, or the launcher's Back > "Walk the museum"; its games share the launcher's saves)
3D Labyrinth way in -> the first hall (Gridrunner VIC-20 wall, the Hover Bovver lawn, ten screens) -> the Sheep in
Space corridor -> the second room, "Yak's Peruvian years" (Psychedelia wall, the Batalyx Panopticon) -> the bedroom
(Atari ST, ten disks) -> up the stairs to the Tempest Zone (the VLM huge on T2K's music; the Jaguar with T2K Original;
A: our Remaster played on the floating sign; Tempest 3000 left and Tempest 4000 right, each with its own sign; the Vita
for TxK on a plinth) -> down again behind the TV: the VLM2 tunnel on T3K's music, the long room (Pocket PC Deflex / Hover Bovver 2, live), Gridrunner++'s wall
(live; its sides slide out to 16:9 when played), the catwalk over the void (Neon
throbbing; a beam onto the room ahead) to Space Giraffe's small room (played: Neon spills out of the TV over the
walls; block-out: Space Giraffe runs in it, its pad untried; a sofa to sit on, the iPad on its side table - held
here, Space Giraffe and Neon wait and the TV plays its film (made: tools\museum\film_sg.ps1): MUSEUM.md
"THE SOFA, THE SIDE TABLE, THE iPAD"; the void front and back, TxK's menu theme in it; Revolution's Explorer pop-up fixed
by reading - all the owner's to try), its dark side door to Gridrunner Revolution's hall
(a quarter-pipe video wall - Neon Rev scene 25, filmed; its colours open - Revolution live on its screen (its helper's museum mode; tried live 2026-12-16, the pad not yet), a white drum
with GOAT UP VR's tower built into its wall, live) -> a corridor (THE ARCADE halfway: Akka Arrh, I, Robot, Polybius working with attract films, Pong / Defender / Asteroids round them - arcade.gd)
-> a sliding door -> THE HOLODECK (the green grid; a panel: Minotaur Rescue VR, Gridrunner 2018 VR, TxK's VR demo
and Moose Life VR load, the last three head-tracked; Akka Arrh / I, Robot off it: no PC VR) - block-outs, 2026-12-16/17 (MUSEUM.md "GOAT UP IN THE DRUM ..."). Every game there has its Back menu; walking,
Back / Esc = the museum's menu (warp to any room, the stands as test areas, options). Each part's write-up:
docs/museum/MUSEUM.md.
NEXT (owner, 2026-12-17): ALL THE TEMPESTS in the zone - built, for the owner's walk (MUSEUM.md "ALL THE TEMPESTS":
T3K and T4K stations, their films, the dome to VLM-2 at T3K's, the Vita's plinth, the T3K room gone); then more iPad ideas (the phone QR, its Back menu, ...; carried with Y and its R3 views done,
the owner to try them: MUSEUM.md "THE INVENTORY"; the Vita for TxK in the same Y cycle done, to try: "THE VITA"); the T2K screens' deeper problems (then their colours: MUSEUM.md "TRUE COLOURS, TRIED AND UNDONE").
Done 2026-12-17: the Tempest Zone crash (MUSEUM.md "THE ZONE'S CRASH"; owner: "looks good now"); Revolution's
gameplay glow and its sound left at 0 (MUSEUM.md "REVOLUTION'S GLOWING GAMEPLAY", "THE LEVEL LEFT AT 0").

### The spikes (each a stand: a .bat at the top + a *_stand.gd; NONE HAS A PLACE IN A ROOM YET)
    1  the shared link (src/exhibit_link.h, exhibit.gd)                    done
    2  the VLM in depth         vlm_depth.bat   vlm_stack.gd               works; music on the PC
    3  Neon as a cloud          neon_cloud.bat  neon_cloud.gd              "a solid spot, tweak later" (owner)
    4  the iPad                 ipad.bat        ipad.gd, qr.gd             home screen, 9 games, sound, phone QR,
                                                                           pick up / carry / put away
    5  a VR game in the room    vr.bat          src/vrexhibit              Goat Up VR's tower, drawn over the room
    6  the holodeck             holodeck.bat    takeover_stand.gd          Minotaur Rescue VR fills the view
    7  the haunted cabinet      holodeck.bat    takeover_stand.gd          Polybius: 2D on the cabinet, a warp in
The owner has played the VR tower ("very cool"), the holodeck and the cabinet (2D, the warp: "awesome"). Not yet with
a real pad: vlm_depth, neon_cloud, ipad.

The museum runs in parts (2026-12-16): only the visitor's part - the hall, the second room, the bedroom, the
Tempest Zone - has its games, films and sound on (MUSEUM.md "THE MUSEUM IN PARTS").

### Next (the build)
1. The Tempest Zone (room4.gd, blocked out): the owner's walk; the logo film (retaken: Remaster 21:9, ~10 s) - its loop seam,
   T2K's title too fast in our emulator (MUSEUM.md); the tunes
   by ear (rmodtracker vs the Jaguar's synth); particle trails; models (crt_tv, jaguar). Then T3K / TxK, Defender 2000
   (their links work), VLM-2 flat on a big screen.
2. Each spike into a room: the iPad on its table with the QR display (the iOS room: "literally just an iPad on a
   table"), the Goat Up tower (in the drum, 2026-12-17), the holodeck (blocked out: Rescue, Gridrunner VR, TxK VR), the arcade (the owner's seven cabinet models, Akka Arrh's repainted; Akka Arrh, I, Robot, Polybius playing on their screens, Plazma Pong (Defender 2000's hidden game, d2k --plazma-pong) on the Pong cabinet; attract films with sound: tools/museum/film_arcade.py).
3. The Vita in the hands for TxK - done 2026-12-17 (vita.gd; on the round table by the Jaguar): the owner's pad to try.
4. More than one big wall: main.gd is still written round one wall and one lawn.

### Waiting on the owner
- The pad: the bedroom's disk box (take / put back), the three mouse-built disks (Super Gridrunner, Trip-A-Tron,
  Colourspace), menus in the Panopticon and on the lawn, the lawn's sleep / wake with a paused game, a real pad
  plugged in while a linked program runs (the ignore hint is untested with one).
- Calls: the lawn's recording (which ships: Alta Hill's 1922 Edison, or the Folk Dance Band's HMV - rights differ by
  country, MUSEUM.md "Spike 2"); the VLM in depth's knobs (two depths, edges, size, a wake for the 8 effects without
  feedback); Neon's (is this the thing or the flat-in-a-dome fallback; camera shapes; trails; the layer sheets).
- Real film recordings (`record.bat`, title screen to title screen): every film now is a 30 s scripted placeholder.

### Open in the spikes (each one's MUSEUM.md entry has more)
- Polybius: stepping inside is BY HAND (R3 / T) - play is not yet told from the menus (untried: our xinput1_4.dll
  noting rumble calls; reading the picture). Its VR version (--vr) waits for a real headset; its head's pitch in play
  is untuned.
- Sound from the exhibit, not the PC: Goat Up, Polybius, Minotaur Rescue, live retro8 games (loudness by distance, no
  direction); the iPad's already comes from the device. The tick's volume in the seven newly linked programs.
- Goat Up: the picture is a frame behind the head (the head each picture was drawn for comes with it, unused); why
  the tower's height ignores the head's is not known.
- Minotaur Rescue: play itself not seen in scripted runs; the visitor's look as the head not tried.
- The iPad: Caverns of Minos, Five A Day, Super Ox Wars not run; the phone page not opened from a phone; Back menu
  (--launcher-menu) and scores not wired.
- Neon: the layer sheets show as squares (a stand-in picture); 34-100 fps at 4K from Neon's eye.
- No smoke check covers any stand (they need a window).
- Steam games (Minotaur Arcade, Polybius): ASK THE OWNER before starting one on their screen; Steam must be running;
  the museum's copies are made by tools/vrexhibit/prepare.py [polybius] into Museum\vr (git-ignored, never shipped).
- Ports: 47802 the Labyrinth, 47810+ the wall's versions, 47860-47875 the iPad, 47905 Goat Up, 47906 Rescue, 47907
  Polybius (47984-48010 are Sunshine's on this PC).

### Small things open
Colourspace's disk label; panel years that are guesses (the Atari / Matrix wall versions, the demos); the two
Psychedelia smoke pictures to bless; C64\psychedelia-c64.prg into res/gamefiles.tsv; placing the VIC-20 / C64 /
Vita / iPad models; the panels' click (controls, instructions, history); the Panopticon's faces show Batalyx's
bottom rows, and leaving it loses the game; the screens are not solid; Label3D in Godot's default font; the museum
finds Cippy and the artwork by repo paths (a release needs them packed); res/credits.txt owes Godot and the lawn's
recording when the museum ships. Gridrunner C64 native takes ~7 ms a frame on its title (a museum frame late ~40% of
the time; the same in retro8 alone).

### Not yet
VR (the museum in a headset); shared memory / in-process hosting instead of TCP; a sharper CRT picture on the wall
(a shared GPU texture, or the shaders in Godot); walls solid everywhere.

## The collection (nearly finished)
Everything is in: every 8-bit game native (emulated original + native port), the five collections folded in (Atari,
Minotaur, Gridrunner, Lightsynth, Tempest), the Steam tiles, Deflex / Hover Bovver 2, the launcher's grid / mosaic /
list views with shelves, favourites, filter + sort, the credits page, the game files folder + bring-your-own tool,
DualSense, master volume, the smoke run and the shared kit. NOTES.md has a section for each.

THE NAME (owner 2026-12-17): THE LLAMASOFT MUSEUM - the launcher is its Collection, the 3D walk its museum; two
editions ship (the Collection alone; the Collection + the museum). Pad feel: good unless the owner says otherwise.

### Next
1. Packaging (NOTES.md "Packaging"). Done 2026-12-17: the name in the programs (src/collection.h:
   LlamasoftMuseum.exe), the art (tools/steam_art.py: our llama on dark orange with scanlines - Steam tiles, flag,
   res/collection.ico), tools/package_collection.ps1 -Edition collection -> C:\JohnGames\LlamasoftMuseumCollection
   (1.3 GB; the game files once each in library\, Game Files\ empty for additions; every kind of program checked
   from it). NEXT: the
   owner's Deck test of that folder; the museum edition (Godot export of src/museum into build\museum\museum.exe +
   its paths - Cippy, the artwork, the game files in library\ - packed); the release's licences\ (still Gridrunner's notices); github_art.py,
   more_art.py; then (owner's word) the first push.
2. A launcher that checks for updates and updates itself.
3. The owner's art call: the flag / tiles (art\steam\flag_1600x1000.png) - a start to build on.

### Small things open
- Master volume misses Trip-A-Tron / Colourspace ST and Gridrunner++ (their originals' change first) and the Steam
  games.
- Minotaur: high scores + achievements in the launcher (to check: listed as to do 2026-12-11).
- The game files folder: files inside zips. Lightsynth: Colourspace ST's blank starting presets.
- Hellgate C64's zip: "Hellgate_T" not checked (we use "Hellgate"). Catalogue dates still in doubt (NOTES.md "The
  catalogue"). Mama Llama's and Metagalactic Llamas' cover scans are small. Moose Life's mosaic icon (a cover crop
  until it is installed here).
- The shared kit, when worth it: D2K's menu (an older copy of src/menu) onto the shared one; llamatron's crt has
  per-game looks the shared crt lacks.
- A clean machine's Neon build: tools/lightsynth/get_neon_sdk.sh (fetches + builds ReXGlue: never run - ask first).

### Later
- High scores for all / most games. Deck testing once the build is cleaner.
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
  game"); save import from the older collections; a flash warning (for now).
