// A program as an exhibit in the museum, the whole pattern in one place (header only; SDL3 + src/exhibit.cpp):
// the museum is the display and the pad (src/exhibit.h). For a program that draws through an SDL_Renderer and reads
// SDL gamepads - it then needs no input code of its own for this: the museum's pad is the ONLY controller it sees
// (a virtual one - exhibit_pad.h; every real one is ignored), so its game and its menus read it as they read any pad.
//
//   exhibit::Link link;
//   link.Start(port);                 // BEFORE SDL_Init (hints), port from --exhibit=PORT; 0 = not an exhibit
//   SDL_Init(...);  link.Ready();     // the virtual pad
//   SDL_CreateWindow(..., flags | link.WindowFlags());      // hidden
//   SDL_SetRenderVSync(ren, link.On() ? 0 : ...);           // the museum's ticks are the vsync
//   each frame, first:    if (!link.Tick()) break;          // waits for the museum's refresh; false: it has gone
//   before the present:   link.Send(ren);                   // this frame's picture
// Not an exhibit (Start(0)): everything here does nothing and Tick() is true.
#pragma once
#include <SDL3/SDL.h>

#include <cstdint>
#include <vector>

#include "exhibit.h"
#include "exhibit_pad.h"

namespace exhibit {

// What a light synth without a grid of effects tells the museum with each picture (room8.gd _syn: the theatre's strip):
// "SYNT", is it past its loading and title, its music mode (0 off, 1 pulse, 2 full), its preset's name. The museum's
// command 1 sets the mode.
struct SynthState {
  char tag[4] = {'S', 'Y', 'N', 'T'};
  int32_t ready = 0, mode = 0;
  char name[32] = {};
  int32_t keys = 0, moved = 0, held = 0;   // what it has had of the visitor's keyboard and mouse (synth_keys_check.gd)
  void Heard() {
    static bool was[512] = {};
    static int n = 0;
    const Hands& h = TheHands();
    for (int i = 0; i < 512; ++i) n += h.keys[i] && !was[i], was[i] = h.keys[i];
    keys = n, moved = MouseGone(), held = h.mouse | (h.l3 ? 256 : 0) | (h.here ? 512 : 0);
  }
};

struct Link {
  exhibit::Tick tick;
  VirtualPad vpad, vpad2;   // (vpad2: the second player's, while there is one)
  bool on = false;
  uint64_t frame_start = 0;

  // Before SDL_Init. False: asked for (port > 0) and the museum never came - the program should leave.
  bool Start(int port) {
    if (port <= 0) return true;
    // every controller but ours is no gamepad to this program (the museum reads the real ones)
    SDL_SetHint(SDL_HINT_GAMECONTROLLER_IGNORE_DEVICES_EXCEPT, "0x1209/0x4D55");
    // ... and no real one is opened at all: SDL's own drivers off, its virtual one (ours) left. Under Proton the Steam
    // Deck's controller still came through the filter above, and a Tempest program then said "Controller: The
    // museum's controller" each time the two took turns (owner 2026-12-21: "this popup keeps happening")
    for (const char* h : {SDL_HINT_JOYSTICK_HIDAPI, SDL_HINT_JOYSTICK_RAWINPUT, SDL_HINT_XINPUT_ENABLED,
                          SDL_HINT_JOYSTICK_DIRECTINPUT, SDL_HINT_JOYSTICK_WGI
#ifdef SDL_HINT_JOYSTICK_GAMEINPUT
                          , SDL_HINT_JOYSTICK_GAMEINPUT
#endif
         })
      SDL_SetHint(h, "0");
    SDL_SetHint(SDL_HINT_JOYSTICK_ALLOW_BACKGROUND_EVENTS, "1");
    on = exhibit::Open(port);
    return on;
  }
  bool On() const { return on && exhibit::On(); }
  void Ready() { if (on) vpad.Open(); }
  SDL_WindowFlags WindowFlags() const { return on ? SDL_WINDOW_HIDDEN : 0; }
  double Hz(double otherwise) const { return on ? double(tick.hz > 1 ? tick.hz : 60) : otherwise; }
  bool Playing() const { return on && (tick.flags & 1); }
  float Volume() const { return on ? tick.volume / 255.f : 1.f; }   // the museum's: by how near the visitor is
  // The mode the museum asks for (tick flag bit 7 + slot: Batalyx's sub-game, Tempest 2000's 1 Original / 2 Remaster);
  // 0: none asked.
  int Mode() const { return on && (tick.flags & 128) ? tick.slot : 0; }
  // A COMMAND from the museum (2026-12-18, the Tempest Zone's lightsynth panel - for a program that has no states
  // to save): the tick's save counter steps once for each; `slot` is its number (never 0), the two triggers' axes
  // its two values (0..32767). True once per command.
  int last_command = -1;
  bool Command(int* id, int* a, int* b) {
    if (!on) return false;
    const int n = tick.flags >> 12 & 15;
    if (last_command < 0 || n == last_command) {   // (the first tick: where the counter stands)
      last_command = n;
      return false;
    }
    last_command = n;
    *id = tick.slot, *a = tick.axes[4], *b = tick.axes[5];
    return tick.slot != 0;
  }

