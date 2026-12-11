# Mama Llama (C64, 1985) - how to play

Jeff Minter's most baffling game. From the original instruction book (C64/mamallama-manual.pdf, local only: a scan from
gamesdatabase.org), checked against the game's code and scripted runs. Controls are given as pad / keyboard; both work
in the emulated and native versions.

## The idea

Your three llamas - Mama and two babies - fight their way through a hundred waves of aliens. The waves sit on a
10 x 10 **strategy grid**. You pick a wave there, warp down to its planet and fight it, then warp back to pick the next.
While you're down on a planet, every wave you haven't beaten **breeds** - so be quick.

## The title screen

| Pad | Key | Does |
|---|---|---|
| A | fire | start |
| X | Space | next play mode |
| stick / d-pad | - | move the arrow between the six settings |
| RB / LB | W / S / G / R / A / N | the setting up / down (the keys only step up, wrapping round) |

There are **five play modes**, each with its own animal icon (bottom left), its own settings and its own high score.
Settings go from 1 (hardest) to 9 (easiest), and a mode remembers its own.

- **WARPTIME** - how long you get on the grid each time you come back to it: about 19 seconds at 1, 28 at 2, 37 at 3, 1¼ minutes at 4, up to about 7½ minutes at 9.
- **SHIELDS** - how much damage a hit does, and how much energy running costs. 2-4 is normal play; 9 super easy.
- **GEN RATE** - how fast the aliens breed. Low: the grid fills up and the game is short. High: a long game.
- **REGEN** - how much sit-down time ("downtime") each wave gives you to get your strength back.
- **ABORTS** - how many emergency exits from a wave you get.
- **NOGOES** (1-7) - how many grid mistakes (penalties) you may make **each time you come back to the grid** - the count starts afresh every visit: at 1 the first one ends the game.

