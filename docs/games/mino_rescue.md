# Minotaur Rescue

- id: mino_rescue
- year: 2011
- machines: iOS (iPhone, iPad)
- by: Jeff Minter and Ivan Zorzin (Llamasoft)

## Summary
Shoot the rocks around a hungry sun and catch the minotaurs: the first Minotaur Project game

## Plaque
Llamasoft's first iPhone and iPad game, and the first of the Minotaur Project: new games in the style of old machines,
without their limits. This one imagines an Atari VCS that never was, the Ataurus TVC 2605. Rocks to shoot, a sun with
real gravity, and minotaurs to catch before they fall in.

## About
Minotaur Rescue (in full, Solar Minotaur Rescue Frenzy) is a shooter in the line of Asteroids and Spacewar. A sun sits
in the middle of the screen and pulls on everything: the ship, its shots, the rocks, and the minotaurs that tumble out
of the rocks when they are shot. What falls into the sun feeds it, and a sun that has eaten enough becomes a black
hole. The app holds four games: Solar Minotaur Rescue Frenzy, Deep Space Minotaur Madness (no sun, a little gravity on
every rock), and two games for several players at one screen, Tanks! and Jets!.

It was the first game of the Minotaur Project, which Jeff Minter and Ivan "Giles" Zorzin began in 2010 so that games
could again be made and released quickly. Each game was to be in the style of an old computer or console, but free of
its limits. The essay on this game's own info page says the project was started because Jeff "needed to get something
together to show at R3PLAY, a retrogaming expo in Blackpool", and that Rescue runs on a made-up console, the "Ataurus
TVC 2605", given a Commodore PET's text screen "because let's face it, text was never a strong point of the VCS". It
names its influences: Spacewar, Asteroids, Astrosmash, Defender, Sinistar and Solar Quest.

The game came out on the App Store on 5 January 2011. Wikipedia gives it a Metacritic score of 73. A Windows beta
followed in December 2011, and in 2014 the game was remade on the inside of a sphere as a demo for the Oculus Rift
(Minotaur Rescue VR, also in this collection). Llamasoft later left iOS; the games were not updated for 64-bit
devices, were removed from the App Store, and stopped running when iOS 11 dropped 32-bit apps in 2017.

## How to play
- Shoot the rocks: each splits into smaller ones, and a level ends when enough are cleared. Minotaurs drift free of
  broken rocks - fly into them. Each one scores, raises the score multiplier and speeds up the gun.
- Stay out of the sun. It pulls on everything, grows with whatever falls in, and kills at a touch; so does the black
  hole it can become. Enemy ships ram, shoot, lay mines and burst into shrapnel.
- You start with three lives and three shields; a shield takes a hit and comes back after the level. Survival (on the
  level select) gives one life and no shields back.
- The ship turns to where the stick points, thrusts that way and fires that way by itself.

## Controls
- {LS}: steer and thrust - the ship turns to where you push and fires that way by itself
- {START}: pause (and resume)
- {A}: carry on after game over; on the title, start
- Menus: {LS} / d-pad move the red highlight, {A} chooses, {B} goes back a page (or resumes from pause); the stick
  scrolls the text pages
- {BACK}: this collection's menu over the game (Resume, the game's own Back, Restart, settings, Return to launcher)
- Phone as touchscreen (a setting, off by default): a phone on the same Wi-Fi scans the code the launcher shows and
  becomes the iPad's screen - real multi-touch, no picture on the phone, and its tilt if turned on
- Keyboard: no keys for play. The mouse is a finger on the iPad's screen; Esc opens this collection's menu; F11 or
  Alt+Enter switches between fullscreen and a window

## Versions
- **iOS (2011), version 1.0, the iPad's picture** - the App Store game, with this collection's pad layout: the stick
  is the stroking finger of the original. Our settings add direct steering, a top speed that keeps sideways thrust,
  and a turn speed; a bug that turned the ship the long way round through "pointing left" is fixed.

## In this collection
Runs from the original iPad app file (minotaurrescue.ipa, a decrypted copy of the App Store release, version 1.0) in
this project's patched touchHLE, an emulator of early iPhone OS apps. The pad layout, the picture beside the 4:3
screen (here: a glow of the picture's colours on the menus, black in play; black bars as a setting) and the sound
fixes come from Minotaur Project Remastered, folded into this collection in December 2026.

The menu on {BACK} has the game's settings (volume, the look beside the picture, Enhancements on / off - off shows it
as the iPad drew it; for this game also Steering - direct, or the iPad's drag -, Top speed and Turn speed). Saves,
scores and achievements are kept on this machine in userdata\minotaur; OpenFeint and Game Center are switched off and
nothing goes online. The scores and achievements are recorded but this launcher does not show them (Minotaur Project
Remastered's launcher does).

## To check
- Tanks! and Jets! are for two to four players at one touch screen: whether they can be played here (one pad; the
  phone as touchscreen) is not written down.
- The dates: 5 January 2011 is gingerbeardman's and Wikipedia's; the game's own files say 2010 (its copyright year,
  FACTS.txt's heading).
- "Fires that way by itself" and the rules above are Wikipedia's description of the iOS game, not checked in play
  here.
- The Metacritic 73 is as quoted by Wikipedia, not read from Metacritic.
- Whether the turn fix follows the collection's bug_fixes setting or is always on (it is on the options line).
- R3PLAY's date (the essay's show in Blackpool): not looked up.

## Sources
- docs/minotaur/MINOTAUR.md, docs/minotaur/PORTING-NOTES.md (how each game runs, its screens and pad layout)
- docs/minotaur/FACTS.txt (text found inside the games: credits, story, the Minotaur Project essay)
- src/minotaur/minotaur.cpp (each game's options and settings), NOTES.md "The Minotaur Project, folded in"
- src/catalogue.cpp (the date: "gingerbeardman.com: App Store dates"; series)
- https://blog.gingerbeardman.com/2021/03/08/playing-old-llamasoft-iphone-and-ipad-games/ (release dates; iOS 11)
- https://en.wikipedia.org/wiki/Llamasoft and https://en.wikipedia.org/wiki/Jeff_Minter (the Minotaur Project, the
  machine each game stands for, leaving iOS)
- third_party/patches/touchhle 0032, 0047, 0058, 0060, 0061 (the Rescue pad, the turn fix, the handling options, the
  menus' highlight)
- https://en.wikipedia.org/wiki/Minotaur_Rescue (the rules, the modes, Metacritic)
