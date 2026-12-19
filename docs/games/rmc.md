# Revenge of the Mutant Camels

- id: rmc
- year: 1984
- machines: C64
- by: Jeff Minter (Llamasoft)

## Summary
The camel fights back: a side-scrolling shooter through 42 waves of telephone boxes, sheep and worse

## Plaque
In Attack of the Mutant Camels the player shot the camels. Here the player is the camel, walking across a scrolling
landscape through 42 waves of unlikely enemies - telephone boxes, exploding sheep, skiing kangaroos. Written in
about two months in 1984, it turned the earlier game on its head.

## About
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

## How to play
- Walk the camel across the landscape and shoot what comes at it. The status line counts down the distance to the
  next zone ("NEXT ZONE .. KM").
- Each zone has its own kind of enemy with its own way of moving: learn each one.
- The second status line, "NEUTRONIUM STATUS", is the camel's protection. When it is gone, so is the camel.
- There are 42 waves in all.

## Controls
- {LS} / d-pad: walk left / right, jump
- {A} (also {B}, {X}, {RB}, {RT}): fire
- {START}: the F1 key
- {BACK}: our menu (the game pauses)
- Keyboard: the Commodore 64's own keys reach the game; Esc opens our menu, F11 switches full screen

## Versions
- **C64 (1984), enhanced** - the original program on our own Commodore 64: the camel, the enemies and the skyline
  glide between the game's steps (most things in the original move every other frame), and the pace is even.
- **C64 (1984), original** - the same version with Enhanced mode switched off in its menu: the game as it was.

## In this collection
- PAL only: on an NTSC machine the game's display routine never draws the landscape, the camel or the sprites.
- The file is the owner's image "RevOTMC" (38916 bytes), the program mwenge's disassembly is made from.
- The Atari ST version of 1991 is a separate tile (Revenge of the Mutant Camels, Atari STE / TT).
- Not included: the Atari 8-bit conversion by S. A. Riding, the Amiga and PC versions.

## To check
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

## Sources
- src/catalogue.cpp (year, series), src/games8.cpp (versions, PAL only, pace), src/launcher.cpp (the tile)
- src/retro8_main.cpp (ReadPad, StartKey: the controls)
- reference/revengeofthemutantcamels/src/revengecamels.asm (the status lines' text)
- NOTES.md: "Native Revenge of the Mutant Camels (C64)", "Revenge of the Mutant Camels: sprites glide", "The Retro
  Gamer 12 coverdisc"
- https://en.wikipedia.org/wiki/Revenge_of_the_Mutant_Camels (the game, its waves, its writing, later versions)
