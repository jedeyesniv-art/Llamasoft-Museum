// mrvr.cpp - the Minotaur Rescue VR tile (see mrvr.h).
#include "minotaur/mrvr/mrvr.h"

#include <algorithm>
#include <cstdio>
#include <cstring>
#include <system_error>

#include "menu.h"
#include "minotaur/minotaur.h"
#include "settings.h"

namespace fs = std::filesystem;

namespace mrvr {
namespace {

fs::path GameDir(const fs::path& base) {
  const fs::path m = minotaur::Dir(base);
  return m.empty() ? fs::path() : m / "MinotaurRescueVR";
}

bool SameFile(const fs::path& a, const fs::path& b) {
  std::error_code ec;
  if (!fs::exists(a, ec) || !fs::exists(b, ec) || fs::file_size(a, ec) != fs::file_size(b, ec)) return false;
  FILE* fa = _wfopen(a.c_str(), L"rb");
  FILE* fb = _wfopen(b.c_str(), L"rb");
  bool same = fa && fb;
  char x[65536], y[65536];
  while (same) {
    const size_t n = std::fread(x, 1, sizeof x, fa);
    if (n != std::fread(y, 1, sizeof y, fb) || std::memcmp(x, y, n) != 0) same = false;
    if (n < sizeof x) break;
  }
  if (fa) std::fclose(fa);
  if (fb) std::fclose(fb);
  return same;
}

}  // namespace

std::string Missing(const fs::path& base, std::string* help) {
  std::error_code ec;
  const fs::path dir = GameDir(base);
  if (dir.empty() || !fs::exists(dir / "Oculus-Minorescue.exe", ec)) {
    *help = "Put the game's folder (Oculus-Minorescue.exe and its files) in Minotaur\\MinotaurRescueVR.";
    return "game files needed";
  }
  if (!fs::exists(base / "mrvr" / "d3d9.dll", ec)) {
    *help = "Build it: tools\\minotaur\\build_mrvr.bat (build.bat runs it).";
    return "mrvr\\d3d9.dll not found";
  }
  return "";
}

fs::path Prepare(const fs::path& base, std::string* err) {
  std::string help;
  if (!(*err = Missing(base, &help)).empty()) return {};
  const fs::path dir = GameDir(base);
  const fs::path helper = base / "mrvr" / "d3d9.dll";
  std::error_code ec;
  if (!SameFile(helper, dir / "d3d9.dll")) {
    fs::copy_file(helper, dir / "d3d9.dll", fs::copy_options::overwrite_existing, ec);
    if (ec) {
      *err = "could not put the helper beside the game: " + ec.message();
      return {};
    }
  }
  WriteSettings(base);
  return dir / "Oculus-Minorescue.exe";
}

void WriteSettings(const fs::path& base) {
  const fs::path dir = GameDir(base);
  if (dir.empty()) return;
  if (FILE* f = _wfopen((dir / "mrvr_helper.txt").c_str(), L"w")) {
    std::fprintf(f,
                 "# written by the launcher from its settings (mrvr_*; volume: the master volume)\nfov=%.0f\nshot=%.1f\n"
                 "speed=%.2f\ninvert=%d\ncrosshair=%d\nvolume=%.3f\n",
                 settings::Num("mrvr_fov", 80), settings::Num("mrvr_shot", 4), settings::Num("mrvr_speed", 0.5),
                 int(settings::Num("mrvr_invert", 0)), int(settings::Num("mrvr_crosshair", 0)),
                 std::clamp(settings::Num("master_volume", 1), 0.0, 1.5));
    std::fclose(f);
  }
}

// (owner 2026-12-14: the top speed down by 40%, then a slider from there; the view's up / down the other way round;
// the crosshair off unless asked for)
void AddSettings(menu::Page& p) {
  p.Header("Ship");
  p.Number("Top speed", "mrvr_speed", 0.25, 1.5, 0.05, "%.2fx", 0.5);   // (0.5: owner 2026-12-14)
  p.Header("View");
  p.Choice("Invert up / down (zoom, moving the view)", "mrvr_invert", {"0", "1"}, {"Off", "On"});
  p.Choice("Crosshair in play", "mrvr_crosshair", {"0", "1"}, {"Off", "On"});
  p.Number("Field of view (degrees)", "mrvr_fov", 40, 100, 5, "%.0f", 80);   // (80: the owner's zoom, 2026-12-14)
  p.Number("Shot trails", "mrvr_shot", 1, 6, 0.5, "%.1fx", 4);
}

}  // namespace mrvr
