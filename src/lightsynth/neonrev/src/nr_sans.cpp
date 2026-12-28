// nr_sans.cpp - see nr_sans.h. As src/sansfont.cpp, without SDL.
#include "nr_sans.h"

#include <algorithm>
#include <cmath>
#include <map>
#include <tuple>

#define STB_TRUETYPE_IMPLEMENTATION
#define STBTT_STATIC
#include "../../../stb_truetype.h"

namespace sans {   // (src/sansfont_data.cpp)
extern const unsigned char kRegular[], kMedium[], kSemiBold[], kBold[];
}

namespace nr_sans {
namespace {

struct Face {
  stbtt_fontinfo info{};
  bool ok = false;
  int ascent = 0, descent = 0;
};

Face& FaceOf(menulook::Weight w) {
  static Face faces[4];
  static bool made = false;
  if (!made) {
    made = true;
    const unsigned char* data[4] = {sans::kRegular, sans::kMedium, sans::kSemiBold, sans::kBold};
    for (int i = 0; i < 4; ++i) {
      int gap = 0;
      faces[i].ok = stbtt_InitFont(&faces[i].info, data[i], stbtt_GetFontOffsetForIndex(data[i], 0)) != 0;
      if (faces[i].ok) stbtt_GetFontVMetrics(&faces[i].info, &faces[i].ascent, &faces[i].descent, &gap);
    }
  }
  return faces[int(w)];
}

struct Glyph { int x = 0, y = 0, w = 0, h = 0, xoff = 0, yoff = 0, index = 0; float advance = 0; };
std::map<std::tuple<int, int, uint32_t>, Glyph> g_glyphs;   // weight, pixel size, code point
std::vector<uint8_t> g_atlas;
unsigned g_generation = 0;
int g_x = 0, g_y = 0, g_row = 0;   // where the next letter goes
bool g_full = false;
std::vector<Vertex> g_list;

void Clear() {   // (its first corner is solid: Rect's texel)
  g_glyphs.clear();
  g_atlas.assign(size_t(kAtlas) * kAtlas, 0);
  for (int y = 0; y < 4; ++y) std::fill_n(&g_atlas[size_t(y) * kAtlas], 4, uint8_t(255));
  g_x = 6, g_y = 0, g_row = 6;
  g_full = false;
  ++g_generation;
}

uint32_t Next(const std::string& s, size_t& i) {   // one UTF-8 code point
  const unsigned char c = static_cast<unsigned char>(s[i++]);
  if (c < 0x80) return c;
  const int more = c >= 0xf0 ? 3 : c >= 0xe0 ? 2 : c >= 0xc0 ? 1 : 0;
  uint32_t cp = more == 3 ? c & 0x07 : more == 2 ? c & 0x0f : more == 1 ? c & 0x1f : '?';
  for (int k = 0; k < more && i < s.size(); ++k) cp = (cp << 6) | (static_cast<unsigned char>(s[i++]) & 0x3f);
  return cp;
}

int Px(float size) { return std::clamp(int(std::lround(size)), 6, 200); }

const Glyph& GlyphOf(menulook::Weight w, int px, uint32_t cp) {
  const auto key = std::make_tuple(int(w), px, cp);
  if (auto it = g_glyphs.find(key); it != g_glyphs.end()) return it->second;
  Glyph g;
  Face& f = FaceOf(w);
  const float scale = stbtt_ScaleForMappingEmToPixels(&f.info, float(px));
  g.index = stbtt_FindGlyphIndex(&f.info, int(cp));
  int adv = 0, lsb = 0;
  stbtt_GetGlyphHMetrics(&f.info, g.index, &adv, &lsb);
  g.advance = adv * scale;
  if (unsigned char* bmp = stbtt_GetGlyphBitmap(&f.info, scale, scale, g.index, &g.w, &g.h, &g.xoff, &g.yoff)) {
    if (g_x + g.w + 1 > kAtlas) g_x = 0, g_y += g_row, g_row = 0;
    if (g_y + g.h + 1 > kAtlas) {   // full (a window resized many times): begun again next frame
      g_full = true;
      g.w = g.h = 0;
    } else {
      for (int y = 0; y < g.h; ++y) std::copy_n(bmp + y * g.w, g.w, &g_atlas[size_t(g_y + y) * kAtlas + g_x]);
      g.x = g_x, g.y = g_y;
      g_x += g.w + 1;
      g_row = std::max(g_row, g.h + 1);
      ++g_generation;
    }
    stbtt_FreeBitmap(bmp, nullptr);
  }
  return g_glyphs[key] = g;
}

// A box of the picture (tx, ty, tw x th texels) at x, y; half a pixel back: Direct3D 9's texel centres.
void Quad(float x, float y, float w, float h, float tx, float ty, float tw, float th, menulook::Col c, float a) {
  auto b = [](float v) { return uint32_t(std::clamp(v, 0.f, 1.f) * 255 + 0.5f); };
  const uint32_t col = b(a) << 24 | b(c.r) << 16 | b(c.g) << 8 | b(c.b);
  const float x0 = x - 0.5f, y0 = y - 0.5f, x1 = x0 + w, y1 = y0 + h, k = 1.f / kAtlas;
  const Vertex p[4] = {{x0, y0, 0, 1, col, tx * k, ty * k}, {x1, y0, 0, 1, col, (tx + tw) * k, ty * k},
                       {x1, y1, 0, 1, col, (tx + tw) * k, (ty + th) * k}, {x0, y1, 0, 1, col, tx * k, (ty + th) * k}};
  for (int i : {0, 1, 2, 0, 2, 3}) g_list.push_back(p[i]);
}

}  // namespace

void BeginFrame() {
  if (g_atlas.empty() || g_full) Clear();
  g_list.clear();
}
const std::vector<Vertex>& Vertices() { return g_list; }
const std::vector<uint8_t>& Atlas() { return g_atlas; }
unsigned Generation() { return g_generation; }

float Painter::Width(const std::string& s, float size, menulook::Weight w) {
  Face& f = FaceOf(w);
  if (!f.ok) return 0;
  const float scale = stbtt_ScaleForMappingEmToPixels(&f.info, float(Px(size)));
  float x = 0;
  int prev = 0;
  for (size_t i = 0; i < s.size();) {
    const int gi = stbtt_FindGlyphIndex(&f.info, int(Next(s, i)));
    if (prev) x += stbtt_GetGlyphKernAdvance(&f.info, prev, gi) * scale;
    int adv = 0, lsb = 0;
    stbtt_GetGlyphHMetrics(&f.info, gi, &adv, &lsb);
    x += adv * scale;
    prev = gi;
  }
  return x;
}

void Painter::Text(const std::string& s, float x, float y, float size, menulook::Col c, float a, int align,
                   menulook::Weight w) {
  Face& f = FaceOf(w);
  if (!f.ok || s.empty() || a <= 0) return;
  const int px = Px(size);
  const float scale = stbtt_ScaleForMappingEmToPixels(&f.info, float(px));
  float pen = std::round(align < 0 ? x : x - Width(s, size, w) * (align == 0 ? 0.5f : 1.f));
  const Face& r = FaceOf(menulook::Weight::Regular);   // (the baseline: one for every weight, as sans::Baseline)
  const float base = std::round(y) + std::round((px + (r.ascent + r.descent) * stbtt_ScaleForMappingEmToPixels(&r.info, float(px))) / 2);
  int prev = 0;
  for (size_t i = 0; i < s.size();) {
    const Glyph& g = GlyphOf(w, px, Next(s, i));
    if (prev) pen += stbtt_GetGlyphKernAdvance(&f.info, prev, g.index) * scale;
    if (g.w > 0 && g.h > 0)
      Quad(std::round(pen) + g.xoff, base + g.yoff, float(g.w), float(g.h), float(g.x), float(g.y), float(g.w), float(g.h), c, a);
    pen += g.advance;
    prev = g.index;
  }
}

void Painter::Rect(float x, float y, float w, float h, menulook::Col c, float a) {
  Quad(std::round(x), std::round(y), std::round(w), std::round(h), 1, 1, 2, 2, c, a);
}

}  // namespace nr_sans
