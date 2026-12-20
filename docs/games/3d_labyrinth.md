# 3D Labyrinth

- id: 3d_labyrinth
- year: 1982
- machines: VIC-20
- by: Jeff Minter (Llamasoft)

## Summary
A first-person maze for the VIC-20: find the exit as fast as you can, with a map that costs time

## Plaque
3D Labyrinth draws a maze from the inside, corridor by corridor, in the VIC-20's own characters. There is nothing to
shoot and nothing chasing you: the only aim is to walk out, and the clock records how long it took. It is among the
earliest programs to carry the Llamasoft llama.

## About
3D Labyrinth is a maze seen from where you stand. The screen shows the corridor ahead with its side openings and far
wall, and a line of text says which way you are facing. Each key press moves a step or turns, and the view is drawn
again. The program calls itself "a simple 'DDD' maze game": "your only objective is to exit as fast as possible".
When you walk out, the clock stops and the time is shown.

There are eighteen numbered mazes, each always the same, and a random one for those who ask for none. A map can be
called up at any time, but, as the instructions say, "maps take up time": the clock runs while it is drawn. The walls
carry the odd piece of graffiti.

The game is written in BASIC for a VIC-20 with an 8K expansion and is signed "(C) JEFF MINTER"; the Llamasoft llama
is on the screen while the maze is made. Wikipedia dates it to 1982. It has no sound.

## How to play
- Choose a maze number from 1 to 18, or none for a random maze.
- Walk forward, turn, and look for the way out. The text line tells you which way you face.
- The exit is marked "EXIT!". Walk through it: the clock stops and your time is shown.
- The map shows the maze and where you are. Use it when lost, and remember the clock is running.

## Controls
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

## Versions
- **VIC-20 (1982), enhanced** - the game's own BASIC program on our VIC-20. Each view appears at once: the original
  takes about three seconds to draw every step and turn. The game's clock stands still while a view is made, so the
  time at the exit counts only the player's own time. The map keeps its delay, as the game intends.
- **VIC-20 (1982), original** - the same version with Enhanced mode switched off in its menu: every view drawn line
  by line, as it was. An emulated copy (VICE) is kept as the reference and is not offered on the tile.

## In this collection
- The file is Llamasoft's own emulator image of 1996, taken from the coverdisc of Retro Gamer issue 12 (2004).
- The game reads the keyboard only; the pad's directions, map button and maze number picker are ours.
- Its cover in the launcher is the llama over "GENERATING MAZE..", since its title screen is a page of text.

## To check
- The year: 1982 is Wikipedia's (its list of maze video games and Jeff Minter's games list); the program itself
  gives no year.
- "Llamasoft: The Jeff Minter Story" includes a ZX81 game called "3D 3D" and lists it first of all. Whether 3D
  Labyrinth is that game rewritten for the VIC-20 is not confirmed.
- Whether left / right turn on the spot or step sideways: the game says only "LEFT, RGHT"; not tried here.
- "About three seconds" is from our measurement (210 frames to draw a step, 166 a turn); the frame rate it was
  measured at should be confirmed.
- Keyboard: the keys listed are the VIC-20 game's own (retro8 passes the PC keyboard to the machine).

## Sources
- src/catalogue.cpp (1982: "Wikipedia, List of maze video games"; The Jeff Minter Story lists "3D" first)
- src/games8.cpp (the file; "(C) JEFF MINTER", the llama while it builds a maze)
- src/retro8_main.cpp (CurrentScreenPad "3d_labyrinth", PickNumbers, StartKey, SetFreeLines)
- disasm/3d_labyrinth_vic20.bas (the game's listing: its instructions, quoted above)
- NOTES.md ("The coverdisc's early games, native": the drawing times, the clock; "Master volume": no sound)
- https://en.wikipedia.org/wiki/Jeff_Minter (3D Labyrinth, VIC-20, 1982)
- https://en.wikipedia.org/wiki/Llamasoft:_The_Jeff_Minter_Story (3D 3D on the ZX81)
