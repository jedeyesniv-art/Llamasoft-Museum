# Batalyx (C64, 1985) - how to play

Six games in one, and you switch between them whenever you like. From Jeff Minter's manual (reference/batalyx/MANUAL.md,
local only), checked against the game's code (reference/batalyx: mwenge's disassembly) and scripted runs. Controls are
given as pad / keyboard; both work in the emulated and native versions.

## The idea

One game timer (the long rainbow line above the score) runs down while you play any of the six sub-games. When it's
gone, the game is over. Each sub-game has a **completion icon** to earn; go for the icons, the score, or both.

The timer is also the difficulty: **a sub-game you enter while the timer is still full is set to easy**, and the later
you first enter it, the harder it is. So do the ones you find hardest first. Each sub-game remembers where you were when
you come back to it.

## Controls everywhere

| Pad | Key | Does |
|---|---|---|
| hold RB, point, let go | 1-6 | switch sub-game: RB pauses and shows a ring of the six names |
| LB | - | the next sub-game |
| A | fire | fire |
| our menu (quit) | F7 | end the game (the high score still counts) |

**The title screen:** X (F1) sets the level, which is the length of the game: level 1 lasts over an hour, level 5
about five minutes. Y (F3) turns the strobe effects on or off. Pick a sub-game with RB / LB (keys 1-6) to start.

## 1: Hallucin-O-Bomblets

You fire by leaning the stick the way you want to shoot, and every shot pushes your droid the other way. So you
steer by firing away from where you want to go, while trying to hit the aliens. Each alien shot adds a square to the
tally at the bottom; **flying into one takes squares off**, so think "bullets, not ship". A full tally gives a bonus and
half the icon: do it twice. The stick here is a steady 8-way one that favours straight lines: within about 25 degrees
of horizontal or vertical it fires straight, so a diagonal takes a clear lean toward the corner.

## 2: AMC II

Attack of the Mutant Camels again. Shoot the dromedroids; the colour of each camel on the scanner shows its strength.
Their bullets and their bodies drain your shields; you can slip under a camel's legs by flying low. A camel that
reaches the right of the scanner is "taken up", and an extra one joins the herd.

Clearing the camels doesn't end the level: you **warp** out. Hold the stick the way you're flying: your speed builds
one step every few frames, and at top speed you warp (about 8 seconds from a standstill). Let go and the speed falls
back; **a hit halves it**, so a warp is hard to reach while camels are about. A warp after clearing every camel gives
a quarter of the icon: four cleared levels make the whole icon. You can warp at any time, but without clearing you
get no quarter. Run out of shields and you drop a level. The camels walk as a convoy, so on the scanner they sit close together: that's the game, not a fault.

## 3: Iridis Base

You ride a camel towards the pyramid and wake it up by answering prompts as fast as you can.

- **The 3 x 3 grid** (the Vector Indicator): the eight outer boxes are the eight stick directions, the middle is fire.
  One outer box lights at each step: **push that direction**. If the middle box is lit too, **press fire with it**.
- The game wants the exact match: the right direction (diagonals exact), with fire only when the middle is lit.
  Holding fire when it's dark doesn't count. In this sub-game the stick is a steady 8-way joystick: a firm push holds
  its direction, with generous diagonals. The d-pad works too.
- The middle box lights when the lead sphere of your trail has flown out and come back: fire sends it out again. The
  manual's tip: watch the trail, and when it swings close to you, the next answer needs fire.
- **RESPONSE MODE** is your grade for the step you just answered: **I** is instant, then H, G ... B, A, **@** the
  slowest that still counts. "A" or "B" means you were nearly too slow. Slower than @ and you lose a **phosphene**.
- The **phosphenes** are the six spheres trailing behind the lead one. Lose all six and the sequence starts again
  ("PHOSPHENES LOST, SEQUENCE FAILED").
- A sequence is 100 steps. Each phosphene you still have at the end lights one layer of the pyramid; a perfect run
  pays 106,000. Light the whole pyramid for the icon.
- Some runs of steps are stored patterns rather than random. Answer a change of direction in one of them almost before
  it shows and the game counts it as anticipation: **PSIONIXX**, 10,000 points each. Learn the patterns.

## 4: Cippy on the Run

Cippy runs along a grey corridor, painting rainbow bands wherever he walks: paint all the walls. Left / right runs,
up / down jumps between the floor and ceiling, fire jumps on the surface you're on. His bullets flow all the time and
follow your movement.

The hostile spheres can't hurt Cippy, but where they hit the wall they change its colour, and walking on a changed
panel does something strange: turns him upside down, makes him jump, teleports him or changes his gravity. Shoot the
spheres before they claim too much. **Avoid the black holes with red bits in.** A finished corridor is a quarter of
the icon, and every two corridors there's a bonus run with no spheres.

## 5: Syncro II

Spheres drift over an 8 x 5 grid of coloured squares. **Make every sphere stop dead at the same time.**

- **The cursor** (the flashing grey brackets): push to move it one square; hold to keep stepping.
- **Spinning:** hold fire and push. Each push adds one step of spin that way (or takes one off the opposite way), up
  to 3 on each axis. The square's pattern scrolls in its spin's direction, faster the more spin it has.
- **The colours are groups.** There are eight spins, one per colour: spin one red square and every red square spins.
- **A square is a conveyor belt.** Each sphere has its own drift: 1 or 3 on each axis, so always at an angle. While
  it's over a square, it moves at its drift plus that colour's spin. Over a gap it keeps the speed it had. A bounce off
  an edge reverses its drift.
- **To halt a sphere,** give a colour in its path the exact opposite of its drift. A sphere drifting 3 right and 1 up
  needs 3 left and 1 down; one at 45 degrees needs just 1 and 1. Read the drift by watching it cross a colour you
  haven't touched.
- A halted sphere turns dark grey. It stays put about 35 seconds, then sets off with a new random drift.
- **Once a colour has halted a sphere, leave it alone**: the sphere is sitting on it, and changing it sets the sphere
  moving again. Every belt also pushes every other sphere that crosses it, so give different drifts different colours.
- All spheres halted at once: a bonus and the next level. Eight levels make the icon. Later levels have invisible
  squares; they work the same (a sphere changing speed over "nothing" shows you one).
- **The music is yours.** Three notes play all the time: the bottom one goes up or down a semitone with each fire+up or
  fire+down push, the second follows the cursor's column, the third its row. Moving the cursor plays chord changes.

When you halt a sphere the original flashes the whole screen. In our smooth look that's a slow, gentle glow instead;
the "original" look keeps the strobe.

## 6: Psychedelia

The pause: the timer stops while you're here, so drop in to get your head together. A small Psychedelia to play with:
the stick paints, X (S) changes the symmetry, Y (C) the cursor speed, B (F1) the colour.

## When you've got them all

There's no ending: with all five icons the game simply carries on until the timer runs out (or F7). The reward is the
title screen's high score for the level, which keeps the icon strip as it was alongside the number - but only when the
score is a new best for that level.

## Jeff's advice

> It's best to tackle those stages you find most difficult, early on in the game. The stages you're most skillful at
> can be tackled later on when the main timer is a bit closer to running out.

There's also a secret message in the game, which he hoped people would find "without resorting to hacking".