  // The frame's start: the museum's next refresh and its pad (set before the program's own SDL_PollEvent).
  bool Tick() {
    if (!on) return true;
    if (!exhibit::WaitTick(&tick)) return false;
    frame_start = SDL_GetTicksNS();
    // Guide and the left stick's click are the museum's own (the stick's click puts the pad down).
    // (held on, in a synth the visitor has all of, it comes as TheHands().l3)
    const uint32_t held = (tick.buttons & ~(1u << SDL_GAMEPAD_BUTTON_GUIDE | 1u << SDL_GAMEPAD_BUTTON_LEFT_STICK)) |
                          (TheHands().l3 ? 1u << SDL_GAMEPAD_BUTTON_LEFT_STICK : 0u);
    vpad.Set(held, tick.axes, tick.flags & 1);
    vpad2.Follow(Second());
    return true;
  }

  // The picture about to be presented (the renderer's target: the window), to the museum; state: the program's
  // own state for the museum's 3D exhibits (exhibit.h SendFrame), null: none. part: only that part of the window;
  // shrink 2: at half size (each pixel the mean of four) - for a small screen far off in the museum, whose picture
  // would cost the museum's frame more than it shows.
  void Send(SDL_Renderer* ren, const void* state = nullptr, uint32_t state_bytes = 0, const SDL_Rect* part = nullptr,
            int shrink = 1) {
    if (!on) return;
    SDL_Surface* got = SDL_RenderReadPixels(ren, part);
    if (got && got->format != SDL_PIXELFORMAT_RGBA32) {
      SDL_Surface* c = SDL_ConvertSurface(got, SDL_PIXELFORMAT_RGBA32);
      SDL_DestroySurface(got);
      got = c;
    }
    if (!got) return;
    const uint32_t work = uint32_t((SDL_GetTicksNS() - frame_start) / 1000);
    if (shrink == 2 && got->w >= 2 && got->h >= 2) {
      const int w = got->w / 2, h = got->h / 2;
      half.resize(size_t(w) * h * 4);
      for (int y = 0; y < h; ++y) {
        const uint8_t* a = (const uint8_t*)got->pixels + size_t(y) * 2 * got->pitch;
        const uint8_t* b = a + got->pitch;
        uint8_t* o = half.data() + size_t(y) * w * 4;
        for (int x = 0; x < w; ++x, a += 8, b += 8, o += 4)
          for (int c = 0; c < 4; ++c) o[c] = uint8_t((a[c] + a[c + 4] + b[c] + b[c + 4] + 2) >> 2);
      }
      exhibit::SendFrame(half.data(), w, h, w * 4, work, state, state_bytes);
    } else {
      exhibit::SendFrame(got->pixels, got->w, got->h, got->pitch, work, state, state_bytes);
    }
    SDL_DestroySurface(got);
  }
  std::vector<uint8_t> half;   // (Send's half-size picture)
};

// For a program whose present sits deep in its own classes: one link for the process.
//   main, first:              if (!exhibit::TheLink().Start(exhibit::PortFromArgs(argc, argv))) return 1;
//   after SDL_Init:           exhibit::TheLink().Ready();
//   round the present:        TheLink().Send(ren);  SDL_RenderPresent(ren);  TheLink().AfterPresent();
// AfterPresent waits for the museum's next refresh (the vsync), and asks the program to quit when the museum has gone.
inline Link& TheLink() {
  static Link link;
  return link;
}
inline int PortFromArgs(int argc, char** argv) {
  for (int i = 1; i < argc; ++i)
    if (SDL_strncmp(argv[i], "--exhibit=", 10) == 0) return SDL_atoi(argv[i] + 10);
  return 0;
}
inline void AfterPresent() {
  if (TheLink().on && !TheLink().Tick()) {
    SDL_Event quit{};
    quit.type = SDL_EVENT_QUIT;
    SDL_PushEvent(&quit);
    TheLink().on = false;   // (no more waiting: the program closes itself)
  }
}

}  // namespace exhibit
