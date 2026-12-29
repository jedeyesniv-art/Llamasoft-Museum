// steam_win.cpp - where Steam says it is (Windows; the light synths' music player: player.cpp).
#ifdef _WIN32
#define WIN32_LEAN_AND_MEAN
#define NOMINMAX
#include <windows.h>

#include <filesystem>

std::filesystem::path MusicboxSteamFolder() {
  wchar_t path[1024];
  DWORD size = sizeof path;
  if (RegGetValueW(HKEY_CURRENT_USER, L"Software\\Valve\\Steam", L"SteamPath", RRF_RT_REG_SZ, nullptr, path, &size) != ERROR_SUCCESS) return {};
  return path;
}
#endif
