# Headbangers Heaven

- id: headbangers_heaven
- year: 1983
- machines: ZX Spectrum
- by: Jeff Minter (Llamasoft)

## Summary
Chico the headbanger carries money bags under a rain of heavy metal hammers, and takes them on the head

## Plaque
Headbangers Heaven is one of the few ZX Spectrum games Jeff Minter wrote himself: "a game for the heavy metal
fiend", from 1983. Chico carries money bags across the screen while hammers fall. Blows to the head score points;
blows to the body knock him out; the red hammers are aspirin.

## About
Headbangers Heaven is a joke that works as a game. Chico is a headbanger, one of "a strange group of English youth"
as the instructions put it, who has found that he can bring his head "into repeated contact with heavy metal and
get money". He walks left and right along the foot of the screen, fetching money bags from the right and stacking
them on the left, while a shower of heavy metal hammers comes down.

The scoring turns the usual rule round. A hammer on the head is a bonus. A hammer on the body knocks Chico out. Ten
blows to the head give even Chico a headache, shown on a pain meter, and too much pain knocks him out as well. The
cure is to head the red hammers, which are "impregnated with asprin" - and the more pain he is in when he does, the
bigger the bonus. Chico has three attempts.

The game is written in Sinclair BASIC with a little machine code for the falling hammers, for the 48K Spectrum.
Its title reads "JEFF MINTER PRESENTS... A GAME FOR THE HEAVY METAL FIEND". The repo's catalogue dates it to 1983
from Spectrum Computing and notes a review in the first issue of Crash, February 1984.

## How to play
- Walk right to pick up a money bag, then left to stack it. Each bag stacked scores.
- Let hammers land on Chico's head for bonuses, never on his body.
- Watch the pain meter. Before it fills, catch a red hammer on the head: it clears the pain and pays more the worse
  the pain was.
- A body blow or too much pain costs one of three attempts.

## Controls
- {LS} / d-pad left, right: walk
- {START}: begin (the game's B key)
- {BACK}: our menu (the game pauses)
- Title: {A} begins, {Y} tells the story (the instructions)
- A new high score: type three initials on the keyboard; {A} enters a space
- Keyboard: the Spectrum's own keys - N left, M right, B to begin, I for the instructions; Esc opens our menu, F11
  is full screen

## Versions
- **ZX Spectrum (1983), enhanced** - the game's own program on our 48K Spectrum. Chico moves smoothly and his steps
  come evenly (in the original they alternate short and long); the hammers slide down instead of dropping a row at
  a time.
- **ZX Spectrum (1983), original** - the same version with Enhanced mode switched off in its menu. An emulated copy
  (Fuse) is kept as the reference and is not offered on the tile.

## In this collection
- The file is a snapshot from Llamasoft's own emulator set of 1996, taken from the coverdisc of Retro Gamer issue
  12 (2004).
- The game reads the keyboard only; the pad's directions and title buttons are ours.
- The Spectrum versions run at the machine's own 50 Hz.

## To check
- Year, publisher and the Crash review: from the catalogue's note of Spectrum Computing's entry 2263, which refused
  to be read for this draft. The review's verdict is not known here.
- The spelling "asprin" is the game's own.
- "Each bag stacked scores", and what a full stack does: read from the listing in outline, not played.
- The instructions also mention an extra headbanger (an extra attempt) and a rank at the end of a game; when they
  are given was not worked out.
- Keyboard: the keys listed are the Spectrum game's own (retro8 passes the PC keyboard to the machine).

## Sources
- src/catalogue.cpp (1983: "spectrumcomputing.co.uk (Llamasoft 1983)"; Crash 1, February 1984; the note "A GAME FOR
  THE HEAVY METAL FIEND")
- src/games8.cpp (the file; the pass clock at line 600)
- src/retro8_main.cpp (CurrentScreenPad "headbangers_heaven", StartKey)
- disasm/headbangers_heaven_zx.bas (the game's listing: its story and rules, quoted above)
- NOTES.md ("Three tiles merged, three games added", "Headbangers Heaven native: hbh_view")
- https://en.wikipedia.org/wiki/Jeff_Minter (Headbangers Heaven, ZX Spectrum, 1983)
- https://en.wikipedia.org/wiki/Llamasoft:_The_Jeff_Minter_Story (Headbangers Heaven among its Spectrum games)
