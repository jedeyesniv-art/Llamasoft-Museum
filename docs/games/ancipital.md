# Ancipital

- id: ancipital
- year: 1984
- machines: C64
- by: Jeff Minter (Llamasoft)

## Summary
A goat-like creature walks on all four walls of a hundred rooms, each with its own way out

## Plaque
A hundred rooms, and in every one of them any wall can be the floor. The Ancipital - Jeff Minter's two-legged,
goat-like creature - drops from wall to wall, shooting what lives in each room until its doors open. The creature
outlived the game: it returns as Cippy in Batalyx the year after.

## About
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

## How to play
- You stand on a wall. Push the stick away from it to drop to the opposite wall.
- While falling, hold fire and push to choose the wall you will land on.
- Fire shoots; the stick aims the shot.
- Clear the room in the way it asks, then land on an open door to go through it. The compass and the small map at
  the top show the doors and where you are among the hundred rooms.
- "T:" is the room's timer. When it reaches zero the doors open anyway.
- Landing on a wall is safe; running into one any other way costs a life. You have nine.
- Stuck? The hint ({X}) pauses the game and shows a line of advice for the room.

## Controls
- {LS} / d-pad: walk along the wall; push away from it to fall to the opposite wall
- {A} (also {B}, {RB}, {RT}): fire (hold for repeat); with the stick, aims - and in mid-air chooses the wall
- {X}: the room's hint (again to carry on)
- {LB}: the music on / off
- On the title: {A} starts, {X} difficulty EASY / HARD, {Y} the strobe effects on / off
- {BACK}: our menu (the game pauses); its Music switch turns the tune off too
- Keyboard: H hint, D music, B opens the room's unlocked doors and then costs a life, the left-arrow key gives up
  the game; on the title F3 difficulty, F1 strobe; Esc opens our menu, F11 switches full screen

## Versions
- **C64 (1984), enhanced** - the original program on our own Commodore 64: the walk is even (the original moves 0, 1
  or 2 steps a frame), enemies and falls are drawn between frames, and the pace is even.
- **C64 (1984), original** - the same version with Enhanced mode switched off in its menu: the game as it was.

## In this collection
- The file is the single program from mwenge's disassembly project. The other copies known, the one in Llamasoft's
  1996 emulator set among them, are on a compilation disk with other publishers' games, so they are not used.
- The zoomed picture keeps a margin of 8 pixels all round: the game draws its score on the screen's very first line,
  and the CRT effect's curved corners cut into it.
- The tune can be switched off from our menu; the sound effects stay.
- The game's tune is seeded from bytes of the Commodore 64's own ROM, so our machine carries the stock ROM.

## To check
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

## Sources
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
