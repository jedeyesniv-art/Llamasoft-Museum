# Hover Bovver

- id: hover_bovver
- year: 1983
- machines: C64, Atari 8-bit
- by: Jeff Minter (Llamasoft); Atari 8-bit version by Aaron Liddiment

## Summary
Mow every lawn with a borrowed mower before the neighbour takes it back, with your dog to hold him off

## Plaque
A lawn-mowing maze game for the Commodore 64, later the Atari 8-bit. You have borrowed the neighbour's mower and
must cut every square of grass before he takes it back, with your dog to hold him off. No shooting here: only
hedges, flowerbeds, an overheating engine and the tune Country Gardens.

## About
Hover Bovver is a maze game about mowing the lawn. The mower is borrowed, the neighbour wants it back, and he walks
straight at you for as long as the lawn takes. Cut every square of grass and the next garden follows. Lose the mower
and you borrow another - from Jim, then Tom, then Alf - until nobody is left to ask.

There is nothing to shoot. The dangers are domestic: hedges that block the way, flowerbeds that bring out the
gardener when mown, an engine that overheats if you rush, and a dog whose patience runs out. The music is an
arrangement by James Lisney of the folk tune "Country Gardens".

The Commodore 64 game came first; the Atari 8-bit version followed a year later, programmed by Aaron Liddiment.
Llamasoft returned to the idea in 2002 with Hover Bovver 2, which has its own place in this collection.

## How to play
- Mow every square of grass on the screen to finish the lawn.
- The mower starts slowly and gathers speed while you hold one direction. Hedges stop it.
- The neighbour always heads straight for you. If he catches you, the mower is taken away and you borrow the next
  one. When no mower is left, the game is over.
- Mowing flowers brings out the gardener, who chases you too (he will not walk over flowerbeds).
- Going fast heats the engine. If the heat gauge fills, the mower stops until it cools - usually long enough to be
  caught.
- Fire sets the dog on whoever is chasing you: they run off or freeze. It works while the Dog Loyalty meter lasts.
- The Dog Tolerance meter falls slowly. At zero the dog goes for the mower, and a bite overheats it at once. Running
  the dog over empties the meter immediately.

## Controls
- {LS} / d-pad: steer the mower
- {A} (also {RB}, {RT}): fire - set the dog on your pursuer
- {BACK}: our menu (the game pauses)

Commodore 64:
- On the title: {A} opens the options screen
- On the options screen: {X} entry lawn, {Y} players, {B} sticks; {A} or {START} begins
- Enhanced: {A} during the "PLAYER ONE" tune or the scene where the mower is fetched skips to the lawn
- Keyboard: F1 / F3 / F5 set the options, F7 begins

Atari 8-bit:
- On the options screen: {A} entry lawn, {X} players, {Y} sticks; {START} plays
- In play: {LB} turns the tune on or off
- Keyboard: M turns the tune on or off

Both: Esc opens our menu, F11 switches full screen.

## Versions
- **C64 (1983), enhanced** - the original program on our own Commodore 64: the mower and the chasers glide between
  their steps, the pace is even (in the original the chasers quicken by about a fifth whenever the stick is let go),
  and the opening scenes can be skipped.
- **C64 (1983), original** - the same version with Enhanced mode switched off in its menu: the game as it was.
- **Atari 8-bit (1984), enhanced** - Aaron Liddiment's version on our own Atari, with the pad's buttons on its
  options screen.
- **Atari 8-bit (1984), original** - the same version with Enhanced mode switched off in its menu: the game as it was.

## In this collection
- The C64 program is the one from the owner's set of images; unpacked, it is the same program as the one in
  mwenge's published disassembly, and the same game as the copy in Llamasoft's own 1996 emulator set.
- The Atari disk comes from Jeff Minter's own site and is byte for byte the one in Llamasoft's 1996 set. Its title
  text was rewritten by a cracking group ("THE J.R.P.A. PRESENTS ..."); it is kept as it is (the owner's
  decision: the disk is the one Jeff Minter gives out himself).
- Both machines run as PAL (50 pictures a second), the slower of the two standards for this game.
- The options screens are rewritten to name the pad's buttons beside the original keys.
- Not included: the 2002 Windows remake published by Idigicon and the 2018 Intellivision version, neither of them
  Llamasoft's own work.

## To check
- Versions: the "original" lines were corrected after the draft - the tile offers only our own machine's
  version, and "original" is its Enhanced mode switched off (the emulated copy is not on the tile). What stays
  on with Enhanced off (pad buttons, bug fixes) should be confirmed per game.
- The year: Wikipedia gives C64 1983 and Atari 8-bit 1984; the comment in src/games8.cpp says "1984, C64".
- Aaron Liddiment as the Atari version's programmer rests on Wikipedia alone.
- The player's name and the neighbour's are not given here: the original inlay was not read.
- Whether the keyboard alone can steer (the code passes keys to the machine's keyboard; the joystick is the pad).
- Whether the Dog Loyalty / Dog Tolerance rules are the same on the Atari.

## Sources
- src/catalogue.cpp (years and their sources), src/games8.cpp (versions, files, the Atari disk's title)
- src/retro8_main.cpp (HbOptionsShown, HbOptionsText, CurrentScreenPad, StartKey, ReadPad: the controls)
- NOTES.md: "Native Hover Bovver (C64)", "Hover Bovver: the options screen's pad keys, the mower scene's skip",
  "The owner's downloads of 2026-12-13", "Native versions of the 2026-12-13 games", "The Retro Gamer 12 coverdisc"
- https://en.wikipedia.org/wiki/Hover_Bovver (the rules, the music, the Atari version, the later versions)
- https://en.wikipedia.org/wiki/Jeff_Minter (the list of games: years and machines)
