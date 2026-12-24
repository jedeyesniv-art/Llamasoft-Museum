# The games' text (docs/games)

One Markdown file per launcher tile: `docs/games/<tile id>.md` (the ids: `llamasoft.exe --list-tiles=FILE`). The
launcher's codex page and the museum's plaques read these files; the owner edits them for the second draft.
First draft: 2026-12-19 onward (PLAN.md "The launcher's overhaul").

IN THE LAUNCHER (2026-12-20): the list view's info panel, under the cover (src/games_text.cpp), shows About, How to
play, Controls, Versions and In this collection - in place of the older notes they cover (the catalogue's how to
play, the Tempest and Lightsynth history cards; a Lightsynth manual still follows). NEVER SHOWN: To check and Sources
(owner: "notes about questions on the sources, we should not include those in the launcher") - so a question belongs
in To check, never in the shown parts. Controls: a line with a {TOKEN} shows only while a pad is connected, a
"Keyboard:" line only while none is; a short line ending ":" is a small heading (dropped when nothing under it is
shown). The launcher reads docs/games from the repo (an edit shows at the next start); a play folder gets games\
from `python -I tools/games_text.py ship OUT` (tools/package_collection.ps1 runs it), the two hidden parts taken out
of the files. Tests: llamasoft.exe --set=view=list --select=N --notes-scroll=LINES [--set=test_notes_pad=1|0].

To read them all in one go: `python -I tools/games_text.py join` writes `docs/games/ALL.md` (in release order).

## The format (keep the headings exactly; a part with nothing to say keeps its heading and says "None.")

```markdown
# Traxx

- id: traxx
- year: 1982
- machines: VIC-20
- by: Jeff Minter (Llamasoft)

## Summary
One sentence, at most 110 characters, no full stop needed. Shown in lists and on the museum's plaques.

## Plaque
One paragraph of 40 - 60 words for a sign beside the exhibit: what it is and why it matters.

## About
Two or three paragraphs: what the game is, how it plays, where it sits in Llamasoft's history.

## How to play
The aim and the rules that matter in a few short paragraphs or bullets - what a new player needs in the first minute.

## Controls
Our pad and keyboard only (how this collection plays it), one control a line:
- {LS} / d-pad: move
- {A}: fire
- Keyboard: arrows move, Space fires
Per version only where versions differ ("VIC-20, enhanced:" as a sub-list).

## Versions
- **VIC-20 (1983), enhanced** - what this version is and what ours adds.
- **VIC-20 (1983), original** - ...

## In this collection
What is particular to how the game is here: the file's origin, fixes, the Enhanced switch, what is not included.

## To check
- Anything the writer was not sure of, one a line, for the owner. "None." if nothing.

## Sources
- Where each fact came from: a file in this repo (path), a manual, a web page (URL), Jeff Minter's own writing.
```

## Rules
- A PUBLIC PROJECT (owner 2026-12-20: "natural and as authoritative as we can be"): never "the owner", "the repo" or
  this project's working files in the text - say what a file is (a clean copy, the same byte for byte as ...), cite
  the outside source itself (Spectrum Computing records ...), and leave out who decided what. A repo path belongs only
  in Sources.
- Voice: a plain museum guide. British spelling. No hype, no "legendary", no exclamation marks. Present tense for
  what the game is, past for its history. Say what is known; mark what is not (To check).
- Controls: BOTH the pad's and the keyboard's, in their own lists - the launcher's page shows the pad's when a pad is
  connected and the keyboard's when none is (owner 2026-12-19). The pad names as the launcher's tokens - {A} {B} {X} {Y} {LB} {RB} {LT} {RT} {LS} {RS} {START} {BACK} -
  they are shown as the glyphs of the pad in use. Only this collection's controls, never the original machine's keys.
- Every fact has a source. Nothing invented: a date, a sales figure, a quotation needs its page or file.
- Quotations of Jeff Minter: short, exact, with the source.
- Credit Frogacuda by that name.
- Wrap lines at about 118 characters, as the repo's other documents.
