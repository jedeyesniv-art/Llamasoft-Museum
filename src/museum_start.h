// museum_start.h - the launcher's way into the museum (src/museum: Godot), its companion (owner 2026-12-16: "let the
// launcher start the museum"; the museum's games share the launcher's saves - src/museum/exhibit.gd).
#pragma once

#include <filesystem>
#include <string>

namespace museum_start {

struct Command {
  std::filesystem::path exe;   // empty: no museum here
  std::wstring args;
  std::filesystem::path dir;   // its working folder
};

// The museum beside the launcher (base = the launcher's folder): a release's museum\museum.exe, else the source
// tree's (base\..\third_party\godot\Godot_*.exe with base\..\src\museum).
Command Find(const std::filesystem::path& base);

// The games the museum runs that the launcher sets up when first played (the Pocket PC games' folders): their ids.
inline constexpr const char* kSetUp[] = {"deflex", "hover_bovver_2"};

}  // namespace museum_start
