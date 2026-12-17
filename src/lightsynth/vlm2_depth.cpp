// THE MUSEUM (this repo's addition 2026-12-17 - keep it through a sync): VLM-2's slices for the museum's sky in
// depth. vlm2_depth.h says what and why.
#include "vlm2_depth.h"

#include <algorithm>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <memory>
#include <type_traits>
#include <variant>

namespace vlm2_depth {
namespace {

constexpr int kW = 384, kH = 288;                   // the marks' canvas: the N501's view, 4:3
constexpr double kDx = kW / 176.0, kDy = kH / 120.0; // canvas pixels a view pixel
constexpr double kViewArea = 176.0 * 120.0;

// An affine map of the canvas: new = L old + t.
struct Aff {
  double l[4] = {1, 0, 0, 1};   // l00 l01 l10 l11
  double t[2] = {0, 0};
};
Aff Then(const Aff& a, const Aff& b) {   // b after a
  Aff r;
  r.l[0] = b.l[0] * a.l[0] + b.l[1] * a.l[2];
  r.l[1] = b.l[0] * a.l[1] + b.l[1] * a.l[3];
  r.l[2] = b.l[2] * a.l[0] + b.l[3] * a.l[2];
  r.l[3] = b.l[2] * a.l[1] + b.l[3] * a.l[3];
  r.t[0] = b.l[0] * a.t[0] + b.l[1] * a.t[1] + b.t[0];
  r.t[1] = b.l[2] * a.t[0] + b.l[3] * a.t[1] + b.t[1];
  return r;
}
bool Inverse(const Aff& a, Aff& r) {
  const double det = a.l[0] * a.l[3] - a.l[1] * a.l[2];
  if (std::fabs(det) < 1e-12) return false;
  r.l[0] = a.l[3] / det, r.l[1] = -a.l[1] / det, r.l[2] = -a.l[2] / det, r.l[3] = a.l[0] / det;
  r.t[0] = -(r.l[0] * a.t[0] + r.l[1] * a.t[1]);
  r.t[1] = -(r.l[2] * a.t[0] + r.l[3] * a.t[1]);
  return true;
}

// A third of the way: L's cube root (its turn's third times its stretch's cube root - polar parts) about L's fixed
// point; a move without a fixed point (no zoom, no turn) a third of the move.
Aff Third(const Aff& a) {
  Aff m;
  const double det = a.l[0] * a.l[3] - a.l[1] * a.l[2];
  if (det <= 1e-12) return a;   // (a flip or a squash: all at once - the caller sends the rest as nothing)
  const double th = std::atan2(a.l[2] - a.l[1], a.l[0] + a.l[3]);
  const double c = std::cos(th), s = std::sin(th);
  // S = R^T L (symmetric when L is turn and stretch)
  const double s00 = c * a.l[0] + s * a.l[2], s01 = c * a.l[1] + s * a.l[3];
  const double s10 = -s * a.l[0] + c * a.l[2], s11 = -s * a.l[1] + c * a.l[3];
  const double sym = (s01 + s10) / 2;
  // S's eigen: S = Q diag(e1, e2) Q^T
  const double tr = s00 + s11, dd = std::sqrt(std::max(0.0, (s00 - s11) * (s00 - s11) / 4 + sym * sym));
  const double e1 = std::max(1e-9, tr / 2 + dd), e2 = std::max(1e-9, tr / 2 - dd);
  const double phi = 0.5 * std::atan2(2 * sym, s00 - s11);
  const double qc = std::cos(phi), qs = std::sin(phi);
  const double r1 = std::cbrt(e1), r2 = std::cbrt(e2);
  const double t00 = qc * qc * r1 + qs * qs * r2, t11 = qs * qs * r1 + qc * qc * r2, t01 = qc * qs * (r1 - r2);
  const double c3 = std::cos(th / 3), s3 = std::sin(th / 3);
  m.l[0] = c3 * t00 - s3 * t01, m.l[1] = c3 * t01 - s3 * t11;
  m.l[2] = s3 * t00 + c3 * t01, m.l[3] = s3 * t01 + c3 * t11;
  // the fixed point p = (I - L)^-1 t; the third: p + M (x - p)
  const double i00 = 1 - a.l[0], i01 = -a.l[1], i10 = -a.l[2], i11 = 1 - a.l[3];
  const double idet = i00 * i11 - i01 * i10;
  if (std::fabs(idet) > 1e-6) {
    const double px = (i11 * a.t[0] - i01 * a.t[1]) / idet, py = (-i10 * a.t[0] + i00 * a.t[1]) / idet;
    m.t[0] = px - (m.l[0] * px + m.l[1] * py);
    m.t[1] = py - (m.l[2] * px + m.l[3] * py);
  } else {
    m.t[0] = a.t[0] / 3, m.t[1] = a.t[1] / 3;
  }
  return m;
}

struct Part {
  Aff map;
  float gain = 1;
  uint8_t flags = 0;   // 1 a move, 2 a clear, 8 no slice
};

std::unique_ptr<vlm2::HdRenderer> g_marks;
std::vector<uint8_t> g_blob, g_rgba, g_slice;
Part g_parts[3];
int g_next = 3;              // the part due this field (3: none - before the first frame)
uint32_t g_frame = 0;
int g_effect = 0;
bool g_log = false;

double Area(const vlm2::HdArea& a) { return std::max(0.0, double(a.x1 - a.x0)) * std::max(0.0, double(a.y1 - a.y0)); }

template <typename T>
void Put(size_t at, T v) { std::memcpy(&g_blob[at], &v, sizeof v); }

// One packet: the header (vlm_depth.h's layout), and the slice's pixels when it has them.
void Send(const Part& p, bool slice) {
  if (g_blob.size() > (size_t(8) << 20)) g_blob.clear();   // (nobody is taking them)
  const size_t at = g_blob.size();
  const size_t bytes = slice ? size_t(kW) * kH * 4 : 0;
  g_blob.resize(at + 64 + bytes, 0);
  std::memcpy(&g_blob[at], "VLMD", 4);
  Put(at + 4, g_frame);
  Put(at + 8, uint16_t(slice ? kW : 0)), Put(at + 10, uint16_t(slice ? kH : 0));
  g_blob[at + 17] = uint8_t(p.flags | (slice ? 0 : 8));
  for (int i = 0; i < 4; ++i) Put(at + 20 + 4 * i, float(p.map.l[i]));
  Put(at + 36, float(p.map.t[0])), Put(at + 40, float(p.map.t[1]));
  Put(at + 44, int16_t(0)), Put(at + 46, int16_t(0)), Put(at + 48, int16_t(kW)), Put(at + 50, int16_t(kH));
  g_blob[at + 53] = uint8_t(g_effect);
  g_blob[at + 54] = 1;   // (VLM-2)
  Put(at + 60, p.gain);
  if (slice) {
    uint32_t written = 0;
    for (size_t i = 0; i < size_t(kW) * kH; ++i) written += g_slice[i * 4 + 3] != 0;
    Put(at + 56, written);
    std::memcpy(&g_blob[at + 64], g_slice.data(), bytes);
  }
}

// A new frame: its move in three parts, its paint drawn.
void Frame(const vlm2::HdList& list) {
  using namespace vlm2;
  // the main move: the biggest area that moves the last picture
  int main_at = -1;
  double best = 0;
  for (size_t i = 0; i < list.cmds.size(); ++i) {
    const HdCmd& c = list.cmds[i];
    double a = 0;
    if (auto f = std::get_if<HdFeedback>(&c)) a = Area(f->area);
    else if (auto w = std::get_if<HdWarp>(&c)) a = Area(w->area);
    else if (auto k = std::get_if<HdCopy>(&c)) a = Area(k->area);
    else continue;
    if (a > best) best = a, main_at = int(i);
  }
  Part whole;
  if (main_at < 0) {
    whole.flags = 2;   // (nothing of the last picture carried on: a fresh one)
  } else {
    whole.flags = 1;
    const HdCmd& c = list.cmds[size_t(main_at)];
    if (auto f = std::get_if<HdFeedback>(&c)) {
      // old (view) = u + A (new - o), A's columns (dux, dvx) and (duy, dvy); the canvas c = D (view + 0.5), so in it
      // old = D (u + .5) + B (new - D (o + .5)), B = D A D^-1, and new = B^-1 (old - D (u + .5)) + D (o + .5)
      Aff b;
      b.l[0] = f->dux, b.l[1] = f->duy * kDx / kDy, b.l[2] = f->dvx * kDy / kDx, b.l[3] = f->dvy;
      Aff inv;
      if (!Inverse(b, inv)) {
        whole.flags = 2;
      } else {
        const double ux = kDx * (f->u0 + 0.5), uy = kDy * (f->v0 + 0.5);
        whole.map.l[0] = inv.l[0], whole.map.l[1] = inv.l[1], whole.map.l[2] = inv.l[2], whole.map.l[3] = inv.l[3];
        whole.map.t[0] = kDx * (f->ox + 0.5) - (inv.l[0] * ux + inv.l[1] * uy);
        whole.map.t[1] = kDy * (f->oy + 0.5) - (inv.l[2] * ux + inv.l[3] * uy);
        whole.gain = std::fabs(f->decay);
      }
    } else if (auto w = std::get_if<HdWarp>(&c)) {
      whole.gain = 1 - w->k;   // (the sine warp: no affine move - it stays where it is, fading)
    } else if (auto k = std::get_if<HdCopy>(&c)) {
      whole.map.t[0] = -kDx * k->dx, whole.map.t[1] = -kDy * k->dy;   // (new = old - d: the picture at (x + d))
      whole.gain = k->k;
    }
  }
  // a fill over (nearly) all the view after the move covers what was: a fresh picture
  for (size_t i = size_t(main_at + 1); i < list.cmds.size(); ++i)
    if (auto f = std::get_if<HdFill>(&list.cmds[i]); f && Area(f->area) > 0.9 * kViewArea) whole.flags = 2;
  // the three parts
  if (whole.flags & 2) {
    g_parts[0] = g_parts[1] = Part{};   // (nothing moves before; the third clears)
    g_parts[2] = whole;
  } else {
    const Aff m = Third(whole.map);
    const bool all_at_once = (m.l[0] == whole.map.l[0] && m.l[1] == whole.map.l[1] && m.l[2] == whole.map.l[2] &&
                              m.l[3] == whole.map.l[3] && m.t[0] == whole.map.t[0] && m.t[1] == whole.map.t[1]);
    const float g3 = whole.gain > 0 ? std::cbrt(whole.gain) : 0.0f;
    if (all_at_once) {
      g_parts[0] = whole;
      g_parts[1] = g_parts[2] = Part{};
      g_parts[1].flags = g_parts[2].flags = 1;
    } else {
      g_parts[0].map = g_parts[1].map = m;
      g_parts[0].gain = g_parts[1].gain = g3;
      g_parts[0].flags = g_parts[1].flags = 1;
      // the rest exactly: whole after the inverse of the two thirds
      Aff two = Then(m, m), back;
      g_parts[2].map = Inverse(two, back) ? Then(back, whole.map) : Aff{};
      g_parts[2].gain = g3 > 0 ? whole.gain / (g3 * g3) : 0.0f;
      g_parts[2].flags = 1;
    }
  }
  // the paint alone, on black (what the move took does not belong to this frame)
  if (!g_marks) {
    g_marks = std::make_unique<HdRenderer>();
    g_marks->Configure(kW, kH, 4.0 / 3.0);
    g_marks->SetDiffuse(false);
    g_rgba.resize(size_t(kW) * kH * 4);
    g_slice.resize(size_t(kW) * kH * 4);
  }
  HdList paint;
  paint.textures = list.textures;
  paint.tables = list.tables;
  paint.cmds.push_back(HdFill{HdArea{-0.5f, -0.5f, 175.5f, 119.5f, 15}, HdLoad(0x10808000u)});
  int painted = 0;
  for (size_t i = 0; i < list.cmds.size(); ++i) {
    const HdCmd& c = list.cmds[i];
    if (std::holds_alternative<HdFeedback>(c) || std::holds_alternative<HdWarp>(c) || std::holds_alternative<HdCopy>(c))
      continue;
    if (auto f = std::get_if<HdFill>(&c); f && int(i) < main_at && Area(f->area) > 0.9 * kViewArea) continue;   // (under the move)
    paint.cmds.push_back(c);
    ++painted;
  }
  g_marks->Render(paint);
  g_marks->Rgba(g_rgba.data(), kW * 4);
  for (size_t i = 0; i < size_t(kW) * kH; ++i) {
    const uint8_t* s = &g_rgba[i * 4];
    uint8_t* o = &g_slice[i * 4];
    const int m = std::max({s[0], s[1], s[2]});
    if (m < 6) {
      o[0] = o[1] = o[2] = o[3] = 0;
      continue;
    }
    // as the VLM's: the colour at full intensity, and the intensity
    o[0] = uint8_t(s[0] * 255 / m), o[1] = uint8_t(s[1] * 255 / m), o[2] = uint8_t(s[2] * 255 / m), o[3] = uint8_t(m);
  }
  if (g_log) {
    const Aff& w = whole.map;
    std::fprintf(stderr, "depth2 f%u fx %d flags %u scale %.4f turn %.2f move %.1f %.1f gain %.3f paint %d of %zu\n", g_frame,
                 g_effect, whole.flags, std::sqrt(std::fabs(w.l[0] * w.l[3] - w.l[1] * w.l[2])),
                 std::atan2(w.l[2], w.l[0]) * 57.29578, w.t[0], w.t[1], whole.gain, painted, list.cmds.size());
  }
}

}  // namespace

void Field(const vlm2::HdList* frame, int effect) {
  static const bool log = std::getenv("VLM_DEPTHLOG") != nullptr;
  g_log = log;
  g_effect = effect;
  if (frame) {
    Frame(*frame);
    g_next = 0;
  }
  if (g_next >= 3) return;
  const bool slice = g_next == 2;
  Send(g_parts[g_next], slice);
  if (slice) ++g_frame;
  ++g_next;
}

const std::vector<uint8_t>& Blob() { return g_blob; }
void Clear() { g_blob.clear(); }

}  // namespace vlm2_depth
