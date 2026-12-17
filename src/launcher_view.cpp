// launcher_view.cpp - the launcher's look; see launcher_view.h. From the Tempest Collection's launcher (C:\Tempest2k):
// SDL's 2D renderer, glow = additive soft sprites (a gaussian dot, a beam profile for lines), blurred backdrops made
// once on the CPU from the covers, feedback backgrounds (Gridrunner++, Revolution) in two render-target textures.
// Gridrunner Collection: grid backgrounds in each game's colours, Voidrunner's starfield; Up / Down choose a game's
// version.
#include "launcher_view.h"
#include "collection.h"

#include "pads.h"
#include "pixfont.h"

#include <algorithm>
#include <cmath>
#include <cstdio>
#include <cstring>
#include <map>

namespace fs = std::filesystem;

namespace lview {
namespace {

constexpr float kPi = 3.14159265f;

struct Col { float r, g, b; };

struct Style {          // per game: accent colour, motion (0 calm .. 1 wild)
  const char* id;
  Col accent;
  float motion;
};
const Style kStyles[] = {
    {"gridrunner", {90 / 255.f, 1.f, 120 / 255.f}, 0.3f},     // the C64 grid's green droids
    {"matrix", {170 / 255.f, 120 / 255.f, 1.f}, 0.4f},        // Matrix's purple grid
    {"voidrunner", {1.f, 150 / 255.f, 60 / 255.f}, 0.55f},    // Voidrunner's copper bars
    {"super_gridrunner", {1.f, 220 / 255.f, 70 / 255.f}, 0.45f},           // Super Gridrunner (ST)
    {"grpp", {1.f, 90 / 255.f, 170 / 255.f}, 0.8f},           // Gridrunner++
    {"grrev", {80 / 255.f, 200 / 255.f, 1.f}, 1.0f},          // Gridrunner Revolution
    {"mino_gridrunner", {120 / 255.f, 1.f, 230 / 255.f}, 0.5f},   // Gridrunner iOS (the Minotaur Project's tile)
    {"mino_rescue_vr", {120 / 255.f, 1.f, 60 / 255.f}, 0.5f},     // Minotaur Rescue VR: its ship's green
    {"gr2018", {1.f, 80 / 255.f, 80 / 255.f}, 0.6f},          // Gridrunner (2018, Minotaur Arcade)
    {"more", {1.f, 190 / 255.f, 60 / 255.f}, 0.35f},          // MORE LLAMASOFT: llama gold
    // The Bootleg Llamasoft Collection's games (placeholders until each gets its own look)
    {"andes_attack", {1.f, 1.f, 1.f}, 0.4f},
    {"abductor", {1.f, 230 / 255.f, 120 / 255.f}, 0.5f},
    {"laser_zone", {1.f, 80 / 255.f, 200 / 255.f}, 0.5f},
    {"traxx", {120 / 255.f, 220 / 255.f, 1.f}, 0.5f},
    {"rox_iii", {1.f, 130 / 255.f, 130 / 255.f}, 0.5f},
    {"amc", {1.f, 200 / 255.f, 80 / 255.f}, 0.5f},
    {"hellgate", {1.f, 90 / 255.f, 60 / 255.f}, 0.5f},
    {"hover_bovver", {120 / 255.f, 1.f, 90 / 255.f}, 0.4f},
    {"rmc", {1.f, 170 / 255.f, 60 / 255.f}, 0.55f},
    {"ancipital", {90 / 255.f, 200 / 255.f, 1.f}, 0.5f},
    {"sheep_in_space", {150 / 255.f, 1.f, 120 / 255.f}, 0.45f},
    {"metagalactic_llamas", {1.f, 240 / 255.f, 90 / 255.f}, 0.5f},
    {"mama_llama", {200 / 255.f, 140 / 255.f, 1.f}, 0.45f},
    {"batalyx", {1.f, 220 / 255.f, 120 / 255.f}, 0.6f},
    {"iridis_alpha", {120 / 255.f, 1.f, 230 / 255.f}, 0.6f},
    {"romc", {208 / 255.f, 222 / 255.f, 107 / 255.f}, 0.5f},   // the title's camel (VICE's yellow-green)
    {"deflex_v", {170 / 255.f, 160 / 255.f, 1.f}, 0.4f},       // its blue text on white
    {"3d_labyrinth", {1.f, 240 / 255.f, 230 / 255.f}, 0.5f},   // the maze's white bricks
    {"ratman", {1.f, 230 / 255.f, 150 / 255.f}, 0.5f},         // his yellow floor
    // Llamasoft on the Atari (the collection menu's accents match: src/atari/settings_menu.cpp BootlegAccent)
    {"andes_attack_st", {100 / 255.f, 215 / 255.f, 1.f}, 0.5f},     // the box's Andes sky
    {"trip_a_tron", {1.f, 210 / 255.f, 60 / 255.f}, 0.6f},          // the Lightsynth gold
    // The Lightsynth Collection (folded in 2026-12-14): its launcher's colours (Lightsynth's ls_launcher.cpp)
    {"psychedelia", {1.f, 90 / 255.f, 200 / 255.f}, 0.8f},
    {"colourspace", {90 / 255.f, 200 / 255.f, 1.f}, 0.8f},
    {"colourspace_st", {200 / 255.f, 120 / 255.f, 1.f}, 0.75f},
    {"vlm", {1.f, 80 / 255.f, 80 / 255.f}, 0.85f},
    {"vlm2", {100 / 255.f, 1.f, 160 / 255.f}, 0.85f},
    {"neon", {80 / 255.f, 230 / 255.f, 1.f}, 0.9f},
    {"neon_rev", {1.f, 120 / 255.f, 40 / 255.f}, 0.9f},
    {"lightshow", {1.f, 220 / 255.f, 90 / 255.f}, 1.0f},
    {"super_gridrunner", {90 / 255.f, 140 / 255.f, 1.f}, 0.5f},     // the grid's blue
    {"defender_2", {115 / 255.f, 1.f, 130 / 255.f}, 0.45f},
    {"photon_storm", {1.f, 100 / 255.f, 230 / 255.f}, 0.5f},
    {"llamatron", {1.f, 90 / 255.f, 65 / 255.f}, 0.55f},
    {"rmc_st", {1.f, 205 / 255.f, 75 / 255.f}, 0.5f},
    {"hardcore", {1.f, 130 / 255.f, 50 / 255.f}, 0.5f},
    {"llamazap", {155 / 255.f, 1.f, 100 / 255.f}, 0.5f},
    {"defender_2000", {1.f, 70 / 255.f, 70 / 255.f}, 0.6f},
    {"deflex", {1.f, 60 / 255.f, 170 / 255.f}, 0.45f},           // Deflex's magenta
    {"hover_bovver_2", {120 / 255.f, 230 / 255.f, 90 / 255.f}, 0.4f},   // the lawn
    // The Steam games (sg / t4k: the Tempest Collection's colours; grrev / gr2018: the Gridrunner Collection's, above)
    // The Tempest Collection's games (folded in 2026-12-14): its launcher's colours
    {"t2k", {1.f, 200 / 255.f, 40 / 255.f}, 0.55f},
    {"t2500", {1.f, 40 / 255.f, 220 / 255.f}, 0.9f},   // Space Horse: lurid neon magenta
    {"t3k", {1.f, 80 / 255.f, 1.f}, 0.8f},
    {"txk", {80 / 255.f, 200 / 255.f, 1.f}, 0.3f},
    {"sg", {120 / 255.f, 1.f, 120 / 255.f}, 1.0f},
    {"t4k", {80 / 255.f, 120 / 255.f, 1.f}, 0.45f},
    {"polybius", {1.f, 70 / 255.f, 200 / 255.f}, 0.8f},
    {"moose_life", {1.f, 210 / 255.f, 60 / 255.f}, 0.6f},
    {"akka_arrh", {1.f, 120 / 255.f, 40 / 255.f}, 0.7f},
    {"jeff_minter_story", {1.f, 190 / 255.f, 60 / 255.f}, 0.35f},
    {"i_robot", {70 / 255.f, 230 / 255.f, 1.f}, 0.6f},
};
const Style& StyleOf(const std::string& id) {
  const std::string key = id.rfind("more_", 0) == 0 ? "more" : id;   // (the links: more_<collection>)
  for (const Style& s : kStyles)
    if (key == s.id) return s;
  return kStyles[0];
}

Col Hsl(float h, float s, float l) {   // h in degrees, s / l 0..1
  h = std::fmod(std::fmod(h, 360.f) + 360.f, 360.f) / 60.f;
  const float c = (1 - std::fabs(2 * l - 1)) * s, x = c * (1 - std::fabs(std::fmod(h, 2.f) - 1)), m = l - c / 2;
  Col o{};
  switch (int(h)) {
    case 0: o = {c, x, 0}; break;
    case 1: o = {x, c, 0}; break;
    case 2: o = {0, c, x}; break;
    case 3: o = {0, x, c}; break;
    case 4: o = {x, 0, c}; break;
    default: o = {c, 0, x}; break;
  }
  return {o.r + m, o.g + m, o.b + m};
}

// The 5x7 pixel font (system text, T3K style) is pixfont.cpp's (shared with the settings menus).

// ---- textures made at start ----
SDL_Texture* g_dot = nullptr;        // gaussian dot (white, alpha)
SDL_Texture* g_beam = nullptr;       // a line's cross profile (white, alpha by v)
SDL_Texture* g_vignette = nullptr;   // black, alpha rising to the edges
SDL_Texture* g_radial = nullptr;     // white, alpha 1 in the middle -> 0

// A cover (<art dir>\<key>.png), loaded when first shown: an entry's cover can change with its version (Entry::art).
struct Cover {
  SDL_Texture* cover = nullptr;
  SDL_Texture* blur = nullptr;   // the cover, tiny and blurred: the backdrop
};
std::map<std::string, Cover> g_covers;
std::map<std::string, SDL_Texture*> g_icons;   // the mosaic's icons, loaded when first shown (nullptr: none)

struct Art {
  std::string shown, from;   // the cover keys: the one shown, the one it crossfades from
  float mix = 1.f;           // 0 -> 1: from -> shown
  SDL_Texture* logo = nullptr;
  SDL_Texture* logo_glow = nullptr;   // the logo's alpha, blurred, white
  float logo_w = 0, logo_h = 0;
  SDL_Texture* fb[2] = {nullptr, nullptr};   // feedback backgrounds
  int fb_cur = 0;
  bool fb_live = false;
};

SDL_Renderer* g_ren = nullptr;
std::vector<Entry> g_entries;
std::vector<Art> g_art;
fs::path g_dir;
std::vector<float> g_fades;   // background crossfade per entry
float g_pos = 0.f;            // eased scroll position
double g_time = 0.0;
int g_warp = -1;
std::string g_extra_hint;
float g_motion = 1.f;   // SetMotion
double g_warp_t = 0.0;
float g_warp_x = 0.f, g_warp_y = 0.f;   // where the warp's beams start (the panel / the cover in focus)
int g_w = 0, g_h = 0;
Layout g_layout = Layout::Grid;
std::vector<std::string> g_shelves;   // SetShelves
int g_shelf = 0;
float g_list_scroll = 0.f;   // the list view's eased scroll
bool g_list_snap = true;

SDL_Texture* MakeTexture(SDL_Surface* s, SDL_BlendMode mode) {
  SDL_Texture* t = SDL_CreateTextureFromSurface(g_ren, s);
  if (t) {
    SDL_SetTextureBlendMode(t, mode);
    SDL_SetTextureScaleMode(t, SDL_SCALEMODE_LINEAR);
  }
  return t;
}

// A white RGBA surface whose alpha is f(x, y) in 0..1 (x, y in 0..1).
template <typename F>
SDL_Texture* AlphaTexture(int w, int h, F f, Col c = {1, 1, 1}, SDL_BlendMode mode = SDL_BLENDMODE_ADD) {
  SDL_Surface* s = SDL_CreateSurface(w, h, SDL_PIXELFORMAT_RGBA32);
  if (!s) return nullptr;
  for (int y = 0; y < h; ++y) {
    uint8_t* row = static_cast<uint8_t*>(s->pixels) + y * s->pitch;
    for (int x = 0; x < w; ++x) {
      const float a = std::clamp(f((x + 0.5f) / w, (y + 0.5f) / h), 0.f, 1.f);
      row[x * 4 + 0] = uint8_t(c.r * 255);
      row[x * 4 + 1] = uint8_t(c.g * 255);
      row[x * 4 + 2] = uint8_t(c.b * 255);
      row[x * 4 + 3] = uint8_t(a * 255 + 0.5f);
    }
  }
  SDL_Texture* t = MakeTexture(s, mode);
  SDL_DestroySurface(s);
  return t;
}

// Box blur of an RGBA32 surface, in place (n passes of radius r: close to a gaussian).
void Blur(SDL_Surface* s, int r, int n) {
  const int w = s->w, h = s->h;
  std::vector<float> a(size_t(w) * h * 4), b(a.size());
  for (int y = 0; y < h; ++y)
    for (int x = 0; x < w * 4; ++x) a[size_t(y) * w * 4 + x] = static_cast<uint8_t*>(s->pixels)[y * s->pitch + x];
  for (int pass = 0; pass < n; ++pass) {
    for (int dir = 0; dir < 2; ++dir) {
      for (int y = 0; y < h; ++y)
        for (int x = 0; x < w; ++x)
          for (int c = 0; c < 4; ++c) {
            float sum = 0;
            int cnt = 0;
            for (int k = -r; k <= r; ++k) {
              const int xx = dir == 0 ? std::clamp(x + k, 0, w - 1) : x, yy = dir == 1 ? std::clamp(y + k, 0, h - 1) : y;
              sum += a[(size_t(yy) * w + xx) * 4 + c];
              ++cnt;
            }
            b[(size_t(y) * w + x) * 4 + c] = sum / cnt;
          }
      std::swap(a, b);
    }
  }
  for (int y = 0; y < h; ++y)
    for (int x = 0; x < w * 4; ++x)
      static_cast<uint8_t*>(s->pixels)[y * s->pitch + x] = uint8_t(std::clamp(a[size_t(y) * w * 4 + x], 0.f, 255.f));
}

SDL_Surface* LoadRGBA(const fs::path& p) {
  SDL_Surface* s = SDL_LoadPNG(p.string().c_str());
  if (!s) return nullptr;
  SDL_Surface* c = SDL_ConvertSurface(s, SDL_PIXELFORMAT_RGBA32);
  SDL_DestroySurface(s);
  return c;
}

const Cover& CoverOf(const std::string& key) {
  auto it = g_covers.find(key);
  if (it != g_covers.end()) return it->second;
  Cover c;
  if (SDL_Surface* s = LoadRGBA(g_dir / (key + ".png"))) {
    c.cover = MakeTexture(s, SDL_BLENDMODE_BLEND);
    if (SDL_Surface* small = SDL_ScaleSurface(s, 45, 60, SDL_SCALEMODE_LINEAR)) {
      Blur(small, 3, 3);
      c.blur = MakeTexture(small, SDL_BLENDMODE_BLEND);
      SDL_DestroySurface(small);
    }
    SDL_DestroySurface(s);
  }
  return g_covers[key] = c;
}
std::string CoverKey(const Entry& e) { return e.art.empty() ? e.id : e.art; }

void LoadArt(size_t i) {
  Art& a = g_art[i];
  const std::string& id = g_entries[i].id;
  a.shown = CoverKey(g_entries[i]);
  CoverOf(a.shown);
  if (SDL_Surface* s = LoadRGBA(g_dir / (id + "_logo.png"))) {
    a.logo = MakeTexture(s, SDL_BLENDMODE_BLEND);
    a.logo_w = float(s->w);
    a.logo_h = float(s->h);
    // the glow: the logo's alpha, padded, small, blurred, in white
    const int gw = 160, gh = std::max(8, int(160 * a.logo_h / a.logo_w)), pad = 24;
    if (SDL_Surface* small = SDL_ScaleSurface(s, gw, gh, SDL_SCALEMODE_LINEAR)) {
      SDL_Surface* g = SDL_CreateSurface(gw + 2 * pad, gh + 2 * pad, SDL_PIXELFORMAT_RGBA32);
      if (g) {
        SDL_FillSurfaceRect(g, nullptr, 0);
        SDL_Rect dst{pad, pad, gw, gh};
        SDL_SetSurfaceBlendMode(small, SDL_BLENDMODE_NONE);
        SDL_BlitSurface(small, nullptr, g, &dst);
        for (int y = 0; y < g->h; ++y) {
          uint8_t* row = static_cast<uint8_t*>(g->pixels) + y * g->pitch;
          for (int x = 0; x < g->w; ++x) row[x * 4] = row[x * 4 + 1] = row[x * 4 + 2] = 255;
        }
        Blur(g, 4, 3);
        a.logo_glow = MakeTexture(g, SDL_BLENDMODE_ADD);
        SDL_DestroySurface(g);
      }
      SDL_DestroySurface(small);
    }
    SDL_DestroySurface(s);
  }
}

// ---- drawing helpers ----
// t fitted into the box (its shape kept, centred): the covers are 3:4 and fill it; a wide picture sits in the middle.
SDL_FRect FitIn(SDL_Texture* t, float x, float y, float w, float h) {
  float tw = 0, th = 0;
  if (!t || !SDL_GetTextureSize(t, &tw, &th) || tw <= 0 || th <= 0) return {x, y, w, h};
  const float k = std::min(w / tw, h / th);
  return {x + (w - tw * k) / 2, y + (h - th * k) / 2, tw * k, th * k};
}
void SetDraw(Col c, float a, SDL_BlendMode mode = SDL_BLENDMODE_BLEND) {
  SDL_SetRenderDrawBlendMode(g_ren, mode);
  SDL_SetRenderDrawColorFloat(g_ren, c.r, c.g, c.b, a);
}
void Fill(float x, float y, float w, float h, Col c, float a, SDL_BlendMode mode = SDL_BLENDMODE_BLEND) {
  SetDraw(c, a, mode);
  const SDL_FRect r{x, y, w, h};
  SDL_RenderFillRect(g_ren, &r);
}
void Sprite(SDL_Texture* t, float x, float y, float w, float h, Col c, float a, double angle = 0.0,
            SDL_FlipMode flip = SDL_FLIP_NONE) {
  if (!t || a <= 0.f) return;
  SDL_SetTextureColorModFloat(t, c.r, c.g, c.b);
  SDL_SetTextureAlphaModFloat(t, std::min(a, 1.f));
  const SDL_FRect r{x, y, w, h};
  if (angle != 0.0 || flip != SDL_FLIP_NONE) SDL_RenderTextureRotated(g_ren, t, nullptr, &r, angle, nullptr, flip);
  else SDL_RenderTexture(g_ren, t, nullptr, &r);
}
void Dot(float x, float y, float size, Col c, float a) { Sprite(g_dot, x - size / 2, y - size / 2, size, size, c, a); }
// A soft line (additive): the beam profile across, `width` wide.
void Beam(float x0, float y0, float x1, float y1, float width, Col c, float a) {
  if (a <= 0.f) return;
  float dx = x1 - x0, dy = y1 - y0;
  const float len = std::sqrt(dx * dx + dy * dy);
  if (len < 1e-3f) return;
  const float nx = -dy / len * width / 2, ny = dx / len * width / 2;
  const SDL_FColor fc{c.r, c.g, c.b, std::min(a, 1.f)};
  const SDL_Vertex v[4] = {{{x0 + nx, y0 + ny}, fc, {0, 0}}, {{x1 + nx, y1 + ny}, fc, {1, 0}},
                           {{x0 - nx, y0 - ny}, fc, {0, 1}}, {{x1 - nx, y1 - ny}, fc, {1, 1}}};
  const int idx[6] = {0, 1, 2, 1, 3, 2};
  SDL_RenderGeometry(g_ren, g_beam, v, 4, idx, 6);
}
// A glowing line: a wide faint beam and a thin bright core.
void Glow(float x0, float y0, float x1, float y1, float width, Col c, float a, float glow = 4.f) {
  Beam(x0, y0, x1, y1, width * glow, c, a * 0.35f);
  Beam(x0, y0, x1, y1, width * 1.6f, {std::min(1.f, c.r * 0.5f + 0.5f), std::min(1.f, c.g * 0.5f + 0.5f),
                                      std::min(1.f, c.b * 0.5f + 0.5f)}, a);
}

// Pixel text (pixfont); unit = one font pixel.
// {A}, {LB} and the like: the buttons' names on the pad in use (pads::Say).
float TextWidth(const std::string& s, float unit) { return pixfont::TextWidth(pads::Say(s), unit); }
void Text(const std::string& str, float x, float y, float unit, Col c, float a, int align = 0, float glow = 1.f) {
  pixfont::Text(g_ren, pads::Say(str), x, y, unit, {c.r, c.g, c.b}, a, align, glow);
}

// ---- backgrounds ----
float W() { return float(g_w); }
float H() { return float(g_h); }

// A Gridrunner grid seen from above: glowing lines in the game's colour scrolling slowly down, the droid train
// (a row of dots) winding across it and a few pods - pitch = cells across the screen.
void BgGrid(float t, float a, Col line, Col droid, int pitch, float speed) {
  Fill(0, 0, W(), H(), {0, 0, 4 / 255.f}, 0.88f * a);
  const float cell = W() / pitch, lw = std::max(1.f, H() / 700);
  const float off = std::fmod(t * speed * cell, cell);
  for (int i = 0; i <= pitch; ++i) Glow(i * cell + cell / 2, 0, i * cell + cell / 2, H(), lw, line, 0.32f * a, 3);
  for (float y = off - cell; y < H() + cell; y += cell) Glow(0, y, W(), y, lw, line, 0.32f * a, 3);
  const int rows = int(H() / cell) + 2;
  for (int k = 0; k < 14; ++k) {   // the train: a snake along the rows, one cell a step
    const float step = t * 2.2f - k * 0.9f;
    const int pos = int(std::floor(step)) % (pitch * rows), row = pos / pitch, col = pos % pitch;
    const float x = (row % 2 ? pitch - 1 - col : col) * cell + cell / 2, y = row * cell + off;
    Dot(x, y, cell * (k == 0 ? 0.9f : 0.7f), droid, (k == 0 ? 0.9f : 0.6f) * a);
  }
  for (int k = 0; k < 6; ++k) {   // pods, pulsing
    const float x = (int(k * 7.3f) % pitch) * cell + cell / 2, y = std::fmod(k * 3.7f, float(rows)) * cell + off;
    Dot(x, y, cell * (0.5f + 0.15f * std::sin(t * 3 + k)), {1, 1, 0.4f}, 0.5f * a);
  }
}

void BgVoid(float t, float a) {   // Voidrunner: copper bars sliding and a starfield streaming past
  Fill(0, 0, W(), H(), {0, 0, 0}, 0.88f * a);
  for (int i = 0; i < 18; ++i) {
    const float y = H() * (0.5f + 0.45f * std::sin(t * 0.7f + i * 0.17f)), bh = H() * 0.012f;
    Fill(0, y, W(), bh, Hsl(20 + i * 12 + t * 20, 1, 0.5f), 0.12f * a, SDL_BLENDMODE_ADD);
  }
  for (int i = 0; i < 120; ++i) {
    const float sp = 0.2f + (i % 5) * 0.2f, x = std::fmod(i * 97.13f - t * W() * 0.08f * sp + 1000 * W(), W());
    const float y = std::fmod(i * 53.7f, 1.f) * H() + (i * 0.37f - std::floor(i * 0.37f)) * H();
    Dot(x, std::fmod(y, H()), 2 + sp * 4, {0.7f, 0.75f, 1}, 0.5f * sp * a);
  }
}

// Feedback: the previous picture drawn into the other buffer zoomed, turned, faded (colour mod), then new sparks.
SDL_Texture* Feedback(Art& art, float zoom, float angle_deg, Col fade, const auto& sparks) {
  const int fw = 480, fh = std::max(120, int(480.f * g_h / std::max(1, g_w)));
  for (SDL_Texture*& t : art.fb) {
    float tw = 0, th = 0;
    if (t) SDL_GetTextureSize(t, &tw, &th);
    if (t && (int(tw) != fw || int(th) != fh)) { SDL_DestroyTexture(t); t = nullptr; }
    if (!t) {
      t = SDL_CreateTexture(g_ren, SDL_PIXELFORMAT_ARGB8888, SDL_TEXTUREACCESS_TARGET, fw, fh);
      if (!t) {
        static bool told = false;
        if (!told) std::fprintf(stderr, "launcher: no feedback buffer (%s)\n", SDL_GetError());
        told = true;
        return nullptr;
      }
      SDL_SetTextureScaleMode(t, SDL_SCALEMODE_LINEAR);
      art.fb_live = false;
    }
  }
  SDL_Texture* old_target = SDL_GetRenderTarget(g_ren);
  if (!art.fb_live) {
    for (SDL_Texture* t : art.fb) {
      SDL_SetRenderTarget(g_ren, t);
      SDL_SetRenderDrawColor(g_ren, 0, 0, 0, 255);
      SDL_RenderClear(g_ren);
    }
    art.fb_live = true;
  }
  SDL_Texture* src = art.fb[art.fb_cur];
  SDL_Texture* dst = art.fb[art.fb_cur ^ 1];
  SDL_SetRenderTarget(g_ren, dst);
  SDL_SetRenderDrawColor(g_ren, 0, 0, 0, 255);
  SDL_RenderClear(g_ren);
  SDL_SetTextureBlendMode(src, SDL_BLENDMODE_NONE);
  SDL_SetTextureColorModFloat(src, fade.r, fade.g, fade.b);
  SDL_SetTextureAlphaModFloat(src, 1.f);
  const SDL_FRect r{fw * (1 - zoom) / 2, fh * (1 - zoom) / 2, fw * zoom, fh * zoom};
  SDL_RenderTextureRotated(g_ren, src, nullptr, &r, angle_deg, nullptr, SDL_FLIP_NONE);
  SDL_SetTextureColorModFloat(src, 1, 1, 1);
  sparks(float(fw), float(fh));
  SDL_SetRenderTarget(g_ren, old_target);
  art.fb_cur ^= 1;
  return dst;
}

void BgT3K(Art& art, float t, float a, float dt) {   // Nuon psychedelia: a spinning zoom feedback fed by sparks
  const float k = std::clamp(dt * 60.f, 0.f, 3.f);   // steps scaled to 60 frames a second
  // (soft dots carry less light than the mockup's solid ones: bigger, drawn twice, a slower zoom and a longer fade)
  const float f = std::pow(0.955f, k);
  SDL_Texture* fb = Feedback(art, std::pow(1.028f, k), -0.8f * k, {f, f, f}, [&](float fw, float fh) {
    for (int i = 0; i < 6; ++i) {
      const float q = t * 1.3f + i * 1.0472f, r = fh * 0.34f;   // round the panel (the middle is behind it)
      const Col c = Hsl(t * 50 + i * 60, 1, 0.6f);
      Dot(fw / 2 + std::cos(q) * r, fh / 2 + std::sin(q) * r, 16, c, 1);
      Dot(fw / 2 + std::cos(q) * r, fh / 2 + std::sin(q) * r, 7, {1, 1, 1}, 0.8f);
    }
  });
  Fill(0, 0, W(), H(), {0, 0, 0}, 0.6f * a);
  if (fb) {
    static const bool debug = std::getenv("LAUNCHER_FB_DEBUG") != nullptr;   // the raw buffer, opaque (tests)
    SDL_SetTextureBlendMode(fb, debug ? SDL_BLENDMODE_NONE : SDL_BLENDMODE_ADD);
    Sprite(fb, 0, 0, W(), H(), {1, 1, 1}, debug ? 1.f : 0.95f * a);
  }
}

void BgSG(Art& art, float t, float a, float dt) {   // Space Giraffe: beat-pulsed feedback bloom, rings on the beat
  const float k = std::clamp(dt * 60.f, 0.f, 3.f);
  const float beat = t * 126.f / 60.f, ph = beat - std::floor(beat), pulse = std::pow(1 - ph, 3.f);
  const float z = std::pow(1.02f + pulse * 0.05f, k);
  // a slow colour drift instead of the mockup's hue-rotate: the fade differs per channel, cycling
  const float f = std::pow(0.9f, k);
  const Col fade{f * (0.97f + 0.03f * std::sin(t * 0.9f)), f * (0.97f + 0.03f * std::sin(t * 1.3f + 2)),
                 f * (0.97f + 0.03f * std::sin(t * 1.1f + 4))};
  SDL_Texture* fb = Feedback(art, z, std::sin(t * 0.7f) * 1.2f * k, fade, [&](float fw, float fh) {
    if (ph < 0.08f) {   // a ring on the beat
      const Col c = Hsl(std::floor(beat) * 47, 1, 0.6f);
      for (int i = 0; i < 32; ++i) {
        const float q0 = i / 32.f * 2 * kPi, q1 = (i + 1) / 32.f * 2 * kPi;
        Beam(fw / 2 + std::cos(q0) * fw * 0.3f, fh * 0.45f + std::sin(q0) * fh * 0.36f, fw / 2 + std::cos(q1) * fw * 0.3f,
             fh * 0.45f + std::sin(q1) * fh * 0.36f, 7, c, 1);
      }
    }
    for (int i = 0; i < 12; ++i) {   // the giraffe's furry blobs
      const float q = t * 2 + i * 0.5236f, r = fh * (0.36f + 0.05f * std::sin(t * 3 + i));   // round the panel
      const Col c = i % 2 ? Col{120 / 255.f, 1, 120 / 255.f} : Col{1, 90 / 255.f, 200 / 255.f};
      Dot(fw / 2 + std::cos(q) * r * 1.3f, fh * 0.45f + std::sin(q) * r, 12 + pulse * 12, c, 0.7f + pulse * 0.3f);
    }
  });
  Fill(0, 0, W(), H(), {0, 0, 0}, 0.6f * a);
  if (fb) {
    SDL_SetTextureBlendMode(fb, SDL_BLENDMODE_ADD);
    Sprite(fb, 0, 0, W(), H(), {1, 1, 1}, a);
  }
  Fill(0, 0, W(), H(), {80 / 255.f, 1, 120 / 255.f}, 0.06f * pulse * a, SDL_BLENDMODE_ADD);   // the beat flashes
}

void BgMore(float t, float a) {   // Llamasoft's rainbow: soft colour bands drifting up, slowly cycling
  Fill(0, 0, W(), H(), {5 / 255.f, 3 / 255.f, 14 / 255.f}, 0.85f * a);
  const int n = 30;
  const float bh = H() / n;
  for (int i = 0; i <= n; ++i) {
    const float y = std::fmod(i * bh - t * H() * 0.015f + 100 * (H() + bh), H() + bh) - bh;
    const float al = 0.09f * a * (0.6f + 0.4f * std::sin(t * 0.7f + i * 0.45f));
    Fill(0, y, W(), bh * 0.5f, Hsl(i * 360.f / n + t * 18, 1, 0.5f), al, SDL_BLENDMODE_ADD);
  }
}

void Background(size_t i, float t, float a, float dt) {
  const std::string& id = g_entries[i].id;
  if (id == "gridrunner") BgGrid(t, a, {200 / 255.f, 120 / 255.f, 40 / 255.f}, {90 / 255.f, 1, 120 / 255.f}, 24, 0.15f);
  else if (id == "matrix") BgGrid(t, a, {100 / 255.f, 70 / 255.f, 1}, {120 / 255.f, 200 / 255.f, 1}, 22, 0.25f);
  else if (id == "voidrunner") BgVoid(t, a);
  else if (id == "super_gridrunner") BgGrid(t, a, {0.8f, 0.65f, 0.15f}, {1, 1, 1}, 20, 0.3f);
  else if (id == "grpp") BgT3K(g_art[i], t, a, dt);
  else if (id == "grrev") BgSG(g_art[i], t, a, dt);
  else if (id == "t3k") BgT3K(g_art[i], t, a, dt);   // (the Tempest fold: its launcher's backgrounds)
  else if (id == "t2500") BgT3K(g_art[i], t, a, dt);   // (Space Horse: the light synth feedback)
  else if (id == "sg") BgSG(g_art[i], t, a, dt);
  else if (id == "mino_gridrunner") BgGrid(t, a, {60 / 255.f, 200 / 255.f, 180 / 255.f}, {1, 120 / 255.f, 220 / 255.f}, 16, 0.4f);
  else if (id == "gr2018") BgGrid(t, a, {1, 60 / 255.f, 60 / 255.f}, {1, 1, 120 / 255.f}, 18, 0.5f);
  else if (id == "more" || id.rfind("more_", 0) == 0) BgMore(t, a);
  else {   // (our games until each has its own: a grid in its accent colour)
    const Col c = StyleOf(id).accent;
    BgGrid(t, a, {c.r * 0.6f, c.g * 0.6f, c.b * 0.6f}, c, 22, 0.25f);
  }
}

// The logo, animated in the game's flavour, fitted in bw x bh with its top at y, centred on x; returns its height.
float Logo(size_t i, float x, float y, float bw, float bh, float t, float alpha) {
  const Art& art = g_art[i];
  const Entry& e = g_entries[i];
  const Style& st = StyleOf(e.id);
  if (!art.logo) {   // no logo: the title in the system font, large
    Text(e.title, x, y + bh * 0.25f, bh / 12, st.accent, alpha, 0, 1.5f);
    return bh * 0.85f;
  }
  const float boost = 1.f;
  const float k = std::min(bw / art.logo_w, bh * boost / art.logo_h);
  const float w = art.logo_w * k, h = art.logo_h * k;
  const float beat = t * 126.f / 60.f, pulse = std::pow(1 - (beat - std::floor(beat)), 3.f);
  float rot = 0, sc = 1, a = 1, glow = 0, dy = 0;
  Col gc = st.accent;
  if (e.id == "gridrunner" || e.id == "matrix") glow = 0.35f + 0.1f * std::sin(t * 1.2f);
  else if (e.id == "voidrunner") { dy = std::sin(t * 2.4f) * bh * 0.04f; glow = 0.45f; }
  else if (e.id == "grpp") { glow = 0.6f + 0.4f * std::sin(t * 3); gc = Hsl(t * 60, 1, 0.6f); }
  else if (e.id == "grrev") { sc = 1 + pulse * 0.07f; rot = std::sin(t * 3.1f) * 0.035f; dy = -pulse * bh * 0.05f;
                              glow = 0.5f + pulse; gc = Hsl(t * 120, 1, 0.6f); }
  else { glow = 0.45f + 0.2f * std::sin(t * 2); sc = 1 + 0.01f * std::sin(t * 2); }
  const float cx = x, cy = y + h / 2 + dy, dw = w * sc, dh = h * sc;
  const double deg = rot * 180.0 / kPi;
  if (art.logo_glow && glow > 0) {   // the glow texture is padded: 24 px around a 160 px wide logo
    const float px = dw * 24 / 160.f * 1.6f, py = px;
    Sprite(art.logo_glow, cx - dw / 2 - px, cy - dh / 2 - py, dw + 2 * px, dh + 2 * py, gc, std::min(1.f, glow) * alpha * a, deg);
  }
  Sprite(art.logo, cx - dw / 2, cy - dh / 2, dw, dh, {1, 1, 1}, alpha * a, deg);
  return h;
}

}  // namespace

float g_notes_scroll = 0;   // the list's notes: lines scrolled (ScrollNotes)
void ScrollNotes(float lines) { g_notes_scroll = std::max(0.f, g_notes_scroll + lines); }

bool Init(SDL_Renderer* ren, const fs::path& art_dir) {
  g_ren = ren;
  g_dir = art_dir;
  if (!ren) return false;
  g_dot = AlphaTexture(64, 64, [](float x, float y) {
    const float d2 = (x - 0.5f) * (x - 0.5f) + (y - 0.5f) * (y - 0.5f);
    return std::exp(-d2 * 18.f);
  });
  g_beam = AlphaTexture(4, 64, [](float, float y) { return std::exp(-(y - 0.5f) * (y - 0.5f) * 22.f); });
  g_vignette = AlphaTexture(128, 128, [](float x, float y) {
    const float d = std::sqrt((x - 0.5f) * (x - 0.5f) + (y - 0.5f) * (y - 0.5f)) * 2;
    return 0.8f * std::clamp((d - 0.45f) / 0.75f, 0.f, 1.f);
  }, {0, 0, 0}, SDL_BLENDMODE_BLEND);
  g_radial = AlphaTexture(128, 128, [](float x, float y) {
    const float d = std::sqrt((x - 0.5f) * (x - 0.5f) + (y - 0.5f) * (y - 0.5f)) * 2;
    return std::clamp(1 - d, 0.f, 1.f);
  }, {1, 1, 1}, SDL_BLENDMODE_BLEND);
  return true;
}

void Shutdown() {
  for (Art& a : g_art) {
    for (SDL_Texture* t : {a.logo, a.logo_glow, a.fb[0], a.fb[1]})
      if (t) SDL_DestroyTexture(t);
  }
  g_art.clear();
  for (auto& [key, c] : g_covers)
    for (SDL_Texture* t : {c.cover, c.blur})
      if (t) SDL_DestroyTexture(t);
  g_covers.clear();
  for (auto& [id, t] : g_icons)
    if (t) SDL_DestroyTexture(t);
  g_icons.clear();
  for (SDL_Texture* t : {g_dot, g_beam, g_vignette, g_radial})
    if (t) SDL_DestroyTexture(t);
  g_dot = g_beam = g_vignette = g_radial = nullptr;
  pixfont::Shutdown();
}

void SetEntries(const std::vector<Entry>& entries) {
  const bool reload = g_art.size() != entries.size() ||
                      !std::equal(entries.begin(), entries.end(), g_entries.begin(), g_entries.end(),
                                  [](const Entry& a, const Entry& b) { return a.id == b.id; });
  g_entries = entries;
  if (!reload) return;
  for (Art& a : g_art)
    for (SDL_Texture* t : {a.logo, a.logo_glow, a.fb[0], a.fb[1]})
      if (t) SDL_DestroyTexture(t);
  g_art.assign(entries.size(), Art{});
  for (size_t i = 0; i < entries.size(); ++i) LoadArt(i);
  g_fades.assign(entries.size(), 0.f);
}

void SetExtraHint(const std::string& hint) { g_extra_hint = hint; }
static std::string g_filter_note;
void SetFilterNote(const std::string& note) { g_filter_note = note; }
static bool g_b_clears = false;
void SetBClears(bool clears) { g_b_clears = clears; }
static const char* BHint() { return g_b_clears ? "{B}  ALL GAMES" : "{B}  QUIT"; }
static std::string g_jump_hint = "YEAR";
void SetJumpHint(const std::string& what) { g_jump_hint = what; }
void SetMotion(float k) { g_motion = std::clamp(k, 0.f, 1.f); }

void StartWarp(int i) {
  g_warp = i;
  g_warp_t = 0.0;
}
bool Warping() { return g_warp >= 0; }

// The shelves under the title: "LB  ALL  FAVOURITES  VIC-20 ...  RB", the one shown lit; scrolled to keep it in view.
void ShelfBar(float y, Col ac) {
  if (g_shelves.empty()) return;
  const float w = W(), h = H(), u = std::max(1.5f, h / 330.f), su = u * 0.7f, gap = u * 9;
  std::vector<float> xs;
  float total = 0;
  for (const std::string& s : g_shelves) xs.push_back(total), total += TextWidth(s, su) + gap;
  total -= gap;
  const float room = w * 0.8f;
  const int cur = std::clamp(g_shelf, 0, int(g_shelves.size()) - 1);
  const float cur_mid = xs[cur] + TextWidth(g_shelves[cur], su) / 2;
  const float off = total <= room ? (w - total) / 2 : std::clamp(w / 2 - cur_mid, w / 2 + room / 2 - total, w / 2 - room / 2);
  const Col dim{0.6f, 0.62f, 0.7f};
  float x_min = 1e9f, x_max = -1e9f;   // the shown names' extent: LB / RB beside it
  for (size_t i = 0; i < g_shelves.size(); ++i) {
    const float x = off + xs[i];
    if (x < w / 2 - room / 2 - 1 || x + TextWidth(g_shelves[i], su) > w / 2 + room / 2 + 1) continue;
    x_min = std::min(x_min, x);
    x_max = std::max(x_max, x + TextWidth(g_shelves[i], su));
    const bool on = int(i) == cur;
    if (on) Fill(x - u * 3, y - u * 2.5f, TextWidth(g_shelves[i], su) + u * 6, su * 7 + u * 5, ac, 0.18f);
    Text(g_shelves[i], x, y, su, on ? ac : dim, on ? 1.f : 0.75f, -1, on ? 1.f : 0.2f);
  }
  const Col hint{120 / 255.f, 200 / 255.f, 1};
  if (x_min > x_max) return;
  Text("{LB}", x_min - u * 8, y, su, hint, 0.8f, 1, 0.3f);
  Text("{RB}", x_max + u * 8, y, su, hint, 0.8f, -1, 0.3f);
}

// The list view: the titles down the left under their year headings, the game in focus on the right - its cover,
// logo, releases, series, version (X), status and help.
void ListBody(int sel, float dt, const std::string& message) {
  const float w = W(), h = H(), u = std::max(1.5f, h / 330.f);
  const int n = int(g_entries.size());
  const Entry& e = g_entries[sel];
  const Col ac = StyleOf(e.id).accent, dim{0.7f, 0.72f, 0.8f}, gold{1, 190 / 255.f, 60 / 255.f};
  const Col hint_col{120 / 255.f, 200 / 255.f, 1};
  auto fit = [&](const std::string& str, float size, float width) {
    return std::min(size, width / std::max(1.f, float(str.size()) * 6.f));
  };

  // ---- the list ----
  const float lx = w * 0.04f, lw = w * 0.38f, top = h * 0.125f, bottom = h * 0.92f, view = bottom - top;
  Fill(lx - u * 4, top - u * 3, lw + u * 8, view + u * 6, {0, 0, 0}, 0.6f);
  const float rh = u * 12.5f, hh = u * 13.f;
  std::vector<float> ys(n);
  std::vector<std::pair<float, std::string>> heads;   // y, its heading (the sort's: a year, a letter ...)
  auto group = [&](int i) {
    const Entry& r = g_entries[i];
    return !r.group.empty() ? r.group : r.year ? std::to_string(r.year) : std::string("MORE LLAMASOFT - FREE ON GITHUB");
  };
  float y = 0;
  for (int i = 0; i < n; ++i) {
    if (i == 0 || group(i) != group(i - 1)) {
      heads.push_back({y, group(i)});
      y += hh;
    }
    ys[i] = y;
    y += rh;
  }
  const float total = y;
  // the selection kept in the middle third; its heading in view when it's the first of its year
  const float target = std::clamp(ys[sel] + rh / 2 - view / 2, 0.f, std::max(0.f, total - view));
  if (g_list_snap) g_list_scroll = target, g_list_snap = false;
  g_list_scroll += (target - g_list_scroll) * (1 - std::pow(0.0005f, dt));
  const SDL_Rect clip{int(lx - u * 4), int(top), int(lw + u * 8), int(view)};
  SDL_SetRenderClipRect(g_ren, &clip);
  for (const auto& [hy, lab] : heads) {
    const float yy = top + hy - g_list_scroll;
    if (yy > bottom || yy + hh < top) continue;
    Text(lab, lx, yy + u * 4, u * 0.9f, gold, 0.95f, -1, 0.8f);
    const float after = lx + TextWidth(lab, u * 0.9f) + u * 5;
    Fill(after, yy + u * 7.2f, lx + lw - after, std::max(1.f, u * 0.4f), gold, 0.3f);
  }
  for (int i = 0; i < n; ++i) {
    const float yy = top + ys[i] - g_list_scroll;
    if (yy > bottom || yy + rh < top) continue;
    const Entry& r = g_entries[i];
    const bool on = i == sel;
    const Col rc = StyleOf(r.id).accent;
    if (on) {   // a lit band with glowing edges, in the game's colour
      Fill(lx - u * 2, yy + u * 0.5f, lw + u * 4, rh - u, rc, 0.14f);
      const float lwid = std::max(1.f, h / 600) * 1.5f, y0 = yy + u * 0.5f, y1 = yy + rh - u * 0.5f;
      Glow(lx - u * 2, y0, lx + lw + u * 2, y0, lwid, rc, 0.9f, 5);
      Glow(lx - u * 2, y1, lx + lw + u * 2, y1, lwid, rc, 0.9f, 5);
    }
    const float mw = TextWidth(r.machines, u * 0.6f);
    const float tu = fit(r.title, u * 0.95f, lw - mw - u * 10);
    const float a = (r.ready ? 1.f : 0.45f) * (on ? 1.f : 0.8f);
    Text(r.title, lx + u * 2, yy + (rh - tu * 7) / 2, tu, on ? rc : Col{1, 1, 1}, a, -1, on ? 1.2f : 0.3f);
    if (r.favourite)   // a star after the title
      Text("*", lx + u * 2 + TextWidth(r.title, tu) + u * 4, yy + (rh - tu * 7) / 2, tu, gold, 1, -1, 1.f);
    Text(r.machines, lx + lw - u * 2, yy + (rh - u * 0.6f * 7) / 2, u * 0.6f, dim, a * 0.85f, 1, 0.2f);
  }
  SDL_SetRenderClipRect(g_ren, nullptr);
  if (total > view) {   // where in the list: a thin bar at its right
    const float bx = lx + lw + u * 6, bh = view * view / total, by = top + (view - bh) * (g_list_scroll / (total - view));
    Fill(bx, top, u * 0.6f, view, {1, 1, 1}, 0.08f);
    Fill(bx, by, u * 0.6f, bh, ac, 0.7f);
  }
  Text(std::to_string(sel + 1) + " OF " + std::to_string(n), lx, h * 0.03f + u * 2, u * 0.7f, dim, 0.8f, -1, 0.2f);

  // ---- the game in focus ----
  const float px = w * 0.47f, pr = w * 0.96f;
  const float ch = h * 0.56f, cw = ch * 0.75f, cyy = h * 0.11f;
  const Art& art = g_art[sel];
  SDL_Texture* cover = CoverOf(art.shown).cover;
  SDL_Texture* old = art.mix < 1.f ? CoverOf(art.from).cover : nullptr;
  Fill(px, cyy, cw, ch, {0, 0, 0}, 1);
  if (!cover && !old) Fill(px, cyy, cw, ch, {0.13f, 0.13f, 0.13f}, 1);
  if (old) { const SDL_FRect r = FitIn(old, px, cyy, cw, ch); Sprite(old, r.x, r.y, r.w, r.h, {1, 1, 1}, 1); }
  if (cover) { const SDL_FRect r = FitIn(cover, px, cyy, cw, ch); Sprite(cover, r.x, r.y, r.w, r.h, {1, 1, 1}, art.mix); }
  if (!e.ready) Fill(px, cyy, cw, ch, {0, 0, 0}, 0.45f);
  {
    const float lwid = std::max(1.f, h / 600) * 2;
    Glow(px, cyy, px + cw, cyy, lwid, ac, 0.95f, 8);
    Glow(px + cw, cyy, px + cw, cyy + ch, lwid, ac, 0.95f, 8);
    Glow(px + cw, cyy + ch, px, cyy + ch, lwid, ac, 0.95f, 8);
    Glow(px, cyy + ch, px, cyy, lwid, ac, 0.95f, 8);
  }
  g_warp_x = px + cw / 2;
  g_warp_y = cyy + ch / 2;

  const float ix = px + cw + u * 10, iw = pr - ix;
  const float m = StyleOf(e.id).motion;
  float logo_h = 0;
  if (art.logo) {
    logo_h = Logo(size_t(sel), ix + iw / 2, cyy, iw, h * 0.13f, float(g_time) * (0.4f + m), 1.f);
  } else {   // no logo: the title in the system font, as big as fits (two lines at most: split at a space)
    std::string a = e.title, b;
    const float one = fit(a, u * 2.2f, iw);
    if (one < u * 1.3f) {
      const size_t mid = a.size() / 2, sp = a.rfind(' ', mid), sp2 = a.find(' ', mid);
      const size_t cut = sp == std::string::npos ? sp2 : sp2 == std::string::npos || mid - sp <= sp2 - mid ? sp : sp2;
      if (cut != std::string::npos) b = a.substr(cut + 1), a.resize(cut);
    }
    const float tu = b.empty() ? one : std::min(fit(a, u * 2.2f, iw), fit(b, u * 2.2f, iw));
    Text(a, ix, cyy + u * 2, tu, ac, 1, -1, 1.4f);
    logo_h = u * 2 + tu * 7;
    if (!b.empty()) {
      Text(b, ix, cyy + logo_h + tu * 3, tu, ac, 1, -1, 1.4f);
      logo_h += tu * 10;
    }
  }
  float ty = cyy + std::max(logo_h, h * 0.05f) + u * 10;
  Fill(ix, ty - u * 5, iw, std::max(1.f, u * 0.4f), ac, 0.35f);
  const float iu = u * 0.75f;
  Text(e.line2, ix, ty, fit(e.line2, iu, iw), dim, 0.9f, -1, 0.3f);
  if (e.favourite) Text("*  FAVOURITE", ix + iw, ty, iu, gold, 1, 1, 0.8f);
  ty += iu * 12;
  for (const std::string& line : e.info) {
    if (line.empty()) { ty += iu * 5; continue; }
    Text(line, ix, ty, fit(line, iu, iw), {0.9f, 0.92f, 1.f}, 0.95f, -1, 0.3f);
    ty += iu * 11;
  }
  if (!e.variant_name.empty()) {   // the version A starts (X: the next)
    ty += iu * 4;
    const std::string v = "{X}  " + e.variant_name;
    Text(v, ix, ty, fit(v, u * 0.9f, iw), {1, 1, 1}, 1, -1, 0.8f);
    ty += u * 0.9f * 10;
    Text(e.variant_count, ix, ty, iu * 0.85f, dim, 0.8f, -1, 0.2f);
    ty += iu * 11;
  }
  if (!e.status.empty()) {
    ty += iu * 3;
    Text(e.status, ix, ty, fit(e.status, iu, iw), {1, 160 / 255.f, 60 / 255.f}, 1, -1, 0.5f);
    ty += iu * 11;
  }
  // the notes (history, manual): under the facts, to the foot of the cover when there is setup help under it, else
  // to the hint row; clipped, scrolled by the right stick
  if (!e.notes.empty()) {
    static int notes_of = -1;
    if (notes_of != sel) notes_of = sel, g_notes_scroll = 0;
    const float nu = u * 0.62f, lh = nu * 10.5f;
    const float top = ty + iu * 6, bottom = e.help.empty() ? h * 0.9f : cyy + ch;
    if (bottom - top > lh * 3) {
      std::vector<std::pair<std::string, int>> lines;   // (text, 0 body / 1 heading / 2 as it is)
      for (const std::string& n : e.notes) {
        if (!n.empty() && n[0] == '\x02') {   // a manual's line: as it is, cut at the width
          std::string t = n.substr(1);
          while (!t.empty() && TextWidth(t, nu) > iw) t.pop_back();
          lines.push_back({t, 2});
          continue;
        }
        const bool head = !n.empty() && n[0] == '\x01';
        if (head && !lines.empty()) lines.push_back({"", 0});
        std::string rest = head ? n.substr(1) : n, cur;
        size_t k = 0;
        while (k <= rest.size()) {   // word by word
          size_t sp = rest.find(' ', k);
          if (sp == std::string::npos) sp = rest.size();
          const std::string word = rest.substr(k, sp - k);
          const std::string tryline = cur.empty() ? word : cur + " " + word;
          if (!cur.empty() && TextWidth(tryline, nu) > iw) lines.push_back({cur, head}), cur = word;
          else cur = tryline;
          k = sp + 1;
        }
        lines.push_back({cur, head});
        if (!head) lines.push_back({"", 0});
      }
      const float view = bottom - top;
      const float most = std::max(0.f, lines.size() * lh - view);
      g_notes_scroll = std::clamp(g_notes_scroll, 0.f, most / lh);
      SDL_Rect clip{int(ix), int(top), int(iw + u), int(view)};
      SDL_SetRenderClipRect(g_ren, &clip);
      float y = top - g_notes_scroll * lh;
      for (const auto& [t, kind] : lines) {
        if (y > top - lh && y < bottom && !t.empty())
          Text(t, ix, y, nu, kind == 1 ? ac : Col{0.82f, 0.85f, 0.95f}, kind == 1 ? 1.f : 0.85f, -1, kind == 1 ? 0.6f : 0.2f);
        y += lh;
      }
      SDL_SetRenderClipRect(g_ren, nullptr);
      if (most > 0) {   // a thin bar: where in the notes
        const float bh = view * view / (view + most), by = top + (view - bh) * (g_notes_scroll * lh / most);
        Fill(pr + u * 1.5f, top, std::max(1.f, u * 0.25f), view, dim, 0.3f);
        Fill(pr + u * 1.5f, by, std::max(1.f, u * 0.25f), bh, ac, 0.8f);
        if (g_notes_scroll < 0.5f) Text("RIGHT STICK  MORE", ix + iw, bottom + nu * 2, nu * 0.8f, dim, 0.7f, 1, 0.2f);
      }
    }
  }
  // the setup help (a Steam game not set up ...): under the cover, the panel's width
  float hy = cyy + ch + u * 9;
  for (const std::string& line : e.help) {
    Text(line, px, hy, fit(line, u * 0.7f, pr - px), {1, 190 / 255.f, 110 / 255.f}, 1, -1, 0.5f);
    hy += u * 0.7f * 11;
  }
  if (!message.empty()) Text(message, (px + pr) / 2, std::max(hy, h * 0.82f), u * 0.8f, {1, 1, 0.3f}, 1);

  Text(collection::kNameUpper, w / 2, h * 0.03f, u * 1.2f, gold, 1);
  ShelfBar(h * 0.078f, ac);
  std::string hints = "^ v  CHOOSE     < >  " + g_jump_hint;
  if (!e.variant_name.empty()) hints += "     {X}  VERSION";
  hints += "     {A}  " + e.action;
  if (e.can_favourite) hints += e.favourite ? "     {Y}  UNFAVOURITE" : "     {Y}  FAVOURITE";
  hints += "     {LB} {RB}  SHELF     {LT} {RT}  VIEW     {START}  FILTER     {BACK}  SETTINGS     ";
  hints += BHint();
  Text(hints, w / 2, h - h * 0.035f, fit(hints, u * 0.8f, w * 0.96f), hint_col, 0.8f);
}

// The band along the bottom of the grid and the mosaic: the game in focus - title, info line, maker; at the right
// its version (X), status, setup help. Also the header, the shelves and the count. Half the height it was (owner
// 2026-12-17: "dead space in there"); a game with setup help to show grows it upward, over the tiles.
float BandTop(float h) { return h * 0.868f; }
void InfoBand(int sel, const std::string& message) {
  const float w = W(), h = H(), u = std::max(1.5f, h / 330.f);
  const int n = int(g_entries.size());
  const Entry& e = g_entries[sel];
  const Col ac = StyleOf(e.id).accent, dim{0.7f, 0.72f, 0.8f}, gold{1, 190 / 255.f, 60 / 255.f};
  auto fit = [&](const std::string& str, float size, float width) {
    return std::min(size, width / std::max(1.f, float(str.size()) * 6.f));
  };
  // ---- the band: the game in focus ----
  const float bx0 = w * 0.04f, bx1 = w * 0.96f, bend = h * 0.9455f;
  // the right column's height: the version + its count on one line, the status, the setup help
  const float hl = u * 0.55f * 11;
  const float need = u * 2 + (e.variant_name.empty() ? 0 : u * 10) + (e.status.empty() ? 0 : u * 9) +
                     e.help.size() * hl + u * 2;
  const float by = std::min(BandTop(h), bend - need);
  Fill(0, by, w, bend - by, {0, 0, 0}, 0.55f);
  Fill(bx0, by, bx1 - bx0, std::max(1.f, u * 0.4f), ac, 0.4f);
  const float tu = fit(e.title, u * 1.4f, (bx1 - bx0) * 0.55f);
  const float ty = BandTop(h) + u * 3;   // (the title and its line stay put when the band grows)
  Text(e.title, bx0, ty, tu, ac, 1, -1, 1.3f);
  if (e.favourite) Text("*", bx0 + TextWidth(e.title, tu) + u * 6, ty, tu, gold, 1, -1, 1.2f);
  const std::string sub = e.line1 + (e.line2.empty() ? "" : "   -   " + e.line2);
  Text(sub, bx0, ty + tu * 7 + u * 3, fit(sub, u * 0.75f, (bx1 - bx0) * 0.6f), dim, 0.95f, -1, 0.3f);
  // right: the version (X) and its count, the status, the setup help
  float ry = by + u * 3;
  if (!e.variant_name.empty()) {
    const std::string v = "{X}  " + e.variant_name;
    const float vu = fit(v, u * 1.0f, (bx1 - bx0) * 0.3f);
    Text(v, bx1, ry, vu, {1, 1, 1}, 1, 1, 0.8f);
    Text(e.variant_count, bx1 - TextWidth(v, vu) - u * 6, ry + (vu - u * 0.6f) * 3.5f, u * 0.6f, dim, 0.8f, 1, 0.2f);
    ry += u * 10;
  }
  if (!e.status.empty()) {
    Text(e.status, bx1, ry, fit(e.status, u * 0.8f, (bx1 - bx0) * 0.38f), {1, 160 / 255.f, 60 / 255.f}, 1, 1, 0.5f);
    ry += u * 9;
  }
  for (const std::string& line : e.help) {
    Text(line, bx1, ry, fit(line, u * 0.55f, (bx1 - bx0) * 0.45f), {1, 190 / 255.f, 110 / 255.f}, 1, 1, 0.3f);
    ry += hl;
  }
  if (!message.empty()) Text(message, w / 2, by - u * 10, u * 0.8f, {1, 1, 0.3f}, 1);

  Text(collection::kNameUpper, w / 2, h * 0.03f, u * 1.2f, gold, 1);
  ShelfBar(h * 0.078f, ac);
  Text(std::to_string(sel + 1) + " OF " + std::to_string(n), bx0, h * 0.03f + u * 2, u * 0.7f, dim, 0.8f, -1, 0.2f);
}

// The grid view (Steam-like): 3:4 cover tiles, 6 across on 16:9 (5 on 16:10, more on wider), two full rows on screen
// and the top of a third (owner 2026-12-17), scrolled a row at a time to keep the selection's row in view with the
// next row peeking; the game in focus in a band along the bottom.
int g_grid_cols = 6;
float g_grid_scroll = 0.f, g_grid_target = 0.f;
bool g_grid_snap = true;

void GridBody(int sel, float dt, const std::string& message) {
  const float w = W(), h = H(), u = std::max(1.5f, h / 330.f);
  const int n = int(g_entries.size());
  const Entry& e = g_entries[sel];
  const Col ac = StyleOf(e.id).accent, gold{1, 190 / 255.f, 60 / 255.f};
  auto fit = [&](const std::string& str, float size, float width) {
    return std::min(size, width / std::max(1.f, float(str.size()) * 6.f));
  };
  // columns by the width as on 16:9 - a 16:10 (or 4:3) screen is deeper, not narrower (owner 2026-12-14)
  const int cols = std::clamp(int(std::lround(std::max(w / h, 16.f / 9) * 3.4f)), 4, 8);
  g_grid_cols = cols;
  const float gap = w * 0.017f;
  const float top = h * 0.135f, bottom = BandTop(h) - gap * 0.7f, view = bottom - top;
  float tw = (w * 0.92f - gap * (cols - 1)) / cols, th = tw * 4 / 3;
  const float peek = 0.15f;   // the third row: this much of a cover shows
  if (th * (2 + peek) + gap * 2.6f > view) th = (view - gap * 2.6f) / (2 + peek), tw = th * 3 / 4;
  const float pitch = th + gap * 1.3f, x0 = (w - (cols * tw + (cols - 1) * gap)) / 2;
  const int rows = (n + cols - 1) / cols, srow = sel / cols;
  const float total = rows * pitch - gap * 1.3f;
  // whole rows: the selection's row the first or second on screen (the next one peeking below)
  if (srow * pitch < g_grid_target - 1) g_grid_target = srow * pitch;
  if (srow * pitch + th > g_grid_target + view) g_grid_target = (srow - 1) * pitch;
  g_grid_target = std::clamp(g_grid_target, 0.f, std::max(0.f, total - view));
  if (g_grid_snap) g_grid_scroll = g_grid_target, g_grid_snap = false;
  g_grid_scroll += (g_grid_target - g_grid_scroll) * (1 - std::pow(0.0005f, dt));

  const SDL_Rect clip{0, int(top - gap * 0.6f), g_w, int(view + gap * 1.2f)};
  SDL_SetRenderClipRect(g_ren, &clip);
  auto tile = [&](int i) {
    const int r = i / cols, c = i % cols;
    const float f = g_fades[i];   // 0 .. 1: eased focus
    const float sc = 1 + 0.06f * f, dw = tw * sc, dh = th * sc;
    const float x = x0 + c * (tw + gap) + (tw - dw) / 2, y = top + r * pitch - g_grid_scroll + (th - dh) / 2;
    if (y > bottom + gap || y + dh < top - gap) return;
    const Entry& t = g_entries[i];
    const Art& art = g_art[i];
    const Col tc = StyleOf(t.id).accent;
    Fill(x, y, dw, dh, {0, 0, 0}, 1);
    SDL_Texture* cover = CoverOf(art.shown).cover;
    SDL_Texture* old = art.mix < 1.f ? CoverOf(art.from).cover : nullptr;
    if (!cover && !old) Fill(x, y, dw, dh, {0.13f, 0.13f, 0.13f}, 1);
    if (old) { const SDL_FRect q = FitIn(old, x, y, dw, dh); Sprite(old, q.x, q.y, q.w, q.h, {1, 1, 1}, 1); }
    if (cover) { const SDL_FRect q = FitIn(cover, x, y, dw, dh); Sprite(cover, q.x, q.y, q.w, q.h, {1, 1, 1}, art.mix); }
    if (!cover && !old) {   // no cover: the title
      const float tu = fit(t.title, u * 0.9f, dw - u * 6);
      Text(t.title, x + dw / 2, y + dh / 2 - tu * 3.5f, tu, tc, 1, 0, 0.8f);
    }
    if (!t.ready) Fill(x, y, dw, dh, {0, 0, 0}, 0.45f);
    Fill(x, y, dw, dh, {0, 0, 0}, 0.3f * (1 - f));
    const float lw = std::max(1.f, h / 600) * (1 + f);
    const float ea = 0.25f + 0.7f * f;
    Glow(x, y, x + dw, y, lw, tc, ea, 2 + 6 * f);
    Glow(x + dw, y, x + dw, y + dh, lw, tc, ea, 2 + 6 * f);
    Glow(x + dw, y + dh, x, y + dh, lw, tc, ea, 2 + 6 * f);
    Glow(x, y + dh, x, y, lw, tc, ea, 2 + 6 * f);
    // the year chip (top left) and the favourite's star (top right)
    if (t.year) {
      const std::string yr = std::to_string(t.year);
      const float cu = u * 0.6f;
      Fill(x + u * 2, y + u * 2, TextWidth(yr, cu) + u * 4, cu * 7 + u * 3, {0, 0, 0}, 0.7f);
      Text(yr, x + u * 4, y + u * 3.5f, cu, gold, 0.95f, -1, 0.3f);
    }
    if (t.favourite) {
      Fill(x + dw - u * 2 - u * 9, y + u * 2, u * 9, u * 9, {0, 0, 0}, 0.7f);
      Text("*", x + dw - u * 2 - u * 4.5f, y + u * 3, u * 1.0f, gold, 1, 0, 1.2f);
    }
    if (i == sel) g_warp_x = x + dw / 2, g_warp_y = y + dh / 2;
  };
  for (int i = 0; i < n; ++i)
    if (i != sel) tile(i);
  tile(sel);   // (on top: it is drawn larger)
  SDL_SetRenderClipRect(g_ren, nullptr);
  if (total > view + 2) {   // where in the grid: a thin bar at the right (+2: rounding, two rows that just fit)
    const float bx = w - w * 0.015f, bh = view * view / total, by = top + (view - bh) * (g_grid_scroll / (total - view));
    Fill(bx, top, u * 0.6f, view, {1, 1, 1}, 0.08f);
    Fill(bx, by, u * 0.6f, bh, ac, 0.7f);
  }

  InfoBand(sel, message);
  std::string hints = "^ v < >  CHOOSE";
  if (!e.variant_name.empty()) hints += "     {X}  VERSION";
  hints += "     {A}  " + e.action;
  if (e.can_favourite) hints += e.favourite ? "     {Y}  UNFAVOURITE" : "     {Y}  FAVOURITE";
  hints += "     {LB} {RB}  SHELF     {LT} {RT}  VIEW     {START}  FILTER     {BACK}  SETTINGS     ";
  hints += BHint();
  Text(hints, w / 2, h - h * 0.035f, fit(hints, u * 0.8f, w * 0.96f), {120 / 255.f, 200 / 255.f, 1}, 0.8f);
}

// The mosaic (UFO 50-like): small square tiles, most of the collection at once - each game's icon (art\icons\<id>.png:
// a sprite from the game, pixel-sharp; tools/mosaic_icons.py) or, until it has one, the middle of its cover.
SDL_Texture* IconOf(const std::string& id) {
  auto it = g_icons.find(id);
  if (it != g_icons.end()) return it->second;
  SDL_Texture* t = nullptr;
  if (SDL_Surface* s = LoadRGBA(g_dir / "icons" / (id + ".png"))) {
    t = MakeTexture(s, SDL_BLENDMODE_BLEND);
    // pixel art (a sprite, a few dozen pixels) scaled sharp; a full-size icon (iOS, Windows) smooth
    if (t && s->w <= 128) SDL_SetTextureScaleMode(t, SDL_SCALEMODE_NEAREST);
    SDL_DestroySurface(s);
  }
  return g_icons[id] = t;
}

int g_mosaic_cols = 10;
float g_mosaic_scroll = 0.f, g_mosaic_target = 0.f;
bool g_mosaic_snap = true;

void MosaicBody(int sel, float dt, const std::string& message) {
  const float w = W(), h = H(), u = std::max(1.5f, h / 330.f);
  const int n = int(g_entries.size());
  const Entry& e = g_entries[sel];
  const Col ac = StyleOf(e.id).accent, gold{1, 190 / 255.f, 60 / 255.f};
  auto fit = [&](const std::string& str, float size, float width) {
    return std::min(size, width / std::max(1.f, float(str.size()) * 6.f));
  };
  // 12 on 16:9, six rows: 72 tiles, the whole collection on one screen (owner 2026-12-14); a 16:10 screen gets the
  // same columns (deeper, not narrower) and its extra depth as rows
  const int cols = std::clamp(int(std::lround(std::max(w / h, 16.f / 9) * 6.75f)), 8, 16);
  g_mosaic_cols = cols;
  // six rows, centred in the space between the shelves and the band, with a margin round them (owner 2026-12-17)
  const int vis_rows = 6;
  const float gap = h * 0.016f, span_top = h * 0.11f, span = BandTop(h) - h * 0.012f - span_top;
  const float ts = std::min((span * 0.9f - gap * (vis_rows - 1)) / vis_rows, (w * 0.92f - gap * (cols - 1)) / cols);
  const float view = vis_rows * ts + (vis_rows - 1) * gap, top = span_top + (span - view) / 2, bottom = top + view;
  const float pitch = ts + gap, x0 = (w - (cols * ts + (cols - 1) * gap)) / 2;
  const int rows = (n + cols - 1) / cols, srow = sel / cols;
  const float total = rows * pitch - gap;
  const float used = std::min(total, view), y0 = top + (view - used) / 2;   // a short shelf: in the middle
  if (srow * pitch < g_mosaic_target) g_mosaic_target = srow * pitch;
  if (srow * pitch + ts > g_mosaic_target + view) g_mosaic_target = srow * pitch + ts - view;
  g_mosaic_target = std::clamp(g_mosaic_target, 0.f, std::max(0.f, total - view));
  if (g_mosaic_snap) g_mosaic_scroll = g_mosaic_target, g_mosaic_snap = false;
  g_mosaic_scroll += (g_mosaic_target - g_mosaic_scroll) * (1 - std::pow(0.0005f, dt));

  const SDL_Rect clip{0, int(top - gap), g_w, int(view + gap * 2)};
  SDL_SetRenderClipRect(g_ren, &clip);
  auto tile = [&](int i) {
    const int r = i / cols, c = i % cols;
    const float f = g_fades[i];
    const float sc = 1 + 0.14f * f, d = ts * sc;
    const float x = x0 + c * pitch + (ts - d) / 2, y = y0 + r * pitch - g_mosaic_scroll + (ts - d) / 2;
    if (y > bottom + gap || y + d < top - gap) return;
    const Entry& t = g_entries[i];
    const Col tc = StyleOf(t.id).accent;
    Fill(x, y, d, d, {0.02f, 0.02f, 0.04f}, 1);
    Fill(x, y, d, d, tc, 0.06f + 0.08f * f);
    if (SDL_Texture* icon = IconOf(t.id)) {   // fitted with a margin
      const float m = d * 0.1f;
      const SDL_FRect q = FitIn(icon, x + m, y + m, d - 2 * m, d - 2 * m);
      Sprite(icon, q.x, q.y, q.w, q.h, {1, 1, 1}, 1);
    } else if (SDL_Texture* cover = CoverOf(CoverKey(t)).cover) {   // the cover's middle, square
      float cw = 0, chh = 0;
      SDL_GetTextureSize(cover, &cw, &chh);
      const float side = std::min(cw, chh);
      const SDL_FRect src{(cw - side) / 2, (chh - side) / 2, side, side}, dst{x, y, d, d};
      SDL_SetTextureColorModFloat(cover, 1, 1, 1);
      SDL_SetTextureAlphaModFloat(cover, 1);
      SDL_RenderTexture(g_ren, cover, &src, &dst);
    } else {
      const float tu = fit(t.title, u * 0.6f, d - u * 4);
      Text(t.title, x + d / 2, y + d / 2 - tu * 3.5f, tu, tc, 1, 0, 0.6f);
    }
    if (!t.ready) Fill(x, y, d, d, {0, 0, 0}, 0.5f);
    Fill(x, y, d, d, {0, 0, 0}, 0.25f * (1 - f));
    const float lw = std::max(1.f, h / 700) * (1 + f);
    const float ea = 0.3f + 0.65f * f;
    Glow(x, y, x + d, y, lw, tc, ea, 2 + 5 * f);
    Glow(x + d, y, x + d, y + d, lw, tc, ea, 2 + 5 * f);
    Glow(x + d, y + d, x, y + d, lw, tc, ea, 2 + 5 * f);
    Glow(x, y + d, x, y, lw, tc, ea, 2 + 5 * f);
    if (t.favourite) Text("*", x + d - u * 4, y + u * 1.5f, u * 0.8f, gold, 1, 0, 1.f);
    if (i == sel) g_warp_x = x + d / 2, g_warp_y = y + d / 2;
  };
  for (int i = 0; i < n; ++i)
    if (i != sel) tile(i);
  tile(sel);
  SDL_SetRenderClipRect(g_ren, nullptr);
  if (total > view + 2) {
    const float bx = w - w * 0.015f, bh = view * view / total, by = top + (view - bh) * (g_mosaic_scroll / (total - view));
    Fill(bx, top, u * 0.6f, view, {1, 1, 1}, 0.08f);
    Fill(bx, by, u * 0.6f, bh, ac, 0.7f);
  }
  InfoBand(sel, message);
  std::string hints = "^ v < >  CHOOSE";
  if (!e.variant_name.empty()) hints += "     {X}  VERSION";
  hints += "     {A}  " + e.action;
  if (e.can_favourite) hints += e.favourite ? "     {Y}  UNFAVOURITE" : "     {Y}  FAVOURITE";
  hints += "     {LB} {RB}  SHELF     {LT} {RT}  VIEW     {START}  FILTER     {BACK}  SETTINGS     ";
  hints += BHint();
  Text(hints, w / 2, h - h * 0.035f, fit(hints, u * 0.8f, w * 0.96f), {120 / 255.f, 200 / 255.f, 1}, 0.8f);
}

// The strip view: the cover panels in a row, the one in focus in the middle with its logo and info under it.
void StripBody(int sel, const std::string& message) {
  const float w = W(), h = H();
  const int n = int(g_entries.size());
  // panels, the far ones first
  const float ph = h * 0.54f, pw = ph * 0.75f, gap = pw * 0.18f, cy = h * 0.4f;
  std::vector<int> order(n);
  for (int i = 0; i < n; ++i) order[i] = i;
  std::sort(order.begin(), order.end(), [](int a, int b) { return std::fabs(a - g_pos) > std::fabs(b - g_pos); });
  for (int i : order) {
    const Art& art = g_art[i];
    const Entry& e = g_entries[i];
    const Col ac = StyleOf(e.id).accent;
    const float d = i - g_pos, ad = std::fabs(d), sc = 1 - std::min(ad, 2.f) * 0.2f;
    const float pwi = pw * sc, phi = ph * sc;
    const float x = w / 2 + d * (pw * 0.78f + gap) - pwi / 2 + (d > 0 ? 1 : d < 0 ? -1 : 0) * std::min(ad, 1.f) * pw * 0.08f;
    const float y = cy - phi / 2;
    if (x > w || x + pwi < 0) continue;
    const float focus = std::max(0.f, 1 - ad);
    SDL_Texture* cover = CoverOf(art.shown).cover;
    SDL_Texture* old = art.mix < 1.f ? CoverOf(art.from).cover : nullptr;
    Fill(x, y, pwi, phi, {0, 0, 0}, 1);
    if (!cover && !old) Fill(x, y, pwi, phi, {0.13f, 0.13f, 0.13f}, 1);
    if (old) { const SDL_FRect r = FitIn(old, x, y, pwi, phi); Sprite(old, r.x, r.y, r.w, r.h, {1, 1, 1}, 1); }
    if (cover) { const SDL_FRect r = FitIn(cover, x, y, pwi, phi); Sprite(cover, r.x, r.y, r.w, r.h, {1, 1, 1}, art.mix); }
    if (!e.ready) Fill(x, y, pwi, phi, {0, 0, 0}, 0.45f);   // can't start: greyed
    Fill(x, y, pwi, phi, {0, 0, 0}, std::min(0.65f, ad * 0.45f));
    const float lw = std::max(1.f, h / 600) * (1 + focus);
    const float ea = 0.35f + 0.6f * focus;
    Glow(x, y, x + pwi, y, lw, ac, ea, 3 + 5 * focus);
    Glow(x + pwi, y, x + pwi, y + phi, lw, ac, ea, 3 + 5 * focus);
    Glow(x + pwi, y + phi, x, y + phi, lw, ac, ea, 3 + 5 * focus);
    Glow(x, y + phi, x, y, lw, ac, ea, 3 + 5 * focus);
    // reflection: the cover's bottom third mirrored below it, fading out (vertex alpha: no dark box)
    auto reflect = [&](SDL_Texture* t, float k) {
      if (!t || k <= 0.f) return;
      if (const SDL_FRect r = FitIn(t, x, y, pwi, phi); r.h < phi * 0.98f) return;   // (a wide picture: none)
      const float ra = 0.2f * (0.4f + 0.6f * focus) * k, rh = phi * 0.36f, v0 = 1.f - 0.36f;
      const SDL_FColor top{1, 1, 1, ra}, bot{1, 1, 1, 0};
      const SDL_Vertex v[4] = {{{x, y + phi}, top, {0, 1}}, {{x + pwi, y + phi}, top, {1, 1}},
                               {{x, y + phi + rh}, bot, {0, v0}}, {{x + pwi, y + phi + rh}, bot, {1, v0}}};
      const int idx[6] = {0, 1, 2, 1, 3, 2};
      SDL_SetTextureColorModFloat(t, 1, 1, 1);
      SDL_SetTextureAlphaModFloat(t, 1);
      SDL_RenderGeometry(g_ren, t, v, 4, idx, 6);
    };
    reflect(old, 1 - art.mix);
    reflect(cover, art.mix);
  }

  // the title and the info of the game in focus (fades in as the scroll settles)
  const Entry& e = g_entries[sel];
  const Col ac = StyleOf(e.id).accent;
  const float show = std::max(0.f, 1 - std::fabs(sel - g_pos) * 2.5f);
  const float m = StyleOf(e.id).motion;
  const float logo_top = cy + ph / 2 + h * 0.025f;
  // with setup help to show (a Steam game not set up) the logo is smaller and the maker line goes: room for the help
  const bool helping = !e.help.empty();
  const float logo_box = helping ? h * 0.06f : h * 0.11f;
  const float logo_h = Logo(size_t(sel), w / 2, logo_top, pw * 1.7f, logo_box, float(g_time) * (0.4f + m), show);
  const float u = std::max(1.5f, h / 330.f);
  float ty = logo_top + std::max(logo_h, logo_box) + h * 0.02f;   // under the logo, however tall it came out
  Text(e.favourite ? "*  " + e.line1 + "  *" : e.line1, w / 2, ty, u, ac, show);
  ty += u * 11;
  if (!helping) {
    Text(e.line2, w / 2, ty, u * 0.8f, {180 / 255.f, 180 / 255.f, 200 / 255.f}, show * 0.8f);
    ty += u * 10;
  }
  if (!e.variant.empty()) {   // a game with several versions: the one A starts (Up / Down), and which of how many
    Text(e.variant, w / 2, ty, u, {1, 1, 1}, show);
    ty += u * 10;
    Text(e.variant_count, w / 2, ty, u * 0.7f, {180 / 255.f, 180 / 255.f, 200 / 255.f}, show * 0.8f);
    ty += u * 9;
  }
  if (!e.status.empty()) {
    Text(e.status, w / 2, ty, u * 0.9f, {1, 160 / 255.f, 60 / 255.f}, show);
    ty += u * 10;
  }
  // the setup help: each line scaled to fit the width, the block kept clear of the hint row at the bottom
  if (!e.help.empty()) {
    const float hu = u * 0.7f;
    ty = std::min(ty, h * 0.94f - float(e.help.size()) * hu * 11.f / 0.7f * 0.7f - u * 2);
    for (const std::string& line : e.help) {
      const float fit = std::min(hu, w * 0.94f / std::max(1.f, float(line.size()) * 6.f));
      Text(line, w / 2, ty, fit, {1, 190 / 255.f, 110 / 255.f}, show, 0, 0.6f);
      ty += hu * 11.f;
    }
  }
  if (!message.empty()) Text(message, w / 2, ty + u * 2, u * 0.8f, {1, 1, 0.3f}, 1);

  // header, shelves, position dots, hints
  Text(collection::kNameUpper, w / 2, h * 0.03f, u * 1.2f, {1, 190 / 255.f, 60 / 255.f}, 1);
  ShelfBar(h * 0.072f, ac);
  for (int i = 0; i < n; ++i) {
    const float s = i == sel ? u * 2.4f : u * 1.4f;
    Fill(w / 2 + (i - (n - 1) / 2.f) * u * 7 - s / 2, h * 0.11f - s / 2, s, s,
         i == sel ? StyleOf(g_entries[i].id).accent : Col{1, 1, 1}, i == sel ? 1.f : 0.25f);
  }
  std::string hints = e.variant.empty() ? "< >  CHOOSE     {A}  " + e.action
                                         : "< >  CHOOSE     {X}  VERSION     {A}  " + e.action;
  if (e.can_favourite) hints += e.favourite ? "     {Y}  UNFAVOURITE" : "     {Y}  FAVOURITE";
  hints += "     {LT} {RT}  VIEW     {START}  FILTER     {BACK}  SETTINGS     ";
  hints += BHint();
  Text(hints,
       w / 2, h - h * 0.04f, u * 0.8f, {120 / 255.f, 200 / 255.f, 1}, 0.8f);

  g_warp_x = w / 2;
  g_warp_y = cy;
}

int GridColumns() { return g_layout == Layout::Mosaic ? g_mosaic_cols : g_grid_cols; }

void SetShelves(const std::vector<std::string>& names, int current) {
  if (names != g_shelves || current != g_shelf)
    g_list_snap = g_grid_snap = g_mosaic_snap = true, g_grid_target = g_mosaic_target = 0.f;
  g_shelves = names;
  g_shelf = current;
}

void SetLayout(Layout l) {
  if (l != g_layout) g_list_snap = g_grid_snap = g_mosaic_snap = true;
  g_layout = l;
}
Layout GetLayout() { return g_layout; }

void Draw(SDL_Renderer* ren, int sel, double dt_in, const std::string& message) {
  if (g_entries.empty()) return;
  SDL_GetRenderOutputSize(ren, &g_w, &g_h);
  const float dt = float(std::min(dt_in, 0.05));
  const int n = int(g_entries.size());
  sel = std::clamp(sel, 0, n - 1);
  static bool first = true;
  if (first) {   // start on the selected one, no scroll in
    g_pos = float(sel);
    g_fades[sel] = 1.f;
    first = false;
  }
  g_time += dt * g_motion;
  // eased scroll
  g_pos += (sel - g_pos) * (1 - std::pow(0.0005f, dt));
  for (int i = 0; i < n; ++i) g_fades[i] += ((i == sel ? 1.f : 0.f) - g_fades[i]) * (1 - std::pow(0.0001f, dt));
  for (int i = 0; i < n; ++i) {   // a changed cover (another version) crossfades in over 0.3 s
    Art& a = g_art[i];
    const std::string key = CoverKey(g_entries[i]);
    if (key != a.shown) {
      a.from = a.shown;
      a.shown = key;
      a.mix = 0.f;
    }
    a.mix = std::min(1.f, a.mix + dt / 0.3f);
  }

  SDL_SetRenderDrawBlendMode(ren, SDL_BLENDMODE_NONE);
  SDL_SetRenderDrawColor(ren, 0, 0, 0, 255);
  SDL_RenderClear(ren);
  const float w = W(), h = H();

  // backdrop: the blurred covers, crossfaded, then each game's own motion
  for (int i = 0; i < n; ++i) {
    const float a = g_fades[i];
    if (a < 0.01f) {
      g_art[i].fb_live = false;
      continue;
    }
    const Art& art = g_art[i];
    const float s = std::max(w / 45.f, h / 60.f);
    if (art.mix < 1.f)
      if (SDL_Texture* b = CoverOf(art.from).blur)
        Sprite(b, (w - 45 * s) / 2, (h - 60 * s) / 2, 45 * s, 60 * s, {1, 1, 1}, a * 0.55f * (1 - art.mix));
    if (SDL_Texture* b = CoverOf(art.shown).blur)
      Sprite(b, (w - 45 * s) / 2, (h - 60 * s) / 2, 45 * s, 60 * s, {1, 1, 1}, a * 0.55f * art.mix);
    const float m = StyleOf(g_entries[i].id).motion;
    Background(size_t(i), float(g_time) * (0.25f + m), a * (0.5f + 0.5f * m), dt * g_motion);
  }
  Sprite(g_vignette, 0, 0, w, h, {1, 1, 1}, 1.f);

  if (g_layout == Layout::List) ListBody(sel, dt, message);
  else if (g_layout == Layout::Grid) GridBody(sel, dt, message);
  else if (g_layout == Layout::Mosaic) MosaicBody(sel, dt, message);
  else StripBody(sel, message);
  if (!g_filter_note.empty()) {   // the filter / sort in use (Start), top right
    const float u = std::max(1.5f, H() / 330.f);
    Text(g_filter_note, W() * 0.96f, H() * 0.03f + u * 2, u * 0.7f, {1, 190 / 255.f, 60 / 255.f}, 0.9f, 1, 0.4f);
  }

  // the start warp: beams rushing out of the panel, then white
  if (g_warp >= 0) {
    g_warp_t += dt;
    const float k = float(std::min(1.0, g_warp_t / 0.7));
    const Col c = StyleOf(g_entries[g_warp].id).accent;
    for (int i = 0; i < 40; ++i) {
      const float q = i / 40.f * 2 * kPi, r0 = h * 0.4f * k, r1 = r0 + h * k * 1.2f;
      Beam(g_warp_x + std::cos(q) * r0, g_warp_y + std::sin(q) * r0, g_warp_x + std::cos(q) * r1,
           g_warp_y + std::sin(q) * r1, 4 + k * 14, c,
           0.7f * k);
    }
    Fill(0, 0, w, h, {1, 1, 1}, std::max(0.f, (k - 0.55f) / 0.45f));
    if (g_warp_t >= 0.75) g_warp = -1;
  }
}

void DrawPrompt(SDL_Renderer* ren, int i, const std::string& title, const std::vector<std::string>& lines,
                const std::string& buttons, float progress) {
  SDL_GetRenderOutputSize(ren, &g_w, &g_h);
  const float w = W(), h = H(), u = std::max(1.5f, h / 330.f);
  const Col ac = i >= 0 && i < int(g_entries.size()) ? StyleOf(g_entries[i].id).accent : Col{90 / 255.f, 1, 120 / 255.f};
  Fill(0, 0, w, h, {0, 0, 0}, 0.72f);
  const float pw = std::min(w * 0.9f, std::max(w * 0.6f, u * 6 * 62)), ph = h * 0.46f;
  const float x = (w - pw) / 2, y = (h - ph) / 2;
  Fill(x, y, pw, ph, {0.02f, 0.02f, 0.05f}, 0.94f);
  const float lw = std::max(1.f, h / 600) * 1.5f;
  Glow(x, y, x + pw, y, lw, ac, 0.9f, 6);
  Glow(x + pw, y, x + pw, y + ph, lw, ac, 0.9f, 6);
  Glow(x + pw, y + ph, x, y + ph, lw, ac, 0.9f, 6);
  Glow(x, y + ph, x, y, lw, ac, 0.9f, 6);
  // each line as big as fits the panel (up to the normal size)
  auto fit = [&](const std::string& s, float size) {
    return std::min(size, (pw - u * 16) / std::max(1.f, float(s.size()) * 6.f));
  };
  float ty = y + ph * 0.12f;
  Text(title, w / 2, ty, fit(title, u * 1.3f), ac, 1, 0, 1.2f);
  ty += u * 1.3f * 7 + u * 9;
  for (const std::string& line : lines) {
    Text(line, w / 2, ty, fit(line, u * 0.85f), {0.88f, 0.9f, 1.f}, 1, 0, 0.4f);
    ty += u * 0.85f * 11;
  }
  if (progress >= 0.f) {   // a bar with a glowing edge
    const float bw = pw * 0.7f, bh = u * 5, bx = (w - bw) / 2, by = y + ph * 0.66f;
    Fill(bx, by, bw, bh, {1, 1, 1}, 0.08f);
    Fill(bx, by, bw * std::clamp(progress, 0.f, 1.f), bh, ac, 0.85f);
    Glow(bx + bw * std::clamp(progress, 0.f, 1.f), by - u, bx + bw * std::clamp(progress, 0.f, 1.f), by + bh + u,
         lw, ac, 1.f, 5);
  }
  Text(buttons, w / 2, y + ph - u * 16, fit(buttons, u * 0.9f), {120 / 255.f, 200 / 255.f, 1}, 1);
}


// The credits page (res/credits.txt beside the launcher): "# " the title, "## " a heading, "### " a smaller one, "- " a bullet (lines
// starting with spaces carry on the one above), a blank line between paragraphs; other lines join into paragraphs.
// Wrapped to the panel; scroll in pixels from the top. Returns the furthest scroll there is.
float DrawCredits(SDL_Renderer* ren, const std::vector<std::string>& src, float scroll) {
  SDL_GetRenderOutputSize(ren, &g_w, &g_h);
  const float w = W(), h = H(), u = std::max(1.5f, h / 330.f);
  const Col gold{1.f, 0.78f, 0.25f}, ac{90 / 255.f, 1, 120 / 255.f}, body{0.86f, 0.88f, 0.96f}, dim{0.6f, 0.65f, 0.75f};
  Fill(0, 0, w, h, {0, 0, 0}, 0.80f);
  const float pw = std::min(w * 0.92f, u * 6 * 120), ph = h * 0.90f, x = (w - pw) / 2, y = (h - ph) / 2;
  Fill(x, y, pw, ph, {0.02f, 0.02f, 0.05f}, 0.95f);
  const float lw = std::max(1.f, h / 600) * 1.5f;
  Glow(x, y, x + pw, y, lw, gold, 0.8f, 6);
  Glow(x, y + ph, x + pw, y + ph, lw, gold, 0.8f, 6);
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
  const float tu = u * 0.85f, lh = tu * 11.f, pad = u * 14;
  const int cols = std::max(20, int((pw - 2 * pad) / (6 * tu)));
  auto wrap = [](const std::string& t, int n) {
    std::vector<std::string> out;
    std::string line;
    size_t i = 0;
    while (i < t.size()) {
      size_t j = t.find(' ', i);
      if (j == std::string::npos) j = t.size();
      const std::string word = t.substr(i, j - i);
      if (!line.empty() && int(line.size() + 1 + word.size()) > n) out.push_back(line), line.clear();
      line += (line.empty() ? "" : " ") + word;
      i = j + 1;
    }
    if (!line.empty()) out.push_back(line);
    return out;
  };
  const float top = y + u * 8, bottom = y + ph - u * 22;
  float cy = top - scroll;
  auto shown = [&](float yy, float hh) { return yy >= top - 1 && yy + hh <= bottom + 1; };
  for (const Block& b : blocks) {
    if (b.kind == 4) { cy += lh * 0.5f; continue; }
    if (b.kind == 3) {
      if (shown(cy, u * 1.6f * 9)) Text(b.text, w / 2, cy, u * 1.6f, gold, 1, 0, 1.3f);
      cy += u * 1.6f * 7 + lh;
      continue;
    }
    if (b.kind == 2) {
      cy += lh * 0.4f;
      if (shown(cy, u * 1.1f * 9)) Text(b.text, x + pad, cy, u * 1.1f, ac, 1, -1, 1.f);
      cy += u * 1.1f * 7 + lh * 0.7f;
      continue;
    }
    if (b.kind == 5) {
      cy += lh * 0.25f;
      if (shown(cy, lh)) Text(b.text, x + pad, cy, tu, gold, 1, -1, 0.5f);
      cy += lh;
      continue;
    }
    const int indent = b.kind == 1 ? 2 : 0;
    const std::vector<std::string> lines = wrap(b.text, cols - indent);
    for (size_t k = 0; k < lines.size(); ++k) {
      if (shown(cy, lh)) {
        if (b.kind == 1 && k == 0) Text("-", x + pad, cy, tu, dim, 1, -1, 0.f);
        Text(lines[k], x + pad + indent * 6 * tu, cy, tu, body, 1, -1, 0.f);
      }
      cy += lh;
    }
  }
  const float max_scroll = std::max(0.f, cy + scroll - bottom + lh);
  if (scroll > 0) Text("^", x + pw - pad, top, tu, gold, 1, 1, 0.f);
  if (scroll < max_scroll - 1) Text("v", x + pw - pad, bottom - lh, tu, gold, 1, 1, 0.f);
  Text("^ v  SCROLL     {B}  CLOSE", w / 2, y + ph - u * 14, u * 0.85f, {120 / 255.f, 200 / 255.f, 1}, 1);
  return max_scroll;
}

void DrawStarting(SDL_Renderer* ren, int i, const std::string& text) {
  SDL_GetRenderOutputSize(ren, &g_w, &g_h);
  SDL_SetRenderDrawBlendMode(ren, SDL_BLENDMODE_NONE);
  SDL_SetRenderDrawColor(ren, 0, 0, 0, 255);
  SDL_RenderClear(ren);
  const float w = W(), h = H(), u = std::max(1.5f, h / 330.f);
  if (i >= 0 && i < int(g_entries.size())) {
    Logo(size_t(i), w / 2, h * 0.36f, w * 0.5f, h * 0.16f, 0.f, 1.f);
    Text(text, w / 2, h * 0.6f, u, StyleOf(g_entries[i].id).accent, 1);
  } else {
    Text(text, w / 2, h / 2, u, {1, 1, 0.3f}, 1);
  }
}

}  // namespace lview
