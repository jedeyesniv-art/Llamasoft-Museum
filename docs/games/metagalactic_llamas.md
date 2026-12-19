# Metagalactic Llamas Battle at the Edge of Time

- id: metagalactic_llamas
- year: 1983
- machines: VIC-20, C64
- by: Jeff Minter (Llamasoft); C64 version by Aaron Liddiment and Jeff Minter

## Summary
A llama defends its outpost from descending spiders with shots that bounce off the walls

## Plaque
A fast single-screen shooter written for the unexpanded VIC-20, with a Commodore 64 version the year after. A lone
llama guards an outpost against spiders coming down on threads. Its shots rebound from the screen's edges and from
a barrier the player moves, so every shot is a matter of angles.

## About
Metagalactic Llamas Battle at the Edge of Time - Meta-Llamas for short - puts a llama on the floor of an outpost
under attack by cyborg spiders. The spiders come down on threads from the top of the screen. One that reaches the
bottom, or has its thread shot through, becomes a weeviloid and runs along the floor at the llama.

What sets the game apart is its shot. The llama's laser spit bounces off the edges of the screen, and off a
horizontal force field which the player raises and lowers. Moving the field changes where the shot comes back down,
so spiders can be picked off early and high. The llama cannot shoot itself.

The VIC-20 game fits in the machine's bare 3.5K with no memory expansion; mwenge, who disassembled it, calls it
"an extremely compact game". The Commodore 64 version is a port of that code: it even writes its sound to the
VIC-20's sound registers, and a small routine turns them into C64 sound.

## How to play
- Shoot every spider before it reaches the floor. Each level has a set number to clear.
- Your shots bounce. Raise or lower the force field to change the angle they come back at.
- A spider that lands, or whose thread is cut, turns into a weeviloid that chases you along the floor. One is
  manageable; two are trouble.
- The title screen sets the starting level: later levels send the spiders faster and several at a time.

## Controls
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

## Versions
- **VIC-20 (1983), enhanced** - the original program on our own VIC-20: the llama, the field, the shots and the
  spiders glide between cells, and the pace is even (the original runs about two and a half times faster on a quiet
  screen than a busy one).
- **VIC-20 (1983), original** - the same version with Enhanced mode switched off in its menu: the game as it was.
- **C64 (1984), enhanced** - the C64 version on our own Commodore 64: sprites glide, the title's scrolling text moves
  a pixel a frame, even pace.
- **C64 (1984), original** - the same version with Enhanced mode switched off in its menu: the game as it was.

## In this collection
- The VIC-20 program (3586 bytes, for an unexpanded machine) is the same file as the one in mwenge's disassembly
  and in Llamasoft's own 1996 emulator set.
- The C64 program comes from a GameBase archive entry marked uncracked, with no trainers; it is also the one in
  Llamasoft's 1996 set.
- Each version has its own cover in the launcher.
- The title screens and the C64's high-score entry are rewritten to name the pad's buttons.
- Not included: the ZX Spectrum and Atari 8-bit versions, which were conversions by others.

## To check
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

## Sources
- src/catalogue.cpp (years, sources), src/games8.cpp (versions, files, pace), src/launcher.cpp (the tile)
- src/retro8_main.cpp (StartKey, CurrentScreenPad, MllNameStick: the controls)
- NOTES.md: "New C64 images", "Native Metagalactic Llamas (C64)", "The owner's downloads of 2026-12-13", "Native
  versions of the 2026-12-13 games", "The Retro Gamer 12 coverdisc"
- https://everygamegoing.com/larticle/gameplay-vic20-metagalactic-llamas-battle-at-the-edge-of-time/4345
  (Personal Computer News 55, 31 March 1984: how it plays)
- https://github.com/mwenge/llamaSource ("An extremely compact game")
- https://en.wikipedia.org/wiki/Jeff_Minter (the list of games: VIC-20 1983, C64 1984, "Meta-Llamas")
