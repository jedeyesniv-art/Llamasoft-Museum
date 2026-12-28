// titled.h - sans::Titled's work (sansfont.h says what it does), apart from the font so a menu without SDL can have it
// (menu_look.h; Neon Rev's).
#pragma once
#include <cctype>
#include <cstring>
#include <string>
#include <utility>

namespace sans {

inline std::string TitledText(const std::string& s) {
  bool any_lower = false;
  for (char c : s) any_lower |= std::islower(static_cast<unsigned char>(c)) != 0;
  static const char* const keep[] = {"II", "III", "IV", "VI", "VLM", "ST", "STE", "TT", "PC", "PS", "VR", "ZX", "DX", "HD",
                                     "CD", "USA", "UK", "LB", "RB", "LT", "RT", "OK", "NTSC", "PAL", "CRT", "IPA", "DK2"};
  static const std::pair<const char*, const char*> special[] = {
      {"TXK", "TxK"}, {"IOS", "iOS"}, {"GITHUB", "GitHub"}, {"LLAMASOFT:", "Llamasoft:"}, {"VIC-20", "VIC-20"},
      {"C64", "C64"}, {"C16", "C16"}, {"PLUS/4", "Plus/4"}, {"8-BIT", "8-bit"}, {"MACOS", "macOS"}, {"VLM-2", "VLM-2"},
      {"GRIDRUNNER++", "Gridrunner++"}, {"OPENXR", "OpenXR"}, {"STEAMVR", "SteamVR"}, {"PSVR2", "PSVR2"}};
  static const char* const kSmall[] = {"OF", "THE", "AND", "A", "AN", "IN", "ON", "TO", "FOR", "AT", "BY", "OR", "WITH", "FROM"};
  if (any_lower) return s;
  std::string out;
  bool first = true;
  for (size_t i = 0; i < s.size();) {
    if (s[i] == ' ') { out += s[i++]; continue; }
    size_t j = s.find(' ', i);
    if (j == std::string::npos) j = s.size();
    if (s[i] == '(') { out += s[i++]; continue; }   // (a name in brackets, "(VIC-20)", as on its own)
    const std::string word = s.substr(i, j - i);
    std::string core = word;   // without trailing punctuation
    std::string tail;
    while (!core.empty() && std::strchr(",.;:!?)", core.back())) tail.insert(tail.begin(), core.back()), core.pop_back();
    std::string done;
    bool digit = false, letters = false;
    for (char c : core) digit |= std::isdigit(static_cast<unsigned char>(c)) != 0, letters |= std::isalpha(static_cast<unsigned char>(c)) != 0;
    for (const auto& [from, to] : special)
      if (word == from || core == from) done = std::string(to) + (core == from ? tail : "");
    if (done.empty())
      for (const char* k : keep)
        if (core == k) done = word;
    if (done.empty() && digit && core.size() <= 6) done = word;   // T2K, 3D, 2112, C64 ...
    if (done.empty() && !letters) done = word;
    if (done.empty()) {
      bool is_small = false;
      for (const char* k : kSmall) is_small |= core == k;
      done = word;
      for (size_t k = 0; k < done.size(); ++k) {
        const bool start = k == 0 || done[k - 1] == '-' || done[k - 1] == '/' || done[k - 1] == '(' || done[k - 1] == '\'' ||
                           done[k - 1] == '.';
        const bool cap = start && !(k > 0 && done[k - 1] == '\'') && !(is_small && !first && k == 0);
        if (!cap) done[k] = char(std::tolower(static_cast<unsigned char>(done[k])));
      }
    }
    out += done;
    first = false;
    i = j;
  }
  return out;
}

}  // namespace sans
