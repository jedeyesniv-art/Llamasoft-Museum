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
#include "minotaur/minotaur.h"
#include "sansfont.h"
#include "scores.h"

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
std::vector<Board> Ios(const std::string& app) {
  std::map<std::string, std::vector<Entry>> by;
  std::ifstream f(g_udir / "minotaur" / "touchHLE_scores.txt", std::ios::binary);
  for (std::string l; std::getline(f, l);) {
    std::vector<std::string> v(1);
    for (char c : l) {
      if (c == '\t') v.emplace_back();
      else if (c != '\r') v.back() += c;
    }
    if (v.size() >= 4 && v[1] == app) by[v[2]].push_back({std::atoll(v[3].c_str()), v.size() > 4 ? v[4] : "", std::atoll(v[0].c_str()), ""});
  }
  std::vector<Board> out;
  for (const IosBoard& b : kIosBoards)
    if (const auto it = by.find(b.id); app == b.app && it != by.end()) out.push_back(Make(b.name, it->second, b.times)), by.erase(it);
  std::map<int, Board> levels;
  for (const auto& [id, e] : by) {
    const int n = app == "uk.co.llamasoft.deflex" ? DeflexLevel(id) : 0;
    if (n) levels[n] = Make("Level " + std::to_string(n), e);
    else out.push_back(Make("Board " + id, e));
  }
  for (auto& [n, b] : levels) out.push_back(std::move(b));
  return out;
}

// ---- the score log: the 8-bit games, a board for each machine, Enhanced and as it was apart ----
std::vector<Board> Log(const std::string& tile) {
  std::vector<std::string> order;
  std::map<std::string, std::vector<Entry>> by;
  std::map<std::string, bool> clock;   // a board of times
  const std::vector<scores::Run> runs = scores::Load(g_udir);
  for (const games8::Version& v : games8::All()) {
    if (tile != games8::TileOf(v.game)) continue;
    for (const scores::Run& r : runs) {
      if (r.version != v.id) continue;
      std::string where = v.name;   // "Gridrunner (Commodore 64, emulated)" -> "Commodore 64"
      const size_t a = where.find('('), b = where.find_first_of(",)", a == std::string::npos ? 0 : a);
      if (a != std::string::npos && b != std::string::npos) where = where.substr(a + 1, b - a - 1);
      if (tile != v.game) where = std::string(v.name).substr(0, std::string(v.name).find(" (")) + ", " + where;
      const std::string n = "," + r.notes + ",";
      where += n.find(",enhanced,") != std::string::npos ? ", Enhanced" : ", original";
      if (!r.board.empty()) where += ", " + r.board;
      std::string note = n.find(",state,") != std::string::npos ? "from a save state" : "";
      if (const size_t s = n.find(",speed="); s != std::string::npos) {
        const int percent = int(std::lround(std::atof(n.c_str() + s + 7) * 100));
        note += (note.empty() ? "" : ", ") + std::string("at ") + std::to_string(percent) + "% speed";
      }
      if (!by.count(where)) order.push_back(where);
      if (n.find(",time,") != std::string::npos) clock[where] = true;
      by[where].push_back({r.score, r.player, r.time, note});
    }
  }
  std::vector<Board> out;
  for (const std::string& w : order) out.push_back(Make(w, by[w], false, clock.count(w) > 0));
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
std::vector<std::pair<std::string, std::string>> g_tiles;   // those with scores, and the one asked for
std::vector<Board> g_boards;
int g_tile = 0, g_board = 0;
float g_scroll = 0, g_most = 0;
bool g_stick = false, g_drag = false;
float g_dragged = 0;
struct Button { float x, y, w, h; int act; };   // 1 / -1 a game on / back, 2 / -2 a board, 0 back to the launcher
std::vector<Button> g_buttons;
int g_w = 1, g_h = 1;

float U() { return g_h / 1080.f; }
void Fill(float x, float y, float w, float h, Col c, float a = 1) {
  SDL_SetRenderDrawBlendMode(g_ren, SDL_BLENDMODE_BLEND);
  SDL_SetRenderDrawColorFloat(g_ren, c.r, c.g, c.b, a);
  const SDL_FRect r{std::round(x), std::round(y), std::round(w), std::round(h)};
  SDL_RenderFillRect(g_ren, &r);
}
void GoTile(int k) {
  if (g_tiles.empty()) return;
  g_tile = (k + int(g_tiles.size())) % int(g_tiles.size());
  g_boards = For(g_tiles[g_tile].first);
  g_board = 0;
  g_scroll = 0;
}
void GoBoard(int d) {
  if (g_boards.size() < 2) return;
  g_board = (g_board + d + int(g_boards.size())) % int(g_boards.size());
  g_scroll = 0;
}
void Act(int act) {
  if (act == 0) Close();
  else if (act == 1 || act == -1) GoTile(g_tile + act);
  else GoBoard(act / 2);
}

}  // namespace

void Init(SDL_Renderer* ren, const fs::path& base, const fs::path& udir, const fs::path& tempest) {
  g_ren = ren, g_base = base, g_udir = udir, g_tempest = tempest;
}

