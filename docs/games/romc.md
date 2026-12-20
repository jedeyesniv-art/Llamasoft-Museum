# Return of the Mutant Camels

- id: romc
- year: 1987
- machines: C64
- by: Jeff Minter (Llamasoft); published by Mastertronic

## Summary
The third camel game: a scrolling shooter with waves to choose and weapons to buy, sold at a budget price

## Plaque
The last of the Mutant Camels games on the Commodore 64, published by Mastertronic on its budget label in 1987 and
also known as Revenge II. The camel walks and shoots as before, but the player now picks the wave to fight and spends
credits on weapons and shields between waves.

## About
Return of the Mutant Camels is the sequel to Revenge of the Mutant Camels and, like it, a horizontally scrolling
shooter with a camel for a hero. It was published not by Llamasoft but by Mastertronic, on its M.A.D. budget label.
The name has never been settled: the title screen says "RETURN OF THE MUTANT CAMELS", the tape's file is "R.M.C.2",
Zzap!64 reviewed it as Revenge of the Mutant Camels II, and it is often called simply Revenge II.

The game's own screens show how it differs from its predecessor. A game starts with "SELECT WAVE.." and "CHOOSE A
WEAPON..": there is a shop, with weapons, shield factors, giant bullets, energy and an extra beastie priced in
"creds", which are earned in play. The end of a game reports the percentage of the game completed, and a full
clearance is greeted with "CONGRATULATIONS - 100 PERCENT - ZARJAZ!!".

It is a showy piece of Commodore 64 programming. The screen is split into bands that scroll at different speeds -
clouds, statues, ground - and the game opens the machine's top and bottom borders, so that the camel heads of its
status display sit above the normal picture and messages appear below it. The title credits "A YAK PRODUCTION".

## How to play
- Fire on the title, then pick a wave and a weapon.
- Walk the camel through the wave and shoot what attacks it.
- Credits earned in play buy better weapons, shields and energy.
- The game keeps a count of the beasts dealt with and of how much of the whole game you have completed.

## Controls
- {LS} / d-pad: move the camel; choose in the wave and weapon screens
- {A} (also {B}, {X}, {RB}, {RT}): fire; select
- {START}: fire as well (the game reads no keys: its title and wave select start on fire)
- {BACK}: our menu (the game pauses)
- Keyboard: the game reads no keys; Esc opens our menu, F11 switches full screen

## Versions
- **C64 (1987), enhanced** - the original program on our own Commodore 64: sprites, clouds, statues and the bands of
  the ground all glide between the game's steps, and the pace is even.
- **C64 (1987), original** - the same version with Enhanced mode switched off in its menu: the game as it was.

## In this collection
- The game is taken from the uncracked Mastertronic tape (from Ric64's C64 Tape Archive at archive.org). Every other
  copy found was a cracked one. The tape's own fast loader takes about five minutes, so the program is lifted off the
  tape once, exactly as the loader leaves it in memory, and started directly.
- It was checked against a well-known cracked copy: the game in memory is the same.
- The zoomed picture is taller than other games': it keeps the opened borders, with the camel heads above the score
  and the wave's message below the ground.
- The cover is Mastertronic's "Revenge II" box painting.
- Not included: the Atari 8-bit version of 1988, and the unrelated Amiga and PC games with similar names.

## To check
- Versions: the "original" lines were corrected after the draft - the tile offers only our own machine's
  version, and "original" is its Enhanced mode switched off (the emulated copy is not on the tile). What stays
  on with Enhanced off (pad buttons, bug fixes) should be confirmed per game.
- How the game plays in any detail (what the stick does besides walking, how a wave is won, how many waves there
  are): only its on-screen text and NOTES.md were read. One web listing speaks of 100 levels: not confirmed.
- The price (GBP 2.99) and "Zzap! #30" are from NOTES.md, which does not name its source. A web page gives Zzap!64's
  score as 90% (issue 10/1987): not confirmed from the magazine.
- The title's music credit: NOTES.md has "MUSIC TRAD. PERUVIAN, ARR. BY BEM", mwenge's listing "ARR. BY BEN".
- "Published not by Llamasoft": the launcher's maker line is "LLAMASOFT - MASTERTRONIC".
- "The last of the Mutant Camels games on the Commodore 64" assumes no later C64 camel game; "Mutant Camels '89" is
  named in NOTES.md without a machine.
- Whether the keyboard alone can play (the joystick is the pad; this game reads no keys at all).

## Sources
- src/catalogue.cpp (year; the note "MUTANT CAMELS 2"), src/games8.cpp (the tape, the extraction, versions, the zoom
  box), src/launcher.cpp (the maker line)
- src/retro8_main.cpp (ReadPad: Start is fire for this game)
- NOTES.md: "'Mutant Camels 2' = Return of the Mutant Camels (C64, 1987)", "Native Return of the Mutant Camels
  (C64)", "Return of the Mutant Camels: its cover", "The Retro Gamer 12 coverdisc"
- reference/returnofthemutantcamels/src/romc.asm (the game's on-screen text: wave select, the shop, the ending)
- https://en.wikipedia.org/wiki/Jeff_Minter (the list of games: C64 1987, Atari 8-bit 1988; "Revenge of the Mutant
  Camels 2")
- https://en.wikipedia.org/wiki/Revenge_of_the_Mutant_Camels (the other games with similar names)
- https://giantbomb.com/wiki/Games/Return_of_the_Mutant_Camels (by search excerpt: "Revenge II", the Zzap! score)
