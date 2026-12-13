# Iridis Alpha (C64, 1986) - how to play

Jeff Minter's two-planet shoot-'em-up. From the original manual (reference/iridisalpha/OriginalGameManual.md, local
only), checked against the game's code (mwenge's disassembly, reference/iridisalpha) and scripted runs. Controls are
given as pad / keyboard.

## The idea

You fly Gilby, a droid, over a planet that scrolls past at high speed, and shoot the waves of attackers. Clear enough
waves and you can warp to another of the five planets. After three waves a second, mirror-image planet appears below
the first, with a second Gilby on it: you fly one Gilby at a time and keep swapping between them.

Three things can kill Gilby besides crashing: **too little energy, too much energy, and neglecting the other Gilby.**
Once those make sense, the game does.

## Controls

| Pad | Key | Does |
|---|---|---|
| stick / d-pad | joystick | fly (left / right builds speed; up / down climbs and dives) |
| A (hold) | fire | rapid fire, all the time |
| Y | Space | the progress chart (fire to leave it) |
| Start | F1 | pause: the little "Made in France" game (Start again to come back) |
| our menu (quit) | Q | quit the game |

**The title:** A starts, X switches EASY / HARD. On HARD, flying into the planet's scenery kills Gilby; on EASY you
pass through it.

**Hold fire almost all the time** (the manual says 95% of it). You let go only to do two things: land on the Core, and
swap Gilbies. While fire is held, neither can happen by accident.

On the lower planet the picture is mirrored, and so are the controls (up and down, left and right swap), so the
Gilby moves the way the mirror shows.

## Energy: not too little, not too much

The ENERGY bar at the bottom left is the flying Gilby's energy. **Shooting things fills it; being hit drains it.**
Empty, Gilby dies; full to the end, Gilby overloads and explodes.

Gilby's colour shows it too, from the bar's eight cells: black, blue, red, purple (low), green, cyan (middle), yellow,
white (high). Dark: find things to shoot. Bright: offload some.

**The energy warning** (ours; ENHANCED menu, on by default): the border pulses red when the energy is within 10% of
either end, faster the closer it is. Check Gilby's colour to tell which end.

To get rid of energy:
- **Land on the Core and drop it there** (best). The Core is the stretch of planet surface shown at the start (the
  middle of the screen shows the Warp Gate, the Core and the not-Core designs). Fly over it, stop, and let go of fire:
  Gilby drops to the ground and the energy goes into the Core. You can still shoot from the ground (different shots).
  To leave, walk off the edge of the Core and jump up. Jumping while still on the Core just makes graceful lunar leaps.
- Or fly into enemies on purpose: each collision costs energy.

When the Core is full, you go to the **bonus phase**: Gilby bounces like a pinball down a long obstacle course,
chased by flying eyeballs. Eight wall hits and it's over ("SORRY!! NO BONUS!!"). Our build fixes the original's
famous crash at this point.

## Two planets, two Gilbies

After three waves the lower planet appears. Only one Gilby is active; the other is grey. **Don't try to fly the grey
one.**

**The idle Gilby decays.** The ENTROPY gauge at the far left shows both: the idle one darkens as it decays - blue or
black means swap now. If it gets to the end, it dies. In the last four seconds the screen strobes violently:
swap at once.

**Swapping** (the manual: "the most essential manoeuvre in Iridis"):
1. Shoot an enemy that leaves a **spinning ring** when it dies (most do; they look like flashy Polo mints).
2. **Let go of fire.**
3. Fly through the ring. You're now flying the other Gilby.

Swap often: every swap recharges the idle Gilby.

## Warping to another planet

The five icons at the bottom right are the planets; the little pointers show where a warp would take you. **Each time
you shoot something, the pointer moves to the next available planet.** Early on there are only a couple to choose
from; more open up as you go.

To warp: get near the **Warp Gate** (on either planet), shoot until the pointer sits on the planet you want, let go
of fire, and fly into the Gate. A warp also saves you from Gilby decay.

## The progress chart

It comes up each time you finish a group of waves, and any time you press Y (Space). It shows the twenty waves of
each planet, lit as you clear them; your current wave is red. Fire leaves it.

## Scoring

Points for each enemy, multiplied by your speed: the multiplier in the middle right of the panel goes from x0 (stopped)
to x8 (flat out). Fast and dangerous pays.

## Pause: Made in France

Start (F1) pauses the game and starts a tiny game of its own: a snake you steer, and deflectors you drop in its path.
LB (N) and RB (M) place the two kinds of deflector, Y (Space) changes the snake's speed. Start again to go back.

## Learning it (the manual's advice)

1. The first three levels have only the upper planet. Use them to practise flying, landing on the Core, jumping
   about and taking off, and shooting - and to get used to energy going **down** when you're hit and **up** when you
   kill.
2. Watch Gilby's colour (or our border warning). Dark: shoot. Bright: head for the Core.
3. Quit and replay those three levels until the controls feel natural, then go on.
4. Once the lower planet comes, practise swapping until it's automatic.

> Wield your joystick, ram down that FIRE button, accelerate to Mach 8, and FIND OUT...
