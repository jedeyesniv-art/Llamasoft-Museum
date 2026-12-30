// albums.cpp - see albums.h: where each game keeps its music, and how to read it (moved out of musicbox.cpp 2026-12-29,
// when the light synths got their music player: player.h).
#define _CRT_SECURE_NO_WARNINGS   // (getenv)
#include "albums.h"
#include "own_music.h"

#include <algorithm>
#include <cctype>
#include <cstdlib>
#include <cstring>
#include <fstream>

extern "C" {
#include <formats/rmodtracker.h>
}
#define STB_VORBIS_HEADER_ONLY
#include "stb_vorbis.c"

namespace musicbox {

// wma_win.cpp: Windows Media through Windows' own decoder (elsewhere there is none, and no game that needs it).
bool CanDecodeWma();
bool DecodeWma(const uint8_t* data, size_t size, int channels, int rate, int align, int bytes_s, std::vector<int16_t>& stereo);

namespace {

namespace fs = std::filesystem;
using Bytes = std::vector<uint8_t>;

uint32_t U32(const uint8_t* p) { return p[0] | p[1] << 8 | p[2] << 16 | uint32_t(p[3]) << 24; }
uint16_t U16(const uint8_t* p) { return uint16_t(p[0] | p[1] << 8); }
int16_t S16(const uint8_t* p) { return int16_t(U16(p)); }

Bytes ReadAt(const fs::path& file, uint64_t off, uint64_t size) {
  std::ifstream f(file, std::ios::binary);
  Bytes b;
  if (!f) return b;
  if (size == 0) {
    f.seekg(0, std::ios::end);
    size = uint64_t(f.tellg()) - off;
  }
  b.resize(size_t(size));
  f.seekg(std::streamoff(off));
  f.read(reinterpret_cast<char*>(b.data()), std::streamsize(size));
  b.resize(size_t(f.gcount()));
  return b;
}

std::string Lower(std::string s) {
  for (char& c : s) c = char(tolower(static_cast<unsigned char>(c)));
  return s;
}

// A file's name as a title: "07FutureTense" -> "Future Tense", "Nix-Dogma_2" -> "Nix Dogma 2".
std::string Pretty(std::string s) {
  if (s.size() > 2 && isdigit(static_cast<unsigned char>(s[0])) && isdigit(static_cast<unsigned char>(s[1])) && atoi(s.substr(0, 2).c_str()) <= 12)
    s = s.substr(2);   // (Tempest 4000's track numbers, 01 .. 12 - not the "20" of "2000DubM")
  std::string out;
  for (size_t i = 0; i < s.size(); i++) {
    const unsigned char c = static_cast<unsigned char>(s[i]);
    const unsigned char prev = i ? static_cast<unsigned char>(s[i - 1]) : 0;
    const unsigned char next = i + 1 < s.size() ? static_cast<unsigned char>(s[i + 1]) : 0;
    if (c == '_' || c == '-') { out += ' '; continue; }
    if (i && isupper(c) && (islower(prev) || ((isdigit(prev) || isupper(prev)) && islower(next)))) out += ' ';
    out += char(c);
  }
  if (!out.empty()) out[0] = char(toupper(static_cast<unsigned char>(out[0])));
  return out;
}

// ---------------------------------------------------------------------------------------------- .larch
// Llamasoft's archive (Polybius, Moose Life, Minotaur Arcade): every byte XORed with a 512-byte pattern, the same
// one over and over. Inside, entry after entry: a name (128 UTF-16 characters), five words (the first: a file's
// length / a folder's count; the second: top bit set = a folder), then a file's bytes. The pattern is read off the
// archive itself - a stretch of nothing (digital silence, an empty name) shows it bare, and it is by far the most
// common block that comes twice running.
struct Larch {
  fs::path file;
  uint8_t key[512] = {};
  bool ok = false;

