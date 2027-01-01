// THE LAUNCHER'S HELPER FOR AKKA ARRH AND I, ROBOT (owner 2026-12-18: their intros and warnings skipped "when we launch
// them via the Collection launcher, it's one of the many enhancements this whole megaproject can give"): OUR
// xinput1_4.dll, copied beside the Steam game's program by the launcher (launcher.cpp kSteamHelpers, as Tempest 4000's
// helper is) - GLFW loads xinput1_4.dll by name, so ours is found first. The pad goes straight through to Windows'
// own XInput (System32); and inside the game src/intro_skip.h runs its clock fast through its warnings and logos to
// its title, its sound muted meanwhile.
// introskip.txt beside it (the launcher writes it: its setting skip_intros): "skip_intros = 0" leaves them as they are.
// None: skipped (started from Steam itself, the helper still there).
// The museum's copies have their own xinput1_4.dll (src/vrexhibit: the museum's pad) and the same intro_skip.h.
#include <windows.h>

#include <audiopolicy.h>
#include <mmdeviceapi.h>

#include <cstdarg>
#include <cstdio>
#include <cstring>

#include "../intro_skip.h"

// (launch_choice.h's log: start_choice.log beside the game)
static void Log(const char* fmt, ...) {
  wchar_t path[MAX_PATH];
  GetModuleFileNameW(nullptr, path, MAX_PATH);
  if (wchar_t* slash = wcsrchr(path, L'\\')) wcscpy(slash + 1, L"start_choice.log");
  static bool first = true;
  FILE* f = _wfopen(path, first ? L"wb" : L"ab");
  first = false;
  if (!f) return;
  va_list args;
  va_start(args, fmt);
  std::vfprintf(f, fmt, args);
  va_end(args);
  std::fputs("\r\n", f);
  std::fclose(f);
}
#define LAUNCH_CHOICE_FILE "start_choice.txt"
#include "../gridrunner/ma/launch_choice.h"

namespace {

HMODULE g_real = nullptr;
template <typename F>
F Real(const char* name) {
  if (!g_real) {
    wchar_t path[MAX_PATH];
    const UINT n = GetSystemDirectoryW(path, MAX_PATH);
    if (n == 0 || n > MAX_PATH - 20) return nullptr;
    wcscat(path, L"\\xinput1_4.dll");
    g_real = LoadLibraryW(path);
    if (!g_real) return nullptr;
  }
  return reinterpret_cast<F>(GetProcAddress(g_real, name));
}

// (introskip.txt: "skip_intros = 0" - off)
bool Wanted(HINSTANCE self) {
  wchar_t path[MAX_PATH];
  GetModuleFileNameW(self, path, MAX_PATH);
  if (wchar_t* slash = wcsrchr(path, L'\\')) wcscpy(slash + 1, L"introskip.txt");
  FILE* f = _wfopen(path, L"rb");
  if (!f) return true;
  bool on = true;
  char line[128];
  while (std::fgets(line, sizeof line, f)) {
    int v = 1;
    if (std::sscanf(line, " skip_intros = %d", &v) == 1) on = v != 0;
  }
  std::fclose(f);
  return on;
}

// Its sound muted while its clock runs fast (its own audio session), then as it was.
DWORD WINAPI Quiet(LPVOID) {
  CoInitializeEx(nullptr, COINIT_MULTITHREADED);
  bool muted = false;
  ISimpleAudioVolume* vol = nullptr;
  for (;;) {
    const bool fast = intro_skip::Fast();
    if (!vol) {
      IMMDeviceEnumerator* en = nullptr;
      IMMDevice* dev = nullptr;
      IAudioSessionManager* sm = nullptr;
      if (SUCCEEDED(CoCreateInstance(__uuidof(MMDeviceEnumerator), nullptr, CLSCTX_ALL, __uuidof(IMMDeviceEnumerator),
                                     reinterpret_cast<void**>(&en))) &&
          SUCCEEDED(en->GetDefaultAudioEndpoint(eRender, eConsole, &dev)) &&
          SUCCEEDED(dev->Activate(__uuidof(IAudioSessionManager), CLSCTX_ALL, nullptr, reinterpret_cast<void**>(&sm))))
        sm->GetSimpleAudioVolume(nullptr, FALSE, &vol);
      if (sm) sm->Release();
      if (dev) dev->Release();
      if (en) en->Release();
    }
    if (vol && fast && !muted) muted = SUCCEEDED(vol->SetMute(TRUE, nullptr));
    if (!fast) break;
    Sleep(50);
  }
  if (vol && muted) vol->SetMute(FALSE, nullptr);
  if (vol) vol->Release();
  CoUninitialize();
  return 0;
}

// POLYBIUS, MOOSE LIFE: their own start dialog (Normal / VR Mode / 3DTV, a list of screen modes) needs a mouse: answered as
// the launcher's start_choice.txt says. The file is for one start and goes as it is read; none (started from Steam
// itself): the dialog is the player's.
bool ChoiceFile(wchar_t* path) {
  GetModuleFileNameW(nullptr, path, MAX_PATH);
  if (wchar_t* slash = wcsrchr(path, L'\\')) wcscpy(slash + 1, L"start_choice.txt");
  return GetFileAttributesW(path) != INVALID_FILE_ATTRIBUTES;
}
DWORD WINAPI AnswerDialog(LPVOID) {
  wchar_t path[MAX_PATH];
  if (!ChoiceFile(path)) return 0;
  const launch_choice::Choice choice = launch_choice::Read();
  DeleteFileW(path);
  for (int tries = 0; tries < 600; ++tries, Sleep(50)) {
    HWND dialog = nullptr;
    EnumWindows([](HWND w, LPARAM out) -> BOOL {
      DWORD pid = 0;
      GetWindowThreadProcessId(w, &pid);
      if (pid != GetCurrentProcessId() || !launch_choice::ClassIs(w, L"#32770") || !IsWindowVisible(w)) return TRUE;
      *reinterpret_cast<HWND*>(out) = w;
      return FALSE;
    }, reinterpret_cast<LPARAM>(&dialog));
    if (!dialog) continue;
    HWND normal = launch_choice::FindChild(dialog, [](HWND w) {
      return launch_choice::ClassIs(w, L"Button") && !launch_choice::IsCheckBox(w) && launch_choice::TextHas(w, L"normal"); });
    if (!normal) continue;
    launch_choice::Apply(dialog, choice);
    HWND start = launch_choice::StartButton(dialog, normal, choice);
    PostMessageW(dialog, WM_COMMAND, MAKEWPARAM(GetDlgCtrlID(start), BN_CLICKED), reinterpret_cast<LPARAM>(start));
    Log("the start dialog: answered");
    return 0;
  }
  return 0;
}

}  // namespace

