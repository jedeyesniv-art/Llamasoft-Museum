# Andes Attack

- id: andes_attack
- year: 1982
- machines: VIC-20
- by: Jeff Minter (Llamasoft)

## Summary
Defender on a VIC-20, with llamas to protect in place of humanoids; its earlier form, Defenda, beside it

## Plaque
Andes Attack is the game Llamasoft was founded to sell: a version of the arcade game Defender for the VIC-20,
written by Jeff Minter in 1982. The ship flies over scrolling mountains and guards llamas from raiders. The tile
also holds Defenda, the same program under its first name and with Defender's own cast.

## About
Andes Attack is a side-scrolling shooter in the pattern of Williams' Defender. The ship flies left or right over a
mountain landscape that wraps round, faster the longer the stick is held, and fires along its line of flight. Aliens
come down to carry things off from the ground. Where Defender has humanoids, Andes Attack has llamas: as Wikipedia
puts it, "the player had to protect llamas instead of the humanoids from Defender". It needs a VIC-20 with an 8K
expansion.

Wikipedia calls it Llamasoft's first game. In an interview for the book "Halcyon Days", Minter says that he wrote it
during an illness, that Llamasoft was set up to sell it, and that it sold well in Britain; Human Engineered Software
published it in the United States as Aggressor.

Defenda, on the same tile, is the earlier form of the same program: 98 % of the code is the same. It opens with a
BASIC screen ("DEFENDA IS NOW LOADING") giving the points for lander, mutant, bomber, pod and baiter - Defender's
names - and its title credits it "by Jeff Minter". It has a skill level on the title and a smart bomb in play.

## How to play
- Push left or right to fly that way; the landscape scrolls under you. Up and down change height.
- Fire along your line of flight. Shoot the raiders before they lift the llamas (in Defenda, the humanoids) away.
- Defenda: you carry a few smart bombs, shown on the status line, for when the screen is too full.

## Controls
- {LS} / d-pad: fly
- {A}: fire (Andes Attack: also {B}, {X}, {RB}, {RT}; Defenda: also {B}, {RT}; all can be changed in the menu)
- {START}: the game's start key (Defenda: starts the game)
- {BACK}: our menu (the game pauses)
- Title: {A} starts
- Keyboard: the keys go to the machine itself and the game is flown with the joystick, so a pad is needed; Esc opens
  our menu, F11 is full screen

Defenda:
- {X}: on the title, step the skill level
- {Y} / {RB}: smart bomb
- {A}: passes the "NOW LOADING" screen
- Keyboard: F1 steps the skill level, F7 is the smart bomb, any key passes the loading screen

## Versions
- **Andes Attack - VIC-20 (1982), enhanced** - the game's own code on our VIC-20. The landscape scrolls two pixels
  every frame instead of jumping eight every few frames; the ship and the aliens glide; the pace is even. The
  original tears and loses its ship for a moment each time it redraws the screen; ours holds steady.
- **Defenda - VIC-20 (1982), enhanced** - the earlier form, with the same additions.
- **Original** - either version with Enhanced mode switched off in its menu. Emulated copies (VICE) are kept as the
  reference and are not offered on the tile.

## In this collection
- Andes Attack is the owner's image, the same byte for byte as the copy in Llamasoft's own emulator set of 1996.
  Defenda comes from that set, on the coverdisc of Retro Gamer issue 12 (2004).
- The two share one tile because they are near-twins; each keeps its own cover, saves and settings.
- Video: NTSC VIC-20 by default (the slower of the two).
- The Atari ST Andes Attack of 1988 is a different program and has its own tile.

## To check
- Why Defenda became Andes Attack, and when: no source found. The order (Defenda first) is from the repo's notes,
  which compare the two programs.
- Whether Andes Attack keeps Defenda's skill level (F1) and smart bomb (F7): the pad's {X} and {Y} / {RB} are set up
  for Defenda only in the code. The two programs are 98 % the same, so the keys may be there.
- {START} in Andes Attack sends F1; what that does on its title was not tried.
- The Halcyon Days statements (written during an illness, Llamasoft set up to sell it, Aggressor in the US) come
  from a summary of the interview, not a first-hand reading: wording to confirm before any quotation is made.
- Wikipedia gives "Aggressor" both as Andes Attack's US title and among Bomb Buenos Aires's other names.
- How smart bombs are counted and what exactly they destroy in Defenda: one test in the notes (a lander gone, 150
  points).
- "Faster the longer the stick is held": the disassembly notes a speed set by stick right / left; the feel was not
  tried.

## Sources
- src/catalogue.cpp (1982: Wikipedia; "AND DEFENDA, ITS EARLIER FORM"; the same code to 98 %)
- src/games8.cpp (both files; TileOf; the pass clock)
- src/retro8_main.cpp (CurrentScreenPad "defenda", DefendaLoadingShown, ReadPad, StartKey)
- disasm/andesattack_vic20.asm (our disassembly)
- NOTES.md ("Native Andes Attack VIC-20", "The Retro Gamer 12 coverdisc", "The coverdisc's early games, native",
  "Three tiles merged, three games added")
- https://en.wikipedia.org/wiki/Jeff_Minter (Llamasoft's first game; the llamas; Aggressor; a.k.a. Defenda)
- https://dadgum.com/halcyon/BOOK/MINTER.HTM (Halcyon Days: interview with Jeff Minter)
