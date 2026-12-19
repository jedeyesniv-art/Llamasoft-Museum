// musicbox_listen.cpp - the music box's ears (musicbox --listen): the PC's own sound - whatever any program is
// playing - as two levels on stdout, a line for each sixtieth of a second heard (ten a second in silence):
// "L <bass> <level>" (bass: the RMS under ~140 Hz; level: the whole signal's RMS; 0 .. 1). For a light show that
// follows the PC's sound when the museum's own music is off (src/museum/music.gd). Ends when stdout closes (the
// museum gone).
// Windows: WASAPI loopback through miniaudio (as the lightsynths listen: src/lightsynth/music.cpp). Elsewhere: not
// yet - it says so and ends.
#include <cmath>
#include <cstdio>

#ifdef _WIN32
#define MA_ENABLE_ONLY_SPECIFIC_BACKENDS
#define MA_ENABLE_WASAPI
#define MA_NO_ENCODING
#define MA_NO_DECODING
#define MA_NO_GENERATION
#define MA_NO_RESOURCE_MANAGER
#define MA_NO_NODE_GRAPH
#define MA_NO_ENGINE
#define MINIAUDIO_IMPLEMENTATION
#include "miniaudio.h"

#include <atomic>
#include <chrono>
#include <thread>

namespace {

std::atomic<float> g_bass{0}, g_level{0};
std::atomic<int> g_fresh{0};
struct State {
  double lp1 = 0, lp2 = 0, sum_bass = 0, sum_all = 0;
  int n = 0, block = 735;
  double k = 0.02;
} g_s;

void Heard(ma_device* device, void*, const void* input, ma_uint32 frames) {
  const float* in = static_cast<const float*>(input);
  const int ch = int(device->capture.channels);
  if (!in) return;
  State& s = g_s;
  for (ma_uint32 i = 0; i < frames; i++) {
    double m = 0;
    for (int c = 0; c < ch; c++) m += in[i * ch + c];
    m /= ch;
    s.lp1 += (m - s.lp1) * s.k;   // (two one-pole low-passes at ~140 Hz)
    s.lp2 += (s.lp1 - s.lp2) * s.k;
    s.sum_bass += s.lp2 * s.lp2;
    s.sum_all += m * m;
    if (++s.n >= s.block) {
      g_bass = float(std::sqrt(s.sum_bass / s.n));
      g_level = float(std::sqrt(s.sum_all / s.n));
      g_fresh++;
      s.sum_bass = s.sum_all = 0;
      s.n = 0;
    }
  }
}

}  // namespace

int Listen() {
  ma_context context;
  const ma_backend backends[] = {ma_backend_wasapi};   // (loopback is WASAPI-only)
  if (ma_context_init(backends, 1, nullptr, &context) != MA_SUCCESS) {
    fprintf(stderr, "musicbox: can't listen to the PC's sound\n");
    return 1;
  }
  ma_device_config config = ma_device_config_init(ma_device_type_loopback);
  config.capture.format = ma_format_f32;
  config.capture.channels = 2;
  config.sampleRate = 0;   // (the device's own)
  config.dataCallback = Heard;
  ma_device device;
  if (ma_device_init(&context, &config, &device) != MA_SUCCESS) {
    fprintf(stderr, "musicbox: can't listen to the PC's sound (loopback)\n");
    return 1;
  }
  g_s.block = int(device.sampleRate / 60);
  g_s.k = 1.0 - std::exp(-2.0 * 3.14159265358979 * 140.0 / device.sampleRate);
  if (ma_device_start(&device) != MA_SUCCESS) return 1;
  // (WASAPI loopback hands over nothing while nothing plays: silence is said here, by the clock)
  int seen = 0, quiet = 0;
  for (;;) {
    std::this_thread::sleep_for(std::chrono::milliseconds(4));
    const int fresh = g_fresh.load();
    if (fresh == seen && ++quiet % 25 != 0) continue;   // (a line for each new sixtieth; in silence, ten a second)
    if (fresh != seen) quiet = 0;
    seen = fresh;
    const bool silent = quiet >= 25;
    if (printf("L %.5f %.5f\n", silent ? 0.0f : g_bass.load(), silent ? 0.0f : g_level.load()) < 0 || fflush(stdout) != 0) break;
  }
  ma_device_uninit(&device);
  ma_context_uninit(&context);
  return 0;
}

#else

int Listen() {
  fprintf(stderr, "musicbox: listening to the computer's sound is not built for this system yet\n");
  return 1;
}

#endif
