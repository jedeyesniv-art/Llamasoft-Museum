# The Llamasoft Museum - the games' text, all of it

Made by `python -I tools/games_text.py join` from docs/games/<id>.md - edit those files, not this one.

---

<!-- deflex_v.md -->
## Deflex V

- id: deflex_v
- year: 1981
- machines: VIC-20
- by: Jeff Minter

### Summary
The first Deflex: steer a bouncing ball onto fifteen targets with slanted bats, against the clock

### Plaque
Deflex V is the oldest game in the collection: a BASIC program for the unexpanded VIC-20, signed "(C) Jeff Minter
1981". A ball crosses the screen and the player drops slanted bats in its path to turn it towards fifteen targets,
one after another, as fast as possible. Minter came back to the idea for thirty years.

### About
Deflex V is a puzzle of angles played against a clock. A ball travels in a straight line across a walled field. The
player cannot steer it; the only thing to do is to place a slanted bat where the ball is, which turns it through a
right angle. Fifteen targets, numbered 1 to F, appear one at a time. The game is over when the last is hit, and the
score is the time taken. The ten best times are kept in a table for as long as the program runs.

The program is written entirely in BASIC and fits an unexpanded VIC-20. Its own text dates it: "(C) JEFF MINTER
1981", the year before Llamasoft's first releases. Wikipedia records that Minter wrote a Deflex for the Commodore PET
in 1979, so the VIC-20 game is a later telling of an idea he already had.

The idea stayed with him. Superdeflex followed on the ZX Spectrum in 1982 and Turboflex on the Atari 8-bit; Deflex
returned on the Pocket PC and PC in 2002 and on iOS in 2011. All of those but Turboflex are in this collection.

### How to play
- The ball never stops. Put a bat under it to turn it: one bat sends it one way, the other bat the other way.
- A bat stays on the field, and it flips to the opposite slant each time the ball hits it. Old bats will turn the
  ball again later, so every bat you place makes the field harder to read.
- Hit the numbered target. The next one appears somewhere else. Fifteen targets end the game; your time is your score.
- Place too many bats (more than twenty) and the game stops you with "EXCESS BAT MISERY!" and a time penalty, then
  clears the field.
- Before play the game asks two things: the skill level (1 = expert, 20 = easy: the ball is slower at higher
  numbers) and whether the targets should move.

### Controls
- {LB} / {A} / {X} / {LS} or d-pad left: the left-hand bat
- {RB} / {B} / {LS} or d-pad right: the right-hand bat
- {START}: "press a key" (begin)
- {BACK}: our menu (the game pauses)
- Skill level question: {LS} / d-pad up and down change the number, {A} enters it
- Moving targets question: {A} yes, {B} no
- Title, instructions, high score table: {A} goes on
- Your name for the table: type it on the keyboard; {A} enters it
- Keyboard: the VIC-20's own keys - N and M place the two bats, Y / N answer, digits and Return for the skill level,
  R on the score table resets the game; Esc opens our menu, F11 is full screen

### Versions
- **VIC-20 (1981), enhanced** - the game's own BASIC program on our VIC-20. The ball glides between cells and every
  step takes the same time (the original hitched whenever a moving target moved); a step across the screen takes
  as long on the screen as a step up or down; the bat each side's buttons place is shown beside the picture.
  Game speed can be lowered to 50 % in the menu.
- **VIC-20 (1981), original** - the same version with Enhanced mode switched off in its menu: the game as it was.
  An emulated copy (VICE) is kept as the reference and is not offered on the tile.

### In this collection
- The file is Llamasoft's own emulator image of 1996, taken from the coverdisc of Retro Gamer issue 12 (2004).
- The pad's questions are ours: the game itself waits for typed numbers and letters. The "(Y/N)" of the moving
  targets question is shown as "(A/B)".
- A Colours setting in the menu (Picture) swaps the game's white field for black.
- PAL / NTSC: the VIC-20 versions run as NTSC machines by default (the collection's rule: whichever is slower).

### To check
- The "V" of the title: nothing found on what it stands for (VIC, or a fifth version).
- The exact relation to the 1979 PET Deflex (Wikipedia mentions it; no copy seen here).
- Which bat is which in words: the left-hand buttons type the game's N key, which places a "/" under the ball; the
  ball flips it at once, so what stays on the screen is a "\". The text above says only "left-hand" / "right-hand".
- Keyboard: retro8 passes the PC keyboard to the machine, so the keys listed are the VIC-20 game's own. The README
  asks for "our keyboard"; there is no separate keyboard mapping in the code.

### Sources
- src/catalogue.cpp (1981: "its own text: (C) JEFF MINTER 1981"; "THE FIRST DEFLEX"; the later Deflex games' dates)
- src/games8.cpp (the file, the pass clock at line 200, PadTexts "(A/B)")
- src/retro8_main.cpp (CurrentScreenPad "deflex_v", PickNumbers, DeflexHelpers, StartKey, the Colours setting)
- disasm/deflex_v_vic20.bas (the game's listing: its instructions, the 15 targets, the bat penalty, the score table)
- NOTES.md ("The Retro Gamer 12 coverdisc", "The coverdisc's early games, native")
- https://en.wikipedia.org/wiki/Jeff_Minter (Deflex on the PET in 1979; Super Deflex 1982; Turboflex 1982)

---

<!-- 3d_labyrinth.md -->
## 3D Labyrinth

- id: 3d_labyrinth
- year: 1982
- machines: VIC-20
- by: Jeff Minter (Llamasoft)

### Summary
A first-person maze for the VIC-20: find the exit as fast as you can, with a map that costs time

### Plaque
3D Labyrinth draws a maze from the inside, corridor by corridor, in the VIC-20's own characters. There is nothing to
shoot and nothing chasing you: the only aim is to walk out, and the clock records how long it took. It is among the
earliest programs to carry the Llamasoft llama.

### About
3D Labyrinth is a maze seen from where you stand. The screen shows the corridor ahead with its side openings and far
wall, and a line of text says which way you are facing. Each key press moves a step or turns, and the view is drawn
again. The program calls itself "a simple 'DDD' maze game": "your only objective is to exit as fast as possible".
When you walk out, the clock stops and the time is shown.

There are eighteen numbered mazes, each always the same, and a random one for those who ask for none. A map can be
called up at any time, but, as the instructions say, "maps take up time": the clock runs while it is drawn. The walls
carry the odd piece of graffiti.

The game is written in BASIC for a VIC-20 with an 8K expansion and is signed "(C) JEFF MINTER"; the Llamasoft llama
is on the screen while the maze is made. Wikipedia dates it to 1982. It has no sound.

### How to play
- Choose a maze number from 1 to 18, or none for a random maze.
- Walk forward, turn, and look for the way out. The text line tells you which way you face.
- The exit is marked "EXIT!". Walk through it: the clock stops and your time is shown.
- The map shows the maze and where you are. Use it when lost, and remember the clock is running.

### Controls
- {LS} / d-pad up: forward
- {LS} / d-pad left, right: left, right
- {LS} / d-pad down: back
- {Y}: the map
- {A}: go on at the title pages ("PRESS B"); at the end, another maze
- {START}: begin (the game's B key)
- {BACK}: our menu (the game pauses)
- The maze number: {LS} / d-pad up and down pick it (blank = a random maze), {A} enters it
- Keyboard: the VIC-20's own keys - I forward, J left, K right, M back, ? the map, B to begin, a number and Return
  for the maze, M or X at the end (X ends the program); Esc opens our menu, F11 is full screen

### Versions
- **VIC-20 (1982), enhanced** - the game's own BASIC program on our VIC-20. Each view appears at once: the original
  takes about three seconds to draw every step and turn. The game's clock stands still while a view is made, so the
  time at the exit counts only the player's own time. The map keeps its delay, as the game intends.
- **VIC-20 (1982), original** - the same version with Enhanced mode switched off in its menu: every view drawn line
  by line, as it was. An emulated copy (VICE) is kept as the reference and is not offered on the tile.

### In this collection
- The file is Llamasoft's own emulator image of 1996, taken from the coverdisc of Retro Gamer issue 12 (2004).
- The game reads the keyboard only; the pad's directions, map button and maze number picker are ours.
- Its cover in the launcher is the llama over "GENERATING MAZE..", since its title screen is a page of text.

### To check
- The year: 1982 is Wikipedia's (its list of maze video games and Jeff Minter's games list); the program itself
  gives no year.
- "Llamasoft: The Jeff Minter Story" includes a ZX81 game called "3D 3D" and lists it first of all. Whether 3D
  Labyrinth is that game rewritten for the VIC-20 is not confirmed.
- Whether left / right turn on the spot or step sideways: the game says only "LEFT, RGHT"; not tried here.
- "About three seconds" is from our measurement (210 frames to draw a step, 166 a turn); the frame rate it was
  measured at should be confirmed.
- Keyboard: the keys listed are the VIC-20 game's own (retro8 passes the PC keyboard to the machine).

### Sources
- src/catalogue.cpp (1982: "Wikipedia, List of maze video games"; The Jeff Minter Story lists "3D" first)
- src/games8.cpp (the file; "(C) JEFF MINTER", the llama while it builds a maze)
- src/retro8_main.cpp (CurrentScreenPad "3d_labyrinth", PickNumbers, StartKey, SetFreeLines)
- disasm/3d_labyrinth_vic20.bas (the game's listing: its instructions, quoted above)
- NOTES.md ("The coverdisc's early games, native": the drawing times, the clock; "Master volume": no sound)
- https://en.wikipedia.org/wiki/Jeff_Minter (3D Labyrinth, VIC-20, 1982)
- https://en.wikipedia.org/wiki/Llamasoft:_The_Jeff_Minter_Story (3D 3D on the ZX81)

---

<!-- ratman.md -->
## Ratman

- id: ratman
- year: 1982
- machines: VIC-20
- by: Jeff Minter (Llamasoft)

### Summary
Hammer the falling rats before they drop through the hole in the floor and come back as devils

### Plaque
Ratman is one of Llamasoft's first VIC-20 games, from 1982. A man with a hammer walks a floor while rats fall from
above; any rat that drops through the moving hole in the floor returns as a devil with a spear. Its title screen
calls it "a freaked out game". Jeff Minter has not been kind about it since.

### About
Ratman is a single-screen game for a VIC-20 with an 8K expansion. The Ratman walks left and right along a floor and
swings a hammer. Rats descend from the top of the screen; those that land can be hammered for points. There is a hole
in the floor, and it moves as the Ratman moves. A rat that passes through the hole becomes a devil, which thrusts a
spear up through the floor under the Ratman's feet. Flights of arrows cross the screen from time to time.

The game is mostly BASIC with machine code for the rats. Its title reads "(C) JEFF MINTER 1982 - A FREAKED OUT
GAME.... FROM LLAMASOFT!". When the Ratman is caught, the game announces "BEHOLD ... THE HAND OF GOD DESCENDS FROM THE
HEAVENS!!" and a hand carries him off; its remarks grow ruder with each life lost.

Ratman belongs to the first handful of games sold under the Llamasoft name. It was included in "Llamasoft: The Jeff
Minter Story" (2024), where a Nintendo Life reviewer, quoted on Wikipedia, called it "particularly egregious even by
Minter's own admission".

### How to play
- Walk under a rat that has landed and hammer it. The game advises letting rats reach the ground first: one destroyed
  in the air may score nothing.
- Avoid rats as they come down, and the arrows.
- The hole in the floor moves when you do. Keep rats from falling through it: each one that does becomes a devil.
- Keep the middle of the floor free of devils, and watch for spears from below.
- If the Ratman walks into a rat he cannot move until he hammers it.
- You have three lives.

### Controls
- {LS} / d-pad left, right: walk
- {A}: hammer (also {B}, {X}, {RB}, {RT} unless changed in the menu)
- {START}: start playing (the game's P key)
- {BACK}: our menu (the game pauses)
- Title: {A} starts, {X} shows the instructions; {A} turns each page
- Keyboard: the VIC-20's own keys - "," and "." walk left and right, Shift hammers, P plays, I the instructions (its
  pages ask for N, I, N, then P); Esc opens our menu, F11 is full screen

### Versions
- **VIC-20 (1982), enhanced** - the game's own program on our VIC-20; the Ratman glides between the steps the
  BASIC makes. The rats are drawn as the game draws them.
- **VIC-20 (1982), original** - the same version with Enhanced mode switched off in its menu. An emulated copy
  (VICE) is kept as the reference and is not offered on the tile.

### In this collection
- The file is Llamasoft's own emulator image of 1996, taken from the coverdisc of Retro Gamer issue 12 (2004).
- A fix for everyone (setting bug_fixes): the game places its screen for a British (PAL) VIC-20. On the NTSC machine
  the collection uses by default, its title sat 26 lines low and the floor and rats ran off the bottom of the
  picture. The screen is put where an NTSC machine can show it.
- The picture is boxed so that play's 28 rows and the title's 23 both fit.

### To check
- Jeff Minter's own words on Ratman: an interview in "Halcyon Days" has him naming Ratman and Rox 64 among games he
  is embarrassed by; the exact wording was not read at first hand and is not quoted here.
- The Nintendo Life quotation is taken from Wikipedia's article, not from the review itself.
- Wikipedia and The Jeff Minter Story spell it "Rat Man" / "Ratman"; the game's own title screen was not checked for
  the spacing (the launcher uses RATMAN).
- Keyboard: the keys listed are the VIC-20 game's own (retro8 passes the PC keyboard to the machine).

### Sources
- src/catalogue.cpp (1982: "its own title: (C) JEFF MINTER 1982")
- src/games8.cpp (the file; NtscBugFixes; FillBox)
- src/retro8_main.cpp (CurrentScreenPad "ratman", StartKey, InstallControls: the fire buttons)
- disasm/ratman_vic20.bas (the game's listing: its instructions and messages, quoted above)
- NOTES.md ("The coverdisc's early games, native")
- https://en.wikipedia.org/wiki/Jeff_Minter (Rat Man, VIC-20, 1982)
- https://en.wikipedia.org/wiki/Llamasoft:_The_Jeff_Minter_Story (the game's inclusion; the Nintendo Life remark)
- https://dadgum.com/halcyon/BOOK/MINTER.HTM (Halcyon Days: interview with Jeff Minter)

---

<!-- super_deflex.md -->
## Superdeflex

- id: super_deflex
- year: 1982
- machines: ZX Spectrum
- by: Jeff Minter (Llamasoft)

### Summary
Deflex grown up on the Spectrum: guide Sid the Silly Space Invader through nine levels with bats

### Plaque
Superdeflex is Jeff Minter's own ZX Spectrum game of 1982, built on his earlier Deflex. Sid the Silly Space Invader
drifts across the screen; the player places slanted bats to bounce him onto prizes, past lasers, land mines and Grud
the droid. Use too many bats and a friendly llama arrives to tidy up.

### About
Superdeflex takes the idea of Deflex - a moving object that can only be turned by dropping slanted bats in front of
it - and makes a full game of it. The object is now a character: Sid the Silly Space Invader, who, the instructions
explain, is "fed up of being shot at by laser bases" and has run off to join a new game. The player guides him onto
prizes through nine levels, ten targets to a level, against the clock.

Each bat turns Sid through a right angle, and a bat that has been hit flips to the opposite slant. The higher levels
add hazards: extra barriers that Sid bounces off, lasers that can be heard taking aim before they fire, land mines,
and Grud the droid, who moves towards the target every time Sid is deflected. If the player places ten bats in a row
without hitting a target, a llama walks on, clears the screen and sends the game down to an easier level.

The game is written in Sinclair BASIC for the 48K Spectrum and carries the title "LLAMASOFT PRESENTS... SUPERDEFLEX
(C) JEFF MINTER 1982". It is one of the few Spectrum games Minter wrote himself; most Llamasoft titles on that
machine were conversions by others. It keeps a table of the ten best scores with names.

### How to play
- Sid moves by himself. Place a bat in front of him to turn him: one bat turns him one way, the other the other way.
- Steer him onto the prize. Ten prizes clear a level; there are nine levels.
- A bat that Sid hits flips over, so it will turn him the other way next time.
- Do not flounder: ten bats in a row without a hit brings the llama, and a drop to an easier level.
- From the higher levels on: stay out of a laser's line when you hear it aim, keep off the land mines, and reach the
  target before Grud does. Grud moves only when you deflect Sid.
- You may start on any level from 1 to 9.

### Controls
- {LB} / {A} / {X} / {LS} or d-pad left: the "\" bat
- {RB} / {B} / {LS} or d-pad right: the "/" bat
- {START}: start (the game's Enter key)
- {BACK}: our menu (the game pauses)
- Title: {A} starts, {X} shows the instructions; {A} turns each page
- Which level: {LS} / d-pad up and down pick 1 to 9, {A} enters it
- Your name for the table: type it on the keyboard; {A} enters it
- Keyboard: the Spectrum's own keys - N places "/", M places "\", Enter starts, I the instructions, a digit for the
  level; Esc opens our menu, F11 is full screen

### Versions
- **ZX Spectrum (1982), enhanced** - the game's own BASIC program on our 48K Spectrum. Sid glides from cell to cell
  (in the original he blinks off for a moment at every step), the llama glides too, every step takes the same
  time, and the bat each side's buttons place is shown beside the picture.
- **ZX Spectrum (1982), original** - the same version with Enhanced mode switched off in its menu. An emulated copy
  (Fuse) is kept as the reference and is not offered on the tile.

### In this collection
- The file is a snapshot from Llamasoft's own emulator set of 1996, taken from the coverdisc of Retro Gamer issue
  12 (2004).
- The game reads the keyboard only. The pad's bats, the level picker (the chosen number is drawn beside the
  question) and the title's buttons are ours.
- The Spectrum versions run at the machine's own 50 Hz.

### To check
- Publisher, price and reviews: Spectrum Computing's entry (5063: Llamasoft, 48K) is cited in the repo's notes but
  the site refused to be read for this draft.
- Lives: the listing counts lives down when Sid is lost; how many he starts with was not read.
- "One of the few Spectrum games Minter wrote himself": from the repo's notes (World of Spectrum's list of
  Llamasoft's original releases); worth confirming against his own account.
- The launcher's title is SUPERDEFLEX (one word, as the game's own screen); Wikipedia writes "Super Deflex".
- Keyboard: the keys listed are the Spectrum game's own (retro8 passes the PC keyboard to the machine).

### Sources
- src/catalogue.cpp (1982: "its own title: (C) JEFF MINTER 1982"; "SID THE SILLY SPACE INVADER")
- src/games8.cpp (the file; the pass clock at line 300)
- src/retro8_main.cpp (CurrentScreenPad "super_deflex", SdfxPickLevel, SdfxHelpers, StartKey)
- disasm/super_deflex_zx.bas (the game's listing: its instructions, quoted above)
- NOTES.md ("Three tiles merged, three games added", "Superdeflex: the pad and the intro", "Superdeflex native")
- https://en.wikipedia.org/wiki/Jeff_Minter (Super Deflex, ZX Spectrum, 1982)
- https://en.wikipedia.org/wiki/Llamasoft:_The_Jeff_Minter_Story (Superdeflex among its Spectrum games)

---

<!-- blitzkrieg.md -->
## Blitzkrieg

- id: blitzkrieg
- year: 1982
- machines: VIC-20
- by: Jeff Minter (Llamasoft)

### Summary
A one-button bomber game: flatten the city below before your descending plane flies into it

### Plaque
Blitzkrieg is Llamasoft's version of the bomber game every early home computer had. A Vulcan bomber crosses the
screen, a little lower on each pass, and one key drops a bomb on the towers below. It went on sale under three
names; the tape kept here spells its title "Blitzkreig".

### About
Blitzkrieg is a short BASIC game for the unexpanded VIC-20. A bomber flies across a city of tower blocks and comes
back one row lower every time. The player's only control is to release a bomb, one at a time. Each bomb knocks floors
off the building it lands on. Clear the whole city and the plane lands; a new mission follows with taller buildings.
Fly into a building and the game is over. The title screen puts it this way: "Release bombs from a Vulcan bomber by
pressing space bar! Flatten the enimies capital to land your plane!"

Two questions set the game up: the degree of difficulty, which decides how many floors a bomb can take off, and the
entry level, which sets how tall the city starts.

The game had several names. The repo's catalogue, following Spectrum Computing, records that it was first sold as
Bomb Buenos Aires and then renamed Blitzkrieg, and that the ZX Spectrum version was called City Bomb. Wikipedia
lists it as Bomb Buenos Aires (VIC-20, 1982), also known as Bomber and Blitzkrieg; "Llamasoft: The Jeff Minter Story"
calls it Bomber. The tape used here announces "BLITZKREIG BY LLAMASOFT SOFTWARE (C) JEFF MINTER 1982".

### How to play
- Answer the two questions: degree of difficulty (1 - 5) and entry level (1 - 5).
- The bomber flies by itself and drops a row on each pass. Press to release a bomb; you cannot drop another until it
  has landed.
- Aim for the tallest buildings first: they are the ones you will hit.
- Flatten everything and the plane lands; the next wave's city is taller.
- Hit a building and the game is over.

### Controls
- {A} / {B} / {X}: drop a bomb
- {START}: play again after a game (the game's Return key)
- {BACK}: our menu (the game pauses)
- The two questions: {LS} / d-pad up and down pick a number from 1 to 5, {A} enters it
- Title: {A} skips the wait (Enhanced)
- Game over: {A} plays again, {Y} shows the rules
- Keyboard: the VIC-20's own keys - any key drops a bomb (the game says Space), 1 - 5 answer the questions, Return
  plays again, R shows the rules; Esc opens our menu, F11 is full screen

### Versions
- **VIC-20 (1982), enhanced** - the game's own BASIC program on our VIC-20. The bomber and the bomb glide between
  cells and every pass takes the same time; in the original the plane hitches while a bomb falls.
- **VIC-20 (1982), original** - the same version with Enhanced mode switched off in its menu. An emulated copy
  (VICE) is kept as the reference and is not offered on the tile.

### In this collection
- The file comes from the owner's download of a plain three-part tape: a loader with the title, the character set,
  and the game. Played from the tape, the game takes about four minutes to load, so both versions start from the
  game taken off the tape as one program (tools/blitzkrieg_extract.py); the tape itself is kept beside it.
- A fix for everyone (setting bug_fixes): the crash shakes the screen with values meant for a British (PAL) VIC-20.
  On the NTSC machine the collection uses by default the picture dropped 13 lines and stayed there. It now shakes
  about its own place.
- The pad's number picker for the two questions is ours: the game waits for a typed digit and shows nothing until
  it gets one.
- Its cover in the launcher is a picture of play, since its title is a page of text.

### To check
- The order and reason of the names (Bomb Buenos Aires, Blitzkrieg, Bomber, City Bomb): the catalogue cites Spectrum
  Computing's entry 972, which refused to be read for this draft. No source was found for why it was renamed.
- Wikipedia also gives "Aggressor" as a name for this game and an Atari ST version of 1988; another page of the
  same article gives Aggressor as the US name of Andes Attack. Not resolved.
- The spelling: the tape says BLITZKREIG; the launcher and this file use Blitzkrieg.
- Where the owner's download came from (NOTES.md says only "the owner's download of 2026-12-13").
- Keyboard: the keys listed are the VIC-20 game's own (retro8 passes the PC keyboard to the machine).

### Sources
- src/catalogue.cpp (1982: "its tape: (C) JEFF MINTER 1982"; "ONCE BOMB BUENOS AIRES"; City Bomb on the Spectrum)
- src/games8.cpp (the tape and the extracted program; NtscBugFixes; SceneSkipLines; the pass clock at line 200)
- src/retro8_main.cpp (CurrentScreenPad "blitzkrieg", PickDigit, StartKey)
- disasm/blitzkrieg_vic20.bas (the game's listing: the title's text, the two questions)
- NOTES.md ("Three tiles merged, three games added", "Blitzkrieg (VIC-20): blitz20_view", "The owner's downloads of
  2026-12-13", "The catalogue": The Jeff Minter Story's list as IGN gives it, with "Bomber")
- https://en.wikipedia.org/wiki/Jeff_Minter (Bomb Buenos Aires and its other names; City Bomber on the Spectrum)
- https://en.wikipedia.org/wiki/Llamasoft:_The_Jeff_Minter_Story (City Bomb among its Spectrum games)

---

<!-- rox_iii.md -->
## Rox III / Rox 64

- id: rox_iii
- year: 1982
- machines: VIC-20, Commodore 64
- by: Jeff Minter (Llamasoft)

### Summary
Defend a moon base from falling rocks with rockets fired three ways; two machines, two games

### Plaque
Rox is a small missile defence game: rocks fall on a moon base and the player answers with rockets fired up-left,
straight up or up-right. Rox III is the VIC-20 game of 1982; Rox 64 is its Commodore 64 cousin of 1983, with a
lunar lander and a rescue by mothership. Both are written in BASIC.

### About
The tile holds two games on one idea. In Rox III, for a VIC-20 with an 8K expansion, rocks fall towards a moon base
at the foot of the screen. The base cannot move. It fires rockets in three directions, and the player must choose the
one that will meet the rock. A rock that lands shakes the ground. Three "Panics" a game destroy the rock in flight
outright. Waves are counted as "Rox attacks", with a bonus at the end of each.

Rox 64 is not a conversion but a second game. A lunar module descends and lands, a meteor shower begins, and the
rocket stations fire left, up and right. Its title explains the rest: "Too many ground impacts result in an
earthquake! Survive 60 meteors for bonus and rescue by mothership!" The final score adds a bonus for shooting
accuracy, and the ten best scores are kept with a line of text each.

Rox III is dated 1982 by Wikipedia and Rox 64 to 1983 by gamescrobbler.com; no year was found in either program.
Both are written almost wholly in BASIC. Rox 64's title credits it "BY JEFF MINTER"; Rox III's says "Llamasoft
presents". "Llamasoft: The Jeff Minter Story" includes Rox 64 and the ZX Spectrum Rox III.

### How to play
- A rock falls. Fire the rocket that will cross its path: left, up or right. One rocket flies at a time.
- A rock that reaches the ground damages the base. Too many, and the base is destroyed (Rox III) or an earthquake
  ends the mission (Rox 64).
- The Panic destroys the rock at once. You have three a game: keep them for the rock you cannot reach.
- Rox III: each completed attack scores a bonus, and the attacks get harder.
- Rox 64: survive 60 meteors and the mothership collects you, with bonuses for accuracy and an intact base.

### Controls
- {X}: fire up-left
- {A} or {Y}: fire straight up
- {B}: fire up-right
- {RB}: Panic
- {START}: start (the game's Return key in Rox III, S in Rox 64)
- {BACK}: our menu (the game pauses)
- Title: {A} starts
- Keyboard: the machines' own keys - V, B and N fire left, up and right; Space is the Panic; Esc opens our menu,
  F11 is full screen

Rox III (VIC-20):
- Keyboard: Return starts; any key other than V, B and N sets off a Panic

Rox 64 (Commodore 64):
- {A}: also skips the landing at the start of a game (Enhanced)
- Text for the score table: type it on the keyboard, {A} enters it; {A} starts a new game from the table
- Keyboard: S starts, A aborts the mission, Return enters the text, Space starts a new game

### Versions
- **Rox III - VIC-20 (1982), enhanced** - the game's own BASIC program on our VIC-20; the rock and the rocket glide
  between the steps the BASIC makes.
- **Rox 64 - Commodore 64 (1983), enhanced** - the game's own BASIC program on our Commodore 64. The rock and the
  rockets glide and every pass takes the same time; the loading screen is skipped and {A} skips the forty-second
  landing.
- **Original** - either version with Enhanced mode switched off in its menu. Emulated copies (VICE) are kept as the
  reference and are not offered on the tile.

### In this collection
- Both files are Llamasoft's own emulator images of 1996, from the coverdisc of Retro Gamer issue 12 (2004). Rox
  III was first added from Juan A. Maestre's transfer of his own Spanish tape; in memory it is the same game.
- Rox III, a fix for everyone (setting bug_fixes): the game sets the screen's place for a British (PAL) VIC-20 only
  when the first rock lands. On the NTSC machine the collection uses by default, the ground sat above black space
  and then the whole picture dropped 26 lines for good. It now stays where it starts.
- Rox 64, a fix for everyone: a race at the start of a game could announce "MOON BASE DONE IN" before a rock had
  fallen. The lander is now moved into place before the sprites are switched on.
- Both games read the keyboard only; the pad's buttons are ours.
- Video: Rox III runs as an NTSC VIC-20 by default, Rox 64 as a PAL Commodore 64 (whichever is slower).

### To check
- Rox III's year: Wikipedia only (the launcher once said 1983). NOTES.md lists it as still in doubt.
- Rox 64's year: gamescrobbler.com only; not read again for this draft.
- Why "III": no earlier Rox was found. The Jeff Minter Story's list has a "Rox" between Andes Attack and Attack of
  the Mutant Camels, which the repo's notes take to be Rox 64.
- Rox III's rules beyond the keys (what ends the game, its "secret bonus" and "Deltoid attack danger" messages) were
  read from the listing's text only, not played.
- Jeff Minter on Rox 64: the "Halcyon Days" interview has him naming it with Ratman as an embarrassment; the wording
  was not read at first hand.
- Keyboard: the keys listed are the games' own (retro8 passes the PC keyboard to the machine).

### Sources
- src/catalogue.cpp (Rox III 1982: Wikipedia; Rox 64 1983: gamescrobbler.com; one tile, owner 2026-12-15)
- src/games8.cpp (both files; TileOf; NtscBugFixes; BugFixes "rox_64"; BootSkipLine; SceneSkipLines)
- src/retro8_main.cpp (CurrentScreenPad "rox_iii" and "rox_64", StartKey)
- disasm/rox_iii_vic20.bas, disasm/rox_64_c64.bas (the games' listings: Rox 64's title text, quoted above)
- NOTES.md ("The owner's downloads of 2026-12-13", "Native versions of the 2026-12-13 games", "The Retro Gamer 12
  coverdisc", "The coverdisc's early games, native", "The catalogue")
- https://en.wikipedia.org/wiki/Jeff_Minter (Rox III, VIC-20 / ZX Spectrum, 1982; Rox 64, C64, 1983)
- https://en.wikipedia.org/wiki/Llamasoft:_The_Jeff_Minter_Story (Rox 64 and the Spectrum Rox III in it)
- https://dadgum.com/halcyon/BOOK/MINTER.HTM (Halcyon Days: interview with Jeff Minter)

---

<!-- abductor.md -->
## Abductor

- id: abductor
- year: 1982
- machines: VIC-20
- by: Jeff Minter (Llamasoft)

### Summary
Aliens swoop down to carry off the six humanoids along the ground; shoot them before they get away

### Plaque
Abductor is a machine code shoot-'em-up for the unexpanded VIC-20, signed "(C) 1982 JCM". Aliens dive from the top
of the screen to carry off the humanoids standing along the bottom, and the player's ship, firing one shot at a
time, must stop them. It was written in the same year as Gridrunner.

### About
Abductor runs on a VIC-20 with no memory expansion: the whole program is 3,584 bytes. The player's ship runs along
the foot of the screen and fires upwards, one shot at a time. Six humanoids stand in a row along the ground.
Aliens come down the screen, pick a humanoid up and carry it away; an alien shot while carrying drops its captive,
which falls back down. At times the ship is doubled into a twin ship that fires on a wider front.

The game is one of those Jeff Minter wrote in machine code for the VIC-20 in 1982, the year of Andes Attack and
Gridrunner. Its title screen reads "ABDUCTOR (C)1982JCM" - his initials. It reads the joystick only: no keys are
used at all.

Abductor was included in "Llamasoft: The Jeff Minter Story" in 2024.

### How to play
- Move left and right along the ground and shoot the aliens as they come down.
- Watch the humanoids. An alien that reaches one will lift it away: shoot the alien to free it.
- Only one of your shots can be in flight, so a miss costs time. Fire when you are under the target.

### Controls
- {LS} / d-pad: move
- {A}: fire; hold it to keep firing (Enhanced: each shot leaves as the last one ends). Also {B}, {X}, {RB}, {RT}
  unless changed in the menu
- {BACK}: our menu (the game pauses)
- Title: {A} starts
- Keyboard: the game reads no keys; Esc opens our menu, F11 is full screen

### Versions
- **VIC-20 (1982), enhanced** - the game's own code on our VIC-20. The ship, the aliens and the humanoids move
  smoothly, every step takes the same time, and holding fire repeats the shot.
- **VIC-20 (1982), original** - the same version with Enhanced mode switched off in its menu. An emulated copy
  (VICE) is kept as the reference and is not offered on the tile.

### In this collection
- The file is the owner's download of 2026-12-13, a clean copy with no crack text; the copy on the coverdisc of
  Retro Gamer issue 12 (Llamasoft's own 1996 set) is the same, byte for byte.
- A fix for everyone (setting bug_fixes): in the original a single ship could not reach the first or the last
  column, where the outermost humanoids stand, so the aliens carrying those two could never be shot; only the twin
  ship reached them. The single ship can now move one column further each way. Switch bug_fixes off for the game as
  it was.
- With Enhanced on, the ship's half step is drawn evenly: the original drew it three pixels over instead of four,
  which made the ship wobble as it moved.
- Video: an NTSC VIC-20 by default (the slower of the two).

### To check
- The rules above are read from our disassembly and notes, not from an inlay: how the twin ship is earned, how many
  lives there are, and how a wave ends still need a source or a play-through.
- The year: the game's title says 1982; the tape inlay scanned at Everygamegoing says "(C) JEFF MINTER 1983".
- Whether {START} does anything on the title (the notes say only that the game starts on fire).
- "Written in the same year as Gridrunner" is from the two games' own dates; the order within 1982 follows The Jeff
  Minter Story's list and is not otherwise confirmed.

### Sources
- src/catalogue.cpp (1982: "Wikipedia; eHive (Llamasoft 1982)")
- src/games8.cpp (the file; BugFixes "abductor": the ship's reach; the pass clock)
- src/retro8_main.cpp (ReadPad: Abductor's autofire; InstallControls: the fire buttons)
- disasm/abductor_vic20.asm (our disassembly)
- NOTES.md ("The owner's downloads of 2026-12-13", "Native versions of the 2026-12-13 games", "The Retro Gamer 12
  coverdisc", "The catalogue")
- https://en.wikipedia.org/wiki/Jeff_Minter (Abductor, VIC-20, 1982)
- https://en.wikipedia.org/wiki/Llamasoft:_The_Jeff_Minter_Story (Abductor among its VIC-20 games)

---

<!-- gridrunner.md -->
## Gridrunner

- id: gridrunner
- year: 1982
- machines: VIC-20, Commodore 64, Atari 8-bit
- by: Jeff Minter (Llamasoft)

### Summary
A fast shooter on a grid: droid chains wind down from above while zappers fire across from the edges

### Plaque
Gridrunner made Llamasoft's name. Written for the unexpanded VIC-20 in 1982, reportedly in about a week, it puts a
small ship on a glowing grid against chains of droids and two zappers that sweep the edges. Sold in America by HES,
it topped the US computer game chart in April 1983 and began a series that is still running.

### About
Gridrunner is a fixed-screen shooter. The player's ship moves freely over the lower part of a grid and fires
upwards. Chains of droids enter at the top and wind down the grid in zig-zags, as the segments do in Atari's
Centipede; pods on the grid stand in their way and in the ship's. Two zappers patrol the edges of the grid, one along
the bottom and one down the side, and fire pulses along their lines: where the lines cross is no place to be. A
level ends when every droid squad is destroyed.

Wikipedia records that the game was written for the unexpanded VIC-20 over a single week, that Centipede was its
starting point though "it plays much faster", and that its name came from posters for the film Blade Runner. A study
of its code by mwenge puts the work at under two weeks in the autumn of 1982, when Minter was twenty, and notes that
the whole program is 3,585 bytes long. Human Engineered Software (HES) published it in the United States on
cartridge, and in April 1983 it topped the US computer game sales chart. Wikipedia calls it Minter's first commercial
success in both countries.

Versions followed for the Commodore 64 and the Atari 8-bit computers, and others converted it to the ZX Spectrum,
PET and Dragon 32. Its direct sequel is Matrix (1983). The series continues through Voidrunner, Super Gridrunner,
Gridrunner++, Gridrunner Revolution, Gridrunner for iOS and the Gridrunner of Minotaur Arcade Volume 1, all of which
have tiles in this collection.

### How to play
- Move anywhere in the lower part of the grid and keep firing upwards.
- Shoot the droid chains as they wind down. Clear every squad to finish the level.
- Watch the two zappers on the edges. Each fires along its own line; leave the row or column before the pulse comes.
- Pods block your shots and your way. Shoot them out before they crowd you.

### Controls
- {LS} / d-pad: move. With Enhanced on, a light push or a tap of the d-pad moves the ship one cell; a hard push
  moves it fast in eight directions
- {A}: fire (also {B}, {X}, {RB}, {RT} unless changed in the menu)
- {START}: the game's start key
- {BACK}: our menu (the game pauses)
- Title: {A} starts
- Keyboard: the keys go to the machine itself and the game is played with the joystick, so a pad is needed; Esc
  opens our menu, F11 is full screen

### Versions
- **VIC-20 (1982), enhanced** - the HES cartridge on our VIC-20. Smooth motion, the grid stick, run-ahead to cut
  input lag, an even pace, and the original's slowdown removed: on a real VIC-20 the game drops to about half speed
  and lurches while the zappers' beams are drawn.
- **Commodore 64 (1983), enhanced** - the original program on our Commodore 64, with the same additions.
- **Atari 8-bit (1983), enhanced** - the original disk on our Atari 800XL, with the same additions; the status
  line's flickering colour can be held steady.
- **Original** - any of the three with Enhanced mode switched off in its menu: the picture, pace, slowdown and a
  plain eight-way joystick as they were. Emulated copies (VICE, Atari800) are kept as the reference and are not
  offered on the tile.

### In this collection
- The three versions came with the Gridrunner Collection, folded into this one on 2026-12-14; its notes
  (docs/gridrunner) explain the machinery.
- The VIC-20 version is the HES cartridge (title: "BY JEFF MINTER! (C) 1982 H.E.S."), the owner's choice over
  Minter's tape original because it starts at once. It is the tape program rebuilt for a cartridge, 94 % identical,
  with its own title and a dozen small patches. The cartridge is an American (NTSC) release; one screen position is
  corrected when it is run as a PAL machine.
- The Commodore 64 version runs as a PAL machine and the VIC-20 as NTSC: in each case the slower of the two.
- A fix in our Commodore 64: the original could freeze in its own pause when the joystick, which shares lines with
  the keyboard on that machine, was read mid-change as the P key. Our machine no longer lets that happen.

### To check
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

### Sources
- src/catalogue.cpp (VIC-20 1982, C64 1983, Atari 8-bit 1983: Wikipedia; the cartridge's "(C) 1982 H.E.S.")
- src/games8.cpp (the three versions; the HES cartridge; CartFixes; NativeFreeRoutine: the laser's slowdown)
- src/retro8_main.cpp (ReadPad, the grid stick, InstallControls, InstallMenu: the Enhanced section)
- docs/gridrunner/GRIDRUNNER.md, docs/gridrunner/NOTES.md ("8-bit findings", "Enhanced mode", "Gridrunner C64
  'crash' = a phantom pause")
- NOTES.md ("The Gridrunner Collection folded in")
- https://en.wikipedia.org/wiki/Gridrunner (the week, Centipede, Blade Runner, the US chart, the ports and sequels)
- https://en.wikipedia.org/wiki/Jeff_Minter (the games list; "his first commercial success")
- https://github.com/mwenge/llamaSource/blob/main/GridrunnerTheLittleBlackBook.md (autumn 1982, under two weeks,
  3,585 bytes, the level tables)

---

<!-- andes_attack.md -->
## Andes Attack

- id: andes_attack
- year: 1982
- machines: VIC-20
- by: Jeff Minter (Llamasoft)

### Summary
Defender on a VIC-20, with llamas to protect in place of humanoids; its earlier form, Defenda, beside it

### Plaque
Andes Attack is the game Llamasoft was founded to sell: a version of the arcade game Defender for the VIC-20,
written by Jeff Minter in 1982. The ship flies over scrolling mountains and guards llamas from raiders. The tile
also holds Defenda, the same program under its first name and with Defender's own cast.

### About
Andes Attack is a side-scrolling shooter in the pattern of Williams' Defender. The ship flies left or right over a
mountain landscape that wraps round, faster the longer the stick is held, and fires along its line of flight. Aliens
come down to carry things off from the ground. Where Defender has humanoids, Andes Attack has llamas: as Wikipedia
puts it, "the player had to protect llamas instead of the humanoids from Defender". It needs a VIC-20 with an 8K
expansion.

Wikipedia calls it Llamasoft's first game. In an interview for the book "Halcyon Days", Minter says that he wrote it
during an illness, that Llamasoft was set up to sell it, and that it sold well in Britain; Human Engineered Software
published it in the United States as Aggressor.

Defenda, on the same tile, is the earlier form of the same program: 98 % of the code is the same. It opens with a
BASIC screen ("DEFENDA IS NOW LOADING") giving the points for lander, mutant, bomber, pod and baiter - Defender's
names - and its title credits it "by Jeff Minter". It has a skill level on the title and a smart bomb in play.

### How to play
- Push left or right to fly that way; the landscape scrolls under you. Up and down change height.
- Fire along your line of flight. Shoot the raiders before they lift the llamas (in Defenda, the humanoids) away.
- Defenda: you carry a few smart bombs, shown on the status line, for when the screen is too full.

### Controls
- {LS} / d-pad: fly
- {A}: fire (Andes Attack: also {B}, {X}, {RB}, {RT}; Defenda: also {B}, {RT}; all can be changed in the menu)
- {START}: the game's start key (Defenda: starts the game)
- {BACK}: our menu (the game pauses)
- Title: {A} starts
- Keyboard: the keys go to the machine itself and the game is flown with the joystick, so a pad is needed; Esc opens
  our menu, F11 is full screen

Defenda:
- {X}: on the title, step the skill level
- {Y} / {RB}: smart bomb
- {A}: passes the "NOW LOADING" screen
- Keyboard: F1 steps the skill level, F7 is the smart bomb, any key passes the loading screen

### Versions
- **Andes Attack - VIC-20 (1982), enhanced** - the game's own code on our VIC-20. The landscape scrolls two pixels
  every frame instead of jumping eight every few frames; the ship and the aliens glide; the pace is even. The
  original tears and loses its ship for a moment each time it redraws the screen; ours holds steady.
- **Defenda - VIC-20 (1982), enhanced** - the earlier form, with the same additions.
- **Original** - either version with Enhanced mode switched off in its menu. Emulated copies (VICE) are kept as the
  reference and are not offered on the tile.

### In this collection
- Andes Attack is the owner's image, the same byte for byte as the copy in Llamasoft's own emulator set of 1996.
  Defenda comes from that set, on the coverdisc of Retro Gamer issue 12 (2004).
- The two share one tile because they are near-twins; each keeps its own cover, saves and settings.
- Video: NTSC VIC-20 by default (the slower of the two).
- The Atari ST Andes Attack of 1988 is a different program and has its own tile.

### To check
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

### Sources
- src/catalogue.cpp (1982: Wikipedia; "AND DEFENDA, ITS EARLIER FORM"; the same code to 98 %)
- src/games8.cpp (both files; TileOf; the pass clock)
- src/retro8_main.cpp (CurrentScreenPad "defenda", DefendaLoadingShown, ReadPad, StartKey)
- disasm/andesattack_vic20.asm (our disassembly)
- NOTES.md ("Native Andes Attack VIC-20", "The Retro Gamer 12 coverdisc", "The coverdisc's early games, native",
  "Three tiles merged, three games added")
- https://en.wikipedia.org/wiki/Jeff_Minter (Llamasoft's first game; the llamas; Aggressor; a.k.a. Defenda)
- https://dadgum.com/halcyon/BOOK/MINTER.HTM (Halcyon Days: interview with Jeff Minter)

---

<!-- headbangers_heaven.md -->
## Headbangers Heaven

- id: headbangers_heaven
- year: 1983
- machines: ZX Spectrum
- by: Jeff Minter (Llamasoft)

### Summary
Chico the headbanger carries money bags under a rain of heavy metal hammers, and takes them on the head

### Plaque
Headbangers Heaven is one of the few ZX Spectrum games Jeff Minter wrote himself: "a game for the heavy metal
fiend", from 1983. Chico carries money bags across the screen while hammers fall. Blows to the head score points;
blows to the body knock him out; the red hammers are aspirin.

### About
Headbangers Heaven is a joke that works as a game. Chico is a headbanger, one of "a strange group of English youth"
as the instructions put it, who has found that he can bring his head "into repeated contact with heavy metal and
get money". He walks left and right along the foot of the screen, fetching money bags from the right and stacking
them on the left, while a shower of heavy metal hammers comes down.

The scoring turns the usual rule round. A hammer on the head is a bonus. A hammer on the body knocks Chico out. Ten
blows to the head give even Chico a headache, shown on a pain meter, and too much pain knocks him out as well. The
cure is to head the red hammers, which are "impregnated with asprin" - and the more pain he is in when he does, the
bigger the bonus. Chico has three attempts.

The game is written in Sinclair BASIC with a little machine code for the falling hammers, for the 48K Spectrum.
Its title reads "JEFF MINTER PRESENTS... A GAME FOR THE HEAVY METAL FIEND". The repo's catalogue dates it to 1983
from Spectrum Computing and notes a review in the first issue of Crash, February 1984.

### How to play
- Walk right to pick up a money bag, then left to stack it. Each bag stacked scores.
- Let hammers land on Chico's head for bonuses, never on his body.
- Watch the pain meter. Before it fills, catch a red hammer on the head: it clears the pain and pays more the worse
  the pain was.
- A body blow or too much pain costs one of three attempts.

### Controls
- {LS} / d-pad left, right: walk
- {START}: begin (the game's B key)
- {BACK}: our menu (the game pauses)
- Title: {A} begins, {Y} tells the story (the instructions)
- A new high score: type three initials on the keyboard; {A} enters a space
- Keyboard: the Spectrum's own keys - N left, M right, B to begin, I for the instructions; Esc opens our menu, F11
  is full screen

### Versions
- **ZX Spectrum (1983), enhanced** - the game's own program on our 48K Spectrum. Chico moves smoothly and his steps
  come evenly (in the original they alternate short and long); the hammers slide down instead of dropping a row at
  a time.
- **ZX Spectrum (1983), original** - the same version with Enhanced mode switched off in its menu. An emulated copy
  (Fuse) is kept as the reference and is not offered on the tile.

### In this collection
- The file is a snapshot from Llamasoft's own emulator set of 1996, taken from the coverdisc of Retro Gamer issue
  12 (2004).
- The game reads the keyboard only; the pad's directions and title buttons are ours.
- The Spectrum versions run at the machine's own 50 Hz.

### To check
- Year, publisher and the Crash review: from the catalogue's note of Spectrum Computing's entry 2263, which refused
  to be read for this draft. The review's verdict is not known here.
- The spelling "asprin" is the game's own.
- "Each bag stacked scores", and what a full stack does: read from the listing in outline, not played.
- The instructions also mention an extra headbanger (an extra attempt) and a rank at the end of a game; when they
  are given was not worked out.
- Keyboard: the keys listed are the Spectrum game's own (retro8 passes the PC keyboard to the machine).

### Sources
- src/catalogue.cpp (1983: "spectrumcomputing.co.uk (Llamasoft 1983)"; Crash 1, February 1984; the note "A GAME FOR
  THE HEAVY METAL FIEND")
- src/games8.cpp (the file; the pass clock at line 600)
- src/retro8_main.cpp (CurrentScreenPad "headbangers_heaven", StartKey)
- disasm/headbangers_heaven_zx.bas (the game's listing: its story and rules, quoted above)
- NOTES.md ("Three tiles merged, three games added", "Headbangers Heaven native: hbh_view")
- https://en.wikipedia.org/wiki/Jeff_Minter (Headbangers Heaven, ZX Spectrum, 1983)
- https://en.wikipedia.org/wiki/Llamasoft:_The_Jeff_Minter_Story (Headbangers Heaven among its Spectrum games)

---

<!-- amc.md -->
## Attack of the Mutant Camels

- id: amc
- year: 1983
- machines: Commodore 64, Atari 8-bit
- by: Jeff Minter (Llamasoft)

### Summary
A lone jet against giant camels marching on your base: the first of Llamasoft's camel games

### Plaque
Attack of the Mutant Camels sends a small jet against camels as tall as the screen, each needing dozens of shots to
stop before it reaches the base. Released in 1983, it gave Llamasoft its best-known beasts. The Commodore 64 and
Atari versions here are two different games on the same idea.

### About
On the Commodore 64 the game is a horizontally scrolling shooter. The player's jet flies over a landscape in which
giant camels walk steadily towards the home base. Each camel takes several dozen hits, and spits fireballs back. If
a camel reaches the base the game is lost. When the last camel of a sector falls, the jet goes through a hyperspace
run, dodging fast missiles, to the next and harder sector. Wikipedia notes its likeness to the Atari 2600 game The
Empire Strikes Back, "with AT-AT walkers replaced by giant camels".

The Atari 8-bit game of the same name and year is not a conversion. It is its own program: a jet over smoothly
scrolling pyramids, a camel built from double-size sprites, a shield that collisions wear down, a camel radar under
the score, and hyperwarps between waves. Its title screen announces "YAK THE HAIRY PRESENTS LLAMASOFT'S CLASSIC
BLAST" and offers a number of players, a difficulty and a bullet power.

Reviews of the day, as quoted on Wikipedia, were warm: Commodore User called it "skilfully-designed"; Home Computing
Weekly praised sound and graphics but found it "perhaps a little too difficult!" In 2011 it was chosen for the
Smithsonian's exhibition "The Art of Video Games". The title was also used in the United States for an unrelated
game from the Gridrunner series, which the repo's notes identify as Matrix. Revenge of the Mutant Camels followed in
1984.

### How to play
- Fly left or right to chase the camels; the radar (Atari) or the landscape tells you where they are.
- Pour fire into a camel until it falls. Dodge what it spits.
- Stop every camel before it walks to your base.
- After the last camel, steer through the hyperspace run without hitting anything.
- Atari: collisions cost shield, shown under the score.

### Controls
- {LS} / d-pad: fly
- {A}: fire (also {B}, {X}, {RB}, {RT} unless changed in the menu)
- {START}: the game's start key
- {BACK}: our menu (the game pauses)
- Title: {A} starts
- Keyboard: the keys go to the machine itself and both games are flown with the joystick, so a pad is needed; Esc
  opens our menu, F11 is full screen

Atari 8-bit, on the title:
- {X}: number of players
- {Y}: difficulty
- {LS} right: the bullets' power
- {A}: start

### Versions
- **Commodore 64 (1983), enhanced** - the game's own code on our Commodore 64. The mountains scroll two or three
  pixels every frame instead of eight at a time, the jet glides, and the pace is even.
- **Atari 8-bit (1983), enhanced** - the Atari game on our Atari 800XL. Its own picture is already smooth and is
  shown as the machine draws it; the title's hidden options are marked "(X)" and "(Y)".
- **Original** - either version with Enhanced mode switched off in its menu. Emulated copies (VICE, Atari800) are
  kept as the reference and are not offered on the tile.

### In this collection
- Commodore 64: the owner's image, the same byte for byte as the original kept with mwenge's commented source.
  The game reads joystick port 1.
- Atari 8-bit: the original program from mwenge's repository, with no crack text in it.
- Both run as PAL machines by default, the slower of the two standards: the Atari game scrolls 17 % slower on PAL.

### To check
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

### Sources
- src/catalogue.cpp (C64 and Atari 8-bit 1983: Wikipedia; series: Mutant Camels, Defender-likes)
- src/games8.cpp (both versions: the files, port 1, "a game of its own, not the C64's", SlowerOnPal)
- src/retro8_main.cpp (AmcA8TitleShown / AmcA8TitleText, CurrentScreenPad, InstallControls)
- reference/attackofthemutantcamels (mwenge's commented sources, C64 and Atari)
- NOTES.md ("Native Attack of the Mutant Camels (C64)", "AMC: the ship's glide", "Attack of the Mutant Camels, Atari
  8-bit", "Native versions of the 2026-12-13 games", "The Retro Gamer 12 coverdisc")
- https://en.wikipedia.org/wiki/Attack_of_the_Mutant_Camels (the play, the likeness, the reviews, the Smithsonian,
  the US use of the title, the sequel)
- https://en.wikipedia.org/wiki/Jeff_Minter (the games list)

---

<!-- laser_zone.md -->
## Laser Zone

- id: laser_zone
- year: 1983
- machines: VIC-20, Commodore 64
- by: Jeff Minter (Llamasoft)

### Summary
Two guns on two edges of the screen, one joystick for both, and aliens coming at each

### Plaque
Laser Zone gives the player two guns at once: one runs along the bottom of the screen and fires up, the other runs
down the side and fires across. A single joystick moves both, so the player must think along two axes at the same
moment. Llamasoft released it for the VIC-20 and the Commodore 64 in 1983.

### About
The playfield is a square with a gun on two of its edges. Left and right move the bottom gun; up and down move the
side gun; fire shoots both. Aliens cross the field towards each gun's lane, and one that reaches a lane turns and
runs along it. There is also a diagonal shot: hold fire and push up and right, and the bottom gun stays put and
fires diagonally; fire with down and left does the same for the side gun. C64-Wiki warns that the diagonal shot
can destroy the player's own other gun.

The VIC-20 game needs an 8K expansion. The Commodore 64 version adds a title screen of options: solo or
competition, individual or co-operative play - in which each player has one gun - a starting level from 1 to 9, and
one or two joysticks. C64-Wiki's account of the manual describes waves of differently shaped ships, a satellite
that fires on both guns, and a limited stock of "electro bolts" that clear the screen.

Laser Zone came out in the same year as Attack of the Mutant Camels and Matrix. It was the first game given a
native version in this collection, and both its machines are in "Llamasoft: The Jeff Minter Story".

### How to play
- Think of the stick as two controls: left / right is the bottom gun, up / down is the side gun.
- Fire shoots both guns. Line each one up with what is coming at it.
- Stop the aliens before they reach a gun's lane: once there they run along it.
- The diagonal shot: hold fire, then push up-right (bottom gun) or down-left (side gun). Mind your other gun.
- VIC-20: the guns take turns to fire, and a gun fires only when it sits squarely in a cell.

### Controls
- {LS} / d-pad left, right: the bottom gun; up, down: the side gun
- {A}: fire both guns (also {B}, {X}, {RB}, {RT} unless changed in the menu)
- {A} held + {LS} up-right, or down-left: the diagonal shot
- {START}: the game's start key
- {BACK}: our menu (the game pauses)
- Keyboard: the keys go to the machine itself and the game is played with the joystick, so a pad is needed; Esc
  opens our menu, F11 is full screen

Commodore 64:
- Title: {LS} / d-pad up and down move an arrow through the options; {A} changes the option it points at, or
  starts the game on "PRESS FIRE TO BEGIN"
- Co-operative play, two pads: the second pad's stick and fire buttons are the second player's
- Co-operative play, one pad: {RS} moves the side gun and {RB} / {RT} fire it; {LS} and {A} keep the bottom gun
- Keyboard, on the title: F1, F3, F5 and F7 step the four options

### Versions
- **VIC-20 (1983), enhanced** - the game's own code on our VIC-20. Guns, shots and aliens glide in place of half-cell
  jumps; the pace is even; a gun let go half-way is carried on to a whole cell, so it can always fire; the diagonal
  shot is taken from a clear diagonal push.
- **Commodore 64 (1983), enhanced** - the game's own code on our Commodore 64. The guns move evenly (the original's
  move two or three pixels a frame by turns), the aliens glide, and the diagonal shot is helped in the same way.
- **Original** - either version with Enhanced mode switched off in its menu. Emulated copies (VICE) are kept as the
  reference and are not offered on the tile.

### In this collection
- Both files are the owner's images; the VIC-20 one is the same byte for byte as the copy in Llamasoft's own
  emulator set of 1996, and the Commodore 64 one is the same game in other packing.
- The Commodore 64 game reads player one on joystick port 1. Before our second-stick support nothing reached port
  2, so co-operative play had a dead gun; the arrow on its title is ours too, drawn in the game's own character set.
- Video: the VIC-20 runs as an NTSC machine by default and the Commodore 64 as PAL (in each case the slower).
- No disassembly existed for either version; ours are in disasm/ (not in git).

### To check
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

### Sources
- src/catalogue.cpp (VIC-20 and C64 1983: Wikipedia)
- src/games8.cpp (both versions; kC64Port1; the pass clocks)
- src/retro8_main.cpp (LzTitleShown / LzTitleArrow / LzTitleStep, LaserZoneSecondStick, LaserZoneAssist,
  InstallControls)
- disasm/laserzone_vic20.asm, disasm/laserzone_c64.asm (our disassemblies)
- NOTES.md ("Native Laser Zone VIC-20", "Native Laser Zone C64", "Laser Zone C64: the title's options on the pad",
  "Laser Zone: the pad's help, the C64 guns' glide", "The Retro Gamer 12 coverdisc")
- https://www.c64-wiki.com/wiki/Laser_Zone (the options, the diagonal shot, the electro bolts, the manual's story)
- https://en.wikipedia.org/wiki/Jeff_Minter (Laser Zone, VIC-20 / C64, 1983; C16, 1986)
- https://en.wikipedia.org/wiki/Llamasoft:_The_Jeff_Minter_Story (both versions in it)

---

<!-- traxx.md -->
## Traxx

- id: traxx
- year: 1983
- machines: VIC-20
- by: Jeff Minter (Llamasoft)

### Summary
Run the rails and close all 36 boxes of the grid in red while the pursuers hunt you down

### Plaque
Traxx is a maze-painting game for the VIC-20 from 1983. A runner travels the rails of a six-by-six grid, leaving a
red line behind; bring the line round a square and the box is closed. The pursuers cannot be killed, only avoided.
It is one of the less familiar Llamasoft games, and one of the more thoughtful.

### About
The screen is a grid of 36 squares on yellow rails. The player's runner moves along the rails and paints them red
behind it. To close a box, the runner must start from a corner on rail that is already red, run round three sides of
a square, and come back onto red rail at a corner. The box's outline then stays red for good and scores 30 points.
Close all 36 and the level is cleared.

The catch is the length of the line. It reaches only twelve cells - three sides of one square. Go further without
closing a box, or run back over the line somewhere else, and it switches off and is wiped back to yellow. So the
game is played one box at a time, each new box built against red that is already there, while the blue pursuers run
the rails after the runner. Touching one costs a life.

Traxx needs a VIC-20 with an 8K expansion and a British (PAL) machine: its screen is 25 columns by 30 rows, larger
than the VIC-20's usual picture. Its options screen sets the number of pursuers, the speed and one or two players;
the Centre for Computing History's record of the tape counts 81 skill levels. Wikipedia also lists a ZX Spectrum
version. Traxx is not among the games of "Llamasoft: The Jeff Minter Story".

### How to play
- It is all about drawing boxes. Each level starts with one red stretch under you: build from it.
- Start at a corner on red rail, run round three sides of a square, and step back onto red at a corner. The box
  closes.
- The red line only reaches 12 cells. Go further, or cross your own line, and it is wiped. Draw one box at a time,
  next to red you already have.
- The runner moves only while you hold the stick, and only along the rails.
- The pursuers cannot be killed. Dodge them.

### Controls
- {LS} / d-pad: run along the rails. With Enhanced on, a turn pushed early is taken at the next crossing
- {BACK}: our menu (the game pauses)
- Options screen: {X} number of pursuers, {Y} speed, {B} number of players, {A} starts
- Keyboard: the keys go to the machine itself and the runner is moved with the joystick, so a pad is needed; on the
  options screen F1, F3 and F5 step the three options; Esc opens our menu, F11 is full screen

### Versions
- **VIC-20 (1983), enhanced** - the game's own code on our VIC-20. The runner and pursuers glide, the pace is even,
  and turns can be pushed early: in the original a push the runner cannot take where it stands stops it dead, so a
  turn has to be pushed exactly on the crossing.
- **VIC-20 (1983), original** - the same version with Enhanced mode switched off in its menu. An emulated copy
  (VICE) is kept as the reference and is not offered on the tile.

### In this collection
- The file is the owner's download of 2026-12-13, a clean copy; the copy in Llamasoft's own emulator set of 1996
  (on the coverdisc of Retro Gamer issue 12, where it is misnamed "Rraxx") is the same, byte for byte.
- It always runs as a PAL VIC-20: on an NTSC machine its tall screen runs off the picture. The menu offers no video
  choice for it.
- The options screen's three rows are relabelled X, Y and B in place of F1, F3 and F5.
- The launcher's info panel and docs/howto/traxx.md carry the same rules, worked out from the game's code.

### To check
- The arcade game Traxx follows: it is commonly described as an Amidar or Painter type; a library article found in
  a search calls it "a Painter clone". No source was read at first hand, so the text above names none.
- The ZX Spectrum Traxx (Wikipedia's list): who wrote it and who published it.
- "81 skill levels" is the Centre for Computing History's record of the tape; in the game it is nine settings of
  pursuers by nine of speed.
- What {START} does: it sends F1, which on the options screen is the number of pursuers.
- "One of the less familiar ... one of the more thoughtful" in the plaque is the writer's judgement, for the owner to
  keep or cut.
- A corner bonus exists in the code ("corner bonus checks" in the notes); its rule was not worked out.

### Sources
- src/catalogue.cpp (1983: Wikipedia; HowTo "traxx")
- docs/howto/traxx.md (the rules, checked against the game's code and scripted runs)
- src/games8.cpp (the file; PAL only; the pass clock)
- src/retro8_main.cpp (TraxxOptionsShown / TraxxOptionsText, TraxxEarlyTurn, CurrentScreenPad "traxx")
- disasm/traxx_vic20.asm (our disassembly)
- NOTES.md ("The owner's downloads of 2026-12-13", "Native versions of the 2026-12-13 games", "The Retro Gamer 12
  coverdisc", "The catalogue": not in The Jeff Minter Story)
- https://en.wikipedia.org/wiki/Jeff_Minter (Traxx, VIC-20 / ZX Spectrum, 1983)
- https://www.computinghistory.org.uk/det/2541/Traxx/ (the tape: Llamasoft, 1983, 81 skill levels, 1 or 2 players)

---

<!-- matrix.md -->
## Matrix

- id: matrix
- year: 1983
- machines: VIC-20, Commodore 64, Commodore 16 / Plus/4
- by: Jeff Minter (Llamasoft)

### Summary
Gridrunner 2: the grid shooter again with more room, more enemy types and a good deal more going on

### Plaque
Matrix, subtitled Gridrunner 2, followed Gridrunner within a year. The ship, the grid, the droid chains and the
zappers along the edges all return, with new kinds of enemy and a scrolling background added to them. In America it
was sold, confusingly, under the name of another Llamasoft game: Attack of the Mutant Camels.

### About
Matrix keeps the frame of Gridrunner: a ship on the lower part of a grid, firing up at squads of droids that wind
down from the top, with zappers along the edges firing across. Wikipedia sums up the change as "new enemy types and
a scrolling background". The routines of the game's code name some of the additions: camels, handled together with
the zappers' laser shots, and a "deflexor". The VIC-20 version needs an 8K expansion, where Gridrunner had needed
none.

Llamasoft published it in Britain in 1983 for the VIC-20 and the Commodore 64. In the United States, according to
Wikipedia, it was released as Attack of the Mutant Camels - the name of a different Llamasoft game of the same year.
The coverdisc of Retro Gamer issue 12, which carries Llamasoft's own 1996 set of files, has the VIC-20 Matrix under
exactly that name.

The Commodore 16 and Plus/4 version is a conversion by Aaron Liddiment, published in 1986. Its grid is two rows
taller than the Commodore 64's and it adds a colour cycle of its own. The series went on to Voidrunner in 1987.

### How to play
- As Gridrunner: move over the lower grid, fire upwards, destroy every droid squad to end the level.
- Keep out of the zappers' lines when they fire.
- Expect more than Gridrunner gave you: new kinds of enemy appear as the levels go on.

### Controls
- {LS} / d-pad: move. With Enhanced on, a light push or a tap of the d-pad moves the ship one cell; a hard push
  moves it fast in eight directions
- {A}: fire (also {B}, {X}, {RB}, {RT} unless changed in the menu)
- {START}: the game's start key
- {BACK}: our menu (the game pauses)
- Title: {A} starts
- Keyboard: the keys go to the machine itself and the game is played with the joystick, so a pad is needed; Esc
  opens our menu, F11 is full screen

Commodore 16 / Plus/4:
- Entering a name for the high score table: one push of the stick is one move of the cursor or one letter

### Versions
- **VIC-20 (1983), enhanced** - the original program on our VIC-20: smooth motion, the grid stick, run-ahead, an even
  pace, and the original's slowdown while the zappers' beams are drawn removed.
- **Commodore 64 (1983), enhanced** - the original program on our Commodore 64, with the same additions. Its game
  speed is set to 90 % by default (the menu restores 100 %).
- **Commodore 16 / Plus/4 (1986), enhanced** - Aaron Liddiment's conversion on our Plus/4, with the same additions
  and its scrolling grid drawn four times finer.
- **Original** - any of the three with Enhanced mode switched off in its menu. Emulated copies (VICE) are kept as
  the reference and are not offered on the tile.

### In this collection
- The three versions came with the Gridrunner Collection, folded into this one on 2026-12-14.
- Commodore 64: the original program kept with mwenge's disassembly (a TOSEC copy hangs). VIC-20: the same, byte for
  byte, as mwenge's original and as the coverdisc's file.
- Commodore 16: our file carries a cracker's header of 1988 ("CST"); no clean copy was found. It needs the 64K of a
  Plus/4 and runs as a PAL machine only: on NTSC, fire never leaves its title.
- The Commodore 64 speed: at the original's speed the owner found the enemies "hard to keep up with"; measurement
  showed ours matched the original, so the slower default is a choice, in line with the collection's "slower over
  faster".
- Video: the Commodore 64 runs as a PAL machine by default and the VIC-20 as NTSC (in each case the slower).

### To check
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

### Sources
- src/catalogue.cpp (VIC-20 and C64 1983: Wikipedia; C16 1986: Aaron Liddiment's conversion; "GRIDRUNNER 2")
- src/games8.cpp (the three versions; NativeSpeed: Matrix C64 at 90 %; NativeFreeRoutine; TapScreen; the C16 notes)
- src/retro8_main.cpp (ReadPad, the grid stick, InstallControls, InstallMenu)
- docs/gridrunner/GRIDRUNNER.md, docs/gridrunner/NOTES.md ("8-bit findings", "Native Matrix C16", "Game speed")
- reference/matrix (mwenge's disassembly)
- NOTES.md ("The Gridrunner Collection folded in", "The Retro Gamer 12 coverdisc")
- https://en.wikipedia.org/wiki/Gridrunner (Matrix: new enemy types, a scrolling background, its US title)
- https://en.wikipedia.org/wiki/Jeff_Minter (the games list)
- https://www.computinghistory.org.uk/det/68730/Matrix-Gridrunner-2/ (the VIC-20 tape: Llamasoft, 1983)

---

<!-- hover_bovver.md -->
## Hover Bovver

- id: hover_bovver
- year: 1983
- machines: C64, Atari 8-bit
- by: Jeff Minter (Llamasoft); Atari 8-bit version by Aaron Liddiment

### Summary
Mow every lawn with a borrowed mower before the neighbour takes it back, with your dog to hold him off

### Plaque
A lawn-mowing maze game for the Commodore 64, later the Atari 8-bit. You have borrowed the neighbour's mower and
must cut every square of grass before he takes it back, with your dog to hold him off. No shooting here: only
hedges, flowerbeds, an overheating engine and the tune Country Gardens.

### About
Hover Bovver is a maze game about mowing the lawn. The mower is borrowed, the neighbour wants it back, and he walks
straight at you for as long as the lawn takes. Cut every square of grass and the next garden follows. Lose the mower
and you borrow another - from Jim, then Tom, then Alf - until nobody is left to ask.

There is nothing to shoot. The dangers are domestic: hedges that block the way, flowerbeds that bring out the
gardener when mown, an engine that overheats if you rush, and a dog whose patience runs out. The music is an
arrangement by James Lisney of the folk tune "Country Gardens".

The Commodore 64 game came first; the Atari 8-bit version followed a year later, programmed by Aaron Liddiment.
Llamasoft returned to the idea in 2002 with Hover Bovver 2, which has its own place in this collection.

### How to play
- Mow every square of grass on the screen to finish the lawn.
- The mower starts slowly and gathers speed while you hold one direction. Hedges stop it.
- The neighbour always heads straight for you. If he catches you, the mower is taken away and you borrow the next
  one. When no mower is left, the game is over.
- Mowing flowers brings out the gardener, who chases you too (he will not walk over flowerbeds).
- Going fast heats the engine. If the heat gauge fills, the mower stops until it cools - usually long enough to be
  caught.
- Fire sets the dog on whoever is chasing you: they run off or freeze. It works while the Dog Loyalty meter lasts.
- The Dog Tolerance meter falls slowly. At zero the dog goes for the mower, and a bite overheats it at once. Running
  the dog over empties the meter immediately.

### Controls
- {LS} / d-pad: steer the mower
- {A} (also {RB}, {RT}): fire - set the dog on your pursuer
- {BACK}: our menu (the game pauses)

Commodore 64:
- On the title: {A} opens the options screen
- On the options screen: {X} entry lawn, {Y} players, {B} sticks; {A} or {START} begins
- Enhanced: {A} during the "PLAYER ONE" tune or the scene where the mower is fetched skips to the lawn
- Keyboard: F1 / F3 / F5 set the options, F7 begins

Atari 8-bit:
- On the options screen: {A} entry lawn, {X} players, {Y} sticks; {START} plays
- In play: {LB} turns the tune on or off
- Keyboard: M turns the tune on or off

Both: Esc opens our menu, F11 switches full screen.

### Versions
- **C64 (1983), enhanced** - the original program on our own Commodore 64: the mower and the chasers glide between
  their steps, the pace is even (in the original the chasers quicken by about a fifth whenever the stick is let go),
  and the opening scenes can be skipped.
- **C64 (1983), original** - the same version with Enhanced mode switched off in its menu: the game as it was.
- **Atari 8-bit (1984), enhanced** - Aaron Liddiment's version on our own Atari, with the pad's buttons on its
  options screen.
- **Atari 8-bit (1984), original** - the same version with Enhanced mode switched off in its menu: the game as it was.

### In this collection
- The C64 program is the one from the owner's set of images; unpacked, it is the same program as the one in
  mwenge's published disassembly, and the same game as the copy in Llamasoft's own 1996 emulator set.
- The Atari disk comes from Jeff Minter's own site and is byte for byte the one in Llamasoft's 1996 set. Its title
  text was rewritten by a cracking group ("THE J.R.P.A. PRESENTS ..."); it is kept as it is (the owner's
  decision: the disk is the one Jeff Minter gives out himself).
- Both machines run as PAL (50 pictures a second), the slower of the two standards for this game.
- The options screens are rewritten to name the pad's buttons beside the original keys.
- Not included: the 2002 Windows remake published by Idigicon and the 2018 Intellivision version, neither of them
  Llamasoft's own work.

### To check
- Versions: the "original" lines were corrected after the draft - the tile offers only our own machine's
  version, and "original" is its Enhanced mode switched off (the emulated copy is not on the tile). What stays
  on with Enhanced off (pad buttons, bug fixes) should be confirmed per game.
- The year: Wikipedia gives C64 1983 and Atari 8-bit 1984; the comment in src/games8.cpp says "1984, C64".
- Aaron Liddiment as the Atari version's programmer rests on Wikipedia alone.
- The player's name and the neighbour's are not given here: the original inlay was not read.
- Whether the keyboard alone can steer (the code passes keys to the machine's keyboard; the joystick is the pad).
- Whether the Dog Loyalty / Dog Tolerance rules are the same on the Atari.

### Sources
- src/catalogue.cpp (years and their sources), src/games8.cpp (versions, files, the Atari disk's title)
- src/retro8_main.cpp (HbOptionsShown, HbOptionsText, CurrentScreenPad, StartKey, ReadPad: the controls)
- NOTES.md: "Native Hover Bovver (C64)", "Hover Bovver: the options screen's pad keys, the mower scene's skip",
  "The owner's downloads of 2026-12-13", "Native versions of the 2026-12-13 games", "The Retro Gamer 12 coverdisc"
- https://en.wikipedia.org/wiki/Hover_Bovver (the rules, the music, the Atari version, the later versions)
- https://en.wikipedia.org/wiki/Jeff_Minter (the list of games: years and machines)

---

<!-- metagalactic_llamas.md -->
## Metagalactic Llamas Battle at the Edge of Time

- id: metagalactic_llamas
- year: 1983
- machines: VIC-20, C64
- by: Jeff Minter (Llamasoft); C64 version by Aaron Liddiment and Jeff Minter

### Summary
A llama defends its outpost from descending spiders with shots that bounce off the walls

### Plaque
A fast single-screen shooter written for the unexpanded VIC-20, with a Commodore 64 version the year after. A lone
llama guards an outpost against spiders coming down on threads. Its shots rebound from the screen's edges and from
a barrier the player moves, so every shot is a matter of angles.

### About
Metagalactic Llamas Battle at the Edge of Time - Meta-Llamas for short - puts a llama on the floor of an outpost
under attack by cyborg spiders. The spiders come down on threads from the top of the screen. One that reaches the
bottom, or has its thread shot through, becomes a weeviloid and runs along the floor at the llama.

What sets the game apart is its shot. The llama's laser spit bounces off the edges of the screen, and off a
horizontal force field which the player raises and lowers. Moving the field changes where the shot comes back down,
so spiders can be picked off early and high. The llama cannot shoot itself.

The VIC-20 game fits in the machine's bare 3.5K with no memory expansion; mwenge, who disassembled it, calls it
"an extremely compact game". The Commodore 64 version is a port of that code: it even writes its sound to the
VIC-20's sound registers, and a small routine turns them into C64 sound.

### How to play
- Shoot every spider before it reaches the floor. Each level has a set number to clear.
- Your shots bounce. Raise or lower the force field to change the angle they come back at.
- A spider that lands, or whose thread is cut, turns into a weeviloid that chases you along the floor. One is
  manageable; two are trouble.
- The title screen sets the starting level: later levels send the spiders faster and several at a time.

### Controls
- {LS} / d-pad: move the llama; up / down move the force field
- {A} (also {B}, {X}, {RB}, {RT}): fire
- {BACK}: our menu (the game pauses)

C64:
- On the title: {A} or {START} one player, {Y} two players, {X} the starting level
- High-score name: {LS} / d-pad up / down change the letter, right the next letter, left deletes, {A} ends
- Keyboard: F1 starting level, F5 one player, F7 two players; letters type the name

VIC-20:
- On the title: {A} or {START} begins, {X} the starting level
- Keyboard: F1 starting level, F7 begins

Both: Esc opens our menu, F11 switches full screen.

### Versions
- **VIC-20 (1983), enhanced** - the original program on our own VIC-20: the llama, the field, the shots and the
  spiders glide between cells, and the pace is even (the original runs about two and a half times faster on a quiet
  screen than a busy one).
- **VIC-20 (1983), original** - the same version with Enhanced mode switched off in its menu: the game as it was.
- **C64 (1984), enhanced** - the C64 version on our own Commodore 64: sprites glide, the title's scrolling text moves
  a pixel a frame, even pace.
- **C64 (1984), original** - the same version with Enhanced mode switched off in its menu: the game as it was.

### In this collection
- The VIC-20 program (3586 bytes, for an unexpanded machine) is the same file as the one in mwenge's disassembly
  and in Llamasoft's own 1996 emulator set.
- The C64 program comes from a GameBase archive entry marked uncracked, with no trainers; it is also the one in
  Llamasoft's 1996 set.
- Each version has its own cover in the launcher.
- The title screens and the C64's high-score entry are rewritten to name the pad's buttons.
- Not included: the ZX Spectrum and Atari 8-bit versions, which were conversions by others.

### To check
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

### Sources
- src/catalogue.cpp (years, sources), src/games8.cpp (versions, files, pace), src/launcher.cpp (the tile)
- src/retro8_main.cpp (StartKey, CurrentScreenPad, MllNameStick: the controls)
- NOTES.md: "New C64 images", "Native Metagalactic Llamas (C64)", "The owner's downloads of 2026-12-13", "Native
  versions of the 2026-12-13 games", "The Retro Gamer 12 coverdisc"
- https://everygamegoing.com/larticle/gameplay-vic20-metagalactic-llamas-battle-at-the-edge-of-time/4345
  (Personal Computer News 55, 31 March 1984: how it plays)
- https://github.com/mwenge/llamaSource ("An extremely compact game")
- https://en.wikipedia.org/wiki/Jeff_Minter (the list of games: VIC-20 1983, C64 1984, "Meta-Llamas")

---

<!-- rmc.md -->
## Revenge of the Mutant Camels

- id: rmc
- year: 1984
- machines: C64
- by: Jeff Minter (Llamasoft)

### Summary
The camel fights back: a side-scrolling shooter through 42 waves of telephone boxes, sheep and worse

### Plaque
In Attack of the Mutant Camels the player shot the camels. Here the player is the camel, walking across a scrolling
landscape through 42 waves of unlikely enemies - telephone boxes, exploding sheep, skiing kangaroos. Written in
about two months in 1984, it turned the earlier game on its head.

### About
Revenge of the Mutant Camels is a horizontally scrolling shooter for the Commodore 64 and a sequel of sorts to
Attack of the Mutant Camels. In the first game the giant camels were the enemy; in this one the player controls a
camel, which walks across the landscape, jumps and shoots.

Each wave brings a different attacker, and their variety is the game's character: British telephone boxes, Polo
mints, exploding sheep, skiing kangaroos, men on flying toilets, the jet from the earlier game, and a wave of Jeff
Minters. There are 42 waves, and the game can be finished: after the last, a message of thanks for saving camelkind
appears briefly and the game begins again.

According to Wikipedia the game was written over about two months, with the attack waves sketched in a notebook on
a holiday in Crete. Jeff Minter returned to it twice: an enhanced version for the Atari ST and Amiga in the early
1990s (the ST one has its own tile here), and Return of the Mutant Camels in 1987.

### How to play
- Walk the camel across the landscape and shoot what comes at it. The status line counts down the distance to the
  next zone ("NEXT ZONE .. KM").
- Each zone has its own kind of enemy with its own way of moving: learn each one.
- The second status line, "NEUTRONIUM STATUS", is the camel's protection. When it is gone, so is the camel.
- There are 42 waves in all.

### Controls
- {LS} / d-pad: walk left / right, jump
- {A} (also {B}, {X}, {RB}, {RT}): fire
- {START}: the F1 key
- {BACK}: our menu (the game pauses)
- Keyboard: the Commodore 64's own keys reach the game; Esc opens our menu, F11 switches full screen

### Versions
- **C64 (1984), enhanced** - the original program on our own Commodore 64: the camel, the enemies and the skyline
  glide between the game's steps (most things in the original move every other frame), and the pace is even.
- **C64 (1984), original** - the same version with Enhanced mode switched off in its menu: the game as it was.

### In this collection
- PAL only: on an NTSC machine the game's display routine never draws the landscape, the camel or the sprites.
- The file is the owner's image "RevOTMC" (38916 bytes), the program mwenge's disassembly is made from.
- The Atari ST version of 1991 is a separate tile (Revenge of the Mutant Camels, Atari STE / TT).
- Not included: the Atari 8-bit conversion by S. A. Riding, the Amiga and PC versions.

### To check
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

### Sources
- src/catalogue.cpp (year, series), src/games8.cpp (versions, PAL only, pace), src/launcher.cpp (the tile)
- src/retro8_main.cpp (ReadPad, StartKey: the controls)
- reference/revengeofthemutantcamels/src/revengecamels.asm (the status lines' text)
- NOTES.md: "Native Revenge of the Mutant Camels (C64)", "Revenge of the Mutant Camels: sprites glide", "The Retro
  Gamer 12 coverdisc"
- https://en.wikipedia.org/wiki/Revenge_of_the_Mutant_Camels (the game, its waves, its writing, later versions)

---

<!-- hellgate.md -->
## Hellgate

- id: hellgate
- year: 1984
- machines: VIC-20, C64
- by: Jeff Minter (Llamasoft)

### Summary
Four laser cannons on the sides of a square, two of them mirroring the other two, against everything inside

### Plaque
A square gate with a laser cannon on each side. The player moves two of them; the other two mirror the movement, and
all four fire inwards at once. One of Jeff Minter's last VIC-20 games, quick and unusual, with one firm rule from
its manual: do not shoot the goats.

### About
Hellgate is a single-screen shooter built on one idea. The Gate is a square of four tracks with a laser cannon on
each. The player controls the yellow cannons on the bottom and left tracks; the cannons opposite are "slaves" that
reflect the movement - move the bottom one right and the top one goes left, move the left one down and the right one
goes up. A cannon that runs off the end of its track comes back on at the other end. Fire, and all four shoot into
the Gate, where the enemy droids appear.

The manual's story has the Gate built near Pluto to catch a Zzyaxian fleet as it leaves hyperspace. In play it is a
game of covering the whole square with crossing lines of fire while keeping every cannon out of harm's way: the
cannons share one fate, and if one is hit they all go.

mwenge, who disassembled the VIC-20 game, describes it as one of Minter's later VIC-20 games and not very well
known, and singles out "its innovative gameplay and sheer frenetic pace". The Commodore 64 version is the VIC-20's
code carried over.

### How to play
- Aliens materialise in the centre of the Gate. Keep fire sweeping across it.
- A cannon that fires while standing still heats up; the gauge at the bottom shows it. Keep moving and you never
  need to stop firing.
- Plasma zaps are the smart bombs, and they fire themselves: when something hits a cannon and you have a zap left,
  everything on screen is destroyed instead. Each wave cleared gives two more, up to nine.
- Zappers cannot be shot. They pulse through colours, and when they turn white they fire a bolt that destroys any
  cannon in its line - plasma zaps or not.
- Some aliens split into more when shot.
- Goats sometimes run across the Gate from the left. Each one that gets across unharmed is worth 5000 points. The
  manual: "Goats are nice. Be kind to them."
- There are twenty levels; the twentieth goes on for ever.

### Controls
- {LS} / d-pad: left / right move the bottom cannon (the top one mirrors); up / down move the left cannon (the
  right one mirrors)
- {A} (also {B}, {X}, {RB}, {RT}): fire all four cannons; on the title, opens the options page and starts
- {START}: the F1 key - on the options page, raises the start level
- High-score initials: left / right change the letter, {A} enters it
- {BACK}: our menu (the game pauses)
- Keyboard: F1 start level, F3 one or two players; Esc opens our menu, F11 switches full screen

### Versions
- **VIC-20 (1984), enhanced** - the original program on our own VIC-20 (8K expansion): cannons, bullets and enemies
  glide in half-cell steps, and the pace is even.
- **VIC-20 (1984), original** - the same version with Enhanced mode switched off in its menu: the game as it was.
- **C64 (1984), enhanced** - the C64 version on our own Commodore 64, with the same treatment.
- **C64 (1984), original** - the same version with Enhanced mode switched off in its menu: the game as it was.

### In this collection
- The VIC-20 version runs as PAL only: its tall 25 x 30 screen runs off the picture of an NTSC VIC-20.
- The VIC-20 file is the same as the one in mwenge's disassembly and in Llamasoft's own 1996 emulator set. The C64
  file is the same game as the 1996 set's copy, packed differently.
- The C64 archive also holds a second file, "Hellgate_T" (part of a crack): it is not used.
- The C64 game uses 35 of the screen's 40 columns; the zoomed picture is centred on them.
- Not included: the Commodore 16 version, a conversion by another hand.

### To check
- Versions: the "original" lines were corrected after the draft - the tile offers only our own machine's
  version, and "original" is its Enhanced mode switched off (the emulated copy is not on the tile). What stays
  on with Enhanced off (pad buttons, bug fixes) should be confirmed per game.
- The manual read is the Commodore 64's. Whether the VIC-20 game has the same options page (F1 level, F3 players),
  the same twenty levels and the same goat bonus was not checked.
- F3 (one or two players) has no pad button in the code; whether that is wanted.
- Whether the keyboard alone can play (the joystick is the pad).
- The release order of the two versions within 1984.

### Sources
- reference/hellgate/Hellgate_1984_Manual.pdf (Llamasoft's manual for the CBM 64 version: the story, the cannons,
  heat, plasma zaps, zappers, goats, levels, options; the quotation)
- src/catalogue.cpp (years), src/games8.cpp (versions, files, PAL only, the C64's columns)
- src/retro8_main.cpp (ReadPad, StartKey: the controls)
- NOTES.md: "Native Hellgate VIC-20 and C64", "The Retro Gamer 12 coverdisc"
- https://github.com/mwenge/llamaSource (mwenge's description)
- https://en.wikipedia.org/wiki/Jeff_Minter (the list of games: VIC-20 / C64, 1984)

---

<!-- sheep_in_space.md -->
## Sheep in Space

- id: sheep_in_space
- year: 1984
- machines: C64
- by: Jeff Minter (Llamasoft)

### Summary
A flying sheep defends a planet with a sky above and a sky below, and must stop to graze

### Plaque
A scrolling shooter in the line of Defender, with two landscapes: one along the bottom of the screen and one upside
down along the top, each pulling the sheep's shots towards it. Between fights the sheep must land and graze. Its
ideas of gravity and two surfaces came back later in Iridis Alpha.

### About
Sheep in Space is a horizontally scrolling shooter for the Commodore 64. The player flies a small sheep over a
planet and must shoot down the aliens before they finish charging their "planet buster" gun. Clear them all and the
next level follows, with new terrain and a little more difficulty; Wikipedia counts 48 levels.

The screen has a landscape along the bottom and a second one, inverted, along the top. In the middle the sheep's
shots fly straight; near either surface they curve towards it, and the sheep itself slows down. The sheep also gets
hungry. It can land on patches of grass, on either surface, to graze: the stomach reading runs from BLOATED through
ADEQUATE and PECKISH to DIRE, and both overeating and starving cost a life. Grazing restores the shields too.

The game owes its outline to Defender and shares its several fields of gravity with Ancipital, written the same
year. mwenge, who disassembled it, calls it "a sort-of-predecessor to Iridis Alpha with many of the gameplay
components present". The title music is an arrangement by James Lisney of Bach's "Sheep May Safely Graze".

### How to play
- Shoot the aliens. If they are left alone they charge the planet buster; when the charge is complete the planet is
  lost.
- Near the top or the bottom surface your shots bend towards the ground. Use the bend to reach aliens close to it.
- Watch the STOMACH reading. Land on grass to eat when it falls towards FAMISHED; take off again before it reaches
  BLOATED.
- Grazing also puts your shields back.
- The options screen lets you start on a later level and with the planet buster already part charged.

### Controls
- {LS} / d-pad: fly the sheep
- {A} (also {B}, {X}, {RB}, {RT}): fire
- On the opening screen: {A} or {START} goes on to the options screen
- On the options screen: {X} players, {Y} the planet buster's starting charge, {B} the entry level; {A} starts
- {BACK}: our menu (the game pauses)
- Keyboard: F1 / F3 / F5 set the options, F7 leaves the opening screen; Esc opens our menu, F11 switches full
  screen

### Versions
- **C64 (1984), enhanced** - the original program on our own Commodore 64: the sheep, the enemies and both
  landscapes glide between the game's steps, the enemies' uneven steps are evened out, and the pace is even.
- **C64 (1984), original** - the same version with Enhanced mode switched off in its menu: the game as it was.

### In this collection
- No clean original of this game was found. The file is a cracked copy: "CRACKED BY .HCR." is on its opening
  screen. It has no trainers, it is the copy mwenge's disassembly is made from, and it is also the one in
  Llamasoft's own 1996 emulator set. It ships as it is, by the owner's decision.
- The options screen is rewritten to name the pad's buttons beside the function keys.
- The series filter lists it with the Defender games.

### To check
- Versions: the "original" lines were corrected after the draft - the tile offers only our own machine's
  version, and "original" is its Enhanced mode switched off (the emulated copy is not on the tile). What stays
  on with Enhanced off (pad buttons, bug fixes) should be confirmed per game.
- How landing and grazing are done on the stick (the manual was not read; only its scans are linked from mwenge's
  README).
- The 48 levels and the two-player mode: from Wikipedia, whose article is marked as needing more citations.
- What exactly happens when the planet buster is fully charged.
- Whether the keyboard alone can play (the joystick is the pad).

### Sources
- src/catalogue.cpp (year: "Wikipedia (New Scientist review, December 1984)"; series), src/games8.cpp (the file,
  the crack, pace)
- src/retro8_main.cpp (SisOptionsShown, SisOptionsText, CurrentScreenPad, StartKey: the controls)
- reference/sheepinspace/src/sheepinspace.asm (the stomach words, the title's credits, the options' text)
- NOTES.md: "New C64 images (owner 2026-12-10)", "Native Sheep in Space (C64)", "The Retro Gamer 12 coverdisc"
- https://en.wikipedia.org/wiki/Sheep_in_Space (the game, gravity, grazing, levels, music, influences)
- https://github.com/mwenge/llamaSource (mwenge's description)

---

<!-- ancipital.md -->
## Ancipital

- id: ancipital
- year: 1984
- machines: C64
- by: Jeff Minter (Llamasoft)

### Summary
A goat-like creature walks on all four walls of a hundred rooms, each with its own way out

### Plaque
A hundred rooms, and in every one of them any wall can be the floor. The Ancipital - Jeff Minter's two-legged,
goat-like creature - drops from wall to wall, shooting what lives in each room until its doors open. The creature
outlived the game: it returns as Cippy in Batalyx the year after.

### About
Ancipital is a game of a hundred rooms laid out on a ten-by-ten map. The player is the Ancipital, a creature that
stands on whichever wall it last landed on. Pushing away from the wall underfoot sends it falling to the wall
opposite; in mid-air, with fire held, the stick chooses which wall to fall towards. Every room is a box of walls
and ledges with its own inhabitants.

A room's doors start shut. Each is held by a count of hits, some by a colour lock as well, and a timer at the top
of the screen opens them in the end. A review of the time in Personal
Computer Games put it that each room has to be worked out for itself. The game carries a hint for every room, and a
strength bar that drains as play goes on.

The game came out in 1984, the year of Sheep in Space, with which it shares its several directions of gravity. The
name stayed with the creature: the manual of Batalyx speaks of "an Ancipital patrolling the Corridor", and that game's
Cippy is one.

### How to play
- You stand on a wall. Push the stick away from it to drop to the opposite wall.
- While falling, hold fire and push to choose the wall you will land on.
- Fire shoots; the stick aims the shot.
- Clear the room in the way it asks, then land on an open door to go through it. The compass and the small map at
  the top show the doors and where you are among the hundred rooms.
- "T:" is the room's timer. When it reaches zero the doors open anyway.
- Landing on a wall is safe; running into one any other way costs a life. You have nine.
- Stuck? The hint ({X}) pauses the game and shows a line of advice for the room.

### Controls
- {LS} / d-pad: walk along the wall; push away from it to fall to the opposite wall
- {A} (also {B}, {RB}, {RT}): fire (hold for repeat); with the stick, aims - and in mid-air chooses the wall
- {X}: the room's hint (again to carry on)
- {LB}: the music on / off
- On the title: {A} starts, {X} difficulty EASY / HARD, {Y} the strobe effects on / off
- {BACK}: our menu (the game pauses); its Music switch turns the tune off too
- Keyboard: H hint, D music, B opens the room's unlocked doors and then costs a life, the left-arrow key gives up
  the game; on the title F3 difficulty, F1 strobe; Esc opens our menu, F11 switches full screen

### Versions
- **C64 (1984), enhanced** - the original program on our own Commodore 64: the walk is even (the original moves 0, 1
  or 2 steps a frame), enemies and falls are drawn between frames, and the pace is even.
- **C64 (1984), original** - the same version with Enhanced mode switched off in its menu: the game as it was.

### In this collection
- The file is the single program from mwenge's disassembly project. The owner's own disk image - and the one in
  Llamasoft's 1996 emulator set - is a compilation disk with other publishers' games on it, so it is not used.
- The zoomed picture keeps a margin of 8 pixels all round: the game draws its score on the screen's very first line,
  and the CRT effect's curved corners cut into it.
- The tune can be switched off from our menu; the sound effects stay.
- The game's tune is seeded from bytes of the Commodore 64's own ROM, so our machine carries the stock ROM.

### To check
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

### Sources
- disasm/ancipital_decode.md (rooms, gravity, doors, timer, lives, keys, the walk)
- src/catalogue.cpp (year), src/games8.cpp (the file, MusicSwitchOf, the zoom box)
- src/retro8_main.cpp (CurrentScreenPad: X = H, LB = D, the title's X / Y)
- NOTES.md: "Native Ancipital (C64)", "Ancipital: in-between pictures", "Ancipital: pad keys and the music switch",
  "Ancipital: a margin in zoom", "The Retro Gamer 12 coverdisc"
- reference/batalyx/MANUAL.md (Jeff Minter's Batalyx manual: the Ancipital in the Corridor)
- https://everygamegoing.com/larticle/Ancipital-000/31319 (Personal Computer Games' review, by excerpt)
- https://gb.readly.com/magazines/retro-gamer-uk/2023-11-23/655b361cffc6e36c3c0560b2 (Retro Gamer, "The making of
  Ancipital", by excerpt)
- https://en.wikipedia.org/wiki/Sheep_in_Space (the shared gravity idea)
- https://en.wikipedia.org/wiki/Jeff_Minter (the list of games: C64, 1984)

---

<!-- psychedelia.md -->
## Psychedelia

- id: psychedelia
- year: 1984
- machines: Commodore 64
- by: Jeff Minter (Llamasoft)

### Summary
Jeff Minter's first light synthesiser: a joystick paints mirrored, pulsing trails of coloured light

### Plaque
Jeff Minter's first light synthesiser, published by Llamasoft in 1984. Instead of a game it is an instrument: a
joystick moves a cursor, and coloured squares bloom from it in mirrored, pulsing trails, meant to be played along to
music. Colourspace, Trip-A-Tron, the Virtual Light Machine and Neon all grew from it.

### About
Psychedelia is not a game. It is a light synthesiser: an instrument for making moving patterns of colour, played
with a joystick while music plays on the stereo. The player moves a cursor about a grid and holds fire; a pattern of
coloured squares grows out of the cursor, is mirrored by the chosen symmetry, pulses, and fades away in trails.
Presets on the keys set the pattern's shape, speed and pulse; the settings can also be changed one by one, and
sequences can be recorded and played back.

It began as an experiment. Jeff Minter had been thinking about interactive pattern generators, wrote the idea in
about a kilobyte of 6502 assembly, and found the result compelling: "It just felt wonderfully new, and somehow
primal." An early version went to a magazine as a type-in listing; the expanded program was sold by Llamasoft in 1984
for the Commodore 64, with versions for the VIC-20, the Commodore 16 and other machines. Reviews of the day were
divided on whether a program with no score was worth buying.

Unlike the later Virtual Light Machine and Neon, Psychedelia does not listen to music by itself: the player is the
link between sound and light. Jeff Minter wrote of the line that followed: "In the beginning was PSYCHEDELIA on the
C64, which begat COLOURSPACE on the 8-bit Atari".

### How to play
There is nothing to win. Put some music on, then paint to it.

- Move the cursor and hold fire: light grows from wherever the cursor is. Slow sweeps make ribbons, quick ones
  scatter sparks, a held cursor makes a pulsing flower.
- The symmetry decides how the picture is mirrored (five settings); the shape decides what blooms from each point
  (sixteen patterns).
- The presets are whole instruments: each loads its own shape, speed, pulse and trail length. Step through them
  first to hear the range.
- In this collection the right stick bends the preset while it is held: Pulse, Slow-mo, Rush and Shrink. Let go and
  the preset's own values return.
- The music the PC is playing can perform the program for you. In the full music mode it moves the cursor, paints on
  the beat and changes presets at the music's turns; touch the stick and you take over at once.

### Controls
- {LS}: move the cursor
- {RT}: paint (half pressed: pulses, faster as you squeeze; fully pressed: held)
- {RS} click: lock the paint on
- {RS}: push the live settings out from the preset - right Pulse, left Slow-mo, up Rush, down Shrink
- {LS} click: keep the present mix as the new neutral
- {LB} / {RB}: previous / next preset
- {LT}: next preset bank
- D-pad up / down: symmetry
- D-pad left / right: shape
- {A}: surprise me (a random preset, symmetry and shape)
- {B}: a burst (the program's four bursts in turn)
- {X}: line mode on / off
- {Y}: the pixel shape
- {START}: music mode (full / pulse / off)
- {BACK}: the menu
- Keyboard: the PC keyboard is the C64's (the top row loads presets, S symmetry, Space shape); F10 the menu,
  F11 fullscreen

### Versions
- **Commodore 64 (1984), original** - the original disk on an emulated C64 (VICE), with this collection's pad layout,
  music modes, readouts beside the picture and the CRT++ look.

### In this collection
The program is the Lightsynth Collection's psychedelia.exe: the original disk image ("Psychedelia
(1984)(Llamasoft).d64", included) running on the VICE emulator, PAL. Nothing in the program is changed; the pad
plays it by pressing its keys and setting its values. The music modes are this collection's addition (the original
never heard music). The CRT++ look, with trails that follow the right stick, is on by default and can be turned off
in the menu for the plain picture. A flash guard keeps the picture under the WCAG general flash threshold.

The VIC-20, Commodore 16 and other versions are not on this tile. In the museum, Psychedelia is the far wall of the
second room, played live.

### To check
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

### Sources
- src/catalogue.cpp (1984: "Wikipedia, Jeff Minter; the Lightsynth Collection").
- src/lightsynth/ls_tiles.cpp (the launcher's history card); docs/lightsynth/LIGHTSYNTH.md ("The 8-bit light
  synths", "The 8-bit instruments": controls, addresses, music modes, the flash guard); docs/lightsynth/README.md;
  tools/lightsynth/package_readme.txt (the pad layout); src/lightsynth/synth8_main.cpp (the menu's control rows).
- res/gamefiles.tsv (the disk image ships); docs/museum/MUSEUM.md section 5 (the second room's wall).
- Lightsynth\manuals\cst.txt (Jeff Minter's Colourspace ST readme, 1991: the "In the beginning" line);
  Lightsynth\manuals\csp.txt (his Colourspace manual: what Psychedelia was for).
- https://en.wikipedia.org/wiki/Psychedelia_(light_synthesizer) (origin, the quotation, the listing, ports, reviews).
- https://en.wikipedia.org/wiki/Jeff_Minter (1984; the list of light synthesisers).
- https://github.com/mwenge/psychedelia (the commented disassembly the notes rely on).

---

<!-- syncro.md -->
## Syncro

- id: syncro
- year: 1985
- machines: C64
- by: Jeff Minter (Llamasoft)

### Summary
Four conveyor belts, four running creatures: match each belt's speed so every runner stays on the spot

### Plaque
A small puzzle of timing that Jeff Minter wrote for the magazine Commodore Horizons. Four creatures run on four
moving belts; the player sets each belt's speed until every runner holds its place. The idea grew into Syncro II,
one of the six games inside Batalyx. This copy is Llamasoft's own.

### About
Syncro is a short game from outside Llamasoft's boxed releases. MobyGames records it as a type-in listing by Jeff
Minter for Commodore Horizons magazine: four conveyor belts run across the screen, a two-legged, goat-like
"ancipital" runs on each, and the player changes the belts' speeds until each creature runs on the spot inside its
belt's "syncro zone". With all four held there the level is complete and a harder one begins.

Jeff Minter mentions it in the manual of Batalyx (1985), where he explains that game's Syncro II as "a development
of the idea behind SYNCRO, which was published in Commodore Horizons last year". The magazine had asked him for
another game, and the sequel became a part of Batalyx instead.

The program here calls itself "Syncro 9". It comes from the set of emulator images Llamasoft itself put together in
1996, where it sits among Jeff Minter's demos.

### How to play
- Each of the four belts carries one runner. A belt moving faster or slower than its runner carries the runner
  along.
- Change a belt's speed until its runner stays in place in the marked zone.
- Hold all four there at once to finish the level.

### Controls
- {LS} / d-pad: the stick (the game reads only the stick and fire)
- {A} (also {B}, {X}, {RB}, {RT}): fire
- {START}: the F1 key (the game does not read it)
- {BACK}: our menu (the game pauses)
- Keyboard: the game reads no keys; Esc opens our menu, F11 switches full screen

### Versions
- **C64 (1985), enhanced** - the program on our own Commodore 64. It draws with hardware sprites over characters, so
  there was nothing to smooth: the picture is the original's.
- **C64 (1985), original** - the same version with Enhanced mode switched off in its menu: the game as it was.

### In this collection
- The file is "Syncro Demo 1" (17922 bytes) from Llamasoft's 1996 emulator set, as carried on the cover disc of
  Retro Gamer issue 12 (2004).
- In the launcher it is tagged DEMO and sits just before Syncro II and Batalyx.
- mwenge's disassembly of the same program is kept as a reference (he names it "syncrogoat").

### To check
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

### Sources
- src/catalogue.cpp (year and its reasoning, the DEMO note), src/games8.cpp (the file, the versions)
- src/retro8_main.cpp (ReadPad, StartKey), NOTES.md "The Retro Gamer 12 coverdisc" (the controls read from its code:
  stick and fire only; the native version)
- reference/batalyx/MANUAL.md (Jeff Minter's Batalyx manual, Syncro II's design notes: the quotation)
- reference/batalyx/demos/syncro (mwenge's disassembly)
- https://mobygames.com/game/181541/syncro (the type-in, the belts, the ancipitals, the syncro zone)

---

<!-- syncro_ii.md -->
## Syncro II

- id: syncro_ii
- year: 1985
- machines: C64
- by: Jeff Minter (Llamasoft)

### Summary
Spin coloured squares under drifting spheres until every sphere stops dead at the same moment

### Plaque
Spheres drift across a grid of coloured squares. Each colour is a conveyor belt the player can spin; a sphere that
crosses a belt running exactly against it stops. Stop them all at once. This is the stand-alone form of the puzzle
that became the fifth game in Batalyx, with music the player plays by moving.

### About
Syncro II - "2D!", as its title line has it - is the two-dimensional successor to Syncro. Spheres bounce about over
a grid of coloured squares. The player moves a pair of flashing brackets to any square, and with fire held spins
it: every square of that colour takes the same spin, and its pattern scrolls that way.

A spinning square pushes any sphere over it, so the squares act as conveyor belts. Give a colour the exact opposite
of a sphere's drift and the sphere halts when it crosses. Halted spheres do not stay halted for ever, and a belt set
for one sphere pushes every other sphere that crosses it, so the puzzle is to find settings that hold them all at
once.

Jeff Minter wrote of it, in the manual of Batalyx: "What I like most about it is the weird music." Three notes sound
all the time and change with the cursor's place and the spins. This program is the game on its own, with its own
title, rounds, levels and a skill setting; inside Batalyx the same game is sub-game 5.

### How to play
- Move the brackets to a square. Hold fire and push to add one step of spin in that direction (or take one off the
  opposite way). Every square of the same colour spins with it.
- Watch a sphere cross a colour you have not touched to read its drift, then give a colour in its path the exact
  opposite.
- A halted sphere turns dark and stays put for a while, then drifts off again.
- Once a colour has halted a sphere, leave that colour alone: changing it sets the sphere moving.
- All spheres halted together ends the round.

### Controls
- {LS} / d-pad: move the brackets, one square a push (held: repeats)
- {A} (also {B}, {X}, {RB}, {RT}) + direction: spin the square
- {START}: start the game from the title
- {Y}: the skill level (1 - 8) on the title
- {BACK}: our menu (the game pauses)
- Keyboard: F1 starts, F7 steps the skill; Esc opens our menu, F11 switches full screen

### Versions
- **C64 (1985), enhanced** - the program on our own Commodore 64. The cursor answers in clicks - one push, one
  square - instead of racing at 16 squares a second, and the stick is read as a steady 8-way one. The picture is the
  original's.
- **C64 (1985), original** - the same version with Enhanced mode switched off in its menu: the game as it was.

### In this collection
- The file is "Syncro Demo 2" (3601 bytes) from Llamasoft's 1996 emulator set, as carried on the cover disc of Retro
  Gamer issue 12 (2004).
- Its prompt line is rewritten to name the pad's buttons: "START/F1:GO  Y/F7:SKILL".
- In the launcher it is tagged DEMO and placed before Batalyx, as that game's preview (the owner's ordering).
- Batalyx's own Syncro II has two additions that this program does not: the strobe on a halted sphere softened to a
  glow, and gliding spheres.

### To check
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

### Sources
- src/catalogue.cpp (year and its reasoning), src/games8.cpp (the file, StickEightWay, PadTexts)
- src/retro8_main.cpp (SyncroCursor, CurrentScreenPad: Y = F7; StartKey)
- NOTES.md: "The Retro Gamer 12 coverdisc" (the demo's keys, read from its code), "The mosaic and its icons" (the
  demo's cursor), "Native Batalyx (C64)" (Syncro II's cursor, strobe and spheres)
- reference/batalyx/MANUAL.md (Jeff Minter's Batalyx manual: the rules, the quotation)
- reference/batalyx/demos/syncro2/src/syncro2.asm (the title line and the prompt's text)
- docs/howto/batalyx.md (the rules as checked against the code)

---

<!-- mama_llama.md -->
## Mama Llama

- id: mama_llama
- year: 1985
- machines: C64
- by: Jeff Minter (Llamasoft)

### Summary
A llama and her two young face a hundred waves chosen from a sliding grid, guarded by a flying KillDroid

### Plaque
Part strategy, part shooter: a hundred waves laid out on a ten-by-ten grid, where every wave left alone breeds more
aliens. In the waves the llamas cannot fire; a droid with a will of its own does the fighting. Reviewers and players
of 1985 found it hard to fathom. Here it has been made easier to read.

### About
Mama Llama is two games joined together. The first is a strategy grid of a hundred squares, each a wave of aliens on
one of five kinds of planet. The player slides rows and columns to bring a square to the bottom-right corner, then
warps down into it. While the llamas are away fighting, every unbeaten square breeds; one that passes 57 aliens is
lost for good. Two kinds of device can be planted to freeze a square or drain it.

The second game is the wave itself. Mama and her two babies run across a scrolling landscape, jump and sit down to
recover, but they have no weapon. The fighting is done by the KillDroid, which hovers above them and is flown into
things, with a good deal of inertia. A wave is won by bringing its ZAP count to zero, and many waves are puzzles:
some aliens must be shot, some touched, some made to run into each other.

The game was not an easy one to take in, and its reception stung. Jeff Minter's diary of the following year records
a visit to the staff of Zzap!64 in Ludlow: "Ceremoniously burnt the review of Mama Llama with Penn's own lighter." It
has the fullest set of player's
options of any Llamasoft game of its time - five play modes, each with six settings - and a manual that ends with a
list of cryptic hints.

### How to play
- On the grid: the wave in the flashing square at the bottom right is the one you enter. Slide rows and columns to
  bring another square there. A square's picture is its planet; its colour is how many aliens it holds.
- Be quick. A clock runs while you are on the grid, and unbeaten squares breed while you are in a wave.
- Grey squares are No Gos (finished or overrun). Leaving one in the flashing square after a slide costs a penalty.
  After a wave, slide its No Go out first: that move is free.
- Devices go on the flashing square: an antiGenesis freezes a square's count, a retroGenesis drains it. They only
  work while you are down in a wave.
- In a wave: run, jump, and sit down to get strength back. Fly the KillDroid into things. Get ZAP to zero, then
  follow the big arrow and walk into the warpgate.
- ZAP does not always mean "kill everything". In the enhanced version the pause screen and the map give a hint for
  the wave.
- Lose Mama and the game is over. For a gentle first game: {X} on the title until the goat shows, then SHIELDS 9 and
  GEN RATE 9.

### Controls
On the title:
- {A}: start
- {X}: the next play mode
- {LS} / d-pad: move the arrow among the six settings; {RB} / {LB}: that setting up / down

On the grid:
- {LS}: move the game's two arrows; {A} + direction: slide that row or column
- {X} or {START}: enter the wave in the flashing square
- {Y}: plant or collect a retroGenesis; {B}: plant or collect an antiGenesis
- Enhanced: d-pad moves a white box to any square; {A} brings that square home; {Y} / {B} bring it home and plant

In a wave:
- {LS} / d-pad: left / right run, up jumps, down sits
- {RS}: fly the KillDroid (enhanced); or hold {A} and use {LS}, as in the original
- {Y}: abort - opens the warpgate, if any aborts are left
- {START}: pause (everything stops; again to carry on)

Everywhere:
- {BACK}: our menu (the game pauses); its Music switch turns the game's music off
- Keyboard: Space next play mode, W S G R A N the settings, F1 enter, F3 / F5 the devices, F7 abort, M music, P the
  game's own "pause" (the aliens become harmless), A / Z and X / C the droid's inertia; Esc opens our menu, F11
  switches full screen

### Versions
- **C64 (1985), enhanced** - the original program on our own Commodore 64, with the most additions of any game here:
  the droid on the right stick (analog) while the llamas keep moving on the left; "pick a square" on the grid with a
  readout of each square (planet, gravity, aliens, what a move would cost); the time and penalties left shown in
  figures; hints for each wave; the landscape, enemies and jumps drawn smoothly.
- **C64 (1985), original** - the same version with Enhanced mode switched off in its menu: the game as it was. The
  pad's buttons for the game's keys, the real pause and the music switch work here too.

### In this collection
- PAL only.
- Bug fixes (every version, unless switched off): a race at start-up that turned the title and map purple with stray
  sprites - on a real machine it almost never happened; here it happened every time - and two key lines on the map
  that offered moves the game refuses.
- The map's key lines are rewritten to name the pad's buttons ("X OR F1 ENTER CURRENT LEVEL").
- The enhanced version's additions can each be switched off: KillDroid (analog / twin-stick / original) and "Map:
  pick a square" in the ENHANCED menu, or Enhanced mode as a whole.
- The longer guide, with the grid's rules in full, is docs/howto/mama_llama.md.

### To check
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

### Sources
- docs/howto/mama_llama.md (the rules, from the instruction book and the game's code)
- src/catalogue.cpp (year; HowTo "mama_llama"), src/games8.cpp (versions, PAL only, BugFixes, PadTexts,
  MusicSwitchOf)
- src/retro8_main.cpp (CurrentScreenPad, MamaTitleStep, MamaMapStick, MamaPickStep, MamaTwinStick, MamaPauseStep)
- NOTES.md: "Native Mama Llama (C64) - first steps", "Mama Llama: the purple title was a start-up race", "Mama Llama
  on the pad", "... the title's settings on the pad", "... the twin-stick droid", "... pick a square", "... the map's
  readout", "... the devices made clear", "... the map's clock and penalties", "... a real pause", "... the wave
  hints", "... music off"
- C64/mamallama-manual.pdf (the instruction book, as read for the how-to)
- reference/iridisalpha/IridisAlphaDevelopmentDiary.md (Jeff Minter's diary, 1986: the burnt review)
- https://en.wikipedia.org/wiki/Jeff_Minter (the list of games: C64, 1985)

---

<!-- colourspace.md -->
## Colourspace

- id: colourspace
- year: 1985
- machines: Atari 8-bit
- by: Jeff Minter (Llamasoft)

### Summary
The Atari 8-bit successor to Psychedelia: more lightforms, longer trails, finer screens, eighty presets

### Plaque
The Atari 8-bit successor to Psychedelia, from 1985. The same idea, a cursor that leaves mirrored, pulsing light,
with far more to play: lightforms, long trails, several screen modes, stroboscopics and eighty presets. Jeff Minter
compared the step up to that between a Mini and a Ferrari.

### About
Colourspace is Jeff Minter's second light synthesiser, written for the Atari 8-bit computers. Like Psychedelia it is
an instrument rather than a game: a joystick moves a point of light, fire paints, and the picture is mirrored,
pulsed and trailed according to the settings. The Atari's screen hardware and its large palette gave it much more
range. Its manual lists curved screens, reflections, interlace effects, stroboscopics, colour flows and
variable-resolution screens, with 80 presets and 16 lightforms the user can define.

The manual also says where the idea came from: rock concerts and their light shows. "What I wanted to do was make
the lightshow playable in much the same way as a musician plays his instrument." The first plan was a device to
drive stage lights and lasers; a home computer and a television were what could be afforded. Of the two programs he
wrote: "The difference between Psychedelia and Colourspace is as pronounced as the difference between a Mini and a
Ferrari."

The program starts in an automatic demonstration that runs through its presets. Colourspace ST followed on the
Atari ST in 1986, and Trip-A-Tron after that.

### How to play
There is nothing to win. Put some music on and paint to it.

- The program opens in its own demo. With music playing, this collection ends the demo for you and the music takes
  the stick; move the stick yourself to take over.
- Move the light and hold fire: the lightform grows from the cursor, mirrored by the symmetry. There are five
  symmetries and two dozen lightforms.
- The presets are whole instruments (banks of sixteen). Step through them first.
- The trail can be up to 64 steps long; the screen mode changes the size of the pixels from chunky to fine;
  explosion mode throws the light outward.
- The right stick bends the preset while held: Pulse, Slow-mo, Rush and Shrink. Let go and the preset returns.
- The original's full-screen stroboscopic effects are replaced here by a gentler pulse on the beat.

### Controls
- {LS}: move the light
- {RT}: paint (half pressed: pulses, faster as you squeeze; fully pressed: held)
- {RS} click: lock the paint on
- {RS}: push the live settings out from the preset - right Pulse, left Slow-mo, up Rush, down Shrink
- {LS} click: keep the present mix as the new neutral
- {LB} / {RB}: previous / next preset
- {LT}: next preset bank
- D-pad up / down: symmetry
- D-pad left / right: lightform
- {A}: surprise me (a random preset, symmetry and lightform)
- {B}: the strobe, softened to a pulse, while held
- {X}: explosion mode on / off
- {Y}: the screen mode
- {START}: music mode (full / pulse / off)
- {BACK}: the menu
- Keyboard: the PC keyboard is the Atari's (F2 / F3 / F4 are Option / Select / Start); F10 the menu, F11 fullscreen

### Versions
- **Atari 8-bit (1985), original** - the original disk on an emulated Atari 800 (the Atari800 emulator with Altirra's
  operating system, PAL), with this collection's pad layout, music modes, readouts and the CRT++ look.

### In this collection
The program is the Lightsynth Collection's colourspace.exe running "Colourspace A.atr" from the Antic Software
release (included; disk B, which holds the manual, is included too). The manual - Jeff Minter's own - can be read in
the launcher. No operating system file is needed: the emulator carries Altirra's.

The music modes are this collection's addition. The stroboscopic effects are disarmed for safety: four of the 80
presets failed a flash test as written, so the strobe's code is patched while the program runs and a beat pulse
stands in for it; a flash guard watches the finished picture. In the museum a recorded Colourspace runs round the
outer wall of the bend into the second room.

### To check
- The default buttons are from docs/lightsynth/LIGHTSYNTH.md and the package's readme; the launcher's older history
  card says "A strobes while held, Y changes the screen mode". Worth one look with a pad.
- The publisher and country of the 1985 release: our disk is Antic's (American) edition; whether Llamasoft sold its
  own edition in Britain first was not confirmed.
- "Two dozen lightforms" (the program has 24, by the notes) against the manual's "16 user-definable lightforms".
- The museum's use of it (a film on the bend's wall) may change with the overhaul.

### Sources
- src/catalogue.cpp (1985: "Wikipedia, Jeff Minter; the Lightsynth Collection").
- Lightsynth\manuals\csp.txt (Jeff Minter's manual, from Antic's disk B: the quotations, the feature list, the auto
  demo).
- src/lightsynth/ls_tiles.cpp (history card); docs/lightsynth/LIGHTSYNTH.md ("The 8-bit light synths" - the
  emulator, the flash work; "The 8-bit instruments" - controls and values); tools/lightsynth/package_readme.txt;
  src/lightsynth/synth8_main.cpp (the menu's control rows).
- res/gamefiles.tsv (both disks and the manual ship); docs/museum/MUSEUM.md section 5 (the bend's wall).
- https://en.wikipedia.org/wiki/Jeff_Minter ("Colourspace (Atari 8-bit, 1985), light synthesizer").
- https://github.com/mwenge/psychedelia (the commented disassembly the notes rely on).

---

<!-- batalyx.md -->
## Batalyx

- id: batalyx
- year: 1985
- machines: C64
- by: Jeff Minter (Llamasoft)

### Summary
Six games in one against a single clock: switch between them at any moment, each keeping its place

### Plaque
Five small games and a light synthesizer share one screen and one clock. The player may leave any of them for any
other at the press of a key, and each waits where it was left. A game entered early is easy; entered late, hard.
Order is the strategy.

### About
Batalyx is a compendium. Its six parts are Hallucin-O-Bomblets, a shooter in which every shot pushes the ship the
other way; AMC II, a return to Attack of the Mutant Camels; The Activation of Iridis Base, a test of reactions
against a grid of lights; Cippy on the Run, in which an Ancipital paints a corridor; Syncro II, a puzzle of spinning
squares; and a small Psychedelia, Jeff Minter's light synthesizer of the year before, which serves as the pause.

One timer runs through all of them, drawn as a rainbow line above the score, and when it is gone the game ends. The
timer is also the difficulty: a sub-game first entered while the line is full is set to easy, and the later it is
entered the harder it is. Each sub-game has a completion icon to earn. There is no ending beyond the high score.

The manual is in Jeff Minter's own voice and gives design notes for each part. Syncro II, he explains, grew from a
game he had written for the magazine Commodore Horizons. His advice on the whole: "It's best to tackle those stages
you find most difficult, early on in the game." The name Iridis Base points forward: Iridis Alpha, the following
year, takes up the story from there.

### How to play
- The rainbow line over the score is the clock. It runs in every sub-game but Psychedelia.
- Switch sub-game whenever you like. Do your hardest ones first, while the clock is full.
- 1 Hallucin-O-Bomblets: lean the stick to shoot that way; each shot pushes you the other way. Hitting aliens fills
  the tally, flying into them empties it.
- 2 AMC II: shoot the camels, then hold the stick the way you are flying to build speed and warp out.
- 3 Iridis Base: push the direction the 3 x 3 grid lights, with fire only when the middle is lit too. Fast.
- 4 Cippy on the Run: paint every wall of the corridor; shoot the spheres before they change the panels.
- 5 Syncro II: spin the coloured squares so that every drifting sphere stops at once.
- 6 Psychedelia: the pause. The clock stops while you are here.
- On the title, the level sets the game's length: level 1 lasts over an hour, level 5 about five minutes.

### Controls
- Hold {RB}, point {LS} at a game in the ring, let go: switch to that sub-game (the game waits while the ring shows)
- {LB}: the next sub-game
- {LS} / d-pad: move
- {A} (also {B}, {X}, {RT}): fire
- On the title: {X} the level, {Y} the strobe effects on / off
- In Syncro II: {A} + direction spins the square
- In Psychedelia: {X} symmetry, {Y} cursor speed, {B} colour
- {BACK}: our menu (the game pauses) - quit from there
- Keyboard: 1 - 6 pick the sub-game, F1 level, F3 strobe, F7 ends the game, S / C / F1 in Psychedelia; Esc opens
  our menu, F11 switches full screen

### Versions
- **C64 (1985), enhanced** - the original program on our own Commodore 64: every sub-game drawn between frames
  (AMC II's horizon, Cippy's corridor, Syncro's spheres and cursor), steadier 8-way sticks where a sub-game wants
  exact directions, Syncro II's cursor in clicks, and its full-screen strobe on a halted sphere turned into a slow
  glow. The long start-up of flashing borders is skipped.
- **C64 (1985), original** - the same version with Enhanced mode switched off in its menu: the game as it was. The
  ring, the pad's buttons and the bug fixes work here too.

### In this collection
- PAL only: on an NTSC machine three of the sub-games overrun the frame and run at half speed.
- Known bugs fixed (unless switched off): a key in Syncro II that restarted it; the RESTORE key crashing the title;
  Iridis Base ignoring a change of sub-game, and the end of the clock, while its messages showed.
- The title and Psychedelia's prompt are rewritten to name the pad's buttons.
- The file is the owner's image; it is byte for byte the copy in Llamasoft's own 1996 emulator set, and comes with
  the manual's text.
- The longer guide to all six parts is docs/howto/batalyx.md.

### To check
- Versions: the "original" lines were corrected after the draft - the tile offers only our own machine's
  version, and "original" is its Enhanced mode switched off (the emulated copy is not on the tile). What stays
  on with Enhanced off (pad buttons, bug fixes) should be confirmed per game.
- Plaque and About count "five games and a light synthesizer"; the manual counts six sub-games. Both are meant.
- "Iridis Alpha takes up the story from there": from the opening of Iridis Alpha's manual (Zzyax-Prime after the
  activation of Iridis Base).
- No review or score is quoted: none was read.
- Whether the game was sold on tape as well as disk (the manual read gives the disk's loading instructions).
- Whether the keyboard alone can play (the joystick is the pad).

### Sources
- reference/batalyx/MANUAL.md (Jeff Minter's manual: the six parts, the clock, the design notes, the quotation)
- docs/howto/batalyx.md (the rules as checked against the code)
- src/catalogue.cpp (year; HowTo "batalyx"), src/games8.cpp (versions, PAL only, BugFixes, EnhancedPatches,
  StickEightWay, BootSkip)
- src/retro8_main.cpp (BxSwitchStep, BxTexts, CurrentScreenPad, SyncroCursor, ReadPad)
- NOTES.md: "Native Batalyx (C64)", "The Retro Gamer 12 coverdisc"
- reference/iridisalpha/OriginalGameManual.md (the story's continuation)
- https://github.com/mwenge/llamaSource ("A compendium of 5 bizarre sub-games")
- https://en.wikipedia.org/wiki/Jeff_Minter (the list of games: C64, 1985; Psychedelia 1984)

---

<!-- iridis_alpha.md -->
## Iridis Alpha

- id: iridis_alpha
- year: 1986
- machines: C64
- by: Jeff Minter (Llamasoft); published by Hewson Consultants

### Summary
A very fast shooter over two mirrored planets at once, flown by one droid at a time

### Plaque
Two planets, one above the other, the lower a mirror of the upper, and a droid called Gilby on each. The player
flies one and must keep swapping to the other before it decays. Energy kills at both ends: too little, or too much.
Jeff Minter kept a diary while writing it in 1986.

### About
Iridis Alpha is a horizontally scrolling shooter for the Commodore 64, and the most elaborate of Jeff Minter's 8-bit
games. The player flies Gilby, a droid, over a planet that scrolls at great speed, shooting waves of attackers.
After three waves a second planet appears beneath the first, upside down, with a second Gilby on it. Only one can be
flown at a time, the idle one decays, and the way across is through the spinning ring that a shot enemy leaves
behind.

Its systems all pull against each other. Shooting things fills Gilby's energy and collisions drain it, and both an
empty and a full gauge are fatal; spare energy is unloaded by landing on the planet's Core, and a full Core leads to
a bonus phase. Score is multiplied by speed. Five planets, twenty waves each, are reached through warp gates. Even
the pause is a game: a small one of snakes and deflectors called Made in France.

The game was begun on 29 January 1986, by the first entry of the diary Jeff Minter kept of its writing. The diary
shows it growing from a star-field routine and from Sheep in Space: "Think this phase is gonna turn out like Sheep
in Space a bit, but faster, much." mwenge, who has disassembled it and written a book on its workings, calls it
"Minter's magnum opus".

### How to play
- Hold fire nearly all the time. Let go only to land on the Core or to swap Gilbies.
- Energy: shooting fills it, being hit drains it. Empty or full, Gilby dies. Gilby's colour shows it: dark is low,
  bright is high.
- Too much energy? Fly over the Core, stop and let go of fire: Gilby lands and unloads. Walk off the Core's edge and
  jump to take off.
- After three waves the lower planet appears. The idle Gilby decays (the ENTROPY gauge, far left). To swap: shoot an
  enemy that leaves a spinning ring, let go of fire, fly through the ring. Swap often.
- To warp to another planet: shooting moves the pointer at the bottom right; with it on the planet you want, let go
  of fire and fly into the Warp Gate.
- On the lower planet the picture is mirrored and so are the controls.
- Score is multiplied by your speed, from x0 standing still to x8 flat out.

### Controls
- {LS} / d-pad: fly - left / right build speed, up / down climb and dive
- {A} (also {B}, {X}, {RB}, {RT}): fire (hold)
- {Y}: the progress chart (fire leaves it)
- {START}: pause - the game Made in France ({START} again to come back)
- In Made in France: {LB} / {RB} place the two kinds of deflector, {Y} changes the snake's speed
- On the title: {A} starts, {X} switches EASY / HARD
- {BACK}: our menu (the game pauses) - quit from there
- Keyboard: Space the progress chart (on the title: EASY / HARD), F1 pause, N / M the deflectors, Q quits the game;
  Esc opens our menu, F11 switches full screen

### Versions
- **C64 (1986), enhanced** - the original program on our own Commodore 64: the planets, ships and Gilby drawn between
  the game's 50 frames a second, so the fast scroll no longer judders on a faster display; and an energy warning -
  the border pulses red when Gilby's energy is within a tenth of either end.
- **C64 (1986), original** - the same version with Enhanced mode switched off in its menu: the game as it was.

### In this collection
- The game is taken from the uncracked original tape, as carried in Llamasoft's own 1996 set on the cover disc of
  Retro Gamer issue 12. The tape takes minutes to load, so the program is lifted off it once and started directly:
  the title appears at once, with no cracker's introduction.
- Two known bugs are fixed for every version (unless switched off). The first is the well-known crash at the end of
  a lost bonus phase ("SORRY!! NO BONUS!!"): one byte, wrong on the tape itself. The second made the last game's
  enemies reappear in the first wave of a new game.
- PAL only.
- The energy warning can be switched off in the ENHANCED menu.
- The longer guide is docs/howto/iridis_alpha.md.

### To check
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

### Sources
- docs/howto/iridis_alpha.md (the rules, from the manual and the code)
- reference/iridisalpha/OriginalGameManual.md (the original manual), reference/iridisalpha/
  IridisAlphaDevelopmentDiary.md (Jeff Minter's diary: the first entry's date, the quotation of 30 January 1986)
- src/catalogue.cpp (year), src/games8.cpp (the tape, versions, PAL only, BugFixes)
- src/retro8_main.cpp (CurrentScreenPad: the title, the game, Made in France; StartKey)
- NOTES.md: "Native Iridis Alpha (C64)", "The Retro Gamer 12 coverdisc"
- https://www.c64-wiki.com/wiki/Iridis_Alpha (publisher, Made in France, DNA, the crash in cracked copies)
- https://github.com/mwenge/llamaSource ("Minter's magnum opus"; the three games inside)
- reference/iatheory (mwenge's book on the game's workings: the two bugs)
- https://frgcb.blogspot.com/2018/07/voidrunner-mastertronic-1987.html ("Iridis Alpha (Hewson, 1986)")

---

<!-- torus.md -->
## Taurus / Torus

- id: torus
- year: 1986
- machines: C64
- by: Jeff Minter (Llamasoft)

### Summary
Two sound-and-light demos from the making of Iridis Alpha: four oscillators to step or leave running

### Plaque
Not games but demonstrations: two small programs Jeff Minter made while writing Iridis Alpha in 1986, built round
the "fractal sound structure" he was trying out for it. Four oscillators shape the sound and the moving display;
the viewer steps them by hand or lets the program wander. They were passed round among friends.

### About
Taurus / Torus and its follow-up, Taurus / Torus Two, are demos rather than games. Their own text explains them.
The first calls itself a "FRACTAL SOUND STRUCTURE DEMO FROM IRIDIS" and "ANOTHER FROM THE DNA STABLE.... BY YAK",
and points the curious to that June's issue of Byte "FOR MORE ON FRACTAL MUSIC". The second is "TUNED UP AND WITH AN
EXTRA DISPLAY", and closes by wondering whether goats like fractals too.

Each has four oscillators, numbered 1 to 4, whose settings are shown on screen. Stepping one changes the sound and
the pattern drawn with it. With AUTO on, the program changes them itself. A key hides the text - or, in Torus Two,
brings up the "new weird display".

According to mwenge, who has disassembled both, Jeff Minter released small games and demos like these to friends on
Compunet while Iridis Alpha was being written. Llamasoft kept them in the set of emulator images it put together in
1996. In this collection the two share one tile and are filed with the light synthesizers.

### How to play
- There is nothing to win. Step each of the four oscillators and listen and watch.
- Turn AUTO on to let the demo change its own settings; turn it off to hold a setting you like.
- Hide the text to see the display alone. In Torus Two the same button shows the second display.

### Controls
- {X}, {Y}, {B}, {A}: step oscillators 1, 2, 3, 4
- d-pad, {LS} or {RS}: up, right, down, left step oscillators 1, 2, 3, 4
- {LB}: AUTO on / off
- {RB}: the text display on / off (Torus Two: the "new weird display")
- {BACK}: our menu (the demo pauses)
- Keyboard: Z, X, C, V the oscillators, Space AUTO, F1 the display; Esc opens our menu, F11 switches full screen

### Versions
- **Taurus / Torus, C64 (1986), enhanced** - the first demo on our own Commodore 64. The picture is the original's
  (it draws with hardware sprites over characters: nothing to smooth).
- **Taurus / Torus, C64 (1986), original** - the same version with Enhanced mode switched off in its menu: the game as
  it was.
- **Taurus / Torus Two, C64 (1986), enhanced** - the second demo, the same way.
- **Taurus / Torus Two, C64 (1986), original** - the same version with Enhanced mode switched off in its menu: the
  game as it was.

### In this collection
- Both programs come from Llamasoft's 1996 emulator set, as carried on the cover disc of Retro Gamer issue 12 (2004):
  each was the single program on its own disk image and has been taken off as a plain program file.
- The demos read only the keyboard; the pad's buttons and sticks are mapped to their keys, and their prompt lines are
  rewritten to say so ("LB/SPACE:AUTO X Y B A/ZXCV:OSCS 1,2,3,4").
- One tile holds both: the launcher's next-version button changes between Taurus / Torus and Torus Two. Each has its
  own cover, made from its title screen.

### To check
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

### Sources
- reference/iridisalpha/demos/torus/src/torus.asm, reference/iridisalpha/demos/torus2/src/torus2.asm (the demos' own
  text)
- reference/iridisalpha/demos/README.md (mwenge: the demos and Compunet)
- src/catalogue.cpp (year and its reasoning; "DEMOS ONE AND TWO"; the light-synth series)
- src/games8.cpp (the files, TileOf, PadTexts), src/retro8_main.cpp (CurrentScreenPad, ReadPad: the keys on the pad)
- NOTES.md: "The Retro Gamer 12 coverdisc", "The mosaic and its icons" (the Taurus / Torus notes), "Three tiles
  merged, three games added"

---

<!-- colourspace_st.md -->
## Colourspace ST

- id: colourspace_st
- year: 1986
- machines: Atari ST
- by: Jeff Minter (Llamasoft)

### Summary
Colourspace on the Atari ST: the mouse moves the light, the button paints; shareware since 1991

### Plaque
Colourspace for the Atari ST, 1986: by its own readme one of the first ST products, and Jeff Minter's first 68000
program. The mouse moves the light and the button paints. Llamasoft released it as shareware in 1991, partly as an
advertisement for its successor, Trip-A-Tron.

### About
Colourspace ST is the first Atari ST form of Jeff Minter's light synthesiser. The mouse moves a point of light and
the left button paints with it; the picture is mirrored by one of several symmetries, drawn in a chosen pattern
shape and coloured by a chosen palette. It has a starfield, strobes, and twenty presets on the function and number
keys, some of which use NeoChrome pictures as foregrounds and backdrops.

Its readme, written by Jeff Minter in August 1991 for the shareware release, places it in the family: "In the
beginning was PSYCHEDELIA on the C64, which begat COLOURSPACE on the 8-bit Atari, which led to this version,
COLOURSPACE ST, which is the direct ancestor of TRIP-A-TRON". It says the program was "one of the first ST products,
appearing in 1986", and that it was his first 68000 code, written when "there were no guru-books" to learn from.

The readme also explains why it was given away. A lightsynth is hard to describe to someone who has not seen one,
and screenshots do not show how it moves; a free Colourspace could show people what the larger Trip-A-Tron was.
Registering cost five pounds and brought a printed manual and a newsletter.

### How to play
There is nothing to win. Put some music on and paint to it.

- Move the light and hold the paint button. The light paints only while it moves.
- Step through the presets first: each is a complete set-up. A few put a picture in front of the light.
- Change one thing at a time to learn it: the symmetry (how the picture is mirrored), the shape, the palette.
- The right stick places the light directly, in a circle about the centre, which draws spirograph figures.
- The music the PC plays can perform it: in the full music mode it moves the light and chooses presets, palettes
  and symmetries at the music's turns. Take the stick and you are in charge again.

### Controls
- {LS}: move the light
- {RT}: paint
- {RS} click: lock the paint on
- {RS}: place the light
- {LB} / {RB}: previous / next preset
- D-pad up / down: symmetry
- D-pad left / right: shape
- {A}: surprise me (a preset, then a symmetry and shape)
- {B}: a strobe (softened to a glow)
- {X}: the extra symmetry
- {Y}: the next palette
- {LT}: the picture in front on / off
- {LS} click: the starfield
- {START}: music mode
- {BACK}: the menu
- Keyboard: the PC keyboard is the ST's (the keys of its readme; the menu lists them); F11 fullscreen

### Versions
- **Atari ST (1986; the 1991 shareware disk), original** - the shareware disk on the collection's own Atari ST
  machine, with a pad layout, music modes and softened strobes.

### In this collection
The program is YAK.PRG from the 1991 shareware disk (colour_space_llamasoft.msa, included), run by tripatron.exe -
the Lightsynth Collection's small Atari ST machine, the same one that runs Trip-A-Tron - at the ST's own speed. Its
readme (SPACE.TXT, Jeff Minter's) is the manual shown in the launcher.

Changed for safety: the program's strobes turn the background white up to ten times a second; here the background
is calmed to a glow and a flash guard watches the picture. The music modes and the pad layout are this collection's
additions. In the museum the disk can be played on the Atari ST in the bedroom.

### To check
- {X} and {LT}: the package's readme says "X extra symmetry ... LT the picture on / off"; the code notes name only
  the ST keys they press (W and [). Worth one look with a pad.
- Whether the 1986 release and the 1991 shareware disk are the same version of the program.
- "Six symmetries, eight pattern shapes, nine palettes" (the launcher's history card) - not checked against the
  readme's key list.
- Whether the registered manual (the printed one the readme promises) survives anywhere; we have only the readme.

### Sources
- src/catalogue.cpp (1986: "its readme: one of the first ST products, 1986").
- Lightsynth\manuals\cst.txt (SPACE.TXT, signed "Y a K 14/8/1991": the quotations, the shareware terms, the presets).
- src/lightsynth/tripatron/CLAUDE.md (how it runs, the pad in src/cspace.cpp, the strobes and flash guard, the music).
- src/lightsynth/ls_tiles.cpp (history card; the tile's program and arguments); tools/lightsynth/package_readme.txt
  (the pad layout in words); docs/lightsynth/README.md.
- res/gamefiles.tsv (the disk and the readme ship); docs/museum/MUSEUM.md section 6 (the bedroom's ST disks).

---

<!-- romc.md -->
## Return of the Mutant Camels

- id: romc
- year: 1987
- machines: C64
- by: Jeff Minter (Llamasoft); published by Mastertronic

### Summary
The third camel game: a scrolling shooter with waves to choose and weapons to buy, sold at a budget price

### Plaque
The last of the Mutant Camels games on the Commodore 64, published by Mastertronic on its budget label in 1987 and
also known as Revenge II. The camel walks and shoots as before, but the player now picks the wave to fight and spends
credits on weapons and shields between waves.

### About
Return of the Mutant Camels is the sequel to Revenge of the Mutant Camels and, like it, a horizontally scrolling
shooter with a camel for a hero. It was published not by Llamasoft but by Mastertronic, on its M.A.D. budget label.
The name has never been settled: the title screen says "RETURN OF THE MUTANT CAMELS", the tape's file is "R.M.C.2",
Zzap!64 reviewed it as Revenge of the Mutant Camels II, and it is often called simply Revenge II.

The game's own screens show how it differs from its predecessor. A game starts with "SELECT WAVE.." and "CHOOSE A
WEAPON..": there is a shop, with weapons, shield factors, giant bullets, energy and an extra beastie priced in
"creds", which are earned in play. The end of a game reports the percentage of the game completed, and a full
clearance is greeted with "CONGRATULATIONS - 100 PERCENT - ZARJAZ!!".

It is a showy piece of Commodore 64 programming. The screen is split into bands that scroll at different speeds -
clouds, statues, ground - and the game opens the machine's top and bottom borders, so that the camel heads of its
status display sit above the normal picture and messages appear below it. The title credits "A YAK PRODUCTION".

### How to play
- Fire on the title, then pick a wave and a weapon.
- Walk the camel through the wave and shoot what attacks it.
- Credits earned in play buy better weapons, shields and energy.
- The game keeps a count of the beasts dealt with and of how much of the whole game you have completed.

### Controls
- {LS} / d-pad: move the camel; choose in the wave and weapon screens
- {A} (also {B}, {X}, {RB}, {RT}): fire; select
- {START}: fire as well (the game reads no keys: its title and wave select start on fire)
- {BACK}: our menu (the game pauses)
- Keyboard: the game reads no keys; Esc opens our menu, F11 switches full screen

### Versions
- **C64 (1987), enhanced** - the original program on our own Commodore 64: sprites, clouds, statues and the bands of
  the ground all glide between the game's steps, and the pace is even.
- **C64 (1987), original** - the same version with Enhanced mode switched off in its menu: the game as it was.

### In this collection
- The game is taken from the uncracked Mastertronic tape (from Ric64's C64 Tape Archive at archive.org). Every other
  copy found was a cracked one. The tape's own fast loader takes about five minutes, so the program is lifted off the
  tape once, exactly as the loader leaves it in memory, and started directly.
- It was checked against a well-known cracked copy: the game in memory is the same.
- The zoomed picture is taller than other games': it keeps the opened borders, with the camel heads above the score
  and the wave's message below the ground.
- The cover is Mastertronic's "Revenge II" box painting.
- Not included: the Atari 8-bit version of 1988, and the unrelated Amiga and PC games with similar names.

### To check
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

### Sources
- src/catalogue.cpp (year; the note "MUTANT CAMELS 2"), src/games8.cpp (the tape, the extraction, versions, the zoom
  box), src/launcher.cpp (the maker line)
- src/retro8_main.cpp (ReadPad: Start is fire for this game)
- NOTES.md: "'Mutant Camels 2' = Return of the Mutant Camels (C64, 1987)", "Native Return of the Mutant Camels
  (C64)", "Return of the Mutant Camels: its cover", "The Retro Gamer 12 coverdisc"
- reference/returnofthemutantcamels/src/romc.asm (the game's on-screen text: wave select, the shop, the ending)
- https://en.wikipedia.org/wiki/Jeff_Minter (the list of games: C64 1987, Atari 8-bit 1988; "Revenge of the Mutant
  Camels 2")
- https://en.wikipedia.org/wiki/Revenge_of_the_Mutant_Camels (the other games with similar names)
- https://giantbomb.com/wiki/Games/Return_of_the_Mutant_Camels (by search excerpt: "Revenge II", the Zzap! score)

---

<!-- voidrunner.md -->
## Voidrunner

- id: voidrunner
- year: 1987
- machines: C16, C64
- by: Jeff Minter (Llamasoft); published by Mastertronic

### Summary
The third Gridrunner: four ships fly as one formation, and a hit on any of them is a hit on all

### Plaque
Gridrunner's second sequel, written for the little Commodore 16 and published by Mastertronic in 1987. The player
flies four ships at once, each firing; in later waves the formation mirrors or reverses its own movements. A sweeping
zapper line threatens the lead ship. It was among Jeff Minter's last 8-bit games.

### About
Voidrunner continues the series that began with Gridrunner and Matrix, though little of the grid remains. It is a
single-screen shooter in which the player commands a formation of four ships: a green master ship and three drones.
All four fire, but together they make a larger target, and one hit destroys the formation. In the early waves the
ships fly in a cluster; later the formation changes, so that some ships mirror the master's movement or fly the
other way.

The enemies recall the older games and add to them: segmented droids that bounce round the screen, heads that leave
a pod when shot as Gridrunner's did, lasers, bombs, and camels and goats that are worth many points but punish the
player who shoots them. A vertical zapper line sweeps the screen and now and then pulses; the master ship must not be
on it when it does.

mwenge, who disassembled it, notes that it was written for the Commodore 16 and "takes advantage of the extra colors
available to the C16". The Commodore 64 version followed the same year; conversions for the ZX Spectrum and MSX were
made by others. All came out on Mastertronic's M.A.D. label.

### How to play
- Clear each wave of its aliens to go on to the next. Each wave is announced by name before it begins.
- You are all four ships. Watch where the drones are, not only the green ship: any one hit costs a life.
- When the formation is mirrored, half your ships move against the stick. Slow down.
- Keep the green ship off the zapper's line when it pulses.
- Do not shoot the camels and goats.

### Controls
- {LS}: fly the formation - the further the push, the faster, up to the game's own speed (enhanced)
- d-pad: fly the formation, a step at a time
- {A} (also {B}, {X}, {RB}, {RT}): fire; on the title, starts the game
- Enhanced: {A} again during a wave's introduction skips to the play
- {START}: the F1 key
- {BACK}: our menu (the game pauses)
- Keyboard: the machine's own keys reach the game; Esc opens our menu, F11 switches full screen

### Versions
- **C16 (1987), enhanced** - the original program on our own Commodore 16: ships, shots and enemies glide, the enemies
  move at a steady speed, the stick flies the formation directly, the background's racing dots are slowed, and the
  long wave introductions can be skipped.
- **C16 (1987), original** - the same version with Enhanced mode switched off in its menu: the game as it was.
- **C64 (1987), enhanced** - the C64 version on our own Commodore 64, with the same treatment and its laser line drawn
  smoothly.
- **C64 (1987), original** - the same version with Enhanced mode switched off in its menu: the game as it was.

### In this collection
- The game came into this collection with the Gridrunner Collection, and the series filter lists it under Gridrunner.
- The C16 file is the same program as mwenge's original and as the copy in Llamasoft's own 1996 emulator set. The C64
  version is taken from a tape image; the 1996 set's C64 copy carries a cracker's introduction and is not used.
- The C64 version is PAL only: on an NTSC machine its colour bars blink, because the once-a-frame work runs every
  other frame. The C16 version runs on either.
- In the original the formation steps a cell at uneven intervals and answers the stick up to three frames late. The
  enhanced versions keep the game's top speed and its own steps but let the stick set the pace ("direct" ship
  control; it can be set back to the original in the menu).
- Not included: the ZX Spectrum and MSX conversions (the owner tried both and removed them).

### To check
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

### Sources
- src/catalogue.cpp (years, series), src/games8.cpp (versions, files, PAL only, NativePilot, Skip, NativeSlowable),
  src/launcher.cpp (the maker line)
- src/retro8_main.cpp (ReadPad: the pilot and the d-pad; the "Skip intros (A)" setting)
- docs/gridrunner/GRIDRUNNER.md, docs/gridrunner/NOTES.md ("Native Voidrunner C64", "DIRECT ship control", "Skip
  intros", "Native Voidrunner C16")
- NOTES.md: "The Gridrunner Collection folded in", "The Retro Gamer 12 coverdisc"
- reference/voidrunner/README.md and src/voidrunner.asm (mwenge's disassembly: the title's and levels' text)
- https://spectrumcomputing.co.uk/pub/sinclair/games-info/v/Voidrunner.txt (Mastertronic's instructions, Spectrum
  version: the ships, the enemies, the zapper)
- https://github.com/mwenge/llamaSource (mwenge's description)
- https://frgcb.blogspot.com/2018/07/voidrunner-mastertronic-1987.html (versions, converters, the label)
- https://en.wikipedia.org/wiki/Jeff_Minter (the list of games: 1987)

---

<!-- andes_attack_st.md -->
## Andes Attack

- id: andes_attack_st
- year: 1988
- machines: Atari ST
- by: Jeff Minter (Llamasoft)

### Summary
Minter's Defender-style llama rescue, rewritten for the Atari ST from his 1982 VIC-20 game

### Plaque
Andes Attack is Jeff Minter's Defender-style shooter for the Atari ST, an updated version of his 1982 VIC-20 game.
A ship flies over a scrolling landscape, saving llamas from Zzyaxian landers. It is among Llamasoft's early Atari ST
games, and its engine went on to carry Photon Storm.

### About
Andes Attack is a side-scrolling shooter in the manner of Williams' Defender: the ship flies left and right over a
wrapping landscape, a scanner shows what is off screen, and landers come down to carry off the llamas on the ground.
Minter first wrote a game of this name for the unexpanded VIC-20 in 1982; the Atari ST game is a new program on the
same idea, described by Computer + Video Games at the time as an updated version of the old VIC-20 game.

On the ST it was a mouse and keyboard game: the mouse's height set the ship's altitude, the left button thrust, the
right button turned the ship round, and fire, smart bomb and shield were on the keyboard. The thrust builds up step
by step and the ship glides on for some seconds after it is let go, which gives the game its weight.

It was published by Llamasoft itself and reviewed in the British press in the spring of 1989, with marks from 55%
(ST Action) to 88% (C+VG) and 9/10 (Atari ST User). Minter later built Photon Storm on the same engine, and went on
to write Defender II for the ST - Defender itself, Stargate and his own sequel - in 1990.

### How to play
- Save the llamas from the Zzyaxian landers. Shoot the landers before they carry a llama away.
- Thrust builds your speed up gradually and the ship glides when you let go; reverse turns you round at once.
- Smart bombs clear the screen; you have only a few (the count is shown).
- The shield protects you while it is held, but its energy drains as long as it is up.
- A high score asks for three letters.

### Controls
- {LS} up / down: altitude
- {LS} left / right: face that way
- {LT}: thrust - the further you squeeze, the faster ({A}: full thrust)
- {RT}: fire (hold)
- {B}: smart bomb
- {X} or {Y}: reverse
- {LB} or {RB} (hold): shield
- {START}: pause
- {BACK}: our menu (save states, the control scheme, buttons, picture, return to the launcher)
- High score name: up / down picks a letter, {A} enters it
- Keyboard and mouse: mouse up / down for altitude, left button thrust, right button reverse; Left Shift fire,
  Control smart bomb, Alt (hold) shield, Right Shift pause, Space resume; F1 our menu

The menu's CONTROL SCHEME offers the older "stick thrust" scheme instead: the stick's left / right thrusts that way,
{LT} thrusts the way you face, {A} or {RT} fire, {Y} smart bomb, {X} reverse.

### Versions
- **Atari ST (1988)** - the original program (ANDES.BOY) run from its disk, with the remaster on top: 50 frames a
  second, sprites at four times the resolution moved at the display's rate, run-ahead, the CRT looks.

### In this collection
- The game is the original 68000 program, unchanged, running in the small Atari ST built into llamatron.exe (this
  project's "Llamasoft on the Atari"). On a real ST it drew 13 - 19 frames a second in play; here the emulated
  processor is faster during play, so it draws all 50, at the game's own speed.
- The pad controls are ours: arcade Defender controls with analog thrust on a trigger, tuned with the owner on a
  real pad. The altitude follows the stick directly; the thrust keeps the original's build-up and glide.
- The menu's STOCK ST puts the machine back to 8 MHz, the game's own frame rate and no remaster.
- Four save-state slots.
- The disk comes from the copies Jeff Minter distributes on Llamasoft's site. It arrived on a crack compilation disk
  (Medway 5); only the game's own files are kept, as "Andes Attack.st".
- Super Gridrunner's disk carries an essay by Minter about Andes Attack's reviews ("Yak reviews the reviewers").

### To check
- The year. The catalogue's 1988 is the launcher's earlier, unchecked year; Atarimania lists the ST game as 1989
  and its magazine reviews date from February - May 1989.
- The default buttons: res/atari/README.txt and the out-of-the-box layout in src/atari/remap.cpp put thrust on {LT}
  (and {A}) and fire on {RT}; the how-to-play page in src/atari/games.cpp says {RT} thrust and {A} fire. The list
  above follows README.txt and remap.cpp - to confirm on a pad.
- Whether Minter's essay on the reviews can be read from this collection's launcher (it was on X in the Atari
  release's own start screen).
- How many smart bombs a game starts with.
- "Zzyaxian" is spelt as on our how-to-play page; Llamatron's article spells its invaders "Zyaxxians".

### Sources
- src/catalogue.cpp (year and its source), src/launcher.cpp (tile, program, file)
- docs/atari/ATARI.md, "More Llamasoft ST games": the Andes Attack entry (controls found in the code, thrust,
  shield, frame rates, the crack disk, the Photon Storm entry's "the Andes Attack engine")
- src/atari/remap.cpp (kAndesArcade, kAndesStick), src/atari/games.cpp (how-to-play page), src/atari/games.h
- res/atari/README.txt (controls, what the remaster changes), docs/atari/README.md
- https://www.atarimania.com/game-atari-st-andes-attack_11061.html (1989, Llamasoft, review marks and dates)
- https://en.wikipedia.org/wiki/Jeff_Minter (Andes Attack, VIC-20, 1982; Defender II and Photon Storm, 1990)
- https://everygamegoing.com/larticle/Andes-Attack-000/43630 (C+VG's review, seen as a search result only: "an
  updated version of his old Vic 20 game")

---

<!-- trip_a_tron.md -->
## Trip-A-Tron

- id: trip_a_tron
- year: 1988
- machines: Atari ST
- by: Jeff Minter (Llamasoft)

### Summary
Llamasoft's large Atari ST light synthesiser, with its own language, KML, for writing light shows

### Plaque
Jeff Minter's large light synthesiser for the Atari ST, 1988. Patterns, starfields and laser figures are played
from the mouse and keyboard, and a built-in language, KML, lets the user write whole light shows. Its manual
insists it is "a synthesiser, not a sound-to-light program": the player performs it.

### About
Trip-A-Tron is the third of Jeff Minter's light synthesisers and much the largest of the early ones. The mouse moves
a light source and the button paints; the keyboard chooses among palettes, symmetries and pattern effects. Around
that sit a Control Panel of tools - waveform and oscillator editors, a starfield designer, a sequencer, picture
loaders, MIDI links between machines - and KML, a scripting language whose programs are tied to keys. The demos
supplied with it are KML programs: lasers, starfields and animated patterns started from the keyboard.

It was written for the Atari ST and published by Llamasoft in 1988; an Amiga version by Andy Fowler followed in
1990. The interface carries Llamasoft's humour: the MIDI screen is left by clicking "Naff Off". The manual is firm
about what the program is: "Trip-a-Tron is a synthesiser, not a sound-to-light program." It did not listen to music;
the user played it while music played. A VHS of music by Adrian Wagner, "Merak", used graphics made with it.

In Jeff Minter's own words Colourspace ST "is the direct ancestor of TRIP-A-TRON". The Virtual Light Machine, the
first of his light synthesisers to listen to music by itself, came next.

### How to play
There is nothing to win, and a great deal to explore. A first minute:

- The program opens on its title; a press takes you to performing. Move the light and hold paint.
- Change the palette, then the pattern effect, then the symmetry, one at a time, to see what each does.
- {B} steps through the demo's number-row programs: in one demo these are palettes, in the other lasers. {LT} loads
  the other demo.
- The right stick places the light on a circle about the centre and draws spirograph figures; in a starfield it
  flies the stars.
- {START} turns on the music modes. In the full mode the collection composes scenes for it in its own KML - lasers,
  ribbons, starfields, patterns - following the music's shape, and now and then plays one of Jeff Minter's own
  lasers or starfields from his demo disk.
- {Y} opens the Control Panel, where the tools are. The manual explains every icon; {B} leaves a tool screen.

### Controls
Performing:
- {LS}: move the light
- {RT}: paint (the further pressed, the denser)
- {RS} click: lock the paint on
- {RS}: place the light (spirograph); in a starfield, fly it
- {LB} / {RB}: tap for the previous / next palette; hold for the effect wheel / the symmetry wheel
- D-pad left / right: pattern effect
- D-pad up: next symmetry
- {A}: surprise me (a random palette, effect or symmetry)
- {B}: the demo's number-row programs in turn
- {X}: stop the patterns
- {Y}: tap for the Control Panel; hold for the plot stages
- {LT}: load the other demo
- {LS} click (held): the right mouse button
- {START}: music mode (off / pulse / full)
- {BACK}: the menu

In the Control Panel and its tools:
- {LS} / {RS}: the mouse pointer
- D-pad: step between icons; nudge the pointer on a tool screen
- {A} / {RT}: left mouse button
- {X} / {LT}: right mouse button
- {LB}: slow pointer
- {B}: back to the Control Panel
- Keyboard: the PC keyboard is the ST's; F9 the CRT look, F11 fullscreen, F12 music mode

### Versions
- **Atari ST (1988), original** - the original program on the collection's own Atari ST machine, with a pad layout,
  music modes that compose in KML, save states and a CRT look.

### In this collection
The program is the Lightsynth Collection's tripatron.exe: Trip-A-Tron's own code on a small Atari ST machine (a
68000 core with our stand-ins for TOS and GEM). The original's installer (TRIP1.TOS, included) is run unseen the
first time and the installed program kept in the user's data. The manual, typed up by James "Piku" Grimwood in 2003,
can be read in the launcher; a PDF of it is in the game files.

Added here: the pad layout, the music modes (Trip-A-Tron never reacted to sound), save states. Changed for safety:
choosing a palette can start background flashes, one of them an endless strobe; while performing these are calmed
to slow pulses or a dim glow (a setting). In the museum Trip-A-Tron plays in the sky outside the bedroom window, and
its disk can be played on the bedroom's Atari ST.

The Amiga version is not included.

### To check
- From the launcher's history card, with no source found: "two disks and a 145-page manual in an A5 binder"; the
  advert's wording ("not a sound to light program", an "interactive link between the ST and their imaginations");
  "It became shareware in 1992"; KML "of 120 commands" (the notes count 114 in the program). Wikipedia says only that
  it was released as shareware and that registering brought a ring-bound manual.
- Release year: 1988 by Wikipedia's Trip-a-Tron article and our catalogue; Wikipedia's Psychedelia article says 1987.
- "the manual on F1" in the history card: from the older Llamasoft on the ST build; not confirmed for this program.
- {X} "stops the patterns" (package readme) - the code notes say only that X presses Space.
- What KML stands for (Wikipedia: "supposedly 'Keyboard Macro Language'").

### Sources
- src/catalogue.cpp (1988: "Wikipedia, Trip-a-Tron").
- src/lightsynth/tripatron/CLAUDE.md (the machine, the installer, the pad in src/tripatron.cpp, the calm background,
  the music modes and KML composer, save states).
- Lightsynth\manuals\trip.txt (the manual, typed up by James "Piku" Grimwood, 2003: the "synthesiser, not a
  sound-to-light program" line, the MIDI screen and "Naff Off").
- Lightsynth\manuals\cst.txt (Jeff Minter's Colourspace ST readme: "the direct ancestor of TRIP-A-TRON").
- src/lightsynth/ls_tiles.cpp (history card; program and arguments); tools/lightsynth/package_readme.txt;
  docs/lightsynth/README.md.
- res/gamefiles.tsv (the installer and manuals ship); docs/museum/MUSEUM.md section 6 (the sky, the disks).
- https://en.wikipedia.org/wiki/Trip-a-Tron (1988, Atari ST, the Amiga port by Andy Fowler in 1990, shareware, KML,
  the Merak video's credit from Discogs).

---

<!-- super_gridrunner.md -->
## Super Gridrunner

- id: super_gridrunner
- year: 1989
- machines: Atari ST, Amiga
- by: Jeff Minter (Llamasoft)

### Summary
The 16-bit Gridrunner: a mouse-steered ship, a detachable nosecone and snakes that come down the grid

### Plaque
Super Gridrunner brought Jeff Minter's 1982 grid shooter to the Atari ST and the Amiga. The ship goes anywhere on
the grid, its nosecone can be left behind as a second gun, and power-ups appear in the series for the first time.
It was the last Gridrunner for more than a decade.

### About
Super Gridrunner is the Gridrunner idea rebuilt for 16-bit machines. Snakes of segments enter along the top rail and
work their way down the grid; the player's ship, which on the 8-bit machines kept to the bottom rows, now follows
the mouse anywhere on the grid. The ship's nosecone can be dropped at a spot and left there to fire on its own, and
the direction of its shot can be turned in five steps from straight up to straight down. Wikipedia's Gridrunner
article notes it as the first game of the series with power-ups.

The game has a level select that lets a player start again from near the furthest level reached, a table of forty
high scores, and a built-in manual called GAME SECRETS. One key is "voluntary martyrdom": it costs a life, blows up
whatever is vulnerable, and leaves a ghost ship fighting on.

Sources disagree on its dates (see To check). The Atari ST copy here is the one on the Llamatron disk, where it was
the bonus game beside Llamatron; the Amiga version is the same source code reassembled for that machine, with a
playfield forty lines taller. After it the series rested until Gridrunner++ in 2002.

### How to play
- Shoot the snakes as they come down the grid. They enter along the top rail, where shots cannot reach them: they
  can only be hit once they are down on the grid.
- Hold fire. Move anywhere - the ship is not tied to the bottom of the screen.
- The nosecone is a second gun. Let it go and it stays where you left it; hold its button and it comes back to the
  ship. Turn its shot up, outward, sideways or down to cover the part of the grid you are not in.
- Martyrdom gives up a life to blow up everything vulnerable - a last resort.
- On the level select you can start from any level up to the furthest you have reached.

### Controls
- {LS}: move the ship (the further you push, the faster); d-pad left / right: move slowly
- {RT} or {A}: fire (hold)
- {LT} or {X} (hold): call the nosecone back to the ship
- {RB} / {LB}, or d-pad up / down: turn the nosecone's shot one step up / down
- {RS}: the same - flick it up or down
- {Y}: voluntary martyrdom (costs a life)
- {START}: pause; {B} on the pause screen quits to the title
- {BACK}: our menu (save states, ship speed, picture, return to the launcher)
- Title: {A} play, {X} options, {Y} game secrets, {LB} more information
- Level select: d-pad left / right picks the level, up / down moves between the buttons, {A} presses the one you
  are on
- High score name: the d-pad picks a letter, {A} types it, {B} deletes, {START} is OK
- Keyboard and mouse: the mouse moves the ship, left button fires, right button holds the nosecone; Left Shift /
  Alt turn the nosecone's shot, Control martyrdom, Right Shift pause, Space resume, Q quit to the title; a name can
  be typed; Esc or F1 our menu

Both versions have the same controls.

### Versions
- **Atari ST (1989)** - the original program (GRIDRUNR.PRG, from the Llamatron disk) with the remaster: 50 frames a
  second, smooth motion at the display's rate, run-ahead.
- **Amiga (1989)** - the Amiga program on our own small Amiga 500, matched to the ST version: every control, the
  remaster, save states. Its playfield is taller; its sound is played in mono.

### In this collection
- Both versions are the original 68000 programs, unchanged, run by sgr.exe (from this project's Gridrunner
  Collection) in a built-in Atari ST and a built-in Amiga 500. The game was drawn 25 times a second by design (13 -
  20 on a real ST); here it draws 50, at its own speed.
- The stick steers what was a mouse game, with a light inertia.
- Two deliberate changes, each with a switch in the menu: snakes waiting under the top rail are shown only from 1.5
  seconds before they drop (in the original a few pixels of them show where shots cannot reach), and the level
  select unlocks the level you died on (the original: the one before).
- STOCK ST / STOCK AMIGA in the menu put the machine back as it was. Save states; rumble when a life is lost (not
  on a Bluetooth PlayStation pad).
- The Amiga's sound is mono because the machine pans each voice hard left or right and the game picks voices by
  effect: every explosion came from one speaker.
- The Amiga copy never saved its high scores (its loader was bypassed by the crack); ours keeps them.
- Files: "Llamatron ST.msa", the disk Jeff Minter distributes (this copy of Super Gridrunner is a cracked release:
  its title says "CRACKED BY THE ALIEN"); the Amiga disk is the Oracle crack.

### To check
- The dates. The catalogue has 1989 for both; the ST's is the launcher's earlier, unchecked year. Wikipedia's list
  of Minter's games says Amiga 1989, Atari ST 1991, and its Gridrunner article says "1991 for the Atari ST". The
  catalogue notes a boxed ST release still to be checked.
- Whether Super Gridrunner was the game sent to those who registered Llamatron (Wikipedia: registering "earned a
  second Llamasoft game"), or only shared its disk.
- What the power-ups are and how they are collected (not found in our notes).
- The nosecone is called "the drone" in one place in our notes; the game's own word should be used.

### Sources
- src/catalogue.cpp (years and their sources), src/launcher.cpp (tile, the ST / Amiga editions, files)
- docs/atari/ATARI.md, "Gridrunner (GRIDRUNR.PRG ...)": the game's states, keys, mouse, nosecone, martyrdom, entry
  lane, level select, high scores, frame rate
- docs/gridrunner/NOTES.md, "Super Gridrunner" and "Super Gridrunner Amiga"; docs/gridrunner/GRIDRUNNER.md
- src/atari/remap.cpp (kGridrunner), res/atari/README.txt (pad and mouse controls, the changes and their switches)
- NOTES.md (the fold: sgr.exe, one tile, files)
- https://en.wikipedia.org/wiki/Gridrunner (Super Gridrunner: power-ups, the series' last entry for over a decade)
- https://en.wikipedia.org/wiki/Jeff_Minter (Amiga 1989; Atari ST 1991)
- https://en.wikipedia.org/wiki/Llamatron (what registering Llamatron brought)

---

<!-- defender_2.md -->
## Defender II

- id: defender_2
- year: 1990
- machines: Atari ST
- by: Jeff Minter (Llamasoft); published by ARC

### Summary
Three games on one disk: Defender, Stargate and Minter's own sequel with new weapons and sectors

### Plaque
Defender II is Jeff Minter's Atari ST version of Williams' Defender, written in 1990. One program holds Defender,
its sequel Stargate, and a third game of Minter's own that mixes the two and adds new weapons, drones and sixteen
sectors reached by code words.

### About
Defender II is three games behind one title screen. Two are Minter's versions of Williams' arcade games Defender
(1981) and Stargate; the third, Defender II itself, is his own sequel. A reviewer of the time, Richard Karsmakers
in ST News, described what it adds: "toothpaste lasers", killer drones that fight by themselves, lightning lasers,
and mutated humanoids that become homing enemies. He found it harder than the other two.

All three are played the Defender way: fly left and right over a wrapping planet, watch the scanner, shoot the
landers before they carry off the humanoids, and keep the smart bombs for emergencies. Stargate adds the inviso
cloak. Defender II lets the player change ship and has an energy weapon, and its play is divided into sixteen
sectors of four levels; a code word typed on the player-select screen starts the game in a later sector.

The ST original was a mouse and keyboard game, and ST News found its controls took hours to learn before the game
showed itself "a brilliant jewel" (8.5 overall). It did not save its high scores. The game followed Andes Attack and
came out in the same year as Photon Storm.

### How to play
- On the title, pick Defender, Defender II or Stargate, then one player.
- Shoot the landers before they carry off the humanoids; a humanoid that is taken becomes a mutant.
- Thrust sets your speed; reverse turns the ship round. Smart bombs are few: keep them for emergencies.
- Stargate: inviso works while its button is held.
- Defender II: the ship button changes the ship; the inviso button fires the energy weapon. On the player-select
  screen the SECTOR row starts the game further in - any sector up to the furthest you have reached, or type a
  sector's code word.
- The game has no pause of its own: {START} freezes it.

### Controls
- Title: d-pad picks a game, {A} starts it; then {A} = one player
- {LS} up / down: climb / dive
- {LS} left / right: face that way
- {LT}: thrust - the further you squeeze, the faster ({A}: full thrust)
- {RT}: fire (hold)
- {B}: smart bomb
- {X} or {Y}: reverse
- {LB}: inviso (Stargate), the energy weapon (Defender II)
- {RB}: ship type (Defender II)
- {START}: pause (freezes the game)
- {BACK}: our menu (save states, the control scheme, buttons, picture, return to the launcher)
- Player select: up / down moves between the players row and the sector row; left / right on the sector row picks a
  sector; {X} there types a code (left / right the letter, {A} next letter, {B} gives up); {A} starts
- High score initials: the d-pad picks the letter, {A} fixes it, {X} deletes
- Keyboard: Control up, Left Shift down, Return thrust, Alt reverse, # fire, Right Shift smart bomb, Caps Lock
  inviso, Tab ship type; F1 our menu

The menu's CONTROL SCHEME offers the older "stick thrust" scheme instead: the stick's left / right thrusts that way,
{LT} thrusts the way you face, {A} or {RT} fire, {Y} smart bomb, {X} reverse.

### Versions
- **Atari ST (1990)** - the original program (DEFENDR2.PRG) run from its disk in its own 60 Hz mode, with the
  remaster on top.

### In this collection
- The original 68000 program, unchanged, in the Atari ST built into llamatron.exe. It runs in the game's own 60 Hz
  mode, as the arcade machines ran (the game adjusts its speeds for it); the menu can put it back to 50 Hz. The
  original drew every second frame by design; here it draws every frame, with the world's position the same frame
  for frame.
- High scores are kept between sessions (the original held them only in memory), and so is the furthest sector.
- The pad controls are ours: arcade Defender buttons with analog thrust on a trigger.
- The smart bomb's white flash is the game's own and is left as it is.
- Four save-state slots; STOCK ST in the menu puts the machine back as it was.
- The disk comes from the copies Jeff Minter distributes on Llamasoft's site: a cracked release (by The Alien),
  kept as "Defender 2.st". Its trainer (invincibility, friendly sprites) is not switched on.

### To check
- The default buttons (thrust on {LT} and {A}, fire on {RT}): as for Andes Attack, res/atari/README.txt and
  remap.cpp agree, the how-to-play page in games.cpp differs.
- Whether the crack's trainer options can be reached from this collection's launcher.
- The sector code words are in docs/atari/ATARI.md; whether to print them on the codex page is the owner's call.
- The rules given under "How to play" for humanoids and mutants are Defender's as generally described (Wikipedia,
  Defender 2000); not checked against this program.
- The Amiga version (Wikipedia: Amiga / Atari ST, 1990) is not in this collection.

### Sources
- src/catalogue.cpp (1990: Wikipedia, Jeff Minter: Games), src/launcher.cpp (tile, maker line, program, file)
- docs/atari/ATARI.md, "More Llamasoft ST games": Defender 2 (the three variants, control schemes, 60 Hz mode, frame
  rate, high scores, sector codes, the crack's trainer)
- src/atari/remap.cpp (kD2Arcade, kD2Stick), src/atari/games.cpp (how-to-play page)
- res/atari/README.txt (controls, what is changed), docs/atari/README.md
- https://st-news.com/issues/st-news-volume-6-issue-2/reviews/defender-ii (the publisher, what Defender II adds,
  the verdict and marks)
- https://en.wikipedia.org/wiki/Jeff_Minter (Defender II, Amiga / Atari ST, 1990)

---

<!-- photon_storm.md -->
## Photon Storm

- id: photon_storm
- year: 1990
- machines: Atari ST
- by: Jeff Minter (Llamasoft); published by ARC

### Summary
A free-roaming space shooter: clear each wave, gather plutonium, open the stargate, fly the tunnel

### Plaque
Photon Storm is Jeff Minter's 1990 space shooter for the Atari ST, built on the engine of Andes Attack. The ship
stays at the centre of a large world that scrolls in every direction. Each wave is a race against the enemy for
plutonium pods, ending in a flight through a hyperspace tunnel.

### About
Photon Storm is a shooter in open space. The ship sits in the middle of the screen and the world moves around it;
a scanner in the score area zooms in and out by itself to show what is near, and a head-up display marks the
stargate with a green triangle and the enemy Battlestar with a red circle. Killing every enemy in a wave opens the
stargate, which leads through a hyperspace tunnel - a bonus stage flown between walls - to the next level.

The second thread is plutonium. Pods float about the world; the player collects them, trailing them behind the
ship, and brings them to the stargate for bonus points and extra shielding in the tunnel. Enemy Abductors collect
them too, for the Battlestar. If it receives enough, every other enemy vanishes and the Battlestar comes for the
player, and it must be destroyed to end the wave.

On the ST the game was flown with the mouse: where the pointer stood from the centre gave one of sixteen
directions, one button fired and the other thrust. It was published by ARC in 1990 and released on the Amiga too.
ST Format (July 1990) gave it 51% and compared it to Oids, while praising the mouse control. Minter wrote it on the
engine he had made for Andes Attack.

### How to play
- Kill every enemy in the wave to open the stargate ("THE GATE IS OPEN - THE WAY IS CLEAR"), then fly into it.
- Thrust turns the ship to where you are pointing and speeds it up; without thrust it drifts on as it was.
- Collect plutonium pods and take them to the stargate. Shoot enemies carrying one (a white cross on the head-up
  display) to get it back. Too much plutonium at the Battlestar wakes it.
- You start with four smart bombs. Starflakes drop pellets when shot: pink acts as a smart bomb with a few seconds
  of shield, green gives about thirty seconds of shield, blue with a W gives a stronger laser for a while.
- Boost doubles your speed while its gauge lasts; it recharges when not in use.
- Single shots, held, fire one beam in place of three - and score double.
- In the tunnel, stay inside the walls. Too many collisions and the level starts again, without the bonus.
- Entering the stargate before it is open, with no plutonium aboard, teleports you to something worth finding.

### Controls
- {LS}: steer the ship; push far to fly
- {RS}: fire in any direction
- {A}: fire where the ship points
- {X}: thrust
- {RT}: smart bomb
- {LT} (hold): boost
- {LB} or {RB} (hold): single shots
- {START}: pause; {B} on the pause screen quits to the title
- {BACK}: our menu (save states, buttons, picture, return to the launcher)
- Title: {A} one player, {X} two players, {Y} switches between 360-degree twin stick (the default) and the
  original sixteen directions on one stick
- Keyboard and mouse: the pointer's place from the middle is the direction, left button fire, right button thrust;
  Control smart bomb, Left Shift boost, Alt single shots, Right Shift pause, Space resume, Q quit; F1 our menu

### Versions
- **Atari ST (1990)** - the original program (PHOTON.YAK) run from its disk with the remaster: 50 frames a second,
  smooth motion, and the ship flown, aimed and firing at any angle.

### In this collection
- The original 68000 program in the Atari ST built into llamatron.exe. It drew every second frame; here it draws
  all 50, with the game's state unchanged.
- Twin-stick play is ours. The game's turn, drift, shots and aim marker follow the stick's exact angle in place
  of sixteen steps, and the remaster draws the ship turned to that angle (the game has sixteen pictures of it).
  {Y} on the title gives the original sixteen directions back.
- One fix that cannot be switched off: the original divides by zero in the warp after a won bonus stage, about one
  time in ten, and crashes the machine. Here it does not.
- The pause is the game's own: a fountain toy, as its manual describes.
- Its manual, typed in by Parasite of LSD, is kept in res/atari/docs/PHOTONSTORM.TXT.
- Four save-state slots; STOCK ST in the menu puts the machine back as it was.
- The disk: a Llamasoft compilation disk from Jeff Minter's site; this collection keeps the game's own files as
  "Photon Storm.st".

### To check
- A search result reports that Minter, asked by ST Format in 1992 for the worst game he had written, answered
  "Photon Storm". The original page was not read; do not quote it until it is found.
- ST Format's 51% and the Oids comparison come from Atarimania's listing and a review seen as a search result.
- Whether the manual can be read from this collection's launcher.
- The Amiga version (Wikipedia: Amiga / Atari ST, 1990) is not in this collection.

### Sources
- src/catalogue.cpp (1990: Wikipedia, Jeff Minter: Games), src/launcher.cpp (tile, maker line, program, file)
- res/atari/docs/PHOTONSTORM.TXT (the game's manual: objectives, scanner, plutonium, Battlestar, starflakes, tunnel,
  stargate, pause)
- docs/atari/ATARI.md, "More Llamasoft ST games": Photon Storm (the disk, the Andes Attack engine, the 16
  directions, 360-degree and twin-stick hooks, frame rate)
- src/atari/remap.cpp (kPhotonStorm), src/atari/games.cpp, res/atari/README.txt (controls; the warp fix)
- docs/atari/README.md (credits: Photon Storm by Arc, 1990; the manual's typist)
- https://www.atarimania.com/game-atari-st-photon-storm_10221.html (ARC, 1990; ST Format July 1990, 51%; seen
  through a search result)
- https://en.wikipedia.org/wiki/Jeff_Minter (Photon Storm, Amiga / Atari ST, 1990)

---

<!-- llamatron.md -->
## Llamatron: 2112

- id: llamatron
- year: 1991
- machines: Atari ST
- by: Jeff Minter (Llamasoft)

### Summary
A llama against a hundred waves: Minter's shareware answer to Robotron, and his best-known ST game

### Plaque
Llamatron: 2112 is Jeff Minter's 1991 arena shooter, inspired by Robotron: 2084. A llama clears a hundred waves of
invaders while herding sheep, goats and camels to safety. Minter gave the whole game away as shareware and asked
five pounds of those who liked it; by March 1992, eight hundred had paid.

### About
Llamatron is played on a single screen. The llama runs in eight directions and fires a stream of shots; each wave
fills the arena with Grunts and stranger things, and ends when they are gone. Among them wander the Beasties -
llamas, sheep, goats and camels - which are collected for points; on Herd Waves collecting them all is the task.
Brains turn Beasties into Zombeasts that attack. Power-ups include smart bombs, extra lives, invincibility, hearts
that draw the Beasties in, and warps that skip five levels. There are a hundred levels.

It can be played with one joystick, firing the way the llama moves, with the fire button locking the angle; or
"Robotron style" with two, one to move and one to shoot. A computer-controlled droid can fight beside the player,
or a second player can join, sharing score and lives.

Minter released it in 1991 for the Atari ST and Amiga as shareware, with a PC version in 1992. Nothing was held
back: the full game was free to copy, with a request for 5 pounds, which at first brought a second game, a poster
and a newsletter. By March 1992 he had 800 registrations. It was well received - Amiga Format gave it 89% - and
GamesMaster placed it 93rd in its 1996 list of the hundred best games. Minter returned to it in 2011 with Minotron:
2112 for iOS, which is also in this collection.

### How to play
- Rescue the beasties. Kill everything else.
- Touching an enemy or its shot costs a life. A wave ends when the enemies that can be killed are dead.
- Walk over Beasties to collect them before the brains reach them.
- Pick up what the enemies drop: smart bombs, lives, invincibility, hearts, warps.
- On the title, choose 1 PLAYER, PLAYER + DROID or TEAM, and how you want to aim: {A} starts a twin-stick game, {X}
  a one-stick game.

### Controls
- {LS} / d-pad: move
- {RS}: shoot (twin-stick game)
- {A}: fire / lock the fire angle (one-stick game)
- {START}: pause
- {BACK}: our menu (save states, buttons, kill flash, picture, return to the launcher)
- Title: {A} starts a twin-stick game, {X} a one-stick game; left / right choose 1 PLAYER, PLAYER + DROID or TEAM;
  up / down 1 or 2; {RB} analog aim on / off
- Pause screen: {START} resumes, {Y} the Ozric tentacle on / off (play with it on {LS} and {A}), {B} quits to the
  title
- A second pad plays player 2 in TEAM
- Keyboard: W A S D move, with Space as that stick's fire; cursor keys shoot, with Enter as that stick's fire;
  P pause, O resume, X (in play) quit to the title; F1 our menu

### Versions
- **Atari ST (1991)** - the original program (TRON1MEG.PRG) from the Llamatron disk, with the remaster: full frame
  rate on the busy waves, sprites at four times the resolution moved at the display's rate, run-ahead.

### In this collection
- The original 68000 program, unchanged, in the Atari ST built into llamatron.exe (the program is named after this
  game: it was the first one it ran). On a real ST the busiest waves slowed down; here the processor is faster
  during play and the game keeps its own speed.
- Twin-stick play is the game's own "Robotron style" mode, given the second stick. Analog aim - shots in any
  direction and not eight - is ours, and off unless turned on with {RB} at the title.
- The white flash on every kill is removed; the menu's KILL FLASH brings it back white or as a softer blue.
- The game's digitised sound and its high-score saving work as on the ST.
- Four save-state slots; STOCK ST in the menu puts the machine back as it was.
- The disk is "Llamatron ST.msa", as Jeff Minter distributes it. Super Gridrunner is on the same disk and has its
  own tile.

### To check
- Wikipedia's Llamatron article lists the Amiga version in 1991 too, while quoting Minter in March 1992 that the
  Amiga release was "just out". Only the ST version is here.
- The second game sent to those who registered: not named in the sources read.
- "His best-known ST game" in the Summary is the writer's judgement - keep, reword or source.
- Which enemies cannot be killed, and the exact rule that ends a wave: from general knowledge of the game, not
  checked in our notes.

### Sources
- src/catalogue.cpp (1991: Wikipedia, Llamatron), src/launcher.cpp (tile, program, file)
- docs/atari/ATARI.md, "The program (TRON1MEG.PRG)", "Controls (what the game does ...)", "Performance"
- src/atari/remap.cpp (kLlamatron), src/atari/games.cpp (how-to-play page: "Rescue the beasties. Kill everything
  else.")
- res/atari/README.txt (pad and keyboard controls, kill flash, analog aim), docs/atari/README.md
- https://en.wikipedia.org/wiki/Llamatron (release, shareware terms, registrations by March 1992, gameplay,
  reviews, GamesMaster's list, Minotron: 2112)
- https://en.wikipedia.org/wiki/Jeff_Minter (Llamatron: 2112, Amiga / Atari ST 1991, PC 1992; inspired by
  Robotron: 2084)

---

<!-- rmc_st.md -->
## Revenge of the Mutant Camels

- id: rmc_st
- year: 1991
- machines: Atari STE, Atari TT
- by: Jeff Minter (Llamasoft)

### Summary
The 16-bit Revenge: a giant camel and a goat walk and shoot through waves of very odd enemies

### Plaque
Jeff Minter remade his 1984 Commodore 64 game for the Atari STE in 1991 and released it as shareware. A giant
camel walks across scrolling landscapes, spitting at telephone boxes, Polo mints and exploding sheep, with a goat
at its side for a second player. Two builds are here: the STE's and the TT Megamix.

### About
Revenge of the Mutant Camels is a horizontally scrolling shooter in which the player is the camel. It walks, jumps
and sits, and fires a stream of shots; power-ups change the weapon. The 16-bit game is an enhanced remake of the
1984 Commodore 64 original, and its best-known addition is the goat: a two-legged companion run by the computer
or by a second player, which can ride on the camel's back when the camel crouches, joining their fire.

The enemies change with every wave and are the point of the game: British telephone boxes, Polo mints, exploding
sheep, skiing kangaroos and men on flying toilets, among others. Between waves the pair warp on to the next.

Minter released it as shareware, as he had Llamatron. Its credits say it was made in the autumn of 1991. The
version for the STE uses that machine's digital sound and larger palette and needs one megabyte; the TT Megamix was
written for the faster Atari TT, with 32 bullets on screen where the STE has 8, and twice the objects. Versions for
the Amiga and the PC followed.

### How to play
- Walk on, shoot everything, survive the wave. Collect what is dropped: power-ups change your weapon.
- Up jumps and down sits. While fire is held the camel neither jumps nor sits, so the stick only aims.
- With the right stick the camel spits wherever the stick points, in any direction.
- Two players: the second pad is the goat. Sit the camel down and the goat can climb on.
- The TT Megamix opens with its shareware screen: fire goes on.

### Controls
- {LS} / d-pad: move the camel - up jumps, down sits
- {RS}: aim the spit in any direction
- {A}, {X} or {RT}: fire (hold)
- {START}: pause; {B} on the pause screen goes back to the game's menu
- {BACK}: our menu (save states, buttons, picture, return to the launcher)
- A second pad: player 2, the goat
- Keyboard: cursor keys move, Space fires, P pause, O resume; F1 our menu

Both builds have the same controls.

### Versions
- **1 MB STE (1991)** - the STE build (REVSTE1M.TOS), with the remaster: 50 frames a second and smooth motion.
- **TT Megamix (1991)** - the build written for the Atari TT (REVTT.TOS): 32 bullets where the STE has 8, twice
  the objects. It was the shareware release and shows its shareware screen first.

The launcher shows one tile; the version button switches between the two.

### In this collection
- Both are the original 68000 programs, unchanged, in the Atari ST built into llamatron.exe, with the STE's
  digital sound and colours emulated for them. On real machines they drew 15 - 19 (STE) and about 9 (TT Megamix, on
  an 8 MHz ST) frames a second in play; here both draw 50.
- Aiming with the right stick is ours.
- The game's screen flashes are softened.
- The TT Megamix's shareware screen is kept, but fire skips it at once (the original waited 40 seconds).
- Yak's own notes (README.TXT) are on both disks.
- Four save-state slots; STOCK ST in the menu puts the machine back as it was.
- Files: "Revenge of the Mutant Camels (1MB STE).stx" and "Revenge of the Mutant Camels (TT Megamix).st", from the
  copies Jeff Minter distributes on Llamasoft's site. Either one alone is enough for the tile.

### To check
- The year. The catalogue has 1991 (Wikipedia's list of Minter's games: Amiga / Atari ST 1991, PC 1994; the game's
  credits: "created autumn 1991"); Wikipedia's article on the game says the ST, Amiga and PC versions were released
  as shareware in 1992.
- What exactly rides on what: Wikipedia has the goat mounting the crouching camel; not checked in play.
- How the wave ends and what the bonus screen counts: not in the sources read.
- Whether Yak's notes can be read from this collection's launcher.
- An earlier 512K ST build exists (REVENGE.TOS, on a D-Bug crack disk); the launcher lists only the 1 MB STE and TT
  builds.

### Sources
- src/catalogue.cpp (1991, "ATARI STE - TT"), src/launcher.cpp (tile, the two editions, files)
- docs/atari/ATARI.md, "More Llamasoft ST games": RMC, RMC 1 MB STE, RMC TT Megamix (Jeff's notes: 32 bullets,
  twice the objects; the shareware screen; frame rates; the camel's animation)
- src/atari/remap.cpp (kRmc), src/atari/games.cpp (how-to-play page; "created autumn 1991" from its credits)
- res/atari/README.txt (controls; "Revenge's flashes are softened"), docs/atari/README.md
- https://en.wikipedia.org/wiki/Revenge_of_the_Mutant_Camels (the C64 original, the enhanced shareware versions,
  the goat, the enemies)
- https://en.wikipedia.org/wiki/Jeff_Minter (Amiga / Atari ST 1991; PC 1994; "enhanced re-release")

---

<!-- hardcore.md -->
## Hardcore

- id: hardcore
- year: 1992
- machines: Atari ST
- by: Jeff Minter (Llamasoft)

### Summary
Unfinished and never released: four guns on the edges of the field, and a puck that kills

### Plaque
Hardcore is a game Jeff Minter did not finish. What survives is a five-level evaluation demo from 1992, sent out to
testers with his notes. Four guns ride the edges of the field and fire by themselves, while a puck ricochets about
killing what it touches. It was never released.

### About
Hardcore is an arena shooter turned inside out. The player does not have a ship in the field: four blasters sit on
the four edges of the field, one on each, and move together along their edges as the player points. They fire by
themselves. A button fires the side lasers along all four tracks. A puck bounces
around the field and destroys enemies it hits; its "intelligence" can be switched on and off. Sheep bring
power-ups.

The program calls itself a five-level evaluation demo. It came with a text by Minter for the people trying it,
listing the controls, the power-ups and some keys that only make sense in a test build, such as one that skips to
the next level. Its title screen is signed YAK 1992.

No finished version is known to have followed, and the game was not sold. Wikipedia's list of Minter's games
includes it as "Hardcore (Atari ST, 1992)". It is here as a piece of Llamasoft's history from the years between
Llamatron and the Jaguar.

### How to play
- Point where you want the guns: the four blasters follow, each along its own edge. They fire by themselves.
- The side lasers fire along all four tracks at once.
- The puck is on your side: it ricochets around and kills what it hits.
- Collect the power-ups the sheep bring.
- There are five levels.

### Controls
- {LS}: move the guns (d-pad: slowly)
- {RS}: put the guns at that spot
- {A} or {RT}: side lasers; on the title, start
- {Y}: puck intelligence on / off
- {START}: pause
- {BACK}: our menu (save states, buttons, picture, return to the launcher)
- Keyboard and mouse: the mouse moves the guns, left button fires the side lasers; P pause, O resume, S strobes,
  N next level; F1 our menu

### Versions
- **Atari ST (1992), evaluation demo** - the unfinished program (HARDCORE.PRG) as it was circulated, with the
  remaster: 50 frames a second and smooth motion.

### In this collection
- The original 68000 program, unchanged, in the Atari ST built into llamatron.exe. On a real ST it drew 15 - 20
  frames a second in play; here it draws 50, with the same score and end screen from the same play.
- The game starts with its own strobes switched off (its S key, pressed for you); S brings them back.
- The pad rumbles with the puck.
- Four save-state slots; STOCK ST in the menu puts the machine back as it was.
- The disk comes from the copies Jeff Minter distributes on Llamasoft's site: a D-Bug compilation disk (number
  100), of which only Hardcore's own files are kept, as "Hardcore.st". Minter's notes for testers are on that disk.

### To check
- The year. The catalogue has 1992 (its title screen: "YAK 1992"; Wikipedia). This project's older Atari texts say
  1991 (res/atari/README.txt, the how-to-play page).
- Why it was left unfinished, and who the testers were: no source read. Minter's own notes on the disk should be
  read for the second draft - they also list the power-ups, which are not given here.
- "Sent out to testers" rests on our notes' description of the disk's text ("Yak's Hardcore notes for testers");
  the wording should be checked against that text.
- What switching the puck's intelligence changes in play.
- Whether Minter's notes can be read from this collection's launcher.

### Sources
- src/catalogue.cpp (1992: its title screen, Wikipedia; note "UNFINISHED"), src/launcher.cpp (tile, program, file)
- docs/atari/ATARI.md, "More Llamasoft ST games": Hardcore (the evaluation demo, the blasters on four edges, side
  lasers, puck, sheep, keys from Yak's notes, strobes, frame rates, the D-Bug disk and its document reader)
- src/atari/remap.cpp (kHardcore), src/atari/games.cpp (how-to-play page)
- res/atari/README.txt (controls; rumble; strobes), docs/atari/README.md
- https://en.wikipedia.org/wiki/Jeff_Minter ("Hardcore (Atari ST, 1992)")

---

<!-- llamazap.md -->
## Llamazap

- id: llamazap
- year: 1993
- machines: Atari Falcon030
- by: Jeff Minter (Llamasoft); published by Atari

### Summary
Minter's Falcon030 shooter: 25 stages, three ships, power-ups bought with tokens in mid-fight

### Plaque
Llamazap is Jeff Minter's shooter for the Atari Falcon030, published by Atari in 1993. Its 25 stages change style
as they go, with Llamatron and Gridrunner among them. It needed a Falcon and a Jaguar-style joypad, whose number
keys bought the power-ups, so few people have ever played it.

### About
Llamazap is, in its manual's words, "an action game of 25 stages" in which a heavily armed llama sets out "to
destroy invading alien hordes and protect innocent herbivores". Most stages are flown in a spaceship over a planet
that scrolls both ways, in the line of Defender and Minter's own Andes Attack: the ship accelerates left and right,
and while fire is held it keeps facing the way it was, so it can retreat from an enemy while shooting at it. Every
fifth stage is a Transition Level, where the llama leaves the ship and fights on hoof; these include stages played
as Llamatron and as Gridrunner. The game is won by beating the last boss in level five, section five.

There are three ships - the Phoenix, the Falcon and the Condor - each with its own weapons. Enemies drop tokens,
and tokens buy power-ups from a grid of nine: speed, main weapon power, a special weapon, an indestructible Orb that
hovers by the ship, shield repair, and Insurance, which keeps everything through a lost life. Twelve tokens saved
turn into an extra life.

The grid was laid out like the number keys of Atari's new joypad, the one later sold with the Jaguar, and the game
could not be played without one. Atarimania records that it was shown at COMDEX in 1992 and CeBIT in 1993, with
music by Matthew Simmonds; ST Format gave it 91% in October 1993. Tempest 2000, for Atari's Jaguar, followed in 1994.

### How to play
- Pick a ship: Phoenix, Falcon or Condor (the Condor is the easy one). You can change later for a token.
- Fly left and right over the planet and shoot the invaders. Hold fire to keep facing one way while you move.
- Collect the square tokens that enemies drop. Camel tokens are money; S tokens fire your special weapon free.
- Hold the power-up button: the game stops and shows what your tokens will buy. A power-up costs as many tokens as
  its number, from 1 to 9. Insurance (9) keeps your weapons when you lose a life.
- Watch the shield gauge at the lower left; Restore Shield (7) refills it.
- You start with five lives. Extra lives come only from saving twelve tokens - and not during a Transition Level,
  so save lives up for every fifth stage. Its controls are shown before it begins.
- The start menu's Test-Fly lets you try every ship and weapon in peace.

### Controls
- {LS} / d-pad: fly / move
- {A} or {RT}: fire (hold for rapid fire)
- {X}: fire too (the joypad's C button)
- {B}: on hoof, jump; on the Llamatron stages, lock the fire angle
- {LB} (hold): the power-up menu - the game stops, {RS} picks a power-up, let go of {LB} to buy it; {B} in the menu
  clears the pick
- {RS} (click): change ship (costs a token)
- Picking a ship: {X} Phoenix, {A} Falcon, {B} Condor
- {RS}: aims the shots on the Llamatron stages (stages 5 and 21); let go for the game's own aim
- {START}: pause; {B} there goes back to the start menu
- {Y}: on the player names menu, rename the one picked
- {BACK}: our menu (save states, start at stage, buttons, picture, return to the launcher)
- Keyboard: cursor keys move, Z fire, X the joypad's B, C its C, the digits its number keys, O option, P pause,
  Esc the start menu; F1 our menu

### Versions
- **Atari Falcon030 (1993)** - the original program (LLAMAZAP.PRG) on a built-in Falcon030, complete on any pad,
  with the remaster: 50 frames a second (the original drew 25), smooth motion, run-ahead.

### In this collection
- The original program, unchanged, on a small Falcon030 built into llamatron.exe: a 68030, 4 MB, the Falcon's
  256-colour overscan picture, its blitter, and the joypad on the enhanced port. The game's sound program for the
  Falcon's DSP chip is not emulated; our own mixer plays its MOD music and effects in its place, in stereo.
- The power-up menu on {LB} is ours, made from the game's own icons, names and costs: pads have no number keys.
- Twin-stick aim on the Llamatron stages is ours (the menu's TWIN STICK switches it off).
- The game's copy protection asked for a word from the manual at the start; it is answered for you.
- START AT STAGE in the menu begins at any of the 25 stages. STOCK FALCON puts the machine back as it was: the
  68030's own 16 MHz, 25 frames a second, no remaster.
- Its manual, typed in for this project from the scans at Atarimania, is kept in res/atari/docs/LLAMAZAP.TXT.
- Four save-state slots.
- The disk is the retail disk as preserved ("Llamazap (Falcon030).st"); the game is long out of sale.

### To check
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

### Sources
- src/catalogue.cpp (1993: Atarimania), src/launcher.cpp (tile, maker line "LLAMASOFT - ATARI", program, file)
- res/atari/docs/LLAMAZAP.TXT (the manual: the description quoted, ships, power-ups, tokens, lives, Transition
  Levels, winning)
- docs/atari/ATARI.md, "Llamazap: the Atari Falcon030" (the machine, the joypad, the power-up menu, the manual
  check, the sound)
- src/atari/remap.cpp (kLlamazap), src/atari/games.cpp (how-to-play page), res/atari/README.txt (controls,
  settings), docs/atari/README.md ("What's new in 3.0": Llamazap)
- https://www.atarimania.com/game-atari-st-llamazap-falcon030_31761.html (1993, Atari Corporation, credits, shows,
  review marks)
- https://en.wikipedia.org/wiki/Jeff_Minter (Llamazap listed as 1995; Tempest 2000 and Defender 2000)
- https://everygamegoing.com/larticle/llamazap-000/49214/ (ST Format's review, seen as a search result only)

---

<!-- t2k.md -->
## Tempest 2000

- id: t2k
- year: 1994
- machines: Atari Jaguar
- by: Jeff Minter (Llamasoft) for Atari

### Summary
Atari's arcade Tempest rebuilt for the Jaguar with power-ups, a jump, bonus rounds and a techno soundtrack

### Plaque
Jeff Minter's 1994 reworking of Atari's arcade Tempest for the Jaguar: a claw on the rim of a wire web, with
power-ups, a jump, a helper droid and a techno soundtrack. It became the game the Jaguar is best remembered for, and
set the pattern for every tube shooter Llamasoft made afterwards.

### About
Tempest 2000 is a tube shooter. The player's claw moves around the near rim of a web drawn in lines; enemies climb
the web's lanes from the far end and must be shot before they reach the rim. Dave Theurer's Tempest (Atari, 1981)
set those rules. Jeff Minter's version for the Atari Jaguar kept them and added power-ups, a jump, a droid that
fights beside the claw, particle explosions, bonus rounds between webs and a techno soundtrack (composers credited:
Alastair Lindsay, Ian Howe and Kevin Saville of Imagitec Design).

The cartridge holds four games: Tempest 2000 itself (100 webs), Tempest Plus (with a droid on the player's side),
Traditional Tempest (the arcade rules) and Tempest Duel, two players fighting on one web. Finishing all 100 webs
opens Beastly Mode, a harder game.

Atari published it in North America on 13 April 1994 and in Europe on 27 June 1994. Reviews were very good:
Electronic Gaming Monthly named it its Jaguar Game of the Year for 1994. Versions for MS-DOS, the Sega Saturn, the
PlayStation (as Tempest X3) and the Macintosh followed between 1996 and 1998, made by other studios. For Llamasoft
it was the start of a line that runs through Tempest 3000, Space Giraffe, TxK and Tempest 4000.

### How to play
- Move the claw around the rim and shoot down the lanes. An enemy that reaches the rim walks along it and takes the
  claw if it catches it.
- Collect the power-ups that shot enemies leave: the Particle Laser (stronger shots), Jump (leave the rim for a
  moment, and shoot what is on it) and the A.I. Droid, among others.
- The Superzapper clears the web once per web. Used a second time it destroys a single enemy.
- When a web is cleared the claw flies down it: steer clear of the spikes left in the lanes, or shoot them first.
- Three warp tokens open a bonus round after the web. Completing it skips five webs ahead.
- Progress is kept: a new game can start from a web already reached.

### Controls
- {LS} / d-pad: move the claw
- {A}: fire
- {X} or {RT}: jump (once the Jump power-up is held)
- {B} or {RB}: Superzapper
- {Y}: the Jaguar's Option button
- {LB}: change the camera view
- {START}: pause
- {BACK}: the settings menu (every button and key can be changed there)
- Keyboard: arrows move, Z fires, X jumps, C is the Superzapper, O is Option, P or Enter pauses, V changes the
  camera view, Esc opens the settings menu
- Spinner / mouse: turns the claw; left click fires, right click jumps, middle click is the Superzapper

Native only:
- Two players (Tempest Duel and the two-player games): a second pad
- Three stick modes in the settings: left / right, aim (point the stick at a lane) and direct

Jaguar only:
- Two stick modes in the settings: left / right and aim

### Versions
- **Native (1994 game, PC program of 2026)** - the default. The cartridge's own code rebuilt as a PC program by
  Frogacuda and jedeyesniv, with no emulator. Graphics: Remaster (the default), Frogacuda's Enhanced, or Original
  (the cartridge's picture). Five save-state slots, 3D sound, button remapping.
- **Jaguar (1994)** - the cartridge emulated (Virtual Jaguar), with the Remaster renderer drawing the web, the shapes
  and the effects in high resolution at the screen's refresh rate, widened for wide screens. Renderer "Emulation"
  shows the original picture. High scores and options are saved as the cartridge saved them; five save-state slots.

{X} on the tile changes the version.

### In this collection
The game is not included. Both versions need the player's own Tempest 2000 cartridge image (a .jag or .j64 file
with "Tempest" in its name) in the Game Files folder; until it is there the tile says which file is missing.

The programs come from the Tempest Collection, where their bugs are fixed first. Both versions have a Cheats menu
(Beastly Mode, every start level, a warp to a chosen bonus round) and a Bonus round height setting: the original
stops the climb in the rings round at about a third of the way to the highest rings, Full range reaches every ring.
The native version keeps the highest webs reached between sessions. Tempest 2500: Space Horse, a bonus mode built on
the native version, has a tile of its own.

### To check
- The arcade-rules game: Wikipedia calls it "Traditional Tempest"; the launcher's card says "Tempest Classic". Which
  does the cartridge's menu say?
- "The game the Jaguar is best remembered for" is the launcher card's wording, not a sourced claim.
- Wikipedia gives a sales figure (more than 30,000 Jaguar copies by 1 April 1995); left out until its source is read.
- The spike rule at the end of a web is written from general knowledge of Tempest, not from a file here.
- The jump needing its power-up: from Wikipedia's list of power-ups, not checked in play.

### Sources
- src/tempest/tempest_tiles.cpp (CardFor "t2k": the four games, the versions, the controls; Missing: the file needed)
- docs/tempest/README.md ("Per game", Tempest 2000: both versions' features; credits)
- docs/tempest/TEMPEST.md (the level select kept between runs; the cheats)
- src/catalogue.cpp (1994, Jaguar), src/launcher.cpp (the tile)
- https://en.wikipedia.org/wiki/Tempest_2000 (release dates, composers, modes, power-ups, bonus rounds, ports, awards)

---

<!-- vlm.md -->
## Virtual Light Machine

- id: vlm
- year: 1995
- machines: Atari Jaguar CD
- by: Jeff Minter (Llamasoft) for Atari

### Summary
The Jaguar CD's built-in light synthesiser: the first of Jeff Minter's that listens to the music itself

### Plaque
Built into the Atari Jaguar CD: put in a music CD and the Virtual Light Machine turned it into light. The Jaguar
analysed the sound and drew one of 81 effects that moved with it. It was the first of Jeff Minter's light
synthesisers to listen to music by itself, and it can still be steered by hand.

### About
The Virtual Light Machine - VLM-1 - is the light synthesiser in the Atari Jaguar CD's built-in CD player. When an
audio CD played, the Jaguar's sound processor ran a Fourier transform on the music and its graphics processor drew
an effect that followed the bass, the beats and the spectrum. The effects are laid out as nine banks of nine, chosen
on the Jaguar pad's number keypad; they have no names, only a bank and effect number. A tenth bank, the one behind
the machine's start-up screen, is hidden in the program.

Earlier light synthesisers from Llamasoft - Psychedelia, Colourspace, Trip-A-Tron - made no use of sound: the player
watched or listened and performed. The VLM listens by itself, which made it something that could be left running as
well as played. Playing it is still possible: in "VLM mode" the pad steers a point inside the effect, and three
buttons trigger its envelopes by hand.

A prototype, VLM-0, had been shown at concerts and raves before it; VLM-2 followed in Nuon DVD players in 2000, and
the line led to Neon on the Xbox 360.

### How to play
Play music on the PC first: in silence the VLM draws nothing.

- Left to itself it changes effect now and then (every 60 seconds by default, never while the music is silent).
- Choose effects yourself with the d-pad: left / right through a bank's nine effects, up / down between banks.
- Push the left stick to steer the effect. The first touch switches the VLM into its VLM mode; about half of the
  effects follow the stick.
- {A}, {B} and {X} are the Jaguar's A, B and C: each triggers one of the effect's envelopes, as a beat would.
- The right stick plays the CRT++ trails laid over the picture (this collection's look, not part of the VLM).

### Controls
- D-pad left / right: previous / next effect
- D-pad up / down: bank
- {LS}: steer the effect (the VLM's own interactor; the first touch turns VLM mode on)
- {RS}: the CRT++ trails - right Pulse, left Slow-mo, up Rush, down Shrink
- {A} / {B} / {X}: the Jaguar's A / B / C (envelope triggers)
- {Y}: a random effect
- {LB} / {RB}: previous / next effect
- {START}: automatic changes on / off
- {BACK}: the menu
- Keyboard: arrows effect and bank, R random, Z X C the Jaguar's A B C, the number row with - and = the Jaguar's
  keypad (- is *, = is #: hold *, press the bank's digit, then the effect's); Esc the menu, F11 fullscreen

### Versions
- **Atari Jaguar CD (1995), native** - the VLM rebuilt as a PC program: every frame the same as the Jaguar's, checked
  against an emulated Jaguar, listening to the PC's sound in place of the CD, and widened to fill the screen.

### In this collection
The program is the Lightsynth Collection's vlm.exe. There is no emulator in it: each part of the VLM's graphics and
sound code was rebuilt and compared with an emulated Jaguar frame by frame over all 90 effects. It reads the VLM's
data from VirtualLightMachine.jag - mwenge's build of the Jaguar CD's boot ROM from his reconstructed source. That
file is firmware and is not included: put it in the Game Files folder (the tile says so until it is there).

Added here: widescreen (the canvas made wider around the same coordinates; a setting turns it off), names for the
effects (ours, the original has none), automatic changes on a timer or on the beat, the CRT++ look. Left out of
automatic and random choice: the hidden bank 10 (it shows the Jaguar logo over every effect), bank 9 (nearly black
in our build; why is not known) and six other mostly black effects. The d-pad still reaches them all. Not done:
the VLM's edit mode.

The VLM also appears behind the game in the Tempest 2500 tile, and in the museum's Tempest Zone, where the visitor
walks inside its picture.

### To check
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

### Sources
- src/catalogue.cpp (1995: "Wikipedia, Atari Jaguar CD (1995)").
- docs/lightsynth/LIGHTSYNTH.md ("Virtual Light Machine (vlm.exe)": the cartridge file, audio in, effects and
  banks, names, controls, auto change, widescreen, the checks); src/lightsynth/vlm_menu.cpp (the menu's control
  rows and bindable actions).
- src/lightsynth/ls_tiles.cpp (history card; the file it needs); tools/lightsynth/package_readme.txt;
  docs/lightsynth/README.md.
- tools/gamefiles.py and res/gamefiles.tsv (VirtualLightMachine.jag: class "bios", bring your own).
- docs/museum/MUSEUM.md section 7 (the Tempest Zone).
- https://en.wikipedia.org/wiki/Virtual_Light_Machine (VLM-0, VLM-1, VLM-2; what it does with an audio CD).
- https://en.wikipedia.org/wiki/Jeff_Minter (VLM-1 for the Jaguar CD; the later VLM-2 and Neon).
- https://github.com/mwenge/vlm (the reconstructed source and the .jag build).

---

<!-- defender_2000.md -->
## Defender 2000

- id: defender_2000
- year: 1996
- machines: Atari Jaguar
- by: Jeff Minter (Llamasoft); published by Atari

### Summary
Llamasoft's Jaguar Defender: the arcade game as it was, a Plus version, and a wild 2000 mode

### Plaque
After Tempest 2000, Atari gave Jeff Minter another arcade classic to remake for the Jaguar. Defender 2000 holds
three games: Classic, a recreation of the 1981 original; Plus, with new looks and weapons; and 2000, with power-ups,
droids and bonus rounds. It was his last game for Atari.

### About
Defender 2000 is three versions of Defender on one cartridge. Classic recreates the 1981 arcade game, with graphics
and play close to the original. Plus keeps that game and modernises its look, with small additions such as the
lightning laser. Defender 2000 itself goes much further: power-ups that add AI droids, a shield that takes two
hits, rapid fire and the lightning laser; tougher enemies; and warp tokens which, once the ship is fully powered
up, open 3D bonus rounds that skip five levels. In all three the task is Defender's: fly over the planet, watch the
radar, shoot the landers that abduct the humans, and stop the humans becoming mutants. There are over a hundred
levels and two difficulty settings, Tikka Masala and Vindaloo.

The game came from a 1994 agreement between Atari and Williams to remake arcade games; Minter proposed the Jaguar
Defender and was given it. It was planned for cartridge, moved to the Jaguar CD, and moved back to cartridge,
which meant the soundtrack by Alastair Lindsay - who also wrote Tempest 2000's - was converted to tracker music.
Minter finished it in December 1995 and left Atari afterwards. It was released in North America on 14 February
1996.

Its reception was mixed, with marks from 3/10 (Edge) to 9/10; Classic mode was the most praised. Minter had
already made Defender-style games for the Atari ST twice, Andes Attack and Defender II, both also in this
collection.

### How to play
- Choose Classic, Plus or Defender 2000 on the game's menu.
- Shoot the landers before they carry the humans to the top of the screen. Catch a falling human and set him down.
- Thrust and reverse are buttons, as on the arcade machine: the stick's up and down fly the ship, thrust moves it
  the way it faces, reverse turns it round.
- Smart bombs clear the screen; they are few.
- Plus and 2000: the lightning laser is a second weapon. In 2000, collect power-ups, then warp tokens for the
  bonus rounds.

### Controls
- {LS} up / down, d-pad: fly
- {A}: fire
- {RT}: thrust
- {LB} or {LT}: reverse
- {B} or {RB}: smart bomb
- {X}: lightning laser (Plus)
- {Y}: the Jaguar pad's Option
- {START}: pause
- {BACK}: our menu (save states, controls, picture, return to the launcher)
- In the game's own menus: {A} selects, {B} goes back
- Keyboard: arrows fly, Z fire, Space thrust, Shift reverse, C smart bomb, X lightning laser, O option, P pause;
  Esc our menu; F8 native renderer / the Jaguar's own picture, F7 smooth motion, F6 wide screen, F4 high-res art,
  F9 CRT, F11 fullscreen

By default the stick's left / right also turn and thrust the ship, as the game itself does it; the menu's "Stick
left / right" can switch that off for pure arcade controls. In Classic, fire repeats while held (the menu's "Auto
fire" switches that off).

### Versions
- **Atari Jaguar (1996)** - the cartridge, run on an emulated Jaguar with our own renderer on top: smooth motion at
  the display's rate (the game updates 30 times a second), a wide screen, and the cartridge's art upscaled four
  times. Each of these can be switched off, down to the Jaguar's own picture.

### In this collection
- The game is the original cartridge program, run by d2k.exe on the Virtual Jaguar core (GPL-3), from this
  project's "Llamasoft on the Atari". Our native renderer redraws the game's own objects; the game itself is not
  changed.
- Wide screen shows more of the game's world past the 4:3 edges; by default only in Defender 2000 mode.
- Thrust and reverse on buttons are ours (the Jaguar game turns and thrusts with the pad's left and right).
- Save states in five slots; the cartridge's own saved scores and options are kept between sessions.
- The cartridge image is "Defender 2000 (1996).jag". The game is long out of sale and is included as a historic
  artefact; it is (c) 1995 Williams Electronic Games, licensed to Atari Corporation.

### To check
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

### Sources
- src/catalogue.cpp (1996-02-14: Wikipedia, Defender 2000), src/launcher.cpp (tile, maker line, d2k.exe, file)
- docs/atari/D2K.md (the program, the core, saves, the art pack, packaging, the owner's notes)
- src/atari/d2k/d2k_menu.cpp (default buttons, menu choices), src/atari/d2k/main.cpp (keyboard, picture keys)
- res/atari/README.txt (controls and picture keys; copyright line), docs/atari/README.md ("Defender 2000, from the
  Jaguar")
- https://en.wikipedia.org/wiki/Defender_2000 (modes, levels, difficulty names, development, music, release dates,
  reviews)
- https://en.wikipedia.org/wiki/Jeff_Minter (Defender 2000 listed as 1995)

---

<!-- t3k.md -->
## Tempest 3000

- id: t3k
- year: 2000
- machines: Nuon
- by: Jeff Minter (Llamasoft) for VM Labs

### Summary
The Tempest few people played: Llamasoft's 2000 sequel for the Nuon chip inside a handful of DVD players

### Plaque
Tempest 3000 was written for the Nuon, a games chip built into a few DVD players. The Nuon never caught on, so few
people played the game on its own hardware. Here it runs without an emulator, as a native reconstruction of its
code, drawn in high resolution.

### About
Tempest 3000 is Jeff Minter's second Tempest, made for VM Labs' Nuon: a processor fitted to a small number of DVD
players so that they could also run games. Development took two years and ended in October 2000; the game came out
in North America on 13 December 2000 and in Europe in March 2001. Jeff Minter worked at VM Labs in those years, and
the Nuon also carries his light synth VLM-2.

The game keeps Tempest 2000's shape - a claw on the rim of a web, enemies climbing the lanes, power-ups, warp bonus
rounds - and changes the details. The jump became a hover: the claw spends fuel to lift off the web and glide over
it. A homing missile power-up was added, and a score multiplier that using the Superzapper resets. The picture is
soft and layered with feedback effects, a look of its own that some reviewers of the time found blurry. Of its 19
music tracks, twelve are remixes of Tempest 2000's.

Because the Nuon failed, the game stayed rare, and it was never moved to another machine. Edge gave it 9 out of 10.
Digital Eclipse left it out of Llamasoft: The Jeff Minter Story, calling the Nuon "a bridge too far" to emulate.

### How to play
- Move the claw around the rim and shoot the enemies climbing the lanes.
- Collect power-ups. Each one raises the score multiplier; the Superzapper sets it back to nothing, so it costs
  points to use.
- Jump lifts the claw off the web for as long as its fuel lasts.
- Three warp tokens open a bonus round after the web.
- The collection remembers the furthest web reached; Game > Start level in the settings menu starts from any web
  reached, as the original's passwords did.
- Two players take turns on one pad.

### Controls
- {LS}: move the claw (a tap moves exactly one lane, a hold sweeps)
- {A}: fire
- {B}: Superzapper
- {RB}: jump
- {X} / {Y} / {LT} / {RT}: the Nuon pad's four C buttons
- {LB}: the Nuon button
- {START}: start and pause
- {BACK}: the settings menu (every button and key can be changed there)
- Keyboard: arrows move, Z fires, X is the Superzapper, E jumps, J / I / K / L are the C buttons, Q is the L button,
  Tab is the Nuon button, Enter is start, V changes the camera view, Esc opens the settings menu
- Spinner / mouse: turns the claw; left click fires, right click jumps, middle click is the Superzapper

### Versions
- **Nuon (2000), native** - Frogacuda's reconstruction of the game's code as a PC program, drawn by the Tempest
  Collection's GPU renderer, the game's framebuffer effects included. No Nuon emulator and no Nuon BIOS.

### In this collection
The game is not included. It needs the player's own Tempest 3000 disc image (an .iso or .mdf with "Tempest" in its
name) in the Game Files folder. On the first start the launcher offers to compress the disc (the music becomes Ogg
Vorbis, the rest is untouched; about a quarter of the size) and then to delete the original.

The picture is drawn at up to 120 pictures a second; the game's speed is the same at every setting. That speed is a
choice here: Timing, in the settings menu, sets the pace of each part of the game in ticks a second (play at 20 by
default), because the original's pace followed its frame rate, thought to be about 30 a second. Other additions:
five save-state slots, an aspect ratio setting with the scores moved to the corners, Infinite lives and
Invulnerable cheats. Fixed: the last level password (level 129) no longer stops the game. The program comes from the
Tempest Collection, where its bugs are fixed first.

### To check
- Publisher: the launcher's tile says "LLAMASOFT - VM LABS"; Wikipedia names Hasbro Interactive as publisher. Which
  goes on the page?
- "Jeff Minter worked at VM Labs" and VLM-2 on the Nuon: from general knowledge and this launcher's VLM-2 tile
  ("LLAMASOFT - VM LABS"), not from a page read for this draft.
- Wikipedia gives "over 256" webs (the later ones generated) and "over 20,000 copies sold by 2003" (GameState
  magazine); both left out until checked.
- Wikipedia says the bonus round skips two webs; not checked in play.
- The Q key ("the L button") has no pad button named beside it on the launcher's card.
- A limited re-release by Songbird Productions (7 May 2024) is on Wikipedia; left out as unchecked.

### Sources
- src/tempest/tempest_tiles.cpp (CardFor "t3k": history, controls; HaveT3kDisc, DiscOffer: the disc and its
  compression)
- docs/tempest/README.md ("Tempest 3000": framerate, timing defaults, nudge assist, start level, cheats, the level
  129 fix; "probably ran at around 30 fps")
- src/catalogue.cpp (2000, Nuon), src/launcher.cpp (the tile)
- https://en.wikipedia.org/wiki/Tempest_3000 (dates, development, gameplay changes, music, reviews, the Digital
  Eclipse remark)

---

<!-- vlm2.md -->
## VLM-2

- id: vlm2
- year: 2000
- machines: Nuon DVD players
- by: Jeff Minter for VM Labs

### Summary
The second Virtual Light Machine, built into Nuon DVD players; here from the player's own firmware

### Plaque
The Virtual Light Machine's successor, written by Jeff Minter for VM Labs' Nuon, a media processor built into some
DVD players from 2000. A music CD in the player became light: 152 effects on Samsung's DVD-N501. Long out of reach,
it runs here from that player's firmware, which you supply.

### About
VLM-2 is the light synthesiser of the Nuon, VM Labs' media processor, which was built into a small number of DVD
players. As on the Jaguar CD, playing a music CD started it: the player analysed the sound and drew effects that
moved with the spectrum and the beats - feedback, flowing lines, discs and warps. The remote chose the effect, and
on players with a controller port a joystick could play it. Jeff Minter wrote it alongside Tempest 3000 for the same
system.

It was never sold by itself, and it differed from player to player: Wikipedia records that Toshiba's player had
only eight effects and that Samsung's DVD-N501 had the most. The N501's firmware holds 152. Because it existed only
inside those players, it was for years the least reachable of Llamasoft's light synthesisers. MoparStephen's
VLM2-Nuon project recovered it from the N501's firmware and documented how it works; the version here was built
from that research.

VLM-2 sits between the Jaguar's Virtual Light Machine (1995) and Neon on the Xbox 360 (2005).

### How to play
Play music on the PC first, then start it.

- Step through the effects with the d-pad: left / right one at a time, up / down ten at a time. {Y} picks one at
  random.
- Push either stick. They are VLM-2's one joystick, and nearly every effect answers it: some turn, some bend, some
  move their centre. Both sticks add together, so pushing both the same way reaches further.
- {A} cycles the automatic changes: off, by the music (VLM-2's own way), or on a timer.
- {X} cycles VLM-2's beat detection settings; try them if an effect seems deaf to the rhythm.
- {B} switches between the remastered picture and the Nuon's own small, slower one, to compare.

### Controls
- D-pad left / right: previous / next effect
- D-pad up / down: ten effects on / back
- {LS} and {RS}: VLM-2's joystick (the two add together)
- {LB} / {RB}: previous / next effect
- {Y}: a random effect
- {A} / {START}: automatic changes (off / music / timer)
- {X}: beat detection
- {B}: remaster on / off
- {BACK}: the menu
- Keyboard: arrows effect, R or Space random, A or Enter automatic changes, B beat detection, H remaster, F 60 / 20
  pictures a second, W widescreen, D trails, Esc the menu, F11 fullscreen

### Versions
- **Nuon (2000), native, remastered** - VLM-2 rebuilt as a PC program from what the DVD-N501's firmware does, each
  effect pixel for pixel as the player drew it, then drawn again at the screen's resolution, 60 pictures a second
  and widescreen. A switch in the menu gives the Nuon's own picture: 176 x 120, 20 a second, 4:3.

### In this collection
YOU SUPPLY THE FIRMWARE. VLM-2 exists only inside the Samsung DVD-N501's firmware, which is not included. Download
the player's firmware update, nuon.zip, from www.nuon-dome.com/n501firmware.html and drop it on the launcher's
window (no need to unzip it), or put it in the Game Files folder. Until then the tile says "firmware needed".

The program is the Lightsynth Collection's vlm2.exe. It holds none of the firmware's code: it reads the effects'
data from your file and draws them with a renderer written from what the firmware computes, checked frame for frame
against the firmware running in a Nuon emulator (all 152 effects identical at the Nuon's resolution). The remaster
then replays each frame's drawing at high resolution on the graphics card (Direct3D 12; without it, on the processor
at up to 1080 rows). It listens to whatever the PC is playing. The effects have no names yet, only numbers. There
is no CRT look: the effects are trails already.

In the museum VLM-2 lines the tunnel on the way down from the Tempest Zone.

### To check
- Year: 2000 is the Nuon's (Wikipedia; the catalogue's source). The DVD-N501 itself and its 152-effect firmware are
  later than the first players; its date was not confirmed.
- "Long out of reach": the Lightsynth Collection's README says a dump "has only just been recovered" by MoparStephen;
  no date or independent source for that was found.
- Which players allowed the joystick: Wikipedia says the interactive mode is "only available on Nuon players with
  attached joysticks".
- The effect count on the N501: 152 by our notes, "about 150" by Wikipedia.
- Credit wording for MoparStephen in res/credits.txt should match this page.

### Sources
- src/catalogue.cpp (2000: "Wikipedia, Nuon (2000); the Lightsynth Collection").
- docs/lightsynth/LIGHTSYNTH.md ("VLM-2 (Nuon, 2000)": the firmware, the renderer and its checks, the remaster, the
  menu and controls in vlm2_menu.h, the firmware search and --install); src/lightsynth/vlm2_menu.cpp (the menu's
  control rows).
- src/lightsynth/ls_tiles.cpp (history card; "firmware needed" and where to get it; the drop); src/launcher.cpp
  (the drop message); tools/lightsynth/package_readme.txt; docs/lightsynth/README.md (MoparStephen's recovery).
- tools/gamefiles.py and res/gamefiles.tsv (nuon.zip: class "bios", bring your own).
- docs/museum/MUSEUM.md sections 7 and 8 (the VLM-2 tunnel).
- https://en.wikipedia.org/wiki/Virtual_Light_Machine (VLM-2 in Nuon players; the differences between players).
- https://en.wikipedia.org/wiki/Jeff_Minter (Tempest 3000 and the second VLM for the Nuon; "VLM-2 (Nuon DVD, 2000)").
- https://github.com/MoparStephen/VLM2-Nuon (the firmware research; named in the repo's docs, not read for this page).

---

<!-- deflex.md -->
## Deflex

- id: deflex
- year: 2002
- machines: PC (Windows); first on Pocket PC
- by: Jeff Minter (Llamasoft)

### Summary
Steer a bouncing ball into its targets by dropping / and \ deflectors in its path

### Plaque
Deflex is one of Jeff Minter's oldest ideas: a ball crosses the screen and the player drops slanted bats in its
way to turn it towards a target. He wrote it for the Commodore PET and the VIC-20, and again around 2002 for
Pocket PC handhelds, with levels, walls and a clock. This is that version's Windows release.

### About
In Deflex the player never touches the ball. It travels in straight lines, and the player places deflectors - a
"/" or a "\" - which turn it through a right angle. Each time the ball strikes a deflector, the deflector flips to
the other slant, so the ball cannot be trapped in a small loop. The aim is to send the ball into the targets.

This version adds a time limit and a run of levels with walls, moving targets, and targets that must be hit in a
given order; hitting one out of turn costs a life. It was written for Pocket PC handhelds, where the stylus placed
the deflectors, on a thin layer of Llamasoft's own that the programs call the "Llamasoft Virtual Machine". The same
layer runs the Windows version, which draws the handheld's 240 x 320 screen in a window, and it carried Hover
Bovver 2 as well.

The idea goes back to the start of Minter's programming: Llamasoft's own page for the game traces it to a
Commodore PET game of 1978, "Target Pong", and this collection has his VIC-20 version of 1981 (Deflex V) and his
Spectrum Superdeflex of 1982. He made it once more for iOS in 2011, also here. Llamasoft now gives the Windows
version away.

### How to play
- Choose a player, a difficulty and a level on the game's menus, pointing and pressing.
- The ball starts moving. Drop a "/" or a "\" ahead of it to turn it towards a target.
- A deflector flips each time it is hit - plan for the ball coming back.
- Where targets are numbered, hit them in order: the wrong one costs a life.
- Beat the clock.

### Controls
- {LS} or {RS}: move the pointer (menus, and where a deflector goes); d-pad: nudge it slowly
- {A}, {LB} or {LT}: the "/" deflector (and press, on the menus)
- {X}, {RB} or {RT}: the "\" deflector
- {START}: quit the game in progress
- {BACK}: our menu (fullscreen, picture scale, pointer speed, return to the launcher)
- Keyboard and mouse: the mouse points, left button "/", right button "\"; End quits the game in progress; F11 or
  Alt+Enter fullscreen / window

In a level the black bars either side of the picture show which buttons give which deflector.

### Versions
- **PC (2002)** - Llamasoft's Windows program, unchanged, shown fullscreen with pad controls.

### In this collection
- The program is Llamasoft's own deflex.exe, unpacked from its zip (deflex-windows.zip) on first start. The one
  part replaced is the display library it used (OpenPTC's ptc.dll): ours (pcvm) shows the picture fullscreen at its
  own shape, never stretched, reads the pad, and paces the game at the 33.3 frames a second it was written for.
- High scores are kept in this collection's save folder.
- The mouse pointer is hidden in play and while the pad is pointing.
- The game is included: Llamasoft distributes it freely.

### To check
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

### Sources
- src/catalogue.cpp (2002 and its source; series DEFLEX), src/launcher.cpp (tile; the zip; IsPcvm)
- NOTES.md, "Deflex and Hover Bovver 2 (PC, 2000) - pcvm, our ptc.dll" (the Llamasoft Virtual Machine, the
  240 x 320 picture, frame pacing, pad defaults, the guides, high scores, the launcher's set-up); "The catalogue"
  (the dates)
- src/pcvm/pcvm.cpp (per-game pad defaults, keys)
- https://llamasoft-ox.itch.io/deflex (Llamasoft's page: the rules, the flipping deflectors, levels, "Target
  Pong", name your own price)
- https://en.wikipedia.org/wiki/Jeff_Minter (Deflex on the PET, 1979; the Pocket PC games and their Windows
  conversions; the iOS remake)

---

<!-- hover_bovver_2.md -->
## Hover Bovver 2: Grand Theft Flymo

- id: hover_bovver_2
- year: 2002
- machines: PC (Windows); first on Pocket PC
- by: Jeff Minter (Llamasoft)

### Summary
Mow the lawn on a borrowed mower, with a dog for company and the neighbour after you

### Plaque
Nearly twenty years after Hover Bovver, Jeff Minter returned to its stolen lawnmower with a sequel for Pocket PC
handhelds and Windows. The neighbour is still angry, the dog still helps, and there are now four mowers to make
off with. The artwork is deliberately rough, and the theme tune is Minter himself, singing.

### About
Hover Bovver 2 is, in Llamasoft's words, a spiritual successor to the Commodore 64 game Hover Bovver. The player
mows a lawn with a mower borrowed from a neighbour who wants it back, and a level ends when every tile of grass is
cut. A dog helps. Points come from the mowing and from making trouble: hassling moles, the gardener, the police
and the local vet, playing fetch with the dog, and collecting sheepies. There are four neighbours' mowers to take
for a ride, and fifty levels.

The game was written for PDAs - Pocket PC handhelds - and uses the same thin layer as Llamasoft's Deflex of the
same time, which the programs call the "Llamasoft Virtual Machine". The Windows version draws the handheld's
240 x 320 screen; its menus were made for a stylus and are worked by pointing and tapping, while the mower is
steered with the direction keys.

Llamasoft's page for the game describes the artwork as deliberately rough and the theme music as a recording of
the author singing badly. Llamasoft now gives the Windows version away. The original Hover Bovver, for the
Commodore 64 and the Atari 8-bit, is in this collection too.

### How to play
- Choose a player and a level on the game's menus, pointing and pressing.
- Steer the mower over all the grass. The level ends only when the last tile is cut - if it will not end, a tile
  has been missed.
- Keep away from the neighbour. The dog is there to help: call on it.
- Extra points: bother the moles, the gardener, the police and the vet; play fetch; pick up sheepies.
- After the fiftieth level the game congratulates you - in Welsh.

### Controls
- {LS} / d-pad: steer the mower
- {A}: the dog (and press, on the menus)
- {LS} or {RS}: move the pointer on the menus
- {START}: quit the game in progress
- {BACK}: our menu (fullscreen, picture scale, pointer speed, return to the launcher)
- Keyboard and mouse: arrow keys steer the mower, Space the dog, End quits the game in progress; the mouse points
  and clicks on the menus; F11 or Alt+Enter fullscreen / window

### Versions
- **PC (2002)** - Llamasoft's Windows program, unchanged, shown fullscreen with pad controls.

### In this collection
- The program is Llamasoft's own HoverBovver.exe, unpacked from its zip on first start. The one part replaced is
  the display library it used (OpenPTC's ptc.dll): ours (pcvm) shows the picture fullscreen at its own shape, never
  stretched, reads the pad, and paces the game at the 33.3 frames a second it was written for.
- High scores are kept in this collection's save folder.
- The pointer is hidden in a level; on the menus the pad moves a crosshair.
- The game's "Set up controls" screen is the Pocket PC's and has no effect on the PC.
- The game is included: Llamasoft distributes it freely.

### To check
- The year. The catalogue has 2002 (Wikipedia: PC, 2002; the program was built on 22 April 2002). The launcher's
  code comments and the brief for this text say 2000; Llamasoft's page says "around the turn of the century".
- A Wikipedia mirror, seen as a search result, says a PC version was published by Idigicon under its Kool Dog
  label. Not confirmed; the copy here is Llamasoft's own download.
- What the dog does when called, and how the neighbour catches you: Llamasoft's page says only that the dog helps.
  The game's readme (in the zip) should be read for the second draft.
- "Nearly twenty years after": Hover Bovver is dated 1983 (C64) in the catalogue, this game 2002.
- That the closing message ("llongyfarchiadau!") is Welsh for congratulations is the writer's knowledge, not from
  a source read.

### Sources
- src/catalogue.cpp (2002 and its source; note "GRAND THEFT FLYMO"; series HOVER BOVVER), src/launcher.cpp (tile;
  the zip; IsPcvm)
- NOTES.md, "Deflex and Hover Bovver 2 (PC, 2000) - pcvm, our ptc.dll" (the Llamasoft Virtual Machine, controls
  as its readme, the tap-only menus, the level's end: 30 x 36 tiles, 50 levels, the closing message; pad defaults;
  the "Set up controls" screen); "The catalogue" (the dates)
- src/pcvm/pcvm.cpp (per-game pad defaults, keys)
- https://llamasoft-ox.itch.io/hover-bovver-2-grand-theft-flymo (Llamasoft's page: the description, written for
  PDAs, the artwork and the theme music, name your own price)
- https://en.wikipedia.org/wiki/Jeff_Minter ("Hover Bovver 2: Grand Theft Flymo (PC, 2002)"; a Pocket PC game)

---

<!-- grpp.md -->
## Gridrunner++

- id: grpp
- year: 2002
- machines: PC (Windows)
- by: Jeff Minter (Llamasoft)

### Summary
Gridrunner's return in 2002: a faster game on a scrolling grid, here in its Enhanced Edition

### Plaque
Gridrunner++ brought the series back after more than a decade. Jeff Minter wrote it in 2002 on the framework of his
Pocket PC games and sold it as shareware from Llamasoft's website. It is shown here in the Enhanced Edition, a
modern rebuild with sharp vector graphics and the original look side by side.

### About
Gridrunner++ is a vertical shooter on a grid that scrolls. The ship fires by itself; the player's work is to move,
and to use the bomb. Wikipedia's account of the series describes its retro sprite-based look and a faster pace than
the earlier games. Minter's sheepies make their appearance here: among the game's announcements is "Sheepie Save!".

It was the first Gridrunner since Super Gridrunner on the Atari ST and Amiga. Minter built it on the framework he
had made for his Pocket PC games, Deflex and Hover Bovver 2; according to his own history of Gridrunner, as this
project's notes record it, it proved too slow for the handheld and was finished for the PC only. It was a shareware
download from Llamasoft's site. Its ideas were carried into Gridrunner Revolution (2009), which began as
"Gridrunner+++".

The version here is the Enhanced Edition: the same game rebuilt as a native program for today's
machines. It offers Enhanced graphics - glowing vector beams and a grid drawn at the display's resolution - or
Original graphics, which keep the look of the 2002 game. It contains the standard game and the Arse on Fire
Special Edition, each with its own campaign and records, an Endurance mode, profiles, and replays of every run.

### How to play
- The ship fires automatically. Move and dodge.
- The bomb is for emergencies.
- In Arse on Fire there is also a secondary fire.
- Select Play, set the starting level with left / right, then press down to reach Start. Starting levels follow
  your profile's progress.
- After a game you are asked whether to save its replay.

### Controls
- {LS} / d-pad: move the ship; move through the menus
- {A}: confirm; in play, the bomb
- {B}: secondary fire (Arse on Fire only)
- {X}: choose an alternate craft, once unlocked
- {START}: pause (the game's own pause menu; Exit there ends the run)
- {BACK}: our menu (resume, return to the launcher)
- Keyboard: arrows move, Enter confirms, Space the bomb, Shift secondary fire, Tab alternate craft, Esc or P
  pause, F11 fullscreen / window
- Mouse: moves the ship in play; left button secondary fire, right button the bomb

### Versions
- **Standard** - Gridrunner++ as released in 2002, in the Enhanced Edition.
- **Arse on Fire Special Edition** - the game's second edition, with secondary fire; its own campaign and records.

The launcher shows one tile; the version button switches between the two, and the game opens in that edition.

### In this collection
- The program is Frogacuda's Gridrunner++ Enhanced Edition 1.2.0, built here from his source with four small
  patches of ours: it opens in the edition chosen on the tile and starts fullscreen, closes cleanly when the
  launcher asks, runs on desktop OpenGL where OpenGL ES is missing, and can be shown in the museum. Its menus,
  options, pause and controls are his.
- Profiles, records and replays are kept in this collection's save folder.
- It has no volume setting of its own, so the launcher's master volume does not reach it.
- Original games, artwork, audio and text are Llamasoft's; the port's own code is under the 0BSD licence.

### To check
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

### Sources
- src/catalogue.cpp (2002; "ENHANCED EDITION BY FROGACUDA"; the note on the Pocket PC framework),
  src/launcher.cpp (tile, the two editions, how it is started, our menu over it)
- docs/gridrunner/NOTES.md, "Gridrunner++" (the edition and version, the build, our patches, saves) and "Our menu
  over Gridrunner++ too"; docs/gridrunner/GRIDRUNNER.md; third_party/patches/grpp (the four patches)
- third_party/grpp/README.md (the Enhanced Edition's own readme: editions, Endurance, graphics modes, replays,
  controls, rights)
- NOTES.md, "The catalogue" (PC only, 2002) and "Master volume for every game" (the exception)
- https://en.wikipedia.org/wiki/Gridrunner (Gridrunner++: 2002, shareware download, sprite-based, faster, scrolling
  field; Super Gridrunner the last entry for over a decade)
- https://en.wikipedia.org/wiki/Gridrunner_Revolution (begun as Gridrunner+++; the sheepie save)
- https://en.wikipedia.org/wiki/Jeff_Minter ("Gridrunner++ (PC, 2002)"; the Pocket PC games)
- https://github.com/Frogacuda/Gridrunner-Enhanced-Edition (named in docs/gridrunner/GRIDRUNNER.md as the link to
  credit; not fetched)

---

<!-- neon.md -->
## Neon

- id: neon
- year: 2005
- machines: Xbox 360
- by: Jeff Minter and Ivan Zorzin (Llamasoft) for Microsoft

### Summary
The Xbox 360's built-in music visualiser: a light synthesiser up to four people can play

### Plaque
The music visualiser built into the Xbox 360, by Jeff Minter and Ivan Zorzin, 2005. Left alone it follows the
music; pick up a controller and it becomes an instrument, with up to four players steering its layers. Its engine
went on to drive Space Giraffe and Gridrunner Revolution.

### About
Neon is the light synthesiser inside the original Xbox 360: play music on the console and it fills the screen with
layered, feedback-driven light that moves with the sound. It was written by Jeff Minter ("Yak") and Ivan Zorzin
("Giles") on a graphics engine first meant for Unity, a GameCube game cancelled in 2004, and shipped with the
console in 2005. It is sometimes counted as the third Virtual Light Machine.

Jeff Minter's own manual for it draws the line he had drawn since Psychedelia: "What distinguishes a lightsynth
from a visualiser is interactivity." Running by itself, Neon is "just what it does when it's not being used, just
like the attract mode of a game. Neon is there to be *used*". The first controller chooses effects from a matrix
with the d-pad and moves the camera with the sticks; the other three controllers each play layers of the effect, so
that four people can put on a show together.

Because it came with every console, Neon was seen by far more people than any Llamasoft program before it. Its
engine was used again in Space Giraffe and, in a later form for the PC, in Gridrunner Revolution (see Neon Rev).

### How to play
Play music on the PC first, or drop music files on Neon's window.

- Left alone, Neon changes effect by itself. Choose one with the d-pad and it stops changing: you are now in charge
  of when the picture changes. Left / right moves along a row of the matrix, up / down between rows (banks).
- The sticks are the camera: the left zooms and rolls, the right tumbles and spins the scene. Let go and the camera
  squares itself up again.
- Hold {A} or {B} for the effect's ramps.
- Hold {LB} and your d-pad and sticks play the second controller's part - the layers of the effect - so one pad can
  reach what a second player would.
- The manual in the launcher is Jeff Minter's guide to all of it; it is worth reading with the program running.

### Controls
- D-pad left / right: previous / next preset
- D-pad up / down: bank
- {LS}: zoom (up / down) and roll
- {RS}: tumble and spin
- {A} / {B} held: effect ramps
- {LB} held: play controller 2's part with the d-pad and sticks
- {START}: reset the layers
- {BACK}: the menu
- Keyboard: arrows the d-pad, W A S D the left stick, I J K L the right stick, Space / B / X / Y the four buttons,
  Q / E the bumpers, Enter Start; Esc the menu, F11 fullscreen
- Mouse: drop music files on the window to play them

### Versions
- **Xbox 360 (2005), native** - Neon's own code, statically recompiled for the PC and drawn by a renderer written for
  this purpose, listening to the PC's sound, at the screen's resolution and 60 frames a second.

### In this collection
YOU SUPPLY ONE FILE. Neon is part of the Xbox 360's dashboard, which is Microsoft's and is not included. It needs
dash.xex of the "Blades" dashboard, version 2.0.1888. The Internet Archive has it
(archive.org/details/xbox360dashboardxexformat, "Xbox 360 Dashboard.zip"): drop the zip, or just its
Dashboards\Blades\dash.xex, on the launcher's window. Only the part Neon needs is kept (neon_core.xex, 1.3 MB). Until
then the tile says "dashboard file needed" and the Lightshow plays without Neon.

The program is the Lightsynth Collection's neon.exe: Neon's PowerPC code recompiled to run directly on the PC, with
no emulated Xbox 360 graphics. All 100 presets were checked against the earlier emulated build. It needs a
Direct3D 12 graphics card. Your pad is controller 1; there is no way yet to plug in the other three players, but
holding {LB} reaches controller 2's part. The master volume applies to music files Neon plays itself.

The manual in the launcher is Jeff Minter's Xbox 360 guide from minotaurproject.co.uk, as text without its pictures.
In the museum Neon is the void: the visitor stands inside its picture.

### To check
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

### Sources
- src/catalogue.cpp (2005-11-22: "Wikipedia, Xbox 360 (launch)").
- Lightsynth\manuals\neon.txt (Jeff Minter's Xbox 360 manual, from minotaurproject.co.uk/x360manual.php: the
  quotations, the matrix, the four controllers).
- src/lightsynth/neon/CLAUDE.md ("Controls", "The collection's settings menu"); src/lightsynth/neon/src/neon_menu.cpp
  (the menu's control rows).
- docs/lightsynth/LIGHTSYNTH.md (the dashboard file, the drop and --neon_install, the native build);
  docs/lightsynth/README.md (dash.xex 2.0.1888, the Internet Archive item, the 100 presets, Direct3D 12);
  tools/lightsynth/package_readme.txt.
- src/lightsynth/ls_tiles.cpp (history card; "dashboard file needed"); src/launcher.cpp (the drop, the volume).
- tools/gamefiles.py and res/gamefiles.tsv (dash.xex / neon_core.xex: class "bios", bring your own).
- docs/museum/MUSEUM.md section 9 (the void).
- https://en.wikipedia.org/wiki/Neon_(light_synthesizer) (Minter and Zorzin, Unity's engine, four gamepads, Space
  Giraffe and Gridrunner Revolution).
- https://en.wikipedia.org/wiki/Jeff_Minter (Neon, Xbox 360, 2005; Unity cancelled December 2004).
- https://en.wikipedia.org/wiki/Virtual_Light_Machine (VLM-3, Unity and Neon).

---

<!-- sg.md -->
## Space Giraffe

- id: sg
- year: 2007
- machines: Xbox 360, PC (Steam)
- by: Jeff Minter and Ivan Zorzin (Llamasoft)

### Summary
It looks like Tempest and is not: a score game of risk, played through a wall of light synth effects

### Plaque
Space Giraffe has a web, lanes and a shape on the rim, but Jeff Minter has always denied that it is a Tempest
update. Its Giraffe can push enemies off the rim, and its light synth backgrounds are part of the challenge.
Reviewers disagreed sharply about it. It is not included here; the collection starts your own copy.

### About
Space Giraffe was released on Xbox Live Arcade for the Xbox 360 on 22 June 2007, and for Windows on 15 December
2008; the Steam release followed in March 2009. Jeff Minter and Ivan Zorzin made it, on the graphics engine of
Neon, the light synth Llamasoft had written for the Xbox 360.

The play field is a web seen from one end, as in Tempest, and the player's Giraffe moves around its rim. The rules
differ. A line on the web, the power zone, grows as enemies are destroyed and shrinks with time. While it is
extended the Giraffe can "bull" enemies that have reached the rim, pushing them off for points instead of dying to
them, and enemy shots slow down. So the best scores come from letting enemies arrive and then bulling them in a
row, a risk the Tempest games never ask for. Behind and through all of this run light synth effects that follow
the music, and learning to read the game through them is part of it.

Opinion split. Edge gave it 8 out of 10, the American Official Xbox Magazine 2 out of 10 and later named it its
worst game of 2007, and PC Gamer in the United States gave the PC version 92%. Jeff Minter compared it to Marmite.
The PC version reworked the engine to make the picture easier to follow.

### How to play
- Move the Giraffe around the rim and shoot down the lanes.
- Watch the power zone, the line across the web. While it is extended, run into enemies on the rim to bull them off.
  When it has shrunk to nothing, enemies on the rim kill.
- Collect pods. The Giraffe holds up to five; a jump uses one and refills the power zone.
- One smart bomb per life.

### Controls
The game's own pad and keyboard controls, as its menus show them. Our helper changes none of them; it adds a stick
deadzone so that the menus do not jump.

### Versions
- **Acid (PC)** - one of the PC game's two flavours.
- **Nuxx (PC)** - the other flavour.

{X} on the tile chooses the flavour; the helper picks it in the game's own start-up window.

### In this collection
The game is not included: it is on sale on Steam. The tile starts your own copy through Steam (or a copy from
another shop, chosen in the launcher's settings); if it is not installed, {A} opens its shop page.

Before each start the launcher puts a small helper beside the game (the Tempest Collection's): borderless full
screen at the desktop's resolution and refresh rate, English chosen automatically, and the chosen flavour. On the
Steam Deck the helper needs a one-time Steam launch option: the launcher shows the line to paste.

Known fault in the game itself: its "hi-res objects" option is not remembered between sessions.

### To check
- What Acid and Nuxx are: the files here only say the game's start-up window has an "Acid-Mix" button and a "Space
  Giraffe NUXX" button. The difference between the two needs a line from someone who knows the game.
- The Steam date: Wikipedia gives both 19 and 20 March 2009; this collection's catalogue has 2009-03-19.
- The tile's year: the catalogue dates the PC version 2008 and the first release 2007 (Xbox 360).
- "On the graphics engine of Neon": Wikipedia says only that the PC version uses a reworked Neon engine.
- The number of levels is not given by any source read.

### Sources
- src/tempest/tempest_tiles.cpp (CardFor "sg": "not Tempest - says Jeff", the helper, the controls line)
- src/launcher.cpp (kSgEditions: Acid / Nuxx; kSteamHelpers: app 27800, d3d9.dll, the Proton launch option)
- docs/tempest/README.md ("Space Giraffe (Steam)": the helper; Known issues), docs/tempest/NOTES.md (the flavour
  buttons)
- NOTES.md ("The Steam games": bring your own, {A} opens the shop page)
- src/catalogue.cpp (PC 2008; Steam 2009-03-19; first release 2007, Xbox 360)
- https://en.wikipedia.org/wiki/Space_Giraffe (dates, designers, the power zone, pods, reviews, the Marmite remark)

---

<!-- grrev.md -->
## Gridrunner Revolution

- id: grrev
- year: 2009
- machines: PC (Windows; on Steam from 2010)
- by: Jeff Minter and Ivan Zorzin (Llamasoft)

### Summary
The Gridrunner that turns: rotate the ship, bend shots round suns, and paint the screen as you play

### Plaque
Gridrunner Revolution is Llamasoft's 2009 Windows shooter, begun as "Gridrunner+++". The ship can rotate, suns bend
its shots with their gravity, and the backdrops come from Neon, the light synthesiser Jeff Minter made for the Xbox
360. The game is not included here: this tile starts your own Steam copy.

### About
Gridrunner Revolution starts as a shooter in the old style, the ship at the bottom firing up, and then lets the
player turn the ship. Some levels have suns whose gravity bends the player's shots; the longer and more intricate a
shot's path, the more it scores. Shooting a sun turns it into a black hole, which gives an extra ship and lifts the
cap on the score multiplier. Sheepies fall from the top: each one collected raises the multiplier and improves the
weapons, and a destroyed ship can be bounced off enemies to catch a sheepie and come back to life - the "sheepie
save".

Each ship is a life, and the player can change ships during play. The game has four difficulty levels named after
curries - Korma, Madras, Vindaloo and Phall - and unlocks a Thrusty Mode and super ships as they are completed.
Simulations of the original VIC-20 and Commodore 64 Gridrunner are included, and it is the only game of the series
with a full musical soundtrack.

It was designed by Jeff Minter and Ivan Zorzin as an enhanced Gridrunner++, first with Xbox Live Arcade in mind;
when Microsoft did not answer the submission it was made for the PC, and released as a download in September 2009.
It went on sale on Steam in February 2010. Reviews were good: 8/10 from Eurogamer, 9/10 from Wired. Its visuals use
the engine of Neon, and this collection's Neon Rev tile shows those scenes by themselves.

### How to play
- Move the ship and shoot the enemies coming down the grid.
- Turn the ship to fire in other directions. Where there is a sun, send your shots round it: curved paths score
  more.
- Collect sheepies: each raises your multiplier and your weapons.
- If your ship is destroyed, steer the wreck into enemies and catch a sheepie to save it.
- Shoot a sun until it becomes a black hole for an extra ship.
- New players start on Korma, levels 1 - 20.

### Controls
With this collection's helper and its setting "Controls: Pad" (the default):
- {LS}: move the ship
- {RS}: aim - the ship turns to where the stick points and keeps that heading when let go
- {A}: confirm in the game's menus (any other button confirms too)
- {B}: back out of the game's menus
- {BACK}: our menu (resume, the Revolution settings, return to the launcher)
- Keyboard and mouse: the game's own, with the setting "Controls: Mouse & keys"; while a pad is in use the mouse is
  ignored

The launcher's settings for this tile change the right stick: "Aim" (above), "Turn speed" (the stick's left /
right turns the ship, faster the further it is pushed) or the game's own.

### Versions
- **PC, Steam (2009; Steam 2010)** - your own copy, started through Steam with our helper beside it. A copy from
  another shop can be named in the launcher's settings.

### In this collection
- The game is NOT included. Llamasoft sells it on Steam; the tile starts the copy in your Steam library (and opens
  its store page if it is not installed).
- Before it starts, the launcher puts a helper beside the game's program (a d3d9.dll; the game's own files are not
  changed). The helper:
  - shows the game in a borderless window at the desktop's mode, in place of its exclusive fullscreen;
  - holds it at 60 frames a second, the speed its logic was written for (it ran fast on a 120 Hz screen);
  - gives the right stick analog, twin-stick aiming; the game's own turn was one fixed speed with a wide dead zone;
  - makes {B} back out of menus, and keeps {BACK} for our menu;
  - hides the mouse while a pad is in use;
  - reads a PlayStation pad with the right layout;
  - fills in your high-score name (set in the launcher), so the name entry does not stop the game;
  - feeds the game's music-reactive effects from what the PC is playing, as they were meant to be fed;
  - offers crisp sprites as an option.
- On the Steam Deck (Proton) the helper needs a launch option set in Steam; the launcher says which.
- The helper comes from this project's Gridrunner Collection.

### To check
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

### Sources
- src/catalogue.cpp (2009-09-29: Eurogamer; Steam 2010-02-22), src/launcher.cpp (the Steam tile 27810, the helper,
  the Revolution settings, our menu over it)
- docs/gridrunner/NOTES.md, "Gridrunner Revolution (2026-12-01): our menu over it" (every helper feature, the
  owner's tests), docs/gridrunner/GRIDRUNNER.md
- NOTES.md, "The Steam games" (bring your own, helpers, the store page, untested starts)
- https://en.wikipedia.org/wiki/Gridrunner_Revolution (designers, Gridrunner+++, Xbox Live Arcade, gameplay,
  difficulty levels, release dates, reviews)
- https://en.wikipedia.org/wiki/Gridrunner (rotation, light-synth visuals, the only full soundtrack)
- https://store.steampowered.com/app/27810/Gridrunner_Revolution/ (Steam's date, developer, features)

---

<!-- neon_rev.md -->
## Neon Rev

- id: neon_rev
- year: 2009
- machines: PC (inside Gridrunner Revolution)
- by: Llamasoft (the scenes, in Gridrunner Revolution); shown alone by the Lightsynth Collection's mod

### Summary
Gridrunner Revolution's own Neon scenes, shown alone as a light synthesiser inside your copy of the game

### Plaque
Gridrunner Revolution runs on a later form of Neon and carries 113 Neon scenes of its own, seen until now only
behind the game. Neon Rev is the Lightsynth Collection's mod that shows them alone, following your music, inside your
own copy of the game. Nothing of the game is included.

### About
Neon Rev is not a Llamasoft release. It is a view of something inside one. Gridrunner Revolution, Llamasoft's PC
shooter, was built on Neon - the Xbox 360's light synthesiser, grown into a game engine - and its backgrounds are
Neon scenes made for it: 113 of them, layered feedback, ribbons, tunnels and plasma, in a style of their own. In the
game they are only ever glimpsed behind the play.

The Lightsynth Collection's mod sets the game aside and shows those scenes alone, as a light synthesiser. They
follow whatever music the PC is playing, and the pad plays them much as a pad played Neon on the Xbox 360: the
scenes' 3D parts - shapes, cards and tubes - can be turned, brought nearer and stretched, and the view flown through
the feedback.

It is on this shelf as the last of the line that runs from Psychedelia through the Virtual Light Machines to Neon:
the same engine, a few years on, on the PC.

### How to play
Play music on the PC first.

- Step through the scenes with {RB} / {LB} or the d-pad (up / down ten at a time); {Y} picks one at random.
- The left stick turns the scene's 3D shapes and tubes; hold it and they keep turning. The right stick flies in and
  out and rolls. The triggers stretch the 3D wide or tall.
- What you set stays when you let go, then drifts back after a few seconds' rest, as Neon's camera did.
- Not every scene has 3D parts: in those that are flat, the right stick's flight through the feedback is the thing
  to play.
- The menu can put the scenes on a timer and set how strongly the music plays them.

### Controls
- {RB} / {LB}, d-pad left / right: next / previous scene
- D-pad up / down: ten scenes on / back
- {Y}: a random scene
- {LS}: turn the 3D (held: it keeps turning)
- {RS} up / down: fly in / out, the 3D nearer
- {RS} left / right: turn, the 3D rolls
- {LT} / {RT}: stretch the 3D wide / tall
- {A}, {X}: Neon's own play (some scenes)
- {BACK}: the menu
- Keyboard: R a random scene, Esc the menu

### Versions
- **PC, in Gridrunner Revolution (2009)** - the game's own Neon scenes shown alone by a small file of ours placed
  beside your copy of the game while it runs.

### In this collection
YOU NEED GRIDRUNNER REVOLUTION. The game is on sale on Steam (app 27810) and nothing of it is included or changed.
The launcher finds it in your Steam libraries; until it is installed the tile says "Gridrunner Revolution needed".

Starting the tile puts one file of ours (d3d9.dll) beside the game, keeping aside any file of that name already
there, asks Steam to start the game, and puts the folder back as it was when Neon Rev closes. Started from Steam in
the usual way, the game is the game as before. If a run is cut short, the folder is put right at the next start.
Steam must be running, and the game cannot already be running. On the Steam Deck one launch option must be set for
the game once: WINEDLLOVERRIDES="d3d9=n,b" %command% (the tile says so until it is). Steam's overlay draws into the
picture; it can be turned off for the game in Steam.

Neon Rev's settings stay in the game's folder (neonrev.txt). Windows only. In the museum a filmed Neon Rev scene is
the video wall of Gridrunner Revolution's hall.

The game itself is the Gridrunner Revolution tile.

### To check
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

### Sources
- src/catalogue.cpp (2009-09-29: "Gridrunner Revolution's release (Eurogamer)"; the grrev row: Steam 2010-02-22).
- src/lightsynth/neonrev/CLAUDE.md (what it is, the DLL swap and put-back, leftovers, the sticks and the 3D, the
  Deck); src/lightsynth/neonrev/src/d3d9_proxy.cpp (the menu's control rows).
- docs/lightsynth/LIGHTSYNTH.md ("Neon Rev (nrev...)": finding the game, starting it through Steam, the Deck's launch
  option); docs/lightsynth/README.md (the 113 scenes, what the pad does); tools/lightsynth/package_readme.txt
  (controls, the overlay, the Deck).
- src/lightsynth/ls_tiles.cpp (history card; --run=nrev; "Gridrunner Revolution needed"); NOTES.md "The Lightsynth
  Collection folded in".
- docs/museum/MUSEUM.md section 11 (Revolution's hall: the filmed scene).
- https://en.wikipedia.org/wiki/Neon_(light_synthesizer) (Gridrunner Revolution uses the Neon engine).

---

<!-- mino_rescue.md -->
## Minotaur Rescue

- id: mino_rescue
- year: 2011
- machines: iOS (iPhone, iPad)
- by: Jeff Minter and Ivan Zorzin (Llamasoft)

### Summary
Shoot the rocks around a hungry sun and catch the minotaurs: the first Minotaur Project game

### Plaque
Llamasoft's first iPhone and iPad game, and the first of the Minotaur Project: new games in the style of old machines,
without their limits. This one imagines an Atari VCS that never was, the Ataurus TVC 2605. Rocks to shoot, a sun with
real gravity, and minotaurs to catch before they fall in.

### About
Minotaur Rescue (in full, Solar Minotaur Rescue Frenzy) is a shooter in the line of Asteroids and Spacewar. A sun sits
in the middle of the screen and pulls on everything: the ship, its shots, the rocks, and the minotaurs that tumble out
of the rocks when they are shot. What falls into the sun feeds it, and a sun that has eaten enough becomes a black
hole. The app holds four games: Solar Minotaur Rescue Frenzy, Deep Space Minotaur Madness (no sun, a little gravity on
every rock), and two games for several players at one screen, Tanks! and Jets!.

It was the first game of the Minotaur Project, which Jeff Minter and Ivan "Giles" Zorzin began in 2010 so that games
could again be made and released quickly. Each game was to be in the style of an old computer or console, but free of
its limits. The essay on this game's own info page says the project was started because Jeff "needed to get something
together to show at R3PLAY, a retrogaming expo in Blackpool", and that Rescue runs on a made-up console, the "Ataurus
TVC 2605", given a Commodore PET's text screen "because let's face it, text was never a strong point of the VCS". It
names its influences: Spacewar, Asteroids, Astrosmash, Defender, Sinistar and Solar Quest.

The game came out on the App Store on 5 January 2011. Wikipedia gives it a Metacritic score of 73. A Windows beta
followed in December 2011, and in 2014 the game was remade on the inside of a sphere as a demo for the Oculus Rift
(Minotaur Rescue VR, also in this collection). Llamasoft later left iOS; the games were not updated for 64-bit
devices, were removed from the App Store, and stopped running when iOS 11 dropped 32-bit apps in 2017.

### How to play
- Shoot the rocks: each splits into smaller ones, and a level ends when enough are cleared. Minotaurs drift free of
  broken rocks - fly into them. Each one scores, raises the score multiplier and speeds up the gun.
- Stay out of the sun. It pulls on everything, grows with whatever falls in, and kills at a touch; so does the black
  hole it can become. Enemy ships ram, shoot, lay mines and burst into shrapnel.
- You start with three lives and three shields; a shield takes a hit and comes back after the level. Survival (on the
  level select) gives one life and no shields back.
- The ship turns to where the stick points, thrusts that way and fires that way by itself.

### Controls
- {LS}: steer and thrust - the ship turns to where you push and fires that way by itself
- {START}: pause (and resume)
- {A}: carry on after game over; on the title, start
- Menus: {LS} / d-pad move the red highlight, {A} chooses, {B} goes back a page (or resumes from pause); the stick
  scrolls the text pages
- {BACK}: this collection's menu over the game (Resume, the game's own Back, Restart, settings, Return to launcher)
- Phone as touchscreen (a setting, off by default): a phone on the same Wi-Fi scans the code the launcher shows and
  becomes the iPad's screen - real multi-touch, no picture on the phone, and its tilt if turned on
- Keyboard: no keys for play. The mouse is a finger on the iPad's screen; Esc opens this collection's menu; F11 or
  Alt+Enter switches between fullscreen and a window

### Versions
- **iOS (2011), version 1.0, the iPad's picture** - the App Store game, with this collection's pad layout: the stick
  is the stroking finger of the original. Our settings add direct steering, a top speed that keeps sideways thrust,
  and a turn speed; a bug that turned the ship the long way round through "pointing left" is fixed.

### In this collection
Runs from the original iPad app file (minotaurrescue.ipa, a decrypted copy of the App Store release, version 1.0) in
this project's patched touchHLE, an emulator of early iPhone OS apps. The pad layout, the picture beside the 4:3
screen (here: a glow of the picture's colours on the menus, black in play; black bars as a setting) and the sound
fixes come from Minotaur Project Remastered, folded into this collection in December 2026.

The menu on {BACK} has the game's settings (volume, the look beside the picture, Enhancements on / off - off shows it
as the iPad drew it; for this game also Steering - direct, or the iPad's drag -, Top speed and Turn speed). Saves,
scores and achievements are kept on this machine in userdata\minotaur; OpenFeint and Game Center are switched off and
nothing goes online. The scores and achievements are recorded but this launcher does not show them (Minotaur Project
Remastered's launcher does).

### To check
- Tanks! and Jets! are for two to four players at one touch screen: whether they can be played here (one pad; the
  phone as touchscreen) is not written down.
- The dates: 5 January 2011 is gingerbeardman's and Wikipedia's; the game's own files say 2010 (its copyright year,
  FACTS.txt's heading).
- "Fires that way by itself" and the rules above are Wikipedia's description of the iOS game, not checked in play
  here.
- The Metacritic 73 is as quoted by Wikipedia, not read from Metacritic.
- Whether the turn fix follows the collection's bug_fixes setting or is always on (it is on the options line).
- R3PLAY's date (the essay's show in Blackpool): not looked up.

### Sources
- docs/minotaur/MINOTAUR.md, docs/minotaur/PORTING-NOTES.md (how each game runs, its screens and pad layout)
- docs/minotaur/FACTS.txt (text found inside the games: credits, story, the Minotaur Project essay)
- src/minotaur/minotaur.cpp (each game's options and settings), NOTES.md "The Minotaur Project, folded in"
- src/catalogue.cpp (the date: "gingerbeardman.com: App Store dates"; series)
- https://blog.gingerbeardman.com/2021/03/08/playing-old-llamasoft-iphone-and-ipad-games/ (release dates; iOS 11)
- https://en.wikipedia.org/wiki/Llamasoft and https://en.wikipedia.org/wiki/Jeff_Minter (the Minotaur Project, the
  machine each game stands for, leaving iOS)
- third_party/patches/touchhle 0032, 0047, 0058, 0060, 0061 (the Rescue pad, the turn fix, the handling options, the
  menus' highlight)
- https://en.wikipedia.org/wiki/Minotaur_Rescue (the rules, the modes, Metacritic)

---

<!-- mino_minotron.md -->
## Minotron: 2112

- id: mino_minotron
- year: 2011
- machines: iOS (iPhone, iPad)
- by: Jeff Minter and Ivan Zorzin (Llamasoft)

### Summary
Llamatron remade for the iPad: a twin-stick minotaur against a hundred screens of robots

### Plaque
The second Minotaur Project game is a remake of Llamatron, Llamasoft's 1991 answer to Robotron: 2084. A minotaur
clears screen after screen of robots, teapots and televisions while rescuing sheep and camels. The iPad's two thumbs
become two sticks here: one to move, one to aim.

### About
Minotron: 2112 is a shooter on a single screen. The player's minotaur moves in any direction and fires in eight; every
enemy on the screen must go before the next wave begins. Sheep and camels wander the field and are worth a bonus if
reached before the enemies get them - the part the last human family plays in Robotron: 2084. Destroyed enemies and
obstacles drop power-ups.

It is a remake of Llamatron (Atari ST, 1991; also in this collection), itself Jeff Minter's version of Williams's
Robotron: 2084. The story on its info page sets it "IN THE SPACE YEAR 2112", when the "T.H.E.S.E.U.S." terror robots
attack the minotaur homeworld; the player fights through the levels to the leader, 'KT', in his lair. Wikipedia's list
of the Minotaur Project gives the Mattel Intellivision as the machine this game stands for.

Released in early 2011 as the second iOS game by Jeff Minter and Ivan Zorzin. The Register made it its app of the week
in April 2011. A Windows beta was built in December 2011; this collection plays the iOS game.

### How to play
- Clear every enemy on the screen to go on to the next.
- Walk into the sheep and camels to rescue them: each adds to the bonus at the end of the level.
- Pick up the power-ups that destroyed enemies and obstacles leave behind.
- The game's own menu offers its modes (the app's words include ENDURANCE and RESUME BEST) and control styles; an
  assisted style adds a droid that fights beside you.

### Controls
- {LS}: move (analog)
- {RS}: aim and fire, in eight directions
- {START}: pause (and resume)
- {LT} / {RT} on the pause screen: the minotaur's speed, 50% to 150%
- Menus: {LS} / d-pad move the red highlight, {A} chooses, {B} goes back a page (or resumes from pause)
- {BACK}: this collection's menu over the game (Resume, the game's own Back, Restart, settings, Return to launcher)
- Phone as touchscreen (a setting, off by default): a phone on the same Wi-Fi scans the code the launcher shows and
  becomes the iPad's screen - real multi-touch, no picture on the phone, and its tilt if turned on
- Keyboard: no keys for play. The mouse is a finger on the iPad's screen; Esc opens this collection's menu; F11 or
  Alt+Enter switches between fullscreen and a window

### Versions
- **iOS (2011), version 1.01, the iPad's picture** - the App Store game. The sticks work through the game's own iCade
  joystick support, with the movement made analog by a small patch of the game's code.

### In this collection
Runs from the original iPad app file (minotron2112.ipa, a decrypted copy of the App Store release, version 1.01) in
this project's patched touchHLE, an emulator of early iPhone OS apps. The pad layout, the picture beside the 4:3
screen (here: a glow of the picture's colours on the menus, black in play; black bars as a setting) and the sound
fixes come from Minotaur Project Remastered, folded into this collection in December 2026.

The menu on {BACK} has the game's settings (volume, the look beside the picture, Enhancements on / off - off shows it
as the iPad drew it). Saves, scores and achievements are kept on this machine in userdata\minotaur; OpenFeint and Game
Center are switched off and nothing goes online. The scores and achievements are recorded but this launcher does not
show them (Minotaur Project Remastered's launcher does).

The Windows beta of December 2011 is not included: it needs an old DirectX runtime installed, which is why Minotaur
Project Remastered moved to the iOS game.

### To check
- The release date: 23 February 2011 (gingerbeardman, used by the launcher) or 2 March 2011 (Wikipedia).
- The number of levels: the game's story text says 99 levels and then the lair; Wikipedia says 100 with a last level
  after the boss.
- The Intellivision as its imagined machine is Wikipedia's list only; the game's own essay was not read for it.
- The modes and control styles as the menu shows them (FACTS.txt lists ADAPTIVE, RIGHT HANDED, LEFT HANDED, ASSISTED,
  SIMPLIFIED; Wikipedia lists Simplified, Normal, Assisted, Hard).
- Llamatron's year (1991) is this collection's catalogue entry.

### Sources
- docs/minotaur/MINOTAUR.md, docs/minotaur/PORTING-NOTES.md (how each game runs, its screens and pad layout)
- docs/minotaur/FACTS.txt (text found inside the games: credits, story, the Minotaur Project essay)
- src/minotaur/minotaur.cpp (each game's options and settings), NOTES.md "The Minotaur Project, folded in"
- src/catalogue.cpp (the date: "gingerbeardman.com: App Store dates"; series)
- https://blog.gingerbeardman.com/2021/03/08/playing-old-llamasoft-iphone-and-ipad-games/ (release dates; iOS 11)
- https://en.wikipedia.org/wiki/Llamasoft and https://en.wikipedia.org/wiki/Jeff_Minter (the Minotaur Project, the
  machine each game stands for, leaving iOS)
- third_party/patches/touchhle 0045, 0046, 0060, 0061, 0062 (the twin sticks, the menus, the speed on pause)
- https://en.wikipedia.org/wiki/Minotron:_2112 (the rules, the Register's app of the week)

---

<!-- mino_deflex.md -->
## Deflex

- id: mino_deflex
- year: 2011
- machines: iOS (iPhone, iPad)
- by: Jeff Minter and Ivan Zorzin (Llamasoft)

### Summary
A quiet puzzle of angles: drop paddles in a moving ball's path to steer it onto the targets

### Plaque
Deflex was among the first games Jeff Minter sold as Llamasoft, in 1981. Thirty years on he remade it for the iPad: a
ball that only travels in straight lines, paddles placed in its path to turn it, and targets to collect against a
clock, all to piano chords rather than explosions.

### About
A ball crosses the screen in straight lines and bounces back from the edges. The player cannot move it, only place a
paddle where it is, leaning one way or the other, to turn it left or right; a paddle flips over each time it is hit.
The aim is to steer the ball onto every target of a level before the clock runs out. The clock is refilled by each
target collected, and worn down by hazards and by each paddle placed.

The idea is one of Llamasoft's oldest: Deflex was written in 1981 for the VIC-20, the Commodore PET and the ZX81, as
one endless screen with one target at a time. A version for the Pocket PC and Windows in 2002 (also in this
collection) gave it levels with fixed layouts, and the iOS game of 2011 keeps those. It opens with a pretend tape load
- "PRESS PLAY ON TAPE #1", "FOUND DEFLEX" - and its music is piano chords and arpeggios set off by what happens in
play.

It was released on 8 July 2011, the third of the iOS games. Wikipedia notes that it was not labelled as a Minotaur
Project game, though it was built on the same engine by the same two people and is usually counted with them. Pocket
Gamer's news of its release called it a relaxing puzzler.

### How to play
- The ball moves by itself. Press a paddle button as it passes to drop a paddle there: one button leans it one way,
  the other the other way. The ball turns off the paddle, and the paddle flips for next time.
- Steer the ball over every target. Each target refills the clock; hazards take time away, and so does each paddle.
  Out of time, the level is lost.
- One well-placed run can take several targets at once; doing so again and again scores a bonus.
- Levels already reached can be played again from the level select.

### Controls
- {X} / d-pad left / {LB} / {LT} / {LS} click: the left paddle button
- {B} / d-pad right / {RB} / {RT} / {RS} click: the right paddle button
- {START}: pause
- Level select: {LS} moves a pointer, {A} touches (hold and move to drag the list)
- Pause and end of level: {LS} / d-pad move the red highlight, {A} chooses, {B} resumes
- {BACK}: this collection's menu over the game (Resume, the game's own Back, Restart, settings, Return to launcher)
- Phone as touchscreen (a setting, off by default): a phone on the same Wi-Fi scans the code the launcher shows and
  becomes the iPad's screen - real multi-touch, no picture on the phone, and its tilt if turned on
- Keyboard: no keys for play. The mouse is a finger on the iPad's screen; Esc opens this collection's menu; F11 or
  Alt+Enter switches between fullscreen and a window

### Versions
- **iOS (2011), the iPad's picture** - the App Store game, landscape. The stick does not work the paddles here on
  purpose (it pressed NEXT by accident as a level ended).

### In this collection
Runs from the original iPad app file (deflex.ipa, a decrypted copy of the App Store release) in this project's patched
touchHLE, an emulator of early iPhone OS apps. The pad layout, the picture beside the 4:3 screen (here: a glow of the
picture's colours; black bars as a setting) and the sound fixes come from Minotaur Project Remastered, folded into
this collection in December 2026.

The menu on {BACK} has the game's settings (volume, the look beside the picture, Enhancements on / off - off shows it
as the iPad drew it). Saves, scores and achievements are kept on this machine in userdata\minotaur; OpenFeint and Game
Center are switched off and nothing goes online. The scores and achievements are recorded but this launcher does not
show them (Minotaur Project Remastered's launcher does).

### To check
- Which way each paddle button leans the paddle, and that {START} pauses: not written down in the notes (the layout's
  paddle buttons and the pause screen are; the pause button is the house rule).
- The triggers as paddle buttons: PORTING-NOTES lists them; the first patch's table does not.
- The app's version number was not noted.
- 52 levels (the score boards' count in PORTING-NOTES): not confirmed as the game's whole length.
- The 1981 machines are Wikipedia's (its Deflex page); the PC version's year (2002) is this collection's catalogue
  entry.

### Sources
- docs/minotaur/MINOTAUR.md, docs/minotaur/PORTING-NOTES.md (how each game runs, its screens and pad layout)
- docs/minotaur/FACTS.txt (text found inside the games: credits, story, the Minotaur Project essay)
- src/minotaur/minotaur.cpp (each game's options and settings), NOTES.md "The Minotaur Project, folded in"
- src/catalogue.cpp (the date: "gingerbeardman.com: App Store dates"; series)
- https://blog.gingerbeardman.com/2021/03/08/playing-old-llamasoft-iphone-and-ipad-games/ (release dates; iOS 11)
- https://en.wikipedia.org/wiki/Llamasoft and https://en.wikipedia.org/wiki/Jeff_Minter (the Minotaur Project, the
  machine each game stands for, leaving iOS)
- third_party/patches/touchhle 0021, 0038, 0043, 0060 (the Deflex pad, the paddles' buttons, the menus)
- https://en.wikipedia.org/wiki/Deflex (the 1981 game, the Pocket PC version, the iOS rules and music)
- https://www.pocketgamer.com/deflex/jeff-minters-llamasoft-releases-relaxing-puzzler-deflex-for-ios (the headline
  only, from a search result)

---

<!-- mino_goatup.md -->
## Goat Up

- id: mino_goatup
- year: 2011
- machines: iOS (iPhone, iPad)
- by: Jeff Minter and Ivan Zorzin (Llamasoft)

### Summary
Llamasoft's first platform game: a goat climbs for ever, eating grass and gathering kids

### Plaque
In thirty years of shooters Llamasoft had never made a platform game. Goat Up is the first: a nanny goat climbing a
tower that never stops scrolling, eating the grass off every ledge and trailing a line of kids behind her, through
zones named in honour of the platform games of the early 1980s.

### About
Goat Up is a platform game that only goes up. The screen scrolls at a steady rate and the goat must keep ahead of it,
jumping from ledge to ledge; to fall off the bottom ends the game. Jumping scores nothing. Points come from eating the
grass on the platforms, which also uncovers bonus items. After enough grass - and a meeting with a billy goat - a kid
is born and follows its mother; the number of kids multiplies the score.

Jeff Minter has named Canyon Climber and Miner 2049er on the Atari 8-bit computers, and the Atari 2600 homebrew Man
Goes Down, as its influences. The zones wear their debts openly: MANIC MINING ZONE, CHUCKIE EGGAGOG ZONE, BOUNTY BOB'S
DONKEY'S ZONE. Wikipedia's list of the Minotaur Project gives the ZX Spectrum as the machine the game stands for
(marked there as needing a source).

It was released in September 2011, the fourth of the iOS games and, by Wikipedia's account, Llamasoft's first platform
game. Wikipedia records a Metacritic score of 80 in January 2012 and Kotaku's choice of it as gaming app of the day. A
sequel followed in 2013, and an enhanced Goat Up is one half of Minotaur Arcade Volume 1 (2018).

### How to play
- Keep climbing: the screen scrolls up by itself, and a goat left below the bottom edge is lost.
- Walk over grass to eat it. Grass is the score, and eaten grass leaves bonus items to pick up.
- Meet a billy goat, eat enough, and a kid appears and follows you. Each kid multiplies the score; kids pick up items
  too.
- Enemies appear on the higher platforms. Touching one throws the goat into a jump she cannot steer and costs a kid;
  an enemy the kids run into is destroyed for a bonus.
- A short press is a short jump, a held press a long one.

### Controls
- {LS}: left and right (the game's tilt control: the stick is the lean of the iPad)
- {A}: jump - tap for a short jump, hold for a long one
- {START}: pause (and resume)
- Menu: {A} starts, {X} changes the control type, {Y} more information; on the information pages {A} is the next page
  and {B} the main menu
- {BACK}: this collection's menu over the game (Resume, the game's own Back, Restart, settings, Return to launcher)
- Phone as touchscreen (a setting, off by default): a phone on the same Wi-Fi scans the code the launcher shows and
  becomes the iPad's screen - real multi-touch, no picture on the phone, and its tilt if turned on
- Keyboard: no keys for play. The mouse is a finger on the iPad's screen; Esc opens this collection's menu; F11 or
  Alt+Enter switches between fullscreen and a window

### Versions
- **iOS (2011), version 1.01, the iPad's picture** - the App Store game, played with its tilt control (type C) on the
  stick; our settings give the tilt's range in degrees and the stick's dead zone.

### In this collection
Runs from the original iPad app file (goatup.ipa, a decrypted copy of the App Store release, version 1.01) in this
project's patched touchHLE, an emulator of early iPhone OS apps. The pad layout, the picture beside the 4:3 screen
(here: falling stars, copied from the game's own starfield; black bars as a setting) and the sound fixes come from
Minotaur Project Remastered, folded into this collection in December 2026.

The menu on {BACK} has the game's settings (volume, the look beside the picture, Enhancements on / off - off shows it
as the iPad drew it; for this game also Tilt on the stick and Stick dead zone). Saves, scores and achievements are
kept on this machine in userdata\minotaur; OpenFeint and Game Center are switched off and nothing goes online. The
scores and achievements are recorded but this launcher does not show them (Minotaur Project Remastered's launcher
does).

### To check
- The release date: 6 September 2011 (gingerbeardman, used by the launcher) or 17 September 2011 (Wikipedia).
- Changing the control type with {X} moves the game off the tilt control the stick drives: whether that should be
  offered at all here.
- The ZX Spectrum as its imagined machine: Wikipedia only, marked "citation needed" there.
- Where Jeff Minter named the three influences (Wikipedia cites him; the original page was not read).
- The first-run opening (PORTING-NOTES: a fresh save shows How To Play, then the game plays itself) is not described
  above.

### Sources
- docs/minotaur/MINOTAUR.md, docs/minotaur/PORTING-NOTES.md (how each game runs, its screens and pad layout)
- docs/minotaur/FACTS.txt (text found inside the games: credits, story, the Minotaur Project essay)
- src/minotaur/minotaur.cpp (each game's options and settings), NOTES.md "The Minotaur Project, folded in"
- src/catalogue.cpp (the date: "gingerbeardman.com: App Store dates"; series)
- https://blog.gingerbeardman.com/2021/03/08/playing-old-llamasoft-iphone-and-ipad-games/ (release dates; iOS 11)
- https://en.wikipedia.org/wiki/Llamasoft and https://en.wikipedia.org/wiki/Jeff_Minter (the Minotaur Project, the
  machine each game stands for, leaving iOS)
- third_party/patches/touchhle 0026, 0027 (the Goat Up pad, the tilt on the stick, the starfield bars)
- https://en.wikipedia.org/wiki/GoatUp (the rules, the influences, reception)

---

<!-- mino_minos.md -->
## Caverns of Minos

- id: mino_minos
- year: 2012
- machines: iOS (iPhone, iPad)
- by: Jeff Minter and Ivan Zorzin (Llamasoft)

### Summary
Fly down a cavern on thrusters, fetch what lies at the bottom and bring it back up to the Mothersheep

### Plaque
A cave-flying game in the manner of Caverns of Mars and Lunar Lander. The ship falls under gravity and is held up by
its thruster; it must reach the cavern floor, collect its prize and climb back out, landing softly beside stranded
minotaurs on the way. On the iPad the guns were aimed by tilting it.

### About
Caverns of Minos is a scrolling shooter flown on a thruster. The ship does not sink at a fixed speed: gravity pulls it
down and thrust slows it or lifts it. The aim is to go down to the bottom of the cavern, avoiding or shooting what
lives there, pick up the object waiting on the floor and carry it back up to the Mothersheep at the top. Minotaurs
stand on ledges along the way; landing beside one rescues it, and the gentler the landing the larger the bonus.

Its chief model is Caverns of Mars (Atari 8-bit, 1981), with parts of Lunar Lander and Oids, and within the Minotaur
Project it is the game that stands for the Atari 8-bit computers. The ship fires all the time, and on the iPad the
player turned the device like a wheel to swing the line of fire. Four ships (Novice, Pilot, Warrior, Commander) change
how it handles, from side-to-side movement with a strong shield to a ship that turns and thrusts where it points.

The game was announced on Llamasoft's blog on 12 January 2012 and released a week later. Pocket Gamer called it "an
accomplished shooter" while warning that it "is just plain weird"; Arcade Life's review, as quoted by Wikipedia, was
warmer.

### How to play
- Thrust against gravity to control the fall; go down, take the object from the cavern floor, and climb back to the
  Mothersheep at the top.
- The ship fires by itself. Swing the fire with the right stick to clear what is in the way.
- Land beside a minotaur to rescue it - slowly: a hard landing costs shield, a smooth one earns a bonus.
- Watch the Shield and Fuel bars.
- On the game's menu, choose the cavern and the difficulty; the INFO pages explain the ships.

### Controls
- {LS}: steer
- {RS} left / right: swing the line of fire (the iPad's tilt)
- {RT} or {A}: thrust - {RT} by how far it is pulled
- {START}: pause (and resume)
- Menus, INFO pages and pause: {LS} / d-pad move the red highlight, {A} chooses, {B} is DONE or resume
- {BACK}: this collection's menu over the game (Resume, the game's own Back, Restart, settings, Return to launcher)
- Phone as touchscreen (a setting, off by default): a phone on the same Wi-Fi scans the code the launcher shows and
  becomes the iPad's screen - real multi-touch, no picture on the phone, and its tilt if turned on
- Keyboard: no keys for play. The mouse is a finger on the iPad's screen; Esc opens this collection's menu; F11 or
  Alt+Enter switches between fullscreen and a window

### Versions
- **iOS (2012), the iPad's picture** - the App Store game. Steering goes through the game's own iCade joystick
  support; the tilt is on the right stick as a wheel of 40 degrees each way.

### In this collection
Runs from the original iPad app file (cavernsofminos.ipa, a decrypted copy of the App Store release) in this project's
patched touchHLE, an emulator of early iPhone OS apps. The pad layout, the picture beside the 4:3 screen (here: the
cavern's own walls carried on to the screen's edges, scrolling with the picture; black bars as a setting) and the
sound fixes come from Minotaur Project Remastered, folded into this collection in December 2026.

The menu on {BACK} has the game's settings (volume, the look beside the picture, Enhancements on / off - off shows it
as the iPad drew it; for this game also Stick dead zone). Saves, scores and achievements are kept on this machine in
userdata\minotaur; OpenFeint and Game Center are switched off and nothing goes online. The scores and achievements are
recorded but this launcher does not show them (Minotaur Project Remastered's launcher does).

### To check
- The release date: 19 January 2012 (gingerbeardman, used by the launcher), 18 January (Wikipedia's Caverns of Minos
  page) or 27 January (Wikipedia's Llamasoft page).
- The menu's buttons after the red highlight came in: the first layout had {X} = INFO and d-pad = difficulty; whether
  those still work is not written down.
- Fuel: the bars are named in the notes, the rule (what uses fuel, what refills it) is not.
- The app's version number was not noted.
- An open note in PORTING-NOTES ("Minos sound log", 2026-11-14) may mean a sound fault is still being looked at.

### Sources
- docs/minotaur/MINOTAUR.md, docs/minotaur/PORTING-NOTES.md (how each game runs, its screens and pad layout)
- docs/minotaur/FACTS.txt (text found inside the games: credits, story, the Minotaur Project essay)
- src/minotaur/minotaur.cpp (each game's options and settings), NOTES.md "The Minotaur Project, folded in"
- src/catalogue.cpp (the date: "gingerbeardman.com: App Store dates"; series)
- https://blog.gingerbeardman.com/2021/03/08/playing-old-llamasoft-iphone-and-ipad-games/ (release dates; iOS 11)
- https://en.wikipedia.org/wiki/Llamasoft and https://en.wikipedia.org/wiki/Jeff_Minter (the Minotaur Project, the
  machine each game stands for, leaving iOS)
- third_party/patches/touchhle 0025, 0048, 0053, 0058, 0061 (the Minos pad, the tilt, the wall bars, the menus)
- https://en.wikipedia.org/wiki/Caverns_of_Minos (the rules, the ships, the influences, the reviews quoted)

---

<!-- mino_gridrunner.md -->
## Gridrunner (iOS)

- id: mino_gridrunner
- year: 2012
- machines: iOS (iPhone, iPad)
- by: Jeff Minter and Ivan Zorzin (Llamasoft)

### Summary
Gridrunner at thirty, redrawn as an early-1980s arcade cabinet - with the VIC-20 and C64 games inside

### Plaque
For Gridrunner's thirtieth birthday Llamasoft rebuilt its first hit as the arcade machine it never was: a ship on a
grid, the segmented enemies winding down, the zappers on the edges. Turn the cabinet and it becomes the Commodore 64
game of 1982, then the VIC-20 original.

### About
Gridrunner (VIC-20, 1982) was Llamasoft's first big seller: a fast shooter after Centipede, in which a small ship
moves freely over a grid, long segmented enemies zig-zag down through the pods left on it, and zappers patrolling the
edges fire across the rows and columns. The iOS game of 2012 keeps all of that and, in Wikipedia's words, pares it
back "to a style reminiscent of early 1980s arcade games". Its title screen carries both dates - "(C)1982, 2012
LLAMASOFT" - and the line "30 YEARS OF FLUFFINESS!".

The app holds three games. Held upright it is the new one; turned on its side it becomes the Commodore 64 version, and
turned the other way the VIC-20 original. Those, with the PURE and CASUAL modes, more levels and a restart-from-best
option, were sold inside the game as "OXTENDED MODE"; in the version kept here (1.2) the purchase is gone and
everything is open.

Released in February 2012 and well reviewed: Eurogamer called it "the best shooter on iOS" and Touch Arcade "a retro
remake done right" (both as quoted by Wikipedia). A Mac version followed in August 2012, and an enhanced Gridrunner is
half of Minotaur Arcade Volume 1 (2018).

### How to play
- Move the ship anywhere on the grid; shoot the segmented enemies as they wind down the screen. A hit breaks the
  chain.
- Keep out of line with the zappers on the edges when they fire across the grid.
- {RB} turns the cabinet: the new game, then the C64 version, then the VIC-20 version.
- On the menu, {X} or {Y} changes the mode (PURE, CASUAL, SURVIVAL ...).

### Controls
- {LS}: move the ship (analog)
- {A}: start
- {X} / {Y}: the mode button on the menu
- d-pad left / right: the menu's arrows
- {RB}: turn the cabinet - iOS, C64, VIC-20
- {START}: pause (and resume)
- {LT} / {RT} on the pause screen: the ship's speed, 50% to 150%
- {B}: leaves the game from its opening screen
- {BACK}: this collection's menu over the game (Resume, the game's own Back, Restart, settings, Return to launcher)
- Phone as touchscreen (a setting, off by default): a phone on the same Wi-Fi scans the code the launcher shows and
  becomes the iPad's screen - real multi-touch, no picture on the phone, and its tilt if turned on
- Keyboard: no keys for play. The mouse is a finger on the iPad's screen; Esc opens this collection's menu; F11 or
  Alt+Enter switches between fullscreen and a window

### Versions
- **iOS (2012), version 1.2** - one tile, three games inside, changed with {RB}: the 2012 game (upright, with the
  cabinet art beside it and the scores moved into that art), the Commodore 64 game and the VIC-20 game (both
  landscape). The app draws its VIC-20 game upside down in that position, on a real iPad too; here it is shown the
  right way up.

### In this collection
Runs from the original iPad app file (gridrunner.ipa, a decrypted copy of the App Store release, version 1.2) in this
project's patched touchHLE, an emulator of early iPhone OS apps. The pad layout, the picture beside the 4:3 screen
(here: Gridrunner cabinet art, with the score display moved into it; black bars as a setting) and the sound fixes come
from Minotaur Project Remastered, folded into this collection in December 2026.

The menu on {BACK} has the game's settings (volume, the look beside the picture, Enhancements on / off - off shows it
as the iPad drew it; for this game also Stick dead zone). Saves, scores and achievements are kept on this machine in
userdata\minotaur; OpenFeint and Game Center are switched off and nothing goes online. The scores and achievements are
recorded but this launcher does not show them (Minotaur Project Remastered's launcher does).

The ship moves by the stick's own position rather than the eight directions the app's joystick support knew, through a
small patch of the game's code. The other Gridrunners - the VIC-20, C64 and later ones - have their own tiles.

### To check
- The release date: 17 February 2012 (gingerbeardman, used by the launcher); Wikipedia's pages say 24 March, and a
  search result says 24 February.
- Whether the ship fires by itself (no fire button is mapped on the pad, so it should) - not stated in the notes.
- What d-pad left / right touch on the menu (two spots at the screen's sides): taken to be its arrows.
- The version: FACTS.txt says 1.2, the first patch's description says "Gridrunner 1.02".
- Whether Oxtended Mode was ever sold in an earlier release (FACTS.txt marks that as a guess).
- The arcade hardware it imagines: Wikipedia's Llamasoft page says Namco System 86, marked "citation needed".
- Which turn gives which version: the notes say C64 = turned left, VIC-20 = turned right; a forum post found by search
  says the reverse.

### Sources
- docs/minotaur/MINOTAUR.md, docs/minotaur/PORTING-NOTES.md (how each game runs, its screens and pad layout)
- docs/minotaur/FACTS.txt (text found inside the games: credits, story, the Minotaur Project essay)
- src/minotaur/minotaur.cpp (each game's options and settings), NOTES.md "The Minotaur Project, folded in"
- src/catalogue.cpp (the date: "gingerbeardman.com: App Store dates"; series)
- https://blog.gingerbeardman.com/2021/03/08/playing-old-llamasoft-iphone-and-ipad-games/ (release dates; iOS 11)
- https://en.wikipedia.org/wiki/Llamasoft and https://en.wikipedia.org/wiki/Jeff_Minter (the Minotaur Project, the
  machine each game stands for, leaving iOS)
- third_party/patches/touchhle 0003, 0006, 0007, 0035, 0037, 0057, 0062 (the analog ship, the cabinet's turns, the
  scores in the art, the speed on pause)
- https://en.wikipedia.org/wiki/Gridrunner (the 1982 game, the iOS version's style and reviews)

---

<!-- mino_fiveaday.md -->
## Five A Day

- id: mino_fiveaday
- year: 2012
- machines: iOS (iPhone, iPad)
- by: Jeff Minter and Ivan Zorzin (Llamasoft)

### Summary
A gentle shooter in the sky: free the fruit from the raiders and trail it behind you

### Plaque
Named after the healthy-eating slogan, Five A Day is Time Pilot with groceries. The ship holds the middle of a
scrolling sky and fires where it faces; raiders tow fruit and vegetables on tractor beams, and what the player frees
joins a tail behind the ship that is a weapon in itself.

### About
Five A Day is a shooter in every direction, loosely after Konami's Time Pilot. The ship stays in the middle of the
screen and the sky scrolls around it; it fires all the time in the direction it faces. Some enemies tow fruit,
vegetables and the odd minotaur on tractor beams. Shoot the tug and the cargo floats free to be collected, and
collected fruit strings out behind the ship in a chain that hurts whatever it touches.

Each level is a day in five stages - Haytime, Crunchtime, Nicecupofteatime, Currytime and Sheepenumerationtime - each
ending with a boss that shrugs off shots but not the fruit chain. Collect at least one fruit in every stage and the
day ends with the "5 a day" bonus of an extra life.

According to Wikipedia the game is a reworking of one of Jeff Minter's first experiments in iOS programming. It does
not present itself as a Minotaur Project game, but its lettering is the Commodore 64's, and its sprite sheet is full
of borrowed arcade ships. It was released on 2 April 2012; Paste made it its mobile game of the week.

### How to play
- Steer the ship; it fires by itself the way it faces. Do not fly into the enemies.
- Shoot the enemies towing fruit, then fly over the freed fruit to add it to the chain behind you. A tug left too long
  reels its fruit in, turns it green and grows stronger.
- The chain is a weapon: swing it through enemies. The boss at the end of each stage is best hurt with it.
- Take at least one fruit in each of a day's five stages for the extra life.

### Controls
- {LS}: steer
- {A}: start
- {START}: pause (and resume)
- {B}: leaves the game from its opening screen
- {BACK}: this collection's menu over the game (Resume, the game's own Back, Restart, settings, Return to launcher)
- Phone as touchscreen (a setting, off by default): a phone on the same Wi-Fi scans the code the launcher shows and
  becomes the iPad's screen - real multi-touch, no picture on the phone, and its tilt if turned on
- Keyboard: no keys for play. The mouse is a finger on the iPad's screen; Esc opens this collection's menu; F11 or
  Alt+Enter switches between fullscreen and a window

### Versions
- **iOS (2012), the iPad's picture** - the App Store game, steered through its own iCade joystick support, with a
  frame of the game's own art beside the picture.

### In this collection
Runs from the original iPad app file (fiveaday.ipa, a decrypted copy of the App Store release) in this project's
patched touchHLE, an emulator of early iPhone OS apps. The pad layout, the picture beside the 4:3 screen (here: a
frame made from the game's own sprites and sky; black bars as a setting) and the sound fixes come from Minotaur
Project Remastered, folded into this collection in December 2026.

The menu on {BACK} has the game's settings (volume, the look beside the picture, Enhancements on / off - off shows it
as the iPad drew it; for this game also Stick dead zone). Saves, scores and achievements are kept on this machine in
userdata\minotaur; OpenFeint and Game Center are switched off and nothing goes online. The scores and achievements are
recorded but this launcher does not show them (Minotaur Project Remastered's launcher does).

### To check
- The stage names and the boss rule are Wikipedia's, not checked in play here.
- "Time Pilot" is Wikipedia's and Pocket Gamer's; the app's internal name is "tp", which may say the same (a guess,
  not stated anywhere).
- The app's version number was not noted.
- Wikipedia gives no machine for this game in the Minotaur Project's list.

### Sources
- docs/minotaur/MINOTAUR.md, docs/minotaur/PORTING-NOTES.md (how each game runs, its screens and pad layout)
- docs/minotaur/FACTS.txt (text found inside the games: credits, story, the Minotaur Project essay)
- src/minotaur/minotaur.cpp (each game's options and settings), NOTES.md "The Minotaur Project, folded in"
- src/catalogue.cpp (the date: "gingerbeardman.com: App Store dates"; series)
- https://blog.gingerbeardman.com/2021/03/08/playing-old-llamasoft-iphone-and-ipad-games/ (release dates; iOS 11)
- https://en.wikipedia.org/wiki/Llamasoft and https://en.wikipedia.org/wiki/Jeff_Minter (the Minotaur Project, the
  machine each game stands for, leaving iOS)
- third_party/patches/touchhle 0016, 0017, 0019 (Five A Day boots, its pause and exit, its bezel)
- https://en.wikipedia.org/wiki/Five_A_Day_(video_game) (the rules, the stages, the origin, Paste)

---

<!-- mino_superoxwars.md -->
## Super Ox Wars

- id: mino_superoxwars
- year: 2012
- machines: iOS (iPhone, iPad)
- by: Jeff Minter and Ivan Zorzin (Llamasoft)

### Summary
Llamasoft's first vertical scroller: a shooter that asks you to pick a side, the red ox or the blue

### Plaque
A vertical shooter after Xevious and Star Force, built around the two oxen of the Boi-Bumba festival of Parintins in
Brazil: red Garantido and blue Caprichoso. Everything shot or collected pulls the ship towards one ox or the other,
and each allegiance changes how enemy fire behaves.

### About
Super Ox Wars scrolls up a landscape of ground targets under waves of attackers, with a boss at the end of each level.
The ship fires all the time. What makes it its own is the pair of oxen at the top of the screen: targets and pickups
are red or blue, and each one taken moves the player further towards Garantido (red, a white ox with a red heart) or
Caprichoso (blue, a black ox with a blue star). The deeper the allegiance the stronger its gift - a Caprichoso ship
pushes enemy bullets away from itself, Garantido's shots push them aside. It can also be played straight, favouring
neither.

The two oxen are those of the festival of Parintins on the Amazon, where two teams retell the story of a resurrected
ox; the game's own text sends players to learn "THE REAL STORY OF THE TWO OXEN". Scores are kept for each ox, for both
together and for a pure game. Wikipedia calls it Llamasoft's first vertically scrolling shooter and gives the hardware
of Namco's Galaga as the machine it stands for.

It was released on 24 June 2012 and reviewed well: Pocket Gamer and AppTudes 4.5 out of 5, ArcadeLife 88/100 (as
listed by Wikipedia). It was made free in April 2015.

### How to play
- Move the ship; it fires by itself. Shoot the attackers and the targets on the ground, and beat the boss to end the
  level.
- Red things feed Garantido, blue things Caprichoso. The indicator at the top shows how far you lean. The total score
  is the two oxen's scores together.
- Lean far enough and enemy bullets bend away - from the ship (Caprichoso) or from your shots (Garantido).
- The best result is kept at the end of each level, to start again from there.

### Controls
- {LS}: move the ship (analog)
- {A}: start
- {START}: pause (and resume)
- {LT} / {RT} on the pause screen: the ship's speed, 50% to 150%
- {B}: leaves the game from its opening screen
- {BACK}: this collection's menu over the game (Resume, the game's own Back, Restart, settings, Return to launcher)
- Phone as touchscreen (a setting, off by default): a phone on the same Wi-Fi scans the code the launcher shows and
  becomes the iPad's screen - real multi-touch, no picture on the phone, and its tilt if turned on
- Keyboard: no keys for play. The mouse is a finger on the iPad's screen; Esc opens this collection's menu; F11 or
  Alt+Enter switches between fullscreen and a window

### Versions
- **iOS (2012), the iPad's picture** - the App Store game. The ship follows the stick's own position through a small
  patch of the game's joystick code, in place of dragging it with a finger.

### In this collection
Runs from the original iPad app file (superoxwars.ipa, a decrypted copy of the App Store release) in this project's
patched touchHLE, an emulator of early iPhone OS apps. The pad layout, the picture beside the 4:3 screen (here: a
frame made from the game's splash picture, in the manner of a Mega Drive title screen; black bars as a setting) and
the sound fixes come from Minotaur Project Remastered, folded into this collection in December 2026.

The menu on {BACK} has the game's settings (volume, the look beside the picture, Enhancements on / off - off shows it
as the iPad drew it; for this game also Stick dead zone). Saves, scores and achievements are kept on this machine in
userdata\minotaur; OpenFeint and Game Center are switched off and nothing goes online. The scores and achievements are
recorded but this launcher does not show them (Minotaur Project Remastered's launcher does).

### To check
- The release date: 24 June 2012 (gingerbeardman, the launcher, Wikipedia's Super Ox Wars page); Wikipedia's Llamasoft
  page says July 2012 and a search result 9 July.
- Influences: Wikipedia's game page says Xevious and Star Force; its Llamasoft page says "based on Ikaruga" (the
  polarity). The plaque uses the first.
- The imagined machine: Wikipedia says Namco's Galaga hardware; this collection's frame is called "Mega Drive splash
  art". Which did Jeff Minter say?
- Wikipedia's gameplay section is marked as unsourced; the rules above were not checked in play here.
- The app's version number was not noted.

### Sources
- docs/minotaur/MINOTAUR.md, docs/minotaur/PORTING-NOTES.md (how each game runs, its screens and pad layout)
- docs/minotaur/FACTS.txt (text found inside the games: credits, story, the Minotaur Project essay)
- src/minotaur/minotaur.cpp (each game's options and settings), NOTES.md "The Minotaur Project, folded in"
- src/catalogue.cpp (the date: "gingerbeardman.com: App Store dates"; series)
- https://blog.gingerbeardman.com/2021/03/08/playing-old-llamasoft-iphone-and-ipad-games/ (release dates; iOS 11)
- https://en.wikipedia.org/wiki/Llamasoft and https://en.wikipedia.org/wiki/Jeff_Minter (the Minotaur Project, the
  machine each game stands for, leaving iOS)
- third_party/patches/touchhle 0024, 0028, 0044, 0062 (the pad, the exit and sound fixes, the analog ship, the speed
  on pause)
- https://en.wikipedia.org/wiki/Super_Ox_Wars (the rules, the oxen, the reviews, free in 2015)

---

<!-- mino_goatup2.md -->
## Goat Up 2

- id: mino_goatup2
- year: 2013
- machines: iOS (iPhone, iPad)
- by: Jeff Minter and Ivan Zorzin (Llamasoft)

### Summary
The goat returns in a platform game of set levels, mid-air jumps and its own level editor

### Plaque
The last Minotaur Project game, and the last Llamasoft made for iOS. Where Goat Up climbed for ever, its sequel is a
book of designed levels: collect the flashing objects, find the exit, keep the goat fed. It is the only Llamasoft game
to include a level editor.

### About
Goat Up 2 - "Buck! The story of GoatUp 2" on its title screen - turns the endless climb of the first game into
separate levels. In each, the goat must collect every flashing object and then reach the exit, a London Underground
sign. Collected objects trail behind her. A hunger meter runs down unless she eats grass, which does not grow back,
and enemies on the platforms kill at a touch.

The new move is a jump in mid-air, which the game is frank about: "MIDAIR JUMPS WILL MAKE YOU FART". Each one showers
whatever is below. Pickups bend the rules: a chicken vindaloo gives unlimited jumps for a while, the Queen's head
forbids them, a cup of tea makes the goat safe for a moment, and redirectors turn gravity around.

It was released in March 2013, the ninth and last of the iOS games by Jeff Minter and Ivan Zorzin, with four built-in
sets of twenty levels and an editor able to place everything the built-in levels use. Eurogamer gave it 9/10 and Edge
8/10 (as listed by Wikipedia). Within a year Jeff Minter had said he would leave mobile development.

### How to play
- Collect every flashing object in the level, then go to the exit sign.
- Eat grass to keep the hunger meter up; it does not grow back, so do not dawdle.
- Jump again in mid-air to go higher; what falls from the goat harms enemies below.
- Enemies on platforms kill at a touch. Tea protects for a moment; the Queen's head stops mid-air jumps; the vindaloo
  makes them free.
- Choose a game and a level on the menus with the pointer.

### Controls
- {LS}: left and right (the game's tilt control: the stick is the lean of the iPad)
- {A}: jump; again in the air for a mid-air jump
- {START}: pause (and resume)
- Paused: {Y} RESET, {X} the control type, {B} exit to the menus
- Menus: {LS} moves a pointer, {A} touches; {B} goes back from the level select
- {BACK}: this collection's menu over the game (Resume, the game's own Back, Restart, settings, Return to launcher)
- Phone as touchscreen (a setting, off by default): a phone on the same Wi-Fi scans the code the launcher shows and
  becomes the iPad's screen - real multi-touch, no picture on the phone, and its tilt if turned on
- Keyboard: no keys for play. The mouse is a finger on the iPad's screen; Esc opens this collection's menu; F11 or
  Alt+Enter switches between fullscreen and a window

### Versions
- **iOS (2013), version 1.0, the iPad's picture** - the App Store game, played with its tilt control on the stick; its
  very loud sound is set to half.

### In this collection
Runs from the original iPad app file (goatup2.ipa, a decrypted copy of the App Store release, version 1.0) in this
project's patched touchHLE, an emulator of early iPhone OS apps. The pad layout, the picture beside the 4:3 screen
(here: white stars flying out from the picture's centre, measured from the game's own; black bars as a setting) and
the sound fixes come from Minotaur Project Remastered, folded into this collection in December 2026.

The menu on {BACK} has the game's settings (volume, the look beside the picture, Enhancements on / off - off shows it
as the iPad drew it; for this game also Tilt on the stick and Stick dead zone). Saves, scores and achievements are
kept on this machine in userdata\minotaur; OpenFeint and Game Center are switched off and nothing goes online. The
scores and achievements are recorded but this launcher does not show them (Minotaur Project Remastered's launcher
does).

The level editor has not been tried here and is not expected to work (it needs a part of iOS this touchHLE does not
have). This game records scores but has no achievements.

### To check
- The level editor: untested; say so on the page, or hide the game's EDIT mode?
- The release date: 6 March 2013 (gingerbeardman, used by the launcher); Wikipedia says only March 2013.
- What limits mid-air jumps: Wikipedia says there is no limit "while objects remain" (a jump may cost one from the
  trail); not checked in play.
- The "gravity redirectors" are Wikipedia's words; what they look like is not known.
- What RESET on the pause screen does (PORTING-NOTES: probably back to the last restart point).
- "Within a year": Wikipedia dates the tweets about leaving iOS to February 2014.

### Sources
- docs/minotaur/MINOTAUR.md, docs/minotaur/PORTING-NOTES.md (how each game runs, its screens and pad layout)
- docs/minotaur/FACTS.txt (text found inside the games: credits, story, the Minotaur Project essay)
- src/minotaur/minotaur.cpp (each game's options and settings), NOTES.md "The Minotaur Project, folded in"
- src/catalogue.cpp (the date: "gingerbeardman.com: App Store dates"; series)
- https://blog.gingerbeardman.com/2021/03/08/playing-old-llamasoft-iphone-and-ipad-games/ (release dates; iOS 11)
- https://en.wikipedia.org/wiki/Llamasoft and https://en.wikipedia.org/wiki/Jeff_Minter (the Minotaur Project, the
  machine each game stands for, leaving iOS)
- third_party/patches/touchhle 0029, 0030 (Goat Up 2 boots, its pad, its volume, the warp-star bars)
- https://en.wikipedia.org/wiki/GoatUp_2 (the rules, the items, the editor, the reviews)

---

<!-- txk.md -->
## TxK

- id: txk
- year: 2014
- machines: PS Vita, PC (2015 beta)
- by: Jeff Minter (Llamasoft)

### Summary
Llamasoft's PS Vita tube shooter of 2014, and the PC version that was stopped before release

### Plaque
TxK was Llamasoft's tube shooter for the PlayStation Vita: fast, bright and built for short runs at a high score.
Atari objected to its likeness to Tempest 2000, and the versions planned for other machines never appeared. The
PC beta shown here survives through a free 2015 VR demo, since opened up to the full game.

### About
TxK came out on the PlayStation Vita in February 2014 (11 February in North America, 12 February in Europe),
developed and published by Llamasoft. It is a tube shooter in the line of Tempest 2000: a claw on the rim of a web,
enemies climbing the lanes, power-ups, a jump, warp bonus rounds. It has a 100-level campaign and a pure score
mode, and a soundtrack of dance music. Reviews were good; Edge wrote that it might be Minter's best game.

Versions for other machines were planned. Atari, the owner of Tempest, objected to the game's likeness to Tempest
2000, and on 18 March 2015 Jeff Minter said publicly that Atari had sent legal threats and cease and desist
letters. The other versions were not released; the Vita game stayed on sale. Llamasoft later made Tempest 4000 for
Atari, in the same style of play.

One piece of the PC version did get out. In January 2015 Llamasoft released a free VR demo of TxK for the Oculus
Rift DK2. The demo turned out to hold the full game; opened up, with a launcher that runs it on an ordinary monitor
or in present-day VR headsets, it is the PC beta here (who did that work: see In this collection).

### How to play
- Move the claw around the rim and shoot the enemies climbing the lanes before they reach it.
- Collect power-ups; one of them gives the jump, which lifts the claw off the rim for a moment.
- The Supertapper is the smart bomb: once a web. On the Vita it was a tap on the screen.
- Hold ({LT}) keeps the claw where it is while the stick is pushed.
- Between webs the claw flies through a warp: steering through it earns a bonus. Warp tokens open bonus rounds.
- A new game can start from any level already reached.

### Controls
PS Vita:
- {LS} / d-pad: move the claw
- {A}: fire
- {B}: Supertapper
- {RT}: jump
- {LT}: hold the claw
- {START}: pause
- {LB}: the Vita's Select
- {BACK}: the settings menu (every button and key can be changed there)
- Keyboard: arrows move, Z fires, X is the Supertapper, W jumps, Q holds, Enter is start, Tab is select, Esc opens
  the settings menu
- Touch: a tap on the screen (or a left click, with the mouse controls off) is the Supertapper too
- Spinner / mouse: turns the claw; left click fires, right click jumps, middle click is the Supertapper

PC beta:
- {LS} / d-pad: move the claw
- {A}: fire
- {B}: Superzapper
- {RT}: jump
- {LT}: hold the claw
- {START}: pause
- d-pad up / down in play: field of view
- {BACK}: the settings menu; the game's own Back is on {LB}
- Keyboard: arrows move, Z fires, X is the Superzapper, W jumps, Q holds, Enter pauses
- Spinner / mouse: turns the claw; left click fires, right click jumps, middle click is the Superzapper

PC beta in VR:
- {BACK}: the settings menu, in the headset
- {LB}: recentre the view
- {RB}: the game's own Back

### Versions
- **PS Vita (2014)** - the Vita game emulated (Vita3K). The game's button prompts name the buttons of the pad in
  use; the player's own name goes on the score boards; an internal resolution setting.
- **PC beta (2015)** - Llamasoft's January 2015 TxK VR demo, opened up to the full game and run on the monitor by
  Frogacuda's TxKLauncher. Our helper adds the settings menu, button remapping, five save-state slots, a camera that
  frames the web as the Vita does, and the Vita's warps and bonus rounds.
- **PC beta VR (2015)** - the same in a VR headset (OpenXR). Offered when a headset's software is set up. No save
  states or camera settings in VR.

{X} on the tile changes the version.

### In this collection
The PC beta is included: it is Frogacuda's gift to the project, and the one Tempest game file that ships. Its first
start makes a working copy of the game (about 150 MB) in the collection's own data folder.

The PS Vita game is not included. It needs the player's own copy in the Game Files folder - the game's folder (for
example PCSB00494, with eboot.bin), or its PSN package with its licence beside it - and the Vita firmware files
PSVUPDAT.PUP and PSP2UPDAT.PUP in a vita_firmware folder (both free from Sony's site).

Fixes to the PC beta, from the Tempest Collection: the FX volume fader works (the demo saved it but never used it);
the level select offers every level reached (the demo opened levels 1 to 17); the rings bonus round runs at the
Vita's pace (the demo slowed it to about a fifth); the bonus round's failure message matches the round. Save states
load only in the copy that made them.

### To check
- The bomb's name: the launcher's card says Supertapper for the Vita and Superzapper for the PC beta. Is that the
  games' own wording in each?
- "A 100-level campaign, a pure score mode" and "rave anthems" are the launcher card's words; Wikipedia's page does
  not give the level count or the modes. The How to play notes on the warp and the tokens are from the README's
  list of fixes, not from a manual.
- That the VR demo was for the Oculus Rift DK2 and free in January 2015: from the launcher's card, no web page read.
- The Atari dispute is told from Wikipedia alone; Jeff Minter's own account (his 2015 posts) was not read.

### Sources
- src/tempest/tempest_tiles.cpp (CardFor "txk": history, both control lists; kTxk: the versions; Missing: what each
  needs)
- docs/tempest/README.md ("TxK", "TxK 2015 PC beta": features and fixes; "TxK on PC, included"; credits)
- docs/tempest/TEMPEST.md (the one exception: the release ships the PC beta, Frogacuda's gift)
- CLAUDE.md (shipping rules: no Tempest game files except the TxK PC beta)
- src/catalogue.cpp (PS Vita 2014-02, PC beta 2015-01)
- https://en.wikipedia.org/wiki/TxK (release dates, publisher, the dispute and its date, reviews)
- https://github.com/Frogacuda/TxK-VR-Demo-OpenXR-and-2D-Mod (Frogacuda's mod; named in the files above, not
  fetched)

---

<!-- mino_rescue_vr.md -->
## Minotaur Rescue VR

- id: mino_rescue_vr
- year: 2014
- machines: PC (Oculus Rift demo)
- by: Jeff Minter and Ivan Zorzin (Llamasoft)

### Summary
Minotaur Rescue turned inside out: the rocks and minotaurs on a sphere all around you

### Plaque
In 2014 Llamasoft tried virtual reality for the first time by rebuilding Minotaur Rescue for the Oculus Rift's first
developer kit, with the game played on the inside of a sphere around the player's head. It was given away as an
experiment. Here it runs on a flat screen with a pad.

### About
Minotaur Rescue VR takes the iPad game of 2011 and wraps it around the player. The rocks, the ship and the minotaurs
move over the inside of a sphere, with the viewer at its centre. In Jeff Minter's words at the time, "instead of
objects moving on a flat screen the user might see objects moving on a sphere that surrounded him". In the headset the
player aimed by looking; the ship chased the gaze.

It is a test piece rather than a finished game. Its readme calls it a "TECHNICAL AND ARTISTIC DEMO WITH NO COMMERCIAL
INTENT OR PURPOSE", made for the first Oculus Rift developer kit and tested on nothing else. Game Developer reported
on 2 May 2014 that the demo had been posted on Oculus's developer forum and could be downloaded from the Minotaur
Project's website, playable with or without a headset. The copy here is beta 1.01, whose program was built on 9 May
2014.

Llamasoft's later work in VR followed it: a VR version of TxK, never released, then Polybius (2017) and Minotaur
Arcade Volume 1 (2018).

### How to play
Shoot the rocks and collect the minotaurs. The level ends when every rock is gone and every minotaur is picked up -
before they fall into the sun.

The ship turns to where the stick is pushed and flies that way, faster the further it is pushed. It fires by itself,
the way it points.

The camera follows the ship around the sphere. Roll or zoom it with the right stick if the view is awkward.

On the game's own menus, nothing is pressed: move the view until an option is highlighted, then look at OK.

### Controls
- {LS}: steer and thrust - the ship turns to where you push; further is faster
- {LT}: brake - a full pull holds the ship still while the stick still turns it
- {RT}: boost, up to 40% faster
- {RS} left / right: roll the camera; up / down: zoom
- {RS} click: level the camera and unzoom
- Menus: {LS} moves the view; look at an option, then at OK
- {BACK}: this collection's menu over the game (Ship: top speed; View: invert, crosshair, field of view, shot trails;
  Return to launcher)
- Keyboard: Esc opens this collection's menu. Without a pad the mouse moves the view and the ship chases it, as in the
  original

### Versions
- **PC beta 1.01 (2014), flat screen** - Llamasoft's demo with the headset's view switched off, played on an ordinary
  screen with a pad through this collection's helper.

### In this collection
The demo's files are shipped exactly as Llamasoft released them, under their licence (Creative Commons BY-NC-ND 3.0),
with this collection's helper placed beside them; the game's own program is not altered on disk. The helper gives it
what the 2014 demo lacked: play on a flat screen at the monitor's size, pad control (the demo itself knew only the
headset and the mouse), a camera that follows the ship, and the Ship and View settings on the {BACK} menu. The ship's
top speed is set lower than the demo's own, with a setting to change it.

The helper also mends three faults met in play: rocks that drifted out of reach and left a level unable to end,
saucers too small for a pad-aimed shot to hit, and a ship destroyed the moment it came back. Here it starts in its
flat view, not the headset's. In the museum the same game is the piece in the holodeck.

### To check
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

### Sources
- NOTES.md "Minotaur Rescue VR (2014 PC beta, folded in 2026-12-14)" (what the demo is, the helper, the faults, the
  settings)
- src/catalogue.cpp (the date and its reason; HowTo "mino_rescue_vr": the controls), src/minotaur/mrvr/mrvr.cpp (the
  settings)
- Minotaur\MinotaurRescueVR\Readme.txt (the demo's own readme: version, licence, the "technical and artistic demo"
  line, the headset)
- res/credits.txt (shipped as it is under its own licence), docs/museum/MUSEUM.md (the holodeck)
- https://www.gamedeveloper.com/design/jeff-minter-is-experimenting-with-vr-game-development (2 May 2014: the demo,
  the forum, the quotation)
- https://en.wikipedia.org/wiki/Jeff_Minter (Polybius and the unreleased TxK VR; Minotaur Arcade Volume 1)

---

<!-- polybius.md -->
## Polybius

- id: polybius
- year: 2017
- machines: PlayStation 4, PC (Steam)
- by: Jeff Minter and Ivan Zorzin (Llamasoft)

### Summary
A fast forward-flying shooter made for VR, named after the arcade machine of an urban legend

### Plaque
Polybius takes its name from an urban legend about a sinister 1981 arcade machine. Llamasoft's game is a fast
shooter that flies forward through fifty abstract landscapes, designed for virtual reality but playable on an
ordinary screen. It is on sale on Steam and is not included here; the collection starts your own copy.

### About
Polybius was released for the PlayStation 4, with PlayStation VR support, on 9 May 2017, and for Windows on 21
December 2018. Llamasoft developed and published it. The name comes from an urban legend about an arcade game of
1981 said to have harmed its players; Jeff Minter has said the game was inspired by the legend and does not
reproduce what the legend describes.

It is a shooter with something of a racing game in it. The player's craft flies forward without pause over 50
levels, shooting what is ahead and passing through boost gates that raise its speed; more speed means more points
and more danger. Jeff Minter has described its aim as "flow", the state of being absorbed in play, and it grew
from the unreleased VR version of TxK. The steady forward motion was chosen to avoid the sickness VR can cause.

Reviews were good: Edge and Metro each gave it 9 out of 10. In July 2017 Nine Inch Nails released a video for
their song "Less Than" in which a woman plays the game.

### How to play
- Steer the craft and shoot what is in front of it; it flies forward by itself.
- Fly through the boost gates to go faster. Speed raises the score and the risk.
- The game pauses only at the end of each level.

### Controls
The game's own controls, as its menus show them. This collection changes nothing in the game.

### Versions
- **PC (2018)** - the player's own copy, started through Steam. The Steam version plays on a normal screen or in
  VR.

### In this collection
The game is not included: Llamasoft sells it on Steam. The tile starts your own copy through Steam; if it is not
installed, {A} opens its shop page. No helper is added: its start-up is short and is left as it is.

### To check
- The "by" line: Ivan Zorzin's name is an assumption (Wikipedia credits him on Space Giraffe); the Polybius page
  read names only Jeff Minter, as "co-author". Confirm before keeping his name here.
- The first release: 9 May 2017 by Wikipedia, 10 May by the PlayStation Store (this collection's notes).
- The How to play lines come from the Steam page and Wikipedia; the game's own rules (what ends a run, the gates'
  horns) should be read from the game for the second draft.
- The pad's buttons in the game are not written down anywhere in this repository.

### Sources
- src/launcher.cpp (the Steam tile, app 906120), src/catalogue.cpp (PC 2018-12-21; first release 2017-05, PS4 / PS
  VR)
- NOTES.md ("The Steam games": bring your own; "Polybius left as it is"; the 9 / 10 May note)
- CLAUDE.md (shipping rules: Steam titles are bring-your-own)
- https://en.wikipedia.org/wiki/Polybius_(2017_video_game) (dates, the legend, flow, the TxK VR origin, reviews, the
  Nine Inch Nails video)
- https://store.steampowered.com/app/906120/POLYBIUS/ (50 levels, boost gates, screen or VR, publisher)

---

<!-- t4k.md -->
## Tempest 4000

- id: t4k
- year: 2018
- machines: PC (Steam)
- by: Jeff Minter (Llamasoft) for Atari

### Summary
Llamasoft's tube shooter under the Tempest name again: TxK's style of play, made for Atari in 2018

### Plaque
After the dispute over TxK, Llamasoft and Atari came to terms, and the result was Tempest 4000: the play of TxK
under Tempest's own name, with 100 webs and three ways to play. It is on sale today, so it is not included here;
the collection starts your own copy.

### About
Tempest 4000 was announced in August 2017 and released on 17 July 2018 for Windows, the PlayStation 4 and the Xbox
One, published by Atari; versions for the Nintendo Switch and the Atari VCS followed on 22 March 2022. It is Jeff
Minter's fourth game to carry the Tempest name or its rules, after Tempest 2000 (1994), Tempest 3000 (2000) and
TxK (2014).

Its story begins with TxK. Atari had stopped that game from appearing on machines other than the PS Vita; Jeff
Minter then agreed to work with Atari, and Tempest 4000 grew out of the VR version of TxK that Llamasoft had been
making. Atari had the VR mode taken out of the finished game. What remains is close to TxK in play: a claw on the
rim of a web, enemies on the lanes, power-ups, a jump, warp bonus rounds, set to techno music in the manner of the
1990s. It has 100 levels and three modes: standard, pure and endurance.

### How to play
- Move the claw around the rim and shoot the enemies climbing the lanes before they reach it.
- Collect the power-ups; one gives the jump.
- The Superzapper clears the web.
- Clear webs quickly and without loss for score: the game keeps score boards.

### Controls
The game's own controls; its Options show the keyboard keys.
- {LS}: move the claw
- {A}: fire
- {B}: Superzapper
- {RT}: jump
- Spinner / mouse (added by our helper): turns the claw; left click fires, right click jumps, middle click is the
  Superzapper. Set up in the launcher's settings.

### Versions
- **PC (2018)** - the player's own copy, started through Steam (or a copy from another shop, chosen in the
  launcher's settings).

### In this collection
The game is not included: Atari sells it. The tile starts your own copy through Steam; if it is not installed, {A}
opens its shop page.

Before each start the launcher puts a small helper beside the game (the Tempest Collection's). It skips the
start-up video mode window and starts the game at the desktop's resolution and refresh rate, adds spinner / mouse
controls (on / off, sensitivity, direction, top speed and five mouse buttons, in the launcher's settings), can skip
the Atari video at start-up, and keeps the HUD's 16:9 layout on narrower screens so that all four warp gems fit. On
the Steam Deck it makes the music play, and the helper needs a one-time Steam launch option there: the launcher
shows the line to paste.

### To check
- The How to play lines are thin: the launcher's card and Wikipedia give little of the rules. The game's own help
  screens should be read for the second draft.
- "Came to terms" in the plaque is a summary of Wikipedia's account (Atari blocked TxK; Minter later partnered with
  Atari); the terms themselves are not known here.
- Whether the copy sold today is still the 2018 build with the Win10 / Win7-8 program folders the helper expects.

### Sources
- src/tempest/tempest_tiles.cpp (CardFor "t4k": history, controls)
- src/launcher.cpp (kSteamHelpers: app 688140, the helper's DLLs, the Proton launch option; the Steam tile)
- docs/tempest/README.md ("Tempest 4000 (Steam)": what the helper does; spinner / mouse settings)
- NOTES.md ("The Steam games": bring your own, {A} opens the shop page; Tempest 4000 under Proton)
- CLAUDE.md (shipping rules: Steam titles are bring-your-own)
- src/catalogue.cpp (2018-07-17, Steam)
- https://en.wikipedia.org/wiki/Tempest_4000 (announcement, release dates, publisher, modes, levels, the VR origin)

---

<!-- gr2018.md -->
## Gridrunner 2018 (Minotaur Arcade Volume 1)

- id: gr2018
- year: 2018
- machines: PC (Windows, Steam)
- by: Llamasoft

### Summary
Gridrunner as a voxel arcade machine, in 2D or VR, sold with GoatUp as Minotaur Arcade Volume 1

### Plaque
Minotaur Arcade Volume 1 took two of Llamasoft's iOS games of 2011 - 12, Gridrunner and GoatUp, and rebuilt them in
3D voxel graphics, playable on a flat screen or inside a virtual-reality arcade. It came out on Steam in December
2018. The game is not included here: this tile starts your own Steam copy.

### About
Minotaur Arcade Volume 1 is one program with two games behind a game-select screen. Gridrunner is a new version of
the iOS Gridrunner of 2012: the player shoots enemies on a grid, collects power-ups and clears levels that grow
trickier, now with changing 3D viewpoints, new enemy types and new power-ups. GoatUp is a platform game in which a
nanny goat climbs as high as she can. Both are drawn in 3D voxel graphics with the look of an old arcade machine.

The game can be played in 2D or in VR, where Steam's page describes the feel of being inside an arcade. There are
three ways to play Gridrunner: Pure, from level 1 for a high score; Endurance, with no extra lives; and Casual,
which restarts from the best level reached.

Llamasoft released it on Steam on 21 December 2018, the same day as the PC version of Polybius, and on the
PlayStation 4 in October 2019. In this collection the tile is filed with the Gridrunner series, as its latest
game, and with Goat Up.

### How to play
- On the game-select screen, choose Gridrunner (or GoatUp).
- Shoot what comes down the grid, collect the power-ups, clear the level.
- Pick Pure, Endurance or Casual to suit: Casual lets you carry on from your best level.

### Controls
The game's own pad controls apply; this collection adds only its menu.
- Game select: {A} Gridrunner, {B} GoatUp; {Y} returns to the game select
- {BACK}: our menu (resume, return to the launcher)
- Keyboard: F1 switches the game between fullscreen and a window (the game's own key)

### Versions
- **PC, Steam (2018)** - your own copy, started through Steam with our two fixes beside it: either of Steam's
  versions of the game, the DirectX 11 one or the OpenGL beta. A copy from another shop can be named in the
  launcher's settings.

### In this collection
- The game is NOT included. Llamasoft sells it on Steam; the tile starts the copy in your Steam library (and opens
  its store page if it is not installed).
- Before it starts, the launcher puts two small fixes beside the game's program (the game's own files are not
  changed); each one acts only on its version of the game:
  - DirectX 11 version: every display mode is offered (the game's launcher stopped at 2048 x 1536, so a 4K
    television got a stretched 4:3 picture), its launcher window is skipped, and it starts fullscreen.
  - OpenGL beta: text and graphics that current NVIDIA drivers drew as flat blocks of colour are put right, and the
    game is held at 60 frames a second on a 120 Hz screen (it ran at double speed).
  - Both: the mouse pointer is hidden over the game, and a PlayStation DualSense pad is recognised.
- The launcher's settings for this tile choose the screen mode, fullscreen or a window, and a normal or VR start.
  Holding Shift while the game starts brings back its own launcher.
- The game has no way out on the pad; {BACK} opens our menu over it, with Return to launcher.
- On the Steam Deck (Proton) the fixes need a launch option set in Steam; the launcher says which.
- The fixes are the owner's own, made before this project, and came in with the Gridrunner Collection.

### To check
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

### Sources
- src/catalogue.cpp (2018-12-21: Steam store; series GRIDRUNNER and GOAT UP; "MINOTAUR ARCADE VOLUME 1"; Polybius's
  PC date), src/launcher.cpp (the Steam tile 906110, the two helper DLLs, the GRIDRUNNER 2018 settings, our menu)
- src/gridrunner/ma/README.txt (the two mods: what each fixes and how; Shift for the launcher; F1)
- docs/gridrunner/NOTES.md, "Gridrunner 2018 - Minotaur Arcade Volume 1 fixes" (one program for the select screen,
  Gridrunner and GoatUp and its on-screen texts; our menu; the pointer; the DualSense; start options)
- NOTES.md, "The Steam games" (bring your own, helpers, the store page, untested starts)
- https://store.steampowered.com/app/906110/Minotaur_Arcade_Volume_1/ (date, developer, the two games' descriptions,
  2D or VR, the three modes)
- https://en.wikipedia.org/wiki/Gridrunner (the 2018 version: voxel graphics, changing perspectives, new enemies
  and power-ups; the iOS game of 2012)
- https://en.wikipedia.org/wiki/Jeff_Minter (Minotaur Arcade Vol. 1: PC December 2018, PS4 October 2019)

---

<!-- moose_life.md -->
## Moose Life

- id: moose_life
- year: 2020
- machines: PC (Steam)
- by: Jeff Minter and Ivan Zorzin (Llamasoft)

### Summary
A forward-scrolling shooter in blocks of light: a moose on the floor and the ceiling, rescuing sheep

### Plaque
Moose Life is a shooter in the manner of the early 1980s arcade, drawn in glowing voxels. The moose runs into the
screen along a floor and can flip to the ceiling above it, rescuing sheep on the way. It is on sale on Steam and is
not included here; the collection starts your own copy.

### About
Moose Life was released on Steam on 13 August 2020, developed and published by Llamasoft. It belongs to the
Minotaur Project, Llamasoft's series of new games in the style of old machines, and uses the voxel engine of
Minotaur Arcade Volume 1. It began as the companion piece to a new version of Super Ox Wars planned for a second
volume; that version was shelved and Moose Life was released by itself.

The player's moose moves along a path that runs into the screen. There are two planes, one at the bottom of the
screen and one upside down at the top, and a button flips the moose from one to the other. It can move in any
direction and shoots forward only. Shooting a chequered ball releases sheep; bringing them to the end of the stage
earns a bonus and a short spell of invulnerability. Enemies leave pill-shaped power-ups. There are 50 stages, and
the game keeps the best state in which each was reached, so a later game can start from there.

It plays on a normal screen or in VR. Eurogamer's review called it "a joyous game".

### How to play
- Move the moose and shoot what comes towards it. Shots go forward only.
- Flip between the floor and the ceiling to get out of trouble or to reach what is on the other plane.
- Shoot the chequered balls to free sheep and keep them to the end of the stage.
- Collect the pills that enemies leave.
- Free Ride mode gives unlimited lives.

### Controls
The game's own controls, as its menus show them. This collection changes nothing in the game. The Steam page says a
gamepad is required.

### Versions
- **PC (2020)** - the player's own copy, started through Steam.

### In this collection
The game is not included: Llamasoft sells it on Steam. The tile starts your own copy through Steam; if it is not
installed, {A} opens its shop page. No helper is added. The launcher does not know the game's program name (it was
not installed when the tile was written), so it does not wait for the game to end as it does for the others.

### To check
- The "by" line: no source read names the designers; Jeff Minter and Ivan Zorzin is an assumption from Llamasoft's
  other games of the period.
- "Moose" or "deer": the Steam page says "a rainbow voxel deer"; Wikipedia says a moose.
- The release day: Steam and this collection's catalogue say 13 August 2020; press of the time announced the 12th.
- The game's program name, so that the launcher can wait for it (a code matter, noted in src/launcher.cpp).
- A PlayStation 4 version is listed by Wikipedia without a date.

### Sources
- src/launcher.cpp (the Steam tile, app 1342740; the program name unknown), src/catalogue.cpp (2020-08-13)
- NOTES.md ("The Steam games": bring your own; "Moose Life unknown (not installed here: no wait)")
- CLAUDE.md (shipping rules: Steam titles are bring-your-own)
- https://en.wikipedia.org/wiki/Moose_Life (the planes, the sheep, power-ups, 50 stages, the Super Ox Wars origin,
  the Eurogamer quotation)
- https://store.steampowered.com/app/1342740/Moose_Life/ (release date, publisher, Free Ride, VR, gamepad required)

---

<!-- akka_arrh.md -->
## Akka Arrh

- id: akka_arrh
- year: 2023
- machines: PC (Steam)
- by: Jeff Minter (Llamasoft) for Atari

### Summary
An unreleased Atari arcade prototype of 1982, rebuilt by Llamasoft as a shooter of chain reactions

### Plaque
Akka Arrh was an Atari arcade game prototyped in 1982 and never released. In 2023 Llamasoft rebuilt it for Atari
as a new game: a fixed turret defending its pods, where one bomb can set off a long chain of explosions. It is on
sale on Steam and is not included here; the collection starts your own copy.

### About
Atari prototyped an arcade game called Akka Arrh in 1982 and did not release it; only a very few cabinets exist.
Jeff Minter called the original design "interesting but flawed". His own version, developed by Llamasoft and
published by Atari, came out on 21 February 2023 for Windows, the Atari VCS, the Nintendo Switch and the
PlayStation and Xbox consoles. It is one of the games Llamasoft has made for Atari since Tempest 4000, with I,
Robot after it.

The player controls a turret fixed in the middle of the field, with enemies coming at it from all sides. The
turret has bombs and shots. Bombs are unlimited, and an enemy destroyed by a bomb gives off a shock wave that
destroys its neighbours, so one bomb can start a chain; each new bomb sets the score bonus back to nothing. Some
enemies cannot be bombed and must be shot, and shots are earned by bomb kills. Enemies that get through try to
carry off the turret's pods, which are its lives. There are 50 levels.

Reviews were mixed to good: Eurogamer called it "essential", while Gamezebo found it "a real mixed bag", hard to
follow for some players.

### How to play
- Aim the turret and drop a bomb where enemies are thickest; let the chain run.
- Use as few bombs as possible: every new one resets the bonus.
- Shoot the enemies that bombs do not hurt. Bomb kills refill the shots.
- Guard the pods. When enemies get inside the perimeter the fight moves in close.
- A game can start from level one or carry on from the last level saved.

### Controls
The game's own controls, as its menus show them. Our helper passes the pad through unchanged.

### Versions
- **PC (2023)** - the player's own copy, started through Steam.

### In this collection
The game is not included: Atari sells it. The tile starts your own copy through Steam; if it is not installed, {A}
opens its shop page.

Before each start the launcher puts a small helper of our own beside the game. It runs the game's clock fast
through its timed warning and logo screens, so the title arrives in about 4 seconds instead of about 22, with the
sound muted meanwhile. Nothing else in the game is touched. The setting "Skip intros" in the launcher's settings
turns it off. On the Steam Deck the helper needs a one-time Steam launch option: the launcher shows the line to
paste.

### To check
- The helper has not yet been seen working with the game started from the launcher through Steam (NOTES.md); the 4
  and 22 seconds were measured in the museum.
- The setting's name on screen: the code's key is skip_intros, listed under "AKKA ARRH, I, ROBOT".
- Who designed the 1982 prototype and why Atari dropped it: the Wikipedia page read does not say.
- "Only a very few cabinets exist" rests on the Steam page's "incredibly rare Atari arcade prototype".
- The pad's buttons in the game are not written down anywhere in this repository.

### Sources
- src/launcher.cpp (the Steam tile, app 2005680; kSteamHelpers: the introskip helper and its launch option)
- NOTES.md ("AKKA ARRH AND I, ROBOT: OUR HELPER": what it does, the timings, the setting)
- CLAUDE.md (src/intro_skip.h; shipping rules: Steam titles are bring-your-own)
- src/catalogue.cpp (2023-02-21)
- https://en.wikipedia.org/wiki/Akka_Arrh (the prototype, the 2023 release and platforms, the rules, the reviews,
  Minter's remark)
- https://store.steampowered.com/app/2005680/Akka_Arrh/ (50 levels, publisher, the rare prototype)

---

<!-- jeff_minter_story.md -->
## Llamasoft: The Jeff Minter Story

- id: jeff_minter_story
- year: 2024
- machines: PC (Steam)
- by: Digital Eclipse, with Jeff Minter (Llamasoft)

### Summary
Digital Eclipse's interactive documentary: 42 Llamasoft games from 1981 to 1994, with their story around them

### Plaque
The official account of Llamasoft's first fifteen years: an interactive documentary by Digital Eclipse, with
interviews, photographs and papers set on timelines beside 42 playable games, from the ZX81 to Tempest 2000. It is
on sale on Steam and is not included here; the collection starts your own copy.

### About
Llamasoft: The Jeff Minter Story was released on 13 March 2024 for Windows and the current consoles. Digital
Eclipse developed and published it as the second title of its Gold Master Series, after The Making of Karateka. It
is a documentary that can be played: four timelines carry video interviews, photographs and quotations, and the
games stand on the timelines at the points where they were made.

It holds 42 games from 1981 to 1994 on eight machines - the ZX81, VIC-20, Commodore 64, ZX Spectrum, Atari 8-bit,
Konix Multi-System, Atari ST and Atari Jaguar - with the light synths Psychedelia and Colourspace, and one new
piece, Gridrunner Remastered. Tempest 2000 is the latest game in it. Chris Kohler of Digital Eclipse said the
Jaguar was as far as the team could emulate, and that the Nuon was "a bridge too far".

Reviews were good; it was nominated for a British Academy Games Award in 2025. The most common complaint was that
it stops in 1994. That is where this collection is of most use beside it: the later games, and the versions and
machines the documentary leaves out.

### How to play
None. It is a documentary with games in it: move along a timeline and open what is there.

### Controls
The program's own controls, as its menus show them. This collection changes nothing in it.

### Versions
- **PC (2024)** - the player's own copy, started through Steam.

### In this collection
It is not included: Digital Eclipse sells it. The tile starts your own copy through Steam; if it is not
installed, {A} opens its shop page. No helper is added.

Many of the games inside it are in this collection too, from this collection's own files and in its own versions;
the rule here is that a game also found inside The Jeff Minter Story still ships, while the documentary itself is
bring-your-own. The order of this collection's games of 1982 to 1987 within each year follows the order in which
the documentary presents them. Attack of the Mutant Camels '89, the Konix game, is left to the documentary.

### To check
- "With Jeff Minter (Llamasoft)" in the "by" line: the tile says "DIGITAL ECLIPSE - LLAMASOFT"; his part in making
  it is not described by the page read.
- "Current consoles": Wikipedia lists Switch, PS4, PS5, Xbox One and Xbox Series X/S. Atari is listed there as
  co-publisher from 2026.
- The last paragraph of About ("where this collection is of most use") is the writer's framing, for the owner to
  keep or cut.
- The year order "as IGN's" list in NOTES.md: the sentence here says the documentary's order; check the note's
  exact meaning.

### Sources
- src/launcher.cpp (the Steam tile, app 2236680; its program is llamasoft.exe), src/catalogue.cpp (2024-03-13)
- NOTES.md ("The Steam games"; the order within a year 1982-1987), PLAN.md (Mutant Camels '89 left to it)
- CLAUDE.md (shipping rules: games also inside it still ship; it gets a Steam tile), res/credits.txt
- https://en.wikipedia.org/wiki/Llamasoft:_The_Jeff_Minter_Story (date, developer, the series, contents, machines,
  the Kohler remark, reviews, the BAFTA nomination)

---

<!-- i_robot.md -->
## I, Robot

- id: i_robot
- year: 2025
- machines: PC (Steam)
- by: Jeff Minter (Llamasoft) for Atari

### Summary
Llamasoft's 2025 reworking of Atari's 1984 arcade game, the first drawn wholly in solid 3D polygons

### Plaque
Dave Theurer's I, Robot (Atari, 1984) is remembered as the first arcade game drawn entirely in solid 3D polygons,
and it sold poorly. Llamasoft's 2025 version keeps its rule - never jump while the eye is watching - and adds
shooting stages. It is on sale on Steam and is not included here; the collection starts your own copy.

### About
The original I, Robot was designed by Dave Theurer, the author of Tempest, and released by Atari in June 1984. It
is often cited as the first arcade game drawn entirely in 3D polygons as it ran. The player's robot crosses
platforms of red squares, turning them blue, under a great eye; a jump made while the eye is open destroys the
robot. Only about 750 to 1,000 cabinets were made, and the game lost money. It also had Doodle City, a mode with no
game in it, for drawing with the machine's shapes.

Llamasoft's version, published by Atari, was announced on 12 February 2025 and released on 17 April 2025 for
Windows, the Atari VCS, the Nintendo Switch and the PlayStation and Xbox consoles. The robot now has an ox's head.
It moves over the tiles, flipping each one, still obeying the eye. Between the tile levels come tube sections in
which the robot shoots, and there are arena levels as well: 55 levels in all. An "ungame" mode stands in for
Doodle City, a place to play with the pictures and sounds and no enemies.

It is the third game Llamasoft made for Atari from Atari's own past, after Tempest 4000 and Akka Arrh.

### How to play
- Cross every tile of the level to flip it.
- Watch the eye. Jump only when it is not looking.
- After a level comes a tube section: shoot what is in the way.
- Arena levels send waves of enemies instead.

### Controls
The game's own controls, as its menus show them. Our helper passes the pad through unchanged.

### Versions
- **PC (2025)** - the player's own copy, started through Steam.

### In this collection
The game is not included: Atari sells it. The tile starts your own copy through Steam; if it is not installed, {A}
opens its shop page.

Before each start the launcher puts a small helper of our own beside the game. It runs the game's clock fast
through its timed warning and logo screens, so the title arrives in about 2.5 seconds instead of about 13, with the
sound muted meanwhile. Nothing else in the game is touched. The setting "Skip intros" in the launcher's settings
turns it off. On the Steam Deck the helper needs a one-time Steam launch option: the launcher shows the line to
paste.

### To check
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

### Sources
- src/launcher.cpp (the Steam tile, app 2932910; kSteamHelpers: the introskip helper and its launch option)
- NOTES.md ("AKKA ARRH AND I, ROBOT: OUR HELPER": what it does, the timings, the setting)
- CLAUDE.md (src/intro_skip.h; shipping rules: Steam titles are bring-your-own)
- src/catalogue.cpp (2025-04-17)
- https://en.wikipedia.org/wiki/I,_Robot_(video_game) (the 1984 game: designer, date, the eye, Doodle City, cabinets
  made; the 2025 version: announcement, release, platforms)
- https://store.steampowered.com/app/2932910/I_Robot/ (the ox-headed robot, tiles, 55 levels, tube stages, arenas,
  the "ungame", publisher)
- https://gematsu.com/2025/03/i-robot-reimagining-launches-april-17 (the release date; seen as a search result)

---

<!-- lightshow.md -->
## Lightshow

- id: lightshow
- year: 2026
- machines: PC
- by: the Lightsynth Collection (the light synthesisers are Jeff Minter's / Llamasoft's)

### Summary
All the light synthesisers at once, mixed live to your music like a television vision mixer

### Plaque
Every light synthesiser in the collection on one screen. They run out of sight, each playing itself to the music on
the PC, and the Lightshow cuts between them like a vision mixer, choosing its moments from the music. The pad adds
effects over the mix without stopping it.

### About
The Lightshow is not a Llamasoft program. It is this collection's own way of showing Jeff Minter's light
synthesisers together: Psychedelia, Colourspace, Colourspace ST, Trip-A-Tron, the Virtual Light Machine, VLM-2, Neon
and Neon Rev, from 1984 to Gridrunner Revolution. It first appeared in version 1.0 of the Lightsynth Collection in
November 2026.

One synthesiser is on air at a time, playing itself to whatever music the PC is playing; the next is already
running out of sight, warming up. A director listens to the music and chooses when and how to change: a drop brings
the next one in with a burst, a breakdown lets two play together for a while, the end of a phrase cuts, crossfades
or wipes on the beat. Each comes round before any repeats. A caption names what is on.

The viewer can play too. The left stick and triggers add effects over the whole mix - mirrored tiles, glow, echo
trails, pulses of light, jitter - and the right stick reaches into whichever synthesiser is on air and plays it in
its own way.

### How to play
Play some music, then start the show. After a few seconds of silence it asks for music.

- Nothing needs doing: it is a show. Each synthesiser stays about 40 seconds (a setting), longer if the music has not
  reached a good moment to change.
- {A} holds the one on screen for as long as you like; press it again and the show moves on at the next beat.
- Lean on the left stick and the triggers to add effects; let go and they spring back. {X} freezes them where they
  are.
- The right stick is each synthesiser's own touch: the four pushes on Psychedelia and Colourspace, the place of the
  light on Colourspace ST and Trip-A-Tron (or a starfield's flight), the VLM's interactor, VLM-2's joystick. While
  Neon is on air both sticks are its camera.
- {B} ends the show.

### Controls
- {LS} left / right: smaller (mirrored tiles, a kaleidoscope) / bigger
- {LS} up / down: glow / echo trails
- {RT}: pulses of light on the beat (by how far it is pressed)
- {LT}: jitter on the beat
- {RS}: the synthesiser on air's own touch
- {A}: hold this synthesiser on screen; again: move on
- {X}: freeze the effects as they are; again: let them go
- {B} / {BACK}: end the show
- Keyboard: arrows the left stick, E pulses, Q jitter, Space hold, F freeze, Esc or Backspace ends the show
- Mouse: a click ends the show

### Versions
- **PC (2026)** - the Lightsynth Collection's Lightshow, started from this launcher; it returns here when the show
  ends.

### In this collection
The show takes whichever synthesisers are ready. Psychedelia, both Colourspaces and Trip-A-Tron come with the
collection. The Virtual Light Machine, VLM-2 and Neon need the files described on their own pages (the Jaguar CD
VLM's file, the DVD-N501's firmware, the Xbox 360 dashboard file); Neon Rev needs your own Gridrunner Revolution on
Steam. Those not ready sit the show out.

Neon Rev in the show: Steam starts Gridrunner Revolution once as the show begins, behind the show, and it is closed
and its folder put back as it was when the show ends. If the game is already running, Neon Rev sits that show out.
Steam's overlay would draw into its picture; it can be turned off for the game in Steam.

The show needs Windows with Direct3D 11 (it captures each synthesiser's window on the graphics card); on a PC that
cannot do that, the tile says it cannot run. Each synthesiser in the show runs with no text, no menu and its own
settings, kept apart from the ones you use when you start it by itself. The safety measures of each (softened
strobes, the flash guard) apply in the show too; light synthesisers still flash and pulse, so take care if you are
sensitive to flashing light.

### To check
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

### Sources
- src/catalogue.cpp (2026-11-28: "the Lightsynth Collection 1.0").
- docs/lightsynth/LIGHTSYNTH.md ("The Lightshow": the director, the transitions, show_seconds, captions, the
  viewer's controls, each synth's own touch, showcase mode, Neon Rev as resident, the Direct3D 11 capture).
- tools/lightsynth/package_readme.txt ("In the Lightshow": the controls and keys; Neon Rev in the show);
  docs/lightsynth/README.md (the feature list; the requirements; the flash note).
- src/lightsynth/ls_tiles.cpp (history card; --lightshow); NOTES.md "The Lightsynth Collection folded in" (hosted by
  lightsynth.exe, quits back; Neon Rev starts Gridrunner Revolution).
- tools/gamefiles.py (which synthesisers' files are bring-your-own).

---

<!-- t2500.md -->
## Tempest 2500: Space Horse

- id: t2500
- year: 2026
- machines: PC
- by: Jeff Minter (Llamasoft): Tempest 2000 and the VLM-1; put together for this collection

### Summary
Tempest 2000 played over Jeff Minter's Jaguar light synth, the VLM-1: this collection's own bonus mode

### Plaque
A bonus mode made for this collection in December 2026. Two of Jeff Minter's Jaguar programs run at once: Tempest
2000 plays the game while the Virtual Light Machine, his light synth, fills the space behind the web, driven by the
game's own music and steered by the player's claw.

### About
Tempest 2500, or Space Horse, is not a Llamasoft release. It is a user modification made in December 2026 for the
Tempest Collection, from which this collection takes it. It joins two programs Jeff Minter wrote for Atari's Jaguar:
Tempest 2000 and the VLM-1, the Virtual Light Machine built into the Jaguar CD unit, which draws moving light
patterns in time with music.

The game is native Tempest 2000, unchanged in its rules. Where the cartridge draws a starfield behind the web, Space
Horse runs the light synth instead, fed by the game's soundtrack. Each web gets a light synth effect of its own,
picked at random; a few effects found too much to play over are never picked. The web is drawn see-through so the
lights show inside it. On leaving a web the light synth is pulled into a black hole around the warp tunnel, and it
comes back out as the next web arrives. Bonus rounds keep the game's own look.

The claw plays the light synth as well: moving around the web works the VLM's own direction pad, so 34 of its 81
effects bend, turn or shift as the player moves.

### How to play
- The game is Tempest 2000: see that tile for the rules.
- {Y} in play swaps the light synth effect for another.
- If the lights make the web hard to read, lower "Light synth brightness" or "Web translucency" (30% at first) in
  the settings menu.

### Controls
- {LS} / d-pad: move the claw (and steer the light synth)
- {A}: fire
- {X} or {RT}: jump
- {B} or {RB}: Superzapper
- {Y}: swap the light synth effect
- {LB}: change the camera view
- {START}: pause
- {BACK}: the settings menu
- Keyboard: arrows move, Z fires, X jumps, C is the Superzapper, P or Enter pauses, V changes the camera view, Esc
  opens the settings menu
- Spinner / mouse: turns the claw; left click fires, right click jumps, middle click is the Superzapper

### Versions
- **PC (December 2026)** - native Tempest 2000 started with the light synth behind its web. Graphics: Remaster (the
  default), or Original - the Jaguar's own picture with the light synth in its dark parts (no web translucency
  there).

### In this collection
Neither game file is included. It needs two files in the Game Files folder: the player's own Tempest 2000 cartridge
image (as the Tempest 2000 tile) and VirtualLightMachine.jag, a free download from mwenge's VLM releases on GitHub,
built from the published VLM source. Until both are there the tile says which is missing.

The light synth is the Lightsynth Collection's native rebuild of the VLM's code, read from that file. Controls,
settings and saves are native Tempest 2000's own. Credits: native Tempest 2000 by Frogacuda and jedeyesniv; the
light synth layer by jedeyesniv.

### To check
- The VLM-1's year: the launcher's card says the Jaguar CD of 1995, the Tempest Collection's README says 1994.
- {Y}: in Tempest 2000 it is the Jaguar's Option button; here it is listed only as the effect swap. Does it still act
  as Option in the menus? The keyboard key for the swap was not found.
- "By Frogacuda and jedeyesniv" is the tile's line; the card credits the light synth layer to jedeyesniv alone.
  Which wording does the owner want on the page?

### Sources
- src/tempest/tempest_tiles.cpp (kSpaceHorse: how it works, what it needs, credits; SpaceHorse(); Missing)
- docs/tempest/README.md ("2.0 highlights"; "TEMPEST 2500, or Space Horse": effects, settings, Graphics choices)
- NOTES.md ("The Tempest Collection folded in": its own tile, December 2026, series Tempest + Light synths)
- src/catalogue.cpp (2026-12, PC, "TEMPEST 2000 + THE VLM-1"), src/launcher.cpp (the tile's title and line)
- https://github.com/mwenge/vlm/releases (where VirtualLightMachine.jag is offered; named in the files above, not
  fetched)

---

<!-- more_tempest.md -->
## The Tempest Collection

- id: more_tempest
- year: 2026
- machines: PC (a link)
- by: jedeyesniv

### Summary
A link to the Tempest Collection on GitHub: Tempest 1981 to Tempest 4000, remastered for PC

### Plaque
This tile is a door, not a game. It leads to the Tempest Collection, the separate free project from which this
collection's Tempest games come. The Tempest Collection also carries the 1981 arcade Tempest, which is left out
here because Llamasoft did not make it.

### About
The Tempest Collection is one of the projects this collection grew from: a launcher for the Tempest games on PC,
begun in November 2026 as a sharper-looking Tempest 2000 and widened to the whole series. It holds the 1981 arcade
Tempest (through MAME), Tempest 2000 (native and emulated), Tempest 2500: Space Horse, Tempest 3000, TxK (PS Vita
and the 2015 PC beta), and helpers for Space Giraffe and Tempest 4000.

Its programs were folded into this collection on 14 December 2026, so every one of those games except the arcade
Tempest has a tile here already. The arcade game was dropped from this collection because it is Tempest but not
Llamasoft: Dave Theurer made it at Atari. The link is for players who want that game too, or the Tempest games by
themselves.

Frogacuda's work is a large part of it: the native reconstructions of Tempest 3000 and Tempest 2000, and the TxK PC
beta.

### How to play
None. {A} on the tile opens the Tempest Collection's page in the web browser.

### Controls
- {A}: open the page

### Versions
None.

### In this collection
A link only: https://github.com/jedeyesniv-art/Tempest-Collection . Nothing is downloaded or installed by the
tile. Like this collection, the Tempest Collection contains no game data apart from the TxK PC beta; players bring
their own files.

Fixes to the Tempest programs are made in the Tempest Collection first and brought over to this one.

### To check
- The year and "by" lines: a link tile has no release year in the catalogue; 2026 is the Tempest Collection's first
  release as its notes date it. Does the owner want these lines on a link tile at all?
- Whether the tile should say which release of the Tempest Collection the programs here match.

### Sources
- src/launcher.cpp (kMore: the title, the line "TEMPEST 1981 TO TEMPEST 4000, REMASTERED FOR PC", the address)
- docs/tempest/README.md (what the Tempest Collection holds; no game data; credits)
- docs/tempest/TEMPEST.md (started 2026-11-08; the collection since 2026-11-13)
- NOTES.md ("The Tempest Collection folded in": 2026-12-14, the arcade game dropped)
- CLAUDE.md ("It's Tempest but not Llamasoft"; where bugs get fixed)

---

<!-- more_minotaur_project.md -->
## Minotaur Project Remastered

- id: more_minotaur_project
- year: 2026
- machines: none (a link to a web page)
- by: the makers of this collection (GitHub: jedeyesniv-art); the games by Jeff Minter and Ivan Zorzin (Llamasoft)

### Summary
A link: the nine Minotaur Project iOS games for Windows, with their own launcher - free on GitHub

### Plaque
Minotaur Project Remastered is where this collection's iPhone and iPad games were first made to run on a PC. It is a
separate, free download with a launcher of its own, in the look of an iPad of the time, and it has things this
collection does not: score tables, achievements, two players side by side.

### About
Minotaur Project Remastered is a Windows package of Llamasoft's nine iOS games of 2011 - 2013: Minotaur Rescue,
Minotron: 2112, Deflex, Goat Up, Caverns of Minos, Gridrunner, Five A Day, Super Ox Wars and Goat Up 2. The games run
from their original app files in a modified touchHLE, with pad controls tuned for each game, a picture beside the 4:3
screen, sound fixes, and a phone as a touchscreen. Its readme says it is "Released with the kind permission of
Llamasoft" and is "an unofficial fan project, not made or supported by Llamasoft".

It was made by the same people as this collection, before it, and first published on GitHub in November 2026. The
Minotaur games here are that work folded in. What stayed behind is its launcher: the score tables for all nine games,
the achievements kept on the machine, and the two-player mode with each player's game in half the screen. It comes
with the games, or as a package to which players add their own app files.

### How to play
None.

### Controls
None.

### Versions
None.

### In this collection
A link on the More Llamasoft shelf. {A} opens the project's page in the web browser:
https://github.com/jedeyesniv-art/MinotaurProjectRemastered

### To check
- The year: first public release 2 November 2026 (docs/minotaur/MINOTAUR.md); version 1.4 on 29 November 2026 was the
  latest when this was written.
- MINOTAUR.md records that its maker did not want the release publicised: is a tile's text about it wanted?
- How its makers should be named here (the GitHub account name is used).

### Sources
- src/launcher.cpp (kMore: the tile's title, line and address)
- docs/minotaur/MINOTAUR.md (the project's own notes: the games, the releases, two-player, scores)
- https://github.com/jedeyesniv-art/MinotaurProjectRemastered (its readme: what it holds, the permission, the
  packages)

---

<!-- more_lightsynth.md -->
## The Lightsynth Collection

- id: more_lightsynth
- year: 2026
- machines: none (a link to a web page)
- by: the makers of this collection (GitHub: jedeyesniv-art); the light synthesisers by Jeff Minter (Llamasoft)

### Summary
A link: Jeff Minter's light synthesisers on the PC, and a lightshow mixed from all of them

### Plaque
Alongside the games, Jeff Minter has spent forty years building light synthesisers: instruments that draw moving
colour to music. The Lightsynth Collection gathers eight of them on the PC, from Psychedelia of 1984 to Neon, each
playing along to whatever music the computer is playing.

### About
The Lightsynth Collection is a free Windows package of Jeff Minter's light synthesisers: Psychedelia (Commodore 64,
1984), Colourspace (Atari 800, 1985), Colourspace ST (1986), Trip-A-Tron (Atari ST, 1988), the Virtual Light Machine
(Atari Jaguar CD, 1995), VLM-2 (Nuon DVD players, 2000), Neon (the Xbox 360's dashboard, 2005) and Neon Rev, taken
from Gridrunner Revolution. Each listens to the sound the PC is playing. Its readme says the synthesisers are "Jeff
Minter's / Llamasoft's, included with permission".

Its extra is the lightshow, which, in the readme's words, "mixes random, autoplaying effects from all eight
lightsynths", cutting between them in time with the music. The project is by the same people as this collection, and
its synthesisers have tiles here too; the link leads to the separate release and its page. A few of its synthesisers
need a file the user supplies.

### How to play
None.

### Controls
None.

### Versions
None.

### In this collection
A link on the More Llamasoft shelf. {A} opens the project's page in the web browser:
https://github.com/jedeyesniv-art/Lightsynth-Collection . The light synthesisers themselves are also in this
collection, each on its own tile.

### To check
- The year of the project's release was not found on its page (2026 is assumed from this project's dates); its readme
  speaks of version 2.0.
- The years as its readme gives them; the readme's heading says 1984 - 2010 and its short description 1984 - 2005, and
  this collection's catalogue dates Neon Rev 2009.
- Which files the user must supply (the readme: Neon, VLM-2 and Neon Rev need one each) - worth saying here?
- "Forty years" in the plaque is 1984 to the present, the writer's sum.

### Sources
- src/launcher.cpp (kMore: the tile's title, line and address)
- CLAUDE.md (the folded-in collections' table: the Lightsynth Collection's programs here)
- https://github.com/jedeyesniv-art/Lightsynth-Collection (its readme: the eight synthesisers, the lightshow, the
  permission)

---

<!-- more_openminotaur.md -->
## OpenMinotaur

- id: more_openminotaur
- year: none found
- machines: none (a link to a web page)
- by: Frogacuda; the games by Jeff Minter and Ivan Zorzin (Llamasoft)

### Summary
A link: Frogacuda's open-source rebuilding of the nine Minotaur Project games in native code

### Plaque
OpenMinotaur, by Frogacuda, takes the other road to keeping the Minotaur Project alive. Rather than running the old
iPhone apps in an emulator, it rebuilds all nine games as new native programs from the original releases, for Windows,
Linux, macOS and Android, published as open source with Jeff Minter's leave.

### About
OpenMinotaur describes itself as a "free, open-source preservation and documentation project supporting the nine
titles released by Llamasoft for iOS and subsequently de-listed": Minotaur Rescue, Minotron: 2112, Deflex, Goat Up,
Caverns of Minos, Gridrunner, Five A Day, Super Ox Wars and Goat Up 2. It is not an emulator. Its readme says the
games were "reconstructed in native C++ from the original iOS releases", on a shared rebuilding of Llamasoft's Neon
engine with each game as a module.

It is the work of Frogacuda, who also made the native Tempest 2000 and Tempest 3000, the Gridrunner++ Enhanced Edition
and the opened-up TxK beta that this collection uses. The readme states that "Jeff Minter has authorized publication
of this project as open source"; the games and their art remain Llamasoft's. It builds for Windows, Linux, macOS and
Android, and at version 1.0 its readme says testing on more machines is still going on. This collection plays the same
nine games the other way, from the original app files.

### How to play
None.

### Controls
None.

### Versions
None.

### In this collection
A link on the More Llamasoft shelf. {A} opens the project's page in the web browser:
https://github.com/Frogacuda/OpenMinotaur

### To check
- The year of its first release was not found on the page.
- The launcher's line says "WINDOWS, ANDROID, ARM"; the readme lists Windows, Linux, macOS and Android (ARM64 by
  default).
- Whether the release includes the games' files or the user supplies them (the readme, as read, speaks of included
  assets and of Llamasoft keeping the copyright).

### Sources
- src/launcher.cpp (kMore: the tile's title, line and address)
- res/credits.txt (Frogacuda's other work in this collection)
- https://github.com/Frogacuda/OpenMinotaur (its readme: what it is, how it was made, the permission, the platforms)
