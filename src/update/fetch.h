// fetch.h - files out of a release's zip on the web, by its list (tools/release_manifest.py: where each one's data lies in it): what the
// PC's updater (update.cpp) and the Android app's museum (src/android/museum_files.cpp) share.
#pragma once
#include <atomic>
#include <cstdint>
#include <filesystem>
#include <string>
#include <vector>

#include "update/update.h"

namespace update {

struct Piece {
  std::string name;            // for what is said of it
  File file;
  std::filesystem::path to;    // its folder is there already
};
// All of `want`, sorted by their place in the zip: neighbours in one request, each checked (size, SHA-256). `got` counts the packed bytes
// that came. false: stopped, or `why`; what came whole stays.
bool FetchPieces(const std::string& url, const std::vector<Piece>& want, std::atomic<uint64_t>& got, const std::atomic<bool>& stop, std::string* why);

}  // namespace update
