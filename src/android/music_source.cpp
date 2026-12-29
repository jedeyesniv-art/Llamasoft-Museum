// music_source.cpp - see music_source.h. miniaudio (AAudio, OpenSL ES before Android 8.1): MP3, FLAC and WAV.
#include "music_source.h"

#include <SDL3/SDL.h>

#include <algorithm>
#include <cstdlib>
#include <filesystem>
#include <string>
#include <vector>

#include "miniaudio.h"

namespace fs = std::filesystem;

namespace music_source {
namespace {

constexpr uint32_t kRate = 48000;
Sink g_sink = nullptr;
std::vector<fs::path> g_files;
size_t g_next = 0;
ma_decoder g_decoder;
bool g_open = false;
ma_device g_device;
bool g_ready = false;   // the device is there
bool g_held = false;    // (Hold)

bool OpenNext() {   // the next file that can be read
  if (g_open) ma_decoder_uninit(&g_decoder), g_open = false;
  const ma_decoder_config c = ma_decoder_config_init(ma_format_f32, 2, kRate);
  for (size_t tried = 0; tried < g_files.size() && !g_open; ++tried) {
    const fs::path& p = g_files[g_next++ % g_files.size()];
    g_open = ma_decoder_init_file(p.c_str(), &c, &g_decoder) == MA_SUCCESS;
    SDL_Log("music: %s%s", p.filename().c_str(), g_open ? "" : " can't be read");
  }
  return g_open;
}

void Play(ma_device*, void* output, const void*, ma_uint32 frames) {
  float* out = static_cast<float*>(output);
  ma_uint32 done = 0;
  for (int opened = 0; done < frames && opened < 3;) {
    ma_uint64 got = 0;
    if (g_open) ma_decoder_read_pcm_frames(&g_decoder, out + done * 2, frames - done, &got);
    done += ma_uint32(got);
    if (done < frames && got == 0) {
      ++opened;
      if (!OpenNext()) break;
    }
  }
  std::fill(out + done * 2, out + frames * 2, 0.f);
  g_sink(out, frames);
}

void Hear(ma_device*, void*, const void* input, ma_uint32 frames) {
  if (input) g_sink(static_cast<const float*>(input), frames);
}

bool StartDevice(bool microphone) {
  ma_device_config c = ma_device_config_init(microphone ? ma_device_type_capture : ma_device_type_playback);
  (microphone ? c.capture.format : c.playback.format) = ma_format_f32;
  (microphone ? c.capture.channels : c.playback.channels) = 2;
  c.sampleRate = kRate;
  c.dataCallback = microphone ? Hear : Play;
  if (ma_device_init(nullptr, &c, &g_device) != MA_SUCCESS) return false;
  g_ready = ma_device_start(&g_device) == MA_SUCCESS;
  SDL_Log("music: %s", !g_ready ? "the device can't start" : microphone ? "listening through the microphone" : "playing the Music folder");
  return g_ready;
}

void SDLCALL Answered(void*, const char*, bool granted) {
  if (granted && !g_ready) StartDevice(true);
}

// Not a sound, and no listening, while the player is somewhere else.
bool SDLCALL Away(void*, SDL_Event* e) {
  if (!g_ready) return true;
  if (e->type == SDL_EVENT_WILL_ENTER_BACKGROUND) ma_device_stop(&g_device);
  if (e->type == SDL_EVENT_DID_ENTER_FOREGROUND && !g_held) ma_device_start(&g_device);
  return true;
}

}  // namespace

void Hold(bool held) {
  if (held == g_held) return;
  g_held = held;
  if (g_ready) held ? ma_device_stop(&g_device) : ma_device_start(&g_device);
}

bool Start(Sink sink, uint32_t* rate) {
  g_sink = sink;
  *rate = kRate;
  const char* outside = std::getenv("LM_OUTSIDE");
  std::error_code ec;
  if (outside)
    for (const auto& e : fs::directory_iterator(fs::path(outside) / "Music", ec)) {
      std::string x = e.path().extension().string();
      std::transform(x.begin(), x.end(), x.begin(), [](unsigned char c) { return char(std::tolower(c)); });
      if (x == ".mp3" || x == ".flac" || x == ".wav") g_files.push_back(e.path());
    }
  SDL_AddEventWatch(Away, nullptr);
  if (!g_files.empty()) {
    for (size_t k = g_files.size() - 1; k > 0; --k) std::swap(g_files[k], g_files[size_t(SDL_rand(Sint32(k + 1)))]);
    if (OpenNext()) return StartDevice(false);
  }
  return SDL_RequestAndroidPermission("android.permission.RECORD_AUDIO", Answered, nullptr);
}

}  // namespace music_source
