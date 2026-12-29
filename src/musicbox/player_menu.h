// player_menu.h - the music player (player.h) in a light synth's settings menu: one section, the same in all of them.
// Each program's menu is its own copy of one design (menu.h, Trip-A-Tron's and Neon Rev's lsmenu.h: the same Page and
// Item), so this is written once, for any of them.
//   Sync(num, save)      after Start, before Add: the menu's own settings take the shared volume and order
//   Add(page)            the section (nothing when the player was not started)
//   Do(action)           true: it was one of ours, done
//   Tick(num, silent_s)  once a frame: what to say, if anything (another track; it is quiet)
//   Stale()              true once, when the albums are known: make the page again (not while it is open)
#pragma once
#include <cstdio>
#include <string>

#include "player.h"

namespace musicplayer {

enum : int { kActPc = 50000, kActNext, kActBefore, kActTrack = 51000, kActPerAlbum = 1000 };
constexpr const char* kVolumeKey = "player_volume";
constexpr const char* kOrderKey = "player_order";

template <class Num, class Save>
void Sync(Num&& num, Save&& save) {
  if (!Started()) return;
  char b[32];
  if (num(kVolumeKey, 70.0) != Volume()) std::snprintf(b, sizeof b, "%.0f", Volume()), save(kVolumeKey, std::string(b));
  if (int(num(kOrderKey, 0.0)) != GetOrder()) save(kOrderKey, std::to_string(GetOrder()));
}

template <class Page>
void Add(Page& p) {
  if (!Started()) return;
#ifdef __ANDROID__
  const char* pc = "Your own music / the microphone";
#else
  const char* pc = "Listen to the PC's sound";
#endif
  p.Header("MUSIC PLAYER");
  if (!Listed()) {
    p.Info("Looking for the games' music...", "");
    return;
  }
  if (Albums().empty()) {
    p.Info("No game with music was found", "");
    return;
  }
  p.Info("Playing", "")->text = [pc] { return On() ? NowText() : std::string(pc); };
  p.Button("Next track", kActNext);
  p.Button("Previous track", kActBefore);
  p.Number("Music volume", kVolumeKey, 0, 100, 5, "%.0f %%", 70);
  p.Choice("Order", kOrderKey, {"0", "1", "2"}, {"In turn", "Shuffle the album", "Shuffle everything"});
  p.Button(pc, kActPc)->text = [] { return std::string(On() ? "" : "On"); };
  for (int a = 0; a < int(Albums().size()); ++a) {
    const musicbox::Album& al = Albums()[size_t(a)];
    p.Sub(al.title);
    for (int t = 0; t < int(al.tracks.size()) && t < kActPerAlbum; ++t) {
      const int secs = int(al.tracks[size_t(t)].secs + 0.5);
      p.Button(al.tracks[size_t(t)].title, kActTrack + a * kActPerAlbum + t)->text = [a, t, secs] {
        int na, nt;
        Now(&na, &nt);
        if (na == a && nt == t) return std::string("Playing");
        char b[24] = "";
        if (secs > 0) std::snprintf(b, sizeof b, "%d:%02d", secs / 60, secs % 60);
        return std::string(b);
      };
    }
  }
  p.Sub("");
}

inline bool Do(int action) {
  if (action == kActPc) Stop();
  else if (action == kActNext) Step(1);
  else if (action == kActBefore) Step(-1);
  else if (action >= kActTrack) Play((action - kActTrack) / kActPerAlbum, (action - kActTrack) % kActPerAlbum);
  else return false;
  return true;
}

template <class Num>
std::string Tick(Num&& num, double silent_s = 0, const char* menu = "{Back}") {
  if (!Started()) return "";
  Set(num(kVolumeKey, 70.0), int(num(kOrderKey, 0.0)));
  Poll();
  static int said = 0;
  if (const int n = Changes(); n != said && On()) {
    said = n;
    return NowText();
  }
  static bool hinted = false;   // nothing to dance to
  if (!hinted && !On() && silent_s > 6 && Listed() && !Albums().empty()) {
    hinted = true;
    return std::string("It's quiet: play the games' own music from the menu (") + menu + ")";
  }
  return "";
}

inline bool Stale() {
  static bool told = false;
  if (told || !Listed()) return false;
  return told = true;
}

}  // namespace musicplayer
