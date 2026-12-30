// museum_start.cpp - see museum_start.h.
#include "museum_start.h"

#include <system_error>

namespace fs = std::filesystem;

namespace museum_start {

Command Find(const fs::path& base) {
  std::error_code ec;
  Command c;
  // a release: the museum exported beside the launcher, its files with it (build\museum has the export alone, on its
  // way into a package: tools/museum/export.ps1)
  if (const fs::path exe = base / "museum" / "museum.exe"; fs::exists(exe, ec) && fs::is_directory(base / "museum" / "files", ec)) {
    c.exe = exe;
    c.dir = exe.parent_path();
    return c;
  }
  // the source tree: Godot (fetched by tools/get_third_party.sh) with the museum's project
  // (base may end in a separator: its parent_path() would be itself)
  const fs::path root = fs::weakly_canonical(base / "..", ec), godot = root / "third_party" / "godot",
                 project = root / "src" / "museum";
  if (!fs::exists(project / "project.godot", ec)) return c;
  for (const fs::directory_entry& e : fs::directory_iterator(godot, ec)) {
    const std::wstring name = e.path().filename().wstring();
    if (name.rfind(L"Godot_", 0) == 0 && name.size() > 4 && name.find(L"_console") == std::wstring::npos &&
        name.compare(name.size() - 4, 4, L".exe") == 0) {
      c.exe = e.path();
      c.args = L"--path \"" + project.wstring() + L"\"";
      c.dir = project;
      return c;
    }
  }
  return c;
}

}  // namespace museum_start
