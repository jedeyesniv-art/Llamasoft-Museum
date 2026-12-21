// THE MUSEUM: see neon_cloud.h.
#include "neon_cloud.h"

#include <rex/logging.h>

#include <algorithm>
#include <cmath>
#include <cstdlib>
#include <cstring>
#include <map>
#include <set>
#include <string>

namespace neon_cloud {
namespace {

bool g_on = false, g_log = false;
std::vector<uint8_t> g_blob;
std::set<uint32_t> g_uploaded;   // the textures with texels of Neon's own (the rest are its layers)
constexpr uint32_t kMaxVertices = 150000;
constexpr float kPlain = 1.5625f;   // the layers' plain camera: x and y scaled by this

template <typename T>
void Put(std::vector<uint8_t>& b, T v) {
  const size_t at = b.size();
  b.resize(at + sizeof v);
  std::memcpy(&b[at], &v, sizeof v);
}

// A feedback quad: six vertices at the layer's corners (+-320 across; +-320, or +-246 on the backbuffer, down).
bool WholeScreen(const nd3d::Frame& f, const nd3d::Cmd& c) {
  if (c.b != 6) return false;
  for (uint32_t i = 0; i < 6; ++i) {
    const nd3d::Vertex& v = f.vertices[c.a + i];
    const float ax = std::fabs(v.x), ay = std::fabs(v.y);
    if (std::fabs(ax - 320) > 0.5f || (std::fabs(ay - 320) > 0.5f && std::fabs(ay - 246) > 0.5f)) return false;
  }
  return true;
}

struct Surface {
  std::vector<float> pos, uv, nums;
  std::vector<uint8_t> col;
  std::vector<float> area, lum;   // per triangle: screens covered, its brightest corner (0..1)
};

// WHAT CANNOT BE SEEN IS NOT SENT (2026-12-21: some presets lay 30 - 90 screens of faint sheets over each other, and
// the museum draws the last few frames of them). The museum fades each camera's picture out to its round rim
// (neon_cloud.gdshader: nothing at 1 from the middle): a triangle no part of which is nearer than that is left out.
constexpr float kDim = 0.02f;         // ... and one whose brightest corner is under this, as light: under 1/5000 -
constexpr float kDimShare = 0.05f;    // unless all of those together are more than this part of the frame's light
float FromMiddle(const float* x, const float* y) {   // the triangle's nearest point to the middle; 0: over it
  float best = 1e30f;
  int left = 0, right = 0;
  for (int i = 0; i < 3; ++i) {
    const int j = (i + 1) % 3;
    const float dx = x[j] - x[i], dy = y[j] - y[i], d2 = dx * dx + dy * dy;
    const float t = d2 > 0 ? std::clamp(-(x[i] * dx + y[i] * dy) / d2, 0.0f, 1.0f) : 0.0f;
    best = std::min(best, std::hypot(x[i] + dx * t, y[i] + dy * t));
    const float side = x[i] * y[j] - x[j] * y[i];
    left += side >= 0, right += side <= 0;
  }
  return left == 3 || right == 3 ? 0.0f : best;
}

// A vertex on its way: before Neon's eye (p), its texture coordinate, colour, and Neon's own clip depth (zc: under
// 0 is nearer than the camera's near plane - Neon does not draw it).
struct Corner {
  float p[3], uv[2], col[4], zc, w, nx, ny;
};
Corner Between(const Corner& a, const Corner& b, float t) {
  Corner o;
  const float* fa = a.p;
  const float* fb = b.p;
  float* fo = o.p;
  for (size_t i = 0; i < sizeof(Corner) / sizeof(float); ++i) fo[i] = fa[i] + (fb[i] - fa[i]) * t;
  return o;
}

}  // namespace

void Enable(bool on, bool log) { g_on = on || log, g_log = log; }
std::vector<uint8_t>& Blob() { return g_blob; }

void Add(const nd3d::Frame& f, int preset) {
  if (!g_on) return;
  if (g_blob.size() > (size_t(64) << 20)) g_blob.clear();   // (nobody is taking them)
  const size_t head = g_blob.size();
  g_blob.resize(head + 32, 0);
  std::memcpy(&g_blob[head], "NEOC", 4);
  std::memcpy(&g_blob[head + 4], &f.number, 4);
  const int32_t p32 = preset;
  std::memcpy(&g_blob[head + 20], &p32, 4);

  // The textures uploaded this frame.
  uint32_t textures = 0;
  for (const nd3d::Cmd& c : f.cmds) {
    if (c.op == nd3d::Op::kDestroy) g_uploaded.erase(c.a);
    if (c.op != nd3d::Op::kUpload || c.b == 0 || c.c == 0 || c.b > 4096 || c.c > 4096) continue;
    g_uploaded.insert(c.a);
    Put(g_blob, uint32_t(c.a)), Put(g_blob, uint16_t(c.b)), Put(g_blob, uint16_t(c.c));
    const size_t n = size_t(c.b) * c.c * 4, at = g_blob.size();
    g_blob.resize(at + n);
    std::memcpy(&g_blob[at], &f.texels[c.d], n);
    ++textures;
  }

  // Each layer's own feedback: the commands up to a resolve draw one layer; a whole-screen quad of the layer's own
  // last picture says how much of it stays (the colour's alpha) and how it grows (its texture matrix: the part of
  // the old picture taken - a smaller part = the picture grows).
  struct Layer { float stays = -1, grows = 1; };
  std::vector<Layer> layer_of(f.cmds.size());
  float most = 0;
  {
    size_t first = 0;
    for (size_t i = 0; i <= f.cmds.size(); ++i) {
      if (i < f.cmds.size() && f.cmds[i].op != nd3d::Op::kResolve) continue;
      Layer l;
      if (i < f.cmds.size()) {
        const uint32_t id = f.cmds[i].a;
        for (size_t k = first; k < i; ++k) {
          const nd3d::Cmd& c = f.cmds[k];
          if (c.op != nd3d::Op::kDraw || !WholeScreen(f, c)) continue;
          const nd3d::DrawState& s = f.states[c.c];
          if (s.texture[0] != id) continue;
          l.stays = float(f.vertices[c.a].argb >> 24) / 255.0f;
          const float sx = std::fabs(s.vs[4][0]), sy = std::fabs(s.vs[5][1]);
          if (sx > 0.01f && sy > 0.01f) l.grows = std::clamp(1.0f / std::sqrt(sx * sy), 0.5f, 2.0f);
        }
      }
      most = std::max(most, l.stays);
      for (size_t k = first; k < std::min(i + 1, f.cmds.size()); ++k) layer_of[k] = l;
      first = i + 1;
    }
  }

  // The geometry, by texture and kind.
  std::map<uint64_t, Surface> surfaces;
  uint32_t total = 0, draws = 0, deep = 0, quads = 0, cut = 0;
  float light[2] = {0, 0};   // how much light the frame is: screens covered x brightness; [1] = the layer sheets'
  float dim_light = 0, cover = 0;
  uint32_t outside = 0, dimmed = 0;
  std::map<int, uint32_t> by_shader;
  for (size_t i = 0; i < f.cmds.size(); ++i) {
    const nd3d::Cmd& c = f.cmds[i];
    if (c.op != nd3d::Op::kDraw) continue;
    if (WholeScreen(f, c)) { ++quads; continue; }
    if (total + c.b > kMaxVertices) continue;
    const nd3d::DrawState& s = f.states[c.c];
    {   // (a test: NEON_CLOUD_SKIP=<pixel shader> leaves those draws out)
      static const char* skip = std::getenv("NEON_CLOUD_SKIP");
      if (skip && std::atoi(skip) == int(s.pixel_shader)) continue;
    }
    const float* r0 = s.vs[0];
    const float* r1 = s.vs[1];
    const float* r3 = s.vs[3];
    // The camera: row 3 is the distance ahead (times the model's scale), rows 0 and 1 the same scale times the
    // camera's zoom across and down.
    const float m = std::sqrt(r3[0] * r3[0] + r3[1] * r3[1] + r3[2] * r3[2]);
    const float px = std::sqrt(r0[0] * r0[0] + r0[1] * r0[1] + r0[2] * r0[2]) / (m > 0 ? m : 1);
    const float py = std::sqrt(r1[0] * r1[0] + r1[1] * r1[1] + r1[2] * r1[2]) / (m > 0 ? m : 1);
    if (m < 1e-6f || px < 1e-6f || py < 1e-6f) continue;
    const uint32_t tex = g_uploaded.count(s.texture[0]) ? s.texture[0] : 0;
    const uint32_t mode = s.pixel_shader == 0 ? 0 : 1;
    Surface& out = surfaces[uint64_t(tex) << 8 | mode];
    Layer l = layer_of[i];
    if (l.stays < 0) l.stays = most, l.grows = 1;
    const float* r2 = s.vs[2];
    uint32_t made = 0;
    auto put = [&](const Corner& k) {
      out.pos.insert(out.pos.end(), k.p, k.p + 3);
      out.uv.insert(out.uv.end(), k.uv, k.uv + 2);
      out.nums.push_back(px / kPlain), out.nums.push_back(py / kPlain);
      out.nums.push_back(l.stays), out.nums.push_back(l.grows);
      for (float ch : k.col) out.col.push_back(uint8_t(std::clamp(ch, 0.0f, 255.0f)));
      ++made;
    };
    for (uint32_t t = 0; t + 2 < c.b; t += 3) {
      Corner in[3];
      for (int k = 0; k < 3; ++k) {
        const nd3d::Vertex& v = f.vertices[c.a + t + k];
        auto dot = [&](const float* r) { return r[0] * v.x + r[1] * v.y + r[2] * v.z + r[3]; };
        Corner& o = in[k];
        o.w = dot(r3), o.zc = dot(r2);
        o.nx = dot(r0), o.ny = dot(r1);
        o.p[0] = o.nx / px, o.p[1] = o.ny / py, o.p[2] = o.w;
        o.uv[0] = s.vs[4][0] * v.s0 + s.vs[4][1] * v.t0 + s.vs[4][3];
        o.uv[1] = s.vs[5][0] * v.s0 + s.vs[5][1] * v.t0 + s.vs[5][3];
        o.col[0] = float(v.argb >> 16 & 255), o.col[1] = float(v.argb >> 8 & 255);
        o.col[2] = float(v.argb & 255), o.col[3] = float(v.argb >> 24);
      }
      // As Neon's renderer clips (nrender.cpp: enable_depth_clip): nothing nearer than the camera's near plane -
      // unclipped, what passes right by Neon's eye stood here as a white knot at the eye - nor beyond its far one.
      if (in[0].zc > in[0].w && in[1].zc > in[1].w && in[2].zc > in[2].w) { ++cut; continue; }
      Corner poly[4];
      int n = 0;
      for (int k = 0; k < 3; ++k) {
        const Corner& a = in[k];
        const Corner& b = in[(k + 1) % 3];
        if (a.zc >= 0) poly[n++] = a;
        if ((a.zc >= 0) != (b.zc >= 0)) poly[n++] = Between(a, b, a.zc / (a.zc - b.zc));
      }
      if (n < 3) { ++cut; continue; }
      if (n != 3 || in[0].zc < 0 || in[1].zc < 0 || in[2].zc < 0) ++cut;
      for (int k = 1; k + 1 < n; ++k) {
        const Corner* tri[3] = {&poly[0], &poly[k], &poly[k + 1]};
        float x[3], y[3], lum = 0, top = 0;
        bool ahead = true;   // (by the eye the shader's own sum differs: kept)
        for (int j = 0; j < 3; ++j) {
          ahead = ahead && tri[j]->w >= 1.0f;
          x[j] = tri[j]->nx / std::max(tri[j]->w, 1e-3f), y[j] = tri[j]->ny / std::max(tri[j]->w, 1e-3f);
        }
        if (ahead && FromMiddle(x, y) >= 1.0f) { ++outside; continue; }
        for (int j = 0; j < 3; ++j) {
          put(*tri[j]);
          const float w = std::max(tri[j]->w, 1e-3f);
          x[j] = std::clamp(tri[j]->nx / w, -1.0f, 1.0f), y[j] = std::clamp(tri[j]->ny / w, -1.0f, 1.0f);
          const float* cl = tri[j]->col;
          const float a = cl[3] / 255.0f;
          top = std::max(top, mode == 0 ? std::max({cl[0], cl[1], cl[2]}) / 255.0f * a : a);
          lum += mode == 0 ? (0.3f * cl[0] + 0.59f * cl[1] + 0.11f * cl[2]) / 255.0f * a : a;
        }
        const float area = std::fabs((x[1] - x[0]) * (y[2] - y[0]) - (x[2] - x[0]) * (y[1] - y[0])) / 8.0f;
        const float lit = area * std::pow(lum / 3.0f * 0.5f, 2.2f);   // (0.5: a texture's usual level)
        light[tex ? 0 : 1] += lit;
        if (top < kDim) dim_light += lit;
        out.area.push_back(area), out.lum.push_back(top);
      }
    }
    if (g_log && f.number % 60 == 30 && made) {
      float lo[3] = {1e30f, 1e30f, 1e30f}, hi[3] = {-1e30f, -1e30f, -1e30f};
      for (size_t k = out.pos.size() - size_t(made) * 3; k < out.pos.size(); ++k)
        lo[k % 3] = std::min(lo[k % 3], out.pos[k]), hi[k % 3] = std::max(hi[k % 3], out.pos[k]);
      // (k % 3 is right only while pos holds whole vertices, which it does)
      REXLOG_INFO("cloud:   draw {} verts ps {} tex {:X}: x {:.0f}..{:.0f} y {:.0f}..{:.0f} ahead {:.0f}..{:.0f}, zoom "
                  "{:.2f} {:.2f}, r2 [{:.3g} {:.3g} {:.3g} {:.3g}]", made, s.pixel_shader, s.texture[0], lo[0], hi[0],
                  lo[1], hi[1], lo[2], hi[2], px, py, r2[0], r2[1], r2[2], r2[3]);
    }
    total += made, ++draws;
    ++by_shader[s.pixel_shader];
    if (std::fabs(r3[0]) > 1e-4f || std::fabs(r3[1]) > 1e-4f || std::fabs(px - kPlain) > 0.01f) ++deep;
  }
  uint32_t count = 0;
  const bool drop_dim = dim_light <= kDimShare * (light[0] + light[1]);
  for (auto& [key, s] : surfaces) {
    size_t kept = 0;
    for (size_t t = 0; t < s.area.size(); ++t) {
      if (drop_dim && s.lum[t] < kDim) { ++dimmed; continue; }
      cover += s.area[t];
      if (kept != t) {
        std::copy_n(&s.pos[t * 9], 9, &s.pos[kept * 9]), std::copy_n(&s.uv[t * 6], 6, &s.uv[kept * 6]);
        std::copy_n(&s.nums[t * 12], 12, &s.nums[kept * 12]), std::copy_n(&s.col[t * 12], 12, &s.col[kept * 12]);
      }
      ++kept;
    }
    s.pos.resize(kept * 9), s.uv.resize(kept * 6), s.nums.resize(kept * 12), s.col.resize(kept * 12);
    const uint32_t n = uint32_t(s.col.size() / 4);
    if (!n) continue;
    Put(g_blob, uint32_t(key >> 8)), Put(g_blob, uint32_t(key & 255)), Put(g_blob, n);
    auto bytes = [&](const void* p, size_t size) {
      const size_t at = g_blob.size();
      g_blob.resize(at + size);
      std::memcpy(&g_blob[at], p, size);
    };
    bytes(s.pos.data(), s.pos.size() * 4), bytes(s.uv.data(), s.uv.size() * 4);
    bytes(s.nums.data(), s.nums.size() * 4), bytes(s.col.data(), s.col.size());
    ++count;
  }
  std::memcpy(&g_blob[head + 8], &textures, 4);
  const uint32_t packed = (count & 0xffff) | uint32_t(std::clamp(cover * 16.0f, 0.0f, 65535.0f)) << 16;
  std::memcpy(&g_blob[head + 12], &packed, 4);
  std::memcpy(&g_blob[head + 16], &total, 4);
  std::memcpy(&g_blob[head + 24], light, 8);

  if (g_log && f.number % 60 == 30) {
    std::string shaders;
    for (auto& [n, k] : by_shader) shaders += " ps" + std::to_string(n) + "x" + std::to_string(k);
    std::string stays;
    for (size_t i = 0; i < f.cmds.size(); ++i)
      if (f.cmds[i].op == nd3d::Op::kResolve)
        stays += " " + std::to_string(int(layer_of[i].stays * 100)) + "/" + std::to_string(int(layer_of[i].grows * 100));
    REXLOG_INFO("cloud: {:.1f} screens covered; {} triangles outside the rim, {} too dim: left out", cover, outside, dimmed);
    REXLOG_INFO("cloud: preset {} frame {}: {} draws ({} with a camera of their own), {} vertices, {} surfaces, {} "
                "whole-screen quads left out, {} textures, {} triangles cut by the near / far plane, light {:.4f} + {:.4f};"
                "{}; layers stay/grow %:{}", preset, f.number, draws, deep, total, count, quads, textures, cut,
                light[0], light[1], shaders, stays);
  }
}

}  // namespace neon_cloud
