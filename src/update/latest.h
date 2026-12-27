// latest.h - what the PC's updater (update.cpp) and Android's (src/android/update_android.cpp) share: the release page's
// latest-<edition>.tsv (tools/release_manifest.py) and the small things both need to trust it.
#pragma once
#include <atomic>
#include <filesystem>
#include <string>
#include <vector>

namespace update {

struct Latest {
  bool known = false;                // false: a later kind of release than this updater understands
  std::string version, tag;
  std::vector<std::string> notes;
  std::vector<std::string> files;    // "files<TAB>name<TAB>sha": the list of files (the PC)
  std::vector<std::string> apk;      // "apk<TAB>name<TAB>size<TAB>sha" (Android)
};
bool ParseLatest(const std::string& text, Latest* out);   // false: not ours

std::vector<std::string> Split(const std::string& line);   // at its tabs
bool Number(const std::string& s, uint64_t* out);
bool PlainName(const std::string& s);   // a name put into an address: letters, digits, . - _ alone
std::string HashFile(const std::filesystem::path& p);   // SHA-256 ("": not there)
bool GetText(const std::string& url, size_t most, std::string* out, const std::atomic<bool>& stop);

}  // namespace update
