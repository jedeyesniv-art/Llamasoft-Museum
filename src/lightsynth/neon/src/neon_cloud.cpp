// THE MUSEUM: see neon_cloud.h.
#include "neon_cloud.h"

#include <rex/logging.h>

#include <algorithm>
#include <cmath>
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
};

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
  uint32_t total = 0, draws = 0, deep = 0, quads = 0;
  std::map<int, uint32_t> by_shader;
  for (size_t i = 0; i < f.cmds.size(); ++i) {
    const nd3d::Cmd& c = f.cmds[i];
    if (c.op != nd3d::Op::kDraw) continue;
    if (WholeScreen(f, c)) { ++quads; continue; }
    if (total + c.b > kMaxVertices) continue;
    const nd3d::DrawState& s = f.states[c.c];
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
    for (uint32_t k = 0; k < c.b; ++k) {
      const nd3d::Vertex& v = f.vertices[c.a + k];
      auto dot = [&](const float* r) { return r[0] * v.x + r[1] * v.y + r[2] * v.z + r[3]; };
      out.pos.push_back(dot(r0) / px), out.pos.push_back(dot(r1) / py), out.pos.push_back(dot(r3));
      out.uv.push_back(s.vs[4][0] * v.s0 + s.vs[4][1] * v.t0 + s.vs[4][3]);
      out.uv.push_back(s.vs[5][0] * v.s0 + s.vs[5][1] * v.t0 + s.vs[5][3]);
      out.nums.push_back(px / kPlain), out.nums.push_back(py / kPlain);
      out.nums.push_back(l.stays), out.nums.push_back(l.grows);
      out.col.push_back(uint8_t(v.argb >> 16)), out.col.push_back(uint8_t(v.argb >> 8));
      out.col.push_back(uint8_t(v.argb)), out.col.push_back(uint8_t(v.argb >> 24));
    }
    total += c.b, ++draws;
    ++by_shader[s.pixel_shader];
    if (std::fabs(r3[0]) > 1e-4f || std::fabs(r3[1]) > 1e-4f || std::fabs(px - kPlain) > 0.01f) ++deep;
  }
  uint32_t count = 0;
  for (auto& [key, s] : surfaces) {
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
  std::memcpy(&g_blob[head + 12], &count, 4);
  std::memcpy(&g_blob[head + 16], &total, 4);

  if (g_log && f.number % 60 == 30) {
    std::string shaders;
    for (auto& [n, k] : by_shader) shaders += " ps" + std::to_string(n) + "x" + std::to_string(k);
    std::string stays;
    for (size_t i = 0; i < f.cmds.size(); ++i)
      if (f.cmds[i].op == nd3d::Op::kResolve)
        stays += " " + std::to_string(int(layer_of[i].stays * 100)) + "/" + std::to_string(int(layer_of[i].grows * 100));
    REXLOG_INFO("cloud: preset {} frame {}: {} draws ({} with a camera of their own), {} vertices, {} surfaces, {} "
                "whole-screen quads left out, {} textures;{}; layers stay/grow %:{}", preset, f.number, draws, deep,
                total, count, quads, textures, shaders, stays);
  }
}

}  // namespace neon_cloud
