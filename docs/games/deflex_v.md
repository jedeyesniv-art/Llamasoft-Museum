# Deflex V

- id: deflex_v
- year: 1981
- machines: VIC-20
- by: Jeff Minter

## Summary
The first Deflex: steer a bouncing ball onto fifteen targets with slanted bats, against the clock

## Plaque
Deflex V is the oldest game in the collection: a BASIC program for the unexpanded VIC-20, signed "(C) Jeff Minter
1981". A ball crosses the screen and the player drops slanted bats in its path to turn it towards fifteen targets,
one after another, as fast as possible. Minter came back to the idea for thirty years.

## About
Deflex V is a puzzle of angles played against a clock. A ball travels in a straight line across a walled field. The
player cannot steer it; the only thing to do is to place a slanted bat where the ball is, which turns it through a
right angle. Fifteen targets, numbered 1 to F, appear one at a time. The game is over when the last is hit, and the
score is the time taken. The ten best times are kept in a table for as long as the program runs.

The program is written entirely in BASIC and fits an unexpanded VIC-20. Its own text dates it: "(C) JEFF MINTER
1981", the year before Llamasoft's first releases. Wikipedia records that Minter wrote a Deflex for the Commodore PET
in 1979, so the VIC-20 game is a later telling of an idea he already had.

The idea stayed with him. Superdeflex followed on the ZX Spectrum in 1982 and Turboflex on the Atari 8-bit; Deflex
returned on the Pocket PC and PC in 2002 and on iOS in 2011. All of those but Turboflex are in this collection.

## How to play
- The ball never stops. Put a bat under it to turn it: one bat sends it one way, the other bat the other way.
- A bat stays on the field, and it flips to the opposite slant each time the ball hits it. Old bats will turn the
  ball again later, so every bat you place makes the field harder to read.
- Hit the numbered target. The next one appears somewhere else. Fifteen targets end the game; your time is your score.
- Place too many bats (more than twenty) and the game stops you with "EXCESS BAT MISERY!" and a time penalty, then
  clears the field.
- Before play the game asks two things: the skill level (1 = expert, 20 = easy: the ball is slower at higher
  numbers) and whether the targets should move.

## Controls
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

## Versions
- **VIC-20 (1981), enhanced** - the game's own BASIC program on our VIC-20. The ball glides between cells and every
  step takes the same time (the original hitched whenever a moving target moved); a step across the screen takes
  as long on the screen as a step up or down; the bat each side's buttons place is shown beside the picture.
  Game speed can be lowered to 50 % in the menu.
- **VIC-20 (1981), original** - the same version with Enhanced mode switched off in its menu: the game as it was.
  An emulated copy (VICE) is kept as the reference and is not offered on the tile.

## In this collection
- The file is Llamasoft's own emulator image of 1996, taken from the coverdisc of Retro Gamer issue 12 (2004).
- The pad's questions are ours: the game itself waits for typed numbers and letters. The "(Y/N)" of the moving
  targets question is shown as "(A/B)".
- A Colours setting in the menu (Picture) swaps the game's white field for black.
- PAL / NTSC: the VIC-20 versions run as NTSC machines by default (the collection's rule: whichever is slower).

## To check
- The "V" of the title: nothing found on what it stands for (VIC, or a fifth version).
- The exact relation to the 1979 PET Deflex (Wikipedia mentions it; no copy seen here).
- Which bat is which in words: the left-hand buttons type the game's N key, which places a "/" under the ball; the
  ball flips it at once, so what stays on the screen is a "\". The text above says only "left-hand" / "right-hand".
- Keyboard: retro8 passes the PC keyboard to the machine, so the keys listed are the VIC-20 game's own. The README
  asks for "our keyboard"; there is no separate keyboard mapping in the code.

## Sources
- src/catalogue.cpp (1981: "its own text: (C) JEFF MINTER 1981"; "THE FIRST DEFLEX"; the later Deflex games' dates)
- src/games8.cpp (the file, the pass clock at line 200, PadTexts "(A/B)")
- src/retro8_main.cpp (CurrentScreenPad "deflex_v", PickNumbers, DeflexHelpers, StartKey, the Colours setting)
- disasm/deflex_v_vic20.bas (the game's listing: its instructions, the 15 targets, the bat penalty, the score table)
- NOTES.md ("The Retro Gamer 12 coverdisc", "The coverdisc's early games, native")
- https://en.wikipedia.org/wiki/Jeff_Minter (Deflex on the PET in 1979; Super Deflex 1982; Turboflex 1982)
