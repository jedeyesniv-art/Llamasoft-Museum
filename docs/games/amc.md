# Attack of the Mutant Camels

- id: amc
- year: 1983
- machines: Commodore 64, Atari 8-bit
- by: Jeff Minter (Llamasoft)

## Summary
A lone jet against giant camels marching on your base: the first of Llamasoft's camel games

## Plaque
Attack of the Mutant Camels sends a small jet against camels as tall as the screen, each needing dozens of shots to
stop before it reaches the base. Released in 1983, it gave Llamasoft its best-known beasts. The Commodore 64 and
Atari versions here are two different games on the same idea.

## About
On the Commodore 64 the game is a horizontally scrolling shooter. The player's jet flies over a landscape in which
giant camels walk steadily towards the home base. Each camel takes several dozen hits, and spits fireballs back. If
a camel reaches the base the game is lost. When the last camel of a sector falls, the jet goes through a hyperspace
run, dodging fast missiles, to the next and harder sector. Wikipedia notes its likeness to the Atari 2600 game The
Empire Strikes Back, "with AT-AT walkers replaced by giant camels".

The Atari 8-bit game of the same name and year is not a conversion. It is its own program: a jet over smoothly
scrolling pyramids, a camel built from double-size sprites, a shield that collisions wear down, a camel radar under
the score, and hyperwarps between waves. Its title screen announces "YAK THE HAIRY PRESENTS LLAMASOFT'S CLASSIC
BLAST" and offers a number of players, a difficulty and a bullet power.

Reviews of the day, as quoted on Wikipedia, were warm: Commodore User called it "skilfully-designed"; Home Computing
Weekly praised sound and graphics but found it "perhaps a little too difficult!" In 2011 it was chosen for the
Smithsonian's exhibition "The Art of Video Games". The title was also used in the United States for an unrelated
game from the Gridrunner series, which the repo's notes identify as Matrix. Revenge of the Mutant Camels followed in
1984.

## How to play
- Fly left or right to chase the camels; the radar (Atari) or the landscape tells you where they are.
- Pour fire into a camel until it falls. Dodge what it spits.
- Stop every camel before it walks to your base.
- After the last camel, steer through the hyperspace run without hitting anything.
- Atari: collisions cost shield, shown under the score.

## Controls
- {LS} / d-pad: fly
- {A}: fire (also {B}, {X}, {RB}, {RT} unless changed in the menu)
- {START}: the game's start key
- {BACK}: our menu (the game pauses)
- Title: {A} starts
- Keyboard: the keys go to the machine itself and both games are flown with the joystick, so a pad is needed; Esc
  opens our menu, F11 is full screen

Atari 8-bit, on the title:
- {X}: number of players
- {Y}: difficulty
- {LS} right: the bullets' power
- {A}: start

## Versions
- **Commodore 64 (1983), enhanced** - the game's own code on our Commodore 64. The mountains scroll two or three
  pixels every frame instead of eight at a time, the jet glides, and the pace is even.
- **Atari 8-bit (1983), enhanced** - the Atari game on our Atari 800XL. Its own picture is already smooth and is
  shown as the machine draws it; the title's hidden options are marked "(X)" and "(Y)".
- **Original** - either version with Enhanced mode switched off in its menu. Emulated copies (VICE, Atari800) are
  kept as the reference and are not offered on the tile.

## In this collection
- Commodore 64: the owner's image, the same byte for byte as the original kept with mwenge's commented source.
  The game reads joystick port 1.
- Atari 8-bit: the original program from mwenge's repository, with no crack text in it.
- Both run as PAL machines by default, the slower of the two standards: the Atari game scrolls 17 % slower on PAL.

## To check
- Minter's own account of the game's origin (the Empire Strikes Back likeness is Wikipedia's; a magazine's
  description of that game as resembling giant mechanical camels is often given as the spark, but no source was
  read for it here).
- The magazine quotations are taken from Wikipedia's article, not from the magazines.
- Who wrote the Atari 8-bit game: its title names "Yak the Hairy" (Minter); Wikipedia credits Minter for both. Not
  otherwise confirmed.
- The US names: Wikipedia's Jeff Minter list gives "Advance of the Megacamel" as another name for this game; the
  repo's notes say HES sold Matrix as "Attack of the Mutant Camels". The exact US titling needs one good source.
- "Sector" for the Commodore 64 game's stages is the disassembly's word; the game's own term was not checked.
- {START}: F1 on the Commodore 64, the START key on the Atari; what each does on these titles was not tried.

## Sources
- src/catalogue.cpp (C64 and Atari 8-bit 1983: Wikipedia; series: Mutant Camels, Defender-likes)
- src/games8.cpp (both versions: the files, port 1, "a game of its own, not the C64's", SlowerOnPal)
- src/retro8_main.cpp (AmcA8TitleShown / AmcA8TitleText, CurrentScreenPad, InstallControls)
- reference/attackofthemutantcamels (mwenge's commented sources, C64 and Atari)
- NOTES.md ("Native Attack of the Mutant Camels (C64)", "AMC: the ship's glide", "Attack of the Mutant Camels, Atari
  8-bit", "Native versions of the 2026-12-13 games", "The Retro Gamer 12 coverdisc")
- https://en.wikipedia.org/wiki/Attack_of_the_Mutant_Camels (the play, the likeness, the reviews, the Smithsonian,
  the US use of the title, the sequel)
- https://en.wikipedia.org/wiki/Jeff_Minter (the games list)