bool Kept(const std::string& tile) {
  if (Readers().count(tile) || minotaur::Find(tile.c_str())) return true;
  if (tile == "torus" || tile == "psychedelia_museum") return false;   // (they have no score)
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

bool IsOpen() { return g_open; }

void Open(const std::vector<std::pair<std::string, std::string>>& tiles, const std::string& tile) {
  g_tiles.clear();
  int at = 0;
  for (const auto& t : tiles)
    if (t.first == tile || !For(t.first).empty()) {
      if (t.first == tile) at = int(g_tiles.size());
      g_tiles.push_back(t);
    }
  if (g_tiles.empty()) return;
  g_open = true;
  g_drag = g_stick = false;
  GoTile(at);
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
  else if (b == SDL_GAMEPAD_BUTTON_DPAD_LEFT || k == SDL_SCANCODE_LEFT) Act(-2);
  else if (b == SDL_GAMEPAD_BUTTON_DPAD_RIGHT || k == SDL_SCANCODE_RIGHT) Act(2);
}

void Draw(double dt, SDL_Gamepad* pad, bool keys) {
  if (!g_open) return;
  SDL_GetRenderOutputSize(g_ren, &g_w, &g_h);
  const float u = U();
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
  const float pw = std::min(g_w - 48 * u, 1180 * u), px = std::round((g_w - pw) / 2), top = 24 * u, bottom = g_h - (kFoot + 24) * u;
  const float in = 70 * u, x0 = px + in, x1 = px + pw - in;
  Fill(px, top, pw, bottom - top, {0.13f, 0.115f, 0.105f});
  sans::Text(g_ren, sans::Fit(g_tiles[g_tile].second, 38 * u, x1 - x0, sans::SemiBold), x0, top + 34 * u, 38 * u, kInk, 1, -1, sans::SemiBold);
  g_buttons.clear();
  if (g_boards.empty()) {
    const std::string why = Kept(g_tiles[g_tile].first)
                                ? "No scores yet. Play a game and your score will be here."
                                : "This game's scores are not kept here.";
    sans::Text(g_ren, why, x0, top + 110 * u, 25 * u, kDim);
    g_scroll = g_most = 0;
  } else {
    const Board& b = g_boards[g_board];
    std::string name = b.name;
    if (g_boards.size() > 1) name = "\xe2\x86\x90  " + name + "  \xe2\x86\x92";
    sans::Text(g_ren, sans::Fit(name, 26 * u, x1 - x0 - 100 * u, sans::Medium), x0, top + 92 * u, 26 * u, kHead, 1, -1, sans::Medium);
    if (g_boards.size() > 1) {
      sans::Text(g_ren, std::to_string(g_board + 1) + " / " + std::to_string(g_boards.size()), x1, top + 95 * u, 21 * u, kDim, 1, 1);
      g_buttons.push_back({x0 - 20 * u, top + 80 * u, (x1 - x0) / 2, 56 * u, -2});
      g_buttons.push_back({x0 + (x1 - x0) / 2, top + 80 * u, (x1 - x0) / 2 + 20 * u, 56 * u, 2});
    }
    const float vt = top + 158 * u, view = bottom - 20 * u - vt, row = kRow * u, size = 25 * u;
    g_most = std::max(0.f, float(b.rows.size()) * row - view);
    g_scroll = std::clamp(g_scroll, 0.f, g_most);
    const SDL_Rect clip{int(px), int(vt), int(pw), int(view)};
    SDL_SetRenderClipRect(g_ren, &clip);
    for (size_t i = 0; i < b.rows.size(); ++i) {
      const float y = vt + float(i) * row - g_scroll, ty = y + (row - size) / 2 - 2 * u;
      if (y < vt - row || y > bottom) continue;
      const Row& r = b.rows[i];
      if (i % 2 == 0) Fill(px + in / 2, y, pw - in, row, {1, 1, 1}, 0.035f);
      const Col c = i == 0 ? kHead : kInk;
      sans::Text(g_ren, std::to_string(i + 1), x0 + 34 * u, ty, size, kDim, 1, 1);
      sans::Text(g_ren, r.score, x0 + 270 * u, ty, size, c, 1, 1, sans::SemiBold);
      const float nx = x0 + 320 * u, dw = r.when.empty() ? 0 : sans::Width(r.when, 21 * u) + 24 * u;
      sans::Text(g_ren, r.when, x1, ty + 3 * u, 21 * u, kDim, 1, 1);
      std::string name_at = sans::Fit(r.name, size, x1 - dw - nx);
      sans::Text(g_ren, name_at, nx, ty, size, kInk);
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
  sans::Text(g_ren, "High scores", 40 * u, ty, size, kInk, 1, -1, sans::SemiBold);
}

std::string State() {
  if (!g_open) return "closed";
  std::string s = g_tiles[g_tile].first + " board " + std::to_string(g_boards.empty() ? 0 : g_board + 1) + "/" + std::to_string(g_boards.size());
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
