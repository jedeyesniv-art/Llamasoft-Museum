// scores_online.h - the high scores everyone shares (owner 2026-12-27; the server: server/scores). Off until the player
// turns it on (setting online_scores; the launcher's online high scores page): then the best run on each board goes up,
// from the launcher only - after a game, and when it starts; what could not be sent is sent the next time. Looking at
// the boards sends nothing about the player. All of it on a thread of its own.
//
// A player is a random key made here once and kept in <userdata>\scores_online.txt (never shown), with what was sent.
#pragma once
#include <cstdint>
#include <filesystem>
#include <map>
#include <string>
#include <vector>

namespace online {

struct Best { std::string board; int64_t score = 0, time = 0; std::string version; bool low = false; };   // low: a time, the least the best
struct Row { int64_t score = 0, time = 0; std::string name; bool you = false; };
using Boards = std::map<std::string, std::vector<Row>>;   // best first

// address "": there is none (Ready false; nothing here does anything).
void Init(const std::string& address, const std::filesystem::path& userdata);
bool Ready();
void Close();   // the program ends: not waited for longer than a moment

void Send(const std::string& name, std::vector<Best> best);   // those better than what was sent before; the name when it is new
void Forget();                                                // everything of ours off the server, and a new key

enum class State { None, Asking, Here, NoAnswer };
State Look(const std::string& games, Boards* out);   // "gridrunner" or "andes_attack,defenda": asked for the first time, then as it is
void Again(const std::string& games);                // asked for again

enum class Said { Nothing, Sent, NameRefused, Blocked, Forgotten, NotForgotten };
Said News();   // once each, for a message
}  // namespace online
