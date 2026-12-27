// launcher_scores.h - THE HIGH SCORES in the launcher (owner 2026-12-27): every game's boards, over the launcher - Back >
// High scores, or H. Three kinds of source, all read, never written: the score log (src/scores.h: the 8-bit games),
// touchHLE's (the Minotaur games), and the tables other games save themselves (each format a reader in the .cpp).
#pragma once

#include <SDL3/SDL.h>

#include <filesystem>
#include <string>
#include <utility>
#include <vector>

namespace lscores {

struct Row { std::string score, name, when, note; };
struct Board { std::string name; std::vector<Row> rows; };   // best first

// base: the launcher's folder; udir: its userdata; tempest: the Tempest programs' userdata.
void Init(SDL_Renderer* ren, const std::filesystem::path& base, const std::filesystem::path& udir,
          const std::filesystem::path& tempest);
// A tile's boards that hold a score (read afresh each time).
std::vector<Board> For(const std::string& tile);
// Does the collection know where this tile's scores are?
bool Kept(const std::string& tile);

//   LB / RB   the game before / after with scores     left / right   its boards     up / down   scroll     B   back
bool IsOpen();
void Open(const std::vector<std::pair<std::string, std::string>>& tiles, const std::string& tile);   // {id, title}, shown order
void Close();
void HandleEvent(const SDL_Event& e, bool live);
void Draw(double dt, SDL_Gamepad* pad, bool keys);
std::string State();   // (tests) "gridrunner board 1/3 rows 5 first 12340"
std::string Dump(const std::vector<std::string>& tiles);   // (tests) every board, as text

}  // namespace lscores