**A gentle first game** (the book's advice): press X / Space until the **goat** shows, then set SHIELDS 9 and
GEN RATE 9.

## The strategy grid

**The active square** is the flashing one at the bottom right. Everything happens there: the wave in it is the one you
enter, and the devices go on it.

**The cursor** is two white arrows at the grid's edges: one picks a **row**, the other a **column**.

| Pad | Key | Does |
|---|---|---|
| stick / d-pad | joystick | move the arrows |
| A + direction | fire + joystick | **rotate** the chosen row or column by one square |
| X or Start | F1 | enter the wave in the active square |
| Y | F3 | plant / pick up a **retroGenesis** device in the active square |
| B | F5 | plant / pick up an **antiGenesis** device in the active square |

**Our native version** (Enhanced, "Map: pick a square"): the **d-pad** moves a white box from the active square to any square, leaving a trail of dots; **A** slides the grid to bring that square home along your trail, backwards. The game's own penalty rules apply to every slide: a trail across a No Go on the bottom row or the right-hand column drags it through the active square and costs one. Coming back from a wave, the finished No Go is slid out of the active square for you (the free move). Right of the grid, under DANGER, a readout tells you the highlighted square's planet, its gravity, how many aliens it holds (it becomes a No Go at 57), and what pressing A would cost in penalties.

With the arrows and rotations you can dial any square into the active square. Shuffle it about a bit first to see how
it works.

**Reading a square:**
- **Its picture is the planet** you'll land on:

  | Picture | Planet |
  |---|---|
  | little llama | Inca City, Earth |
  | little camel | Ancient Egyptian City, Earth |
  | rocket | Lunar Colony - low gravity |
  | music note | Rock City, Led Zepp IV - HEAVY gravity |
  | planet | Inca homeworld - reduced gravity |

- **Its colour is how many aliens** are in it: dark blue maybe four or five, grey over fifty. The scale is the strip
  right of the grid, from SAFE to DANGER.

**The devices** (your stock and their icons are shown right of the colour strip):
- **AntiGenesis (8 of them)** stops the wave breeding at all. To enter a protected wave, pick the device up first.
- **RetroGenesis (4 of them)** actively wears the wave down. When it's down to one alien the device comes back to
  store by itself; you can also pick it up early.

**How the devices really work** (from the game's code): they only change things **while you're down in a wave** - nothing breeds or drains on the map. An antiGenesis freezes its square's count. A retroGenesis takes **6 aliens off per breeding tick** while everything else gains 1; at zero the square comes back with **just 1 alien** and the device returns to you. So: drain your scariest squares, freeze the ones you can't reach yet.

**Our native version** (with "Map: pick a square"): put the white box on any square and press **Y** (retroGenesis) or **B** (antiGenesis): the grid slides it home along your trail, the device goes on, and the box is back home for your next pick. On a device square, the same button takes it back. Beside the device icons the map tells you what each would do to the boxed square; device squares show their frozen or falling count in a corner.

**No Go squares.** A wave you've finished, or one that has bred past about 57 aliens, becomes a grey **No Go**. You
can't enter it.

**Penalties** (the NOGOES setting). The game's rule is simple: after every slide, if a No Go is sitting in the active
square, that's a penalty. So you get one for:
- rotating a No Go **into** the active square, or
- rotating anything elsewhere while a No Go is **sitting in** the active square.

When you come back from a wave you've just finished, its No Go is in the active square: **rotate it out first** - that
move is free. The penalties you have left are shown by the non-No Go icons on the colour strip. **The allowance starts
afresh every time you come back to the grid** - it's per visit, not per game.

**Time is limited.** The **left-hand column of the colour strip is a clock**: it drains from the top while you're on
the grid, and if it runs out the game ends. It refills completely every time you come back from a wave, so it's your
thinking time for this visit (about 28 seconds on the first mode - see WARPTIME). The book says every move costs time
too, and it does, but very little: a move takes no more off the clock than waiting the same moment would. It's
thinking that the clock punishes, not moving.

**Our native version** shows both at the top right of the map: PENALTIES LEFT and TIME LEFT in seconds (red when
nearly out), and a trail whose slides would use up your last penalty says ENDS THE GAME.

**The game ends** when Mama dies, the grid time runs out, you use up your penalties, or every wave is a No Go
(finished or overrun).

## Doing battle

The grid fades and the planet appears: your three llamas in the middle, the **KillDroid** hovering over them.

| Pad | Key | Does |
|---|---|---|
| stick left / right | joystick | Mama speeds up that way |
| stick up | joystick | jump |
| stick down | joystick | sit down to regain strength |
| right stick | - | fly the KillDroid (our native version: analog - a light push steers gently; the llamas keep running, jumping and sitting meanwhile) |
| hold A + stick | fire + joystick | fly the KillDroid |
| Y | F7 | abort - open the warpgate now |
| Start | - | our native and emulated versions: a **real pause** - everything stops; Start again carries on |
| - | P | "pause" (see below) |
| - | M | music off (or our menu's Music setting) |
| - | A / Z, X / C | the droid's up-down / sideways inertia |

- **The babies copy Mama:** if she jumps, so do they.
- **The KillDroid** is how you clobber things: hold fire and it flashes and follows the stick, with full inertia; run
  it into a target to kill it. Let go and it goes back to hovering. While you hold fire the llamas can't jump or sit;
  and the droid can't be switched on while they're sitting. "A gentle touch with the droid works better than a heavy
  hand."
- **Inertia:** XI and YI on the top status line. A / Z adjust YI, X / C adjust XI - best done just before you enter
  a wave, or in pause.
- **Strength:** hits, running and jumping all use it. If a llama's meter (1 = Mama, 2 and 3 the babies) reaches zero,
  you lose that llama; lose Mama and the game is over. **Sit down** to build it back up. Your downtime is limited (the
  REGEN setting); the llamas' colour shows how much is left and they stand up when it runs out. It's refilled each time
  you leave the grid.
- **Pause (P)** doesn't stop the action: it makes the aliens harmless and stops health loss and breeding. The border
  goes red. Handy for trying out the droid's inertia.

**Status lines** (top to bottom): droid inertia and four **scanners** (they track objects 1-4: a blue arrow means far
away, white means close, grey means not tracking; big arrows light up to point to the open gate) - the wave's name -
the llamas' strength meters - the planet type - score, CF, **ZAP** number and aborts left.

**The wave's goal** is always to get **ZAP** to zero; that opens the **warpgate**. Follow the big arrow to the gate and
walk into it to go back to the grid. An abort (Y / F7) opens the gate too, if you have any left - you still have to
reach it.

**Many waves are puzzles.** ZAP doesn't always mean "kill everything": you may need to work out what to kill and when,
what **not** to kill ("mistakes can upset Rory"), to pass under things, touch them, jump to catch them, follow them,
make them hit other things... Some aliens can only be hit in certain phases.

**ZAP is the square's alien count**: a square showing 22 aliens on the map starts its wave at ZAP 22.

**Our native version's hints** read each wave's own alien data and say the quickest way its aliens give up ZAP. They're
on the map (the cyan lines beside the colour strip, for the square under the white box) and on the pause screen
(Start in a wave):
- **TO ZAP / SHOOT THEM** - fly the droid into them.
- **TOUCH THEM** - a llama has to touch them (often they hover: jump into them).
- **COLLIDE THEM** - the droid can't hurt them; other aliens have to run into them.
- **DROPS** instead of THEM - it's what they drop or fire that counts, not them.
- The first line, when there is one, says what has to happen first: SHOOT ONCE (a first shot changes them), WAIT A
  WHILE (they change by themselves), WHEN OVERHEAD (above or below a llama), WHEN LEVEL (at a llama's height), WHEN
  LANDED, AFTER A TOUCH.

A hint is the quickest way, not the only one, and it says nothing about what's dangerous.

## Scoring

Points for what you hit, plus the **CF (Completion Factor)**: each wave you finish adds the number of llamas still alive.
All 100 waves with all three llamas: CF 300.

## Jeff's hints

> There are two kinds of especially savage Rory; one can be shot with the droid, the other cannot. Ghosts can sometimes
> be shot. Gremlins don't like water. Rory won't tolerate my CD stopping. Use inertia for your own benefit. Remember to
> sit down when necessary. Eyeball the scanners. Clobber Uncle Clive and his devices. Turn down the music and listen to
> Led Zep IV (the album, not the planet). A gentle touch with the droid works better than a heavy hand. Look after
> Mama. Be quick in all waves. Preserve your spatial awareness.
