// session_level.h - a game's sound level as Windows' mixer keeps it (this program's audio session): for our helpers inside
// Steam games. Windows remembers it between runs, so the museum's 0 (a game nobody is playing) could outlast the museum
// and the game start silent from the launcher (Space Giraffe, Minotaur Arcade: 2027-01-01). Header only, Windows only.
#pragma once

#include <windows.h>

#include <audiopolicy.h>
#include <mmdeviceapi.h>

namespace session_level {

inline ISimpleAudioVolume* SessionVolume() {   // (COM started by the caller; release it)
  IMMDeviceEnumerator* en = nullptr;
  IMMDevice* dev = nullptr;
  IAudioSessionManager* sm = nullptr;
  ISimpleAudioVolume* vol = nullptr;
  if (SUCCEEDED(CoCreateInstance(__uuidof(MMDeviceEnumerator), nullptr, CLSCTX_ALL, __uuidof(IMMDeviceEnumerator),
                                 reinterpret_cast<void**>(&en))) &&
      SUCCEEDED(en->GetDefaultAudioEndpoint(eRender, eConsole, &dev)) &&
      SUCCEEDED(dev->Activate(__uuidof(IAudioSessionManager), CLSCTX_ALL, nullptr, reinterpret_cast<void**>(&sm))))
    sm->GetSimpleAudioVolume(nullptr, FALSE, &vol);
  if (sm) sm->Release();
  if (dev) dev->Release();
  if (en) en->Release();
  return vol;
}

// A thread: not the museum's run (BLC_VR_EXHIBIT), and the level is 0 - one a museum run left behind: full.
inline DWORD WINAPI UnmuteLeftover(LPVOID) {
  if (GetEnvironmentVariableA("BLC_VR_EXHIBIT", nullptr, 0) > 0) return 0;
  Sleep(1500);   // (the game's start first)
  CoInitializeEx(nullptr, COINIT_MULTITHREADED);
  if (ISimpleAudioVolume* vol = SessionVolume()) {
    float now = 1;
    if (SUCCEEDED(vol->GetMasterVolume(&now)) && now == 0) vol->SetMasterVolume(1, nullptr);
    vol->Release();
  }
  CoUninitialize();
  return 0;
}

}  // namespace session_level
