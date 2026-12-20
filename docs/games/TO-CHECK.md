# The games' text - everything marked "To check"

Made by `python -I tools/games_text.py tocheck`. Settle a point in its game's file, then run this again.

## Deflex V (deflex_v.md)
- The "V" of the title: nothing found on what it stands for (VIC, or a fifth version).
- The exact relation to the 1979 PET Deflex (Wikipedia mentions it; no copy seen here).
- Which bat is which in words: the left-hand buttons type the game's N key, which places a "/" under the ball; the
  ball flips it at once, so what stays on the screen is a "\". The text above says only "left-hand" / "right-hand".
- Keyboard: retro8 passes the PC keyboard to the machine, so the keys listed are the VIC-20 game's own. The README
  asks for "our keyboard"; there is no separate keyboard mapping in the code.

## 3D Labyrinth (3d_labyrinth.md)
- The year: 1982 is Wikipedia's (its list of maze video games and Jeff Minter's games list); the program itself
  gives no year.
- "Llamasoft: The Jeff Minter Story" includes a ZX81 game called "3D 3D" and lists it first of all. Whether 3D
  Labyrinth is that game rewritten for the VIC-20 is not confirmed.
- Whether left / right turn on the spot or step sideways: the game says only "LEFT, RGHT"; not tried here.
- "About three seconds" is from our measurement (210 frames to draw a step, 166 a turn); the frame rate it was
  measured at should be confirmed.
- Keyboard: the keys listed are the VIC-20 game's own (retro8 passes the PC keyboard to the machine).

## Abductor (abductor.md)
- The rules above are read from our disassembly and notes, not from an inlay: how the twin ship is earned, how many
  lives there are, and how a wave ends still need a source or a play-through.
- The year: the game's title says 1982; the tape inlay scanned at Everygamegoing says "(C) JEFF MINTER 1983".
- Whether {START} does anything on the title (the notes say only that the game starts on fire).
- "Written in the same year as Gridrunner" is from the two games' own dates; the order within 1982 follows The Jeff
  Minter Story's list and is not otherwise confirmed.

## Andes Attack (andes_attack.md)
- Why Defenda became Andes Attack, and when: no source found. The order (Defenda first) is from the repo's notes,
  which compare the two programs.
- Whether Andes Attack keeps Defenda's skill level (F1) and smart bomb (F7): the pad's {X} and {Y} / {RB} are set up
  for Defenda only in the code. The two programs are 98 % the same, so the keys may be there.
- {START} in Andes Attack sends F1; what that does on its title was not tried.
- The Halcyon Days statements (written during an illness, Llamasoft set up to sell it, Aggressor in the US) come
  from a summary of the interview, not a first-hand reading: wording to confirm before any quotation is made.
- Wikipedia gives "Aggressor" both as Andes Attack's US title and among Bomb Buenos Aires's other names.
- How smart bombs are counted and what exactly they destroy in Defenda: one test in the notes (a lander gone, 150
  points).
- "Faster the longer the stick is held": the disassembly notes a speed set by stick right / left; the feel was not
  tried.

## Blitzkrieg (blitzkrieg.md)
- The order and reason of the names (Bomb Buenos Aires, Blitzkrieg, Bomber, City Bomb): the catalogue cites Spectrum
  Computing's entry 972, which refused to be read for this draft. No source was found for why it was renamed.
- Wikipedia also gives "Aggressor" as a name for this game and an Atari ST version of 1988; another page of the
  same article gives Aggressor as the US name of Andes Attack. Not resolved.
- The spelling: the tape says BLITZKREIG; the launcher and this file use Blitzkrieg.
- Where the owner's download came from (NOTES.md says only "the owner's download of 2026-12-13").
- Keyboard: the keys listed are the VIC-20 game's own (retro8 passes the PC keyboard to the machine).

## Gridrunner (gridrunner.md)
- The Atari 8-bit year: the catalogue has 1983 citing Wikipedia; Wikipedia's Jeff Minter list, as read for this
  draft, gives the Atari version as 1982. Who wrote the Atari version was not found.
- "A week" (Wikipedia) against "under two weeks" (mwenge's study): the plaque says "reportedly in about a week".
- The number of levels: Wikipedia says twenty waves; mwenge's study says the title's level select runs from 1 to 32
  and that the VIC-20 level tables have 20 entries.
- The level select on the title: no pad button for it was found in the code read; how it is reached with a pad
  needs checking.
- The description of pods and zappers above is from Wikipedia and the disassembly's routine names, kept general.
  A play-through or the inlay should confirm how pods form and what they do.
- {START}: the code gives F1 (Commodore) and the START key (Atari); what each does on these titles was not tried.
- Jeff Minter's own "History of Llamasoft" would be the better source for the week and the HES deal; it could not
  be reached for this draft.

## Ratman (ratman.md)
- Jeff Minter's own words on Ratman: an interview in "Halcyon Days" has him naming Ratman and Rox 64 among games he
  is embarrassed by; the exact wording was not read at first hand and is not quoted here.
- The Nintendo Life quotation is taken from Wikipedia's article, not from the review itself.
- Wikipedia and The Jeff Minter Story spell it "Rat Man" / "Ratman"; the game's own title screen was not checked for
  the spacing (the launcher uses RATMAN).
- Keyboard: the keys listed are the VIC-20 game's own (retro8 passes the PC keyboard to the machine).

## Rox III / Rox 64 (rox_iii.md)
- Rox III's year: Wikipedia only (the launcher once said 1983). NOTES.md lists it as still in doubt.
- Rox 64's year: gamescrobbler.com only; not read again for this draft.
- Why "III": no earlier Rox was found. The Jeff Minter Story's list has a "Rox" between Andes Attack and Attack of
  the Mutant Camels, which the repo's notes take to be Rox 64.
- Rox III's rules beyond the keys (what ends the game, its "secret bonus" and "Deltoid attack danger" messages) were
  read from the listing's text only, not played.
- Jeff Minter on Rox 64: the "Halcyon Days" interview has him naming it with Ratman as an embarrassment; the wording
  was not read at first hand.
- Keyboard: the keys listed are the games' own (retro8 passes the PC keyboard to the machine).

## Superdeflex (super_deflex.md)
- Publisher, price and reviews: Spectrum Computing's entry (5063: Llamasoft, 48K) is cited in the repo's notes but
  the site refused to be read for this draft.
- Lives: the listing counts lives down when Sid is lost; how many he starts with was not read.
- "One of the few Spectrum games Minter wrote himself": from the repo's notes (World of Spectrum's list of
  Llamasoft's original releases); worth confirming against his own account.
- The launcher's title is SUPERDEFLEX (one word, as the game's own screen); Wikipedia writes "Super Deflex".
- Keyboard: the keys listed are the Spectrum game's own (retro8 passes the PC keyboard to the machine).

