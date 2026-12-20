# Llamazap

- id: llamazap
- year: 1993
- machines: Atari Falcon030
- by: Jeff Minter (Llamasoft); published by Atari

## Summary
Minter's Falcon030 shooter: 25 stages, three ships, power-ups bought with tokens in mid-fight

## Plaque
Llamazap is Jeff Minter's shooter for the Atari Falcon030, published by Atari in 1993. Its 25 stages change style
as they go, with Llamatron and Gridrunner among them. It needed a Falcon and a Jaguar-style joypad, whose number
keys bought the power-ups, so few people have ever played it.

## About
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

## How to play
- Pick a ship: Phoenix, Falcon or Condor (the Condor is the easy one). You can change later for a token.
- Fly left and right over the planet and shoot the invaders. Hold fire to keep facing one way while you move.
- Collect the square tokens that enemies drop. Camel tokens are money; S tokens fire your special weapon free.
- Hold the power-up button: the game stops and shows what your tokens will buy. A power-up costs as many tokens as
  its number, from 1 to 9. Insurance (9) keeps your weapons when you lose a life.
- Watch the shield gauge at the lower left; Restore Shield (7) refills it.
- You start with five lives. Extra lives come only from saving twelve tokens - and not during a Transition Level,
  so save lives up for every fifth stage. Its controls are shown before it begins.
- The start menu's Test-Fly lets you try every ship and weapon in peace.

## Controls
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

## Versions
- **Atari Falcon030 (1993)** - the original program (LLAMAZAP.PRG) on a built-in Falcon030, complete on any pad,
  with the remaster: 50 frames a second (the original drew 25), smooth motion, run-ahead.

## In this collection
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

## To check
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

## Sources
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
