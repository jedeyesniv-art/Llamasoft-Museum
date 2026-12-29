// Listening to music, as our Neon port does (neon/src/audio.cpp): WASAPI loopback capture of
// whatever the PC is playing (Spotify, YouTube...), a 2048-sample FFT into 20 log-spaced bands (50 Hz - 16 kHz),
// each normalised to its own recent peak (instant attack, 0.12 s release) - Neon's tuning.
// On top: bass / mid / treble levels and beats (onsets in the low bands), for Trip-A-Tron's music modes; and the
// raw samples for programs that listen for themselves (VLM). Shared by every program of the Lightsynth Collection.
#pragma once

#include <cstddef>
#include <cstdint>
#include <string>

namespace music {

constexpr int kBands = 20;

struct Frame {
  float bands[kBands] = {};      // 0..1, low to high
  float bass = 0, mid = 0, treble = 0;  // band averages, 0..1
  bool beat = false;             // an onset this frame
  float beat_strength = 0;       // 0..1
  bool silent = true;            // nothing playing (below -80 dBFS)
  // Absolute loudness (not normalised: for sections - breakdowns, drops), 0..1 = -60..0 dBFS: the whole signal
  // (RMS of the analysis window) and the low bands (power under ~250 Hz).
  float level = 0, bass_level = 0;
  double silent_for = 0;         // seconds of silence so far
};

// Starts listening to the PC's output (once; later calls do nothing). False if loopback isn't available.
bool StartLoopback();
// Tests: a music file fed in at the game's pace (Analyse's dt), decoded up front, not played - deterministic.
bool StartTestFile(const std::string& path);
void LoopTestFile(bool on);   // (the museum: the test file round again at its end, not silence after it)
bool Active();
// The music player inside the program (src/musicbox/player.h; this repo's addition): while it plays, it is all that is
// heard - as it is on the track, whatever the volume - and the PC (a phone: the Music folder, the microphone) is not.
void PlayerOn(bool on);
void FromPlayer(const float* stereo, uint32_t frames);   // on the audio thread, 48000 Hz
// What to say when it isn't.
#ifdef __ANDROID__
inline constexpr const char* kNoSound = "Music: add some in the launcher (Add game files), or allow the microphone";
#else
inline constexpr const char* kNoSound = "Can't listen to the PC's sound (WASAPI loopback)";
#endif

// Once per game frame, dt = seconds since the last call.
Frame Analyse(double dt);

// The music itself as interleaved stereo int16 at out_rate (linear resampling), a steady ~40 ms behind the capture
// (for programs that analyse it themselves: VLM's line-in). Silence before anything plays. Call after Analyse.
size_t PullStereo(int16_t* out, size_t frames, uint32_t out_rate);

}  // namespace music
