# Blitzkrieg

- id: blitzkrieg
- year: 1982
- machines: VIC-20
- by: Jeff Minter (Llamasoft)

## Summary
A one-button bomber game: flatten the city below before your descending plane flies into it

## Plaque
Blitzkrieg is Llamasoft's version of the bomber game every early home computer had. A Vulcan bomber crosses the
screen, a little lower on each pass, and one key drops a bomb on the towers below. It went on sale under three
names; the tape kept here spells its title "Blitzkreig".

## About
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

## How to play
- Answer the two questions: degree of difficulty (1 - 5) and entry level (1 - 5).
- The bomber flies by itself and drops a row on each pass. Press to release a bomb; you cannot drop another until it
  has landed.
- Aim for the tallest buildings first: they are the ones you will hit.
- Flatten everything and the plane lands; the next wave's city is taller.
- Hit a building and the game is over.

## Controls
- {A} / {B} / {X}: drop a bomb
- {START}: play again after a game (the game's Return key)
- {BACK}: our menu (the game pauses)
- The two questions: {LS} / d-pad up and down pick a number from 1 to 5, {A} enters it
- Title: {A} skips the wait (Enhanced)
- Game over: {A} plays again, {Y} shows the rules
- Keyboard: the VIC-20's own keys - any key drops a bomb (the game says Space), 1 - 5 answer the questions, Return
  plays again, R shows the rules; Esc opens our menu, F11 is full screen

## Versions
- **VIC-20 (1982), enhanced** - the game's own BASIC program on our VIC-20. The bomber and the bomb glide between
  cells and every pass takes the same time; in the original the plane hitches while a bomb falls.
- **VIC-20 (1982), original** - the same version with Enhanced mode switched off in its menu. An emulated copy
  (VICE) is kept as the reference and is not offered on the tile.

## In this collection
- The file comes from the owner's download of a plain three-part tape: a loader with the title, the character set,
  and the game. Played from the tape, the game takes about four minutes to load, so both versions start from the
  game taken off the tape as one program (tools/blitzkrieg_extract.py); the tape itself is kept beside it.
- A fix for everyone (setting bug_fixes): the crash shakes the screen with values meant for a British (PAL) VIC-20.
  On the NTSC machine the collection uses by default the picture dropped 13 lines and stayed there. It now shakes
  about its own place.
- The pad's number picker for the two questions is ours: the game waits for a typed digit and shows nothing until
  it gets one.
- Its cover in the launcher is a picture of play, since its title is a page of text.

## To check
- The order and reason of the names (Bomb Buenos Aires, Blitzkrieg, Bomber, City Bomb): the catalogue cites Spectrum
  Computing's entry 972, which refused to be read for this draft. No source was found for why it was renamed.
- Wikipedia also gives "Aggressor" as a name for this game and an Atari ST version of 1988; another page of the
  same article gives Aggressor as the US name of Andes Attack. Not resolved.
- The spelling: the tape says BLITZKREIG; the launcher and this file use Blitzkrieg.
- Where the owner's download came from (NOTES.md says only "the owner's download of 2026-12-13").
- Keyboard: the keys listed are the VIC-20 game's own (retro8 passes the PC keyboard to the machine).

## Sources
- src/catalogue.cpp (1982: "its tape: (C) JEFF MINTER 1982"; "ONCE BOMB BUENOS AIRES"; City Bomb on the Spectrum)
- src/games8.cpp (the tape and the extracted program; NtscBugFixes; SceneSkipLines; the pass clock at line 200)
- src/retro8_main.cpp (CurrentScreenPad "blitzkrieg", PickDigit, StartKey)
- disasm/blitzkrieg_vic20.bas (the game's listing: the title's text, the two questions)
- NOTES.md ("Three tiles merged, three games added", "Blitzkrieg (VIC-20): blitz20_view", "The owner's downloads of
  2026-12-13", "The catalogue": The Jeff Minter Story's list as IGN gives it, with "Bomber")
- https://en.wikipedia.org/wiki/Jeff_Minter (Bomb Buenos Aires and its other names; City Bomber on the Spectrum)
- https://en.wikipedia.org/wiki/Llamasoft:_The_Jeff_Minter_Story (City Bomb among its Spectrum games)
