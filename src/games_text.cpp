// games_text.cpp - see games_text.h.
#include "games_text.h"

#include <cstring>
#include <fstream>
#include <map>
#include <sstream>

namespace fs = std::filesystem;

namespace games_text {
namespace {

const char* const kShown[] = {"About", "How to play", "Controls", "Versions", "In this collection"};

// Markdown's marks a reader shouldn't see: **bold**, `code`.
std::string Plain(std::string s) {
  for (const char* m : {"**", "`"})
    for (size_t k; (k = s.find(m)) != std::string::npos;) s.erase(k, std::strlen(m));
  return s;
}

std::string Trim(const std::string& s) {
  const size_t a = s.find_first_not_of(" \t\r");
  if (a == std::string::npos) return "";
  return s.substr(a, s.find_last_not_of(" \t\r") - a + 1);
}

fs::path FileFor(const fs::path& base, const std::string& id) {
  std::error_code ec;
  for (const fs::path& d : {base / "games", base / ".." / "docs" / "games"})
    if (fs::exists(d / (id + ".md"), ec)) return d / (id + ".md");
  return {};
}

}  // namespace

std::vector<std::string> Notes(const fs::path& base, const std::string& id) {
  const fs::path file = FileFor(base, id);
  if (file.empty()) return {};
  std::ifstream in(file, std::ios::binary);
  std::map<std::string, std::vector<std::string>> parts;
  std::string head;
  for (std::string line; std::getline(in, line);) {
    if (!line.empty() && line.back() == '\r') line.pop_back();
    if (line.rfind("## ", 0) == 0) head = Trim(line.substr(3));
    else if (!head.empty()) parts[head].push_back(line);
  }
  std::vector<std::string> out;
  for (const char* name : kShown) {
    const auto it = parts.find(name);
    if (it == parts.end()) continue;
    // the part's blocks: a paragraph (lines joined), a bullet (with its indented continuation), a small heading
    // (a line of its own ending ":")
    std::vector<std::string> blocks;
    const bool controls = std::string(name) == "Controls";
    std::string cur;
    char kind = 0;
    auto flush = [&] {
      if (cur.empty()) return;
      std::string text = Plain(cur);
      std::string flag;
      if (controls && kind == '\x03') {   // the pad's lines and the keyboard's: one or the other shown
        if (text.rfind("Keyboard:", 0) == 0) flag = "\x05";
        else if (text.find('{') != std::string::npos) flag = "\x04";
      }
      blocks.push_back(flag + (kind ? std::string(1, kind) : std::string()) + text);
      cur.clear();
      kind = 0;
    };
    for (const std::string& raw : it->second) {
      const std::string t = Trim(raw);
      if (t.empty()) { flush(); continue; }
      if (t.rfind("- ", 0) == 0 && raw.rfind("- ", 0) == 0) {   // a bullet (at the line's start)
        flush();
        kind = '\x03';
        cur = t.substr(2);
      } else if (kind == '\x03' && raw.size() > t.size()) {     // its continuation (indented)
        cur += " " + t;
      } else if (cur.empty() && t.back() == ':' && t.size() < 60) {
        blocks.push_back("\x06" + Plain(t.substr(0, t.size() - 1)));
      } else {
        if (kind == '\x03') flush();
        cur += (cur.empty() ? "" : " ") + t;
      }
    }
    flush();
    if (blocks.empty() || (blocks.size() == 1 && blocks[0] == "None.")) continue;
    out.push_back(std::string("\x01") + name);
    out.insert(out.end(), blocks.begin(), blocks.end());
  }
  return out;
}

}  // namespace games_text
