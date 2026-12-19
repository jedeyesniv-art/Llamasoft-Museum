# Gridrunner++

- id: grpp
- year: 2002
- machines: PC (Windows)
- by: Jeff Minter (Llamasoft)

## Summary
Gridrunner's return in 2002: a faster game on a scrolling grid, here in its Enhanced Edition

## Plaque
Gridrunner++ brought the series back after more than a decade. Jeff Minter wrote it in 2002 on the framework of his
Pocket PC games and sold it as shareware from Llamasoft's website. It is shown here in the Enhanced Edition, a
modern rebuild with sharp vector graphics and the original look side by side.

## About
Gridrunner++ is a vertical shooter on a grid that scrolls. The ship fires by itself; the player's work is to move,
and to use the bomb. Wikipedia's account of the series describes its retro sprite-based look and a faster pace than
the earlier games. Minter's sheepies make their appearance here: among the game's announcements is "Sheepie Save!".

It was the first Gridrunner since Super Gridrunner on the Atari ST and Amiga. Minter built it on the framework he
had made for his Pocket PC games, Deflex and Hover Bovver 2; according to his own history of Gridrunner, as this
project's notes record it, it proved too slow for the handheld and was finished for the PC only. It was a shareware
download from Llamasoft's site. Its ideas were carried into Gridrunner Revolution (2009), which began as
"Gridrunner+++".

The version here is the Enhanced Edition: the same game rebuilt as a native program for today's
machines. It offers Enhanced graphics - glowing vector beams and a grid drawn at the display's resolution - or
Original graphics, which keep the look of the 2002 game. It contains the standard game and the Arse on Fire
Special Edition, each with its own campaign and records, an Endurance mode, profiles, and replays of every run.

## How to play
- The ship fires automatically. Move and dodge.
- The bomb is for emergencies.
- In Arse on Fire there is also a secondary fire.
- Select Play, set the starting level with left / right, then press down to reach Start. Starting levels follow
  your profile's progress.
- After a game you are asked whether to save its replay.

## Controls
- {LS} / d-pad: move the ship; move through the menus
- {A}: confirm; in play, the bomb
- {B}: secondary fire (Arse on Fire only)
- {X}: choose an alternate craft, once unlocked
- {START}: pause (the game's own pause menu; Exit there ends the run)
- {BACK}: our menu (resume, return to the launcher)
- Keyboard: arrows move, Enter confirms, Space the bomb, Shift secondary fire, Tab alternate craft, Esc or P
  pause, F11 fullscreen / window
- Mouse: moves the ship in play; left button secondary fire, right button the bomb

## Versions
- **Standard** - Gridrunner++ as released in 2002, in the Enhanced Edition.
- **Arse on Fire Special Edition** - the game's second edition, with secondary fire; its own campaign and records.

The launcher shows one tile; the version button switches between the two, and the game opens in that edition.

## In this collection
- The program is Frogacuda's Gridrunner++ Enhanced Edition 1.2.0, built here from his source with four small
  patches of ours: it opens in the edition chosen on the tile and starts fullscreen, closes cleanly when the
  launcher asks, runs on desktop OpenGL where OpenGL ES is missing, and can be shown in the museum. Its menus,
  options, pause and controls are his.
- Profiles, records and replays are kept in this collection's save folder.
- It has no volume setting of its own, so the launcher's master volume does not reach it.
- Original games, artwork, audio and text are Llamasoft's; the port's own code is under the 0BSD licence.

## To check
- That Gridrunner++ was PC only. The catalogue cites Jeff's history of Gridrunner (minotaurproject.co.uk) for "too
  slow on the Pocket PC"; that page could not be fetched for this draft. Wikipedia's Jeff Minter article counts it
  among the Pocket PC games, and one search result says "released in 2002 for Mac and Windows".
- What the Arse on Fire Special Edition was and when it appeared: only its name and its secondary fire are in the
  sources read.
- What Endurance mode is in this game (for Gridrunner 2018, Steam's page says "no extra lives").
- The rules of the Sheepie Save: taken from Wikipedia's description of Gridrunner Revolution and the Enhanced
  Edition's "Sheepie Save!" announcement; not described for this game in any source read.
- {X} is "next version" in the launcher but an in-game button here: no clash, but worth a look on the codex page.
- Whether the museum's Pocket PC exhibit of this game (PLAN.md) should be mentioned.

## Sources
- src/catalogue.cpp (2002; "ENHANCED EDITION BY FROGACUDA"; the note on the Pocket PC framework),
  src/launcher.cpp (tile, the two editions, how it is started, our menu over it)
- docs/gridrunner/NOTES.md, "Gridrunner++" (the edition and version, the build, our patches, saves) and "Our menu
  over Gridrunner++ too"; docs/gridrunner/GRIDRUNNER.md; third_party/patches/grpp (the four patches)
- third_party/grpp/README.md (the Enhanced Edition's own readme: editions, Endurance, graphics modes, replays,
  controls, rights)
- NOTES.md, "The catalogue" (PC only, 2002) and "Master volume for every game" (the exception)
- https://en.wikipedia.org/wiki/Gridrunner (Gridrunner++: 2002, shareware download, sprite-based, faster, scrolling
  field; Super Gridrunner the last entry for over a decade)
- https://en.wikipedia.org/wiki/Gridrunner_Revolution (begun as Gridrunner+++; the sheepie save)
- https://en.wikipedia.org/wiki/Jeff_Minter ("Gridrunner++ (PC, 2002)"; the Pocket PC games)
- https://github.com/Frogacuda/Gridrunner-Enhanced-Edition (named in docs/gridrunner/GRIDRUNNER.md as the link to
  credit; not fetched)
