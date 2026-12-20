# Deflex

- id: mino_deflex
- year: 2011
- machines: iOS (iPhone, iPad)
- by: Jeff Minter and Ivan Zorzin (Llamasoft)

## Summary
A quiet puzzle of angles: drop paddles in a moving ball's path to steer it onto the targets

## Plaque
Deflex was among the first games Jeff Minter sold as Llamasoft, in 1981. Thirty years on he remade it for the iPad: a
ball that only travels in straight lines, paddles placed in its path to turn it, and targets to collect against a
clock, all to piano chords rather than explosions.

## About
A ball crosses the screen in straight lines and bounces back from the edges. The player cannot move it, only place a
paddle where it is, leaning one way or the other, to turn it left or right; a paddle flips over each time it is hit.
The aim is to steer the ball onto every target of a level before the clock runs out. The clock is refilled by each
target collected, and worn down by hazards and by each paddle placed.

The idea is one of Llamasoft's oldest: Deflex was written in 1981 for the VIC-20, the Commodore PET and the ZX81, as
one endless screen with one target at a time. A version for the Pocket PC and Windows in 2002 (also in this
collection) gave it levels with fixed layouts, and the iOS game of 2011 keeps those. It opens with a pretend tape load
- "PRESS PLAY ON TAPE #1", "FOUND DEFLEX" - and its music is piano chords and arpeggios set off by what happens in
play.

It was released on 8 July 2011, the third of the iOS games. Wikipedia notes that it was not labelled as a Minotaur
Project game, though it was built on the same engine by the same two people and is usually counted with them. Pocket
Gamer's news of its release called it a relaxing puzzler.

## How to play
- The ball moves by itself. Press a paddle button as it passes to drop a paddle there: one button leans it one way,
  the other the other way. The ball turns off the paddle, and the paddle flips for next time.
- Steer the ball over every target. Each target refills the clock; hazards take time away, and so does each paddle.
  Out of time, the level is lost.
- One well-placed run can take several targets at once; doing so again and again scores a bonus.
- Levels already reached can be played again from the level select.

## Controls
- {X} / d-pad left / {LB} / {LT} / {LS} click: the left paddle button
- {B} / d-pad right / {RB} / {RT} / {RS} click: the right paddle button
- {START}: pause
- Level select: {LS} moves a pointer, {A} touches (hold and move to drag the list)
- Pause and end of level: {LS} / d-pad move the red highlight, {A} chooses, {B} resumes
- {BACK}: this collection's menu over the game (Resume, the game's own Back, Restart, settings, Return to launcher)
- Phone as touchscreen (a setting, off by default): a phone on the same Wi-Fi scans the code the launcher shows and
  becomes the iPad's screen - real multi-touch, no picture on the phone, and its tilt if turned on
- Keyboard: no keys for play. The mouse is a finger on the iPad's screen; Esc opens this collection's menu; F11 or
  Alt+Enter switches between fullscreen and a window

## Versions
- **iOS (2011), the iPad's picture** - the App Store game, landscape. The stick does not work the paddles here on
  purpose (it pressed NEXT by accident as a level ended).

## In this collection
Runs from the original iPad app file (deflex.ipa, a decrypted copy of the App Store release) in this project's patched
touchHLE, an emulator of early iPhone OS apps. The pad layout, the picture beside the 4:3 screen (here: a glow of the
picture's colours; black bars as a setting) and the sound fixes come from Minotaur Project Remastered, folded into
this collection in December 2026.

The menu on {BACK} has the game's settings (volume, the look beside the picture, Enhancements on / off - off shows it
as the iPad drew it). Saves, scores and achievements are kept on this machine in userdata\minotaur; OpenFeint and Game
Center are switched off and nothing goes online. The scores and achievements are recorded but this launcher does not
show them (Minotaur Project Remastered's launcher does).

## To check
- Which way each paddle button leans the paddle, and that {START} pauses: not written down in the notes (the layout's
  paddle buttons and the pause screen are; the pause button is the house rule).
- The triggers as paddle buttons: PORTING-NOTES lists them; the first patch's table does not.
- The app's version number was not noted.
- 52 levels (the score boards' count in PORTING-NOTES): not confirmed as the game's whole length.
- The 1981 machines are Wikipedia's (its Deflex page); the PC version's year (2002) is this collection's catalogue
  entry.

## Sources
- docs/minotaur/MINOTAUR.md, docs/minotaur/PORTING-NOTES.md (how each game runs, its screens and pad layout)
- docs/minotaur/FACTS.txt (text found inside the games: credits, story, the Minotaur Project essay)
- src/minotaur/minotaur.cpp (each game's options and settings), NOTES.md "The Minotaur Project, folded in"
- src/catalogue.cpp (the date: "gingerbeardman.com: App Store dates"; series)
- https://blog.gingerbeardman.com/2021/03/08/playing-old-llamasoft-iphone-and-ipad-games/ (release dates; iOS 11)
- https://en.wikipedia.org/wiki/Llamasoft and https://en.wikipedia.org/wiki/Jeff_Minter (the Minotaur Project, the
  machine each game stands for, leaving iOS)
- third_party/patches/touchhle 0021, 0038, 0043, 0060 (the Deflex pad, the paddles' buttons, the menus)
- https://en.wikipedia.org/wiki/Deflex (the 1981 game, the Pocket PC version, the iOS rules and music)
- https://www.pocketgamer.com/deflex/jeff-minters-llamasoft-releases-relaxing-puzzler-deflex-for-ios (the headline
  only, from a search result)
