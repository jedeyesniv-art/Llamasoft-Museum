// sansfont.cpp - see sansfont.h. Each glyph is rasterised once per (weight, pixel size) by stb_truetype into its own
// small white texture with alpha and drawn tinted; sizes are whole pixels, positions are rounded to whole pixels (the
// text stays sharp).
#include "sansfont.h"

#include <algorithm>
#include <cmath>
#include <utility>
#include <cstring>
#include <cctype>
#include <map>
#include <tuple>

#define STB_TRUETYPE_IMPLEMENTATION
#define STBTT_STATIC
#if defined(__clang__)
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wunused-function"
#endif
#include "stb_truetype.h"
#if defined(__clang__)
#pragma clang diagnostic pop
#endif

namespace sans {

extern const unsigned char kRegular[], kMedium[], kSemiBold[], kBold[];

namespace {

struct Face {
  stbtt_fontinfo info{};
  bool ok = false;
  int ascent = 0, descent = 0;
};
Face g_faces[4];
bool g_faces_made = false;

Face& FaceOf(Weight w) {
  if (!g_faces_made) {
    g_faces_made = true;
    const unsigned char* data[4] = {kRegular, kMedium, kSemiBold, kBold};
    for (int i = 0; i < 4; ++i) {
      Face& f = g_faces[i];
      f.ok = stbtt_InitFont(&f.info, data[i], stbtt_GetFontOffsetForIndex(data[i], 0)) != 0;
      int gap = 0;
      if (f.ok) stbtt_GetFontVMetrics(&f.info, &f.ascent, &f.descent, &gap);
    }
  }
  return g_faces[std::clamp(int(w), 0, 3)];
}

struct Glyph {
  SDL_Texture* tex = nullptr;
  int w = 0, h = 0, xoff = 0, yoff = 0;
  float advance = 0;
  int index = 0;
};
std::map<std::tuple<int, int, uint32_t>, Glyph> g_glyphs;   // weight, pixel size, code point
SDL_Renderer* g_for = nullptr;                               // the renderer the textures belong to
SDL_Texture* g_disc = nullptr;                               // a white disc (the pills' ends)

void Drop() {
  for (auto& [k, g] : g_glyphs)
    if (g.tex) SDL_DestroyTexture(g.tex);
  g_glyphs.clear();
  if (g_disc) SDL_DestroyTexture(g_disc);
  g_disc = nullptr;
}

uint32_t Next(const std::string& s, size_t& i) {   // one UTF-8 code point
  const unsigned char c = static_cast<unsigned char>(s[i++]);
  if (c < 0x80) return c;
  const int more = c >= 0xf0 ? 3 : c >= 0xe0 ? 2 : c >= 0xc0 ? 1 : 0;
  uint32_t cp = more == 3 ? c & 0x07 : more == 2 ? c & 0x0f : more == 1 ? c & 0x1f : '?';
  for (int k = 0; k < more && i < s.size(); ++k) cp = (cp << 6) | (static_cast<unsigned char>(s[i++]) & 0x3f);
  return cp;
}
// The pixel font's own characters (pixfont.h; pads::Say gives a PlayStation pad's face buttons as these): a folded /
// open section's mark, cross, circle, square, triangle.
uint32_t Mapped(uint32_t cp) {
  switch (cp) {
    case 1: return '+';
    case 2: return 0x2013;
    case 3: return 0xd7;
    case 4: return 0x25cb;
    case 5: return 0x25a1;
    case 6: return 0x25b3;
    default: return cp;
  }
}
std::string (*g_say)(const std::string&) = nullptr;

int Px(float size) { return std::clamp(int(std::lround(size)), 6, 400); }

const Glyph& GlyphOf(SDL_Renderer* ren, Weight w, int px, uint32_t cp) {
  const auto key = std::make_tuple(int(w), px, cp);
  if (auto it = g_glyphs.find(key); it != g_glyphs.end()) return it->second;
  Glyph g;
  Face& f = FaceOf(w);
  if (f.ok) {
    const float scale = stbtt_ScaleForMappingEmToPixels(&f.info, float(px));
    g.index = stbtt_FindGlyphIndex(&f.info, int(cp));
    int adv = 0, lsb = 0;
    stbtt_GetGlyphHMetrics(&f.info, g.index, &adv, &lsb);
    g.advance = adv * scale;
    if (ren) {
      unsigned char* bmp = stbtt_GetGlyphBitmap(&f.info, scale, scale, g.index, &g.w, &g.h, &g.xoff, &g.yoff);
      if (bmp && g.w > 0 && g.h > 0) {
        if (SDL_Surface* s = SDL_CreateSurface(g.w, g.h, SDL_PIXELFORMAT_RGBA32)) {
          for (int y = 0; y < g.h; ++y) {
            uint8_t* row = static_cast<uint8_t*>(s->pixels) + y * s->pitch;
            for (int x = 0; x < g.w; ++x) {
              row[x * 4] = row[x * 4 + 1] = row[x * 4 + 2] = 255;
              row[x * 4 + 3] = bmp[y * g.w + x];
            }
          }
          g.tex = SDL_CreateTextureFromSurface(ren, s);
          if (g.tex) {
            SDL_SetTextureBlendMode(g.tex, SDL_BLENDMODE_BLEND);
            SDL_SetTextureScaleMode(g.tex, SDL_SCALEMODE_NEAREST);
          }
          SDL_DestroySurface(s);
        }
      }
      if (bmp) stbtt_FreeBitmap(bmp, nullptr);
    }
  }
  return g_glyphs[key] = g;
}

float Measure(const std::string& s, int px, Weight w) {
  Face& f = FaceOf(w);
  if (!f.ok) return 0;
  const float scale = stbtt_ScaleForMappingEmToPixels(&f.info, float(px));
  float x = 0;
  int prev = 0;
  for (size_t i = 0; i < s.size();) {
    const uint32_t cp = Mapped(Next(s, i));
    const int gi = stbtt_FindGlyphIndex(&f.info, int(cp));
    if (prev) x += stbtt_GetGlyphKernAdvance(&f.info, prev, gi) * scale;
    int adv = 0, lsb = 0;
    stbtt_GetGlyphHMetrics(&f.info, gi, &adv, &lsb);
    x += adv * scale;
    prev = gi;
  }
  return x;
}

void Use(SDL_Renderer* ren) {
  if (ren != g_for) {
    Drop();
    g_for = ren;
  }
}

// A pad button's name in a pill: the pad in use decides ({A} on a PlayStation pad is its cross).
std::string Label(const std::string& tok) {
  std::string t = tok;
  for (size_t i = 1; i < t.size(); ++i) t[i] = char(std::tolower(static_cast<unsigned char>(t[i])));
  if (t.size() <= 2) t = tok;   // A, LB ...: as they are
  std::string n;
  if (g_say) {
    n = g_say("{" + t + "}");
    if (n == "{" + t + "}") return "";
  } else {   // no pad names given: as an Xbox pad prints them
    static const char* const known[] = {"A", "B", "X", "Y", "LB", "RB", "LT", "RT", "LS", "RS", "Start", "Back"};
    for (const char* k : known)
      if (t == k) n = k;
    if (n.empty()) return "";
  }
  if (n == "L-stick click" || n == "L-STICK CLICK") return "LS";
  if (n == "R-stick click" || n == "R-STICK CLICK") return "RS";
  return n;
}

struct Piece { bool pill; std::string text; };
std::vector<Piece> Pieces(const std::string& s) {
  std::vector<Piece> out;
  std::string cur;
  for (size_t i = 0; i < s.size();) {
    const size_t close = s[i] == '{' ? s.find('}', i) : std::string::npos;
    if (close != std::string::npos && close - i <= 7) {
      const std::string lab = Label(s.substr(i + 1, close - i - 1));
      if (!lab.empty()) {
        if (!cur.empty()) out.push_back({false, cur}), cur.clear();
        out.push_back({true, lab});
        i = close + 1;
        continue;
      }
    }
    cur += s[i++];
  }
  if (!cur.empty()) out.push_back({false, cur});
  return out;
}

float PillWidth(const std::string& label, float size) {
  const float h = std::round(size * 1.15f);
  return std::max(h, std::round(Measure(label, Px(size * 0.7f), Bold) + h * 0.7f));
}

}  // namespace

float Width(const std::string& s, float size, Weight w) { return Measure(s, Px(size), w); }
float Baseline(float size) {
  Face& f = FaceOf(Regular);
  if (!f.ok) return size * 0.78f;
  const float scale = stbtt_ScaleForMappingEmToPixels(&f.info, float(Px(size)));
  // the line box is the em; the ascent + descent (taller than the em) centred in it
  return std::round((Px(size) + (f.ascent + f.descent) * scale) / 2);
}

void Text(SDL_Renderer* ren, const std::string& s, float x, float y, float size, Col c, float a, int align, Weight w) {
  if (!ren || s.empty() || a <= 0) return;
  Use(ren);
  Face& f = FaceOf(w);
  if (!f.ok) return;
  const int px = Px(size);
  const float scale = stbtt_ScaleForMappingEmToPixels(&f.info, float(px));
  float pen = align < 0 ? x : x - Measure(s, px, w) * (align == 0 ? 0.5f : 1.f);
  pen = std::round(pen);
  const float base = std::round(y) + Baseline(size);
  int prev = 0;
  for (size_t i = 0; i < s.size();) {
    const uint32_t cp = Mapped(Next(s, i));
    const Glyph& g = GlyphOf(ren, w, px, cp);
    if (prev) pen += stbtt_GetGlyphKernAdvance(&f.info, prev, g.index) * scale;
    if (g.tex) {
      SDL_SetTextureColorModFloat(g.tex, c.r, c.g, c.b);
      SDL_SetTextureAlphaModFloat(g.tex, std::min(1.f, a));
      const SDL_FRect dst{std::round(pen) + g.xoff, base + g.yoff, float(g.w), float(g.h)};
      SDL_RenderTexture(ren, g.tex, nullptr, &dst);
    }
    pen += g.advance;
    prev = g.index;
  }
}

std::vector<std::string> Wrap(const std::string& s, float size, float width, Weight w) {
  std::vector<std::string> lines;
  std::string cur;
  for (size_t i = 0; i <= s.size();) {
    const size_t sp = s.find(' ', i);
    const std::string word = s.substr(i, sp == std::string::npos ? std::string::npos : sp - i);
    const std::string t = cur.empty() ? word : cur + " " + word;
    if (!cur.empty() && Width(t, size, w) > width) {
      lines.push_back(cur);
      cur = word;
    } else {
      cur = t;
    }
    if (sp == std::string::npos) break;
    i = sp + 1;
  }
  if (!cur.empty()) lines.push_back(cur);
  return lines;
}

std::string Fit(const std::string& s, float size, float width, Weight w) {
  if (Width(s, size, w) <= width) return s;
  std::string t = s;
  while (!t.empty()) {
    t.pop_back();
    while (!t.empty() && (static_cast<unsigned char>(t.back()) & 0xc0) == 0x80) t.pop_back();   // (whole characters)
    while (!t.empty() && t.back() == ' ') t.pop_back();
    if (Width(t + "\xe2\x80\xa6", size, w) <= width) return t + "\xe2\x80\xa6";
  }
  return "";
}

void Pill(SDL_Renderer* ren, float x, float y, float w, float h, Col c, float a) {
  if (!ren) return;
  Use(ren);
  if (!g_disc) {
    const int n = 128;
    if (SDL_Surface* s = SDL_CreateSurface(n, n, SDL_PIXELFORMAT_RGBA32)) {
      for (int yy = 0; yy < n; ++yy) {
        uint8_t* row = static_cast<uint8_t*>(s->pixels) + yy * s->pitch;
        for (int xx = 0; xx < n; ++xx) {
          const float d = std::hypot(xx + 0.5f - n / 2.f, yy + 0.5f - n / 2.f);
          row[xx * 4] = row[xx * 4 + 1] = row[xx * 4 + 2] = 255;
          row[xx * 4 + 3] = uint8_t(std::clamp((n / 2.f - d) * 1.f + 0.5f, 0.f, 1.f) * 255);
        }
      }
      g_disc = SDL_CreateTextureFromSurface(ren, s);
      if (g_disc) SDL_SetTextureBlendMode(g_disc, SDL_BLENDMODE_BLEND), SDL_SetTextureScaleMode(g_disc, SDL_SCALEMODE_LINEAR);
      SDL_DestroySurface(s);
    }
  }
  x = std::round(x), y = std::round(y), w = std::round(w), h = std::round(h);
  w = std::max(w, h);
  if (g_disc) {
    SDL_SetTextureColorModFloat(g_disc, c.r, c.g, c.b);
    SDL_SetTextureAlphaModFloat(g_disc, a);
    const SDL_FRect l_src{0, 0, 64, 128}, r_src{64, 0, 64, 128};
    const SDL_FRect l_dst{x, y, h / 2, h}, r_dst{x + w - h / 2, y, h / 2, h};
    SDL_RenderTexture(ren, g_disc, &l_src, &l_dst);
    SDL_RenderTexture(ren, g_disc, &r_src, &r_dst);
  }
  if (w > h) {
    SDL_SetRenderDrawBlendMode(ren, SDL_BLENDMODE_BLEND);
    SDL_SetRenderDrawColorFloat(ren, c.r, c.g, c.b, a);
    const SDL_FRect mid{x + h / 2, y, w - h, h};
    SDL_RenderFillRect(ren, &mid);
  }
}

float RichWidth(const std::string& s, float size, Weight w) {
  float x = 0;
  for (const Piece& p : Pieces(s)) x += p.pill ? PillWidth(p.text, size) : Width(p.text, size, w);
  return x;
}

float Rich(SDL_Renderer* ren, const std::string& s, float x, float y, float size, Col ink, Col paper, float a, int align,
           Weight w) {
  const float total = RichWidth(s, size, w);
  float pen = align < 0 ? x : x - total * (align == 0 ? 0.5f : 1.f);
  const float ph = std::round(size * 1.15f), py = std::round(y + (size - ph) / 2 + size * 0.04f);
  for (const Piece& p : Pieces(s)) {
    if (p.pill) {
      const float pw = PillWidth(p.text, size);
      Pill(ren, pen, py, pw, ph, ink, a);
      const float ts = size * 0.7f;
      Text(ren, p.text, pen + pw / 2, py + (ph - Px(ts)) / 2, ts, paper, a, 0, Bold);
      pen += pw;
    } else {
      Text(ren, p.text, pen, y, size, ink, a, -1, w);
      pen += Width(p.text, size, w);
    }
  }
  return total;
}

std::string Titled(const std::string& s) {
  bool any_lower = false;
  for (char c : s) any_lower |= std::islower(static_cast<unsigned char>(c)) != 0;
  static const char* const keep[] = {"II", "III", "IV", "VI", "VLM", "ST", "STE", "TT", "PC", "PS", "VR", "ZX", "DX", "HD",
                                     "CD", "USA", "UK", "LB", "RB", "LT", "RT", "OK", "NTSC", "PAL", "CRT", "IPA", "DK2"};
  static const std::pair<const char*, const char*> special[] = {
      {"TXK", "TxK"}, {"IOS", "iOS"}, {"GITHUB", "GitHub"}, {"LLAMASOFT:", "Llamasoft:"}, {"VIC-20", "VIC-20"},
      {"C64", "C64"}, {"C16", "C16"}, {"PLUS/4", "Plus/4"}, {"8-BIT", "8-bit"}, {"MACOS", "macOS"}, {"VLM-2", "VLM-2"},
      {"GRIDRUNNER++", "Gridrunner++"}, {"OPENXR", "OpenXR"}, {"STEAMVR", "SteamVR"}, {"PSVR2", "PSVR2"}};
  static const char* const small[] = {"OF", "THE", "AND", "A", "AN", "IN", "ON", "TO", "FOR", "AT", "BY", "OR", "WITH", "FROM"};
  if (any_lower) return s;
  std::string out;
  bool first = true;
  for (size_t i = 0; i < s.size();) {
    if (s[i] == ' ') { out += s[i++]; continue; }
    size_t j = s.find(' ', i);
    if (j == std::string::npos) j = s.size();
    const std::string word = s.substr(i, j - i);
    std::string core = word;   // without trailing punctuation
    std::string tail;
    while (!core.empty() && std::strchr(",.;:!?)", core.back())) tail.insert(tail.begin(), core.back()), core.pop_back();
    std::string done;
    bool digit = false, letters = false;
    for (char c : core) digit |= std::isdigit(static_cast<unsigned char>(c)) != 0, letters |= std::isalpha(static_cast<unsigned char>(c)) != 0;
    for (const auto& [from, to] : special)
      if (word == from || core == from) done = std::string(to) + (core == from ? tail : "");
    if (done.empty())
      for (const char* k : keep)
        if (core == k) done = word;
    if (done.empty() && digit && core.size() <= 6) done = word;   // T2K, 3D, 2112, C64 ...
    if (done.empty() && !letters) done = word;
    if (done.empty()) {
      bool is_small = false;
      for (const char* k : small) is_small |= core == k;
      done = word;
      for (size_t k = 0; k < done.size(); ++k) {
        const bool start = k == 0 || done[k - 1] == '-' || done[k - 1] == '/' || done[k - 1] == '(' || done[k - 1] == '\'' ||
                           done[k - 1] == '.';
        const bool cap = start && !(k > 0 && done[k - 1] == '\'') && !(is_small && !first && k == 0);
        if (!cap) done[k] = char(std::tolower(static_cast<unsigned char>(done[k])));
      }
    }
    out += done;
    first = false;
    i = j;
  }
  return out;
}

void SetSay(std::string (*say)(const std::string&)) { g_say = say; }

void Shutdown() {
  Drop();
  g_for = nullptr;
}

}  // namespace sans
