// exhibit.h - a game program as an exhibit in the museum (src/museum, the Godot project): the museum is the game's
// display and its pad. The program listens on a local port; the museum connects, and from then on
//   museum -> game  a TICK at each of its refreshes: its refresh rate and the pad's state;
//   game -> museum  the picture drawn for that tick (RGBA), with the tick's number.
// The tick stands for the display's refresh: the program's pacing runs on it as it would on vsync, so the picture the
// museum shows was made from the pad as it was read in the same museum frame.
// (A spike, 2026-12-15: local TCP. Later: shared memory / a shared GPU texture, the sound too.)
#pragma once
#include <cstdint>
#include <vector>

namespace exhibit {

struct Tick {
  uint32_t seq = 0;       // the museum's frame number, sent back with the picture
  float hz = 60;          // the museum's refresh rate
  uint32_t buttons = 0;   // bit n = SDL_GamepadButton n
  int16_t axes[6] = {};   // SDL_GamepadAxis order; the triggers 0..32767
  uint16_t flags = 0;     // bit 0: a visitor is playing (else the pad is at rest); bit 1: hold (no frames run);
                          // bits 2-4: the C64's voices 1-3 not heard; bit 5: the sound goes to the museum with
                          // the pictures (SendFrame's sound), not to the speakers - the museum's recorder;
                          // bit 6: the original's own pace (3D Labyrinth: its view drawn line by line);
                          // bit 7: `slot` is Batalyx's sub-game to switch to (1-6), not a state;
                          // bits 8-11 / 12-15: counters - when one changes, load / save the exhibit's start state
  uint8_t volume = 255;   // the game's sound, 0..255 (the museum: by how near the visitor is)
  uint8_t slot = 0;       // which state a load / save means: 0 the start (level 1, ready), 1.. the exhibit's others
};

// Listens on 127.0.0.1:port and waits for the museum (up to wait_ms). False: nobody came.
bool Open(int port, int wait_ms = 15000);
bool On();
// An exhibit's window flags: SDL_WINDOW_HIDDEN on a PC. None on Android: there is no window there at all (exhibit_host.cpp:
// SDL's offscreen driver), and SDL throws away all that is drawn to a hidden one there - every picture came out empty.
#ifdef __ANDROID__
constexpr uint64_t kWindowFlags = 0;
#else
constexpr uint64_t kWindowFlags = 0x8;   // (SDL_WINDOW_HIDDEN)
#endif
void Close();
// The picture for the last tick: w x h pixels, 4 bytes each (R, G, B, A in memory), rows `pitch` bytes apart.
// work_us: what the program spent on it (shown in the museum).
// state: the game's own state for the museum's 3D exhibits (retro8: a C64's screen, colours, character shapes and
// sprites - "C64S"), sent after the picture; null: none.
// sound: the samples made since the last picture (stereo int16, the game's rate), after the state; null: none.
bool SendFrame(const void* rgba, int w, int h, int pitch, uint32_t work_us, const void* state = nullptr,
               uint32_t state_bytes = 0, const void* sound = nullptr, uint32_t sound_bytes = 0);
// The same, by a thread of its own: `rgba` (w x h, rows whole) is swapped for an old buffer and the call returns at once.
// One still waiting when the next comes is dropped - the game never stands still for the link. (2026-12-22, the Deck:
// Revolution 31-42 a second, 24-29 ms a frame in reading and sending. Not to be mixed with SendFrame / SendRaw.)
// state: the exhibit's own, going with its picture (as SendFrame's).
void SendLater(std::vector<uint32_t>& rgba, int w, int h, const void* state = nullptr, uint32_t state_bytes = 0);
// (its count since the last call: sent, dropped, the milliseconds of an average send)
void SentLater(int* sent, int* dropped, double* ms);
// THE GAME'S OWN PICTURE, THE LOOK DRAWN BY THE MUSEUM (2026-12-20, the Steam Deck: a finished CRT picture read back
// from the GPU and sent at every refresh cost more than the museum's rooms): the picture as the game made it - w x h
// pixels, 0x00RRGGBB each (rows `pitch` bytes apart) - and how to draw it: kLookBytes of floats (exhibit.cpp: the
// window the picture is shown in, the picture's place in it, the game's lines, the CRT's settings - src/crt.h Look).
// The museum draws the CRT (src/museum/crt_look.gd). Sent as "FRAW"; a repeat as its header and look alone.
constexpr int kLookFloats = 48;
bool SendRaw(const void* xrgb, int w, int h, int pitch, const float look[kLookFloats], uint32_t work_us,
             const void* state = nullptr, uint32_t state_bytes = 0, const void* sound = nullptr,
             uint32_t sound_bytes = 0);
// THE SECOND PLAYER'S PAD (2026-12-23): sent ahead of the tick ("PAD2") by a museum with a second controller in
// somebody's hands, to the games that take two. here: false - nobody (or gone again).
struct Pad2 {
  bool here = false;
  uint32_t buttons = 0;   // as Tick's
  int16_t axes[6] = {};
};
const Pad2& Second();
// ... and the third's and fourth's ("PAD3", "PAD4", 2026-12-29: Neon takes four): Other(0) is Second().
constexpr int kOtherPads = 3;
const Pad2& Other(int i);
// THE VISITOR'S KEYBOARD AND MOUSE ("KEYS", 2026-12-29: the old light synths in the holodeck are played as on their own
// machines): sent ahead of the tick while a visitor has all of the synth. here: false - nobody has (all let go).
struct Hands {
  bool here = false;
  bool l3 = false;            // the left stick's click, held for the program (a tap of it is the museum's)
  uint8_t mouse = 0;          // buttons: bit 0 left, 1 right, 2 middle
  bool keys[512] = {};        // by SDL_Scancode; a tap between two ticks shows in one
};
const Hands& TheHands();
int MouseGone();                    // ... and all of it so far, either way
void TakeMouse(int* dx, int* dy);   // how far the mouse went since the last call (the museum's pixels)
// Waits for the next tick (the newest, when several are waiting: *missed = how many were passed over).
// False: the museum is gone.
bool WaitTick(Tick* tick, int* missed = nullptr);
// THE WATCH (Windows; the Steam games' helpers - owner 2026-12-21, the Deck: Tempest 4000 "kept running since its music
// was still playing" after its station was left: its main thread had stopped somewhere before the next WaitTick, so it
// never heard the museum was gone). A thread that ends the program by force when the link is gone and it hasn't quit by
// itself: 3 s after a WaitTick said so, or 8 s with no WaitTick begun and nothing more coming from the museum (one that
// is there sends a tick a frame, also to a game that is busy loading). `say` gets a line first: where the program was
// (At: its last mark).
void Watch(void (*say)(const char*));
void At(const char* where);
// A VR game's head (the museum's "VIEW", 2026-12-17: the visitor's eye in the game's space - metres, y up, -z ahead):
// the newest, as a 3 x 4 matrix by rows (rotation | position). Returns its number (0: none came yet).
uint32_t View(float m[12]);

}  // namespace exhibit
