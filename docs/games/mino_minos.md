# Caverns of Minos

- id: mino_minos
- year: 2012
- machines: iOS (iPhone, iPad)
- by: Jeff Minter and Ivan Zorzin (Llamasoft)

## Summary
Fly down a cavern on thrusters, fetch what lies at the bottom and bring it back up to the Mothersheep

## Plaque
A cave-flying game in the manner of Caverns of Mars and Lunar Lander. The ship falls under gravity and is held up by
its thruster; it must reach the cavern floor, collect its prize and climb back out, landing softly beside stranded
minotaurs on the way. On the iPad the guns were aimed by tilting it.

## About
Caverns of Minos is a scrolling shooter flown on a thruster. The ship does not sink at a fixed speed: gravity pulls it
down and thrust slows it or lifts it. The aim is to go down to the bottom of the cavern, avoiding or shooting what
lives there, pick up the object waiting on the floor and carry it back up to the Mothersheep at the top. Minotaurs
stand on ledges along the way; landing beside one rescues it, and the gentler the landing the larger the bonus.

Its chief model is Caverns of Mars (Atari 8-bit, 1981), with parts of Lunar Lander and Oids, and within the Minotaur
Project it is the game that stands for the Atari 8-bit computers. The ship fires all the time, and on the iPad the
player turned the device like a wheel to swing the line of fire. Four ships (Novice, Pilot, Warrior, Commander) change
how it handles, from side-to-side movement with a strong shield to a ship that turns and thrusts where it points.

The game was announced on Llamasoft's blog on 12 January 2012 and released a week later. Pocket Gamer called it "an
accomplished shooter" while warning that it "is just plain weird"; Arcade Life's review, as quoted by Wikipedia, was
warmer.

## How to play
- Thrust against gravity to control the fall; go down, take the object from the cavern floor, and climb back to the
  Mothersheep at the top.
- The ship fires by itself. Swing the fire with the right stick to clear what is in the way.
- Land beside a minotaur to rescue it - slowly: a hard landing costs shield, a smooth one earns a bonus.
- Watch the Shield and Fuel bars.
- On the game's menu, choose the cavern and the difficulty; the INFO pages explain the ships.

## Controls
- {LS}: steer
- {RS} left / right: swing the line of fire (the iPad's tilt)
- {RT} or {A}: thrust - {RT} by how far it is pulled
- {START}: pause (and resume)
- Menus, INFO pages and pause: {LS} / d-pad move the red highlight, {A} chooses, {B} is DONE or resume
- {BACK}: this collection's menu over the game (Resume, the game's own Back, Restart, settings, Return to launcher)
- Phone as touchscreen (a setting, off by default): a phone on the same Wi-Fi scans the code the launcher shows and
  becomes the iPad's screen - real multi-touch, no picture on the phone, and its tilt if turned on
- Keyboard: no keys for play. The mouse is a finger on the iPad's screen; Esc opens this collection's menu; F11 or
  Alt+Enter switches between fullscreen and a window

## Versions
- **iOS (2012), the iPad's picture** - the App Store game. Steering goes through the game's own iCade joystick
  support; the tilt is on the right stick as a wheel of 40 degrees each way.

## In this collection
Runs from the original iPad app file (cavernsofminos.ipa, a decrypted copy of the App Store release) in this project's
patched touchHLE, an emulator of early iPhone OS apps. The pad layout, the picture beside the 4:3 screen (here: the
cavern's own walls carried on to the screen's edges, scrolling with the picture; black bars as a setting) and the
sound fixes come from Minotaur Project Remastered, folded into this collection in December 2026.

The menu on {BACK} has the game's settings (volume, the look beside the picture, Enhancements on / off - off shows it
as the iPad drew it; for this game also Stick dead zone). Saves, scores and achievements are kept on this machine in
userdata\minotaur; OpenFeint and Game Center are switched off and nothing goes online. The scores and achievements are
recorded but this launcher does not show them (Minotaur Project Remastered's launcher does).

## To check
- The release date: 19 January 2012 (gingerbeardman, used by the launcher), 18 January (Wikipedia's Caverns of Minos
  page) or 27 January (Wikipedia's Llamasoft page).
- The menu's buttons after the red highlight came in: the first layout had {X} = INFO and d-pad = difficulty; whether
  those still work is not written down.
- Fuel: the bars are named in the notes, the rule (what uses fuel, what refills it) is not.
- The app's version number was not noted.
- An open note in PORTING-NOTES ("Minos sound log", 2026-11-14) may mean a sound fault is still being looked at.

## Sources
- docs/minotaur/MINOTAUR.md, docs/minotaur/PORTING-NOTES.md (how each game runs, its screens and pad layout)
- docs/minotaur/FACTS.txt (text found inside the games: credits, story, the Minotaur Project essay)
- src/minotaur/minotaur.cpp (each game's options and settings), NOTES.md "The Minotaur Project, folded in"
- src/catalogue.cpp (the date: "gingerbeardman.com: App Store dates"; series)
- https://blog.gingerbeardman.com/2021/03/08/playing-old-llamasoft-iphone-and-ipad-games/ (release dates; iOS 11)
- https://en.wikipedia.org/wiki/Llamasoft and https://en.wikipedia.org/wiki/Jeff_Minter (the Minotaur Project, the
  machine each game stands for, leaving iOS)
- third_party/patches/touchhle 0025, 0048, 0053, 0058, 0061 (the Minos pad, the tilt, the wall bars, the menus)
- https://en.wikipedia.org/wiki/Caverns_of_Minos (the rules, the ships, the influences, the reviews quoted)