  explicit Larch(const fs::path& p) : file(p) {
    std::ifstream f(p, std::ios::binary);
    if (!f) return;
    // (a block that comes twice running is the pattern over something constant; the one over NOTHING turns the
    // archive's first bytes into its mark and its root's name, "/")
    std::string prev, block(512, '\0'), head(16, '\0');
    if (!f.read(head.data(), 16)) return;
    f.seekg(0);
    static const uint8_t kMark[4] = {0xea, 0x4b, 0x1f, 0x9f};
    for (int i = 0; i < (512 << 20) / 512 && f.read(block.data(), 512); i++) {
      if (block == prev) {
        bool fits = true;
        for (int k = 0; k < 4; k++) fits &= uint8_t(head[k] ^ block[k]) == kMark[k];
        fits &= uint8_t(head[8] ^ block[8]) == '/' && head[9] == block[9] && head[10] == block[10];
        if (fits) {
          memcpy(key, block.data(), 512);
          ok = true;
          return;
        }
      }
      prev = block;
    }
  }

  Bytes Read(uint64_t off, uint64_t size) const {
    Bytes b = ReadAt(file, off, size);
    for (size_t i = 0; i < b.size(); i++) b[i] ^= key[(off + i) & 511];
    return b;
  }

  // Every file in it: name, where, how long.
  struct Entry { std::string name; uint64_t off, size; };
  std::vector<Entry> Files() const {
    std::vector<Entry> out;
    std::error_code ec;
    const uint64_t total = fs::file_size(file, ec);
    uint64_t off = 8;
    while (ok && off + 276 <= total) {
      const Bytes r = Read(off, 276);
      if (r.size() < 276) break;
      std::string name;
      for (int i = 0; i < 256 && (r[i] || r[i + 1]); i += 2) name += r[i + 1] ? '?' : char(r[i]);
      if (name.empty()) break;
      off += 276;
      if (U32(&r[260]) & 0x80000000u) continue;   // a folder: its entries follow
      const uint64_t size = U32(&r[256]);
      out.push_back({name, off, size});
      off += size;
    }
    return out;
  }
};

// ---------------------------------------------------------------------------------------------- finding the games

std::vector<fs::path> g_steam;   // every steamapps/common
fs::path g_root;

}  // namespace

void SetRoot(const fs::path& root) { g_root = root; }

void FindSteam(std::vector<fs::path> given) {
  g_steam.clear();
  std::vector<fs::path> roots = std::move(given);
  if (roots.empty()) {
    for (const char* v : {"ProgramFiles(x86)", "ProgramFiles"})
      if (const char* e = getenv(v)) roots.push_back(fs::path(e) / "Steam");
    roots.push_back("C:/Program Files (x86)/Steam");
    if (const char* h = getenv("HOME")) {
      roots.push_back(fs::path(h) / ".steam/steam");
      roots.push_back(fs::path(h) / ".local/share/Steam");
    }
  }
  std::vector<fs::path> all;
  for (const fs::path& r : roots) {
    all.push_back(r);
    std::ifstream f(r / "steamapps" / "libraryfolders.vdf");
    std::string line;
    while (std::getline(f, line)) {
      const size_t k = line.find("\"path\"");
      if (k == std::string::npos) continue;
      const size_t a = line.find('"', k + 6), b = a == std::string::npos ? a : line.find('"', a + 1);
      if (b == std::string::npos) continue;
      std::string p = line.substr(a + 1, b - a - 1), q;
      for (size_t i = 0; i < p.size(); i++) q += (p[i] == '\\' && i + 1 < p.size() && p[i + 1] == '\\') ? p[++i] : p[i];
      all.push_back(q);
    }
  }
  std::error_code ec;
  for (const fs::path& r : all) {
    const fs::path c = r / "steamapps" / "common";
    if (fs::is_directory(c, ec) && std::find(g_steam.begin(), g_steam.end(), c) == g_steam.end()) g_steam.push_back(c);
  }
}

namespace {

fs::path SteamGame(const char* folder) {
  std::error_code ec;
  for (const fs::path& c : g_steam)
    if (fs::is_directory(c / folder, ec)) return c / folder;
  return {};
}

std::vector<fs::path> FilesIn(const fs::path& dir, const char* ext, bool deep = false) {
  std::vector<fs::path> out;
  std::error_code ec;
  if (!fs::is_directory(dir, ec)) return out;
  auto take = [&](const fs::directory_entry& e) {
    if (e.is_regular_file(ec) && Lower(e.path().extension().string()) == ext) out.push_back(e.path());
  };
  if (deep) for (const auto& e : fs::recursive_directory_iterator(dir, ec)) take(e);
  else for (const auto& e : fs::directory_iterator(dir, ec)) take(e);
  std::sort(out.begin(), out.end());
  return out;
}

// ---------------------------------------------------------------------------------------------- WAV in

struct Wav {
  int tag = 0, channels = 0, rate = 0, bytes_s = 0, align = 0, bits = 0, block_samples = 0;
  size_t data = 0, size = 0;   // the samples: where in the bytes, how many bytes
  std::vector<int16_t> coefs;  // (MS-ADPCM: its own table)
  bool ok = false;
};

// The head of a WAV (its first bytes are enough when the data chunk comes early; `total` = the whole file's size).
Wav WavHead(const Bytes& b, uint64_t total) {
  Wav w;
  if (b.size() < 12 || memcmp(b.data(), "RIFF", 4) || memcmp(&b[8], "WAVE", 4)) return w;
  size_t at = 12;
  while (at + 8 <= b.size()) {
    const uint32_t n = U32(&b[at + 4]);
    if (!memcmp(&b[at], "fmt ", 4) && at + 8 + 16 <= b.size()) {
      const uint8_t* f = &b[at + 8];
      w.tag = U16(f);
      w.channels = U16(f + 2);
      w.rate = int(U32(f + 4));
      w.bytes_s = int(U32(f + 8));
      w.align = U16(f + 12);
      w.bits = U16(f + 14);
      if (w.tag == 0xFFFE && n >= 26 && at + 8 + 26 <= b.size()) w.tag = U16(f + 24);   // (extensible: the real format)
      if (w.tag == 2 && n >= 22 && at + 8 + 22 <= b.size()) {
        w.block_samples = U16(f + 18);
        const int k = U16(f + 20);
        for (int i = 0; i < k * 2 && at + 8 + 22 + size_t(i) * 2 + 2 <= b.size(); i++) w.coefs.push_back(S16(f + 22 + i * 2));
      }
    } else if (!memcmp(&b[at], "data", 4)) {
      w.data = at + 8;
      w.size = size_t(std::min<uint64_t>(n, total > w.data ? total - w.data : 0));
      break;
    }
    at += 8 + n + (n & 1);
  }
  w.ok = w.data && w.channels >= 1 && w.channels <= 2 && w.rate > 0 && w.align > 0 &&
         ((w.tag == 1 && (w.bits == 8 || w.bits == 16 || w.bits == 24 || w.bits == 32)) || (w.tag == 3 && w.bits == 32) || w.tag == 2 || w.tag == 0x161);
  return w;
}

double WavSeconds(const Wav& w) {
  if (!w.ok) return 0;
  if (w.tag == 0x161) return w.bytes_s > 0 ? double(w.size) / w.bytes_s : 0;
  if (w.tag == 2) {
    const int per = w.block_samples ? w.block_samples : (w.align - 7 * w.channels) * 8 / (4 * w.channels) + 2;
    return double(w.size / w.align) * per / w.rate;
  }
  return double(w.size) / w.align / w.rate;
}

int16_t Clip(int v) { return int16_t(v < -32768 ? -32768 : v > 32767 ? 32767 : v); }

// Any of our WAVs to interleaved stereo int16.
bool WavDecode(const Bytes& b, std::vector<int16_t>& out, int& rate) {
  const Wav w = WavHead(b, b.size());
  if (!w.ok || w.data + w.size > b.size()) return false;
  rate = w.rate;
  const uint8_t* d = &b[w.data];
  const int ch = w.channels;
  if (w.tag == 0x161) return DecodeWma(d, w.size, ch, w.rate, w.align, w.bytes_s, out);
  auto put = [&](int l, int r) { out.push_back(Clip(l)); out.push_back(Clip(r)); };
  if (w.tag == 1 || w.tag == 3) {
    const int bytes = w.bits / 8;
    const size_t frames = w.size / (size_t(bytes) * ch);
    out.reserve(frames * 2);
    auto one = [&](const uint8_t* p) -> int {
      switch (w.bits) {
        case 8: return (int(*p) - 128) << 8;
        case 16: return S16(p);
        case 24: return int(int32_t(p[0] << 8 | p[1] << 16 | uint32_t(p[2]) << 24) >> 16);
        default:
          if (w.tag == 3) { float f; memcpy(&f, p, 4); return int(f * 32767.0f); }
          return int(int32_t(U32(p)) >> 16);
      }
    };
    for (size_t i = 0; i < frames; i++) {
      const uint8_t* p = d + i * size_t(bytes) * ch;
      const int l = one(p);
      put(l, ch == 2 ? one(p + bytes) : l);
    }
    return true;
  }
  // MS-ADPCM (Tempest 4000): blocks of `align` bytes - per channel a predictor, a step, two samples; then 4-bit codes.
  static const int kAdapt[16] = {230, 230, 230, 230, 307, 409, 512, 614, 768, 614, 512, 409, 307, 230, 230, 230};
  static const int16_t kCoef[14] = {256, 0, 512, -256, 0, 0, 192, 64, 240, 0, 460, -208, 392, -232};
  const int16_t* coef = w.coefs.size() >= 14 ? w.coefs.data() : kCoef;
  const int ncoef = w.coefs.size() >= 14 ? int(w.coefs.size() / 2) : 7;
  out.reserve(size_t(WavSeconds(w) * w.rate + 1) * 2);
  for (size_t at = 0; at + size_t(7 * ch) <= w.size; at += size_t(w.align)) {
    const uint8_t* p = d + at;
    const size_t len = std::min<size_t>(size_t(w.align), w.size - at);
    int c1[2], c2[2], step[2], s1[2], s2[2];
    for (int c = 0; c < ch; c++) {
      const int k = std::min<int>(p[c], ncoef - 1);
      c1[c] = coef[k * 2];
      c2[c] = coef[k * 2 + 1];
    }
    for (int c = 0; c < ch; c++) step[c] = S16(p + ch + c * 2);
    for (int c = 0; c < ch; c++) s1[c] = S16(p + ch * 3 + c * 2);
    for (int c = 0; c < ch; c++) s2[c] = S16(p + ch * 5 + c * 2);
    put(s2[0], s2[ch - 1]);
    put(s1[0], s1[ch - 1]);
    int c = 0, frame[2] = {0, 0};
    for (size_t i = size_t(7 * ch); i < len; i++) {
      for (int half = 0; half < 2; half++) {
        const int code = half == 0 ? p[i] >> 4 : p[i] & 15;
        const int sign = code & 8 ? code - 16 : code;
        const int v = Clip(((s1[c] * c1[c] + s2[c] * c2[c]) >> 8) + sign * step[c]);
        s2[c] = s1[c];
        s1[c] = v;
        step[c] = std::max(16, (kAdapt[code] * step[c]) >> 8);
        frame[c] = v;
        if (++c == ch) {
          c = 0;
          put(frame[0], frame[ch - 1]);
        }
      }
    }
  }
  return true;
}

// ---------------------------------------------------------------------------------------------- the albums

double WavFileSeconds(const fs::path& p) {
  std::error_code ec;
  return WavSeconds(WavHead(ReadAt(p, 0, 4096), fs::file_size(p, ec)));
}

// A ProTracker module's length in bytes, from its own header (0: not one).
size_t ModSize(const uint8_t* m, size_t left, int channels) {
  if (left < 1084 || m[950] == 0 || m[950] > 128) return 0;
  for (int i = 0; i < 20; i++)
    if (m[i] != 0 && (m[i] < 32 || m[i] > 126)) return 0;   // (its title: text - not four letters that happen to say M.K.)
  size_t samples = 0;
  for (int i = 0; i < 31; i++) {
    if (m[20 + i * 30 + 25] > 64) return 0;   // (a sample's volume)
    samples += size_t(m[20 + i * 30 + 22] << 8 | m[20 + i * 30 + 23]) * 2;
  }
  int patterns = 0;
  for (int i = 0; i < 128; i++) patterns = std::max<int>(patterns, m[952 + i] + 1);
  const size_t n = 1084 + size_t(patterns) * 256 * size_t(channels) + samples;
  return n <= left ? n : 0;
}

// Every ProTracker module inside a file (a cartridge, a disk).
void ModAlbum(std::vector<Album>& out, const char* id, const char* title, const char* note, const fs::path& file, int channels) {
  const Bytes b = ReadAt(file, 0, 0);
  Album a{id, title, note, {}};
  for (size_t i = 1080; i + 4 <= b.size(); i++) {
    if (memcmp(&b[i], "M.K.", 4)) continue;
    const size_t at = i - 1080, n = ModSize(&b[at], b.size() - at, channels);
    if (!n) continue;
    std::string name(reinterpret_cast<const char*>(&b[at]), 20);
    name = name.c_str();
    while (!name.empty() && name.back() == ' ') name.pop_back();
    for (char& c : name) if (static_cast<unsigned char>(c) < 32 || static_cast<unsigned char>(c) > 126) c = ' ';
    const std::string own = Lower(title) + "-";   // "llamazap-rave" -> "Rave", "llamazap-1" -> "Tune 1", "level4" -> "Level 4"
    if (name.rfind(own, 0) == 0) name = name.substr(own.size());
    if (!name.empty() && name.find_first_not_of("0123456789") == std::string::npos) name = "Tune " + name;
    if (!name.empty() && islower(static_cast<unsigned char>(name[0]))) {
      name[0] = char(toupper(static_cast<unsigned char>(name[0])));
      const size_t digit = name.find_first_of("0123456789");
      if (digit != std::string::npos && digit > 0 && name[digit - 1] != ' ') name.insert(digit, " ");
    }
    Track t{name.empty() ? "Tune " + std::to_string(a.tracks.size() + 1) : Pretty(name), file, at, n, false, 0};
    t.channels = channels;
    a.tracks.push_back(t);
    i = at + n - 1;
  }
  if (!a.tracks.empty()) out.push_back(a);
}

// The recordings in an XACT wave bank (.xwb, Space Giraffe and Gridrunner Revolution): MS-ADPCM or Windows Media, the
// banks name none of them. Each is given a WAV's head, so that Decode reads it as one.
void BankAlbum(std::vector<Album>& out, const char* id, const char* title, const char* folder, const char* bank, const char* note) {
  const fs::path game = SteamGame(folder);
  if (game.empty()) return;
  const fs::path file = game / bank;
  std::error_code ec;
  const uint64_t total = fs::file_size(file, ec);
  if (ec) return;
  const Bytes b = ReadAt(file, 0, 65536);   // (its tables come first)
  if (b.size() < 52 || memcmp(b.data(), "WBND", 4)) return;
  const size_t info = U32(&b[12]), table = U32(&b[20]);
  const uint64_t data = U32(&b[44]);
  if (info + 84 > b.size()) return;
  const uint32_t count = U32(&b[info + 4]), each = U32(&b[info + 72]);
  if (each < 24) return;   // (a compact bank: none of ours)
  Album a{id, title, note, {}};
  for (uint32_t i = 0; i < count && table + size_t(i + 1) * each <= b.size(); i++) {
    const uint8_t* e = &b[table + size_t(i) * each];
    const uint32_t samples = U32(e) >> 4, fmt = U32(e + 4), size = U32(e + 12);
    const uint64_t off = data + U32(e + 8);
    const int tag = int(fmt & 3), ch = int(fmt >> 2 & 7), rate = int(fmt >> 5 & 0x3ffff), packed = int(fmt >> 23 & 255);
    if (ch < 1 || ch > 2 || rate <= 0 || off + size > total || double(samples) / rate < 20) continue;
    int wav_tag, align, bits = 4;
    uint32_t bytes_s;
    if (tag == 2) {   // MS-ADPCM
      wav_tag = 2, align = (packed + 22) * ch;
      bytes_s = uint32_t(double(size) / samples * rate);
    } else if (tag == 3 && !(fmt >> 31) && CanDecodeWma()) {   // Windows Media Audio 2: two small tables (xact's own)
      static const int kAlign[] = {929, 1487, 1280, 2230, 8917, 8192, 4459, 5945, 2304, 1536, 1485, 1008, 2731, 4096, 6827, 5462, 1280};
      static const int kBytes[] = {12000, 24000, 4000, 6000, 8000, 20000, 2500};
      if ((packed & 31) >= 17 || (packed >> 5) >= 7) continue;
      wav_tag = 0x161, align = kAlign[packed & 31], bits = 16;
      bytes_s = uint32_t(kBytes[packed >> 5]);
    } else continue;
    Track t{"Track " + std::to_string(a.tracks.size() + 1), file, off, size, false, double(samples) / rate};
    auto u32 = [&](uint32_t v) { for (int k = 0; k < 4; k++) t.head.push_back(uint8_t(v >> (k * 8))); };
    auto u16 = [&](int v) { t.head.push_back(uint8_t(v)), t.head.push_back(uint8_t(v >> 8)); };
    auto four = [&](const char* s) { t.head.insert(t.head.end(), s, s + 4); };
    four("RIFF"), u32(36 + size), four("WAVE"), four("fmt "), u32(16);
    u16(wav_tag), u16(ch), u32(uint32_t(rate)), u32(bytes_s), u16(align), u16(bits);
    four("data"), u32(size);
    a.tracks.push_back(t);
  }
  if (!a.tracks.empty()) out.push_back(a);
}

void LarchAlbum(std::vector<Album>& out, const char* id, const char* title, const char* folder, const char* note) {
  const fs::path game = SteamGame(folder);
  if (game.empty()) return;
  const Larch larch(game / "001.larch");
  if (!larch.ok) return;
  Album a{id, title, note, {}};
  for (const Larch::Entry& e : larch.Files()) {
    if (e.name.size() < 5 || Lower(e.name.substr(e.name.size() - 4)) != ".wav" || e.size < 1000000) continue;
    const double secs = WavSeconds(WavHead(larch.Read(e.off, 4096), e.size));
    if (secs < 20) continue;
    Track t{Pretty(e.name.substr(0, e.name.size() - 4)), larch.file, e.off, e.size, true, secs};
    bool twice = false;   // (Polybius carries a few of its tunes twice)
    for (const Track& o : a.tracks) twice |= o.title == t.title && o.size == t.size;
    if (!twice) a.tracks.push_back(t);
  }
  std::sort(a.tracks.begin(), a.tracks.end(), [](const Track& x, const Track& y) { return Lower(x.title) < Lower(y.title); });
  if (!a.tracks.empty()) out.push_back(a);
}

}  // namespace

std::vector<Album> Albums() {
  std::vector<Album> out;
  std::error_code ec;
  const fs::path tempest = g_root / "Tempest";

  {   // Tempest 2000: the modules in the cartridge
    fs::path rom = tempest / "Tempest 2000 (1994).jag";
    if (!fs::exists(rom, ec))
      for (const fs::path& p : FilesIn(tempest, ".jag"))
        if (p.filename().string().find("2000") != std::string::npos) rom = p;
    ModAlbum(out, "t2k", "Tempest 2000", "Atari Jaguar, 1994", rom, 4);
  }
  ModAlbum(out, "d2k", "Defender 2000", "Atari Jaguar, 1996", g_root / "Atari" / "Defender 2000 (1996).jag", 4);
  // (its modules have six channels, whatever their "M.K." says; each file lies in one piece on the disk)
  ModAlbum(out, "llamazap", "Llamazap", "Atari Falcon030, 1993", g_root / "Atari" / "Llamazap (Falcon030).st", 6);
  {   // Tempest 3000: the Ogg streams in our disc image (tools/tempest/t3k_compress.py made it)
    const fs::path nuz = tempest / "Tempest 3000.nuz";
    const Bytes head = ReadAt(nuz, 0, 32);
    Album a{"t3k", "Tempest 3000", "Nuon, 2000", {}};
    if (head.size() == 32 && !memcmp(head.data(), "LLNUONZ1", 8) && U32(&head[8]) == 1) {
      const uint32_t nseg = U32(&head[16]);
      const Bytes table = ReadAt(nuz, 32, uint64_t(nseg) * 32);
      for (uint32_t i = 0; i < nseg && (i + 1) * 32 <= table.size(); i++) {
        const uint8_t* s = &table[i * 32];
        if (U32(s + 8) != 1) continue;   // (kind 1: a track)
        const uint64_t off = U32(s + 16) | uint64_t(U32(s + 20)) << 32, size = U32(s + 24) | uint64_t(U32(s + 28)) << 32;
        a.tracks.push_back({"Track " + std::to_string(a.tracks.size() + 1), nuz, off, size, false, 0});
      }
    }
    if (!a.tracks.empty()) out.push_back(a);
  }
  {   // TxK, the PC beta
    Album a{"txk", "TxK", "The PC beta, 2015", {}};
    for (const fs::path& p : FilesIn(tempest / "TxK VR Demo" / "Assets" / "sounds" / "tracks" / "cleaned", ".ogg"))
      a.tracks.push_back({Pretty(p.stem().string()), p, 0, 0, false, 0});
    if (!a.tracks.empty()) out.push_back(a);
  }
  BankAlbum(out, "giraffe", "Space Giraffe", "Space Giraffe", "media/sounds/Soundtracks.xwb", "From your Steam copy");
  BankAlbum(out, "grrev", "Gridrunner Revolution", "GridRunner Revolution", "Media/sounds/SoundTracks.xwb", "From your Steam copy");
  {   // Tempest 4000
    const fs::path game = SteamGame("Tempest 4000");
    Album a{"t4k", "Tempest 4000", "From your Steam copy", {}};
    if (!game.empty())
      for (const fs::path& p : FilesIn(game / "Win7-8" / "Assets" / "Sounds" / "Tracks_adpcm", ".wav"))
        a.tracks.push_back({Pretty(p.stem().string()), p, 0, 0, false, WavFileSeconds(p)});
    if (!a.tracks.empty()) out.push_back(a);
  }
  LarchAlbum(out, "polybius", "Polybius", "POLYBIUS", "From your Steam copy");
  LarchAlbum(out, "moose", "Moose Life", "MLBeta01", "From your Steam copy");
  for (Album& a : OwnAlbums(g_root)) out.push_back(std::move(a));   // Heart of Neon, and the player's own folders of music
  return out;
}

// ---------------------------------------------------------------------------------------------- a track out

bool Decode(const Track& t, std::vector<int16_t>& pcm, int& rate) {
  Bytes b = t.larch ? Larch(t.file).Read(t.off, t.size) : ReadAt(t.file, t.off, t.size);
  if (!t.head.empty()) b.insert(b.begin(), t.head.begin(), t.head.end());
  if (b.size() < 16) return false;
  if (t.channels == 6 && b.size() > 1084) memcpy(&b[1080], "6CHN", 4);
  if (!memcmp(b.data(), "RIFF", 4)) return WavDecode(b, pcm, rate) || (t.head.empty() && DecodeFile(b, pcm, rate));
  if (!memcmp(b.data(), "OggS", 4)) {
    int channels = 0;
    short* samples = nullptr;
    const int frames = stb_vorbis_decode_memory(b.data(), int(b.size()), &channels, &rate, &samples);
    if (frames <= 0 || channels < 1) return false;
    pcm.resize(size_t(frames) * 2);
    for (int i = 0; i < frames; i++) {
      pcm[size_t(i) * 2] = samples[size_t(i) * channels];
      pcm[size_t(i) * 2 + 1] = samples[size_t(i) * channels + (channels > 1 ? 1 : 0)];
    }
    free(samples);
    return true;
  }
  if (t.size == 0 && DecodeFile(b, pcm, rate)) return true;   // (a file of its own: MP3, FLAC)
  rmodtracker* m = rmodtracker_open_memory(b.data(), b.size());   // (else: a module)
  if (!m) return false;
  rate = rmodtracker_sample_rate(m);
  size_t left = size_t(rmodtracker_duration_frames(m));
  pcm.resize(left * 2);
  size_t at = 0;
  while (left > 0) {
    const size_t got = rmodtracker_get_samples_s16_interleaved(m, &pcm[at * 2], left < 4096 ? left : 4096);
    if (got == 0) break;
    at += got;
    left -= got;
  }
  pcm.resize(at * 2);
  rmodtracker_close(m);
  return at > 0;
}

}  // namespace musicbox
