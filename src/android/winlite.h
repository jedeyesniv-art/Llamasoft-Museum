// winlite.h - the few Windows names the launcher's sources use, for Android: a started program is android::Start's (one
// at a time), a window is nothing, the registry is empty. Only what those sources call; launcher_win_android.cpp is
// launcher_win.cpp's other half.
#pragma once
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cwchar>
#include <cwctype>
#include <string>

#include "shim.h"

using HANDLE = void*;
using HWND = void*;
using HKEY = void*;
using BOOL = int;
using DWORD = uint32_t;
using LONG = int32_t;
using BYTE = uint8_t;
#define TRUE 1
#define FALSE 0
#define INVALID_HANDLE_VALUE (reinterpret_cast<HANDLE>(intptr_t(-1)))
constexpr DWORD WAIT_OBJECT_0 = 0, WAIT_TIMEOUT = 258, INFINITE = 0xFFFFFFFFu;

using HMODULE = void*;
using HINSTANCE = void*;
using FARPROC = void*;
using UINT = unsigned;
using LPARAM = intptr_t;
using WPARAM = uintptr_t;
#define MAX_PATH 4096
#define WINAPI
struct RECT { LONG left, top, right, bottom; };
struct MSG { UINT message; WPARAM wParam; };
struct FILETIME { DWORD lo, hi; };
struct SECURITY_ATTRIBUTES { DWORD size; void* sd; BOOL inherit; };
struct STARTUPINFOW { DWORD cb; DWORD dwFlags; HANDLE hStdInput, hStdOutput, hStdError; };
struct PROCESS_INFORMATION { HANDLE hProcess, hThread; };
struct BY_HANDLE_FILE_INFORMATION { DWORD nNumberOfLinks; };
enum : DWORD {
  DRIVE_FIXED = 3, GENERIC_WRITE = 0x40000000, GENERIC_READ = 0x80000000, FILE_SHARE_READ = 1, FILE_SHARE_WRITE = 2,
  FILE_SHARE_DELETE = 4, CREATE_ALWAYS = 2, OPEN_EXISTING = 3, FILE_ATTRIBUTE_NORMAL = 0x80, STARTF_USESTDHANDLES = 0x100,
  CREATE_NO_WINDOW = 0x08000000, STD_INPUT_HANDLE = 10, ASFW_ANY = 0xFFFFFFFF, RRF_RT_REG_SZ = 2, REG_SZ = 1, KEY_SET_VALUE = 2,
  MOD_NOREPEAT = 0x4000, WM_HOTKEY = 0x312, WM_CLOSE = 0x10, WM_CHAR = 0x102, WM_KEYDOWN = 0x100, WM_KEYUP = 0x101,
};
constexpr int VK_ESCAPE = 0x1B, VK_F7 = 0x76, SW_RESTORE = 9;
constexpr LONG ERROR_SUCCESS = 0;
#define HKEY_LOCAL_MACHINE nullptr
#define HKEY_CURRENT_USER nullptr

DWORD WaitForSingleObject(HANDLE h, DWORD ms);   // (the started program: ended?)
inline BOOL CloseHandle(HANDLE) { return TRUE; }
inline BOOL GetExitCodeProcess(HANDLE, DWORD* code) { *code = 0; return TRUE; }
inline DWORD GetProcessId(HANDLE) { return 0; }
inline BOOL TerminateProcess(HANDLE, unsigned) { android::Kill(); return TRUE; }

inline FILE* _wfopen(const char* path, const wchar_t* mode) {
  return std::fopen(path, std::string(mode, mode + std::wcslen(mode)).c_str());
}
inline std::wstring WinliteWide(const char* s) { return std::wstring(s, s + std::char_traits<char>::length(s)); }
inline int _wcsicmp(const wchar_t* a, const wchar_t* b) { return wcscasecmp(a, b); }
inline int _wcsicmp(const char* a, const wchar_t* b) { return wcscasecmp(WinliteWide(a).c_str(), b); }
#define _stricmp strcasecmp

// Nothing to find, start or show: each answers "no".
inline DWORD GetLogicalDrives() { return 0; }
template <class P> DWORD GetDriveTypeW(P) { return 0; }
template <class P, class... A> HANDLE CreateFileW(P, A...) { return INVALID_HANDLE_VALUE; }
template <class P, class... A> BOOL CreateProcessW(P, A...) { return FALSE; }
inline BOOL GetFileInformationByHandle(HANDLE, BY_HANDLE_FILE_INFORMATION*) { return FALSE; }
inline HANDLE GetStdHandle(DWORD) { return nullptr; }
template <class P> HMODULE LoadLibraryW(P) { return nullptr; }
inline FARPROC GetProcAddress(HMODULE, const char*) { return nullptr; }
inline BOOL FreeLibrary(HMODULE) { return TRUE; }
inline DWORD GetModuleFileNameW(HMODULE, wchar_t* p, DWORD) { *p = 0; return 0; }
inline DWORD GetEnvironmentVariableW(const wchar_t*, wchar_t*, DWORD) { return 0; }
inline BOOL SetEnvironmentVariableW(const wchar_t*, const wchar_t*) { return TRUE; }
template <class... A> LONG RegGetValueW(A...) { return 2; }
template <class... A> LONG RegCreateKeyExW(A...) { return 2; }
template <class... A> LONG RegSetValueExW(A...) { return 2; }
inline LONG RegCloseKey(HKEY) { return 0; }
inline BOOL SetProcessDPIAware() { return TRUE; }
inline BOOL AllowSetForegroundWindow(DWORD) { return TRUE; }
inline HWND GetForegroundWindow() { return nullptr; }
inline BOOL SetForegroundWindow(HWND) { return TRUE; }
inline BOOL IsWindow(HWND) { return FALSE; }
inline BOOL IsIconic(HWND) { return FALSE; }
inline BOOL ShowWindow(HWND, int) { return TRUE; }
inline BOOL RegisterHotKey(HWND, int, UINT, UINT) { return FALSE; }
inline BOOL UnregisterHotKey(HWND, int) { return TRUE; }
inline int GetClassNameW(HWND, wchar_t* p, int) { *p = 0; return 0; }
inline BOOL GetWindowRect(HWND, RECT*) { return FALSE; }
inline BOOL PostMessageW(HWND, UINT, WPARAM, LPARAM) { return FALSE; }
#define SDL_SetWindowsMessageHook(hook, user) ((void)(hook))
#ifndef SDL_PROP_WINDOW_WIN32_HWND_POINTER
#define SDL_PROP_WINDOW_WIN32_HWND_POINTER "SDL.window.win32.hwnd"
#endif
