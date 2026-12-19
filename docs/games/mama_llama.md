# Mama Llama

- id: mama_llama
- year: 1985
- machines: C64
- by: Jeff Minter (Llamasoft)

## Summary
A llama and her two young face a hundred waves chosen from a sliding grid, guarded by a flying KillDroid

## Plaque
Part strategy, part shooter: a hundred waves laid out on a ten-by-ten grid, where every wave left alone breeds more
aliens. In the waves the llamas cannot fire; a droid with a will of its own does the fighting. Reviewers and players
of 1985 found it hard to fathom. Here it has been made easier to read.

## About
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

## How to play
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

## Controls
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

## Versions
- **C64 (1985), enhanced** - the original program on our own Commodore 64, with the most additions of any game here:
  the droid on the right stick (analog) while the llamas keep moving on the left; "pick a square" on the grid with a
  readout of each square (planet, gravity, aliens, what a move would cost); the time and penalties left shown in
  figures; hints for each wave; the landscape, enemies and jumps drawn smoothly.
- **C64 (1985), original** - the same version with Enhanced mode switched off in its menu: the game as it was. The
  pad's buttons for the game's keys, the real pause and the music switch work here too.

## In this collection
- PAL only.
- Bug fixes (every version, unless switched off): a race at start-up that turned the title and map purple with stray
  sprites - on a real machine it almost never happened; here it happened every time - and two key lines on the map
  that offered moves the game refuses.
- The map's key lines are rewritten to name the pad's buttons ("X OR F1 ENTER CURRENT LEVEL").
- The enhanced version's additions can each be switched off: KillDroid (analog / twin-stick / original) and "Map:
  pick a square" in the ENHANCED menu, or Enhanced mode as a whole.
- The longer guide, with the grid's rules in full, is docs/howto/mama_llama.md.

## To check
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

## Sources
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
