# Five A Day

- id: mino_fiveaday
- year: 2012
- machines: iOS (iPhone, iPad)
- by: Jeff Minter and Ivan Zorzin (Llamasoft)

## Summary
A gentle shooter in the sky: free the fruit from the raiders and trail it behind you

## Plaque
Named after the healthy-eating slogan, Five A Day is Time Pilot with groceries. The ship holds the middle of a
scrolling sky and fires where it faces; raiders tow fruit and vegetables on tractor beams, and what the player frees
joins a tail behind the ship that is a weapon in itself.

## About
Five A Day is a shooter in every direction, loosely after Konami's Time Pilot. The ship stays in the middle of the
screen and the sky scrolls around it; it fires all the time in the direction it faces. Some enemies tow fruit,
vegetables and the odd minotaur on tractor beams. Shoot the tug and the cargo floats free to be collected, and
collected fruit strings out behind the ship in a chain that hurts whatever it touches.

Each level is a day in five stages - Haytime, Crunchtime, Nicecupofteatime, Currytime and Sheepenumerationtime - each
ending with a boss that shrugs off shots but not the fruit chain. Collect at least one fruit in every stage and the
day ends with the "5 a day" bonus of an extra life.

According to Wikipedia the game is a reworking of one of Jeff Minter's first experiments in iOS programming. It does
not present itself as a Minotaur Project game, but its lettering is the Commodore 64's, and its sprite sheet is full
of borrowed arcade ships. It was released on 2 April 2012; Paste made it its mobile game of the week.

## How to play
- Steer the ship; it fires by itself the way it faces. Do not fly into the enemies.
- Shoot the enemies towing fruit, then fly over the freed fruit to add it to the chain behind you. A tug left too long
  reels its fruit in, turns it green and grows stronger.
- The chain is a weapon: swing it through enemies. The boss at the end of each stage is best hurt with it.
- Take at least one fruit in each of a day's five stages for the extra life.

## Controls
- {LS}: steer
- {A}: start
- {START}: pause (and resume)
- {B}: leaves the game from its opening screen
- {BACK}: this collection's menu over the game (Resume, the game's own Back, Restart, settings, Return to launcher)
- Phone as touchscreen (a setting, off by default): a phone on the same Wi-Fi scans the code the launcher shows and
  becomes the iPad's screen - real multi-touch, no picture on the phone, and its tilt if turned on
- Keyboard: no keys for play. The mouse is a finger on the iPad's screen; Esc opens this collection's menu; F11 or
  Alt+Enter switches between fullscreen and a window

## Versions
- **iOS (2012), the iPad's picture** - the App Store game, steered through its own iCade joystick support, with a
  frame of the game's own art beside the picture.

## In this collection
Runs from the original iPad app file (fiveaday.ipa, a decrypted copy of the App Store release) in this project's
patched touchHLE, an emulator of early iPhone OS apps. The pad layout, the picture beside the 4:3 screen (here: a
frame made from the game's own sprites and sky; black bars as a setting) and the sound fixes come from Minotaur
Project Remastered, folded into this collection in December 2026.

The menu on {BACK} has the game's settings (volume, the look beside the picture, Enhancements on / off - off shows it
as the iPad drew it; for this game also Stick dead zone). Saves, scores and achievements are kept on this machine in
userdata\minotaur; OpenFeint and Game Center are switched off and nothing goes online. The scores and achievements are
recorded but this launcher does not show them (Minotaur Project Remastered's launcher does).

## To check
- The stage names and the boss rule are Wikipedia's, not checked in play here.
- "Time Pilot" is Wikipedia's and Pocket Gamer's; the app's internal name is "tp", which may say the same (a guess,
  not stated anywhere).
- The app's version number was not noted.
- Wikipedia gives no machine for this game in the Minotaur Project's list.

## Sources
- docs/minotaur/MINOTAUR.md, docs/minotaur/PORTING-NOTES.md (how each game runs, its screens and pad layout)
- docs/minotaur/FACTS.txt (text found inside the games: credits, story, the Minotaur Project essay)
- src/minotaur/minotaur.cpp (each game's options and settings), NOTES.md "The Minotaur Project, folded in"
- src/catalogue.cpp (the date: "gingerbeardman.com: App Store dates"; series)
- https://blog.gingerbeardman.com/2021/03/08/playing-old-llamasoft-iphone-and-ipad-games/ (release dates; iOS 11)
- https://en.wikipedia.org/wiki/Llamasoft and https://en.wikipedia.org/wiki/Jeff_Minter (the Minotaur Project, the
  machine each game stands for, leaving iOS)
- third_party/patches/touchhle 0016, 0017, 0019 (Five A Day boots, its pause and exit, its bezel)
- https://en.wikipedia.org/wiki/Five_A_Day_(video_game) (the rules, the stages, the origin, Paste)
