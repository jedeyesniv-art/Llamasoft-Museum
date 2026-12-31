// scores8.cpp - the 8-bit games' scores; see scores8.h.
#include "scores8.h"

#include <algorithm>
#include <cmath>
#include <cstring>
#include <ctime>

#include "scores.h"

namespace scores8 {
namespace {

// The digits on the screen, the highest first, one byte each from `zero` ($30, or $B0 reversed, or the game's own
// character set); `second`: player two's, on the screen beside them. Matched by the start of the version's id: the
// emulated and the native version are the same program. (tools/score_check.py reads these tables: a row a line's part.)
struct Rule {
  const char* version;
  uint16_t at;
  uint8_t digits, zero;
  uint16_t second;
};
constexpr Rule kRules[] = {
    {"gridrunner_c64", 0x040F, 7, 0x30, 0},      {"gridrunner_vic20", 0x1E0F, 7, 0xB0, 0},
    {"gridrunner_a8", 0x100F, 7, 0x10, 0},       {"matrix_c64", 0x040A, 7, 0x30, 0},
    {"matrix_vic20", 0x100A, 7, 0x30, 0},        {"matrix_c16", 0x0C04, 7, 0x30, 0},
    {"laser_zone_c64", 0x0560, 7, 0x30, 0x0628}, {"laser_zone_vic20", 0x11ED, 7, 0x30, 0},   // (C64 $0448: the high score)
    {"voidrunner_c64", 0x07C7, 10, 0x30, 0},     {"voidrunner_c16", 0x0FC7, 10, 0x30, 0},
    {"andes_attack_vic20", 0x11BE, 5, 0x30, 0},  {"defenda_vic20", 0x11BE, 5, 0x30, 0},
    {"abductor_vic20", 0x1E00, 5, 0xB0, 0},      {"traxx_vic20", 0x1035, 5, 0x30, 0x1046},
    {"hellgate_c64", 0x07C5, 7, 0x30, 0x07D7},   {"hellgate_vic20", 0x12D5, 7, 0x30, 0x12E7},
    {"amc_c64", 0x0450, 7, 0x30, 0x0471},        {"amc_a8", 0x105B, 7, 0x10, 0x1072},
    {"sheep_in_space_c64", 0x040A, 7, 0x30, 0x0420},
    {"rmc_c64", 0x040E, 7, 0x30, 0},             {"romc_c64", 0xCDCF, 10, 0x30, 0},   // (the game's total; $32C0: the stage's own, 0 again at the next)
    {"ancipital_c64", 0x0406, 7, 0x30, 0},       {"mama_llama_c64", 0x07C8, 7, 0xF0, 0},
    {"metagalactic_llamas_c64", 0x07A3, 7, 0x10, 0}, {"metagalactic_llamas_vic20", 0x1FCE, 7, 0x30, 0},
    {"hover_bovver_c64", 0x0790, 7, 0x30, 0},    {"hover_bovver_a8", 0x6390, 7, 0x30, 0},
    {"batalyx_c64", 0x07B7, 8, 0x30, 0},         {"iridis_alpha_c64", 0x0755, 7, 0x30, 0},
    {"syncro_c64", 0x0742, 6, 0x30, 0},          {"syncro_ii_c64", 0x07DE, 8, 0x30, 0},
};
// Iridis Alpha: a score for each planet, counted over into the final one when the game ends (AnimateFinalScoreTally):
// all of them together are the score at any moment. The upper planet's is its row above.
struct Also { const char* version; uint16_t at; };
constexpr Also kAlso[] = {{"iridis_alpha_c64", 0x07CD}, {"iridis_alpha_c64", 0x0719}, {"iridis_alpha_c64", 0x055F}};
// Players who take turns at one score line: the cell that holds `two` in player two's turn.
struct Turn { const char* version; uint16_t cell; uint8_t two; };
constexpr Turn kTurns[] = {
    {"rmc_c64", 0x0409, 0x14},                   // "PLAYER ONE" / "PLAYER TWO"
    {"metagalactic_llamas_c64", 0x07A0, 0x12},   // "PLAYER 1"
    {"hover_bovver_c64", 0x001C, 0x02},          {"hover_bovver_a8", 0x00B9, 0x02},
};
// The BASIC games: their score is a variable, found by its name in BASIC's own table. `times`: the zeros the game
// prints after it. 0: a time ("000123", hours to seconds), the lower the better: there when the game is won (`gate`:
// only while that variable has that value). `board`: a variable that makes a board of its own.
struct Basic { const char* version; const char* name; int times; const char* gate; int value; const char* board; const char* board_name; };
constexpr Basic kBasic[] = {
    {"blitzkrieg_vic20", "SC", 10, "", 0, "", ""},  {"ratman_vic20", "SC", 1, "", 0, "", ""},
    {"rox_iii_vic20", "SC", 100, "", 0, "", ""},    {"rox_64_c64", "PT", 1, "", 0, "", ""},
    {"super_deflex_zx", "sc", 1, "", 0, "", ""},    {"headbangers_heaven_zx", "sc", 1, "", 0, "", ""},
    {"deflex_v_vic20", "T$", 0, "CH", 7, "", ""},   {"3d_labyrinth_vic20", "T$", 0, "", 0, "MM", "maze"},
};
template <class T, size_t N>
const T* Find(const T (&rows)[N], const games8::Version& v) {
  for (const T& r : rows)
    if (std::strncmp(v.id, r.version, std::strlen(r.version)) == 0) return &r;
  return nullptr;
}

constexpr int kSteady = 10;      // frames a score must stand to be believed (a carry in progress reads low, even 0)
constexpr int kWriteAfter = 300; // frames without a point: the run so far is written (a killed program loses little)

using Peek = uint8_t (*)(uint16_t);
struct Track {               // a player's run
  scores::Run run;           // score 0: none under way
  int64_t written = 0;       // the score last written for it
  int64_t seen = -1;
  int same = 0;
  bool state = false;
};
const Rule* g_rule = nullptr;
const Turn* g_turn = nullptr;
const Basic* g_basic = nullptr;
bool g_zx = false;
std::string g_version, g_player;
std::filesystem::path g_userdata;
Track g_track[2];

int64_t Digits(Peek peek, uint16_t at) {   // -1: no number there (a title, a screen being drawn)
  int64_t n = 0;
  for (int i = 0; i < g_rule->digits; ++i) {
    const int d = peek(uint16_t(at + i)) - g_rule->zero;
    if (d < 0 || d > 9) return -1;
    n = n * 10 + d;
  }
  return n;
}

// ---- BASIC's variables ----
int Word(Peek peek, uint16_t at) { return peek(at) | peek(uint16_t(at + 1)) << 8; }
// Commodore BASIC V2: seven bytes each from ($2D) to ($2F): the name's two characters, then five.
int CbmFind(Peek peek, const char* name) {
  const bool text = name[std::strlen(name) - 1] == '$';
  const uint8_t a = uint8_t(name[0]), b = uint8_t((name[1] && name[1] != '$' ? name[1] : 0) | (text ? 0x80 : 0));
  const int end = Word(peek, 0x2F);
  for (int p = Word(peek, 0x2D), i = 0; p + 7 <= end && i < 200; p += 7, ++i)
    if (peek(uint16_t(p)) == a && peek(uint16_t(p + 1)) == b) return p + 2;
  return -1;
}
int64_t CbmNumber(Peek peek, const char* name) {
  const int p = CbmFind(peek, name);
  if (p < 0) return -1;
  const int e = peek(uint16_t(p));
  if (e == 0) return 0;
  const uint32_t m = (uint32_t(peek(uint16_t(p + 1)) | 0x80) << 24) | uint32_t(peek(uint16_t(p + 2)) << 16) |
                     uint32_t(peek(uint16_t(p + 3)) << 8) | peek(uint16_t(p + 4));
  if ((peek(uint16_t(p + 1)) & 0x80) || e > 160) return -1;   // (below 0, or no score)
  return int64_t(std::ldexp(double(m), e - 160) + 0.5);
}
int64_t CbmTime(Peek peek, const char* name) {   // "HHMMSS" as seconds
  const int p = CbmFind(peek, name);
  if (p < 0 || peek(uint16_t(p)) != 6) return -1;
  const int at = Word(peek, uint16_t(p + 1));
  int d[6];
  for (int i = 0; i < 6; ++i)
    if (d[i] = peek(uint16_t(at + i)) - '0'; d[i] < 0 || d[i] > 9) return -1;
  return (d[0] * 10 + d[1]) * 3600 + (d[2] * 10 + d[3]) * 60 + d[4] * 10 + d[5];
}
// The Spectrum's: from (23627), each kind with its own length, $80 at the end. Names of two letters or more only.
int64_t ZxNumber(Peek peek, const char* name) {
  int p = Word(peek, 23627);
  for (int i = 0; i < 300 && p > 16384 && p < 65530; ++i) {
    const uint8_t c = peek(uint16_t(p));
    if (c == 0x80) return -1;
    const int kind = c >> 5;
    if (kind == 3) p += 6;                                   // a number with a one-letter name
    else if (kind == 7) p += 19;                             // a FOR variable
    else if (kind == 5) {                                    // a number with a longer name
      bool same = (c & 31) == (name[0] & 31);
      int n = 1;
      for (;; ++n) {
        const uint8_t ch = peek(uint16_t(p + n));
        same = same && n < int(std::strlen(name)) && (ch & 0x7F) == name[n];
        if ((ch & 0x80) || n > 40) break;
      }
      same = same && n == int(std::strlen(name)) - 1;
      p += n + 1;
      if (same) {
        const int e = peek(uint16_t(p));
        if (e == 0) return peek(uint16_t(p + 1)) ? -1 : Word(peek, uint16_t(p + 2));
        const uint32_t m = (uint32_t(peek(uint16_t(p + 1)) | 0x80) << 24) | uint32_t(peek(uint16_t(p + 2)) << 16) |
                           uint32_t(peek(uint16_t(p + 3)) << 8) | peek(uint16_t(p + 4));
        if ((peek(uint16_t(p + 1)) & 0x80) || e > 168) return -1;
        return int64_t(std::ldexp(double(m), e - 160) + 0.5);
      }
      p += 5;
    } else p += 3 + Word(peek, uint16_t(p + 1));             // text and arrays
  }
  return -1;
}

int64_t Read(Peek peek, int player) {
  if (g_basic) {
    if (player) return -1;
    if (g_basic->times) {
      const int64_t n = g_zx ? ZxNumber(peek, g_basic->name) : CbmNumber(peek, g_basic->name);
      return n < 0 ? -1 : n * g_basic->times;
    }
    if (*g_basic->gate && CbmNumber(peek, g_basic->gate) != g_basic->value) return -1;
    return CbmTime(peek, g_basic->name);
  }
  if (g_turn) {
    if ((peek(g_turn->cell) == g_turn->two) != (player == 1)) return -1;
  } else if (player && !g_rule->second) return -1;
  int64_t n = Digits(peek, player && !g_turn ? g_rule->second : g_rule->at);
  if (n >= 0)
    for (const Also& a : kAlso)
      if (g_version.rfind(a.version, 0) == 0) n += std::max<int64_t>(0, Digits(peek, a.at));
  return n;
}
void Write(Track& t) {
  if (t.run.score > 0 && t.run.score != t.written && scores::Add(g_userdata, t.run)) t.written = t.run.score;
}
void Over(Track& t) {
  Write(t);
  t = {};
  t.run.version = g_version;
  t.run.player = g_player;
  if (&t == &g_track[1]) t.run.player = "Player 2";
}
// A note once in a run stays: slowed down for a while is slowed down.
void Merge(std::string& all, const std::string& now) {
  for (size_t i = 0; i < now.size();) {
    size_t e = now.find(',', i);
    if (e == std::string::npos) e = now.size();
    const std::string one = now.substr(i, e - i);
    if (!one.empty() && ("," + all + ",").find("," + one + ",") == std::string::npos) all += (all.empty() ? "" : ",") + one;
    i = e + 1;
  }
}
}  // namespace

bool Known(const games8::Version& v) { return Find(kRules, v) || Find(kBasic, v); }

void Start(const games8::Version& v, const std::filesystem::path& userdata) {
  g_rule = userdata.empty() ? nullptr : Find(kRules, v);
  g_basic = userdata.empty() ? nullptr : Find(kBasic, v);
  g_turn = Find(kTurns, v);
  g_zx = v.system == games8::System::Spectrum;
  g_userdata = userdata;
  g_version = v.id;
  g_player = scores::PlayerName(userdata);
  for (Track& t : g_track) t = {}, Over(t);
}

void Over() {
  if (g_rule || g_basic)
    for (Track& t : g_track) Over(t);
}

void StateLoaded() {
  Over();
  for (Track& t : g_track) t.state = true;
}

void Frame(uint8_t (*peek)(uint16_t), const std::string& notes) {
  if (!g_rule && !g_basic) return;
  const bool timed = g_basic && !g_basic->times;
  for (int player = 0; player < 2; ++player) {
    Track& t = g_track[player];
    const int64_t s = Read(peek, player);
    if (s < 0) {
      t.same = 0, t.seen = -1;
      if (timed && t.run.score > 0) Over(t);   // (a time is there from the win to the next game)
      continue;
    }
    t.same = s == t.seen ? t.same + 1 : 0;
    t.seen = s;
    if (t.same == kSteady) {
      if (s == 0) {   // a new game (a run on from a state that stands at 0: still that state's)
        if (t.run.score > 0) Over(t), t.seen = 0;
      } else if (s != t.run.score) {   // (down as well: Matrix takes points away)
        if (t.run.id.empty()) t.run.id = scores::NewId(), t.run.notes = t.state ? "state" : "";
        t.run.score = s;
        t.run.time = int64_t(std::time(nullptr));
        Merge(t.run.notes, notes);
        if (timed) Merge(t.run.notes, "time");
        if (g_basic && *g_basic->board)
          t.run.board = g_basic->board_name + (" " + std::to_string(CbmNumber(peek, g_basic->board)));
        if (timed) Write(t);
      }
    } else if (t.same == kWriteAfter) Write(t);
  }
}

}  // namespace scores8
