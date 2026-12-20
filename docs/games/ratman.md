# Ratman

- id: ratman
- year: 1982
- machines: VIC-20
- by: Jeff Minter (Llamasoft)

## Summary
Hammer the falling rats before they drop through the hole in the floor and come back as devils

## Plaque
Ratman is one of Llamasoft's first VIC-20 games, from 1982. A man with a hammer walks a floor while rats fall from
above; any rat that drops through the moving hole in the floor returns as a devil with a spear. Its title screen
calls it "a freaked out game". Jeff Minter has not been kind about it since.

## About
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

## How to play
- Walk under a rat that has landed and hammer it. The game advises letting rats reach the ground first: one destroyed
  in the air may score nothing.
- Avoid rats as they come down, and the arrows.
- The hole in the floor moves when you do. Keep rats from falling through it: each one that does becomes a devil.
- Keep the middle of the floor free of devils, and watch for spears from below.
- If the Ratman walks into a rat he cannot move until he hammers it.
- You have three lives.

## Controls
- {LS} / d-pad left, right: walk
- {A}: hammer (also {B}, {X}, {RB}, {RT} unless changed in the menu)
- {START}: start playing (the game's P key)
- {BACK}: our menu (the game pauses)
- Title: {A} starts, {X} shows the instructions; {A} turns each page
- Keyboard: the VIC-20's own keys - "," and "." walk left and right, Shift hammers, P plays, I the instructions (its
  pages ask for N, I, N, then P); Esc opens our menu, F11 is full screen

## Versions
- **VIC-20 (1982), enhanced** - the game's own program on our VIC-20; the Ratman glides between the steps the
  BASIC makes. The rats are drawn as the game draws them.
- **VIC-20 (1982), original** - the same version with Enhanced mode switched off in its menu. An emulated copy
  (VICE) is kept as the reference and is not offered on the tile.

## In this collection
- The file is Llamasoft's own emulator image of 1996, taken from the coverdisc of Retro Gamer issue 12 (2004).
- A fix for everyone (setting bug_fixes): the game places its screen for a British (PAL) VIC-20. On the NTSC machine
  the collection uses by default, its title sat 26 lines low and the floor and rats ran off the bottom of the
  picture. The screen is put where an NTSC machine can show it.
- The picture is boxed so that play's 28 rows and the title's 23 both fit.

## To check
- Jeff Minter's own words on Ratman: an interview in "Halcyon Days" has him naming Ratman and Rox 64 among games he
  is embarrassed by; the exact wording was not read at first hand and is not quoted here.
- The Nintendo Life quotation is taken from Wikipedia's article, not from the review itself.
- Wikipedia and The Jeff Minter Story spell it "Rat Man" / "Ratman"; the game's own title screen was not checked for
  the spacing (the launcher uses RATMAN).
- Keyboard: the keys listed are the VIC-20 game's own (retro8 passes the PC keyboard to the machine).

## Sources
- src/catalogue.cpp (1982: "its own title: (C) JEFF MINTER 1982")
- src/games8.cpp (the file; NtscBugFixes; FillBox)
- src/retro8_main.cpp (CurrentScreenPad "ratman", StartKey, InstallControls: the fire buttons)
- disasm/ratman_vic20.bas (the game's listing: its instructions and messages, quoted above)
- NOTES.md ("The coverdisc's early games, native")
- https://en.wikipedia.org/wiki/Jeff_Minter (Rat Man, VIC-20, 1982)
- https://en.wikipedia.org/wiki/Llamasoft:_The_Jeff_Minter_Story (the game's inclusion; the Nintendo Life remark)
- https://dadgum.com/halcyon/BOOK/MINTER.HTM (Halcyon Days: interview with Jeff Minter)
