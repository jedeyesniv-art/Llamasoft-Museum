// launcher_docs.h - THE GAMES' DOCUMENTS in the launcher (owner 2026-12-23: "the launcher has its text showing in the
// List view, could we add the docs to that also?"): the manuals, instruction sheets, newsletters and articles the
// museum shows (tools/museum/documents.py: <tile>.json, <tile>\<id>\01.webp ..., <tile>\<id>.txt). The List view draws
// them as a row of small pages (launcher_view.cpp ListBody); this has the lists, the pictures and the reader over the
// launcher. Found beside the launcher in museum\files\documents (the museum edition: one copy for both) or documents
// (the Collection alone), in the repo in Museum\documents.
#pragma once

#include <SDL3/SDL.h>

#include <filesystem>
#include <string>
#include <utility>
#include <vector>

namespace ldocs {

struct Doc {
  std::filesystem::path path;                // its pages' folder, or (words) its .txt
  std::string kind, about;                   // "Instruction sheet", "Commodore 64, Llamasoft, 1983"
  std::vector<std::pair<int, int>> pages;    // each page's size; empty: words
};

void Init(SDL_Renderer* ren, const std::filesystem::path& base);
void Shutdown();
// A game's documents (none: empty), read once.
const std::vector<Doc>& For(const std::string& id);
// A document's small picture (nullptr: words, or missing), about 240 pixels high.
SDL_Texture* Thumb(const Doc& d);

// The reader, over the launcher while it is open: a scan's pages one at a time, an article's words down a panel.
//   LB / RB, the d-pad   the page before / after     LT / RT, the wheel   further out / closer
//   a stick, a drag      move the page or the words  B, L3                back
bool IsOpen();
void Open(const Doc& d, const std::string& game);
void Close();
void HandleEvent(const SDL_Event& e, bool live);                  // live: its keys / buttons are ours just now
void Draw(double dt, SDL_Gamepad* pad, bool keys);                // the held sticks and keys, then the picture
bool Ready();                                                     // (tests) the page shown is there
std::string State();                                              // (tests) "page 2/16 zoom 1.50"

}  // namespace ldocs
