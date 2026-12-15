// volume.cpp - see volume.h.
#include "volume.h"

#include <cmath>
#include <cstdlib>
#include <cstdio>
#include <cstring>
#include <fstream>
#include <string>
#include <vector>

#include "settings.h"

namespace volume {
namespace {

// Each game's loudness in play (ITU BS.1770 integrated, LUFS: tools/loudness.py over headless --wav recordings of about
// a minute of play with the music on, logs/loud/, 2026-11-18). The gain brings it to kTarget (at most kMaxGainDb).
// Measured spread: TxK -11.0, T81 -19.2, T3K -21.5, T2K -27.6 (16.6 dB). -16 is near the modern games (TxK; Space
// Giraffe and Tempest 4000 can't be changed on the Deck), so the old ones are raised more than TxK is lowered.
constexpr float k8Bit = -23.f;   // the 8-bit versions' level (LUFS; below)
// (Now -20.44: T2K x2.28, T3K x1.14, T81 x0.87, TxK x0.34.)
struct Measured {
  const char* game;
  float lufs;
  float target = 0;   // its own level (LUFS), else 0: kTarget
};
const Measured kMeasured[] = {
    {"t2k", -27.59f},   // frames 2200-6600 (level 1 onwards), peak -12.0 dBFS
    {"t3k", -21.54f},   // fields 3000-7000, peak -7.5
    {"t81", -19.18f},   // frames 720-5400 (MAME, from the first credit), peak -8.0
    {"txk", -10.96f},   // frames 2800-5400 (level 1), peak 0.0
    {"sgr", -17.7f},    // Super Gridrunner: Llamasoft on the Atari's measurement of its play (gated, BS.1770)
    {"sgr_amiga", -8.36f},   // the Amiga's (2026-12-03): 61 s of play, fire held (its square-wave drone), peak -0.2
    // The 8-bit versions (retro8, by version id; 2026-12-02, owner: "normalise the volume across the 8bit games and
    // reduce the volume generally"): 90 s of busy play each (tools/busy_input.py 300 6000 11, frames 600-6000), all
    // brought to k8Bit - then our quietest one's level, so none of those was raised (the VIC-20 ones come down ~10 dB;
    // only the hidden emulated Atari goes up). Spread as made: 10.3 dB. (--wav records before the gain.) Of the rest
    // (below) a few are quieter and come up: Hover Bovver A8 +7.9 dB, Superdeflex +0.3 (Fuse's: +4.6), AMC A8 +0.7.
    {"gridrunner_c64_native", -15.49f, k8Bit},   // peak -5.1
    {"gridrunner_c64", -15.25f, k8Bit},
    {"gridrunner_vic20_native", -12.69f, k8Bit},   // peak -4.6
    {"gridrunner_vic20_cart", -13.00f, k8Bit},
    {"gridrunner_a8_native", -23.01f, k8Bit},   // peak -12.0 (ours: 4 dB over atari800's)
    {"gridrunner_a8", -27.02f, k8Bit},
    {"matrix_c64_native", -22.80f, k8Bit},
    {"matrix_c64", -22.97f, k8Bit},
    {"matrix_vic20_native", -13.53f, k8Bit},
    {"matrix_vic20", -13.63f, k8Bit},
    {"matrix_c16_native", -22.92f, k8Bit},
    {"matrix_c16", -22.92f, k8Bit},   // (not measured: as the native)
    {"voidrunner_c16_native", -21.08f, k8Bit},
    {"voidrunner_c16", -21.60f, k8Bit},
    {"voidrunner_c64_native", -14.96f, k8Bit},   // peak -3.0
    {"voidrunner_c64", -15.60f, k8Bit},
    // The rest (2026-12-15, master volume for every game): tools/loudness_8bit.py, 100 s of busy random play each (A
    // every 4 s too: the BASIC games' start), frames 600-6000. 3D Labyrinth has no sound (left out: x1).
    {"andes_attack_vic20", -13.65f, k8Bit},   // peak -5.0
    {"andes_attack_vic20_native", -13.94f, k8Bit},   // peak -4.7
    {"abductor_vic20", -12.18f, k8Bit},   // peak -4.7
    {"abductor_vic20_native", -12.27f, k8Bit},   // peak -4.7
    {"traxx_vic20", -16.94f, k8Bit},   // peak -4.7
    {"traxx_vic20_native", -17.31f, k8Bit},   // peak -6.2
    {"rox_iii_vic20", -18.38f, k8Bit},   // peak -4.8
    {"rox_iii_vic20_native", -18.62f, k8Bit},   // peak -4.7
    {"laser_zone_vic20", -14.47f, k8Bit},   // peak -4.7
    {"laser_zone_vic20_native", -13.90f, k8Bit},   // peak -4.8
    {"laser_zone_c64", -22.46f, k8Bit},   // peak -9.7
    {"laser_zone_c64_native", -22.62f, k8Bit},   // peak -9.5
    {"amc_c64", -18.97f, k8Bit},   // peak -8.3
    {"amc_c64_native", -18.78f, k8Bit},   // peak -7.7
    {"amc_a8", -27.13f, k8Bit},   // peak -7.3
    {"amc_a8_native", -23.66f, k8Bit},   // peak -11.8
    {"hellgate_vic20", -14.69f, k8Bit},   // peak -3.9
    {"hellgate_vic20_native", -14.44f, k8Bit},   // peak -4.3
    {"hellgate_c64", -19.45f, k8Bit},   // peak -4.9
    {"hellgate_c64_native", -19.09f, k8Bit},   // peak -4.8
    {"hover_bovver_c64", -21.09f, k8Bit},   // peak -7.8
    {"hover_bovver_c64_native", -17.99f, k8Bit},   // peak -6.2
    {"hover_bovver_a8", -34.92f, k8Bit},   // peak -21.5
    {"hover_bovver_a8_native", -30.88f, k8Bit},   // peak -21.7
    {"rmc_c64", -20.55f, k8Bit},   // peak -6.1
    {"rmc_c64_native", -20.41f, k8Bit},   // peak -6.3
    {"romc_c64", -17.49f, k8Bit},   // peak -5.0
    {"romc_c64_native", -20.12f, k8Bit},   // peak -5.3
    {"ancipital_c64", -18.63f, k8Bit},   // peak -6.0
    {"ancipital_c64_native", -19.08f, k8Bit},   // peak -5.2
    {"sheep_in_space_c64", -18.73f, k8Bit},   // peak -2.3
    {"sheep_in_space_c64_native", -18.88f, k8Bit},   // peak -2.6
    {"metagalactic_llamas_c64", -18.74f, k8Bit},   // peak -6.2
    {"metagalactic_llamas_c64_native", -18.49f, k8Bit},   // peak -6.4
    {"metagalactic_llamas_vic20", -14.00f, k8Bit},   // peak -5.7
    {"metagalactic_llamas_vic20_native", -13.89f, k8Bit},   // peak -5.4
    {"mama_llama_c64", -19.08f, k8Bit},   // peak -4.9
    {"mama_llama_c64_native", -18.98f, k8Bit},   // peak -8.6
    {"batalyx_c64", -20.02f, k8Bit},   // (not measured - random play stays on its quiet title: as the native)
    {"batalyx_c64_native", -20.02f, k8Bit},   // peak -7.5 (LB at 400: into AMC II)
    {"iridis_alpha_c64", -17.33f, k8Bit},   // peak -6.5
    {"iridis_alpha_c64_native", -16.56f, k8Bit},   // peak -6.4
    {"syncro_c64", -16.22f, k8Bit},   // peak -7.4
    {"syncro_c64_native", -16.09f, k8Bit},   // peak -7.3
    {"syncro_ii_c64", -13.88f, k8Bit},   // peak -6.5
    {"syncro_ii_c64_native", -13.92f, k8Bit},   // peak -6.5
    {"torus_c64", -13.76f, k8Bit},   // peak -6.5
    {"torus_c64_native", -13.64f, k8Bit},   // peak -6.6
    {"torus_two_c64", -13.83f, k8Bit},   // peak -6.9
    {"torus_two_c64_native", -13.73f, k8Bit},   // peak -6.8
    {"deflex_v_vic20", -20.40f, k8Bit},   // peak -3.4
    {"deflex_v_vic20_native", -22.47f, k8Bit},   // peak -3.4
    {"ratman_vic20", -19.36f, k8Bit},   // peak -7.5
    {"ratman_vic20_native", -19.11f, k8Bit},   // peak -8.5
    {"blitzkrieg_vic20", -15.22f, k8Bit},   // peak -7.0
    {"blitzkrieg_vic20_native", -15.22f, k8Bit},   // peak -5.2
    {"super_deflex_zx", -27.57f, k8Bit},   // peak -9.1
    {"super_deflex_zx_native", -23.27f, k8Bit},   // peak -8.7
    {"headbangers_heaven_zx", -17.63f, k8Bit},   // peak -9.1
    {"headbangers_heaven_zx_native", -16.48f, k8Bit},   // peak -8.7
    {"defenda_vic20", -13.35f, k8Bit},   // peak -5.0
    {"defenda_vic20_native", -13.73f, k8Bit},   // peak -4.7
    {"rox_64_c64", -18.13f, k8Bit},   // peak -4.6
    {"rox_64_c64_native", -21.72f, k8Bit},   // peak -4.2
};
// The owner found -16 a little hot and chose 60% master as normal (2026-11-18): -16 + 20 log10(0.6) = -20.44, so
// master 100% is that level now and the master volume goes up to 150% from there.
constexpr float kTarget = -20.44f;   // LUFS
constexpr float kMaxGainDb = 14.f;

float g_master = 1.f;
bool g_even = true;
float g_game = 1.f;
float g_last = -1.f;   // the gain the last buffer ended at (-1: none yet)
std::vector<int16_t> g_buf;

std::string Trim(const std::string& s) {
  const size_t a = s.find_first_not_of(" \t\r\n"), b = s.find_last_not_of(" \t\r\n");
  return a == std::string::npos ? "" : s.substr(a, b - a + 1);
}

// Soft limiter: straight up to the knee, then a tanh curve that approaches full scale (never reaches it).
inline float Limit(float y) {
  constexpr float kKnee = 0.708f;   // -3 dBFS
  const float a = std::fabs(y);
  if (a <= kKnee) return y;
  const float over = kKnee + (1.f - kKnee) * std::tanh((a - kKnee) / (1.f - kKnee));
  return y < 0 ? -over : over;
}

}  // namespace

float Normalise(const char* game) {
  for (const Measured& m : kMeasured)
    if (std::strcmp(m.game, game) == 0)
      return std::pow(10.f, std::fmin((m.target != 0 ? m.target : kTarget) - m.lufs, kMaxGainDb) / 20.f);
  return 1.f;
}

void Init(const std::filesystem::path& udir, const char* game) {
  // the launcher's settings file (key = value, '#' comments), read directly: settings:: holds this game's own file
  std::ifstream f(udir / "launcher_settings.txt");
  std::string line;
  while (std::getline(f, line)) {
    if (const size_t h = line.find('#'); h != std::string::npos) line.resize(h);
    const size_t eq = line.find('=');
    if (eq == std::string::npos) continue;
    const std::string key = Trim(line.substr(0, eq)), val = Trim(line.substr(eq + 1));
    if (key == "master_volume") g_master = std::fmax(0.f, std::fmin(1.5f, std::strtof(val.c_str(), nullptr)));
    if (key == "even_loudness") g_even = std::atoi(val.c_str()) != 0;
  }
  g_game = Normalise(game);
  g_last = -1.f;
  std::fprintf(stderr, "volume: %s master %.2f, loudness %s (x%.3f), own %.2f -> gain %.3f\n", game, g_master,
               g_even ? "evened" : "as made", g_game, settings::Num("volume", 1.0), Gain());
}

float Gain() {
  return g_master * (g_even ? g_game : 1.f) * float(std::fmax(0.0, settings::Num("volume", 1.0)));
}

void Put(SDL_AudioStream* s, const int16_t* d, size_t n) {
  if (!s || n == 0) return;
  const float g1 = Gain(), g0 = g_last < 0 ? g1 : g_last;
  g_last = g1;
  if (g0 == 1.f && g1 == 1.f) {   // as made: untouched
    SDL_PutAudioStreamData(s, d, int(n * sizeof(int16_t)));
    return;
  }
  g_buf.resize(n);
  const float step = (g1 - g0) / float(n);
  for (size_t i = 0; i < n; ++i) {
    const float y = Limit(float(d[i]) / 32768.f * (g0 + step * float(i)));
    g_buf[i] = int16_t(std::lrintf(y * 32767.f));
  }
  SDL_PutAudioStreamData(s, g_buf.data(), int(n * sizeof(int16_t)));
}

}  // namespace volume
