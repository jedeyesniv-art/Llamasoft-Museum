// exhibit.h - a game program as an exhibit in the museum (src/museum, the Godot project): the museum is the game's
// display and its pad. The program listens on a local port; the museum connects, and from then on
//   museum -> game  a TICK at each of its refreshes: its refresh rate and the pad's state;
//   game -> museum  the picture drawn for that tick (RGBA), with the tick's number.
// The tick stands for the display's refresh: the program's pacing runs on it as it would on vsync, so the picture the
// museum shows was made from the pad as it was read in the same museum frame.
// (A spike, 2026-12-15: local TCP. Later: shared memory / a shared GPU texture, the sound too.)
#pragma once
#include <cstdint>

namespace exhibit {

struct Tick {
  uint32_t seq = 0;       // the museum's frame number, sent back with the picture
  float hz = 60;          // the museum's refresh rate
  uint32_t buttons = 0;   // bit n = SDL_GamepadButton n
  int16_t axes[6] = {};   // SDL_GamepadAxis order; the triggers 0..32767
  uint16_t flags = 0;     // bit 0: a visitor is playing (else the pad is at rest)
};

// Listens on 127.0.0.1:port and waits for the museum (up to wait_ms). False: nobody came.
bool Open(int port, int wait_ms = 15000);
bool On();
void Close();
// The picture for the last tick: w x h pixels, 4 bytes each (R, G, B, A in memory), rows `pitch` bytes apart.
// work_us: what the program spent on it (shown in the museum).
bool SendFrame(const void* rgba, int w, int h, int pitch, uint32_t work_us);
// Waits for the next tick (the newest, when several are waiting: *missed = how many were passed over).
// False: the museum is gone.
bool WaitTick(Tick* tick, int* missed = nullptr);

}  // namespace exhibit
