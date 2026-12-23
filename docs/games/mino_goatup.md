# Goat Up

- id: mino_goatup
- year: 2011
- machines: iOS (iPhone, iPad)
- by: Jeff Minter and Ivan Zorzin (Llamasoft)

## Summary
Llamasoft's first platform game: a goat climbs for ever, eating grass and gathering kids

## Plaque
In thirty years of shooters Llamasoft had never made a platform game. Goat Up is the first: a nanny goat climbing a
tower that never stops scrolling, eating the grass off every ledge and trailing a line of kids behind her, through
zones named in honour of the platform games of the early 1980s.

## About
Goat Up is a platform game that only goes up. The screen scrolls at a steady rate and the goat must keep ahead of it,
jumping from ledge to ledge; to fall off the bottom ends the game. Jumping scores nothing. Points come from eating the
grass on the platforms, which also uncovers bonus items. After enough grass - and a meeting with a billy goat - a kid
is born and follows its mother; the number of kids multiplies the score.

Jeff Minter has named Canyon Climber and Miner 2049er on the Atari 8-bit computers, and the Atari 2600 homebrew Man
Goes Down, as its influences. The zones wear their debts openly: MANIC MINING ZONE, CHUCKIE EGGAGOG ZONE, BOUNTY BOB'S
DONKEY'S ZONE. Wikipedia's list of the Minotaur Project gives the ZX Spectrum as the machine the game stands for
(marked there as needing a source).

It was released in September 2011, the fourth of the iOS games and, by Wikipedia's account, Llamasoft's first platform
game. Wikipedia records a Metacritic score of 80 in January 2012 and Kotaku's choice of it as gaming app of the day. A
sequel followed in 2013, and an enhanced Goat Up is one half of Minotaur Arcade Volume 1 (2018).

## How to play
- Keep climbing: the screen scrolls up by itself, and a goat left below the bottom edge is lost.
- Walk over grass to eat it. Grass is the score, and eaten grass leaves bonus items to pick up.
- Meet a billy goat, eat enough, and a kid appears and follows you. Each kid multiplies the score; kids pick up items
  too.
- Enemies appear on the higher platforms. Touching one throws the goat into a jump she cannot steer and costs a kid;
  an enemy the kids run into is destroyed for a bonus.
- A short press is a short jump, a held press a long one.

## Controls
- {LS}: left and right (the game's tilt control: the stick is the lean of the iPad)
- {A}: jump - tap for a short jump, hold for a long one
- {START}: pause (and resume)
- Menu: {A} starts, {X} or {RB} changes the control type (each start begins on C, the tilt: the only one a pad can
  steer), {Y} or {LB} more information; on the information pages {A} is the next page and {B} the main menu
- {BACK}: this collection's menu over the game (Resume, the game's own Back, Restart, settings, Return to launcher)
- Phone as touchscreen (a setting, off by default): a phone on the same Wi-Fi scans the code the launcher shows and
  becomes the iPad's screen - real multi-touch, no picture on the phone, and its tilt if turned on
- Keyboard: no keys for play. The mouse is a finger on the iPad's screen; Esc opens this collection's menu; F11 or
  Alt+Enter switches between fullscreen and a window

## Versions
- **iOS (2011), version 1.01, the iPad's picture** - the App Store game, played with its tilt control (type C) on the
  stick; our settings give the tilt's range in degrees and the stick's dead zone.

## In this collection
Runs from the original iPad app file (goatup.ipa, a decrypted copy of the App Store release, version 1.01) in this
project's patched touchHLE, an emulator of early iPhone OS apps. The pad layout, the picture beside the 4:3 screen
(here: falling stars, copied from the game's own starfield; black bars as a setting) and the sound fixes come from
Minotaur Project Remastered, folded into this collection in December 2026.

The menu on {BACK} has the game's settings (volume, the look beside the picture, Enhancements on / off - off shows it
as the iPad drew it; for this game also Tilt on the stick and Stick dead zone). Saves, scores and achievements are
kept on this machine in userdata\minotaur; OpenFeint and Game Center are switched off and nothing goes online. The
scores and achievements are recorded but this launcher does not show them (Minotaur Project Remastered's launcher
does).

## To check
- The release date: 6 September 2011 (gingerbeardman, used by the launcher) or 17 September 2011 (Wikipedia).
- Changing the control type with {X} moves the game off the tilt control the stick drives: whether that should be
  offered at all here.
- The ZX Spectrum as its imagined machine: Wikipedia only, marked "citation needed" there.
- Where Jeff Minter named the three influences (Wikipedia cites him; the original page was not read).
- The first-run opening (PORTING-NOTES: a fresh save shows How To Play, then the game plays itself) is not described
  above.

## Sources
- docs/minotaur/MINOTAUR.md, docs/minotaur/PORTING-NOTES.md (how each game runs, its screens and pad layout)
- docs/minotaur/FACTS.txt (text found inside the games: credits, story, the Minotaur Project essay)
- src/minotaur/minotaur.cpp (each game's options and settings), NOTES.md "The Minotaur Project, folded in"
- src/catalogue.cpp (the date: "gingerbeardman.com: App Store dates"; series)
- https://blog.gingerbeardman.com/2021/03/08/playing-old-llamasoft-iphone-and-ipad-games/ (release dates; iOS 11)
- https://en.wikipedia.org/wiki/Llamasoft and https://en.wikipedia.org/wiki/Jeff_Minter (the Minotaur Project, the
  machine each game stands for, leaving iOS)
- third_party/patches/touchhle 0026, 0027 (the Goat Up pad, the tilt on the stick, the starfield bars)
- https://en.wikipedia.org/wiki/GoatUp (the rules, the influences, reception)
