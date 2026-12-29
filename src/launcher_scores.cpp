// launcher_scores.cpp - the high scores in the launcher; see launcher_scores.h.
#include "launcher_scores.h"

#include <algorithm>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <ctime>
#include <fstream>
#include <functional>
#include <iterator>
#include <map>

#include "games8.h"
#include "launcher_view.h"
#include "minotaur/minotaur.h"
#include "sansfont.h"
#include "scores.h"
#include "settings.h"

namespace fs = std::filesystem;

namespace lscores {
namespace {

using sans::Col;
constexpr Col kInk{250 / 255.f, 238 / 255.f, 214 / 255.f};   // (launcher_view.cpp's colours)
constexpr Col kDark{24 / 255.f, 20 / 255.f, 18 / 255.f};
constexpr Col kDim{200 / 255.f, 188 / 255.f, 168 / 255.f};
constexpr Col kHead{236 / 255.f, 140 / 255.f, 74 / 255.f};
constexpr float kFoot = 72, kRow = 50;   // in 1080ths of the height
constexpr size_t kMost = 50;             // rows a board shows

SDL_Renderer* g_ren = nullptr;
fs::path g_base, g_udir, g_tempest;

// ---- numbers, names, dates ----
struct Entry { int64_t score = 0; std::string name; int64_t time = 0; std::string note; };

std::string Digits(int64_t n) {   // 1234567 -> 1,234,567
  std::string s = std::to_string(n);
  for (int i = int(s.size()) - 3; i > 0; i -= 3) s.insert(size_t(i), ",");
  return s;
}
std::string Hundredths(int64_t n) {
  char s[40];
  std::snprintf(s, sizeof s, "%lld:%02lld:%02lld.%02lld", (long long)(n / 360000), (long long)(n / 6000 % 60),
                (long long)(n / 100 % 60), (long long)(n % 100));
  return s;
}
std::string Date(int64_t t) {
  if (t <= 0) return "";
  const std::time_t tt = std::time_t(t);
  std::tm tm{};
#ifdef _WIN32
  if (localtime_s(&tm, &tt) != 0) return "";
#else
  if (!localtime_r(&tt, &tm)) return "";
#endif
  char s[40];
  std::strftime(s, sizeof s, "%d %b %Y", &tm);
  return s[0] == '0' ? s + 1 : s;
}
std::string Name(const uint8_t* p, size_t n) {   // a name from a game's file: up to n characters, as far as it is text
  std::string s;
  for (size_t i = 0; i < n && p[i] >= 32 && p[i] < 127; ++i) s += p[i] == '_' ? ' ' : char(p[i]);
  while (!s.empty() && s.back() == ' ') s.pop_back();
  return s;
}
std::string Clock(int64_t s) {   // seconds: 1:05, 1:02:03
  char t[40];
  if (s >= 3600) std::snprintf(t, sizeof t, "%d:%02d:%02d", int(s / 3600), int(s / 60 % 60), int(s % 60));
  else std::snprintf(t, sizeof t, "%d:%02d", int(s / 60), int(s % 60));
  return t;
}
Board Make(const std::string& name, std::vector<Entry> e, bool times = false, bool clock = false) {   // clock: the least first
  std::stable_sort(e.begin(), e.end(), [clock](const Entry& a, const Entry& b) { return clock ? a.score < b.score : a.score > b.score; });
  Board b{name, {}};
  for (const Entry& x : e)
    if (x.score > 0 && b.rows.size() < kMost) b.rows.push_back({clock ? Clock(x.score) : times ? Hundredths(x.score) : Digits(x.score), x.name, Date(x.time), x.note});
  return b;
}

// ---- the games' own files ----
using Bytes = std::vector<uint8_t>;
Bytes ReadFile(const fs::path& p) {
  std::ifstream f(p, std::ios::binary);
  return Bytes(std::istreambuf_iterator<char>(f), {});
}
// Rows of 8 digits (characters) and a name, one after another, while they are that.
std::vector<Entry> EightDigits(const Bytes& b, size_t at, size_t rows, size_t name, size_t skip = 0) {
  std::vector<Entry> out;
  for (size_t r = 0; r < rows; ++r, at += 8 + name + skip) {
    if (at + 8 + name > b.size()) break;
    int64_t n = 0;
    for (int i = 0; i < 8; ++i) {
      if (b[at + i] < '0' || b[at + i] > '9') return out;
      n = n * 10 + (b[at + i] - '0');
    }
    out.push_back({n, Name(&b[at + 8], name), 0, ""});
  }
  return out;
}
uint32_t Be16(const Bytes& b, size_t at) { return at + 2 <= b.size() ? uint32_t(b[at]) << 8 | b[at + 1] : 0; }
uint32_t Be32(const Bytes& b, size_t at) { return Be16(b, at) << 16 | Be16(b, at + 2); }

// Llamazap (YAKKY.DA): from $A0, five rows of 8 digits (a byte each, 0..9), 20 characters, 4 empty.
std::vector<Entry> Llamazap(const Bytes& b) {
  std::vector<Entry> out;
  for (size_t at = 0xA0; at + 32 <= b.size() && out.size() < 5; at += 32) {
    int64_t n = 0;
    for (int i = 0; i < 8; ++i) {
      if (b[at + i] > 9) return out;
      n = n * 10 + b[at + i];
    }
    out.push_back({n, Name(&b[at + 8], 20), 0, ""});
  }
  return out;
}
// Defender 2000's cartridge memory: a word, then a table of four for each mode - the score (a long) and 6 characters.
std::vector<Board> D2k(const Bytes& b) {
  std::vector<Board> out;
  if (b.size() < 122) return out;
  size_t at = 2;
  for (const char* mode : {"Classic", "Plus", "Defender 2000"}) {
    std::vector<Entry> e;
    for (int r = 0; r < 4; ++r, at += 10) {
      std::string name = Name(&b[at + 4], 6);
      while (!name.empty() && (name.back() == '.' || name.back() == '>')) name.pop_back();   // (letters not entered)
      e.push_back({int64_t(Be32(b, at)), name, 0, ""});
    }
    out.push_back(Make(mode, e));
  }
  return out;
}
// Tempest 2000's cartridge memory, 64 words, a long's low word first: from byte $24 ten of {three letters and a byte,
// the score}, the worst first. Word 63 = $6510 once the game has saved.
std::vector<Entry> T2k(const Bytes& b) {
  std::vector<Entry> out;
  if (b.size() < 128 || Be16(b, 126) != 0x6510) return out;
  for (size_t at = 0x24; at < 0x24 + 80; at += 8) {
    const uint8_t name[3] = {b[at + 2], b[at + 3], b[at]};
    out.push_back({int64_t(Be16(b, at + 6)) << 16 | Be16(b, at + 4), Name(name, 3), 0, ""});
  }
  return out;
}
std::vector<Entry> T3k(const fs::path& p) {   // t3k_scores.cpp's file: "score|name"
  std::vector<Entry> out;
  std::ifstream f(p);
  for (std::string l; std::getline(f, l);) {
    const size_t bar = l.find('|');
    if (l.empty() || l[0] == '#' || bar == std::string::npos) continue;
    while (!l.empty() && (l.back() == '\r' || l.back() == ' ')) l.pop_back();
    out.push_back({std::atoll(l.c_str()), l.size() > bar ? l.substr(bar + 1) : "", 0, ""});
  }
  return out;
}
// TxK's save (txk_main.cpp FixBoards; the PC beta's is the same): boards marked SCOREL0, ten rows of {score, rank, name}.
std::vector<Board> Txk(const Bytes& b, const std::string& where) {
  std::vector<Board> out;
  static const char kMark[8] = "SCOREL0";
  const char* const names[] = {"Classic", "Pure", "Survival"};
  for (int n = 0; n < 3; ++n) {
    const size_t at = 8 + size_t(n) * 0x134;
    if (at + 0x134 > b.size() || std::memcmp(&b[at], kMark, 8) != 0) break;
    std::vector<Entry> e;
    for (size_t r = 0; r < 10; ++r) {
      const uint8_t* row = &b[at + 0x1c + r * 0x1c];
      const int32_t s = int32_t(uint32_t(row[0]) | uint32_t(row[1]) << 8 | uint32_t(row[2]) << 16 | uint32_t(row[3]) << 24);
      if (s > 0 && s < 100000000) e.push_back({s, Name(row + 8, 16), 0, ""});   // (more: not a real one, FixBoards)
    }
    out.push_back(Make(where + names[n], e));
  }
  return out;
}
// Gridrunner++ and Hover Bovver 2 (hst.txt): "name score(hex)" pairs; the first ten are the table (the rest: each
// level's best, and progress).
std::vector<Entry> Hst(const fs::path& p) {
  std::vector<Entry> out;
  std::ifstream f(p);
  for (std::string name, hex; out.size() < 10 && f >> name >> hex;) {
    char* end = nullptr;
    const int64_t n = std::strtoll(hex.c_str(), &end, 16);
    if (*end) break;
    std::replace(name.begin(), name.end(), '_', ' ');
    out.push_back({n, name, 0, ""});
  }
  return out;
}

// ---- the Minotaur games: touchHLE_scores.txt - time, app, board, score, player (touchHLE's src/scores.rs) ----
struct IosBoard { const char* app; const char* id; const char* name; bool times = false; };
constexpr IosBoard kIosBoards[] = {   // (Minotaur Project Remastered's names, in its order)
    {"uk.co.llamasoft.minorescue", "585754", "Rescue Frenzy"},
    {"uk.co.llamasoft.minorescue", "585804", "Rescue Frenzy, Survival"},
    {"uk.co.llamasoft.minorescue", "585784", "Deep Space Madness"},
    {"uk.co.llamasoft.minorescue", "585814", "Deep Space Madness, Survival"},
    {"uk.co.llamasoft.gridrunner", "1082877", "Pure"},
    {"uk.co.llamasoft.gridrunner", "1082887", "Casual"},
    {"uk.co.llamasoft.gridrunner", "1082907", "C64"},
    {"uk.co.llamasoft.gridrunner", "1082897", "VIC-20"},
    {"uk.co.llamasoft.gridrunner", "gr_survival", "Survival"},
    {"uk.co.llamasoft.minotron", "650464", "Standard"},
    {"uk.co.llamasoft.minotron", "650474", "Assisted"},
    {"uk.co.llamasoft.minotron", "650484", "Simplified"},
    {"uk.co.llamasoft.minotron", "650494", "Hard"},
    {"uk.co.llamasoft.minotron", "652084", "Standard endurance"},
    {"uk.co.llamasoft.minotron", "652094", "Assisted endurance"},
    {"uk.co.llamasoft.minotron", "652104", "Simplified endurance"},
    {"uk.co.llamasoft.minotron", "652114", "Hard endurance"},
    {"uk.co.llamasoft.deflex", "802141", "Total"},
    {"uk.co.llamasoft.Goat", "889727", "High score"},
    {"uk.co.llamasoft.minos", "1043387", "Novice"},
    {"uk.co.llamasoft.minos", "1043397", "Pilot"},
    {"uk.co.llamasoft.minos", "1043407", "Warrior"},
    {"uk.co.llamasoft.minos", "1043417", "Commander"},
    {"uk.co.llamasoft.tp", "1121587", "High score"},
    {"uk.co.llamasoft.sf", "sow_lb3", "Both oxen"},
    {"uk.co.llamasoft.sf", "sow_lb1", "Caprichoso"},
    {"uk.co.llamasoft.sf", "sow_lb2", "Garantido"},
    {"uk.co.llamasoft.sf", "sow_lb4", "Pure"},
    {"co.uk.llamasoft.Grunt", "PureScore", "Pure score"},
    {"co.uk.llamasoft.Grunt", "LifetimeScore", "Lifetime score"},
    {"co.uk.llamasoft.Grunt", "PureTime", "Pure time", true},
    {"co.uk.llamasoft.Grunt", "LifetimeTime", "Lifetime time", true},
};
int DeflexLevel(const std::string& board) {   // its 52 levels' boards, in the game's order; 0: not one
  static const int first[] = {803016, 803656, 803026, 803036, 803046, 803056, 803066, 803136, 803146, 803226, 803236, 803246, 803256};
  const int id = std::atoi(board.c_str());
  for (int k = 0; k < int(std::size(first)); ++k)
    if (first[k] == id) return k + 1;
  return id >= 803266 && id <= 803646 && (id - 803266) % 10 == 0 ? 14 + (id - 803266) / 10 : 0;
}
std::vector<std::pair<std::string, Entry>> IosLines() {   // {app, its score; `note`: the board}
  std::vector<std::pair<std::string, Entry>> out;
  std::ifstream f(g_udir / "minotaur" / "touchHLE_scores.txt", std::ios::binary);
  for (std::string l; std::getline(f, l);) {
    std::vector<std::string> v(1);
    for (char c : l) {
      if (c == '\t') v.emplace_back();
      else if (c != '\r') v.back() += c;
    }
    if (v.size() >= 4) out.push_back({v[1], {std::atoll(v[3].c_str()), v.size() > 4 ? v[4] : "", std::atoll(v[0].c_str()), v[2]}});
  }
  return out;
}
// Is this name on a score the player's own: theirs now, the one before the launcher had one for all, or none yet?
bool Mine(const std::string& n, const std::string& name) {
  return n.empty() || n == "Player" || n == name || n == settings::Str("mino_player", "");
}
// Deflex keeps a score a level: shown and sent as one, the best of each level added up (owner 2026-12-29: 52 boards said
// nothing). One a player, whatever they were called; its time: when it last grew. `note`: how many levels.
constexpr const char* kDeflex = "uk.co.llamasoft.deflex";
constexpr const char* kDeflexTotal = "802141";   // (the game's own board for it, which it has not been seen to send)
std::vector<Entry> DeflexTotals(const std::string& name) {
  struct Sum { std::map<int, int64_t> best; std::string name; int64_t time = 0, sent = 0; };
  std::map<std::string, Sum> by;   // "": the player
  for (const auto& [app, e] : IosLines()) {
    const int n = app == kDeflex ? DeflexLevel(e.note) : 0;
    if (app != kDeflex || e.score <= 0 || (!n && e.note != kDeflexTotal)) continue;
    Sum& s = by[Mine(e.name, name) ? "" : e.name];
    if (s.name.empty() || (e.name != "Player" && !e.name.empty())) s.name = e.name;
    int64_t& best = n ? s.best[n] : s.sent;
    if (e.score > best) best = e.score, s.time = std::max(s.time, e.time);
  }
  std::vector<Entry> out;
  for (const auto& [who, s] : by) {
    int64_t sum = 0;
    for (const auto& [n, score] : s.best) sum += score;
    out.push_back({std::max(sum, s.sent), who.empty() && !name.empty() ? name : s.name, s.time,
                   s.best.empty() ? "" : std::to_string(s.best.size()) + (s.best.size() == 1 ? " level" : " levels")});
  }
  return out;
}
std::vector<Board> Ios(const std::string& app) {
  if (app == kDeflex) return {Make("Total", DeflexTotals(settings::Str("player_name", "")))};
  std::map<std::string, std::vector<Entry>> by;
  for (const auto& [a, e] : IosLines())
    if (a == app) by[e.note].push_back({e.score, e.name, e.time, ""});
  std::vector<Board> out;
  for (const IosBoard& b : kIosBoards)
    if (const auto it = by.find(b.id); app == b.app && it != by.end()) out.push_back(Make(b.name, it->second, b.times)), by.erase(it);
  for (const auto& [id, e] : by) out.push_back(Make("Board " + id, e));
  return out;
}

// ---- the boards that can be online: every one of the 8-bit and the Minotaur games', by a name that stays the same ----
// "gridrunner:c64:enhanced", "3d_labyrinth:vic20:original:maze 4", "mino_rescue:585754". server/scores/boards.js is made
// from this list (server/scores/make_boards.py): a change here goes to the server too.
enum class Of { Points, Hundredths, Clock };   // Clock: seconds, the least the best
struct BoardId { std::string key, label; Of of = Of::Points; };
const char* SystemKey(games8::System s) {
  switch (s) {
    case games8::System::C64: return "c64";
    case games8::System::Vic20: return "vic20";
    case games8::System::C16: return "c16";
    case games8::System::Atari8: return "atari8";
    case games8::System::Spectrum: return "zx";
  }
  return "";
}
bool NoScore(const std::string& game) { return game == "torus" || game == "torus_two" || game == "psychedelia_museum"; }
std::string RunKey(const games8::Version& v, const scores::Run& r) {
  const bool enhanced = ("," + r.notes + ",").find(",enhanced,") != std::string::npos;
  return std::string(v.game) + ":" + SystemKey(v.system) + (enhanced ? ":enhanced" : ":original") + (r.board.empty() ? "" : ":" + r.board);
}
std::vector<BoardId> BoardsOf(const std::string& tile) {
  std::vector<BoardId> out;
  if (const minotaur::Game* g = minotaur::Find(tile.c_str())) {
    const std::string app = g->app_id, pre = tile + ":";
    for (const IosBoard& b : kIosBoards)
      if (app == b.app) out.push_back({pre + b.id, b.name, b.times ? Of::Hundredths : Of::Points});
    return out;
  }
  for (const games8::Version& v : games8::All()) {
    if (tile != games8::TileOf(v.game) || NoScore(v.game)) continue;
    const std::string pre = std::string(v.game) + ":" + SystemKey(v.system) + ":";
    if (std::any_of(out.begin(), out.end(), [&](const BoardId& b) { return b.key.rfind(pre, 0) == 0; })) continue;
    std::string where = v.name;   // "Gridrunner (Commodore 64, emulated)" -> "Commodore 64"
    const size_t a = where.find('('), b = where.find_first_of(",)", a == std::string::npos ? 0 : a);
    if (a != std::string::npos && b != std::string::npos) where = where.substr(a + 1, b - a - 1);
    if (tile != v.game) where = std::string(v.name).substr(0, std::string(v.name).find(" (")) + ", " + where;
    const std::string game = v.game;
    const Of of = game == "deflex_v" || game == "3d_labyrinth" ? Of::Clock : Of::Points;
    for (const char* kind : {"Enhanced", "original"}) {
      const std::string key = pre + (*kind == 'E' ? "enhanced" : "original"), label = where + ", " + kind;
      if (game != "3d_labyrinth") out.push_back({key, label, of});
      else for (int n = 1; n <= 18; ++n) out.push_back({key + ":maze " + std::to_string(n), label + ", maze " + std::to_string(n), of});
    }
  }
  return out;
}
std::string GamesOf(const std::vector<BoardId>& boards) {   // "andes_attack,defenda", as the server is asked
  std::string s;
  for (const BoardId& b : boards) {
    const std::string game = b.key.substr(0, b.key.find(':'));
    if (("," + s + ",").find("," + game + ",") == std::string::npos) s += (s.empty() ? "" : ",") + game;
  }
  return s;
}

// ---- the score log: the 8-bit games, a board for each machine, Enhanced and as it was apart ----
std::vector<Board> Log(const std::string& tile) {
  std::map<std::string, std::vector<Entry>> by;
  const std::vector<scores::Run> runs = scores::Load(g_udir);
  for (const games8::Version& v : games8::All()) {
    if (tile != games8::TileOf(v.game)) continue;
    for (const scores::Run& r : runs) {
      if (r.version != v.id) continue;
      const std::string n = "," + r.notes + ",";
      std::string note = n.find(",state,") != std::string::npos ? "from a save state" : "";
      if (const size_t s = n.find(",speed="); s != std::string::npos) {
        const int percent = int(std::lround(std::atof(n.c_str() + s + 7) * 100));
        note += (note.empty() ? "" : ", ") + std::string("at ") + std::to_string(percent) + "% speed";
      }
      by[RunKey(v, r)].push_back({r.score, r.player, r.time, note});
    }
  }
  std::vector<Board> out;
  for (const BoardId& b : BoardsOf(tile))
    if (const auto it = by.find(b.key); it != by.end()) out.push_back(Make(b.label, it->second, false, b.of == Of::Clock)), by.erase(it);
  for (const auto& [key, e] : by) out.push_back(Make(key, e));   // (none, unless a board is missing above)
  return out;
}

// ---- which tile's scores are where ----
std::vector<Board> One(const char* name, std::vector<Entry> e) { return {Make(name, std::move(e))}; }
const std::map<std::string, std::function<std::vector<Board>()>>& Readers() {
  static const std::map<std::string, std::function<std::vector<Board>()>> all = {
      {"llamatron", [] { return One("High scores", EightDigits(ReadFile(g_udir / "atari/SCORES.YAK"), 0, 10, 8)); }},
      {"andes_attack_st", [] { return One("High scores", EightDigits(ReadFile(g_udir / "atari/andes/HISCROES.YAK"), 0, 8, 3, 1)); }},
      {"photon_storm", [] { return One("High scores", EightDigits(ReadFile(g_udir / "atari/photonstorm/PSHIGHS.GNU"), 0, 40, 3)); }},
      {"llamazap", [] { return One("High scores", Llamazap(ReadFile(g_udir / "atari/llamazap/YAKKY.DA"))); }},
      {"defender_2", [] {
         const Bytes b = ReadFile(g_udir / "atari/defender2/D2SCORES.DAT");
         std::vector<Board> out;
         const char* const names[] = {"Defender", "Stargate", "Defender II"};
         for (int k = 0; k < 3; ++k) out.push_back(Make(names[k], EightDigits(b, size_t(k) * 110, 10, 3)));
         return out;
       }},
      {"super_gridrunner", [] {
         return std::vector<Board>{Make("Atari ST", EightDigits(ReadFile(g_udir / "sgr/HISCORES.COW"), 0, 40, 3)),
                                   Make("Amiga", EightDigits(ReadFile(g_udir / "sgr_amiga/HISCORES.COW"), 0, 40, 3))};
       }},
      {"defender_2000", [] { return D2k(ReadFile(g_udir / "atari/defender2000/defender2000.eeprom")); }},
      {"t2k", [] {
         return std::vector<Board>{Make("Native", T2k(ReadFile(g_tempest / "tempest2000-native.eeprom"))),
                                   Make("Jaguar", T2k(ReadFile(g_tempest / "tempest2000.eeprom")))};
       }},
      {"t3k", [] { return One("High scores", T3k(g_tempest / "t3k_highscores.txt")); }},
      {"txk", [] {
         std::vector<Board> out = Txk(ReadFile(g_tempest / "vita3k/ux0/user/00/savedata/PCSB00494/gilesdata.bin"), "PS Vita, ");
         for (Board& b : Txk(ReadFile(g_tempest / "vita3k/ux0/user/00/savedata/PCSE00397/gilesdata.bin"), "PS Vita (US), ")) out.push_back(std::move(b));
         for (Board& b : Txk(ReadFile(g_tempest / "txk_pc/Game/debug_savedata.dat"), "PC beta, ")) out.push_back(std::move(b));
         return out;
       }},
      {"grpp", [] {
         return std::vector<Board>{Make("Gridrunner++", Hst(g_udir / "grpp/hst.txt")),
                                   Make("Arse on Fire Special Edition", Hst(g_udir / "grpp/aof-hst.txt"))};
       }},
      {"hover_bovver_2", [] { return One("High scores", Hst(g_udir / "hover_bovver_2/hst.txt")); }},
  };
  return all;
}

// ---- the panel ----
bool g_open = false;
std::vector<std::pair<std::string, std::string>> g_all;     // the shelf's
std::vector<std::pair<std::string, std::string>> g_tiles;   // those with scores, and the one asked for (everyone's: all that are online)
bool g_everyone = false, g_page = false;
online::State g_look = online::State::None;
std::vector<Board> g_boards;
int g_tile = 0, g_board = 0;
float g_scroll = 0, g_most = 0;
bool g_stick = false, g_drag = false;
float g_dragged = 0;
struct Button { float x, y, w, h; int act; };   // 1 / -1 a game on / back, 2 / -2 a board, 0 back to the launcher, 3 everyone / yours, 4 the page
std::vector<Button> g_buttons;
int g_w = 1, g_h = 1;

float U() { return g_h / 1080.f; }
void Fill(float x, float y, float w, float h, Col c, float a = 1) {
  SDL_SetRenderDrawBlendMode(g_ren, SDL_BLENDMODE_BLEND);
  SDL_SetRenderDrawColorFloat(g_ren, c.r, c.g, c.b, a);
  const SDL_FRect r{std::round(x), std::round(y), std::round(w), std::round(h)};
  SDL_RenderFillRect(g_ren, &r);
}
// Everyone's, as they are now; the board shown stays the one it was.
void Everyone() {
  online::Boards all;
  const std::vector<BoardId> ids = BoardsOf(g_tiles[g_tile].first);
  g_look = online::Look(GamesOf(ids), &all);
  const std::string at = g_board < int(g_boards.size()) ? g_boards[g_board].name : "";
  g_boards.clear();
  g_board = 0;
  for (const BoardId& b : ids) {
    const auto it = all.find(b.key);
    if (it == all.end()) continue;
    Board to{b.label, {}};
    for (const online::Row& r : it->second)
      to.rows.push_back({b.of == Of::Clock ? Clock(r.score) : b.of == Of::Hundredths ? Hundredths(r.score) : Digits(r.score), r.name,
                         Date(r.time), "", r.you});
    if (to.name == at) g_board = int(g_boards.size());
    g_boards.push_back(std::move(to));
  }
}
void GoTile(int k) {
  if (g_tiles.empty()) return;
  g_tile = (k + int(g_tiles.size())) % int(g_tiles.size());
  g_boards.clear();
  if (g_everyone) Everyone();
  else g_boards = For(g_tiles[g_tile].first);
  g_board = 0;
  g_scroll = 0;
}
void GoBoard(int d) {
  if (g_boards.size() < 2) return;
  g_board = (g_board + d + int(g_boards.size())) % int(g_boards.size());
  g_scroll = 0;
}
void MakeTiles(const std::string& tile) {
  g_tiles.clear();
  int at = 0;
  for (const auto& t : g_all)
    if (t.first == tile || (g_everyone ? !BoardsOf(t.first).empty() : !For(t.first).empty())) {
      if (t.first == tile) at = int(g_tiles.size());
      g_tiles.push_back(t);
    }
  GoTile(at);
}
void Act(int act) {
  if (act == 0) Close();
  else if (act == 4) g_page = true, Close();
  else if (act == 5) {   // (yours, whatever online said)
    const std::string tile = g_tiles[g_tile].first;
    g_everyone = false;
    MakeTiles(tile);
  }
  else if (act == 3) {
    if (!online::Ready()) return;
    const std::string tile = g_tiles[g_tile].first, games = GamesOf(BoardsOf(tile));
    if (g_everyone && g_look == online::State::NoAnswer) {   // (Y asks again; B leaves)
      online::Again(games);
      Everyone();
      return;
    }
    g_everyone = !g_everyone;
    MakeTiles(tile);
  }
  else if (act == 1 || act == -1) GoTile(g_tile + act);
  else GoBoard(act / 2);
}

}  // namespace

void Init(SDL_Renderer* ren, const fs::path& base, const fs::path& udir, const fs::path& tempest) {
  g_ren = ren, g_base = base, g_udir = udir, g_tempest = tempest;
}

bool Kept(const std::string& tile) {
  if (Readers().count(tile) || minotaur::Find(tile.c_str())) return true;
  if (NoScore(tile)) return false;
  for (const games8::Version& v : games8::All())   // (every other 8-bit game: scores8.cpp's rules)
    if (tile == games8::TileOf(v.game)) return true;
  return false;
}

std::vector<Board> For(const std::string& tile) {
  std::vector<Board> all;
  if (const auto it = Readers().find(tile); it != Readers().end()) all = it->second();
  else if (const minotaur::Game* g = minotaur::Find(tile.c_str())) all = Ios(g->app_id);
  else all = Log(tile);
  std::erase_if(all, [](const Board& b) { return b.rows.empty(); });
  return all;
}

// ---- the glance ----
namespace {
Glance g_glance;
std::string g_glance_of, g_glance_online;   // the game and version it is of; what online said when it was made
double g_rest = 0, g_slide_t = 0, g_card_t = 0, g_ask = 0;
bool g_made = false;

std::string Lower(std::string s) {
  for (char& c : s) c = char(std::tolower(static_cast<unsigned char>(c)));
  return s;
}
std::string Shown(const BoardId& b, int64_t n) { return b.of == Of::Clock ? Clock(n) : b.of == Of::Hundredths ? Hundredths(n) : Digits(n); }

void MakeGlance(const std::string& tile, const std::string& version, const std::string& edition, const online::Boards& all) {
  struct Item { std::string board; int order = 0; const Board* mine = nullptr; const std::vector<online::Row>* theirs = nullptr; BoardId id; };
  g_glance.kept = Kept(tile);
  g_glance.slides.clear(), g_glance.cards.clear();
  if (!g_glance.kept) return;
  const std::vector<Board> local = For(tile);
  const bool table = Readers().count(tile) != 0;
  std::vector<Item> items;   // order: 0 / 1 the chosen version's, 2 its boards only others have played, 3 the other versions'
  std::string where;         // the chosen version's machine
  if (table) {
    const std::string first = Lower(edition).substr(0, edition.find_first_of(" ,"));
    const bool any = !first.empty() && std::any_of(local.begin(), local.end(), [&](const Board& b) { return Lower(b.name).rfind(first, 0) == 0; });
    for (const Board& b : local)
      items.push_back({b.name == "High scores" ? "" : b.name, any && Lower(b.name).rfind(first, 0) != 0 ? 3 : 0, &b});
  } else {
    const games8::Version* v = games8::Find(version);
    const std::string pre = v ? std::string(v->game) + ":" + SystemKey(v->system) + ":" : "";
    for (const BoardId& b : BoardsOf(tile)) {
      const bool ours = b.key.rfind(pre, 0) == 0;
      if (ours && where.empty() && v) where = b.label.substr(0, b.label.find(", Enhanced"));
      Item it{b.label == "High score" ? "" : b.label, 3, nullptr, nullptr, b};
      for (const Board& l : local)
        if (l.name == b.label) it.mine = &l;
      if (const auto o = all.find(b.key); o != all.end() && !o->second.empty()) it.theirs = &o->second;
      if (ours) it.order = !it.mine ? 2 : v && v->native != (b.key.find(":enhanced") != std::string::npos) ? 1 : 0;
      if (it.mine || (it.theirs && ours)) items.push_back(it);
    }
  }
  std::stable_sort(items.begin(), items.end(), [](const Item& a, const Item& b) { return a.order < b.order; });
  if (items.empty() || items[0].order == 3) {
    g_glance.slides.push_back({"High score", where, "", "No score yet: set the first one", ""});
    g_glance.cards.push_back({where, {}});
  }
  for (const Item& it : items) {
    if (g_glance.slides.size() >= 16) break;
    int rank = 0;
    if (it.theirs)
      for (size_t k = 0; k < it.theirs->size() && !rank; ++k)
        if ((*it.theirs)[k].you) rank = int(k) + 1;
    Row best;
    if (it.theirs) best = {Shown(it.id, it.theirs->front().score), it.theirs->front().name, Date(it.theirs->front().time), "", rank == 1};
    if (it.mine) {
      const Row& r = it.mine->rows.front();
      Slide s{table ? "Score to beat" : all.empty() ? "High score" : "Your best", it.board, r.score, r.name, r.when};
      if (rank == 1) s.head = "Top of the online board";
      else if (rank) s.note = "no. " + std::to_string(rank) + " online";
      g_glance.slides.push_back(s);
    }
    if (it.theirs && rank != 1) g_glance.slides.push_back({"Best online", it.board, best.score, best.name, best.when});
    if (it.order < 3) {
      Card c{it.board, {}, table, it.theirs != nullptr, rank == 1, best};
      if (it.mine) c.rows.assign(it.mine->rows.begin(), it.mine->rows.begin() + std::min<size_t>(3, it.mine->rows.size()));
      g_glance.cards.push_back(std::move(c));
    }
  }
}
// One of `n` shown for `secs`, then the next, faded out and in.
void Turn(double& t, int& at, float& a, size_t n, double secs, double dt) {
  constexpr double kFade = 0.35;
  if (!n) { at = 0, a = 0; return; }
  if (at >= int(n)) at = 0, t = 0;
  t += dt;
  if (n > 1 && t >= secs) t = 0, at = (at + 1) % int(n);
  a = float(std::clamp(std::min(t, n > 1 ? secs - t : t) / kFade, 0.0, 1.0));
}
}  // namespace

const Glance& Look(const std::string& tile, const std::string& version, const std::string& edition, bool share, double dt) {
  if (const std::string of = tile + "|" + version + "|" + edition + (share ? "|shared" : ""); of != g_glance_of) {
    g_glance_of = of, g_glance_online.clear();
    g_glance = {};
    g_glance.kept = Kept(tile);
    g_rest = g_slide_t = g_card_t = g_ask = 0, g_made = false;
  }
  g_rest += dt;
  if (g_rest < 0.3) return g_glance;   // (passing by)
  if (!g_made) MakeGlance(tile, version, edition, {}), g_made = true;
  if (share && g_rest > 0.8 && (g_ask -= dt) <= 0) {
    g_ask = 0.5;
    online::Boards all;
    if (online::Look(GamesOf(BoardsOf(tile)), &all) == online::State::Here) {
      std::string is = "here";
      for (const auto& [key, rows] : all)
        for (const online::Row& r : rows) is += key + std::to_string(r.score) + r.name + (r.you ? "*" : ".");
      if (is != g_glance_online) g_glance_online = is, MakeGlance(tile, version, edition, all);
    }
  }
  Turn(g_slide_t, g_glance.slide, g_glance.slide_a, g_glance.slides.size(), 4.5, dt);
  Turn(g_card_t, g_glance.card, g_glance.card_a, g_glance.cards.size(), 7, dt);
  return g_glance;
}
void Reread(bool online) {
  if (online) online::Again(GamesOf(BoardsOf(g_glance_of.substr(0, g_glance_of.find('|')))));
  g_glance_of.clear();
}

bool IsOpen() { return g_open; }

void Open(const std::vector<std::pair<std::string, std::string>>& tiles, const std::string& tile) {
  g_all = tiles;
  if (!online::Ready()) g_everyone = false;
  MakeTiles(tile);
  g_open = !g_tiles.empty();
  g_drag = g_stick = false;
}

bool WantsPage() { return std::exchange(g_page, false); }

std::vector<std::pair<std::string, bool>> OnlineBoards() {
  std::vector<std::pair<std::string, bool>> out;
  std::vector<std::string> tiles;
  for (const IosBoard& b : kIosBoards)
    if (const minotaur::Game* g = minotaur::OfApp(b.app); g && std::find(tiles.begin(), tiles.end(), g->id) == tiles.end()) tiles.push_back(g->id);
  for (const games8::Version& v : games8::All())
    if (const std::string t = games8::TileOf(v.game); std::find(tiles.begin(), tiles.end(), t) == tiles.end()) tiles.push_back(t);
  for (const std::string& t : tiles)
    for (const BoardId& b : BoardsOf(t)) out.push_back({b.key, b.of == Of::Clock});
  return out;
}

std::vector<online::Best> Bests(const std::string& name) {
  std::vector<online::Best> out;
  for (const scores::Run& r : scores::Load(g_udir)) {
    const games8::Version* v = games8::Find(r.version);
    const std::string n = "," + r.notes + ",";
    if (!v || r.score <= 0 || (!r.player.empty() && r.player != name)) continue;
    if (n.find(",state,") != std::string::npos || n.find(",speed=") != std::string::npos) continue;
    out.push_back({RunKey(*v, r), r.score, r.time, r.version, n.find(",time,") != std::string::npos});
  }
  for (const auto& [app, l] : IosLines()) {
    const minotaur::Game* g = minotaur::OfApp(app.c_str());
    if (g && app != kDeflex && l.score > 0 && Mine(l.name, name))
      out.push_back({std::string(g->id) + ":" + l.note, l.score, l.time, g->id, false});   // (note: the board, here)
  }
  if (const minotaur::Game* g = minotaur::OfApp(kDeflex))
    for (const Entry& e : DeflexTotals(name))
      if (e.name == name) out.push_back({std::string(g->id) + ":" + kDeflexTotal, e.score, e.time, g->id, false});
  return out;
}

void Close() { g_open = g_drag = false; }

void HandleEvent(const SDL_Event& e, bool live) {
  if (!g_open) return;
  if (e.type == SDL_EVENT_GAMEPAD_AXIS_MOTION && (e.gaxis.axis == SDL_GAMEPAD_AXIS_LEFTX || e.gaxis.axis == SDL_GAMEPAD_AXIS_RIGHTX)) {
    const float x = e.gaxis.value / 32767.f;   // a flick = a board
    if (std::fabs(x) < 0.35f) g_stick = false;
    else if (std::fabs(x) > 0.7f && !g_stick && live) g_stick = true, GoBoard(x > 0 ? 1 : -1);
    return;
  }
  if (e.type == SDL_EVENT_MOUSE_BUTTON_UP) {
    const bool tap = g_drag && g_dragged < 12 * U();
    g_drag = false;
    if (!tap || !live) return;
    SDL_Event at = e;
    SDL_ConvertEventToRenderCoordinates(g_ren, &at);
    for (const Button& b : g_buttons)
      if (at.button.x >= b.x && at.button.x < b.x + b.w && at.button.y >= b.y && at.button.y < b.y + b.h) {
        Act(b.act);
        return;
      }
    return;
  }
  if (!live) return;
  if (e.type == SDL_EVENT_MOUSE_BUTTON_DOWN && e.button.button == SDL_BUTTON_LEFT) g_drag = true, g_dragged = 0;
  else if (e.type == SDL_EVENT_MOUSE_MOTION && g_drag) {
    SDL_Event at = e;
    SDL_ConvertEventToRenderCoordinates(g_ren, &at);
    g_dragged += std::fabs(at.motion.xrel) + std::fabs(at.motion.yrel);
    g_scroll -= at.motion.yrel;
  } else if (e.type == SDL_EVENT_MOUSE_WHEEL) g_scroll -= e.wheel.y * kRow * U();
  const int b = e.type == SDL_EVENT_GAMEPAD_BUTTON_DOWN ? int(e.gbutton.button) : -1;
  const SDL_Scancode k = e.type == SDL_EVENT_KEY_DOWN ? e.key.scancode : SDL_SCANCODE_UNKNOWN;
  if (b == SDL_GAMEPAD_BUTTON_EAST || b == SDL_GAMEPAD_BUTTON_BACK || k == SDL_SCANCODE_ESCAPE || k == SDL_SCANCODE_BACKSPACE ||
      k == SDL_SCANCODE_H) {
    if (k == SDL_SCANCODE_UNKNOWN || !e.key.repeat) Close();
  } else if (b == SDL_GAMEPAD_BUTTON_LEFT_SHOULDER || k == SDL_SCANCODE_PAGEUP) Act(-1);
  else if (b == SDL_GAMEPAD_BUTTON_RIGHT_SHOULDER || k == SDL_SCANCODE_PAGEDOWN) Act(1);
  else if (b == SDL_GAMEPAD_BUTTON_NORTH || (k == SDL_SCANCODE_Y && !e.key.repeat)) Act(3);
  else if (b == SDL_GAMEPAD_BUTTON_WEST || (k == SDL_SCANCODE_X && !e.key.repeat)) Act(4);
  else if (b == SDL_GAMEPAD_BUTTON_DPAD_LEFT || k == SDL_SCANCODE_LEFT) Act(-2);
  else if (b == SDL_GAMEPAD_BUTTON_DPAD_RIGHT || k == SDL_SCANCODE_RIGHT) Act(2);
}

void Draw(double dt, SDL_Gamepad* pad, bool keys) {
  if (!g_open) return;
  SDL_GetRenderOutputSize(g_ren, &g_w, &g_h);
  const float u = U();
  if (g_everyone) Everyone();
  float v = 0;
  if (pad) {
    const float ly = SDL_GetGamepadAxis(pad, SDL_GAMEPAD_AXIS_LEFTY) / 32767.f, ry = SDL_GetGamepadAxis(pad, SDL_GAMEPAD_AXIS_RIGHTY) / 32767.f;
    v = std::fabs(ly) > std::fabs(ry) ? ly : ry;
    if (std::fabs(v) < 0.25f) v = 0;
    if (SDL_GetGamepadButton(pad, SDL_GAMEPAD_BUTTON_DPAD_DOWN)) v = 1;
    if (SDL_GetGamepadButton(pad, SDL_GAMEPAD_BUTTON_DPAD_UP)) v = -1;
  }
  if (keys) {
    const bool* k = SDL_GetKeyboardState(nullptr);
    if (k[SDL_SCANCODE_DOWN]) v = 1;
    if (k[SDL_SCANCODE_UP]) v = -1;
  }
  g_scroll += v * 900 * u * float(std::min(dt, 0.05));

  SDL_SetRenderClipRect(g_ren, nullptr);
  Fill(0, 0, float(g_w), float(g_h), kDark, 0.93f);
  const bool fingers = lview::Fingers();   // (buttons with words, a finger's size)
  const float foot = fingers ? 108 : kFoot;
  const float pw = std::min(g_w - 48 * u, (fingers ? 1560 : 1180) * u), px = std::round((g_w - pw) / 2), top = 24 * u, bottom = g_h - (foot + 24) * u;
  const float in = 70 * u, x0 = px + in, x1 = px + pw - in;
  Fill(px, top, pw, bottom - top, {0.13f, 0.115f, 0.105f});
  g_buttons.clear();
  auto button = [&](const std::string& s, float x, float y, float w, float h, int act, bool on) {   // (fingers)
    Fill(x, y, w, h, on ? kInk : Col{0.23f, 0.2f, 0.18f});
    sans::Text(g_ren, s, x + w / 2, y + (h - 26 * u) / 2 - 2 * u, 26 * u, on ? kDark : kInk, 1, 0, sans::SemiBold);
    if (act != 99) g_buttons.push_back({x, y - 6 * u, w, h + 12 * u, act});
  };
  float tw = x1 - x0;
  if (fingers && online::Ready()) {   // yours or everyone's: the one shown is lit
    const float bw = 170 * u;
    button("Everyone", x1 - bw, top + 18 * u, bw, 62 * u, g_everyone ? 99 : 3, g_everyone);
    button("Yours", x1 - 2 * bw, top + 18 * u, bw, 62 * u, g_everyone ? 5 : 99, !g_everyone);
    tw -= 2 * bw + 24 * u;
  }
  sans::Text(g_ren, sans::Fit(g_tiles[g_tile].second, 38 * u, tw, sans::SemiBold), x0, top + 34 * u, 38 * u, kInk, 1, -1, sans::SemiBold);
  if (g_boards.empty()) {
    const bool here = !BoardsOf(g_tiles[g_tile].first).empty();
    const std::string why = g_everyone && !here ? "This game's scores are not online."
                            : g_everyone && g_look == online::State::Asking ? "Looking..."
                            : g_everyone && g_look == online::State::NoAnswer ? "No answer. Is this device online?"
                            : g_everyone ? "Nobody has shared a score for this game yet."
                            : Kept(g_tiles[g_tile].first)
                                ? "No scores yet. Play a game and your score will be here."
                                : "This game's scores are not kept here.";
    sans::Text(g_ren, why, x0, top + 110 * u, 25 * u, kDim);
    g_scroll = g_most = 0;
  } else {
    const Board& b = g_boards[g_board];
    std::string name = b.name;
    if (g_boards.size() > 1 && !fingers) name = "\xe2\x86\x90  " + name + "  \xe2\x86\x92";
    sans::Text(g_ren, sans::Fit(name, 26 * u, x1 - x0 - (fingers ? 340 : 100) * u, sans::Medium), x0, top + 92 * u, 26 * u, kHead, 1, -1, sans::Medium);
    if (g_boards.size() > 1 && fingers) {
      button("\xe2\x86\x90", x1 - 220 * u, top + 90 * u, 102 * u, 58 * u, -2, false);
      button("\xe2\x86\x92", x1 - 102 * u, top + 90 * u, 102 * u, 58 * u, 2, false);
      sans::Text(g_ren, std::to_string(g_board + 1) + " / " + std::to_string(g_boards.size()), x1 - 240 * u, top + 106 * u, 22 * u, kDim, 1, 1);
    } else if (g_boards.size() > 1) {
      sans::Text(g_ren, std::to_string(g_board + 1) + " / " + std::to_string(g_boards.size()), x1, top + 95 * u, 21 * u, kDim, 1, 1);
      g_buttons.push_back({x0 - 20 * u, top + 80 * u, (x1 - x0) / 2, 56 * u, -2});
      g_buttons.push_back({x0 + (x1 - x0) / 2, top + 80 * u, (x1 - x0) / 2 + 20 * u, 56 * u, 2});
    }
    const float vt = top + (fingers ? 166 : 158) * u, view = bottom - (g_everyone && settings::Str("online_scores", "0") != "1" ? 106 : 20) * u - vt, row = kRow * u, size = 25 * u;
    g_most = std::max(0.f, float(b.rows.size()) * row - view);
    g_scroll = std::clamp(g_scroll, 0.f, g_most);
    const SDL_Rect clip{int(px), int(vt), int(pw), int(view)};
    SDL_SetRenderClipRect(g_ren, &clip);
    for (size_t i = 0; i < b.rows.size(); ++i) {
      const float y = vt + float(i) * row - g_scroll, ty = y + (row - size) / 2 - 2 * u;
      if (y < vt - row || y > bottom) continue;
      const Row& r = b.rows[i];
      if (i % 2 == 0) Fill(px + in / 2, y, pw - in, row, {1, 1, 1}, 0.035f);
      const Col c = i == 0 || r.you ? kHead : kInk;
      sans::Text(g_ren, std::to_string(i + 1), x0 + 34 * u, ty, size, kDim, 1, 1);
      sans::Text(g_ren, r.score, x0 + 270 * u, ty, size, c, 1, 1, sans::SemiBold);
      const float nx = x0 + 320 * u, dw = r.when.empty() ? 0 : sans::Width(r.when, 21 * u) + 24 * u;
      sans::Text(g_ren, r.when, x1, ty + 3 * u, 21 * u, kDim, 1, 1);
      std::string name_at = sans::Fit(r.name, size, x1 - dw - nx);
      sans::Text(g_ren, name_at, nx, ty, size, r.you ? kHead : kInk);
      if (!r.note.empty()) {
        const float ox = nx + (name_at.empty() ? 0 : sans::Width(name_at, size) + 24 * u);
        sans::Text(g_ren, sans::Fit(r.note, 21 * u, x1 - dw - ox), ox, ty + 3 * u, 21 * u, kDim);
      }
    }
    SDL_SetRenderClipRect(g_ren, nullptr);
    if (g_most > 0) {
      const float bh = std::max(24 * u, view * view / (view + g_most));
      Fill(px + pw - 22 * u, vt, 6 * u, view, {0.2f, 0.18f, 0.16f});
      Fill(px + pw - 22 * u, vt + (view - bh) * g_scroll / g_most, 6 * u, bh, kInk);
    }
  }

  if (g_everyone && settings::Str("online_scores", "0") != "1") {   // what sharing is, before it is chosen
    Fill(px, bottom - 96 * u, pw, 96 * u, {0.17f, 0.15f, 0.135f});
    if (fingers) button("Turn it on", x1 - 200 * u, bottom - 82 * u, 200 * u, 66 * u, 4, true);
    sans::Rich(g_ren, fingers ? "Your own scores are not here: sharing is off." : "Your own scores are not here: sharing is off.  {X}  to turn it on.", x0, bottom - 82 * u, 22 * u, kInk, kDark, 1, -1, sans::Medium);
    sans::Text(g_ren, "Only this is sent: the name you choose, and your best score on each board with its date and the game's version.",
               x0, bottom - 46 * u, 20 * u, kDim);
  }

  if (fingers) {
    Fill(0, g_h - foot * u, float(g_w), foot * u, kDark);
    float x = px;
    auto part = [&](const std::string& s, int act, bool on = false) {
      const float w = sans::Width(s, 26 * u, sans::SemiBold) + 56 * u;
      button(s, x, g_h - (foot - 18) * u, w, 72 * u, act, on);
      x += w + 16 * u;
    };
    part("Back", 0, true);
    if (g_tiles.size() > 1) part("Previous game", -1), part("Next game", 1);
    part(online::Ready() ? "Name and sharing" : "Your name", 4);
    if (g_everyone && g_look == online::State::NoAnswer) part("Try again", 3);
    return;
  }
  const float h = kFoot * u, y = g_h - h, size = 20 * u, ty = y + (h - size) / 2 - 2 * u;
  Fill(0, y, float(g_w), h, kDark);
  float x = g_w - 40 * u;
  auto part = [&](const std::string& s, int act) {
    const float w = sans::RichWidth(s, size, sans::Medium);
    x -= w;
    sans::Rich(g_ren, s, x, ty, size, kInk, kDark, 1, -1, sans::Medium);
    g_buttons.push_back({x - 16 * u, y, w + 32 * u, h, act});
    x -= 36 * u;
  };
  part("{B}  Back", 0);
  if (g_boards.size() > 1) part("\xe2\x86\x90 \xe2\x86\x92  Board", 2);
  if (g_tiles.size() > 1) {
    part("{RB}  Next game", 1);
    part("{LB}", -1);
  }
  part(online::Ready() ? "{X}  Name and sharing" : "{X}  Your name", 4);
  if (online::Ready()) part(!g_everyone ? "{Y}  Everyone's" : g_look == online::State::NoAnswer ? "{Y}  Try again" : "{Y}  Yours", 3);
  sans::Text(g_ren, g_everyone ? "Everyone's high scores" : online::Ready() ? "Your high scores" : "High scores", 40 * u, ty, size, kInk, 1, -1, sans::SemiBold);
}

std::string State() {
  if (!g_open) return "closed";
  std::string s = (g_everyone ? "everyone's " : "") + g_tiles[g_tile].first + " board " + std::to_string(g_boards.empty() ? 0 : g_board + 1) + "/" + std::to_string(g_boards.size());
  if (!g_boards.empty()) s += " " + g_boards[g_board].name + ": rows " + std::to_string(g_boards[g_board].rows.size()) + " first " + g_boards[g_board].rows[0].score;
  return s;
}

std::string Dump(const std::vector<std::string>& tiles) {
  std::string s;
  for (const std::string& t : tiles)
    for (const Board& b : For(t)) {
      s += t + "\t" + b.name + "\n";
      for (const Row& r : b.rows) s += "\t" + r.score + "\t" + r.name + "\t" + r.when + "\t" + r.note + "\n";
    }
  return s;
}

}  // namespace lscores
