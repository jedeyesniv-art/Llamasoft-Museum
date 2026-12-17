// A VR game as an exhibit (see openvr_api.cpp): OUR xinput1_4.dll beside the game's copy - the game reads its pad
// through XInput (GLFW loads the DLL by name: ours is found first), and the pad it gets is THE MUSEUM'S, from the
// link's ticks (openvr_api.dll's BLC_VR_Pad). Pad 0 is always there; no real pad reaches the game.
// A FLAT game of the same engine that never loads OpenVR (Akka Arrh, I, Robot - the arcade room, 2026-12-17): with the
// museum in its environment (BLC_VR_EXHIBIT) this DLL loads our openvr_api.dll from beside itself, whose flat mode
// (BLC_VR_FLAT=1) is then the exhibit - the picture off SwapBuffers, the link, the window off the screen, the pad.
#include <windows.h>

#include <cstdint>
#include <cstring>

namespace {

struct State {   // XINPUT_STATE
  DWORD packet;
  WORD buttons;
  BYTE lt, rt;
  SHORT lx, ly, rx, ry;
};
typedef bool (*PadFn)(uint32_t* buttons, int16_t* axes);
PadFn Pad() {
  static PadFn fn = nullptr;
  if (!fn)
    if (HMODULE vr = GetModuleHandleA("openvr_api.dll")) fn = reinterpret_cast<PadFn>(GetProcAddress(vr, "BLC_VR_Pad"));
  return fn;
}
SHORT Flip(int16_t v) { return v == -32768 ? 32767 : static_cast<SHORT>(-v); }
State g_last{};

}  // namespace

extern "C" {

__declspec(dllexport) DWORD WINAPI XInputGetState(DWORD user, State* out) {
  if (user != 0 || !out) return ERROR_DEVICE_NOT_CONNECTED;
  uint32_t b = 0;
  int16_t a[6] = {};
  if (PadFn pad = Pad()) pad(&b, a);
  // the link's bits are SDL's buttons
  static const WORD map[15] = {0x1000, 0x2000, 0x4000, 0x8000, 0x0020, 0, 0x0010, 0x0040, 0x0080, 0x0100, 0x0200,
                               0x0001, 0x0002, 0x0004, 0x0008};
  State s{};
  for (int i = 0; i < 15; ++i)
    if (b >> i & 1) s.buttons |= map[i];
  s.lx = a[0];
  s.ly = Flip(a[1]);   // (XInput's up is positive)
  s.rx = a[2];
  s.ry = Flip(a[3]);
  s.lt = static_cast<BYTE>((a[4] < 0 ? 0 : a[4]) >> 7);
  s.rt = static_cast<BYTE>((a[5] < 0 ? 0 : a[5]) >> 7);
  s.packet = g_last.packet + (memcmp(&s.buttons, &g_last.buttons, sizeof s - sizeof s.packet) != 0);
  g_last = s;
  *out = s;
  return ERROR_SUCCESS;
}
__declspec(dllexport) DWORD WINAPI XInputSetState(DWORD user, void*) { return user == 0 ? ERROR_SUCCESS : ERROR_DEVICE_NOT_CONNECTED; }
__declspec(dllexport) DWORD WINAPI XInputGetCapabilities(DWORD user, DWORD, void* caps) {
  if (user != 0 || !caps) return ERROR_DEVICE_NOT_CONNECTED;
  // XINPUT_CAPABILITIES: Type 1 (gamepad), SubType 1 (gamepad), Flags, then a full gamepad and vibration
  uint8_t c[20] = {1, 1, 0, 0, 0xFF, 0xF3, 0xFF, 0xFF, 0xFF, 0x7F, 0xFF, 0x7F, 0xFF, 0x7F, 0xFF, 0x7F, 0xFF, 0xFF, 0xFF, 0xFF};
  memcpy(caps, c, sizeof c);
  return ERROR_SUCCESS;
}
__declspec(dllexport) void WINAPI XInputEnable(BOOL) {}
__declspec(dllexport) DWORD WINAPI XInputGetBatteryInformation(DWORD, BYTE, void*) { return ERROR_DEVICE_NOT_CONNECTED; }
__declspec(dllexport) DWORD WINAPI XInputGetKeystroke(DWORD, DWORD, void*) { return ERROR_EMPTY; }
__declspec(dllexport) DWORD WINAPI XInputGetAudioDeviceIds(DWORD, void*, UINT*, void*, UINT*) { return ERROR_DEVICE_NOT_CONNECTED; }

}  // extern "C"

BOOL WINAPI DllMain(HINSTANCE self, DWORD reason, LPVOID) {
  char v[16];
  if (reason == DLL_PROCESS_ATTACH && GetEnvironmentVariableA("BLC_VR_EXHIBIT", v, sizeof v) > 0 &&
      !GetModuleHandleA("openvr_api.dll")) {
    static wchar_t path[MAX_PATH];
    GetModuleFileNameW(self, path, MAX_PATH);
    if (wchar_t* slash = wcsrchr(path, L'\\')) wcscpy(slash + 1, L"openvr_api.dll");
    // (not under the loader's lock: a thread of its own)
    if (HANDLE t = CreateThread(nullptr, 0, [](LPVOID p) -> DWORD { LoadLibraryW(static_cast<wchar_t*>(p)); return 0; },
                                path, 0, nullptr))
      CloseHandle(t);
  }
  return TRUE;
}
