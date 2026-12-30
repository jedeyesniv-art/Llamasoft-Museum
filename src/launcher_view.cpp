// launcher_view.cpp - the launcher's look; see launcher_view.h. The new look (owner 2026-12-19; mock-ups:
// tools/launcher_mockup.py): the Steam key art's rust red field with scanlines, warm white, black for the bottom bar
// and the panels, the darker red for the header and the shelves; Inter throughout (sansfont); square corners; still
// and quiet - no moving background, no glow, the selection a warm white frame. SDL's 2D renderer.
// The look before (neon on black, the pixel font, each game's moving background, the Strip of covers) is in git
// history up to 2026-12-19.
#include "launcher_view.h"
#include "launcher_docs.h"
#include "launcher_scores.h"
#include "settings.h"
#include "collection.h"

#include "pads.h"
#include "sansfont.h"

#include <algorithm>
#include <cmath>
#include <cstdio>
#include <cstring>
#include <map>

namespace fs = std::filesystem;

namespace lview {
namespace {

using sans::Col;
using sans::Weight;

// ---- the colours (tools/steam_art.py's field and ink) ----
constexpr Col kField{170 / 255.f, 70 / 255.f, 20 / 255.f};    // the rust red
constexpr Col kInk{250 / 255.f, 238 / 255.f, 214 / 255.f};    // the warm white
constexpr Col kAccent{236 / 255.f, 140 / 255.f, 74 / 255.f};   // (launcher_scores.cpp's kHead)
constexpr Col kDark{24 / 255.f, 20 / 255.f, 18 / 255.f};      // near-black, warm: the bottom bar, panels, tiles
constexpr Col kDeep{120 / 255.f, 46 / 255.f, 12 / 255.f};     // the red a step darker: the header and the shelves
constexpr Col kSoft{236 / 255.f, 214 / 255.f, 190 / 255.f};   // quieter ink on red
constexpr Col kDim{200 / 255.f, 188 / 255.f, 168 / 255.f};    // quieter ink on dark
constexpr Col kWarn{255 / 255.f, 196 / 255.f, 120 / 255.f};   // a game that needs setting up
constexpr Col kMuseum{22 / 255.f, 74 / 255.f, 96 / 255.f};    // the museum's colourway: its door
constexpr Col kButton{62 / 255.f, 52 / 255.f, 46 / 255.f};     // a button on the dark (touch)
constexpr float kScan = 0.86f;                                // the scanlines' darker half

// Our llama (tools/steam_art.py's LLAMA), 24 x 22 cells.
const char* const kLlama[] = {
    "..................X.X...", "..................XXX...", ".................XXXXX..", ".................XXXXXXX",
    ".................XXXX...", ".................XXX....", ".................XXX....", ".................XXX....",
    ".................XXX....", ".................XXX....", ".XX..............XXX....", "..XXXXXXXXXXXXXXXXXX....",
    "..XXXXXXXXXXXXXXXXXX....", "...XXXXXXXXXXXXXXXXX....", "...XXXXXXXXXXXXXXXX.....", "....XXXXXXXXXXXXXX......",
    "....XX.XX.....XX.XX.....", "....XX.XX.....XX.XX.....", "....XX.XX.....XX.XX.....", "....XX.XX.....XX.XX.....",
    "....XX.XX.....XX.XX.....", "...XXX.XXX...XXX.XXX....",
};

// A cover (<art dir>\<key>.png), loaded when first shown: an entry's cover can change with its version (Entry::art).
std::map<std::string, SDL_Texture*> g_covers;
std::map<std::string, SDL_Texture*> g_icons;   // the mosaic's icons, loaded when first shown (nullptr: none)

struct Art {
  std::string shown, from;   // the cover keys: the one shown, the one it crossfades from
  float mix = 1.f;           // 0 -> 1: from -> shown
};

SDL_Renderer* g_ren = nullptr;
std::vector<Entry> g_entries;
std::vector<Art> g_art;
fs::path g_dir;
std::vector<float> g_fades;   // 0 .. 1 per entry: the selection's frame coming and going
int g_warp = -1;
std::string g_extra_hint;
double g_warp_t = 0.0;
int g_w = 0, g_h = 0;
Layout g_layout = Layout::Mosaic;
std::vector<std::string> g_shelves;   // SetShelves
int g_shelf = 0;
float g_list_scroll = 0.f;   // the list view's eased scroll
bool g_list_snap = true;
bool g_museum_door = false;

// ---- touch: a page pulled by a finger, gliding on (launcher_view.h) ----
bool g_touch = false, g_by_touch = false;
struct Page {               // the games (whichever view), or the list's notes
  bool free = false;        // where the finger left it, not where the selection is
  float pull = 0;           // not taken yet, pixels
  float speed = 0;          // pixels a second, down the page
  uint64_t moved = 0;       // when it was last pulled
};
Page g_games_page, g_notes_page;
Page* g_pulled = nullptr;
bool g_glided = false;
SDL_FRect g_notes_box{};    // the list's panel, this frame
int g_sel_was = -1;

// The page's place for this frame, if a finger has it (or had it last).
bool Pulled(Page& p, float& scroll, float most, float dt) {
  if (!p.free) return false;
  if (g_pulled == &p) scroll += p.pull, p.pull = 0;
  else scroll += p.speed * dt, p.speed *= std::pow(0.12f, dt);
  if (scroll <= 0 || scroll >= most) scroll = std::clamp(scroll, 0.f, std::max(0.f, most)), p.speed = 0;
  if (std::fabs(p.speed) < 12) p.speed = 0;
  return true;
}

SDL_Surface* LoadRGBA(const fs::path& p) {
  SDL_Surface* s = SDL_LoadPNG(p.string().c_str());
  if (!s) return nullptr;
  SDL_Surface* c = SDL_ConvertSurface(s, SDL_PIXELFORMAT_RGBA32);
  SDL_DestroySurface(s);
  return c;
}
SDL_Texture* MakeTexture(SDL_Surface* s) {
  SDL_Texture* t = SDL_CreateTextureFromSurface(g_ren, s);
  if (t) {
    SDL_SetTextureBlendMode(t, SDL_BLENDMODE_BLEND);
    SDL_SetTextureScaleMode(t, SDL_SCALEMODE_LINEAR);
  }
  return t;
}
SDL_Texture* CoverOf(const std::string& key) {
  auto it = g_covers.find(key);
  if (it != g_covers.end()) return it->second;
  SDL_Texture* t = nullptr;
  if (SDL_Surface* s = LoadRGBA(g_dir / (key + ".png"))) {
    t = MakeTexture(s);
    SDL_DestroySurface(s);
  }
  return g_covers[key] = t;
}
std::string CoverKey(const Entry& e) { return e.art.empty() ? e.id : e.art; }
SDL_Texture* IconOf(const std::string& id) {
  auto it = g_icons.find(id);
  if (it != g_icons.end()) return it->second;
  SDL_Texture* t = nullptr;
  if (SDL_Surface* s = LoadRGBA(g_dir / "icons" / (id + ".png"))) {
    t = MakeTexture(s);
    // pixel art (a sprite, a few dozen pixels) scaled sharp; a full-size icon (iOS, Windows) smooth
    if (t && s->w <= 128) SDL_SetTextureScaleMode(t, SDL_SCALEMODE_NEAREST);
    SDL_DestroySurface(s);
  }
  return g_icons[id] = t;
}

// ---- drawing helpers ----
float W() { return float(g_w); }
float H() { return float(g_h); }
float U() { return H() / 1080.f; }   // the design's unit: one pixel of a 1080-line screen

void Fill(float x, float y, float w, float h, Col c, float a = 1.f) {
  if (w <= 0 || h <= 0) return;
  SDL_SetRenderDrawBlendMode(g_ren, SDL_BLENDMODE_BLEND);
  SDL_SetRenderDrawColorFloat(g_ren, c.r, c.g, c.b, a);
  const SDL_FRect r{std::round(x), std::round(y), std::round(w), std::round(h)};
  SDL_RenderFillRect(g_ren, &r);
}
// A red area: the field with a scanline in every row of 4 units (the lower half a step darker), as the key art.
void Field(float x, float y, float w, float h, Col c = kField) {
  Fill(x, y, w, h, c);
  const int p = std::max(2, int(std::lround(4 * U())));
  const Col d{c.r * kScan, c.g * kScan, c.b * kScan};
  SDL_SetRenderDrawBlendMode(g_ren, SDL_BLENDMODE_NONE);
  SDL_SetRenderDrawColorFloat(g_ren, d.r, d.g, d.b, 1);
  const int y0 = int(std::lround(y)), y1 = int(std::lround(y + h));
  for (int yy = y0 - y0 % p + p / 2; yy < y1; yy += p) {
    const int top = std::max(yy, y0), bot = std::min(yy + p - p / 2, y1);
    if (bot <= top) continue;
    const SDL_FRect r{std::round(x), float(top), std::round(w), float(bot - top)};
    SDL_RenderFillRect(g_ren, &r);
  }
}
// t drawn to fill the box (its shape kept, the overflow cut off evenly) or fitted inside it.
void Picture(SDL_Texture* t, float x, float y, float w, float h, bool fill, float a = 1.f) {
  float tw = 0, th = 0;
  if (!t || !SDL_GetTextureSize(t, &tw, &th) || tw <= 0 || th <= 0) return;
  SDL_SetTextureColorModFloat(t, 1, 1, 1);
  SDL_SetTextureAlphaModFloat(t, a);
  if (fill) {
    const float k = std::max(w / tw, h / th), sw = w / k, sh = h / k;
    const SDL_FRect src{(tw - sw) / 2, (th - sh) / 2, sw, sh}, dst{std::round(x), std::round(y), std::round(w), std::round(h)};
    SDL_RenderTexture(g_ren, t, &src, &dst);
  } else {
    const float k = std::min(w / tw, h / th);
    const SDL_FRect dst{std::round(x + (w - tw * k) / 2), std::round(y + (h - th * k) / 2), std::round(tw * k), std::round(th * k)};
    SDL_RenderTexture(g_ren, t, nullptr, &dst);
  }
}
void Llama(float x, float y, float cell, Col c) {
  for (int r = 0; r < 22; ++r)
    for (int k = 0; k < 24; ++k)
      if (kLlama[r][k] == 'X') Fill(x + k * cell, y + r * cell, cell, cell, c);
}
void Text(const std::string& s, float x, float y, float size, Col c, Weight w = sans::Regular, int align = -1, float a = 1.f) {
  sans::Text(g_ren, s, x, y, size, c, a, align, w);
}
float Tw(const std::string& s, float size, Weight w = sans::Regular) { return sans::Width(s, size, w); }

// The launcher's facts arrive in capitals (the old look's pixel font): shown as written words (sans::Titled).
std::string Nice(const std::string& s) { return sans::Titled(s); }
// A sentence from capitals: "SETUP NEEDED" -> "Setup needed" (names kept as Nice keeps them).
std::string Sentence(const std::string& s) {
  std::string n = Nice(s);
  bool any_lower = false;
  for (char c : s) any_lower |= std::islower(static_cast<unsigned char>(c)) != 0;
  if (any_lower) return s;
  bool first = true;
  std::string out;
  for (size_t i = 0; i < n.size();) {
    if (n[i] == ' ') { out += n[i++]; continue; }
    size_t j = n.find(' ', i);
    if (j == std::string::npos) j = n.size();
    std::string word = n.substr(i, j - i);
    int caps = 0;
    for (char c : word) caps += std::isupper(static_cast<unsigned char>(c)) != 0;
    if (!first && caps == 1 && std::isupper(static_cast<unsigned char>(word[0])) && word.size() > 1)   // an ordinary word
      word[0] = char(std::tolower(static_cast<unsigned char>(word[0])));
    out += word;
    first = false;
    i = j;
  }
  return out;
}

std::string g_filter_note;
bool g_b_clears = false;
std::string g_jump_hint = "YEAR";
int g_doc_pick = -1;        // SetDocPick
const lscores::Glance* g_glance = nullptr;   // SetGlance
float g_notes_scroll = 0;   // the list's notes: lines scrolled (ScrollNotes)

// Touch / mouse: what was drawn where (this frame), newest first when asked.
struct HitRect { float x, y, w, h; Hit hit; };
std::vector<HitRect> g_hits;
float g_row_pitch = 60.f;
void AddHit(HitKind kind, int index, float x, float y, float w, float h) { g_hits.push_back({x, y, w, h, {kind, index}}); }

// ---- the frame round every view: the header, the shelves, the bottom bar's hints ----
float HeaderH() { return 118 * U(); }
float ShelfH() { return 64 * U(); }
float Margin() { return 72 * U(); }

void Header(int sel, int n) {
  const float w = W(), u = U();
  Fill(0, 0, w, HeaderH() + ShelfH(), kDeep);
  Llama(Margin(), 26 * u, std::max(1.f, std::round(3 * u)), kInk);
  Text(collection::kName, 160 * u, 26 * u, 36 * u, kInk, sans::SemiBold);
  Text("Collection", 160 * u, 72 * u, 22 * u, kSoft);
  float right = w - Margin();
  if (g_museum_door) {   // the museum's door: its own colourway, its own button
    const std::string label = "{RS}  Walk the museum";
    const float bw = sans::RichWidth(label, 22 * u, sans::SemiBold) + 44 * u, bh = 52 * u, bx = right - bw, by = 34 * u;
    Fill(bx, by, bw, bh, kMuseum);
    sans::Rich(g_ren, label, bx + 22 * u, by + (bh - 22 * u) / 2 - 2 * u, 22 * u, kInk, kMuseum, 1, -1, sans::SemiBold);
    AddHit(HitKind::Hint, kHintMuseum, bx, by, bw, bh);
    right = bx - 36 * u;
  }
  else if (g_touch) {   // (no door here: the next view)
    static const char* const kNames[] = {"Grid", "Mosaic", "List"};
    const std::string label = std::string("View:  ") + kNames[int(g_layout)];
    const float bw = Tw("View:  Mosaic", 26 * u, sans::SemiBold) + 56 * u, bh = 70 * u, bx = right - bw, by = 24 * u;
    Fill(bx, by, bw, bh, kInk);
    Text(label, bx + bw / 2, by + (bh - 26 * u) / 2 - 2 * u, 26 * u, kField, sans::SemiBold, 0);
    AddHit(HitKind::Hint, kHintView, bx - 20 * u, 0, bw + 20 * u + Margin(), HeaderH());
    right = bx - 36 * u;
  }
  std::string count = std::to_string(sel + 1) + " of " + std::to_string(n);
  if (!g_filter_note.empty()) count = Nice(g_filter_note) + "     " + count;
  Text(count, right, 49 * u, 20 * u, kSoft, sans::Regular, 1);

  // the shelves: "LB  All  Favourites  VIC-20 ...  RB", the one shown a warm white box; scrolled to keep it in view
  if (g_shelves.empty()) return;
  const float y = HeaderH(), size = 22 * u, gap = 40 * u;
  std::vector<std::string> names;
  std::vector<float> xs, ws;
  float total = 0;
  for (const std::string& s : g_shelves) {
    names.push_back(Nice(s));
    ws.push_back(Tw(names.back(), size, sans::Medium));
    xs.push_back(total);
    total += ws.back() + gap;
  }
  total -= gap;
  const int cur = std::clamp(g_shelf, 0, int(names.size()) - 1);
  const float left = Margin() + 70 * u, room = w - 2 * Margin() - 140 * u;
  const float cur_mid = xs[cur] + ws[cur] / 2;
  const float off = total <= room ? left : std::clamp(left + room / 2 - cur_mid, left + room - total, left);
  float x_max = left;
  for (size_t i = 0; i < names.size(); ++i) {
    const float x = off + xs[i];
    if (x < left - 1 || x + ws[i] > left + room + 1) continue;
    x_max = std::max(x_max, x + ws[i]);
    const bool on = int(i) == cur;
    if (on) Fill(x - 16 * u, y + 10 * u, ws[i] + 32 * u, 44 * u, kInk);
    Text(names[i], x, y + 20 * u, size, on ? kField : kInk, on ? sans::SemiBold : sans::Medium);
    AddHit(HitKind::Shelf, int(i), x - gap / 2, y, ws[i] + gap, ShelfH());
  }
  if (Fingers()) {
    Text("\xe2\x86\x90", Margin() + 10 * u, y + 14 * u, 32 * u, kInk, sans::SemiBold);
    Text("\xe2\x86\x92", x_max + 34 * u, y + 14 * u, 32 * u, kInk, sans::SemiBold);
  } else {
    sans::Rich(g_ren, "{LB}", Margin(), y + 20 * u, 24 * u, kInk, kDeep);
    sans::Rich(g_ren, "{RB}", x_max + 24 * u, y + 20 * u, 24 * u, kInk, kDeep);
  }
  AddHit(HitKind::Hint, kHintShelfPrev, Margin() - 10 * u, y, 70 * u, ShelfH());
  AddHit(HitKind::Hint, kHintShelfNext, x_max + 14 * u, y, 70 * u, ShelfH());
}

// For fingers: a row of buttons instead, the first the one that matters.
constexpr float kButtonH = 72;
void ButtonRow(const Entry& e, float y, bool list) {
  const float u = U(), size = 26 * u, gap = 16 * u, bh = kButtonH * u;
  std::vector<std::pair<std::string, int>> parts;
  if (list && g_doc_pick >= 0 && !ldocs::For(e.id).empty()) parts = {{"Read it", kHintStart}, {"Back to the text", kHintB}};
  else {
    parts.push_back({Sentence(e.action), kHintStart});
    if (e.can_favourite) parts.push_back({e.favourite ? "Take off favourites" : "Favourite", kHintFavourite});
    if (!list && g_glance && g_glance->kept) parts.push_back({"High scores", kHintScores});
    parts.push_back({"Filter and sort", kHintFilter});
    parts.push_back({"Menu", kHintMenu});
    if (g_b_clears) parts.push_back({"All games", kHintB});
  }
  float x = Margin();
  for (size_t i = 0; i < parts.size(); ++i) {
    const float bw = Tw(parts[i].first, size, sans::SemiBold) + 56 * u;
    Fill(x, y, bw, bh, i ? kButton : kInk);
    Text(parts[i].first, x + bw / 2, y + (bh - size) / 2 - 2 * u, size, i ? kInk : kField, sans::SemiBold, 0);
    AddHit(HitKind::Hint, parts[i].second, x - gap / 2, y - 8 * u, bw + gap, bh + 24 * u);
    x += bw + gap;
  }
}

// The hint row: "(A) Start   (Y) Favourite ..." from the left margin - each part also a button for touch / mouse.
void HintRow(const Entry& e, float y, bool list) {
  const float w = W(), u = U();
  std::vector<std::pair<std::string, int>> parts;
  const bool docs = list && !ldocs::For(e.id).empty(), picking = docs && g_doc_pick >= 0;
  if (picking) {
    parts = {{"{A}  Open", kHintStart}, {"\xe2\x86\x90 \xe2\x86\x92  Choose", 0}, {"{B}  Back to the games", kHintB}};
  } else {
  parts.push_back({"{A}  " + Sentence(e.action), kHintStart});
  if (!e.variant_name.empty()) parts.push_back({"{X}  Version", kHintVersion});
  if (e.can_favourite) parts.push_back({e.favourite ? "{Y}  Unfavourite" : "{Y}  Favourite", kHintFavourite});
  if (!list && g_glance && g_glance->kept) parts.push_back({"Hold  {Y}  High scores", kHintScores});   // (the list's panel says it)
  if (list) parts.push_back({"\xe2\x86\x90 \xe2\x86\x92  " + Sentence(g_jump_hint), 0});
  parts.push_back({"{LB} {RB}  Shelf", kHintShelfNext});
  parts.push_back({"{LT} {RT}  View", kHintView});
  parts.push_back({"{START}  Filter", kHintFilter});
  parts.push_back({"{BACK}  Menu", kHintMenu});
  parts.push_back({g_b_clears ? "{B}  All games" : "{B}  Quit", kHintB});
  if (!g_extra_hint.empty()) parts.push_back({Sentence(g_extra_hint), 0});
  }
  float size = 20 * u, gap = 36 * u;
  auto total = [&] {
    float t = 0;
    for (const auto& p : parts) t += sans::RichWidth(p.first, size, sans::Medium) + gap;
    return t - gap;
  };
  const float room = w - 2 * Margin();
  if (const float t = total(); t > room) size *= room / t, gap *= room / t;
  float x = Margin();
  for (const auto& [text, act] : parts) {
    const float tw = sans::Rich(g_ren, text, x, y, size, kInk, kDark, 1, -1, sans::Medium);
    if (act) AddHit(HitKind::Hint, act, x - gap / 2, y - 14 * u, tw + gap, size + 28 * u);
    x += tw + gap;
  }
}

// A one-line note (a game that cannot start, a favourite added): a dark box with the words, centred at y.
void Message(const std::string& message, float y) {
  if (message.empty()) return;
  const float u = U(), size = 22 * u;
  const std::string m = Sentence(message);
  const float tw = Tw(m, size, sans::Medium);
  Fill(W() / 2 - tw / 2 - 24 * u, y - 12 * u, tw + 48 * u, size + 24 * u, kDark);
  Text(m, W() / 2, y, size, kInk, sans::Medium, 0);
}

std::string SubLine(const Entry& e) {
  std::string a = Nice(e.line1);
  for (size_t p; (p = a.find(" - ")) != std::string::npos;) a.replace(p, 3, "     ");
  return a + (e.line2.empty() ? "" : "     " + Nice(e.line2));
}

// The bottom bar of the mosaic and the grid: the game in focus - its name, its line; at the right its version (X),
// status and setup help (a game with help to show grows the bar upward, over the tiles); then the hints.
float BandH() { return (Fingers() ? 206 : 170) * U(); }
void Band(int sel, const std::string& message) {
  const float w = W(), h = H(), u = U();
  const Entry& e = g_entries[sel];
  const float hl = 24 * u;
  const float need = 26 * u + (e.variant_name.empty() ? 0 : 40 * u) + (e.status.empty() ? 0 : 30 * u) + e.help.size() * hl +
                     60 * u;
  const float by = std::min(h - BandH(), h - need);
  Fill(0, by, w, h - by, kDark);
  const float base = h - BandH();
  const bool scores = g_glance && g_glance->kept && e.status.empty() && e.help.empty();
  const float sx = std::round(w * 0.43f), room = scores ? sx - Margin() - 40 * u : (w - 2 * Margin()) * 0.6f;
  if (scores && !g_glance->slides.empty()) {   // one of its best scores, fading to the next
    const lscores::Slide& s = g_glance->slides[g_glance->slide];
    const float a = g_glance->slide_a, sw = w * 0.76f - sx;
    Text(s.head, sx, base + 22 * u, 20 * u, kAccent, sans::SemiBold, -1, a);
    const float hw = Tw(s.head, 20 * u, sans::SemiBold) + 14 * u;
    if (!s.board.empty()) Text(sans::Fit(s.board, 20 * u, sw - hw), sx + hw, base + 22 * u, 20 * u, kDim, sans::Regular, -1, a);
    float x = sx;
    if (!s.score.empty()) {
      Text(s.score, x, base + 54 * u, 40 * u, kInk, sans::SemiBold, -1, a);
      x += Tw(s.score, 40 * u, sans::SemiBold) + 20 * u;
    }
    const std::string name = sans::Fit(s.name, 24 * u, sx + sw - x, sans::Medium);
    Text(name, x, base + 66 * u, 24 * u, kInk, sans::Medium, -1, a);
    if (!name.empty()) x += Tw(name, 24 * u, sans::Medium) + 18 * u;
    if (x + Tw(s.note, 18 * u) < sx + sw) Text(s.note, x, base + 71 * u, 18 * u, kDim, sans::Regular, -1, a);
    AddHit(HitKind::Hint, kHintScores, sx - 10 * u, base + 8 * u, sw, 100 * u);
  }
  Text(sans::Fit(Nice(e.title), 44 * u, room, sans::SemiBold), Margin(), base + 16 * u, 44 * u, kInk, sans::SemiBold);
  if (e.favourite)
    Text("\xe2\x98\x85", Margin() + std::min(room, Tw(Nice(e.title), 44 * u, sans::SemiBold)) + 16 * u, base + 22 * u, 34 * u, kInk);
  Text(sans::Fit(SubLine(e), 22 * u, room), Margin(), base + 72 * u, 22 * u, kDim);
  float ry = by + 26 * u;
  if (!e.variant_name.empty()) {
    const std::string v = Fingers() ? Nice(e.variant_name) + "  \xe2\x86\x92" : "{X}  " + Nice(e.variant_name);
    const float in = g_touch ? 20 * u : 0;   // a button round it
    if (g_touch) {
      const float bw = sans::RichWidth(v, 24 * u, sans::Medium) + 2 * in;
      Fill(w - Margin() - bw, ry - 14 * u, bw, 54 * u, kButton);
    }
    AddHit(HitKind::Hint, kHintVersion, w * 0.66f, by, w * 0.34f, 74 * u);
    const float vw = in + sans::Rich(g_ren, v, w - Margin() - in, ry, 24 * u, kInk, kDark, 1, 1, sans::Medium);
    std::string count = e.variant_count;
    for (char& c : count) c = char(std::tolower(static_cast<unsigned char>(c)));
    Text(count, w - Margin() - vw - in - 24 * u, ry + 4 * u, 18 * u, kDim, sans::Regular, 1);
    ry += 40 * u;
  }
  if (!e.status.empty()) {
    Text(Sentence(e.status), w - Margin(), ry, 22 * u, kWarn, sans::Medium, 1);
    ry += 30 * u;
  }
  for (const std::string& line : e.help) {
    Text(sans::Fit(Sentence(line), 18 * u, (w - 2 * Margin()) * 0.5f), w - Margin(), ry, 18 * u, kWarn, sans::Regular, 1);
    ry += hl;
  }
  if (Fingers()) ButtonRow(e, h - (kButtonH + 22) * u, false);
  else HintRow(e, h - 50 * u, false);
  Message(message, by - 64 * u);
}

// A tile's frame while it is the selection: warm white, a little out from the tile (f 0 .. 1 as it comes and goes).
void SelFrame(float x, float y, float w, float h, float f, float t) {
  if (f < 0.02f) return;
  const float g = t * f;
  Fill(x - g, y - g, w + 2 * g, h + 2 * g, kInk, std::min(1.f, f * 1.5f));
}

// ---- the mosaic: square tiles, most of the collection at once - each game's icon ----
int g_mosaic_cols = 12;
float g_mosaic_scroll = 0.f, g_mosaic_target = 0.f;
bool g_mosaic_snap = true;

void MosaicBody(int sel, float dt, const std::string& message) {
  const float w = W(), h = H(), u = U();
  const int n = int(g_entries.size());
  // 12 on 16:9, six rows: 72 tiles, the whole collection on one screen (owner 2026-12-14); a 16:10 screen gets the
  // same columns (deeper, not narrower) and its extra depth as rows
  // (a phone: 15 x 4 = its 60 games, flush; the tiles as large as that leaves room for)
  const int cols = g_touch ? 15 : std::clamp(int(std::lround(std::max(w / h, 16.f / 9) * 6.75f)), 8, 16);
  g_mosaic_cols = cols;
  const int vis_rows = g_touch ? 4 : 6;
  const float gap = 14 * u, span_top = HeaderH() + ShelfH(), span = h - BandH() - span_top;
  const float ts = std::floor(std::min((span - 48 * u - gap * (vis_rows - 1)) / vis_rows, (w - 2 * Margin() - gap * (cols - 1)) / cols));
  const float view = vis_rows * ts + (vis_rows - 1) * gap, top = span_top + (span - view) / 2, bottom = top + view;
  const float pitch = ts + gap, x0 = std::round((w - (cols * ts + (cols - 1) * gap)) / 2);
  const int rows = (n + cols - 1) / cols, srow = sel / cols;
  const float total = rows * pitch - gap;
  const float used = std::min(total, view), y0 = top + (view - used) / 2;   // a short shelf: in the middle
  if (srow * pitch < g_mosaic_target) g_mosaic_target = srow * pitch;
  if (srow * pitch + ts > g_mosaic_target + view) g_mosaic_target = srow * pitch + ts - view;
  g_mosaic_target = std::clamp(g_mosaic_target, 0.f, std::max(0.f, total - view));
  if (g_mosaic_snap) g_mosaic_scroll = g_mosaic_target, g_mosaic_snap = false;
  if (Pulled(g_games_page, g_mosaic_scroll, total - view, dt)) g_mosaic_target = g_mosaic_scroll;
  else g_mosaic_scroll += (g_mosaic_target - g_mosaic_scroll) * (1 - std::pow(0.00002f, dt));
  g_row_pitch = pitch;

  const SDL_Rect clip{0, int(top - gap), g_w, int(view + gap * 2)};
  SDL_SetRenderClipRect(g_ren, &clip);
  auto tile = [&](int i) {
    const int r = i / cols, c = i % cols;
    const float x = x0 + c * pitch, y = std::round(y0 + r * pitch - g_mosaic_scroll);
    if (y > bottom + gap || y + ts < top - gap) return;
    AddHit(HitKind::Game, i, x, y, ts, ts);
    const Entry& t = g_entries[i];
    SelFrame(x, y, ts, ts, g_fades[i], 10 * u);
    Fill(x, y, ts, ts, kDark);
    if (SDL_Texture* icon = IconOf(t.id)) {   // fitted with a margin
      const float m = std::round(ts * 0.12f);
      Picture(icon, x + m, y + m, ts - 2 * m, ts - 2 * m, false);
    } else if (SDL_Texture* cover = CoverOf(CoverKey(t))) {   // the cover's middle, square
      Picture(cover, x, y, ts, ts, true);
    } else {
      const std::string name = Nice(t.title);
      Text(sans::Fit(name, 16 * u, ts - 12 * u), x + ts / 2, y + ts / 2 - 8 * u, 16 * u, kInk, sans::Medium, 0);
    }
    if (!t.ready) Fill(x, y, ts, ts, kDark, 0.6f);
    if (t.favourite) Text("\xe2\x98\x85", x + ts - 6 * u, y + 2 * u, 20 * u, kInk, sans::Regular, 1);
  };
  for (int i = 0; i < n; ++i)
    if (i != sel) tile(i);
  tile(sel);
  SDL_SetRenderClipRect(g_ren, nullptr);
  Band(sel, message);
}

// ---- the grid (Steam-like): 3:4 cover tiles, 6 across on 16:9 (5 on 16:10, more on wider) ----
int g_grid_cols = 6;
float g_grid_scroll = 0.f, g_grid_target = 0.f;
bool g_grid_snap = true;

void GridBody(int sel, float dt, const std::string& message) {
  const float w = W(), h = H(), u = U();
  const int n = int(g_entries.size());
  const int cols = std::clamp(int(std::lround(std::max(w / h, 16.f / 9) * 3.4f)), 4, 8);
  g_grid_cols = cols;
  const float gap = 34 * u, top = HeaderH() + ShelfH(), bottom = h - BandH(), view = bottom - top;
  const float tw = std::floor((w - 2 * Margin() - gap * (cols - 1)) / cols * 0.94f), th = std::floor(tw * 4 / 3);
  const float x0 = std::round((w - (cols * tw + (cols - 1) * gap)) / 2), pitch = th + gap, lead = 40 * u;
  const int rows = (n + cols - 1) / cols, srow = sel / cols;
  const float total = lead + rows * pitch;
  // the selection's row whole on screen, the next row peeking
  if (srow * pitch < g_grid_target) g_grid_target = srow * pitch;
  if (lead + srow * pitch + th + lead > g_grid_target + view) g_grid_target = lead + srow * pitch + th + lead - view;
  g_grid_target = std::clamp(g_grid_target, 0.f, std::max(0.f, total - view));
  if (g_grid_snap) g_grid_scroll = g_grid_target, g_grid_snap = false;
  if (Pulled(g_games_page, g_grid_scroll, total - view, dt)) g_grid_target = g_grid_scroll;
  else g_grid_scroll += (g_grid_target - g_grid_scroll) * (1 - std::pow(0.00002f, dt));
  g_row_pitch = pitch;

  const SDL_Rect clip{0, int(top), g_w, int(view)};
  SDL_SetRenderClipRect(g_ren, &clip);
  auto tile = [&](int i) {
    const int r = i / cols, c = i % cols;
    const float x = x0 + c * (tw + gap), y = std::round(top + lead + r * pitch - g_grid_scroll);
    if (y > bottom || y + th < top) return;
    AddHit(HitKind::Game, i, x, std::max(y, top), tw, std::min(y + th, bottom) - std::max(y, top));
    const Entry& t = g_entries[i];
    const Art& art = g_art[i];
    SelFrame(x, y, tw, th, g_fades[i], 12 * u);
    Fill(x, y, tw, th, kDark);
    SDL_Texture* cover = CoverOf(art.shown);
    SDL_Texture* old = art.mix < 1.f ? CoverOf(art.from) : nullptr;
    if (old) Picture(old, x, y, tw, th, true);
    if (cover) Picture(cover, x, y, tw, th, true, art.mix);
    if (!cover && !old) {   // no cover: the name
      const std::vector<std::string> lines = sans::Wrap(Nice(t.title), 26 * u, tw - 32 * u, sans::SemiBold);
      float ty = y + th / 2 - lines.size() * 16 * u;
      for (const std::string& l : lines) Text(l, x + tw / 2, ty, 26 * u, kInk, sans::SemiBold, 0), ty += 32 * u;
    }
    if (!t.ready) Fill(x, y, tw, th, kDark, 0.6f);
    if (t.favourite) {
      Fill(x + tw - 44 * u, y, 44 * u, 44 * u, kDark);
      Text("\xe2\x98\x85", x + tw - 22 * u, y + 6 * u, 28 * u, kInk, sans::Regular, 0);
    }
  };
  for (int i = 0; i < n; ++i)
    if (i != sel) tile(i);
  tile(sel);
  SDL_SetRenderClipRect(g_ren, nullptr);
  if (total > view) {   // where in the grid: a thin bar at the right
    const float bx = w - 22 * u, bh = view * view / total, by = top + (view - bh) * (g_grid_scroll / (total - view));
    Fill(bx, top + 12 * u, 6 * u, view - 24 * u, kDeep);
    Fill(bx, std::clamp(by, top + 12 * u, bottom - 12 * u - bh), 6 * u, bh, kInk);
  }
  Band(sel, message);
}

// ---- the list: the names down the left under their headings, the game in focus on a dark panel at the right ----
void ListBody(int sel, float dt, const std::string& message) {
  const float w = W(), h = H(), u = U();
  const int n = int(g_entries.size());
  const Entry& e = g_entries[sel];
  const bool fingers = Fingers();
  const float bar = (fingers ? kButtonH + 36 : 86) * u;
  const float top = HeaderH() + ShelfH(), bottom = h - bar, view = bottom - top;

  // the directory
  const float lx = Margin(), lw = std::floor(w * 0.40f);
  const float rh = std::round(46 * u), hh = std::round(48 * u), lead = 22 * u;
  g_row_pitch = rh;
  std::vector<float> ys(n);
  std::vector<std::pair<float, std::string>> heads;   // y, its heading (the sort's: a year, a letter ...)
  auto group = [&](int i) {
    const Entry& r = g_entries[i];
    return !r.group.empty() ? Nice(r.group) : r.year ? std::to_string(r.year) : std::string("More Llamasoft - free on GitHub");
  };
  float y = lead;
  for (int i = 0; i < n; ++i) {
    if (i == 0 || group(i) != group(i - 1)) {
      heads.push_back({y, group(i)});
      y += hh;
    }
    ys[i] = y;
    y += rh;
  }
  const float total = y + lead;
  float place = ys[sel] + rh / 2 - view / 2;   // the selection in the middle; picked by a finger: just whole
  if (g_by_touch && !g_list_snap) place = std::clamp(g_list_scroll, ys[sel] + rh + lead - view, std::max(ys[sel] + rh + lead - view, ys[sel] - lead));
  const float target = std::clamp(place, 0.f, std::max(0.f, total - view));
  if (g_list_snap) g_list_scroll = target, g_list_snap = false;
  if (!Pulled(g_games_page, g_list_scroll, total - view, dt)) g_list_scroll += (target - g_list_scroll) * (1 - std::pow(0.00002f, dt));
  const SDL_Rect clip{0, int(top), int(lx + lw + 24 * u), int(view)};
  SDL_SetRenderClipRect(g_ren, &clip);
  for (const auto& [hy, lab] : heads) {
    const float yy = std::round(top + hy - g_list_scroll);
    if (yy > bottom || yy + hh < top) continue;
    Text(lab, lx, yy + 12 * u, 20 * u, kInk, sans::Bold);
    const float after = lx + Tw(lab, 20 * u, sans::Bold) + 20 * u;
    Fill(after, yy + 24 * u, lx + lw - after, std::max(1.f, std::round(2 * u)), kInk);
  }
  for (int i = 0; i < n; ++i) {
    const float yy = std::round(top + ys[i] - g_list_scroll);
    if (yy > bottom || yy + rh < top) continue;
    AddHit(HitKind::Game, i, lx - 16 * u, std::max(yy, top), lw + 32 * u, std::min(yy + rh, bottom) - std::max(yy, top));
    const Entry& r = g_entries[i];
    const bool on = i == sel;
    if (on) Fill(lx - 16 * u, yy, lw + 32 * u, rh, kInk);
    const std::string machines = Nice(r.machines);
    const float mw = Tw(machines, 18 * u, sans::Medium);
    const float a = r.ready ? 1.f : 0.55f;
    const std::string name = sans::Fit(Nice(r.title), 26 * u, lw - mw - 60 * u, on ? sans::SemiBold : sans::Regular);
    Text(name, lx, yy + (rh - 26 * u) / 2 - 2 * u, 26 * u, on ? kField : kInk, on ? sans::SemiBold : sans::Regular, -1, a);
    if (r.favourite)
      Text("\xe2\x98\x85", lx + Tw(name, 26 * u, on ? sans::SemiBold : sans::Regular) + 12 * u, yy + (rh - 22 * u) / 2 - 2 * u, 22 * u,
           on ? kField : kInk);
    Text(machines, lx + lw, yy + (rh - 18 * u) / 2 - 1 * u, 18 * u, on ? kField : kSoft, sans::Medium, 1, a);
  }
  SDL_SetRenderClipRect(g_ren, nullptr);

  // the game in focus
  const float px = lx + lw + Margin(), pw = w - px - Margin(), py = top + 26 * u, ph = view - 52 * u;
  Fill(px, py, pw, ph, kDark);
  const float pad = 36 * u;
  const std::vector<ldocs::Doc>& docs = ldocs::For(e.id);
  g_notes_box = {px, py, pw, ph};
  const float cx = px + pad, cy = py + pad;
  // the strip along the top (owner 2026-12-27: small, the text gets the room): the cover, the facts, the high scores
  const bool scores = g_glance && g_glance->kept;
  const float ch = 200 * u, cw = ch * 0.75f, ix = cx + cw + 30 * u, right = px + pw - pad;
  const float sw = scores ? std::round((right - cx) * 0.36f) : 0, sx = right - sw, iw = (scores ? sx - 36 * u : right) - ix;
  const Art& art = g_art[sel];
  SDL_Texture* cover = CoverOf(art.shown);
  SDL_Texture* old = art.mix < 1.f ? CoverOf(art.from) : nullptr;
  Fill(cx, cy, cw, ch, {0.16f, 0.14f, 0.13f});
  if (old) Picture(old, cx, cy, cw, ch, true);
  if (cover) Picture(cover, cx, cy, cw, ch, true, art.mix);
  if (!e.ready) Fill(cx, cy, cw, ch, kDark, 0.6f);

  float ty = cy - 6 * u;
  for (const std::string& l : sans::Wrap(Nice(e.title), 36 * u, iw, sans::SemiBold)) {
    Text(l, ix, ty, 36 * u, kInk, sans::SemiBold);
    ty += 43 * u;
  }
  ty += 4 * u;
  const float star = e.favourite ? 34 * u : 0;
  if (e.favourite) Text("\xe2\x98\x85", ix, ty - 3 * u, 24 * u, kInk);
  Text(sans::Fit(Nice(e.line2), 20 * u, iw - star), ix + star, ty, 20 * u, kDim);
  ty += 36 * u;
  std::string run;   // the machines and years, as many to a line as fit
  auto line = [&](const std::string& l) { Text(sans::Fit(l, 18 * u, iw), ix, ty, 18 * u, kInk), ty += 26 * u; };
  for (const std::string& rel : e.releases) {
    const std::string one = Nice(rel), next = run.empty() ? one : run + "  \xc2\xb7  " + one;
    if (!run.empty() && Tw(next, 18 * u) > iw) line(run), run = one;
    else run = next;
  }
  if (!run.empty()) line(run);
  for (const std::string& l : e.info)
    if (!l.empty()) line(l[0] == '{' ? l : Nice(l));
  if (!e.status.empty()) {
    ty += 4 * u;
    for (const std::string& l : sans::Wrap(Sentence(e.status), 20 * u, iw, sans::Medium)) Text(l, ix, ty, 20 * u, kWarn, sans::Medium), ty += 28 * u;
  }

  if (scores) {   // the version's three best, and the best online (sharing on)
    Fill(sx - 18 * u, cy, std::max(1.f, std::round(2 * u)), ch, {0.27f, 0.24f, 0.21f});
    AddHit(HitKind::Hint, kHintScores, sx - 18 * u, cy, sw + 18 * u, ch);
    if (!g_glance->cards.empty()) {
      const lscores::Card& c = g_glance->cards[g_glance->card];
      const float a = g_glance->card_a;
      float y2 = cy - 2 * u;
      Text(c.table ? "Scores to beat" : "High scores", sx, y2, 20 * u, kAccent, sans::SemiBold, -1, a);
      y2 += 27 * u;
      if (!c.board.empty()) Text(sans::Fit(c.board, 18 * u, sw), sx, y2, 18 * u, kDim, sans::Regular, -1, a), y2 += 29 * u;
      else y2 += 6 * u;
      auto row = [&](const lscores::Row& r, float size, Col ink) {
        Text(r.score, sx, y2, size, ink, sans::SemiBold, -1, a);
        const float x = sx + std::max(104 * u, Tw(r.score, size, sans::SemiBold) + 16 * u);
        Text(sans::Fit(r.name, 20 * u, right - x), x, y2 + (size - 20 * u) * 0.8f, 20 * u, kSoft, sans::Regular, -1, a);
        y2 += size + 9 * u;
      };
      if (c.rows.empty()) {
        Text("No score yet:", sx, y2, 20 * u, kInk, sans::Regular, -1, a);
        Text("set the first one", sx, y2 + 27 * u, 20 * u, kInk, sans::Regular, -1, a);
        y2 += 58 * u;
      }
      for (size_t k = 0; k < c.rows.size(); ++k) row(c.rows[k], (k ? 20 : 26) * u, kInk);
      if (c.online) {
        y2 = std::max(y2 + 4 * u, cy + ch - 50 * u);
        Text(c.top ? "Top of the online board" : "Best online", sx, y2, 18 * u, kAccent, sans::Medium, -1, a);
        y2 += 26 * u;
        if (!c.top) row(c.best, 20 * u, kInk);
      }
    }
  }

  // a row of buttons under it: the version A starts (X: the next), the documents (LS), all the scores
  float notes_top = std::max(ty, cy + ch) + 20 * u;
  const bool picking = !docs.empty() && g_doc_pick >= 0;
  {
    float x = cx;
    bool any = false;
    auto button = [&](const std::string& t, const std::string& after, int act) {
      if (fingers) {   // a button to tap: the words alone
        const std::string words = t.substr(t.find("}  ") + 3);
        const float fw = Tw(words, 24 * u, sans::Medium), an = after.empty() ? 0 : Tw(after, 20 * u) + 14 * u, all = fw + an + 48 * u;
        Fill(x, notes_top - 4 * u, all, 60 * u, kButton);
        Text(words, x + 24 * u, notes_top + 12 * u, 24 * u, kInk, sans::Medium);
        if (an > 0) Text(after, x + 24 * u + fw + 14 * u, notes_top + 15 * u, 20 * u, kDim);
        AddHit(HitKind::Hint, act, x - 8 * u, notes_top - 12 * u, all + 16 * u, 76 * u);
        x += all + 16 * u, any = true;
        return;
      }
      const float bw = sans::RichWidth(t, 21 * u, sans::Medium), aw = after.empty() ? 0 : Tw(after, 18 * u) + 12 * u;
      if (g_touch) Fill(x - 12 * u, notes_top - 10 * u, bw + aw + 24 * u, 44 * u, kButton);
      sans::Rich(g_ren, t, x, notes_top, 21 * u, kInk, kDark, 1, -1, sans::Medium);
      if (aw > 0) Text(after, x + bw + 12 * u, notes_top + 2 * u, 18 * u, kDim);
      AddHit(HitKind::Hint, act, x - 12 * u, notes_top - 12 * u, bw + aw + 24 * u, 48 * u);
      x += bw + aw + 40 * u, any = true;
    };
    if (!e.variant_name.empty()) {
      std::string count = e.variant_count;
      for (char& c : count) c = char(std::tolower(static_cast<unsigned char>(c)));
      button("{X}  " + Nice(e.variant_name), count, kHintVersion);
    }
    if (!docs.empty()) button("{LS}  " + (docs.size() == 1 ? std::string("1 document") : std::to_string(docs.size()) + " documents"), "", kHintDocs);
    if (scores) button("Hold  {Y}  All scores", "", kHintScores);
    if (any) notes_top += (fingers ? 80 : 46) * u;
  }
  if (picking) {   // LS: the documents' pages, the picked one's name over them
    const int nd = int(docs.size()), at = std::clamp(g_doc_pick, 0, nd - 1);
    const float room = pw - 2 * pad, gap = 14 * u, bw = std::min(114 * u, (room - gap * (nd - 1)) / nd), bh = bw * 1.32f;
    const std::string kind = sans::Fit(docs[at].kind, 20 * u, room, sans::SemiBold);
    Text(kind, cx, notes_top, 20 * u, kInk, sans::SemiBold);
    const float kw = Tw(kind, 20 * u, sans::SemiBold) + 16 * u;
    if (room - kw > 60 * u) Text(sans::Fit(docs[at].about, 20 * u, room - kw), cx + kw, notes_top, 20 * u, kDim);
    const float dy = notes_top + 38 * u;
    for (int i = 0; i < nd; ++i) {
      const float x = cx + i * (bw + gap);
      if (i == at) Fill(x - 5 * u, dy - 5 * u, bw + 10 * u, bh + 10 * u, kInk);
      Fill(x, dy, bw, bh, {0.86f, 0.82f, 0.74f});
      if (SDL_Texture* t = ldocs::Thumb(docs[i])) Picture(t, x, dy, bw, bh, true);
      else   // words: lines on a page
        for (int l = 0; l < 7; ++l) Fill(x + bw * 0.14f, dy + bh * (0.13f + l * 0.12f), bw * (l == 0 ? 0.5f : l == 6 ? 0.4f : 0.72f), std::max(1.f, (l == 0 ? 5 : 3) * u), kField, l == 0 ? 1.f : 0.55f);
      AddHit(HitKind::Doc, i, x - gap / 2, dy, bw + gap, bh);
    }
    notes_top = dy + bh + 26 * u;
  }
  // the notes (the game's own text, history, a manual's text) under the facts and the cover: paragraphs wrapped;
  // "\x01" a heading, "\x06" a small heading, "\x03" a bullet, "\x02" a line kept as it is; "\x04" first: only while
  // a pad is connected, "\x05": only while none is (games_text.h). {A}-style tokens drawn as the pad's buttons. The
  // right stick scrolls them.
  const float notes_bottom = py + ph - pad - e.help.size() * 26 * u;
  if (!e.notes.empty() && notes_bottom - notes_top > 60 * u) {
    const float ns = 22 * u, lh = 32 * u, nx = cx, nw = pw - 2 * pad - 20 * u, bi = 22 * u;
    const double as = settings::Num("test_notes_pad", -1);   // (tests: --set=test_notes_pad=1 / 0)
    const bool have_pad = as >= 0 ? as > 0 : SDL_HasGamepad();
    // what is shown: the pad's lines or the keyboard's; a small heading with nothing left under it goes too
    std::vector<std::string> shown;
    for (const std::string& raw : e.notes) {
      if (!raw.empty() && raw[0] == '\x04') { if (have_pad) shown.push_back(raw.substr(1)); continue; }
      if (!raw.empty() && raw[0] == '\x05') { if (!have_pad) shown.push_back(raw.substr(1)); continue; }
      shown.push_back(raw);
    }
    for (size_t i = 0; i < shown.size();) {
      const bool small = !shown[i].empty() && shown[i][0] == '\x06';
      const bool empty_after = i + 1 == shown.size() || (!shown[i + 1].empty() && (shown[i + 1][0] == '\x06' ||
                                                                                 shown[i + 1][0] == '\x01'));
      if (small && empty_after) shown.erase(shown.begin() + i);
      else ++i;
    }
    auto wrap = [&](const std::string& t, float width) {   // as sans::Wrap, the pad's buttons measured as drawn
      if (t.find('{') == std::string::npos) return sans::Wrap(t, ns, width);
      std::vector<std::string> out;
      std::string cur;
      for (size_t i = 0; i <= t.size();) {
        const size_t sp = t.find(' ', i);
        const std::string word = t.substr(i, sp == std::string::npos ? std::string::npos : sp - i);
        const std::string next = cur.empty() ? word : cur + " " + word;
        if (!cur.empty() && sans::RichWidth(next, ns, sans::Regular) > width) out.push_back(cur), cur = word;
        else cur = next;
        if (sp == std::string::npos) break;
        i = sp + 1;
      }
      if (!cur.empty()) out.push_back(cur);
      return out;
    };
    struct Line { std::string text; int kind; float x; bool dot; float h; };   // kind: 0 text, 1 heading, 2 small
    std::vector<Line> lines;
    auto gap = [&](float hh) { if (!lines.empty() && lines.back().kind != 3) lines.push_back({"", 3, 0, false, hh}); };
    for (size_t k = 0; k < shown.size(); ++k) {
      const std::string& raw = shown[k];
      const char m = raw.empty() ? 0 : raw[0];
      if (m == '\x01') {
        gap(lh * 0.5f);
        lines.push_back({Nice(raw.substr(1)), 1, nx, false, lh * 1.15f});
      } else if (m == '\x06') {
        lines.push_back({raw.substr(1), 2, nx, false, lh});
      } else if (m == '\x02') {
        lines.push_back({raw.substr(1), 0, nx, false, lh});
      } else if (m == '\x03') {
        bool first = true;
        for (const std::string& l : wrap(raw.substr(1), nw - bi)) lines.push_back({l, 0, nx + bi, first, lh}), first = false;
        if (k + 1 == shown.size() || shown[k + 1].empty() || shown[k + 1][0] != '\x03') gap(lh * 0.5f);
      } else {
        for (const std::string& l : wrap(raw, nw)) lines.push_back({l, 0, nx, false, lh});
        gap(lh * 0.5f);
      }
    }
    float total = 0;
    for (const Line& l : lines) total += l.h;
    const float nview = notes_bottom - notes_top;
    const float most = std::max(0.f, total - nview);
    if (float at = g_notes_scroll * lh; Pulled(g_notes_page, at, most, dt)) g_notes_scroll = at / lh;
    g_notes_scroll = std::clamp(g_notes_scroll, 0.f, most / lh);
    const SDL_Rect nclip{int(nx), int(notes_top), int(nw + 20 * u), int(nview)};
    SDL_SetRenderClipRect(g_ren, &nclip);
    float ny = notes_top - g_notes_scroll * lh;
    for (const Line& l : lines) {
      if (ny > notes_top - l.h && ny < notes_bottom && !l.text.empty()) {
        const sans::Weight wt = l.kind == 1 ? sans::Bold : l.kind == 2 ? sans::SemiBold : sans::Regular;
        const Col ink = l.kind ? kInk : kSoft;
        if (l.dot) Text("\xe2\x80\xa2", nx + 4 * u, ny, ns, kDim);
        if (l.text.find('{') != std::string::npos) sans::Rich(g_ren, l.text, l.x, ny, ns, ink, kDark, 1, -1, wt);
        else Text(l.text, l.x, ny, ns, ink, wt);
      }
      ny += l.h;
    }
    SDL_SetRenderClipRect(g_ren, nullptr);
    if (most > 0) {   // a thin bar: where in the notes
      const float bh = nview * nview / (nview + most), by = notes_top + (nview - bh) * (g_notes_scroll * lh / most);
      Fill(px + pw - 22 * u, notes_top, 6 * u, nview, {0.2f, 0.18f, 0.16f});
      Fill(px + pw - 22 * u, by, 6 * u, bh, kInk);
    }
  }
  // the setup help (a Steam game not set up ...): along the panel's foot
  float hy = py + ph - pad - e.help.size() * 26 * u + 4 * u;
  for (const std::string& line : e.help) {
    Text(sans::Fit(Sentence(line), 18 * u, pw - 2 * pad), cx, hy, 18 * u, kWarn);
    hy += 26 * u;
  }

  Fill(0, h - bar, w, bar, kDark);
  if (fingers) ButtonRow(e, h - bar + 18 * u, true);
  else HintRow(e, h - bar + (bar - 20 * u) / 2 - 2 * u, true);
  Message(message, h - bar - 64 * u);
}

}  // namespace

void SetDocPick(int i) { g_doc_pick = i; }
void SetGlance(const lscores::Glance* g) { g_glance = g; }

void SetTouch(bool on) { g_touch = on; }
bool Touch() { return g_touch; }
bool Fingers() {
  const double as = settings::Num("test_fingers", -1);
  return g_touch && (as >= 0 ? as > 0 : !SDL_HasGamepad());
}
void SetByTouch(bool on) { g_by_touch = on; }
void TouchDown(float x, float y) {
  const SDL_FRect& b = g_notes_box;
  const bool notes = g_layout == Layout::List && x >= b.x && x < b.x + b.w && y >= b.y && y < b.y + b.h;
  g_pulled = notes ? &g_notes_page : &g_games_page;
  g_glided = g_pulled->free && std::fabs(g_pulled->speed) > 60;
  g_pulled->speed = g_pulled->pull = 0;
}
bool Glided() { return g_glided; }
void TouchPull(float dy) {
  if (!g_pulled) return;
  Page& p = *g_pulled;
  const uint64_t now = SDL_GetTicksNS();
  const float dt = p.moved ? std::clamp((now - p.moved) / 1e9f, 0.002f, 0.1f) : 0.016f;
  p.free = true;
  p.pull -= dy;
  p.speed += (-dy / dt - p.speed) * std::min(1.f, dt / 0.04f);   // (the last few hundredths of a second's)
  p.moved = now;
}
void TouchUp() {
  if (!g_pulled) return;
  if (SDL_GetTicksNS() - g_pulled->moved > 80000000ull) g_pulled->speed = 0;   // (held still first)
  g_pulled = nullptr;
}

void ScrollNotes(float lines) { g_notes_scroll = std::max(0.f, g_notes_scroll + lines); }

bool Init(SDL_Renderer* ren, const fs::path& art_dir) {
  g_ren = ren;
  g_dir = art_dir;
  sans::SetSay(&pads::Say);
  return ren != nullptr;
}

void Shutdown() {
  g_art.clear();
  for (auto& [key, t] : g_covers)
    if (t) SDL_DestroyTexture(t);
  g_covers.clear();
  for (auto& [id, t] : g_icons)
    if (t) SDL_DestroyTexture(t);
  g_icons.clear();
  sans::Shutdown();
}

void SetEntries(const std::vector<Entry>& entries) {
  const bool reload = g_art.size() != entries.size() ||
                      !std::equal(entries.begin(), entries.end(), g_entries.begin(), g_entries.end(),
                                  [](const Entry& a, const Entry& b) { return a.id == b.id; });
  g_entries = entries;
  if (!reload) return;
  g_art.assign(entries.size(), Art{});
  for (size_t i = 0; i < entries.size(); ++i) g_art[i].shown = CoverKey(entries[i]);
  g_fades.assign(entries.size(), 0.f);
}

void SetExtraHint(const std::string& hint) { g_extra_hint = hint; }
void SetFilterNote(const std::string& note) { g_filter_note = note; }
void SetBClears(bool clears) { g_b_clears = clears; }
void SetJumpHint(const std::string& what) { g_jump_hint = what; }
void SetMotion(float) {}   // (the new look is still: nothing to slow)
void SetMuseumDoor(bool there) { g_museum_door = there; }

// The start: the screen goes to the bottom bar's black in a quarter of a second (the old look's beams went with it).
void StartWarp(int i) {
  g_warp = i;
  g_warp_t = 0.0;
}
bool Warping() { return g_warp >= 0; }

int GridColumns() { return g_layout == Layout::Mosaic ? g_mosaic_cols : g_grid_cols; }

void SetShelves(const std::vector<std::string>& names, int current) {
  if (names != g_shelves || current != g_shelf)
    g_list_snap = g_grid_snap = g_mosaic_snap = true, g_grid_target = g_mosaic_target = 0.f, g_games_page = {};
  g_shelves = names;
  g_shelf = current;
}

void SetLayout(Layout l) {
  if (l != g_layout) g_list_snap = g_grid_snap = g_mosaic_snap = true, g_games_page = {};
  g_layout = l;
}
Layout GetLayout() { return g_layout; }

Hit HitAt(float x, float y) {   // (the selected tile is drawn last, over its neighbours: newest first)
  for (size_t i = g_hits.size(); i-- > 0;) {
    const HitRect& r = g_hits[i];
    if (x >= r.x && x < r.x + r.w && y >= r.y && y < r.y + r.h) return r.hit;
  }
  return {};
}
float RowPitch() { return g_row_pitch; }
bool CentreOf(HitKind kind, int index, float* x, float* y) {
  for (size_t i = g_hits.size(); i-- > 0;)
    if (g_hits[i].hit.kind == kind && g_hits[i].hit.index == index) {
      *x = g_hits[i].x + g_hits[i].w / 2, *y = g_hits[i].y + g_hits[i].h / 2;
      return true;
    }
  return false;
}

void Draw(SDL_Renderer* ren, int sel, double dt_in, const std::string& message) {
  if (g_entries.empty()) return;
  SDL_GetRenderOutputSize(ren, &g_w, &g_h);
  g_hits.clear();
  const float dt = float(std::min(dt_in, 0.05));
  const int n = int(g_entries.size());
  sel = std::clamp(sel, 0, n - 1);
  if (sel != g_sel_was) {   // (another game: its notes from the top; the page goes to it, if it was let go of)
    if (g_sel_was >= 0) g_notes_scroll = 0, g_notes_page = {};
    if (g_pulled != &g_games_page) g_games_page = {};
    g_sel_was = sel;
  }
  static bool first = true;
  if (first) {   // start on the selected one
    g_fades[sel] = 1.f;
    first = false;
  }
  // the selection's frame: there in about a tenth of a second (crisp, not a glide)
  for (int i = 0; i < n; ++i) g_fades[i] += ((i == sel ? 1.f : 0.f) - g_fades[i]) * (1 - std::pow(1e-9f, dt));
  for (int i = 0; i < n; ++i) {   // a changed cover (another version) crossfades in over 0.2 s
    Art& a = g_art[i];
    const std::string key = CoverKey(g_entries[i]);
    if (key != a.shown) {
      a.from = a.shown;
      a.shown = key;
      a.mix = 0.f;
    }
    a.mix = std::min(1.f, a.mix + dt / 0.2f);
  }

  SDL_SetRenderClipRect(ren, nullptr);
  Field(0, 0, W(), H());
  Header(sel, n);
  if (g_layout == Layout::List) ListBody(sel, dt, message);
  else if (g_layout == Layout::Grid) GridBody(sel, dt, message);
  else MosaicBody(sel, dt, message);

  if (g_warp >= 0) {
    g_warp_t += dt;
    Fill(0, 0, W(), H(), kDark, float(std::min(1.0, g_warp_t / 0.22)));
    if (g_warp_t >= 0.25) g_warp = -1;
  }
}

// A question over the picker: the screen dimmed, a dark panel framed in warm white.
struct PromptButton { float x, y, w, h; int is; };
std::vector<PromptButton> g_prompt_buttons;   // (fingers: DrawPrompt's boxes)
int PromptHit(float x, float y) {
  if (Fingers()) {
    for (const PromptButton& b : g_prompt_buttons)
      if (x >= b.x && x < b.x + b.w && y >= b.y && y < b.y + b.h) return b.is;
    return -1;
  }
  const float w = W(), h = H(), u = U(), pw = std::min(w * 0.9f, 1180 * u), foot = (h + 470 * u) / 2;
  if (y < foot - 130 * u || y > foot + 20 * u || std::fabs(x - w / 2) > pw / 2) return -1;
  return x < w / 2 ? 0 : 1;
}

void DrawPrompt(SDL_Renderer* ren, int, const std::string& title, const std::vector<std::string>& lines,
                const std::string& buttons, float progress) {
  SDL_GetRenderOutputSize(ren, &g_w, &g_h);
  const float w = W(), h = H(), u = U();
  Fill(0, 0, w, h, kDark, 0.6f);
  const float pw = std::min(w * 0.9f, 1180 * u), ph = 470 * u;
  const float x = std::round((w - pw) / 2), y = std::round((h - ph) / 2), t = std::max(2.f, std::round(4 * u));
  Fill(x - t, y - t, pw + 2 * t, ph + 2 * t, kInk);
  Fill(x, y, pw, ph, kDark);
  float ty = y + 48 * u;
  Text(sans::Fit(Sentence(title), 40 * u, pw - 96 * u, sans::SemiBold), w / 2, ty, 40 * u, kInk, sans::SemiBold, 0);
  ty += 84 * u;
  for (const std::string& line : lines) {
    Text(sans::Fit(Sentence(line), 24 * u, pw - 96 * u), w / 2, ty, 24 * u, kSoft, sans::Regular, 0);
    ty += 38 * u;
  }
  if (progress >= 0.f) {
    const float bw = pw * 0.7f, bh = 14 * u, bx = (w - bw) / 2, by = y + ph * 0.66f;
    Fill(bx, by, bw, bh, {0.2f, 0.18f, 0.16f});
    Fill(bx, by, bw * std::clamp(progress, 0.f, 1.f), bh, kInk);
  }
  // the buttons arrive as "A  COMPRESS          B  NOT NOW": each part's letter becomes the pad's button
  std::string row;
  std::vector<std::pair<std::string, int>> words;   // (fingers: "A  " what, 0 = A)
  for (size_t i = 0; i < buttons.size();) {
    size_t j = buttons.find("   ", i);
    if (j == std::string::npos) j = buttons.size();
    std::string part = buttons.substr(i, j - i);
    if (part.size() > 3 && std::strchr("ABXY", part[0]) && part[1] == ' ' && part[2] == ' ')
      words.push_back({Sentence(part.substr(3)), part[0] == 'A' ? 0 : 1}), part = std::string("{") + part[0] + "}  " + words.back().first;
    else
      part = Sentence(part);
    row += (row.empty() ? "" : "          ") + part;
    i = buttons.find_first_not_of(' ', j);
    if (i == std::string::npos) break;
  }
  if (Fingers()) {
    const float size = 26 * u, bh = 72 * u, gap = 24 * u, by = y + ph - bh - 28 * u;
    float all = -gap;
    for (const auto& b : words) all += Tw(b.first, size, sans::SemiBold) + 72 * u + gap;
    float bx = w / 2 - all / 2;
    g_prompt_buttons.clear();
    for (const auto& b : words) {
      const float bw = Tw(b.first, size, sans::SemiBold) + 72 * u;
      Fill(bx, by, bw, bh, b.second ? kButton : kInk);
      Text(b.first, bx + bw / 2, by + (bh - size) / 2 - 2 * u, size, b.second ? kInk : kField, sans::SemiBold, 0);
      g_prompt_buttons.push_back({bx - 12 * u, by - 12 * u, bw + gap, bh + gap, b.second});
      bx += bw + gap;
    }
    return;
  }
  sans::Rich(ren, row, w / 2, y + ph - 70 * u, 24 * u, kInk, kDark, 1, 0, sans::Medium);
}

// The credits page (res/credits.txt beside the launcher): "# " the title, "## " a heading, "### " a smaller one, "- " a
// bullet (lines starting with spaces carry on the one above), a blank line between paragraphs; other lines join into
// paragraphs. Wrapped to the panel; scroll in pixels from the top. Returns the furthest scroll there is.
float DrawCredits(SDL_Renderer* ren, const std::vector<std::string>& src, float scroll) {
  SDL_GetRenderOutputSize(ren, &g_w, &g_h);
  const float w = W(), h = H(), u = U();
  Fill(0, 0, w, h, kDark, 0.6f);
  const float pw = std::min(w * 0.92f, 1500 * u), ph = h * 0.90f, x = std::round((w - pw) / 2), y = std::round((h - ph) / 2);
  Fill(x, y, pw, ph, kDark);
  // The blocks: kind 0 text, 1 bullet, 2 heading, 3 title, 4 a gap, 5 a smaller heading.
  struct Block { int kind; std::string text; };
  std::vector<Block> blocks;
  for (const std::string& raw : src) {
    std::string l = raw;
    while (!l.empty() && (l.back() == '\r' || l.back() == ' ')) l.pop_back();
    if (l.empty()) { blocks.push_back({4, ""}); continue; }
    if (l.rfind("### ", 0) == 0) { blocks.push_back({5, l.substr(4)}); continue; }
    if (l.rfind("## ", 0) == 0) { blocks.push_back({2, l.substr(3)}); continue; }
    if (l.rfind("# ", 0) == 0) { blocks.push_back({3, l.substr(2)}); continue; }
    if (l.rfind("- ", 0) == 0) { blocks.push_back({1, l.substr(2)}); continue; }
    const bool more = l[0] == ' ';
    const size_t start = l.find_first_not_of(' ');
    if (!blocks.empty() && (blocks.back().kind == 0 || (more && blocks.back().kind == 1)))
      blocks.back().text += " " + l.substr(start);
    else
      blocks.push_back({0, l.substr(start)});
  }
  const float ts = 22 * u, lh = 34 * u, pad = 56 * u, bar = 78 * u;
  const float top = y + 28 * u, bottom = y + ph - bar;
  const SDL_Rect clip{int(x), int(top), int(pw), int(bottom - top)};
  SDL_SetRenderClipRect(ren, &clip);
  float cy = top + 12 * u - scroll;
  auto shown = [&](float yy, float hh) { return yy + hh >= top && yy <= bottom; };
  for (const Block& b : blocks) {
    if (b.kind == 4) { cy += lh * 0.5f; continue; }
    if (b.kind == 3) {
      if (shown(cy, 60 * u)) {
        Llama(x + pad, cy + 2 * u, std::max(1.f, std::round(2 * u)), kInk);
        Text(b.text, x + pad + 64 * u, cy, 44 * u, kInk, sans::SemiBold);
      }
      cy += 44 * u + lh;
      continue;
    }
    if (b.kind == 2) {
      cy += lh * 0.5f;
      if (shown(cy, 40 * u)) {
        Text(b.text, x + pad, cy, 28 * u, kInk, sans::SemiBold);
        Fill(x + pad, cy + 40 * u, pw - 2 * pad, std::max(1.f, std::round(2 * u)), kInk, 0.5f);
      }
      cy += 28 * u + lh * 0.9f;
      continue;
    }
    if (b.kind == 5) {
      cy += lh * 0.25f;
      if (shown(cy, lh)) Text(b.text, x + pad, cy, ts, kInk, sans::Bold);
      cy += lh;
      continue;
    }
    const float indent = b.kind == 1 ? 28 * u : 0;
    const std::vector<std::string> lines = sans::Wrap(b.text, ts, pw - 2 * pad - indent);
    for (size_t k = 0; k < lines.size(); ++k) {
      if (shown(cy, lh)) {
        if (b.kind == 1 && k == 0) Text("\xe2\x80\xa2", x + pad + 4 * u, cy, ts, kDim);
        Text(lines[k], x + pad + indent, cy, ts, kSoft);
      }
      cy += lh;
    }
  }
  SDL_SetRenderClipRect(ren, nullptr);
  const float max_scroll = std::max(0.f, cy + scroll - bottom + lh);
  if (max_scroll > 0) {   // where in the page
    const float view = bottom - top, bh = view * view / (view + max_scroll);
    Fill(x + pw - 22 * u, top, 6 * u, view, {0.2f, 0.18f, 0.16f});
    Fill(x + pw - 22 * u, top + (view - bh) * (std::min(scroll, max_scroll) / max_scroll), 6 * u, bh, kInk);
  }
  Fill(x, bottom, pw, std::max(1.f, std::round(2 * u)), kInk, 0.25f);
  sans::Rich(ren, "\xe2\x86\x91 \xe2\x86\x93  Scroll          {B}  Close", x + pad, bottom + (bar - 22 * u) / 2, 22 * u, kInk, kDark);
  return max_scroll;
}

// The screen under a starting game: its name and "Starting ..." on the bar's black.
void DrawStarting(SDL_Renderer* ren, int i, const std::string& text) {
  SDL_GetRenderOutputSize(ren, &g_w, &g_h);
  SDL_SetRenderClipRect(ren, nullptr);
  const float w = W(), h = H(), u = U();
  Fill(0, 0, w, h, kDark);
  Llama(w / 2 - 12 * 6 * u, h * 0.30f, std::max(1.f, std::round(6 * u)), kInk);
  if (i >= 0 && i < int(g_entries.size()))
    Text(sans::Fit(Nice(g_entries[i].title), 56 * u, w * 0.8f, sans::SemiBold), w / 2, h * 0.50f, 56 * u, kInk, sans::SemiBold, 0);
  Text(Sentence(text), w / 2, h * 0.60f, 26 * u, kDim, sans::Regular, 0);
}

}  // namespace lview
