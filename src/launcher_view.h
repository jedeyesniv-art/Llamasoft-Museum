// launcher_view.h - the launcher's look (owner 2026-12-19: from the Steam key art - the rust red field with scanlines,
// warm white, black for bars and panels, a clean sans; still and quiet): the mosaic, the grid and the list.
// Art: <art dir>\<id>.png (3:4 cover) and <id>_logo.png (tools/launcher_art.py; the play folder's art\).
#pragma once

#include <SDL3/SDL.h>

#include <filesystem>
#include <string>
#include <vector>

namespace lscores { struct Glance; }

namespace lview {

struct Entry {
  std::string id;                  // the game's id (MakeGames): its art and flavour
  std::string title;               // shown when the logo is missing
  std::string line1;               // "1994 - ATARI JAGUAR"
  std::string line2;               // "LLAMASOFT"
  std::string variant;             // the version shown: "^  VIC-20, ENHANCED  v" (Up / Down change it), or empty
  std::string variant_count;       // "1 OF 5"
  std::string art;                 // the cover (<art dir>\<art>.png) when not <id>.png: one per version, crossfaded
  std::string status;              // "", "setup needed", "not installed" ...
  std::vector<std::string> help;   // what to do, shown under the info while selected
  bool ready = true;
  std::string action = "START";    // the hint row's "A  <action>"
  // the list view (owner 2026-12-14: the catalogue's facts)
  std::string variant_name;        // the version shown, plain: "VIC-20" (X changes it), or empty
  int year = 0;                    // its year (the grid's chip; 0: none - MORE LLAMASOFT)
  std::string group;               // its heading in the list, by the sort: "1983", "A", "PLAYED TODAY" ...
  std::string machines;            // short, at the row's right: "VIC-20  C64"
  std::vector<std::string> info;   // the panel's lines: a note, where it was first ...
  std::vector<std::string> releases;   // "VIC-20 1982", run together in the panel
  bool favourite = false;          // on the user's list (Y): a star
  bool can_favourite = true;       // (not the links)
  // The list's info panel, under the facts (the Lightsynth fold, owner 2026-12-14: "the history and manuals can be in
  // the info panel"): paragraphs, word-wrapped; a line starting "\x01" is a heading; "\x02" a line kept as it is (a
  // manual's). The right stick scrolls it (ScrollNotes).
  std::vector<std::string> notes;
};

// The list's notes: scroll by this many lines (the right stick, held: fractions per frame). Reset when the selection
// moves.
void ScrollNotes(float lines);

// The list's documents (launcher_docs.h: the selected game's, a row of small pages): the one picked, or -1 while the
// games have the pad (LS / D goes to them and back).
void SetDocPick(int i);

// The selected game's best scores (launcher_scores.h Look), for the next Draw.
void SetGlance(const lscores::Glance* g);

// The shelves (LB / RB): their names, the one shown. Drawn as a bar under the title in every view.
void SetShelves(const std::vector<std::string>& names, int current);
// The filter and sort in use (Start), shown at the top right: "CAMELS  1980S  A TO Z" ("" = none).
void SetFilterNote(const std::string& note);
// A filter in use: B clears it (the hints say "B  ALL GAMES" instead of "B  QUIT").
void SetBClears(bool clears);
// What the list's Left / Right jump to, by the sort: "YEAR", "LETTER" ... (the hint row).
void SetJumpHint(const std::string& what);

// The views (owner 2026-12-14: grid, mosaic and list - the user's choice; the strip of panels went 2026-12-19).
enum class Layout { Grid, Mosaic, List };
int GridColumns();   // the grid's / mosaic's tiles across (Up / Down step this many; set by the window's shape)
void SetLayout(Layout l);
Layout GetLayout();

// Touch / mouse (owner 2026-12-19: tapping icons on the Deck): what the last Draw put at a point of the picture
// (render output pixels) - a game (its index), a shelf (its index), or one of the hint row's buttons.
enum class HitKind { None, Game, Shelf, Hint, Doc };
enum HintAct { kHintVersion = 1, kHintStart, kHintFavourite, kHintShelfPrev, kHintShelfNext, kHintView, kHintFilter,
               kHintMenu, kHintB, kHintMuseum, kHintDocs, kHintScores };
// The museum's door in the header (the Collection + the museum edition: the walk is there to start).
void SetMuseumDoor(bool there);
struct Hit { HitKind kind = HitKind::None; int index = -1; };
Hit HitAt(float x, float y);
bool CentreOf(HitKind kind, int index, float* x, float* y);   // (tests) the middle of what was drawn for it
// A drag's step: the height of a row of the view shown, in pixels (a drag this far moves the selection a row).
float RowPitch();

// A touchscreen (setting touch_ui: on for Android): the games and the list's text are pulled by a finger and glide on,
// the mosaic has the phone's shape (14 x 4), the version and the view are buttons, the list's cover leaves its text room.
void SetTouch(bool on);
bool Touch();
// Fingers alone (a touchscreen, no pad connected): buttons with words, where a pad has its hints. (setting test_fingers: 1 / 0)
bool Fingers();
void TouchDown(float x, float y);        // (picture pixels) a finger lands: what glides there stops
bool Glided();                           // ... and it did glide (that touch is no tap)
void TouchPull(float dy);                // it has moved this far down
void TouchUp();                          // let go: what it pulled glides on
// The selection was made by a finger: the page stays where it is (else: the selection's place, as ever).
void SetByTouch(bool on);

// Loads the art (missing files are drawn as placeholders); false only without a renderer.
bool Init(SDL_Renderer* ren, const std::filesystem::path& art_dir);
void Shutdown();
void SetEntries(const std::vector<Entry>& entries);

// One frame of the picker. sel = the selected entry, dt = seconds since the last frame; message = a one-line note.
void Draw(SDL_Renderer* ren, int sel, double dt, const std::string& message);

// The start warp for entry i (about 0.7 s); Draw shows it. Warping() is true until it has finished.
void StartWarp(int i);
bool Warping();

// How much the backgrounds and logos move: 1 full, 0.35 reduced, 0 still (the scroll and the warp are unchanged).
void SetMotion(float k);

// An extra button in the hint row (e.g. "Y  ADD TO STEAM"); empty = none.
void SetExtraHint(const std::string& hint);

// A question over the picker (after Draw): the screen dimmed, a panel in entry i's colour with a title, lines, an
// optional progress bar (progress < 0: none) and the buttons ("A  COMPRESS     B  NO").
// The credits page (res/credits.txt's lines), scrolled `scroll` pixels; returns the furthest scroll there is.
float DrawCredits(SDL_Renderer* ren, const std::vector<std::string>& lines, float scroll);
// Which half of a prompt's row of buttons a point is on (picture pixels): 0 the first (A), 1 the second (B), -1 neither.
int PromptHit(float x, float y);
void DrawPrompt(SDL_Renderer* ren, int i, const std::string& title, const std::vector<std::string>& lines,
                const std::string& buttons, float progress = -1.f);

// The screen under a starting game: its logo and "STARTING ..." on black.
void DrawStarting(SDL_Renderer* ren, int i, const std::string& text);

}  // namespace lview