## Attack of the Mutant Camels (amc.md)
- Minter's own account of the game's origin (the Empire Strikes Back likeness is Wikipedia's; a magazine's
  description of that game as resembling giant mechanical camels is often given as the spark, but no source was
  read for it here).
- The magazine quotations are taken from Wikipedia's article, not from the magazines.
- Who wrote the Atari 8-bit game: its title names "Yak the Hairy" (Minter); Wikipedia credits Minter for both. Not
  otherwise confirmed.
- The US names: Wikipedia's Jeff Minter list gives "Advance of the Megacamel" as another name for this game; the
  repo's notes say HES sold Matrix as "Attack of the Mutant Camels". The exact US titling needs one good source.
- "Sector" for the Commodore 64 game's stages is the disassembly's word; the game's own term was not checked.
- {START}: F1 on the Commodore 64, the START key on the Atari; what each does on these titles was not tried.

## Headbangers Heaven (headbangers_heaven.md)
- Year, publisher and the Crash review: from the catalogue's note of Spectrum Computing's entry 2263, which refused
  to be read for this draft. The review's verdict is not known here.
- The spelling "asprin" is the game's own.
- "Each bag stacked scores", and what a full stack does: read from the listing in outline, not played.
- The instructions also mention an extra headbanger (an extra attempt) and a rank at the end of a game; when they
  are given was not worked out.
- Keyboard: the keys listed are the Spectrum game's own (retro8 passes the PC keyboard to the machine).

## Hover Bovver (hover_bovver.md)
- Versions: the "original" lines were corrected after the draft - the tile offers only our own machine's
  version, and "original" is its Enhanced mode switched off (the emulated copy is not on the tile). What stays
  on with Enhanced off (pad buttons, bug fixes) should be confirmed per game.
