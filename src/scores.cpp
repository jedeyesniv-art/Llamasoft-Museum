// scores.cpp - the score log; see scores.h.
#include "scores.h"

#include <chrono>
#include <cstdio>
#include <cstdlib>
#include <fstream>
#include <map>
#include <random>

namespace fs = std::filesystem;

namespace scores {
namespace {
std::string Clean(std::string s) {   // (a field: no tabs or line ends)
  for (char& c : s)
    if (static_cast<unsigned char>(c) < 32) c = ' ';
  return s;
}
}  // namespace

std::string PlayerName(const fs::path& userdata) {   // (its file read here: retro8 has settings of its own)
  std::ifstream f(userdata / "launcher_settings.txt", std::ios::binary);
  for (std::string line; std::getline(f, line);) {
    const size_t eq = line.find('=');
    if (eq == std::string::npos || line.compare(0, 11, "player_name") != 0 || line.find_first_not_of(' ', 11) != eq) continue;
    const size_t a = line.find_first_not_of(' ', eq + 1), b = line.find_last_not_of(" \r");
    return a == std::string::npos || a > b ? "" : Clean(line.substr(a, b - a + 1));
  }
  return "";
}

std::string NewId() {
  static std::mt19937_64 rng{std::random_device{}()};
  char s[48];
  std::snprintf(s, sizeof s, "%llx-%08x",
                static_cast<unsigned long long>(std::chrono::duration_cast<std::chrono::milliseconds>(
                                                    std::chrono::system_clock::now().time_since_epoch()).count()),
                unsigned(rng()));
  return s;
}

fs::path File(const fs::path& userdata) { return userdata / "scores.tsv"; }

bool Add(const fs::path& userdata, const Run& r) {
  const std::string line = Clean(r.id) + "\t" + std::to_string(r.time) + "\t" + Clean(r.version) + "\t" + Clean(r.board) +
                           "\t" + std::to_string(r.score) + "\t" + Clean(r.player) + "\t" + Clean(r.notes) + "\n";
  std::ofstream f(File(userdata), std::ios::binary | std::ios::app);
  f.write(line.data(), std::streamsize(line.size()));   // (one write: two programs' lines don't mix)
  f.flush();
  if (!f) std::fprintf(stderr, "scores: can't write %s\n", File(userdata).string().c_str());
  return bool(f);
}

std::vector<Run> Load(const fs::path& userdata) {
  std::vector<Run> out;
  std::map<std::string, size_t> at;
  std::ifstream f(File(userdata), std::ios::binary);
  for (std::string line; std::getline(f, line);) {
    if (!line.empty() && line.back() == '\r') line.pop_back();
    std::vector<std::string> v(1);
    for (char c : line) {
      if (c == '\t') v.emplace_back();
      else v.back() += c;
    }
    if (v.size() < 7 || v[0].empty()) continue;   // (a line cut short)
    Run r{v[0], std::atoll(v[1].c_str()), v[2], v[3], std::atoll(v[4].c_str()), v[5], v[6]};
    if (const auto it = at.find(r.id); it != at.end()) out[it->second] = std::move(r);
    else at[r.id] = out.size(), out.push_back(std::move(r));
  }
  return out;
}

}  // namespace scores
