// mrvr.h - Minotaur Rescue VR (Llamasoft, PC beta 1.01, March / May 2014; owner's copy in Minotaur\MinotaurRescueVR,
// not in git) as a launcher tile: its exe with our helper (src/minotaur/mrvr/mrvr_helper.cpp, built as
// build\mrvr\d3d9.dll by tools/minotaur/build_mrvr.bat) copied beside it, made for a flat screen and a pad.
#pragma once
#include <filesystem>
#include <string>

namespace mrvr {

constexpr const char* kId = "mino_rescue_vr";
// Why it can't start ("" = ready), with a line of help.
std::string Missing(const std::filesystem::path& base, std::string* help);
// The helper put beside the game's exe (when it differs) and its settings (mrvr_helper.txt) written from ours
// (mrvr_*): the exe to start (empty, *err set, when it can't).
std::filesystem::path Prepare(const std::filesystem::path& base, std::string* err);
// Its settings file written from ours (Prepare does it; our menu over the game too, when it closes: the helper reads
// the file again when it changes).
void WriteSettings(const std::filesystem::path& base);

}  // namespace mrvr

namespace menu { struct Page; }
namespace mrvr {
// Its options in our menu over the game (Back): mrvr_* settings.
void AddSettings(menu::Page& p);

}  // namespace mrvr
