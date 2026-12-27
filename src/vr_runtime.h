// vr_runtime.h - which OpenXR runtime a VR program started by the launcher uses. Windows names one for the whole PC
// (HKLM\SOFTWARE\Khronos\OpenXR\1 ActiveRuntime: whichever headset software last claimed it); a Quest on Steam Link is
// SteamVR's alone, and with Meta's runtime (or none) named every OpenXR program says there is no headset (the first VR
// report, 2026-12-27). The loader takes XR_RUNTIME_JSON first: SteamVR's is given to the program we start, nothing of
// the PC's changed.
#pragma once

#include <string>

namespace vrrt {

// Is there a runtime at all: the PC's, XR_RUNTIME_JSON, or SteamVR installed (not under Proton: see tempest_tiles.cpp).
bool SteamVrHere();

// While it lives, programs started get the runtime chosen. SteamVR's when it is running, or when the PC names none
// that exists; else the PC's own is left. A player's own XR_RUNTIME_JSON is never touched.
class ForStart {
 public:
  explicit ForStart(bool wanted);
  ~ForStart();
  ForStart(const ForStart&) = delete;
  ForStart& operator=(const ForStart&) = delete;
  const std::string& Say() const { return say_; }   // for the log: what the PC names, SteamVR, the choice

 private:
  bool set_ = false;
  std::string say_;
};

}  // namespace vrrt
