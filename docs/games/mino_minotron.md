# Minotron: 2112

- id: mino_minotron
- year: 2011
- machines: iOS (iPhone, iPad)
- by: Jeff Minter and Ivan Zorzin (Llamasoft)

## Summary
Llamatron remade for the iPad: a twin-stick minotaur against a hundred screens of robots

## Plaque
The second Minotaur Project game is a remake of Llamatron, Llamasoft's 1991 answer to Robotron: 2084. A minotaur
clears screen after screen of robots, teapots and televisions while rescuing sheep and camels. The iPad's two thumbs
become two sticks here: one to move, one to aim.

## About
Minotron: 2112 is a shooter on a single screen. The player's minotaur moves in any direction and fires in eight; every
enemy on the screen must go before the next wave begins. Sheep and camels wander the field and are worth a bonus if
reached before the enemies get them - the part the last human family plays in Robotron: 2084. Destroyed enemies and
obstacles drop power-ups.

It is a remake of Llamatron (Atari ST, 1991; also in this collection), itself Jeff Minter's version of Williams's
Robotron: 2084. The story on its info page sets it "IN THE SPACE YEAR 2112", when the "T.H.E.S.E.U.S." terror robots
attack the minotaur homeworld; the player fights through the levels to the leader, 'KT', in his lair. Wikipedia's list
of the Minotaur Project gives the Mattel Intellivision as the machine this game stands for.

Released in early 2011 as the second iOS game by Jeff Minter and Ivan Zorzin. The Register made it its app of the week
in April 2011. A Windows beta was built in December 2011; this collection plays the iOS game.

## How to play
- Clear every enemy on the screen to go on to the next.
- Walk into the sheep and camels to rescue them: each adds to the bonus at the end of the level.
- Pick up the power-ups that destroyed enemies and obstacles leave behind.
- The game's own menu offers its modes (the app's words include ENDURANCE and RESUME BEST) and control styles; an
  assisted style adds a droid that fights beside you.

## Controls
- {LS}: move (analog)
- {RS}: aim and fire, in eight directions
- {START}: pause (and resume)
- {LT} / {RT} on the pause screen: the minotaur's speed, 50% to 150%
- Menus: {LS} / d-pad move the red highlight, {A} chooses, {B} goes back a page (or resumes from pause)
- {BACK}: this collection's menu over the game (Resume, the game's own Back, Restart, settings, Return to launcher)
- Phone as touchscreen (a setting, off by default): a phone on the same Wi-Fi scans the code the launcher shows and
  becomes the iPad's screen - real multi-touch, no picture on the phone, and its tilt if turned on
- Keyboard: no keys for play. The mouse is a finger on the iPad's screen; Esc opens this collection's menu; F11 or
  Alt+Enter switches between fullscreen and a window

## Versions
- **iOS (2011), version 1.01, the iPad's picture** - the App Store game. The sticks work through the game's own iCade
  joystick support, with the movement made analog by a small patch of the game's code.

## In this collection
Runs from the original iPad app file (minotron2112.ipa, a decrypted copy of the App Store release, version 1.01) in
this project's patched touchHLE, an emulator of early iPhone OS apps. The pad layout, the picture beside the 4:3
screen (here: a glow of the picture's colours on the menus, black in play; black bars as a setting) and the sound
fixes come from Minotaur Project Remastered, folded into this collection in December 2026.

The menu on {BACK} has the game's settings (volume, the look beside the picture, Enhancements on / off - off shows it
as the iPad drew it). Saves, scores and achievements are kept on this machine in userdata\minotaur; OpenFeint and Game
Center are switched off and nothing goes online. The scores and achievements are recorded but this launcher does not
show them (Minotaur Project Remastered's launcher does).

The Windows beta of December 2011 is not included: it needs an old DirectX runtime installed, which is why Minotaur
Project Remastered moved to the iOS game.

## To check
- The release date: 23 February 2011 (gingerbeardman, used by the launcher) or 2 March 2011 (Wikipedia).
- The number of levels: the game's story text says 99 levels and then the lair; Wikipedia says 100 with a last level
  after the boss.
- The Intellivision as its imagined machine is Wikipedia's list only; the game's own essay was not read for it.
- The modes and control styles as the menu shows them (FACTS.txt lists ADAPTIVE, RIGHT HANDED, LEFT HANDED, ASSISTED,
  SIMPLIFIED; Wikipedia lists Simplified, Normal, Assisted, Hard).
- Llamatron's year (1991) is this collection's catalogue entry.

## Sources
- docs/minotaur/MINOTAUR.md, docs/minotaur/PORTING-NOTES.md (how each game runs, its screens and pad layout)
- docs/minotaur/FACTS.txt (text found inside the games: credits, story, the Minotaur Project essay)
- src/minotaur/minotaur.cpp (each game's options and settings), NOTES.md "The Minotaur Project, folded in"
- src/catalogue.cpp (the date: "gingerbeardman.com: App Store dates"; series)
- https://blog.gingerbeardman.com/2021/03/08/playing-old-llamasoft-iphone-and-ipad-games/ (release dates; iOS 11)
- https://en.wikipedia.org/wiki/Llamasoft and https://en.wikipedia.org/wiki/Jeff_Minter (the Minotaur Project, the
  machine each game stands for, leaving iOS)
- third_party/patches/touchhle 0045, 0046, 0060, 0061, 0062 (the twin sticks, the menus, the speed on pause)
- https://en.wikipedia.org/wiki/Minotron:_2112 (the rules, the Register's app of the week)
