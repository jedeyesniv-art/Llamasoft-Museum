// own_music.cpp - see own_music.h.
#define _CRT_SECURE_NO_WARNINGS
#include "own_music.h"

#include <algorithm>
#include <cctype>
#include <cstdlib>
#include <cstring>
#include <fstream>
#include <map>

// (miniaudio's MP3, FLAC and WAV readers alone, private to this file: the programs it is in have a miniaudio of their own,
// some without its decoders)
#define NOMINMAX
#define MA_API static
#define ma_android_sdk_version own_music_android_sdk_version   // (Android: the one function it leaves public)
#define MA_NO_DEVICE_IO
#define MA_NO_THREADING
#define MA_NO_ENCODING
#define MA_NO_GENERATION
#define MA_NO_ENGINE
#define MA_NO_NODE_GRAPH
#define MA_NO_RESOURCE_MANAGER
#define MINIAUDIO_IMPLEMENTATION
#if defined(__clang__)
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Weverything"
#endif
#include "miniaudio.h"
#if defined(__clang__)
#pragma clang diagnostic pop
#endif

namespace musicbox {
namespace {

namespace fs = std::filesystem;
using Bytes = std::vector<uint8_t>;

// (never path::string(): it throws where a name has a letter the PC's code page hasn't)
std::string U8(const fs::path& p) {
  const auto s = p.u8string();
  return std::string(s.begin(), s.end());
}
std::string Lower(std::string s) {
  for (char& c : s) c = char(tolower(static_cast<unsigned char>(c)));
  return s;
}
std::string Trim(const std::string& s) {
  const size_t a = s.find_first_not_of(" \t\r\n"), b = s.find_last_not_of(" \t\r\n");
  return a == std::string::npos ? std::string() : s.substr(a, b - a + 1);
}
std::string Clean(std::string s) {   // (one line of the box's list: no tabs, no line ends)
  for (char& c : s) if (static_cast<unsigned char>(c) < 32) c = ' ';
  return Trim(s);
}
void Utf8(std::string& out, uint32_t c) {
  if (c < 0x80) out += char(c);
  else if (c < 0x800) out += char(0xC0 | c >> 6), out += char(0x80 | (c & 63));
  else if (c < 0x10000) out += char(0xE0 | c >> 12), out += char(0x80 | (c >> 6 & 63)), out += char(0x80 | (c & 63));
  else out += char(0xF0 | c >> 18), out += char(0x80 | (c >> 12 & 63)), out += char(0x80 | (c >> 6 & 63)), out += char(0x80 | (c & 63));
}
uint32_t B32(const uint8_t* p) { return uint32_t(p[0]) << 24 | p[1] << 16 | p[2] << 8 | p[3]; }
uint32_t L32(const uint8_t* p) { return uint32_t(p[3]) << 24 | p[2] << 16 | p[1] << 8 | p[0]; }
uint32_t Safe32(const uint8_t* p) { return uint32_t(p[0] & 127) << 21 | (p[1] & 127) << 14 | (p[2] & 127) << 7 | (p[3] & 127); }

Bytes Head(const fs::path& p, size_t most) {
  std::ifstream f(p, std::ios::binary);
  Bytes b(most);
  f.read(reinterpret_cast<char*>(b.data()), std::streamsize(most));
  b.resize(size_t(f.gcount()));
  return b;
}

struct Tags { std::string title; int disc = 0, number = 0; double secs = 0; };

std::string Id3Text(const uint8_t* p, size_t n) {   // (its first byte: Latin-1, UTF-16 with a mark, UTF-16 BE, UTF-8)
  std::string out;
  if (n < 2) return out;
  const int how = p[0];
  ++p, --n;
  if (how == 0) { for (size_t i = 0; i < n && p[i]; ++i) Utf8(out, p[i]); return out; }
  if (how == 3) { for (size_t i = 0; i < n && p[i]; ++i) out += char(p[i]); return out; }
  bool big = how == 2;
  size_t i = 0;
  if (n >= 2 && how == 1) {
    if (p[0] == 0xFE && p[1] == 0xFF) big = true, i = 2;
    else if (p[0] == 0xFF && p[1] == 0xFE) i = 2;
  }
  for (; i + 1 < n; i += 2) {
    uint32_t c = big ? p[i] << 8 | p[i + 1] : p[i + 1] << 8 | p[i];
    if (!c) break;
    if (c >= 0xD800 && c < 0xDC00 && i + 3 < n) {
      const uint32_t d = big ? p[i + 2] << 8 | p[i + 3] : p[i + 3] << 8 | p[i + 2];
      c = 0x10000 + ((c - 0xD800) << 10) + (d - 0xDC00), i += 2;
    }
    Utf8(out, c);
  }
  return out;
}

void Mp3Tags(const fs::path& p, uint64_t size, Tags& t) {
  Bytes b = Head(p, 10);
  size_t at = 0;
  if (b.size() == 10 && !memcmp(b.data(), "ID3", 3)) {
    const int ver = b[3];
    const size_t len = Safe32(&b[6]);
    at = 10 + len;
    b = Head(p, std::min<size_t>(at, 1 << 20) + 4096);   // (the words come before the picture, all but always)
    size_t i = 10;
    const size_t id = ver == 2 ? 3 : 4, head = ver == 2 ? 6 : 10;
    while (i + head < std::min(b.size(), at) && b[i]) {
      const size_t n = ver == 2 ? size_t(b[i + 3] << 16 | b[i + 4] << 8 | b[i + 5]) : ver == 4 ? Safe32(&b[i + 4]) : B32(&b[i + 4]);
      const std::string k(reinterpret_cast<const char*>(&b[i]), id);
      if (n > b.size() || i + head + n > b.size()) break;
      const uint8_t* v = &b[i + head];
      if (k == "TIT2" || k == "TT2") t.title = Clean(Id3Text(v, n));
      if (k == "TRCK" || k == "TRK") t.number = atoi(Id3Text(v, n).c_str());
      if (k == "TPOS" || k == "TPA") t.disc = atoi(Id3Text(v, n).c_str());
      i += head + n;
    }
  }
  // its length: the first frame's Xing count, else the bytes at that frame's rate
  std::ifstream f(p, std::ios::binary);
  f.seekg(std::streamoff(at));
  Bytes a(8192);
  f.read(reinterpret_cast<char*>(a.data()), 8192);
  a.resize(size_t(f.gcount()));
  for (size_t i = 0; i + 200 < a.size(); ++i) {
    if (a[i] != 0xFF || (a[i + 1] & 0xE6) != 0xE2) continue;   // (layer III)
    const int v = a[i + 1] >> 3 & 3, br = a[i + 2] >> 4, sr = a[i + 2] >> 2 & 3;
    if (v == 1 || br == 0 || br == 15 || sr == 3) continue;
    static const int k1[] = {0, 32, 40, 48, 56, 64, 80, 96, 112, 128, 160, 192, 224, 256, 320}, k2[] = {0, 8, 16, 24, 32, 40, 48, 56, 64, 80, 96, 112, 128, 144, 160};
    static const int kr[] = {44100, 48000, 32000};
    const int rate = kr[sr] >> (v == 3 ? 0 : v == 2 ? 1 : 2), kbps = v == 3 ? k1[br] : k2[br], each = v == 3 ? 1152 : 576;
    const bool mono = (a[i + 3] >> 6) == 3;
    const size_t x = i + 4 + (v == 3 ? (mono ? 17 : 32) : (mono ? 9 : 17));
    if ((!memcmp(&a[x], "Xing", 4) || !memcmp(&a[x], "Info", 4)) && (a[x + 7] & 1)) t.secs = double(B32(&a[x + 8])) * each / rate;
    else t.secs = double(size - std::min<uint64_t>(size, at)) * 8 / (kbps * 1000.0);
    break;
  }
}

void Comments(const uint8_t* p, size_t n, Tags& t) {   // (Vorbis comments: FLAC's and Ogg's)
  size_t at = 4 + (n >= 4 ? L32(p) : 0);
  if (n < 8 || at + 4 > n) return;
  uint32_t many = L32(p + at);
  for (at += 4; many-- && at + 4 <= n;) {
    const size_t len = L32(p + at);
    at += 4;
    if (len > n - at) return;
    const std::string s(reinterpret_cast<const char*>(p + at), len);
    const std::string k = Lower(s.substr(0, s.find('=')));
    const std::string v = s.find('=') == std::string::npos ? "" : s.substr(s.find('=') + 1);
    if (k == "title") t.title = Clean(v);
    if (k == "tracknumber") t.number = atoi(v.c_str());
    if (k == "discnumber") t.disc = atoi(v.c_str());
    at += len;
  }
}

void FlacTags(const fs::path& p, Tags& t) {
  const Bytes b = Head(p, 1 << 18);
  if (b.size() < 42 || memcmp(b.data(), "fLaC", 4)) return;
  for (size_t i = 4; i + 4 <= b.size();) {
    const int kind = b[i] & 127;
    const size_t n = size_t(b[i + 1]) << 16 | b[i + 2] << 8 | b[i + 3];
    const uint8_t* v = b.data() + i + 4;
    if (i + 4 + n > b.size()) return;
    if (kind == 0 && n >= 18) {
      const uint32_t rate = uint32_t(v[10]) << 12 | v[11] << 4 | v[12] >> 4;
      const uint64_t samples = uint64_t(v[13] & 15) << 32 | B32(v + 14);
      if (rate) t.secs = double(samples) / rate;
    }
    if (kind == 4) Comments(v, n, t);
    if (b[i] & 128) return;
    i += 4 + n;
  }
}

void OggTags(const fs::path& p, uint64_t size, Tags& t) {
  const Bytes b = Head(p, 1 << 17);
  if (b.size() < 58 || memcmp(b.data(), "OggS", 4)) return;
  // (the pages' bodies end to end: the comment packet may run over several)
  Bytes body;
  for (size_t i = 0; i + 27 <= b.size() && !memcmp(&b[i], "OggS", 4);) {
    const size_t segs = b[i + 26];
    if (i + 27 + segs > b.size()) break;
    size_t n = 0;
    for (size_t k = 0; k < segs; ++k) n += b[i + 27 + k];
    const size_t from = i + 27 + segs, to = std::min(b.size(), from + n);
    body.insert(body.end(), b.begin() + std::ptrdiff_t(from), b.begin() + std::ptrdiff_t(to));
    i = from + n;
  }
  if (body.size() < 37 || memcmp(&body[1], "vorbis", 6)) return;
  const uint32_t rate = L32(&body[12]);
  if (!memcmp(&body[30], "\3vorbis", 7)) Comments(&body[37], body.size() - 37, t);
  // its last page's place in the song = its length
  std::ifstream f(p, std::ios::binary);
  const uint64_t tail = std::min<uint64_t>(size, 65536);
  f.seekg(std::streamoff(size - tail));
  Bytes e(static_cast<size_t>(tail));
  f.read(reinterpret_cast<char*>(e.data()), std::streamsize(tail));
  for (size_t i = e.size() < 27 ? 0 : e.size() - 26; i-- > 0;)
    if (!memcmp(&e[i], "OggS", 4)) {
      if (rate) t.secs = double(uint64_t(L32(&e[i + 10])) << 32 | L32(&e[i + 6])) / rate;
      break;
    }
}

void WavTags(const fs::path& p, uint64_t size, Tags& t) {
  const Bytes b = Head(p, 4096);
  if (b.size() < 44 || memcmp(b.data(), "RIFF", 4)) return;
  uint32_t per = 0;
  for (size_t i = 12; i + 8 <= b.size();) {
    const uint32_t n = L32(&b[i + 4]);
    if (!memcmp(&b[i], "fmt ", 4) && i + 20 <= b.size()) per = L32(&b[i + 16]);
    if (!memcmp(&b[i], "data", 4)) {
      if (per) t.secs = double(std::min<uint64_t>(n, size - i - 8)) / per;
      return;
    }
    i += 8 + size_t(n) + (n & 1);
  }
}

// "07 - Such Things - Somebody", "1-07 Such Things", "07. Such Things" -> its number, its title.
void FromName(const std::string& stem, Tags& t) {
  size_t i = 0;
  while (i < stem.size() && isdigit(static_cast<unsigned char>(stem[i]))) ++i;
  std::string rest = stem;
  int number = 0;
  if (i > 0 && i <= 3 && i < stem.size() && strchr(" .-_)", stem[i])) {
    number = atoi(stem.substr(0, i).c_str());
    size_t k = i;
    if (stem[i] == '-' && i + 1 < stem.size() && isdigit(static_cast<unsigned char>(stem[i + 1]))) {   // (disc-track)
      if (!t.disc) t.disc = number;
      number = atoi(stem.c_str() + i + 1);
      for (k = i + 1; k < stem.size() && isdigit(static_cast<unsigned char>(stem[k]));) ++k;
    }
    k = stem.find_first_not_of(" .-_)", k);
    if (k != std::string::npos) rest = stem.substr(k);
    else number = 0;
  }
  if (!t.number) t.number = number;
  if (t.title.empty()) {
    if (number && rest.rfind(" - ") != std::string::npos) rest = rest.substr(0, rest.rfind(" - "));   // (... - the artist)
    if (rest.find(' ') == std::string::npos) std::replace(rest.begin(), rest.end(), '_', ' ');
    t.title = Clean(rest);
  }
}

bool IsHeartOfNeon(const std::string& name) {
  const std::string s = Lower(name);
  return s.find("heart of neon") != std::string::npos || s.find("heartofneon") != std::string::npos;
}

struct One { Track track; int disc, number; std::string name; };

std::string Same(const std::string& title) {   // (a title's letters and digits alone: one song by two spellings)
  std::string s;
  for (char c : Lower(title)) if (isalnum(static_cast<unsigned char>(c)) || (c & 0x80)) s += c;
  return s;
}

void Gather(const fs::path& top, std::map<std::string, std::pair<std::string, std::vector<One>>>& albums) {
  std::error_code ec;
  if (!fs::is_directory(top, ec)) return;
  std::vector<fs::path> files;
  for (fs::recursive_directory_iterator it(top, fs::directory_options::skip_permission_denied, ec), end; !ec && it != end; it.increment(ec)) {
    std::error_code e2;
    if (it->is_regular_file(e2) && U8(it->path().filename()).rfind("._", 0) != 0) files.push_back(it->path());   // (not a Mac's own)
    if (files.size() > 20000) break;
  }
  std::sort(files.begin(), files.end());
  for (const fs::path& p : files) {
    const std::string ext = Lower(U8(p.extension()));
    if (ext != ".mp3" && ext != ".wav" && ext != ".ogg" && ext != ".flac") continue;
    std::string album;
    for (const fs::path& part : p.parent_path().lexically_relative(top)) if (U8(part) != ".") album += (album.empty() ? "" : " - ") + Clean(U8(part));
    if (album.empty()) album = "Your music";
    if (IsHeartOfNeon(album)) album = "Heart of Neon";
    auto& a = albums[Lower(album)];
    if (a.first.empty()) a.first = album;
    std::error_code e2;
    const uint64_t size = fs::file_size(p, e2);
    if (e2 || size < 1024) continue;
    Tags t;
    if (ext == ".mp3") Mp3Tags(p, size, t);
    else if (ext == ".flac") FlacTags(p, t);
    else if (ext == ".ogg") OggTags(p, size, t);
    else WavTags(p, size, t);
    if (ext == ".mp3" && t.secs <= 0) continue;   // (no sound in it)
    FromName(U8(p.stem()), t);
    bool have = false;
    for (const One& o : a.second) have |= Same(o.track.title) == Same(t.title) && o.disc == t.disc && (!o.number || !t.number || o.number == t.number);
    if (have) continue;
    One o{{}, t.disc, t.number, Lower(U8(p.filename()))};
    o.track.title = t.title, o.track.file = p, o.track.secs = t.secs;
    a.second.push_back(o);
  }
}

}  // namespace

fs::path GameFilesFolder(const fs::path& library) {
  std::error_code ec;
  const fs::path lib = fs::absolute(library, ec).lexically_normal();
  const fs::path in = lib.has_filename() ? lib : lib.parent_path();
  const bool play = Lower(U8(in.filename())) == "library";   // (a play folder's Collection\library; else the source tree)
  const fs::path base = play ? in.parent_path() : in / "build";
  std::ifstream f(base / "userdata" / "launcher_settings.txt");
  std::string line;
  while (std::getline(f, line)) {
    const size_t eq = line.find('=');
    if (eq == std::string::npos || Trim(line.substr(0, eq)) != "game_files") continue;
    const std::string v = Trim(line.substr(eq + 1));
    const fs::path p = fs::u8path(v);   // (C++17 too: Neon Rev)
    if (!v.empty() && fs::is_directory(p, ec)) return p;
  }
  for (const fs::path& p : {base / "Game Files", base.parent_path() / "Game Files"})   // (Android's is beside the programs)
    if (fs::is_directory(p, ec)) return p;
  return {};
}

std::vector<Album> OwnAlbums(const fs::path& library) {
  std::map<std::string, std::pair<std::string, std::vector<One>>> found;
  Gather(library / "Music", found);
  if (const fs::path g = GameFilesFolder(library); !g.empty()) Gather(g / "Music", found);
  std::vector<Album> out;
  for (auto& [key, a] : found) {
    if (a.second.empty()) continue;
    std::stable_sort(a.second.begin(), a.second.end(), [](const One& x, const One& y) {
      if (x.disc != y.disc) return x.disc < y.disc;
      if ((x.number > 0) != (y.number > 0)) return x.number > 0;
      return x.number != y.number ? x.number < y.number : x.name < y.name;
    });
    const bool heart = key == "heart of neon";
    uint32_t h = 2166136261u;   // (the album's id: letters and digits, the same every time)
    for (char c : key) h = (h ^ static_cast<unsigned char>(c)) * 16777619u;
    char id[24];
    std::snprintf(id, sizeof id, "own%08x", unsigned(h));
    Album al{heart ? "heartofneon" : id, a.first, heart ? "Tony Longworth & d0kk - the album: tonylongworth.bandcamp.com" : "Your own music", {}};
    for (One& o : a.second) al.tracks.push_back(std::move(o.track));
    if (heart) out.insert(out.begin(), std::move(al));   // (the film's before the player's own)
    else out.push_back(std::move(al));
  }
  return out;
}

bool DecodeFile(const Bytes& b, std::vector<int16_t>& stereo, int& rate) {
  ma_decoder_config c = ma_decoder_config_init(ma_format_s16, 2, 0);
  ma_decoder d;
  if (ma_decoder_init_memory(b.data(), b.size(), &c, &d) != MA_SUCCESS) return false;
  rate = int(d.outputSampleRate);
  stereo.clear();
  for (;;) {
    const size_t at = stereo.size();
    stereo.resize(at + 65536 * 2);
    ma_uint64 got = 0;
    const ma_result r = ma_decoder_read_pcm_frames(&d, stereo.data() + at, 65536, &got);
    stereo.resize(at + size_t(got) * 2);
    if (r != MA_SUCCESS || got == 0) break;
  }
  ma_decoder_uninit(&d);
  return !stereo.empty();
}

}  // namespace musicbox
