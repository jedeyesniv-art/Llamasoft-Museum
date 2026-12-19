# Super Ox Wars

- id: mino_superoxwars
- year: 2012
- machines: iOS (iPhone, iPad)
- by: Jeff Minter and Ivan Zorzin (Llamasoft)

## Summary
Llamasoft's first vertical scroller: a shooter that asks you to pick a side, the red ox or the blue

## Plaque
A vertical shooter after Xevious and Star Force, built around the two oxen of the Boi-Bumba festival of Parintins in
Brazil: red Garantido and blue Caprichoso. Everything shot or collected pulls the ship towards one ox or the other,
and each allegiance changes how enemy fire behaves.

## About
Super Ox Wars scrolls up a landscape of ground targets under waves of attackers, with a boss at the end of each level.
The ship fires all the time. What makes it its own is the pair of oxen at the top of the screen: targets and pickups
are red or blue, and each one taken moves the player further towards Garantido (red, a white ox with a red heart) or
Caprichoso (blue, a black ox with a blue star). The deeper the allegiance the stronger its gift - a Caprichoso ship
pushes enemy bullets away from itself, Garantido's shots push them aside. It can also be played straight, favouring
neither.

The two oxen are those of the festival of Parintins on the Amazon, where two teams retell the story of a resurrected
ox; the game's own text sends players to learn "THE REAL STORY OF THE TWO OXEN". Scores are kept for each ox, for both
together and for a pure game. Wikipedia calls it Llamasoft's first vertically scrolling shooter and gives the hardware
of Namco's Galaga as the machine it stands for.

It was released on 24 June 2012 and reviewed well: Pocket Gamer and AppTudes 4.5 out of 5, ArcadeLife 88/100 (as
listed by Wikipedia). It was made free in April 2015.

## How to play
- Move the ship; it fires by itself. Shoot the attackers and the targets on the ground, and beat the boss to end the
  level.
- Red things feed Garantido, blue things Caprichoso. The indicator at the top shows how far you lean. The total score
  is the two oxen's scores together.
- Lean far enough and enemy bullets bend away - from the ship (Caprichoso) or from your shots (Garantido).
- The best result is kept at the end of each level, to start again from there.

## Controls
- {LS}: move the ship (analog)
- {A}: start
- {START}: pause (and resume)
- {LT} / {RT} on the pause screen: the ship's speed, 50% to 150%
- {B}: leaves the game from its opening screen
- {BACK}: this collection's menu over the game (Resume, the game's own Back, Restart, settings, Return to launcher)
- Phone as touchscreen (a setting, off by default): a phone on the same Wi-Fi scans the code the launcher shows and
  becomes the iPad's screen - real multi-touch, no picture on the phone, and its tilt if turned on
- Keyboard: no keys for play. The mouse is a finger on the iPad's screen; Esc opens this collection's menu; F11 or
  Alt+Enter switches between fullscreen and a window

## Versions
- **iOS (2012), the iPad's picture** - the App Store game. The ship follows the stick's own position through a small
  patch of the game's joystick code, in place of dragging it with a finger.

## In this collection
Runs from the original iPad app file (superoxwars.ipa, a decrypted copy of the App Store release) in this project's
patched touchHLE, an emulator of early iPhone OS apps. The pad layout, the picture beside the 4:3 screen (here: a
frame made from the game's splash picture, in the manner of a Mega Drive title screen; black bars as a setting) and
the sound fixes come from Minotaur Project Remastered, folded into this collection in December 2026.

The menu on {BACK} has the game's settings (volume, the look beside the picture, Enhancements on / off - off shows it
as the iPad drew it; for this game also Stick dead zone). Saves, scores and achievements are kept on this machine in
userdata\minotaur; OpenFeint and Game Center are switched off and nothing goes online. The scores and achievements are
recorded but this launcher does not show them (Minotaur Project Remastered's launcher does).

## To check
- The release date: 24 June 2012 (gingerbeardman, the launcher, Wikipedia's Super Ox Wars page); Wikipedia's Llamasoft
  page says July 2012 and a search result 9 July.
- Influences: Wikipedia's game page says Xevious and Star Force; its Llamasoft page says "based on Ikaruga" (the
  polarity). The plaque uses the first.
- The imagined machine: Wikipedia says Namco's Galaga hardware; this collection's frame is called "Mega Drive splash
  art". Which did Jeff Minter say?
- Wikipedia's gameplay section is marked as unsourced; the rules above were not checked in play here.
- The app's version number was not noted.

## Sources
- docs/minotaur/MINOTAUR.md, docs/minotaur/PORTING-NOTES.md (how each game runs, its screens and pad layout)
- docs/minotaur/FACTS.txt (text found inside the games: credits, story, the Minotaur Project essay)
- src/minotaur/minotaur.cpp (each game's options and settings), NOTES.md "The Minotaur Project, folded in"
- src/catalogue.cpp (the date: "gingerbeardman.com: App Store dates"; series)
- https://blog.gingerbeardman.com/2021/03/08/playing-old-llamasoft-iphone-and-ipad-games/ (release dates; iOS 11)
- https://en.wikipedia.org/wiki/Llamasoft and https://en.wikipedia.org/wiki/Jeff_Minter (the Minotaur Project, the
  machine each game stands for, leaving iOS)
- third_party/patches/touchhle 0024, 0028, 0044, 0062 (the pad, the exit and sound fixes, the analog ship, the speed
  on pause)
- https://en.wikipedia.org/wiki/Super_Ox_Wars (the rules, the oxen, the reviews, free in 2015)
