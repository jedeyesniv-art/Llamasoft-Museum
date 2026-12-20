# Batalyx

- id: batalyx
- year: 1985
- machines: C64
- by: Jeff Minter (Llamasoft)

## Summary
Six games in one against a single clock: switch between them at any moment, each keeping its place

## Plaque
Five small games and a light synthesizer share one screen and one clock. The player may leave any of them for any
other at the press of a key, and each waits where it was left. A game entered early is easy; entered late, hard.
Order is the strategy.

## About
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

## How to play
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

## Controls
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

## Versions
- **C64 (1985), enhanced** - the original program on our own Commodore 64: every sub-game drawn between frames
  (AMC II's horizon, Cippy's corridor, Syncro's spheres and cursor), steadier 8-way sticks where a sub-game wants
  exact directions, Syncro II's cursor in clicks, and its full-screen strobe on a halted sphere turned into a slow
  glow. The long start-up of flashing borders is skipped.
- **C64 (1985), original** - the same version with Enhanced mode switched off in its menu: the game as it was. The
  ring, the pad's buttons and the bug fixes work here too.

## In this collection
- PAL only: on an NTSC machine three of the sub-games overrun the frame and run at half speed.
- Known bugs fixed (unless switched off): a key in Syncro II that restarted it; the RESTORE key crashing the title;
  Iridis Base ignoring a change of sub-game, and the end of the clock, while its messages showed.
- The title and Psychedelia's prompt are rewritten to name the pad's buttons.
- The file is the owner's image; it is byte for byte the copy in Llamasoft's own 1996 emulator set, and comes with
  the manual's text.
- The longer guide to all six parts is docs/howto/batalyx.md.

## To check
- Versions: the "original" lines were corrected after the draft - the tile offers only our own machine's
  version, and "original" is its Enhanced mode switched off (the emulated copy is not on the tile). What stays
  on with Enhanced off (pad buttons, bug fixes) should be confirmed per game.
- Plaque and About count "five games and a light synthesizer"; the manual counts six sub-games. Both are meant.
- "Iridis Alpha takes up the story from there": from the opening of Iridis Alpha's manual (Zzyax-Prime after the
  activation of Iridis Base).
- No review or score is quoted: none was read.
- Whether the game was sold on tape as well as disk (the manual read gives the disk's loading instructions).
- Whether the keyboard alone can play (the joystick is the pad).

## Sources
- reference/batalyx/MANUAL.md (Jeff Minter's manual: the six parts, the clock, the design notes, the quotation)
- docs/howto/batalyx.md (the rules as checked against the code)
- src/catalogue.cpp (year; HowTo "batalyx"), src/games8.cpp (versions, PAL only, BugFixes, EnhancedPatches,
  StickEightWay, BootSkip)
- src/retro8_main.cpp (BxSwitchStep, BxTexts, CurrentScreenPad, SyncroCursor, ReadPad)
- NOTES.md: "Native Batalyx (C64)", "The Retro Gamer 12 coverdisc"
- reference/iridisalpha/OriginalGameManual.md (the story's continuation)
- https://github.com/mwenge/llamaSource ("A compendium of 5 bizarre sub-games")
- https://en.wikipedia.org/wiki/Jeff_Minter (the list of games: C64, 1985; Psychedelia 1984)
