# Goat Up 2

- id: mino_goatup2
- year: 2013
- machines: iOS (iPhone, iPad)
- by: Jeff Minter and Ivan Zorzin (Llamasoft)

## Summary
The goat returns in a platform game of set levels, mid-air jumps and its own level editor

## Plaque
The last Minotaur Project game, and the last Llamasoft made for iOS. Where Goat Up climbed for ever, its sequel is a
book of designed levels: collect the flashing objects, find the exit, keep the goat fed. It is the only Llamasoft game
to include a level editor.

## About
Goat Up 2 - "Buck! The story of GoatUp 2" on its title screen - turns the endless climb of the first game into
separate levels. In each, the goat must collect every flashing object and then reach the exit, a London Underground
sign. Collected objects trail behind her. A hunger meter runs down unless she eats grass, which does not grow back,
and enemies on the platforms kill at a touch.

The new move is a jump in mid-air, which the game is frank about: "MIDAIR JUMPS WILL MAKE YOU FART". Each one showers
whatever is below. Pickups bend the rules: a chicken vindaloo gives unlimited jumps for a while, the Queen's head
forbids them, a cup of tea makes the goat safe for a moment, and redirectors turn gravity around.

It was released in March 2013, the ninth and last of the iOS games by Jeff Minter and Ivan Zorzin, with four built-in
sets of twenty levels and an editor able to place everything the built-in levels use. Eurogamer gave it 9/10 and Edge
8/10 (as listed by Wikipedia). Within a year Jeff Minter had said he would leave mobile development.

## How to play
- Collect every flashing object in the level, then go to the exit sign.
- Eat grass to keep the hunger meter up; it does not grow back, so do not dawdle.
- Jump again in mid-air to go higher; what falls from the goat harms enemies below.
- Enemies on platforms kill at a touch. Tea protects for a moment; the Queen's head stops mid-air jumps; the vindaloo
  makes them free.
- Choose a game and a level on the menus with the pointer.

## Controls
- {LS}: left and right (the game's tilt control: the stick is the lean of the iPad)
- {A}: jump; again in the air for a mid-air jump
- {START}: pause (and resume)
- Paused: {Y} or {LB} RESET, {X} or {RB} the control type (each start begins on TILT, the
  one a pad can steer), {B} exit to the menus
- Menus: {LS} moves a pointer, {A} touches; {B} goes back from the level select
- {BACK}: this collection's menu over the game (Resume, the game's own Back, Restart, settings, Return to launcher)
- Phone as touchscreen (a setting, off by default): a phone on the same Wi-Fi scans the code the launcher shows and
  becomes the iPad's screen - real multi-touch, no picture on the phone, and its tilt if turned on
- Keyboard: no keys for play. The mouse is a finger on the iPad's screen; Esc opens this collection's menu; F11 or
  Alt+Enter switches between fullscreen and a window

## Versions
- **iOS (2013), version 1.0, the iPad's picture** - the App Store game, played with its tilt control on the stick; its
  very loud sound is set to half.

## In this collection
Runs from the original iPad app file (goatup2.ipa, a decrypted copy of the App Store release, version 1.0) in this
project's patched touchHLE, an emulator of early iPhone OS apps. The pad layout, the picture beside the 4:3 screen
(here: white stars flying out from the picture's centre, measured from the game's own; black bars as a setting) and
the sound fixes come from Minotaur Project Remastered, folded into this collection in December 2026.

The menu on {BACK} has the game's settings (volume, the look beside the picture, Enhancements on / off - off shows it
as the iPad drew it; for this game also Tilt on the stick and Stick dead zone). Saves, scores and achievements are
kept on this machine in userdata\minotaur; OpenFeint and Game Center are switched off and nothing goes online. The
scores and achievements are recorded but this launcher does not show them (Minotaur Project Remastered's launcher
does).

The level editor has not been tried here and is not expected to work (it needs a part of iOS this touchHLE does not
have). This game records scores but has no achievements.

## To check
- The level editor: untested; say so on the page, or hide the game's EDIT mode?
- The release date: 6 March 2013 (gingerbeardman, used by the launcher); Wikipedia says only March 2013.
- What limits mid-air jumps: Wikipedia says there is no limit "while objects remain" (a jump may cost one from the
  trail); not checked in play.
- The "gravity redirectors" are Wikipedia's words; what they look like is not known.
- What RESET on the pause screen does (PORTING-NOTES: probably back to the last restart point).
- "Within a year": Wikipedia dates the tweets about leaving iOS to February 2014.

## Sources
- docs/minotaur/MINOTAUR.md, docs/minotaur/PORTING-NOTES.md (how each game runs, its screens and pad layout)
- docs/minotaur/FACTS.txt (text found inside the games: credits, story, the Minotaur Project essay)
- src/minotaur/minotaur.cpp (each game's options and settings), NOTES.md "The Minotaur Project, folded in"
- src/catalogue.cpp (the date: "gingerbeardman.com: App Store dates"; series)
- https://blog.gingerbeardman.com/2021/03/08/playing-old-llamasoft-iphone-and-ipad-games/ (release dates; iOS 11)
- https://en.wikipedia.org/wiki/Llamasoft and https://en.wikipedia.org/wiki/Jeff_Minter (the Minotaur Project, the
  machine each game stands for, leaving iOS)
- third_party/patches/touchhle 0029, 0030 (Goat Up 2 boots, its pad, its volume, the warp-star bars)
- https://en.wikipedia.org/wiki/GoatUp_2 (the rules, the items, the editor, the reviews)
