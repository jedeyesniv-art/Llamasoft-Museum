// ls_player.h - the music player (src/musicbox/player.h) in the programs built on menu.h / settings.h / music.h:
// Psychedelia, Colourspace, the VLMs, the Lightshow. This repo's addition (the Lightsynth Collection has no games to
// take music from). Start before the menu's page is made; musicplayer::Add(page) puts its section in; Frame once a frame.
#pragma once
#include <SDL3/SDL.h>

#include <filesystem>
#include <string>

#include "../musicbox/player_menu.h"
#include "../pads.h"
#include "menu.h"
#include "music.h"
#include "settings.h"

namespace ls_player {

inline bool SDLCALL Away(void*, SDL_Event* e) {   // (a phone: not a sound while the player is somewhere else)
  if (e->type == SDL_EVENT_WILL_ENTER_BACKGROUND) musicplayer::Hold(true);
  if (e->type == SDL_EVENT_DID_ENTER_FOREGROUND) musicplayer::Hold(false);
  return true;
}

inline void Start(const std::filesystem::path& udir) {
  musicplayer::Start(udir, {music::FromPlayer, music::PlayerOn});
  musicplayer::Sync(settings::Num, settings::Save);
#ifdef __ANDROID__
  SDL_AddEventWatch(Away, nullptr);
#endif
}

// silent_s: how long nothing has been heard. install: makes the menu's page (again, once the albums are known).
template <class Install>
void Frame(double silent_s, Install&& install, const char* menu_button = "{Back}") {
  if (!musicplayer::Started()) return;
  static std::string say;
  static uint64_t until = 0;
  const uint64_t now = SDL_GetTicksNS();
  if (const std::string t = musicplayer::Tick(settings::Num, silent_s, menu_button); !t.empty()) say = pads::Say(t), until = now + 3000000000ull;
  if (now < until) menu::Toast(say, now);
  if (!menu::Shown() && musicplayer::Stale()) install();
}

}  // namespace ls_player
