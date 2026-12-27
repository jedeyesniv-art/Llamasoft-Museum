// latest.cpp - see latest.h.
#include "update/latest.h"

#include <fstream>
#include <sstream>

#include "update/net.h"
#include "update/sha256.h"
#include "update/update.h"

namespace fs = std::filesystem;

namespace update {

std::vector<std::string> Split(const std::string& line) {
  std::vector<std::string> v;
  size_t a = 0;
  for (size_t b; (b = line.find('\t', a)) != std::string::npos; a = b + 1) v.push_back(line.substr(a, b - a));
  v.push_back(line.substr(a));
  return v;
}

bool Number(const std::string& s, uint64_t* out) {
  if (s.empty() || s.size() > 18 || s.find_first_not_of("0123456789") != std::string::npos) return false;
  *out = std::stoull(s);
  return true;
}

bool PlainName(const std::string& s) {
  return !s.empty() && s[0] != '.' && s.find_first_not_of("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.-_") == std::string::npos;
}

std::string HashFile(const fs::path& p) {
  std::ifstream f(p, std::ios::binary);
  if (!f) return "";
  Sha256 h;
  std::vector<char> b(1 << 20);
  while (f.read(b.data(), std::streamsize(b.size())), f.gcount() > 0) h.Add(b.data(), size_t(f.gcount()));
  return h.Hex();
}

int Compare(const std::string& a, const std::string& b) {
  size_t i = 0, k = 0;
  while (i < a.size() || k < b.size()) {
    uint64_t x = 0, y = 0;
    for (; i < a.size() && a[i] != '.'; ++i) if (a[i] >= '0' && a[i] <= '9') x = x * 10 + uint64_t(a[i] - '0');
    for (; k < b.size() && b[k] != '.'; ++k) if (b[k] >= '0' && b[k] <= '9') y = y * 10 + uint64_t(b[k] - '0');
    if (x != y) return x < y ? -1 : 1;
    ++i, ++k;
  }
  return 0;
}

bool GetText(const std::string& url, size_t most, std::string* out, const std::atomic<bool>& stop) {
  net::Get g;
  out->clear();
  if (!g.Open(url)) return false;
  char b[65536];
  for (int n; (n = g.Read(b, sizeof(b))) != 0;) {
    if (n < 0 || stop || out->size() + size_t(n) > most) return false;
    out->append(b, size_t(n));
  }
  return true;
}

bool ParseLatest(const std::string& text, Latest* out) {
  *out = {};
  std::istringstream f(text);
  std::string line;
  if (!std::getline(f, line) || line.rfind("llamasoft-museum-latest\t", 0) != 0) return false;
  out->known = line == "llamasoft-museum-latest\t1";
  while (std::getline(f, line)) {
    const auto v = Split(line);
    if (v[0] == "version" && v.size() == 2) out->version = v[1];
    else if (v[0] == "tag" && v.size() == 2) out->tag = v[1];
    else if (v[0] == "files" && v.size() == 3) out->files = v;
    else if (v[0] == "apk" && v.size() == 4) out->apk = v;
    else if (v[0] == "new" && v.size() == 2 && out->notes.size() < 12) out->notes.push_back(v[1]);
  }
  return PlainName(out->version);
}

}  // namespace update
