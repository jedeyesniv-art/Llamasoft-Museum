// steam_saves.h - A STEAM GAME'S OWN SAVES UNDER THE MUSEUM (owner 2026-12-22, the Deck: "aren't loading with my saves
// ... treating them like brand new games"). Under Proton every Steam game has a Windows of its own (compatdata\<app>\pfx)
// with its Documents and AppData in it; started by the museum a game runs in the museum's, and found nothing. The museum
// (steam_games.gd saves_env) says in the game's environment where its own are:
//   MUSEUM_SAVES_HOME = its own user folder (Z:\...\compatdata\<app>\pfx\drive_c\users\steamuser)
//   MUSEUM_SAVES_DIR  = its saves' folder in there (Documents\Llamasoft_GameSavedata)
// and the helper's import hooks answer the folder calls from there. Neither set (a PC, or never played from Steam there): as it was.
#pragma once
#include <windows.h>
#include <objbase.h>
#include <shlobj.h>

#include <cwchar>

namespace steam_saves {

// (static, not inline: some helpers are C++14 and include it through exhibit_front.h; each is one file)
static decltype(&SHGetKnownFolderPath) g_known = nullptr;
static decltype(&SHGetFolderPathA) g_folder = nullptr;

inline bool On() { return GetEnvironmentVariableW(L"MUSEUM_SAVES_HOME", nullptr, 0) > 1; }

// A folder of the user's (under USERPROFILE) -> the same one of the game's own; false: not one, or it isn't there.
inline bool Own(const wchar_t* path, wchar_t (&out)[MAX_PATH]) {
  wchar_t home[MAX_PATH] = {}, user[MAX_PATH] = {};
  const DWORD h = GetEnvironmentVariableW(L"MUSEUM_SAVES_HOME", home, MAX_PATH);
  const DWORD u = GetEnvironmentVariableW(L"USERPROFILE", user, MAX_PATH);
  if (!h || h >= MAX_PATH || !u || u >= MAX_PATH || _wcsnicmp(path, user, u) != 0 || path[u] != L'\\') return false;
  if (h + wcslen(path + u) >= MAX_PATH) return false;
  wcscpy_s(out, home);
  wcscat_s(out, path + u);
  const DWORD a = GetFileAttributesW(out);
  return a != INVALID_FILE_ATTRIBUTES && (a & FILE_ATTRIBUTE_DIRECTORY);
}

inline HRESULT WINAPI KnownHook(REFKNOWNFOLDERID id, DWORD f, HANDLE t, PWSTR* out) {
  const HRESULT hr = g_known(id, f, t, out);
  wchar_t own[MAX_PATH] = {};
  if (FAILED(hr) || !out || !*out || !Own(*out, own)) return hr;
  const size_t n = wcslen(own) + 1;
  auto* p = static_cast<PWSTR>(CoTaskMemAlloc(n * sizeof(wchar_t)));
  if (!p) return hr;
  wmemcpy(p, own, n);
  CoTaskMemFree(*out);
  *out = p;
  return hr;
}

inline HRESULT WINAPI FolderHook(HWND w, int id, HANDLE t, DWORD f, LPSTR out) {
  const HRESULT hr = g_folder(w, id, t, f, out);
  wchar_t was[MAX_PATH] = {}, own[MAX_PATH] = {};
  if (FAILED(hr) || !out || !MultiByteToWideChar(CP_ACP, 0, out, -1, was, MAX_PATH) || !Own(was, own)) return hr;
  char a[MAX_PATH] = {};
  BOOL lost = FALSE;
  if (WideCharToMultiByte(CP_ACP, 0, own, -1, a, MAX_PATH, nullptr, &lost) > 0 && !lost) memcpy(out, a, MAX_PATH);
  return hr;
}

// BEFORE THE GAME IS ENDED (exhibit_front.h End: at once): not while it writes a save. Its folder's newest file must
// have rested 0.6 s; 2 s at the most.
inline void Settle() {
  wchar_t home[MAX_PATH] = {}, dir[MAX_PATH] = {};
  const DWORD h = GetEnvironmentVariableW(L"MUSEUM_SAVES_HOME", home, MAX_PATH);
  const DWORD d = GetEnvironmentVariableW(L"MUSEUM_SAVES_DIR", dir, MAX_PATH);
  if (!h || !d || h + d + 4 >= MAX_PATH) return;
  wchar_t all[MAX_PATH] = {};
  wcscpy_s(all, home);
  wcscat_s(all, L"\\");
  wcscat_s(all, dir);
  wcscat_s(all, L"\\*");
  for (int i = 0; i < 20; ++i) {
    FILETIME ft;
    GetSystemTimeAsFileTime(&ft);
    const long long now = (static_cast<long long>(ft.dwHighDateTime) << 32) | ft.dwLowDateTime;
    bool fresh = false;
    WIN32_FIND_DATAW f;
    const HANDLE s = FindFirstFileW(all, &f);
    if (s == INVALID_HANDLE_VALUE) return;
    do {
      if (f.dwFileAttributes & FILE_ATTRIBUTE_DIRECTORY) continue;
      const long long at = (static_cast<long long>(f.ftLastWriteTime.dwHighDateTime) << 32) | f.ftLastWriteTime.dwLowDateTime;
      if (now - at < 6000000 && now - at > -50000000) fresh = true;
    } while (FindNextFileW(s, &f));
    FindClose(s);
    if (!fresh) return;
    Sleep(100);
  }
}

}  // namespace steam_saves
