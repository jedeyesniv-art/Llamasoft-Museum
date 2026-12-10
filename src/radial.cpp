// radial.cpp - see radial.h.
#include "radial.h"

#include <algorithm>
#include <cmath>

namespace radial {
namespace {

constexpr float kPi = 3.14159265f;

// Slot i's direction: clockwise from the top.
float SlotAngle(int i, int n) { return -kPi / 2 + 2 * kPi * float(i) / float(n); }

void Disc(SDL_Renderer* ren, float cx, float cy, float r, SDL_FColor c) {
  constexpr int kSeg = 48;
  SDL_Vertex v[kSeg + 2];
  int idx[kSeg * 3];
  v[0] = {{cx, cy}, c, {0, 0}};
  for (int k = 0; k <= kSeg; ++k) {
    const float a = 2 * kPi * float(k) / kSeg;
    v[k + 1] = {{cx + r * std::cos(a), cy + r * std::sin(a)}, c, {0, 0}};
  }
  for (int k = 0; k < kSeg; ++k) idx[3 * k] = 0, idx[3 * k + 1] = k + 1, idx[3 * k + 2] = k + 2;
  SDL_RenderGeometry(ren, nullptr, v, kSeg + 2, idx, kSeg * 3);
}

void Ring(SDL_Renderer* ren, float cx, float cy, float r, float width, pixfont::Col c, float a) {
  constexpr int kSeg = 64;
  for (int k = 0; k < kSeg; ++k) {
    const float a0 = 2 * kPi * float(k) / kSeg, a1 = 2 * kPi * float(k + 1) / kSeg;
    pixfont::Glow(ren, cx + r * std::cos(a0), cy + r * std::sin(a0), cx + r * std::cos(a1), cy + r * std::sin(a1),
                  width, c, a, 3.f);
  }
}

}  // namespace

int Pick(float x, float y, int n, int keep) {
  if (n <= 0 || std::hypot(x, y) < 0.5f) return keep;
  float a = std::atan2(y, x) + kPi / 2;   // (0 = up, clockwise)
  while (a < 0) a += 2 * kPi;
  return int(std::lround(a / (2 * kPi / float(n)))) % n;
}

void Draw(SDL_Renderer* ren, int out_w, int out_h, const std::vector<std::string>& names, int hi, int current,
          pixfont::Col accent, const std::string& hint) {
  const int n = int(names.size());
  if (n == 0 || out_w <= 0 || out_h <= 0) return;
  const float H = float(out_h), W = float(out_w);
  const float r = H / 8;                       // (a quarter of the height across)
  const float cx = W * 0.5f + std::min(W * 0.17f, H * 0.32f), cy = H * 0.38f;
  const float u = std::max(1.f, std::floor(H / 270.f));   // one font pixel
  const pixfont::Col white{1, 1, 1}, dim{0.62f, 0.66f, 0.74f};
  SDL_SetRenderDrawBlendMode(ren, SDL_BLENDMODE_BLEND);
  Disc(ren, cx, cy, r * 1.08f, SDL_FColor{0.02f, 0.02f, 0.05f, 0.72f});
  Ring(ren, cx, cy, r, u * 0.45f, accent, 0.75f);
  // the pointer: from the centre to the choice
  if (hi >= 0 && hi < n) {
    const float a = SlotAngle(hi, n);
    pixfont::Glow(ren, cx, cy, cx + r * 0.86f * std::cos(a), cy + r * 0.86f * std::sin(a), u * 0.6f, white, 0.8f, 5.f);
    pixfont::Text(ren, std::to_string(hi + 1), cx, cy - u * 3.5f, u * 2, white, 1.f, 0, 1.2f);
  }
  for (int i = 0; i < n; ++i) {
    const float a = SlotAngle(i, n), ca = std::cos(a), sa = std::sin(a);
    const float nx = cx + r * ca, ny = cy + r * sa;
    const bool sel = i == hi, cur = i == current;
    const SDL_FColor node = sel ? SDL_FColor{1, 1, 1, 1} : SDL_FColor{accent.r, accent.g, accent.b, cur ? 1.f : 0.55f};
    if (cur && !sel) Disc(ren, nx, ny, u * 3.2f, SDL_FColor{accent.r, accent.g, accent.b, 0.35f});
    Disc(ren, nx, ny, sel ? u * 2.6f : u * 1.6f, node);
    if (sel) pixfont::Glow(ren, nx - u, ny, nx + u, ny, u * 2.f, accent, 0.9f, 8.f);
    // the name beside its node: left of the ring right-aligned, right of it left-aligned, top / bottom centred
    const std::string label = names[i] + (cur ? " *" : "");
    const float gap = u * 5;
    float lx = nx, ly = ny - u * 3.5f;
    int align = 0;
    if (ca > 0.3f) lx = nx + gap, align = -1;
    else if (ca < -0.3f) lx = nx - gap, align = 1;
    else ly = sa < 0 ? ny - gap - u * 7 : ny + gap;
    const pixfont::Col lc = sel ? white : cur ? accent : dim;
    pixfont::Text(ren, label, lx, ly, u, lc, sel ? 1.f : 0.85f, align, sel ? 1.f : 0.f);
  }
  if (!hint.empty()) pixfont::Text(ren, hint, cx, cy + r + u * 20, u, dim, 0.8f, 0, 0.f);
}

void Crunch(const uint32_t* px, int w, int h, int block, float dim, std::vector<uint32_t>& out) {
  out.assign(size_t(w) * h, 0);
  block = std::max(1, block);
  for (int by = 0; by < h; by += block)
    for (int bx = 0; bx < w; bx += block) {
      const int x1 = std::min(w, bx + block), y1 = std::min(h, by + block);
      uint32_t r = 0, g = 0, b = 0, k = 0;
      for (int y = by; y < y1; ++y)
        for (int x = bx; x < x1; ++x) {
          const uint32_t p = px[size_t(y) * w + x];
          r += p >> 16 & 255, g += p >> 8 & 255, b += p & 255, ++k;
        }
      const uint32_t c = uint32_t(float(r) / k * dim) << 16 | uint32_t(float(g) / k * dim) << 8 |
                         uint32_t(float(b) / k * dim);
      for (int y = by; y < y1; ++y) std::fill(&out[size_t(y) * w + bx], &out[size_t(y) * w + x1], c);
    }
}

}  // namespace radial
