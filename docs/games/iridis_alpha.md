# Iridis Alpha

- id: iridis_alpha
- year: 1986
- machines: C64
- by: Jeff Minter (Llamasoft); published by Hewson Consultants

## Summary
A very fast shooter over two mirrored planets at once, flown by one droid at a time

## Plaque
Two planets, one above the other, the lower a mirror of the upper, and a droid called Gilby on each. The player
flies one and must keep swapping to the other before it decays. Energy kills at both ends: too little, or too much.
Jeff Minter kept a diary while writing it in 1986.

## About
Iridis Alpha is a horizontally scrolling shooter for the Commodore 64, and the most elaborate of Jeff Minter's 8-bit
games. The player flies Gilby, a droid, over a planet that scrolls at great speed, shooting waves of attackers.
After three waves a second planet appears beneath the first, upside down, with a second Gilby on it. Only one can be
flown at a time, the idle one decays, and the way across is through the spinning ring that a shot enemy leaves
behind.

Its systems all pull against each other. Shooting things fills Gilby's energy and collisions drain it, and both an
empty and a full gauge are fatal; spare energy is unloaded by landing on the planet's Core, and a full Core leads to
a bonus phase. Score is multiplied by speed. Five planets, twenty waves each, are reached through warp gates. Even
the pause is a game: a small one of snakes and deflectors called Made in France.

The game was begun on 29 January 1986, by the first entry of the diary Jeff Minter kept of its writing. The diary
shows it growing from a star-field routine and from Sheep in Space: "Think this phase is gonna turn out like Sheep
in Space a bit, but faster, much." mwenge, who has disassembled it and written a book on its workings, calls it
"Minter's magnum opus".

## How to play
- Hold fire nearly all the time. Let go only to land on the Core or to swap Gilbies.
- Energy: shooting fills it, being hit drains it. Empty or full, Gilby dies. Gilby's colour shows it: dark is low,
  bright is high.
- Too much energy? Fly over the Core, stop and let go of fire: Gilby lands and unloads. Walk off the Core's edge and
  jump to take off.
- After three waves the lower planet appears. The idle Gilby decays (the ENTROPY gauge, far left). To swap: shoot an
  enemy that leaves a spinning ring, let go of fire, fly through the ring. Swap often.
- To warp to another planet: shooting moves the pointer at the bottom right; with it on the planet you want, let go
  of fire and fly into the Warp Gate.
- On the lower planet the picture is mirrored and so are the controls.
- Score is multiplied by your speed, from x0 standing still to x8 flat out.

## Controls
- {LS} / d-pad: fly - left / right build speed, up / down climb and dive
- {A} (also {B}, {X}, {RB}, {RT}): fire (hold)
- {Y}: the progress chart (fire leaves it)
- {START}: pause - the game Made in France ({START} again to come back)
- In Made in France: {LB} / {RB} place the two kinds of deflector, {Y} changes the snake's speed
- On the title: {A} starts, {X} switches EASY / HARD
- {BACK}: our menu (the game pauses) - quit from there
- Keyboard: Space the progress chart (on the title: EASY / HARD), F1 pause, N / M the deflectors, Q quits the game;
  Esc opens our menu, F11 switches full screen

## Versions
- **C64 (1986), enhanced** - the original program on our own Commodore 64: the planets, ships and Gilby drawn between
  the game's 50 frames a second, so the fast scroll no longer judders on a faster display; and an energy warning -
  the border pulses red when Gilby's energy is within a tenth of either end.
- **C64 (1986), original** - the same version with Enhanced mode switched off in its menu: the game as it was.

## In this collection
- The game is taken from the uncracked original tape, as carried in Llamasoft's own 1996 set on the cover disc of
  Retro Gamer issue 12. The tape takes minutes to load, so the program is lifted off it once and started directly:
  the title appears at once, with no cracker's introduction.
- Two known bugs are fixed for every version (unless switched off). The first is the well-known crash at the end of
  a lost bonus phase ("SORRY!! NO BONUS!!"): one byte, wrong on the tape itself. The second made the last game's
  enemies reappear in the first wave of a new game.
- PAL only.
- The energy warning can be switched off in the ENHANCED menu.
- The longer guide is docs/howto/iridis_alpha.md.

## To check
- Versions: the "original" lines were corrected after the draft - the tile offers only our own machine's
  version, and "original" is its Enhanced mode switched off (the emulated copy is not on the tile). What stays
  on with Enhanced off (pad buttons, bug fixes) should be confirmed per game.
- Hewson Consultants as publisher: from C64-Wiki and one other web page; the launcher's maker line says only
  LLAMASOFT.
- That the diary was printed in Zzap!64 as it was written, and Zzap!64's review score (C64-Wiki lists 95%, with an
  issue number that does not match its own link): neither was confirmed from the magazine, so neither is stated.
- C64-Wiki mentions a second pause mode, DNA, reached from Made in France: not checked in our versions, and it has
  no pad button.
- "The most elaborate of Jeff Minter's 8-bit games" is the writer's judgement: keep or cut.
- The bonus phase is described in docs/howto (a pinball-like descent, eight wall hits end it); how the phase is won
  was not written up.
- Whether the keyboard alone can play (the joystick is the pad).

## Sources
- docs/howto/iridis_alpha.md (the rules, from the manual and the code)
- reference/iridisalpha/OriginalGameManual.md (the original manual), reference/iridisalpha/
  IridisAlphaDevelopmentDiary.md (Jeff Minter's diary: the first entry's date, the quotation of 30 January 1986)
- src/catalogue.cpp (year), src/games8.cpp (the tape, versions, PAL only, BugFixes)
- src/retro8_main.cpp (CurrentScreenPad: the title, the game, Made in France; StartKey)
- NOTES.md: "Native Iridis Alpha (C64)", "The Retro Gamer 12 coverdisc"
- https://www.c64-wiki.com/wiki/Iridis_Alpha (publisher, Made in France, DNA, the crash in cracked copies)
- https://github.com/mwenge/llamaSource ("Minter's magnum opus"; the three games inside)
- reference/iatheory (mwenge's book on the game's workings: the two bugs)
- https://frgcb.blogspot.com/2018/07/voidrunner-mastertronic-1987.html ("Iridis Alpha (Hewson, 1986)")