extern "C" {

__declspec(dllexport) DWORD WINAPI XInputGetState(DWORD user, void* state) {
  static auto f = Real<DWORD(WINAPI*)(DWORD, void*)>("XInputGetState");
  return f ? f(user, state) : ERROR_DEVICE_NOT_CONNECTED;
}
__declspec(dllexport) DWORD WINAPI XInputSetState(DWORD user, void* vibration) {
  static auto f = Real<DWORD(WINAPI*)(DWORD, void*)>("XInputSetState");
  return f ? f(user, vibration) : ERROR_DEVICE_NOT_CONNECTED;
}
__declspec(dllexport) DWORD WINAPI XInputGetCapabilities(DWORD user, DWORD flags, void* caps) {
  static auto f = Real<DWORD(WINAPI*)(DWORD, DWORD, void*)>("XInputGetCapabilities");
  return f ? f(user, flags, caps) : ERROR_DEVICE_NOT_CONNECTED;
}
__declspec(dllexport) void WINAPI XInputEnable(BOOL on) {
  static auto f = Real<void(WINAPI*)(BOOL)>("XInputEnable");
  if (f) f(on);
}
__declspec(dllexport) DWORD WINAPI XInputGetBatteryInformation(DWORD user, BYTE type, void* info) {
  static auto f = Real<DWORD(WINAPI*)(DWORD, BYTE, void*)>("XInputGetBatteryInformation");
  return f ? f(user, type, info) : ERROR_DEVICE_NOT_CONNECTED;
}
__declspec(dllexport) DWORD WINAPI XInputGetKeystroke(DWORD user, DWORD reserved, void* key) {
  static auto f = Real<DWORD(WINAPI*)(DWORD, DWORD, void*)>("XInputGetKeystroke");
  return f ? f(user, reserved, key) : ERROR_EMPTY;
}
__declspec(dllexport) DWORD WINAPI XInputGetAudioDeviceIds(DWORD user, void* render, UINT* rn, void* capture, UINT* cn) {
  static auto f = Real<DWORD(WINAPI*)(DWORD, void*, UINT*, void*, UINT*)>("XInputGetAudioDeviceIds");
  return f ? f(user, render, rn, capture, cn) : ERROR_DEVICE_NOT_CONNECTED;
}

}  // extern "C"

BOOL WINAPI DllMain(HINSTANCE self, DWORD reason, LPVOID) {
  if (reason == DLL_PROCESS_ATTACH)
    if (HANDLE t = CreateThread(nullptr, 0, &AnswerDialog, nullptr, 0, nullptr)) CloseHandle(t);
  if (reason == DLL_PROCESS_ATTACH && Wanted(self) && intro_skip::Install(nullptr))
    if (HANDLE t = CreateThread(nullptr, 0, &Quiet, nullptr, 0, nullptr)) CloseHandle(t);
  return TRUE;
}
