// THE MUSEUM AS A VR RUNTIME (2026-12-20): build\\vrexhibit\\runtime\\bin\\vrclient_x64.dll. The museum starts a VR game from
// its Steam install with VR_OVERRIDE = build\\vrexhibit\\runtime; the game's own openvr_api.dll (Valve's) then loads
// this instead of SteamVR's and asks it for IVRClientCore_003. The stand-in itself is already in the game: our
// xinput1_4.dll beside it (openvr_api.cpp, loaded as the game starts), so this only hands the question on to it -
// one copy of the stand-in in the process, whichever OpenVR (1.3 or 1.8) its build speaks.
#include <windows.h>
#include <psapi.h>

// (Two modules of that name once the stand-in has loaded the real XInput: the first is ours on Windows. Under Wine
// (the Steam Deck, 2026-12-21) not counted on - every module of the process asked, if the first isn't.)
extern "C" __declspec(dllexport) void* VRClientCoreFactory(const char* name, int* code) {
  typedef void* (*Factory)(const char*, int*);
  if (HMODULE ours = GetModuleHandleW(L"xinput1_4.dll"))
    if (Factory f = reinterpret_cast<Factory>(GetProcAddress(ours, "VRClientCoreFactory"))) return f(name, code);
  HMODULE mods[1024];
  DWORD bytes = 0;
  if (K32EnumProcessModules(GetCurrentProcess(), mods, sizeof(mods), &bytes))
    for (DWORD i = 0; i < bytes / sizeof(HMODULE) && i < 1024; ++i)
      if (mods[i] != GetModuleHandleW(nullptr))
        if (Factory f = reinterpret_cast<Factory>(GetProcAddress(mods[i], "VRClientCoreFactory")))
          if (reinterpret_cast<void*>(f) != reinterpret_cast<void*>(&VRClientCoreFactory)) return f(name, code);
  if (code) *code = 110;   // (VRInitError_Init_InitCanceledByUser: no stand-in in the game - not started by the museum)
  return nullptr;
}