- The year: Wikipedia gives C64 1983 and Atari 8-bit 1984; the comment in src/games8.cpp says "1984, C64".
- Aaron Liddiment as the Atari version's programmer rests on Wikipedia alone.
- The player's name and the neighbour's are not given here: the original inlay was not read.
- Whether the keyboard alone can steer (the code passes keys to the machine's keyboard; the joystick is the pad).
- Whether the Dog Loyalty / Dog Tolerance rules are the same on the Atari.

## Laser Zone (laser_zone.md)
- The electro bolt: C64-Wiki gives it to the Commodore key. No pad button for it was found in the code read, and
  the notes do not mention it. If the game has it, it wants a button.
- The story and the enemies' names (C64-Wiki, from the manual) were not checked against a manual scan.
- What an alien running along a gun's lane does when it gets to the gun, and what the diagonal shot is best used
  for: the disassembly shows the movement only. A play-through or the manual should settle it.
- No contemporary review of the Commodore versions was found for this draft.
- The second pad for co-operative play is noted as "not tested here".
- VIC-20 pause is the CTRL key in the original; on the pad it is left to our menu.
- {START} sends F1: on the Commodore 64 title that steps the first option rather than starting. To confirm, and
  perhaps to change.
- Jeff Minter's high score printed in the manual (101,000, per C64-Wiki) - a nice detail if a scan confirms it.

## Matrix (matrix.md)
- The VIC-20 year: the catalogue has 1983 citing Wikipedia; Wikipedia's Jeff Minter list, as read for this draft,
  gives the VIC-20 Matrix as 1982 (and Atari 8-bit and C64 as 1983). The Centre for Computing History's VIC-20
  tape is dated 1983.
- Which machine came first: Wikipedia's Gridrunner article is reported as saying the C64; other records list the
  VIC-20. Not settled.
- The US release: publisher (the repo's notes say HES) and whether the VIC-20, the C64 or both carried the Mutant
  Camels name.
- How the game plays in detail - the camels, the deflexor, any other new enemy, the number of levels - is taken from
  routine names in the disassembly ("camels + laser zaps", "deflexor"). The manual or a play-through should replace
  the sketch above.
- The notes record the owner's remark that Jeff Minter called the C16 Matrix the best version in an old newsletter:
  which issue of the Llamasoft newsletter, and his words.
- An Atari 8-bit Matrix exists (HES, a translation by G. Lenard, on the coverdisc); as another hand's conversion it
  is not in the collection.
- The disassembly lists "cheat keys" in the main loop: what they are, and whether they should be mentioned.
- {START} sends F1: what it does on each title was not tried.

## Metagalactic Llamas Battle at the Edge of Time (metagalactic_llamas.md)
- Versions: the "original" lines were corrected after the draft - the tile offers only our own machine's
  version, and "original" is its Enhanced mode switched off (the emulated copy is not on the tile). What stays
  on with Enhanced off (pad buttons, bug fixes) should be confirmed per game.
- That up / down on the stick move the force field and left / right the llama: taken from the 1984 review's
  description, not read from the code.
- The number of levels: the Personal Computer News review speaks of 32 skill levels and of 99 levels.
- "Aaron Liddiment and Jeff Minter" for the C64 version: from the comment in src/games8.cpp; its source is not
  named there.
- The C64 year (1984) rests on Wikipedia's list; mwenge's README dates the VIC-20 game 1984, its own title screen
  says "(C) 1983 LLAMASOFT".
- Whether the keyboard alone can play (the joystick is the pad).

## Traxx (traxx.md)
- The arcade game Traxx follows: it is commonly described as an Amidar or Painter type; a library article found in
  a search calls it "a Painter clone". No source was read at first hand, so the text above names none.
- The ZX Spectrum Traxx (Wikipedia's list): who wrote it and who published it.
- "81 skill levels" is the Centre for Computing History's record of the tape; in the game it is nine settings of
  pursuers by nine of speed.
- What {START} does: it sends F1, which on the options screen is the number of pursuers.
- "One of the less familiar ... one of the more thoughtful" in the plaque is the writer's judgement, for the owner to
  keep or cut.
- A corner bonus exists in the code ("corner bonus checks" in the notes); its rule was not worked out.

## Ancipital (ancipital.md)
- Versions: the "original" lines were corrected after the draft - the tile offers only our own machine's
  version, and "original" is its Enhanced mode switched off (the emulated copy is not on the tile). What stays
  on with Enhanced off (pad buttons, bug fixes) should be confirmed per game.
- "Any other contact with a wall costs a life": read from the decode sheet's note on sprite-to-background
  collisions; worth a check in play.
- What clears a room, in general terms: the decode sheet gives door hit counts, colour locks and the timer, not the
  rules the manual would give. The original manual (mwenge's src/OriginalGameManual.md) could not be fetched.
- The Personal Computer Games remark is paraphrased from a search result's excerpt; the page itself was not read.
- That the creature appears in Sheep in Space: from a search result's summary of Retro Gamer's "The making of
  Ancipital", not read in full. The same article is said to note that the map's solid walls form a llama.
- The meaning of the word "ancipital" is not given here: no source was read for it.
- Whether the keyboard alone can play (the joystick is the pad).

## Hellgate (hellgate.md)
- Versions: the "original" lines were corrected after the draft - the tile offers only our own machine's
  version, and "original" is its Enhanced mode switched off (the emulated copy is not on the tile). What stays
  on with Enhanced off (pad buttons, bug fixes) should be confirmed per game.
- The manual read is the Commodore 64's. Whether the VIC-20 game has the same options page (F1 level, F3 players),
  the same twenty levels and the same goat bonus was not checked.
- F3 (one or two players) has no pad button in the code; whether that is wanted.
- Whether the keyboard alone can play (the joystick is the pad).
- The release order of the two versions within 1984.

## Psychedelia (psychedelia.md)
- The default buttons above are from docs/lightsynth/LIGHTSYNTH.md's layout; all but the sticks, d-pad and Back can
  be rebound, and the launcher's older history card describes A and Y differently for Colourspace. Worth one look
  with a pad.
- {LT} "next preset bank" on Psychedelia: the notes give the bank key for Colourspace (Caps); what it does on the C64
  is not stated.
- Machines of the original release: Wikipedia's two articles list VIC-20, C16, ZX Spectrum, MSX and Amstrad CPC
  between them; which appeared in 1984 itself was not confirmed.
- The magazine of the type-in listing (Wikipedia: Popular Computing, December 1984 - probably Popular Computing
  Weekly) and its date against the commercial release.
- Whether the museum's wall should be mentioned here once the museum's text is settled.

## Revenge of the Mutant Camels (rmc.md)
- Versions: the "original" lines were corrected after the draft - the tile offers only our own machine's
  version, and "original" is its Enhanced mode switched off (the emulated copy is not on the tile). What stays
  on with Enhanced off (pad buttons, bug fixes) should be confirmed per game.
- Up on the stick as the jump: the game has a jump (NOTES.md measures it), but its stick direction was not read
  from the code.
- What {START} (F1) does in this game, if anything; whether fire alone starts it.
- Whether our file is a clean original: the copy in Llamasoft's 1996 set differs from ours by a "legal copy made by
  Dr Byte and KBR" message, and NOTES.md does not say where ours came from.
- Wikipedia's notes that the C64 theme is James Lisney's arrangement of Luigini's "Ballet egyptien" and that this
  was the first UK program on the TURBO fast loader are marked there as needing citations: left out above.
- Wikipedia says Jeff Minter fixed a collision bug in the C64 game in 2021; whether that fix is in our file or in
  our bug fixes is not recorded.
- The exact wording of the ending message.

## Sheep in Space (sheep_in_space.md)
- Versions: the "original" lines were corrected after the draft - the tile offers only our own machine's
  version, and "original" is its Enhanced mode switched off (the emulated copy is not on the tile). What stays
  on with Enhanced off (pad buttons, bug fixes) should be confirmed per game.
- How landing and grazing are done on the stick (the manual was not read; only its scans are linked from mwenge's
  README).
- The 48 levels and the two-player mode: from Wikipedia, whose article is marked as needing more citations.
- What exactly happens when the planet buster is fully charged.
- Whether the keyboard alone can play (the joystick is the pad).

## Batalyx (batalyx.md)
- Versions: the "original" lines were corrected after the draft - the tile offers only our own machine's
  version, and "original" is its Enhanced mode switched off (the emulated copy is not on the tile). What stays
  on with Enhanced off (pad buttons, bug fixes) should be confirmed per game.
- Plaque and About count "five games and a light synthesizer"; the manual counts six sub-games. Both are meant.
- "Iridis Alpha takes up the story from there": from the opening of Iridis Alpha's manual (Zzyax-Prime after the
  activation of Iridis Base).
- No review or score is quoted: none was read.
- Whether the game was sold on tape as well as disk (the manual read gives the disk's loading instructions).
- Whether the keyboard alone can play (the joystick is the pad).

## Colourspace (colourspace.md)
- The default buttons are from docs/lightsynth/LIGHTSYNTH.md and the package's readme; the launcher's older history
  card says "A strobes while held, Y changes the screen mode". Worth one look with a pad.
- The publisher and country of the 1985 release: our disk is Antic's (American) edition; whether Llamasoft sold its
  own edition in Britain first was not confirmed.
- "Two dozen lightforms" (the program has 24, by the notes) against the manual's "16 user-definable lightforms".
- The museum's use of it (a film on the bend's wall) may change with the overhaul.

## Mama Llama (mama_llama.md)
- Versions: the "original" lines were corrected after the draft - the tile offers only our own machine's
  version, and "original" is its Enhanced mode switched off (the emulated copy is not on the tile). What stays
  on with Enhanced off (pad buttons, bug fixes) should be confirmed per game.
- "Reviewers and players of 1985 found it hard to fathom": the diary's burnt review is the only primary source read;
  the Zzap!64 review itself (issue 1, May 1985) was not read and no score is given.
- A search summary of Wikipedia's Zzap!64 article says Jeff Minter left the magazine over that review: not confirmed,
  left out.
- "The fullest set of player's options of any Llamasoft game of its time" is the writer's comparison, not a sourced
  claim: keep or cut.
- The file's origin: "Mama_Llama" in the owner's zip; the same game as the copy in Llamasoft's 1996 set (packed
  differently). No crack text is recorded, but NOTES.md does not say it was checked.
- Whether the keyboard alone can play the waves (the joystick is the pad).

## Syncro (syncro.md)
- Versions: the "original" lines were corrected after the draft - the tile offers only our own machine's
  version, and "original" is its Enhanced mode switched off (the emulated copy is not on the tile). What stays
  on with Enhanced off (pad buttons, bug fixes) should be confirmed per game.
- How the stick and fire work the belts (which direction picks a belt, which changes its speed): not read from the
  code.
- The year. The catalogue has 1985 (from Batalyx's date). Jeff Minter, writing in Batalyx's manual in 1985, says
  Syncro was published "last year" - which points to 1984. The issue of Commodore Horizons was not found.
- Whether "Syncro 9" is the magazine's game as printed or a later version of it.
- The MobyGames description was read through a search result's excerpt (the page refused a direct fetch).
- The plaque's "This copy is Llamasoft's own" means the 1996 set; reword if unclear.

## Syncro II (syncro_ii.md)
- Versions: the "original" lines were corrected after the draft - the tile offers only our own machine's
  version, and "original" is its Enhanced mode switched off (the emulated copy is not on the tile). What stays
  on with Enhanced off (pad buttons, bug fixes) should be confirmed per game.
- The rules above are those of Batalyx's Syncro II (its manual and docs/howto/batalyx.md). NOTES.md confirms the
  demo shares the cursor code; that every rule (the dark halted sphere, the time it stays, invisible squares) is
  the same in the demo was not checked.
- How many rounds and levels the demo has, and what the skill level changes.
- Whether this program was released before Batalyx, or made from it. The catalogue's 1985 is Batalyx's year.
- "Glow instead of strobe" and "gliding spheres" are recorded for Batalyx only; say so on the page or drop the line.
- Whether the keyboard alone can play (the joystick is the pad).

## Colourspace ST (colourspace_st.md)
- {X} and {LT}: the package's readme says "X extra symmetry ... LT the picture on / off"; the code notes name only
  the ST keys they press (W and [). Worth one look with a pad.
- Whether the 1986 release and the 1991 shareware disk are the same version of the program.
- "Six symmetries, eight pattern shapes, nine palettes" (the launcher's history card) - not checked against the
  readme's key list.
- Whether the registered manual (the printed one the readme promises) survives anywhere; we have only the readme.

## Iridis Alpha (iridis_alpha.md)
- Versions: the "original" lines were corrected after the draft - the tile offers only our own machine's
  version, and "original" is its Enhanced mode switched off (the emulated copy is not on the tile). What stays
  on with Enhanced off (pad buttons, bug fixes) should be confirmed per game.
- Hewson Consultants as publisher: from C64-Wiki and one other web page; the launcher's maker line says only
  LLAMASOFT.
- That the diary was printed in Zzap!64 as it was written, and Zzap!64's review score (C64-Wiki lists 95%, with an
  issue number that does not match its own link): neither was confirmed from the magazine, so neither is stated.
- C64-Wiki mentions a second pause mode, DNA, reached from Made in France: not checked in our versions, and it has
  no pad button.
- "The most elaborate of Jeff Minter's 8-bit games" is the writer's judgement: keep or cut.
- The bonus phase is described in docs/howto (a pinball-like descent, eight wall hits end it); how the phase is won
  was not written up.
- Whether the keyboard alone can play (the joystick is the pad).

## Taurus / Torus (torus.md)
- Versions: the "original" lines were corrected after the draft - the tile offers only our own machine's
  version, and "original" is its Enhanced mode switched off (the emulated copy is not on the tile). What stays
  on with Enhanced off (pad buttons, bug fixes) should be confirmed per game.
- The year 1986 is taken from the demos' own reference to Iridis Alpha; no release date for either is recorded.
- "That June's issue of Byte" is assumed to be June 1986; the magazine was not looked up.
- What the oscillators change, in musical or visual terms, is not described: the code was not read for it.
- Compunet as the way these two were passed on: mwenge says it of the Iridis Alpha demos as a group, not of these two
  by name.
- The plaque's "the fractal sound structure he was trying out for it" follows the demo's own words ("from Iridis");
  how the sound is used in Iridis Alpha itself was not checked.

## Return of the Mutant Camels (romc.md)
- Versions: the "original" lines were corrected after the draft - the tile offers only our own machine's
  version, and "original" is its Enhanced mode switched off (the emulated copy is not on the tile). What stays
  on with Enhanced off (pad buttons, bug fixes) should be confirmed per game.
- How the game plays in any detail (what the stick does besides walking, how a wave is won, how many waves there
  are): only its on-screen text and NOTES.md were read. One web listing speaks of 100 levels: not confirmed.
- The price (GBP 2.99) and "Zzap! #30" are from NOTES.md, which does not name its source. A web page gives Zzap!64's
  score as 90% (issue 10/1987): not confirmed from the magazine.
- The title's music credit: NOTES.md has "MUSIC TRAD. PERUVIAN, ARR. BY BEM", mwenge's listing "ARR. BY BEN".
- "Published not by Llamasoft": the launcher's maker line is "LLAMASOFT - MASTERTRONIC".
- "The last of the Mutant Camels games on the Commodore 64" assumes no later C64 camel game; "Mutant Camels '89" is
  named in NOTES.md without a machine.
- Whether the keyboard alone can play (the joystick is the pad; this game reads no keys at all).

## Voidrunner (voidrunner.md)
- Versions: the "original" lines were corrected after the draft - the tile offers only our own machine's
  version, and "original" is its Enhanced mode switched off (the emulated copy is not on the tile). What stays
  on with Enhanced off (pad buttons, bug fixes) should be confirmed per game.
- The description of the formations, the enemies, the zapper and the camels and goats comes from Mastertronic's
  instructions for the ZX Spectrum version; that the C16 and C64 games match in every point was not checked. The same
  sheet gives thirty waves, the first sixteen selectable at the start, and five lives rising to nine: not stated
  above for that reason.
- How a starting wave is chosen on the C16 / C64 title, and whether {START} (F1) does anything there.
- "Among Jeff Minter's last 8-bit games" follows a retrospective blog post; "written for the Commodore 16" first is
  mwenge's reading (and the comment in src/games8.cpp: "the original the C64 one converts").
- A search result says Computer Gamer gave the C16 version a gold medal: not read, not stated.
- Where the C64 tape image came from is not recorded in the notes read.
- Whether the keyboard alone can play (the joystick is the pad).

## Andes Attack (andes_attack_st.md)
- The year. The catalogue's 1988 is the launcher's earlier, unchecked year; Atarimania lists the ST game as 1989
  and its magazine reviews date from February - May 1989.
- The default buttons: res/atari/README.txt and the out-of-the-box layout in src/atari/remap.cpp put thrust on {LT}
  (and {A}) and fire on {RT}; the how-to-play page in src/atari/games.cpp says {RT} thrust and {A} fire. The list
  above follows README.txt and remap.cpp - to confirm on a pad.
- Whether Minter's essay on the reviews can be read from this collection's launcher (it was on X in the Atari
  release's own start screen).
- How many smart bombs a game starts with.
- "Zzyaxian" is spelt as on our how-to-play page; Llamatron's article spells its invaders "Zyaxxians".

## Trip-A-Tron (trip_a_tron.md)
- From the launcher's history card, with no source found: "two disks and a 145-page manual in an A5 binder"; the
  advert's wording ("not a sound to light program", an "interactive link between the ST and their imaginations");
  "It became shareware in 1992"; KML "of 120 commands" (the notes count 114 in the program). Wikipedia says only that
  it was released as shareware and that registering brought a ring-bound manual.
- Release year: 1988 by Wikipedia's Trip-a-Tron article and our catalogue; Wikipedia's Psychedelia article says 1987.
- "the manual on F1" in the history card: from the older Llamasoft on the ST build; not confirmed for this program.
- {X} "stops the patterns" (package readme) - the code notes say only that X presses Space.
- What KML stands for (Wikipedia: "supposedly 'Keyboard Macro Language'").

## Super Gridrunner (super_gridrunner.md)
- The dates. The catalogue has 1989 for both; the ST's is the launcher's earlier, unchecked year. Wikipedia's list
  of Minter's games says Amiga 1989, Atari ST 1991, and its Gridrunner article says "1991 for the Atari ST". The
  catalogue notes a boxed ST release still to be checked.
- Whether Super Gridrunner was the game sent to those who registered Llamatron (Wikipedia: registering "earned a
  second Llamasoft game"), or only shared its disk.
- What the power-ups are and how they are collected (not found in our notes).
- The nosecone is called "the drone" in one place in our notes; the game's own word should be used.

## Defender II (defender_2.md)
- The default buttons (thrust on {LT} and {A}, fire on {RT}): as for Andes Attack, res/atari/README.txt and
  remap.cpp agree, the how-to-play page in games.cpp differs.
- Whether the crack's trainer options can be reached from this collection's launcher.
- The sector code words are in docs/atari/ATARI.md; whether to print them on the codex page is the owner's call.
- The rules given under "How to play" for humanoids and mutants are Defender's as generally described (Wikipedia,
  Defender 2000); not checked against this program.
- The Amiga version (Wikipedia: Amiga / Atari ST, 1990) is not in this collection.

## Photon Storm (photon_storm.md)
- A search result reports that Minter, asked by ST Format in 1992 for the worst game he had written, answered
  "Photon Storm". The original page was not read; do not quote it until it is found.
- ST Format's 51% and the Oids comparison come from Atarimania's listing and a review seen as a search result.
- Whether the manual can be read from this collection's launcher.
- The Amiga version (Wikipedia: Amiga / Atari ST, 1990) is not in this collection.

## Llamatron: 2112 (llamatron.md)
- Wikipedia's Llamatron article lists the Amiga version in 1991 too, while quoting Minter in March 1992 that the
  Amiga release was "just out". Only the ST version is here.
- The second game sent to those who registered: not named in the sources read.
- "His best-known ST game" in the Summary is the writer's judgement - keep, reword or source.
- Which enemies cannot be killed, and the exact rule that ends a wave: from general knowledge of the game, not
  checked in our notes.

## Revenge of the Mutant Camels (rmc_st.md)
- The year. The catalogue has 1991 (Wikipedia's list of Minter's games: Amiga / Atari ST 1991, PC 1994; the game's
  credits: "created autumn 1991"); Wikipedia's article on the game says the ST, Amiga and PC versions were released
  as shareware in 1992.
- What exactly rides on what: Wikipedia has the goat mounting the crouching camel; not checked in play.
- How the wave ends and what the bonus screen counts: not in the sources read.
- Whether Yak's notes can be read from this collection's launcher.
- An earlier 512K ST build exists (REVENGE.TOS, on a D-Bug crack disk); the launcher lists only the 1 MB STE and TT
  builds.

## Hardcore (hardcore.md)
- The year. The catalogue has 1992 (its title screen: "YAK 1992"; Wikipedia). This project's older Atari texts say
  1991 (res/atari/README.txt, the how-to-play page).
- Why it was left unfinished, and who the testers were: no source read. Minter's own notes on the disk should be
  read for the second draft - they also list the power-ups, which are not given here.
- "Sent out to testers" rests on our notes' description of the disk's text ("Yak's Hardcore notes for testers");
  the wording should be checked against that text.
- What switching the puck's intelligence changes in play.
- Whether Minter's notes can be read from this collection's launcher.

## Llamazap (llamazap.md)
- The year. The catalogue has 1993 (Atarimania; the title screen says "(c) 1993 Atari Corp."; ST Format reviewed it
  in October 1993). Wikipedia's list of Minter's games says 1995, and other reviews date from 1995.
- The publisher's name: Atarimania says Atari Corporation, distributed by Atari (UK); a contemporary ST Format
  review, seen as a search result, credits "Atarisoft".
- "Few people have ever played it" in the plaque is the writer's inference from the hardware it needed - reword
  or source. Likewise "the one later sold with the Jaguar" for the joypad (the manual calls it "a new Super Funky
  joypad"; our notes call it the Jaguar pad).
- That the Transition Levels include a Gridrunner stage: from docs/atari/README.md ("with Llamatron and Gridrunner
  turning up along the way"); only the Llamatron stages (5 and 21) are placed by our notes.
- Which special weapon each ship has, and the three ships' differences: in the manual's later pages, not
  summarised here.
- Whether the manual can be read from this collection's launcher.

## Tempest 2000 (t2k.md)
- The arcade-rules game: Wikipedia calls it "Traditional Tempest"; the launcher's card says "Tempest Classic". Which
  does the cartridge's menu say?
- "The game the Jaguar is best remembered for" is the launcher card's wording, not a sourced claim.
- Wikipedia gives a sales figure (more than 30,000 Jaguar copies by 1 April 1995); left out until its source is read.
- The spike rule at the end of a web is written from general knowledge of Tempest, not from a file here.
- The jump needing its power-up: from Wikipedia's list of power-ups, not checked in play.

## Virtual Light Machine (vlm.md)
- Year: the catalogue has 1995 (the Jaguar CD's release, Wikipedia's Atari Jaguar CD article); Wikipedia's Jeff
  Minter list gives the VLM as "Atari Jaguar, 1994", and its Virtual Light Machine article says it was "developed
  ... in 1990" (the VLM-0 prototype, presumably).
- Who wrote the sound analysis: the code notes call the DSP's FFT "Ian's FFT" (ians.s). The person's full name and
  credit were not confirmed.
- Whether VirtualLightMachine.jag is to be shipped: the Lightsynth Collection's own release includes it;
  tools/gamefiles.py here classes it as bring-your-own firmware ("the Jaguar CD's VLM (Atari's)").
- The keyboard's Space key (listed among the keys in the notes; its action is not stated there).
- Bank 9 being dark: a fault of our build or true of the real machine - unknown, by the notes.
- "81 effects" against the hidden tenth bank (90 in the program).

## Defender 2000 (defender_2000.md)
- The date. The catalogue has 14 February 1996 (Wikipedia: North America); Wikipedia's list of Minter's games gives
  1995, and GamePro named it "Best Jaguar Game of 1995".
- "His last game for Atari" in the plaque: Wikipedia says he left Atari after completing it in December 1995; that
  nothing later was written for Atari Corporation is the writer's reading. (Llamasoft's Tempest 4000, Akka Arrh and
  I, Robot were published by the later Atari.)
- Whether the lightning laser is in Plus only, or in Plus and 2000 (our menu calls the button "Lightning laser
  (Plus)"; Wikipedia lists it among 2000's power-ups).
- "Catch a falling human and set him down" is Defender's rule as generally known; not checked in this program.
- Metropolis Digital made the graphics and the humans were motion-captured (Wikipedia) - left out of About for
  length; add if wanted.
- Two faults the owner noted in November 2026 (flickering humanoids in 2000 mode, a black square in Classic and
  Plus): whether they are fixed should be confirmed before the text says the picture is right.

## Tempest 3000 (t3k.md)
- Publisher: the launcher's tile says "LLAMASOFT - VM LABS"; Wikipedia names Hasbro Interactive as publisher. Which
  goes on the page?
- "Jeff Minter worked at VM Labs" and VLM-2 on the Nuon: from general knowledge and this launcher's VLM-2 tile
  ("LLAMASOFT - VM LABS"), not from a page read for this draft.
- Wikipedia gives "over 256" webs (the later ones generated) and "over 20,000 copies sold by 2003" (GameState
  magazine); both left out until checked.
- Wikipedia says the bonus round skips two webs; not checked in play.
- The Q key ("the L button") has no pad button named beside it on the launcher's card.
- A limited re-release by Songbird Productions (7 May 2024) is on Wikipedia; left out as unchecked.

## VLM-2 (vlm2.md)
- Year: 2000 is the Nuon's (Wikipedia; the catalogue's source). The DVD-N501 itself and its 152-effect firmware are
  later than the first players; its date was not confirmed.
- "Long out of reach": the Lightsynth Collection's README says a dump "has only just been recovered" by MoparStephen;
  no date or independent source for that was found.
- Which players allowed the joystick: Wikipedia says the interactive mode is "only available on Nuon players with
  attached joysticks".
- The effect count on the N501: 152 by our notes, "about 150" by Wikipedia.
- Credit wording for MoparStephen in res/credits.txt should match this page.

## Deflex (deflex.md)
- The year. The catalogue has 2002 (Wikipedia; the program was built on 21 April 2002; Pocket PC and PC the same
  year). The launcher's code comments and the brief for this text say 2000. Llamasoft's page says only that its
  companion was written "around the turn of the century".
- Which slant each button gives ("/" on {A} / {LB} / {LT}, "\" on {X} / {RB} / {RT}) follows the owner's
  correction recorded in NOTES.md for the on-screen guides - confirm on a pad.
- The origin: Llamasoft's itch.io page says the game is based on a 1978 Commodore PET game, "Target Pong";
  Wikipedia says Minter wrote Deflex for the PET in 1979. Whether "Target Pong" was his own is not clear from
  either.
- Whether the Pocket PC version itself survives and belongs here.
- How many levels there are.

## Gridrunner++ (grpp.md)
- That Gridrunner++ was PC only. The catalogue cites Jeff's history of Gridrunner (minotaurproject.co.uk) for "too
  slow on the Pocket PC"; that page could not be fetched for this draft. Wikipedia's Jeff Minter article counts it
  among the Pocket PC games, and one search result says "released in 2002 for Mac and Windows".
- What the Arse on Fire Special Edition was and when it appeared: only its name and its secondary fire are in the
  sources read.
- What Endurance mode is in this game (for Gridrunner 2018, Steam's page says "no extra lives").
- The rules of the Sheepie Save: taken from Wikipedia's description of Gridrunner Revolution and the Enhanced
  Edition's "Sheepie Save!" announcement; not described for this game in any source read.
- {X} is "next version" in the launcher but an in-game button here: no clash, but worth a look on the codex page.
- Whether the museum's Pocket PC exhibit of this game (PLAN.md) should be mentioned.

## Hover Bovver 2: Grand Theft Flymo (hover_bovver_2.md)
- The year. The catalogue has 2002 (Wikipedia: PC, 2002; the program was built on 22 April 2002). The launcher's
  code comments and the brief for this text say 2000; Llamasoft's page says "around the turn of the century".
- A Wikipedia mirror, seen as a search result, says a PC version was published by Idigicon under its Kool Dog
  label. Not confirmed; the copy here is Llamasoft's own download.
- What the dog does when called, and how the neighbour catches you: Llamasoft's page says only that the dog helps.
  The game's readme (in the zip) should be read for the second draft.
- "Nearly twenty years after": Hover Bovver is dated 1983 (C64) in the catalogue, this game 2002.
- That the closing message ("llongyfarchiadau!") is Welsh for congratulations is the writer's knowledge, not from
  a source read.

## Neon (neon.md)
- Date: the catalogue uses 22 November 2005, the Xbox 360's North American launch. Wikipedia's Psychedelia article
  gives Neon as 2004.
- "Sometimes counted as the third Virtual Light Machine": Wikipedia's Jeff Minter page lists Neon as "also known as
  VLM-3"; its VLM article says VLM-3 was the basis of Unity, later upgraded into Neon. Jeff Minter's own account was
  not found.
- "For Microsoft" in the by-line, and Ivan Zorzin's credit: from Wikipedia's Neon article (a stub flagged for
  citations).
- "Seen by far more people than any Llamasoft program before it" is an inference from its being in every console,
  not a sourced claim; cut it if unwanted.
- The readout: the package's readme says F1 shows it, the older history card says Back; the menu has a readout
  setting. Not confirmed which key works in this build.
- Whether more than one pad can play here (the notes describe only controller 1 and the {LB} hand-over).
- The master volume note: taken from src/launcher.cpp passing --neon_audio_volume; what exactly it turns down was
  not checked.

## Space Giraffe (sg.md)
- What Acid and Nuxx are: the files here only say the game's start-up window has an "Acid-Mix" button and a "Space
  Giraffe NUXX" button. The difference between the two needs a line from someone who knows the game.
- The Steam date: Wikipedia gives both 19 and 20 March 2009; this collection's catalogue has 2009-03-19.
- The tile's year: the catalogue dates the PC version 2008 and the first release 2007 (Xbox 360).
- "On the graphics engine of Neon": Wikipedia says only that the PC version uses a reworked Neon engine.
- The number of levels is not given by any source read.

## Gridrunner Revolution (grrev.md)
- The release date. The catalogue has 29 September 2009 (Eurogamer, "out now"); Wikipedia says 25 September 2009.
  Steam: 22 February 2010.
- The number of levels: Steam's page says 100 levels across 4 difficulty levels; Wikipedia says 50 stages across
  four.
- The in-play buttons beyond the sticks (whether the ship fires by itself, how ships are changed on a pad): not
  in our notes; the game's readme should be read for the second draft.
- Which of the helper's changes the owner wants named on a codex page; the list above is everything in the notes.
- The Deck: our notes say starts under Proton are untested.
- "The light synthesiser Jeff Minter made for the Xbox 360" in the plaque: Neon is in this collection's catalogue
  as "the Xbox 360 dashboard's light synth"; its credit should match the Neon tile's text.

## Neon Rev (neon_rev.md)
- Year: the catalogue dates this tile 29 September 2009, Gridrunner Revolution's release (Eurogamer); the Lightsynth
  Collection's own documents say 2010 (the Steam release was 22 February 2010). The scenes are the game's; the mod is
  from December 2026. Which year the page should show is the owner's call.
- The by-line: who at Llamasoft made the 113 scenes is not stated in any source read.
- "Much as a pad played Neon on the Xbox 360" follows the Lightsynth README's wording; the turning and stretching is
  our mod's doing (it changes the view the game draws with), not a control the game had.
- The keyboard: only R and Esc are named in the notes; any other keys were not found.
- {A} and {X} ("Neon's own play (some scenes)"): from the menu's text; what they do in which scenes is not written
  down.
- The museum line: the film's place may change with the overhaul.

## Deflex (mino_deflex.md)
- Which way each paddle button leans the paddle, and that {START} pauses: not written down in the notes (the layout's
  paddle buttons and the pause screen are; the pause button is the house rule).
- The triggers as paddle buttons: PORTING-NOTES lists them; the first patch's table does not.
- The app's version number was not noted.
- 52 levels (the score boards' count in PORTING-NOTES): not confirmed as the game's whole length.
- The 1981 machines are Wikipedia's (its Deflex page); the PC version's year (2002) is this collection's catalogue
  entry.

## Goat Up (mino_goatup.md)
- The release date: 6 September 2011 (gingerbeardman, used by the launcher) or 17 September 2011 (Wikipedia).
- Changing the control type with {X} moves the game off the tilt control the stick drives: whether that should be
  offered at all here.
- The ZX Spectrum as its imagined machine: Wikipedia only, marked "citation needed" there.
- Where Jeff Minter named the three influences (Wikipedia cites him; the original page was not read).
- The first-run opening (PORTING-NOTES: a fresh save shows How To Play, then the game plays itself) is not described
  above.

## Minotron: 2112 (mino_minotron.md)
- The release date: 23 February 2011 (gingerbeardman, used by the launcher) or 2 March 2011 (Wikipedia).
- The number of levels: the game's story text says 99 levels and then the lair; Wikipedia says 100 with a last level
  after the boss.
- The Intellivision as its imagined machine is Wikipedia's list only; the game's own essay was not read for it.
- The modes and control styles as the menu shows them (FACTS.txt lists ADAPTIVE, RIGHT HANDED, LEFT HANDED, ASSISTED,
  SIMPLIFIED; Wikipedia lists Simplified, Normal, Assisted, Hard).
- Llamatron's year (1991) is this collection's catalogue entry.

## Minotaur Rescue (mino_rescue.md)
- Tanks! and Jets! are for two to four players at one touch screen: whether they can be played here (one pad; the
  phone as touchscreen) is not written down.
- The dates: 5 January 2011 is gingerbeardman's and Wikipedia's; the game's own files say 2010 (its copyright year,
  FACTS.txt's heading).
- "Fires that way by itself" and the rules above are Wikipedia's description of the iOS game, not checked in play
  here.
- The Metacritic 73 is as quoted by Wikipedia, not read from Metacritic.
- Whether the turn fix follows the collection's bug_fixes setting or is always on (it is on the options line).
- R3PLAY's date (the essay's show in Blackpool): not looked up.

## Five A Day (mino_fiveaday.md)
- The stage names and the boss rule are Wikipedia's, not checked in play here.
- "Time Pilot" is Wikipedia's and Pocket Gamer's; the app's internal name is "tp", which may say the same (a guess,
  not stated anywhere).
- The app's version number was not noted.
- Wikipedia gives no machine for this game in the Minotaur Project's list.

## Gridrunner (iOS) (mino_gridrunner.md)
- The release date: 17 February 2012 (gingerbeardman, used by the launcher); Wikipedia's pages say 24 March, and a
  search result says 24 February.
- Whether the ship fires by itself (no fire button is mapped on the pad, so it should) - not stated in the notes.
- What d-pad left / right touch on the menu (two spots at the screen's sides): taken to be its arrows.
- The version: FACTS.txt says 1.2, the first patch's description says "Gridrunner 1.02".
- Whether Oxtended Mode was ever sold in an earlier release (FACTS.txt marks that as a guess).
- The arcade hardware it imagines: Wikipedia's Llamasoft page says Namco System 86, marked "citation needed".
- Which turn gives which version: the notes say C64 = turned left, VIC-20 = turned right; a forum post found by search
  says the reverse.

## Caverns of Minos (mino_minos.md)
- The release date: 19 January 2012 (gingerbeardman, used by the launcher), 18 January (Wikipedia's Caverns of Minos
  page) or 27 January (Wikipedia's Llamasoft page).
- The menu's buttons after the red highlight came in: the first layout had {X} = INFO and d-pad = difficulty; whether
  those still work is not written down.
- Fuel: the bars are named in the notes, the rule (what uses fuel, what refills it) is not.
- The app's version number was not noted.
- An open note in PORTING-NOTES ("Minos sound log", 2026-11-14) may mean a sound fault is still being looked at.

## Super Ox Wars (mino_superoxwars.md)
- The release date: 24 June 2012 (gingerbeardman, the launcher, Wikipedia's Super Ox Wars page); Wikipedia's Llamasoft
  page says July 2012 and a search result 9 July.
- Influences: Wikipedia's game page says Xevious and Star Force; its Llamasoft page says "based on Ikaruga" (the
  polarity). The plaque uses the first.
- The imagined machine: Wikipedia says Namco's Galaga hardware; this collection's frame is called "Mega Drive splash
  art". Which did Jeff Minter say?
- Wikipedia's gameplay section is marked as unsourced; the rules above were not checked in play here.
- The app's version number was not noted.

## Goat Up 2 (mino_goatup2.md)
- The level editor: untested; say so on the page, or hide the game's EDIT mode?
- The release date: 6 March 2013 (gingerbeardman, used by the launcher); Wikipedia says only March 2013.
- What limits mid-air jumps: Wikipedia says there is no limit "while objects remain" (a jump may cost one from the
  trail); not checked in play.
- The "gravity redirectors" are Wikipedia's words; what they look like is not known.
- What RESET on the pause screen does (PORTING-NOTES: probably back to the last restart point).
- "Within a year": Wikipedia dates the tweets about leaving iOS to February 2014.

## Minotaur Rescue VR (mino_rescue_vr.md)
- The date: the launcher uses 9 May 2014 (the program's build date, version 1.01); the demo was first reported on 2
  May 2014, and its credits say March 2014. Which is "the release"?
- The readme says the demo was for "the Blackpool 2014 show" (NOTES.md); which show, and its date, were not looked up.
- "The ship chased the gaze" is read from the program by this project (NOTES.md: control modes 0 / 1), not from
  Llamasoft's description.
- "For the first time" (the plaque): a Kill Screen piece found by search calls it his first VR game demo; the page
  itself was not read.
- The later VR work is Wikipedia's list; that this demo led to it is not claimed by any source.
- CC BY-NC-ND and the helper: NOTES.md records the shipping as the owner's call; credits.txt says it ships as it is.
- The three faults are described as the demo's; the first two were found in its code, the third (no protection on
  coming back) is this project's reading.

## TxK (txk.md)
- The bomb's name: the launcher's card says Supertapper for the Vita and Superzapper for the PC beta. Is that the
  games' own wording in each?
- "A 100-level campaign, a pure score mode" and "rave anthems" are the launcher card's words; Wikipedia's page does
  not give the level count or the modes. The How to play notes on the warp and the tokens are from the README's
  list of fixes, not from a manual.
- That the VR demo was for the Oculus Rift DK2 and free in January 2015: from the launcher's card, no web page read.
- The Atari dispute is told from Wikipedia alone; Jeff Minter's own account (his 2015 posts) was not read.

## Polybius (polybius.md)
- The "by" line: Ivan Zorzin's name is an assumption (Wikipedia credits him on Space Giraffe); the Polybius page
  read names only Jeff Minter, as "co-author". Confirm before keeping his name here.
- The first release: 9 May 2017 by Wikipedia, 10 May by the PlayStation Store (this collection's notes).
- The How to play lines come from the Steam page and Wikipedia; the game's own rules (what ends a run, the gates'
  horns) should be read from the game for the second draft.
- The pad's buttons in the game are not written down anywhere in this repository.

## Gridrunner 2018 (Minotaur Arcade Volume 1) (gr2018.md)
- The in-play controls (move, fire, the modes' menus): not in our notes. The game's own instructions should be read
  for the second draft; only the game-select buttons are known from the program's text.
- Whether {Y} returns to the game select from play or only from a game's title.
- Whether the tile should be titled "Gridrunner 2018" (the launcher's title) or "Minotaur Arcade Volume 1" (the
  game's name on Steam); the heading above gives both.
- The tile starts the whole program at its game-select screen: it cannot go straight into Gridrunner. Say so on
  the codex page?
- VR from this launcher ("Start in: VR mode") and starts under Proton: our notes say untested.
- The PlayStation 4 date (October 2019) and "voxel-based remakes of Gridrunner iOS and GoatUp" are Wikipedia's.
- That Polybius reached Steam the same day is from the catalogue's two dates; whether they were released together
  as one event is not sourced.

## Tempest 4000 (t4k.md)
- The How to play lines are thin: the launcher's card and Wikipedia give little of the rules. The game's own help
  screens should be read for the second draft.
- "Came to terms" in the plaque is a summary of Wikipedia's account (Atari blocked TxK; Minter later partnered with
  Atari); the terms themselves are not known here.
- Whether the copy sold today is still the 2018 build with the Win10 / Win7-8 program folders the helper expects.

## Moose Life (moose_life.md)
- The "by" line: no source read names the designers; Jeff Minter and Ivan Zorzin is an assumption from Llamasoft's
  other games of the period.
- "Moose" or "deer": the Steam page says "a rainbow voxel deer"; Wikipedia says a moose.
- The release day: Steam and this collection's catalogue say 13 August 2020; press of the time announced the 12th.
- The game's program name, so that the launcher can wait for it (a code matter, noted in src/launcher.cpp).
- A PlayStation 4 version is listed by Wikipedia without a date.

## Akka Arrh (akka_arrh.md)
- The helper has not yet been seen working with the game started from the launcher through Steam (NOTES.md); the 4
  and 22 seconds were measured in the museum.
- The setting's name on screen: the code's key is skip_intros, listed under "AKKA ARRH, I, ROBOT".
- Who designed the 1982 prototype and why Atari dropped it: the Wikipedia page read does not say.
- "Only a very few cabinets exist" rests on the Steam page's "incredibly rare Atari arcade prototype".
- The pad's buttons in the game are not written down anywhere in this repository.

## Llamasoft: The Jeff Minter Story (jeff_minter_story.md)
- "With Jeff Minter (Llamasoft)" in the "by" line: the tile says "DIGITAL ECLIPSE - LLAMASOFT"; his part in making
  it is not described by the page read.
- "Current consoles": Wikipedia lists Switch, PS4, PS5, Xbox One and Xbox Series X/S. Atari is listed there as
  co-publisher from 2026.
- The last paragraph of About ("where this collection is of most use") is the writer's framing, for the owner to
  keep or cut.
- The year order "as IGN's" list in NOTES.md: the sentence here says the documentary's order; check the note's
  exact meaning.

## I, Robot (i_robot.md)
- The helper has not yet been seen working with the game started from the launcher through Steam (NOTES.md); the
  2.5 and 13 seconds were measured in the museum.
- The setting's name on screen: the code's key is skip_intros, listed under "AKKA ARRH, I, ROBOT".
- "The first": Wikipedia says "often cited as" and mentions a Guinness record; the plaque's "remembered as" follows
  that. The Summary states it flatly for want of room.
- "The third game for Atari from Atari's own past" counts Tempest 4000, Akka Arrh and this; the owner may know of
  others.
- That the 2025 game's tube sections and arenas work as described: from press reports and the Steam page, not from
  play.
- The pad's buttons in the game are not written down anywhere in this repository.

## Lightshow (lightshow.md)
- That the VLM and VLM-2 sit the show out without their files: the docs say so outright only for Neon and Neon Rev
  (the others' tiles are greyed without their files; the show's behaviour was inferred).
- Whether the flash guard and softened strobes are active in showcase mode (they are part of each program; not
  confirmed for --showcase).
- Whether starting the show from this launcher should start Gridrunner Revolution through Steam without asking
  (NOTES.md notes that it does).
- Date: 28 November 2026 is the Lightsynth Collection's 1.0 by the catalogue; the show has had all eight
  synthesisers only since its 2.0.
- The keyboard keys are from the Lightsynth Collection's package readme, not checked in src/lightsynth/ls_show.cpp.
- The museum does not use the Lightshow as such; nothing is said about it here.

## The Lightsynth Collection (more_lightsynth.md)
- The year of the project's release was not found on its page (2026 is assumed from this project's dates); its readme
  speaks of version 2.0.
- The years as its readme gives them; the readme's heading says 1984 - 2010 and its short description 1984 - 2005, and
  this collection's catalogue dates Neon Rev 2009.
- Which files the user must supply (the readme: Neon, VLM-2 and Neon Rev need one each) - worth saying here?
- "Forty years" in the plaque is 1984 to the present, the writer's sum.

## Minotaur Project Remastered (more_minotaur_project.md)
- The year: first public release 2 November 2026 (docs/minotaur/MINOTAUR.md); version 1.4 on 29 November 2026 was the
  latest when this was written.
- MINOTAUR.md records that its maker did not want the release publicised: is a tile's text about it wanted?
- How its makers should be named here (the GitHub account name is used).

## The Tempest Collection (more_tempest.md)
- The year and "by" lines: a link tile has no release year in the catalogue; 2026 is the Tempest Collection's first
  release as its notes date it. Does the owner want these lines on a link tile at all?
- Whether the tile should say which release of the Tempest Collection the programs here match.

## Tempest 2500: Space Horse (t2500.md)
- The VLM-1's year: the launcher's card says the Jaguar CD of 1995, the Tempest Collection's README says 1994.
- {Y}: in Tempest 2000 it is the Jaguar's Option button; here it is listed only as the effect swap. Does it still act
  as Option in the menus? The keyboard key for the swap was not found.
- "By Frogacuda and jedeyesniv" is the tile's line; the card credits the light synth layer to jedeyesniv alone.
  Which wording does the owner want on the page?

## OpenMinotaur (more_openminotaur.md)
- The year of its first release was not found on the page.
- The launcher's line says "WINDOWS, ANDROID, ARM"; the readme lists Windows, Linux, macOS and Android (ARM64 by
  default).
- Whether the release includes the games' files or the user supplies them (the readme, as read, speaks of included
  assets and of Llamasoft keeping the copyright).
