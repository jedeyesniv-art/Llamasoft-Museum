// tempest_tiles.h - the Tempest Collection's programs as tiles in the Bootleg Llamasoft Collection's launcher (the
// Tempest fold, owner 2026-12-14): the small table joining them to llamasoft.exe, as lstiles for the Lightsynth fold.
// Tempest 2000 (NATIVE: t2k_native.exe / JAGUAR: t2k.exe / TEMPEST 2500), Tempest 3000 (t3k.exe), TxK (PS VITA:
// txk.exe / PC BETA / PC BETA VR: Frogacuda's TxKLauncher.exe and our helper). What each version needs, how it starts,
// and its card (the Tempest launcher's INFO text) for the info panel. Built into llamasoft.exe only.
#pragma once
#include <filesystem>
#include <memory>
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
  bool headset = false;         // an OpenXR program (the PC beta in VR): its runtime chosen (src/vr_runtime.h)
  const wchar_t* window = nullptr;   // the program whose window comes to the front (the PC beta's game), or null
};
// What to run for that version. The PC beta: its helper copied into the game copy, the Wine overrides set, a start
// log in build\tempest\userdata\logs\txk_pc_start.log. false + *error: can't.
bool Prepare(const std::filesystem::path& base, const char* id, const char* version, Command* out, std::string* error);

// After the PC beta in VR has ended, `before` = VrLogTime() at its start: did the headset's runtime refuse its colour
// format (SteamVR offers sRGB ones only)? Remembered (txk_pc_vr.txt color = srgb): start it again, it is given sRGB.
std::filesystem::file_time_type VrLogTime(const std::filesystem::path& base);
bool VrColourRefused(const std::filesystem::path& base, std::filesystem::file_time_type before);

// Tempest 3000's disc offer (the Tempest launcher's, owner 2026-12-14): on starting Tempest 3000 with an uncompressed
// image (.iso / .mdf / .img) and no .nuz, ask to compress it (743 -> ~196 MB: the music as Ogg Vorbis, t3k_compress),
// show the progress, then ask to delete the image. "No" on starting = never asked again (settings t3k_offer_compress /
// t3k_offer_delete, the launcher's); the Back menu's "Compress the Tempest 3000 disc" asks again any time.
class DiscOffer {
 public:
  DiscOffer();
  ~DiscOffer();
  // On starting Tempest 3000 (on_start) or from the menu: true = a question is up (the game waits for it).
  bool Begin(const std::filesystem::path& base, bool on_start);
  bool Up() const;
  bool CanCompress(const std::filesystem::path& base) const;   // an image there and no .nuz (the menu's item)
  // A (yes) / B (no; while compressing: cancel). Each frame: Update. Both return true when the game should start now
  // (the questions came up on starting it and are over).
  bool Answer(bool yes);
  bool Update();
  // What to draw (lview::DrawPrompt): title, lines, buttons, progress (-1: none). Only when Up().
  void Prompt(std::string* title, std::vector<std::string>* lines, std::string* buttons, float* progress) const;
  std::string TakeMessage();   // a line for the launcher's message ("" = none)

 private:
  struct State;
  std::unique_ptr<State> s_;
};

}  // namespace ttiles
