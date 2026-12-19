# TxK

- id: txk
- year: 2014
- machines: PS Vita, PC (2015 beta)
- by: Jeff Minter (Llamasoft)

## Summary
Llamasoft's PS Vita tube shooter of 2014, and the PC version that was stopped before release

## Plaque
TxK was Llamasoft's tube shooter for the PlayStation Vita: fast, bright and built for short runs at a high score.
Atari objected to its likeness to Tempest 2000, and the versions planned for other machines never appeared. The
PC beta shown here survives through a free 2015 VR demo, since opened up to the full game.

## About
TxK came out on the PlayStation Vita in February 2014 (11 February in North America, 12 February in Europe),
developed and published by Llamasoft. It is a tube shooter in the line of Tempest 2000: a claw on the rim of a web,
enemies climbing the lanes, power-ups, a jump, warp bonus rounds. It has a 100-level campaign and a pure score
mode, and a soundtrack of dance music. Reviews were good; Edge wrote that it might be Minter's best game.

Versions for other machines were planned. Atari, the owner of Tempest, objected to the game's likeness to Tempest
2000, and on 18 March 2015 Jeff Minter said publicly that Atari had sent legal threats and cease and desist
letters. The other versions were not released; the Vita game stayed on sale. Llamasoft later made Tempest 4000 for
Atari, in the same style of play.

One piece of the PC version did get out. In January 2015 Llamasoft released a free VR demo of TxK for the Oculus
Rift DK2. The demo turned out to hold the full game; opened up, with a launcher that runs it on an ordinary monitor
or in present-day VR headsets, it is the PC beta here (who did that work: see In this collection).

## How to play
- Move the claw around the rim and shoot the enemies climbing the lanes before they reach it.
- Collect power-ups; one of them gives the jump, which lifts the claw off the rim for a moment.
- The Supertapper is the smart bomb: once a web. On the Vita it was a tap on the screen.
- Hold ({LT}) keeps the claw where it is while the stick is pushed.
- Between webs the claw flies through a warp: steering through it earns a bonus. Warp tokens open bonus rounds.
- A new game can start from any level already reached.

## Controls
PS Vita:
- {LS} / d-pad: move the claw
- {A}: fire
- {B}: Supertapper
- {RT}: jump
- {LT}: hold the claw
- {START}: pause
- {LB}: the Vita's Select
- {BACK}: the settings menu (every button and key can be changed there)
- Keyboard: arrows move, Z fires, X is the Supertapper, W jumps, Q holds, Enter is start, Tab is select, Esc opens
  the settings menu
- Touch: a tap on the screen (or a left click, with the mouse controls off) is the Supertapper too
- Spinner / mouse: turns the claw; left click fires, right click jumps, middle click is the Supertapper

PC beta:
- {LS} / d-pad: move the claw
- {A}: fire
- {B}: Superzapper
- {RT}: jump
- {LT}: hold the claw
- {START}: pause
- d-pad up / down in play: field of view
- {BACK}: the settings menu; the game's own Back is on {LB}
- Keyboard: arrows move, Z fires, X is the Superzapper, W jumps, Q holds, Enter pauses
- Spinner / mouse: turns the claw; left click fires, right click jumps, middle click is the Superzapper

PC beta in VR:
- {BACK}: the settings menu, in the headset
- {LB}: recentre the view
- {RB}: the game's own Back

## Versions
- **PS Vita (2014)** - the Vita game emulated (Vita3K). The game's button prompts name the buttons of the pad in
  use; the player's own name goes on the score boards; an internal resolution setting.
- **PC beta (2015)** - Llamasoft's January 2015 TxK VR demo, opened up to the full game and run on the monitor by
  Frogacuda's TxKLauncher. Our helper adds the settings menu, button remapping, five save-state slots, a camera that
  frames the web as the Vita does, and the Vita's warps and bonus rounds.
- **PC beta VR (2015)** - the same in a VR headset (OpenXR). Offered when a headset's software is set up. No save
  states or camera settings in VR.

{X} on the tile changes the version.

## In this collection
The PC beta is included: it is Frogacuda's gift to the project, and the one Tempest game file that ships. Its first
start makes a working copy of the game (about 150 MB) in the collection's own data folder.

The PS Vita game is not included. It needs the player's own copy in the Game Files folder - the game's folder (for
example PCSB00494, with eboot.bin), or its PSN package with its licence beside it - and the Vita firmware files
PSVUPDAT.PUP and PSP2UPDAT.PUP in a vita_firmware folder (both free from Sony's site).

Fixes to the PC beta, from the Tempest Collection: the FX volume fader works (the demo saved it but never used it);
the level select offers every level reached (the demo opened levels 1 to 17); the rings bonus round runs at the
Vita's pace (the demo slowed it to about a fifth); the bonus round's failure message matches the round. Save states
load only in the copy that made them.

## To check
- The bomb's name: the launcher's card says Supertapper for the Vita and Superzapper for the PC beta. Is that the
  games' own wording in each?
- "A 100-level campaign, a pure score mode" and "rave anthems" are the launcher card's words; Wikipedia's page does
  not give the level count or the modes. The How to play notes on the warp and the tokens are from the README's
  list of fixes, not from a manual.
- That the VR demo was for the Oculus Rift DK2 and free in January 2015: from the launcher's card, no web page read.
- The Atari dispute is told from Wikipedia alone; Jeff Minter's own account (his 2015 posts) was not read.

## Sources
- src/tempest/tempest_tiles.cpp (CardFor "txk": history, both control lists; kTxk: the versions; Missing: what each
  needs)
- docs/tempest/README.md ("TxK", "TxK 2015 PC beta": features and fixes; "TxK on PC, included"; credits)
- docs/tempest/TEMPEST.md (the one exception: the release ships the PC beta, Frogacuda's gift)
- CLAUDE.md (shipping rules: no Tempest game files except the TxK PC beta)
- src/catalogue.cpp (PS Vita 2014-02, PC beta 2015-01)
- https://en.wikipedia.org/wiki/TxK (release dates, publisher, the dispute and its date, reviews)
- https://github.com/Frogacuda/TxK-VR-Demo-OpenXR-and-2D-Mod (Frogacuda's mod; named in the files above, not
  fetched)
