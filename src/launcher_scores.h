// launcher_scores.h - THE HIGH SCORES in the launcher (owner 2026-12-27): every game's boards, over the launcher - Back >
// High scores, or H. Three kinds of source, all read, never written: the score log (src/scores.h: the 8-bit games),
// touchHLE's (the Minotaur games), and the tables other games save themselves (each format a reader in the .cpp).
#pragma once

#include <SDL3/SDL.h>

#include <filesystem>
#include <string>
#include <utility>
#include <vector>

#include "scores_online.h"

namespace lscores {

struct Row { std::string score, name, when, note; bool you = false; };   // you: online, yours
struct Board { std::string name; std::vector<Row> rows; };   // best first

// base: the launcher's folder; udir: its userdata; tempest: the Tempest programs' userdata.
void Init(SDL_Renderer* ren, const std::filesystem::path& base, const std::filesystem::path& udir,
          const std::filesystem::path& tempest);
// A tile's boards that hold a score (read afresh each time).
std::vector<Board> For(const std::string& tile);
// Does the collection know where this tile's scores are?
bool Kept(const std::string& tile);

// The boards that are online too, each {the server's name for it, 1: the least is the best} (server/scores/boards.js).
std::vector<std::pair<std::string, bool>> OnlineBoards();
// This copy's best on each of them, for sending (src/scores_online.h): not player two's, another name's, or a run from a
// save state or slowed down.
std::vector<online::Best> Bests(const std::string& name);

// THE GLANCE (owner 2026-12-27: "a way of encouraging score chasing"): the selected game's best scores while the
// launcher rests on it - one at a time in the bar of the grid and the mosaic, the version's top three in the List's panel.
struct Slide { std::string head, board, score, name, note; };   // no score: `name` says so
struct Card { std::string board; std::vector<Row> rows; bool table = false, online = false, top = false; Row best; };   // best: online's; top: it is yours
struct Glance {
  bool kept = false;            // this game's scores are known to the collection
  std::vector<Slide> slides;    // the chosen version's boards first
  std::vector<Card> cards;      // the chosen version's alone
  int slide = 0, card = 0;      // the ones shown now, and how far they are faded in
  float slide_a = 0, card_a = 0;
};
// Each frame. version: an 8-bit version's id, or "" and the edition's name; share: the online best too (asked for only
// after resting on a game).
const Glance& Look(const std::string& tile, const std::string& version, const std::string& edition, bool share, double dt);
void Reread(bool online);   // a game was played; online: scores went up

//   Y   everyone's / yours     X   the name and sharing (WantsPage: the launcher's page)
//   LB / RB   the game before / after with scores     left / right   its boards     up / down   scroll     B   back
bool IsOpen();
void Open(const std::vector<std::pair<std::string, std::string>>& tiles, const std::string& tile);   // {id, title}, shown order
void Close();
bool WantsPage();   // X was pressed (once)
void HandleEvent(const SDL_Event& e, bool live);
void Draw(double dt, SDL_Gamepad* pad, bool keys);
std::string State();      // (tests) "gridrunner board 1/3 rows 5 first 12340"
std::string Dump(const std::vector<std::string>& tiles);   // (tests) every board, as text

}  // namespace lscores
