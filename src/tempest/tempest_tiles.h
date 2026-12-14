// tempest_tiles.h - the Tempest Collection's programs as tiles in the Bootleg Llamasoft Collection's launcher (the
// Tempest fold, owner 2026-12-14): the small table joining them to llamasoft.exe, as lstiles for the Lightsynth fold.
// Tempest 2000 (NATIVE: t2k_native.exe / JAGUAR: t2k.exe / TEMPEST 2500), Tempest 3000 (t3k.exe), TxK (PS VITA:
// txk.exe / PC BETA / PC BETA VR: Frogacuda's TxKLauncher.exe and our helper). What each version needs, how it starts,
// and its card (the Tempest launcher's INFO text) for the info panel. Built into llamasoft.exe only.
#pragma once
#include <filesystem>
#include <string>
#include <vector>

namespace ttiles {

struct Version {
  const char* id;     // the launcher's ver_<game> value
  const char* name;   // shown on X
  const char* art;    // its cover (art\panels\<art>.png)
};

bool IsTile(const char* id);   // t2k, t3k, txk
const std::vector<Version>& Versions(const char* id);
// The exe the tile starts (for the "not found" check): under build\tempest\.
std::filesystem::path Exe(const std::filesystem::path& base, const char* id, const char* version);
// Why that version can't start ("" = ready) and what to do.
std::string Missing(const std::filesystem::path& base, const char* id, const char* version,
                    std::vector<std::string>* help);
// The card for the info panel ("\x01" headings, as lview::Entry::notes).
std::vector<std::string> Notes(const char* id, const char* version);

struct Command {
  std::filesystem::path exe;
  std::wstring args;            // after the exe
  std::filesystem::path dir;    // its working folder
  bool ours = true;             // takes our --from-launcher
  const wchar_t* window = nullptr;   // the program whose window comes to the front (the PC beta's game), or null
};
// What to run for that version. The PC beta: its helper copied into the game copy, the Wine overrides set, a start
// log in build\tempest\userdata\logs\txk_pc_start.log. false + *error: can't.
bool Prepare(const std::filesystem::path& base, const char* id, const char* version, Command* out, std::string* error);

}  // namespace ttiles
