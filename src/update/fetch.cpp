// fetch.cpp - see fetch.h; and the list itself (update.h Parse).
#include "update/fetch.h"

#include <zlib.h>

#include <algorithm>
#include <chrono>
#include <fstream>
#include <sstream>
#include <thread>

#include "update/latest.h"
#include "update/net.h"
#include "update/sha256.h"

namespace fs = std::filesystem;

namespace update {

bool Allowed(const std::string& path) {
  if (path.empty() || path.size() > 400 || path[0] == '/' || path.find_first_of("\\:*?\"<>|\r\n\t") != std::string::npos)
    return false;
  std::string low = path;
  for (char& c : low) c = c >= 'A' && c <= 'Z' ? char(c + 32) : c;
  if (low.rfind("game files", 0) == 0 || low.rfind("collection/update/", 0) == 0) return false;
  std::istringstream s(low);
  for (std::string part; std::getline(s, part, '/');)
    if (part.empty() || part == "." || part == ".." || part == "userdata" || part.back() == '.' || part.back() == ' ') return false;
  return low.back() != '/';
}

bool Parse(const std::string& text, List* out) {
  *out = {};
  std::istringstream f(text);
  std::string line;
  if (!std::getline(f, line) || line != "llamasoft-museum-files\t1") return false;
  while (std::getline(f, line)) {
    if (line.empty()) continue;
    const auto v = Split(line);
    if (v[0] == "version" && v.size() == 2) out->version = v[1];
    else if (v[0] == "edition" && v.size() == 2) out->edition = v[1];
    else if (v[0] == "zip" && v.size() == 2) out->zip = v[1];
    else if (v[0] == "file" && v.size() == 7) {
      File x;
      uint64_t method = 0;
      if (!Number(v[1], &x.size) || v[2].size() != 64 || !Number(v[3], &x.at) || !Number(v[4], &x.packed) ||
          !Number(v[5], &method) || (method != 0 && method != 8) || !Allowed(v[6]))
        return false;
      x.sha = v[2], x.method = int(method);
      out->files[v[6]] = x;
    } else return false;
  }
  return PlainName(out->version) && PlainName(out->edition) && !out->files.empty();
}

constexpr uint64_t kGap = 256 * 1024;   // pieces of the zip this near each other come in one request

static bool Say(std::string* why, const char* what) { *why = what; return false; }

bool FetchPieces(const std::string& url, const std::vector<Piece>& want, std::atomic<uint64_t>& got, const std::atomic<bool>& stop, std::string* why) {
  if (want.empty()) return true;
  std::vector<uint8_t> in(256 * 1024), out(256 * 1024);
  size_t i = 0;
  int tries = 0;
  std::error_code ec;
  *why = "the download stopped";
  while (i < want.size()) {
    if (stop) return false;
    if (tries > 0) {   // (1, 2, 4, 8 s)
      for (int k = 0; k < 10 << (tries - 1); ++k) {
        if (stop) return false;
        std::this_thread::sleep_for(std::chrono::milliseconds(100));
      }
    }
    size_t last = i;   // the files got in one go
    uint64_t end = want[i].file.at + want[i].file.packed;
    while (last + 1 < want.size()) {
      const File& x = want[last + 1].file;
      if (x.at < end || x.at - end > kGap) break;
      end = x.at + x.packed;
      ++last;
    }
    uint64_t pos = want[i].file.at;
    net::Get g;
    size_t have = 0, used = 0;
    const bool empty = end == pos;   // (nothing but empty files)
    bool ok = empty || g.Open(url, pos, end - pos);
    if (!ok && g.status() == 200) return Say(why, "the server cannot send a part of a file");
    for (; ok && i <= last; ++i) {
      const File& x = want[i].file;
      const uint64_t started = got;
      const fs::path& at = want[i].to;
      std::ofstream f(at, std::ios::binary | std::ios::trunc);
      z_stream z{};
      if (x.method == 8 && inflateInit2(&z, -MAX_WBITS) != Z_OK) return Say(why, "out of memory");
      Sha256 h;
      uint64_t left = x.packed, made = 0;
      while (ok && (left || pos < x.at)) {
        if (used == have) {
          const int n = stop ? -1 : g.Read(in.data(), int(in.size()));
          if (n <= 0) { ok = false; break; }
          have = size_t(n), used = 0;
        }
        if (pos < x.at) {   // (what lies between two files)
          const size_t k = size_t(std::min<uint64_t>(x.at - pos, have - used));
          used += k, pos += k;
          continue;
        }
        const size_t k = size_t(std::min<uint64_t>(left, have - used));
        if (x.method == 0) {
          f.write(reinterpret_cast<const char*>(&in[used]), std::streamsize(k)), h.Add(&in[used], k), made += k;
        } else {
          z.next_in = &in[used], z.avail_in = uInt(k);
          do {
            z.next_out = out.data(), z.avail_out = uInt(out.size());
            const int r = inflate(&z, Z_NO_FLUSH);
            const size_t n = out.size() - z.avail_out;
            f.write(reinterpret_cast<const char*>(out.data()), std::streamsize(n)), h.Add(out.data(), n), made += n;
            if (r != Z_OK && r != Z_STREAM_END && r != Z_BUF_ERROR) ok = false;
            if (r == Z_STREAM_END) break;
          } while (ok && made <= x.size && (z.avail_in || z.avail_out == 0));
        }
        used += k, pos += k, left -= k, got += k;
      }
      if (x.method == 8) inflateEnd(&z);
      f.close();
      if (ok && f.fail()) return Say(why, "could not write to the disk");
      if (ok && (made != x.size || h.Hex() != x.sha)) ok = false, *why = "a file came damaged: " + want[i].name;
      if (!ok) {
        got = started;
        fs::remove(at, ec);
        break;
      }
      tries = 0;
    }
    if (!ok && ++tries > 4) return false;
  }
  return true;
}

}  // namespace update
