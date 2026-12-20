# Revenge of the Mutant Camels

- id: rmc_st
- year: 1991
- machines: Atari STE, Atari TT
- by: Jeff Minter (Llamasoft)

## Summary
The 16-bit Revenge: a giant camel and a goat walk and shoot through waves of very odd enemies

## Plaque
Jeff Minter remade his 1984 Commodore 64 game for the Atari STE in 1991 and released it as shareware. A giant
camel walks across scrolling landscapes, spitting at telephone boxes, Polo mints and exploding sheep, with a goat
at its side for a second player. Two builds are here: the STE's and the TT Megamix.

## About
Revenge of the Mutant Camels is a horizontally scrolling shooter in which the player is the camel. It walks, jumps
and sits, and fires a stream of shots; power-ups change the weapon. The 16-bit game is an enhanced remake of the
1984 Commodore 64 original, and its best-known addition is the goat: a two-legged companion run by the computer
or by a second player, which can ride on the camel's back when the camel crouches, joining their fire.

The enemies change with every wave and are the point of the game: British telephone boxes, Polo mints, exploding
sheep, skiing kangaroos and men on flying toilets, among others. Between waves the pair warp on to the next.

Minter released it as shareware, as he had Llamatron. Its credits say it was made in the autumn of 1991. The
version for the STE uses that machine's digital sound and larger palette and needs one megabyte; the TT Megamix was
written for the faster Atari TT, with 32 bullets on screen where the STE has 8, and twice the objects. Versions for
the Amiga and the PC followed.

## How to play
- Walk on, shoot everything, survive the wave. Collect what is dropped: power-ups change your weapon.
- Up jumps and down sits. While fire is held the camel neither jumps nor sits, so the stick only aims.
- With the right stick the camel spits wherever the stick points, in any direction.
- Two players: the second pad is the goat. Sit the camel down and the goat can climb on.
- The TT Megamix opens with its shareware screen: fire goes on.

## Controls
- {LS} / d-pad: move the camel - up jumps, down sits
- {RS}: aim the spit in any direction
- {A}, {X} or {RT}: fire (hold)
- {START}: pause; {B} on the pause screen goes back to the game's menu
- {BACK}: our menu (save states, buttons, picture, return to the launcher)
- A second pad: player 2, the goat
- Keyboard: cursor keys move, Space fires, P pause, O resume; F1 our menu

Both builds have the same controls.

## Versions
- **1 MB STE (1991)** - the STE build (REVSTE1M.TOS), with the remaster: 50 frames a second and smooth motion.
- **TT Megamix (1991)** - the build written for the Atari TT (REVTT.TOS): 32 bullets where the STE has 8, twice
  the objects. It was the shareware release and shows its shareware screen first.

The launcher shows one tile; the version button switches between the two.

## In this collection
- Both are the original 68000 programs, unchanged, in the Atari ST built into llamatron.exe, with the STE's
  digital sound and colours emulated for them. On real machines they drew 15 - 19 (STE) and about 9 (TT Megamix, on
  an 8 MHz ST) frames a second in play; here both draw 50.
- Aiming with the right stick is ours.
- The game's screen flashes are softened.
- The TT Megamix's shareware screen is kept, but fire skips it at once (the original waited 40 seconds).
- Yak's own notes (README.TXT) are on both disks.
- Four save-state slots; STOCK ST in the menu puts the machine back as it was.
- Files: "Revenge of the Mutant Camels (1MB STE).stx" and "Revenge of the Mutant Camels (TT Megamix).st", from the
  copies Jeff Minter distributes on Llamasoft's site. Either one alone is enough for the tile.

## To check
- The year. The catalogue has 1991 (Wikipedia's list of Minter's games: Amiga / Atari ST 1991, PC 1994; the game's
  credits: "created autumn 1991"); Wikipedia's article on the game says the ST, Amiga and PC versions were released
  as shareware in 1992.
- What exactly rides on what: Wikipedia has the goat mounting the crouching camel; not checked in play.
- How the wave ends and what the bonus screen counts: not in the sources read.
- Whether Yak's notes can be read from this collection's launcher.
- An earlier 512K ST build exists (REVENGE.TOS, on a D-Bug crack disk); the launcher lists only the 1 MB STE and TT
  builds.

## Sources
- src/catalogue.cpp (1991, "ATARI STE - TT"), src/launcher.cpp (tile, the two editions, files)
- docs/atari/ATARI.md, "More Llamasoft ST games": RMC, RMC 1 MB STE, RMC TT Megamix (Jeff's notes: 32 bullets,
  twice the objects; the shareware screen; frame rates; the camel's animation)
- src/atari/remap.cpp (kRmc), src/atari/games.cpp (how-to-play page; "created autumn 1991" from its credits)
- res/atari/README.txt (controls; "Revenge's flashes are softened"), docs/atari/README.md
- https://en.wikipedia.org/wiki/Revenge_of_the_Mutant_Camels (the C64 original, the enhanced shareware versions,
  the goat, the enemies)
- https://en.wikipedia.org/wiki/Jeff_Minter (Amiga / Atari ST 1991; PC 1994; "enhanced re-release")
