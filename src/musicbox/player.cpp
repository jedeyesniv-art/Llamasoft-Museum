// player.cpp - see player.h.
#define _CRT_SECURE_NO_WARNINGS   // (getenv)
#include "player.h"

#include <algorithm>
#include <atomic>
#include <cmath>
#include <condition_variable>
#include <cstdio>
#include <cstdlib>
#include <fstream>
#include <memory>
#include <mutex>
#include <random>
#include <thread>

#include "miniaudio.h"

namespace fs = std::filesystem;

#ifdef _WIN32
std::filesystem::path MusicboxSteamFolder();   // steam_win.cpp
#endif

namespace musicplayer {
namespace {

struct Song {
  int album = -1, track = -1;
  std::vector<int16_t> pcm;   // stereo, kRate
  float gain = 1;             // evens the games out: a cartridge's tunes are far quieter than a CD's
};
using SongPtr = std::shared_ptr<const Song>;

struct Player {
  Hooks hooks;
  fs::path file, library;
  std::thread worker;
  std::mutex m;               // everything down to `quit`
  std::condition_variable wake;
  std::vector<musicbox::Album> albums;
  int want_album = -1, want_track = -1;   // asked for, not yet begun
  double want_at = 0;                     // seconds into it
  SongPtr song, next;         // playing; read ahead
  size_t pos = 0;             // frames
  bool ended = false, quit = false;
  std::string saved_album;    // from the file, until the albums are known
  int saved_track = 0;
  double saved_at = 0;

  std::atomic<bool> listed{false}, on{false}, held{false};
  std::atomic<int> changes{0};
  std::atomic<double> volume{70};
  std::atomic<int> order{kInTurn};
  double master = 1;
  bool told_on = false;
  std::atomic<bool> device_ok{false};
  ma_device device;
  float level = 0;            // the audio thread's: the volume, eased
  std::mt19937 dice{std::random_device{}()};
};
Player* g = nullptr;          // (never freed: its thread may outlive main's end)

constexpr int kStateVersion = 1;

// The light synths' own userdata when udir is inside them, else udir.
fs::path StateFolder(const fs::path& udir) {
  fs::path p = udir;
  for (int up = 0; up < 5 && p.has_relative_path(); ++up, p = p.parent_path()) {
    std::string name = p.filename().string();
    for (char& c : name) c = char(std::tolower(static_cast<unsigned char>(c)));
    if (name == "lightsynth") return p / "userdata";
  }
  return udir;
}

// The folder with Tempest\ in it: a play folder's library\, or the repo itself.
fs::path FindLibrary(fs::path p) {
  std::error_code ec;
  if (const char* base = std::getenv("LM_BASE")) p = fs::path(base);   // (Android)
  for (int up = 0; up < 6 && !p.empty(); ++up, p = p.parent_path()) {
    if (fs::is_directory(p / "library", ec)) return p / "library";
    if (fs::exists(p / "res" / "gamefiles.tsv", ec)) return p;
    if (p == p.root_path()) break;
  }
  return {};
}

template <class F>
void ReadPairs(const fs::path& file, F&& f) {
  std::ifstream in(file);
  std::string line;
  while (std::getline(in, line)) {
    if (line.empty() || line[0] == '#') continue;
    const size_t eq = line.find('=');
    if (eq == std::string::npos) continue;
    auto trim = [](std::string s) {
      const size_t a = s.find_first_not_of(" \t\r"), b = s.find_last_not_of(" \t\r");
      return a == std::string::npos ? std::string() : s.substr(a, b - a + 1);
    };
    f(trim(line.substr(0, eq)), trim(line.substr(eq + 1)));
  }
}

void SaveState() {   // (m not held)
  std::string album;
  int track = 0;
  double at = 0;
  {
    std::lock_guard l(g->m);
    if (g->want_album >= 0) album = g->albums[size_t(g->want_album)].id, track = g->want_track, at = g->want_at;
    else if (g->song) album = g->albums[size_t(g->song->album)].id, track = g->song->track, at = double(g->pos) / kRate;
    else album = g->saved_album, track = g->saved_track, at = g->saved_at;
  }
  std::error_code ec;
  fs::create_directories(g->file.parent_path(), ec);
  fs::path part = g->file;
  part += ".part";
  {
    std::ofstream f(part);
    f << "# The light synths' music player: what plays, where in it, how loud (one file for all of them)\nversion = "
      << kStateVersion << "\non = " << (g->on ? 1 : 0) << "\nalbum = " << album << "\ntrack = " << track << "\nat = " << at
      << "\nvolume = " << g->volume << "\norder = " << g->order << "\n";
    if (!f) return;
  }
  fs::rename(part, g->file, ec);
}

SongPtr Read(int album, int track) {   // (the worker: albums no longer change)
  if (album < 0 || album >= int(g->albums.size()) || track < 0 || track >= int(g->albums[size_t(album)].tracks.size())) return nullptr;
  std::vector<int16_t> raw;
  int rate = 0;
  if (!musicbox::Decode(g->albums[size_t(album)].tracks[size_t(track)], raw, rate) || rate <= 0 || raw.size() < 2) return nullptr;
  auto s = std::make_shared<Song>();
  s->album = album, s->track = track;
  const ma_uint64 in = raw.size() / 2;
  if (rate == int(kRate)) s->pcm = std::move(raw);
  else {
    const ma_uint64 room = ma_convert_frames(nullptr, 0, ma_format_s16, 2, kRate, raw.data(), in, ma_format_s16, 2, ma_uint32(rate));
    s->pcm.resize(size_t(room) * 2);
    const ma_uint64 got = ma_convert_frames(s->pcm.data(), room, ma_format_s16, 2, kRate, raw.data(), in, ma_format_s16, 2, ma_uint32(rate));
    s->pcm.resize(size_t(got) * 2);
  }
  double sum = 0;
  int peak = 1;
  for (int16_t v : s->pcm) sum += double(v) * v, peak = std::max(peak, std::abs(int(v)));
  const double rms = std::sqrt(sum / double(std::max<size_t>(1, s->pcm.size()))) / 32768.0;
  s->gain = float(std::clamp(0.14 / std::max(rms, 1e-4), 0.4, std::max(0.4, std::min(4.0, 32000.0 / peak))));
  return s;
}

void After(int album, int track, int* a, int* t) {   // the track after this one, by the order
  *a = album, *t = track;
  const auto& all = g->albums;
  if (g->order == kShuffleAll) {
    size_t total = 0;
    for (const auto& x : all) total += x.tracks.size();
    if (total < 2) return;
    do {
      size_t n = g->dice() % total;
      for (*a = 0; n >= all[size_t(*a)].tracks.size(); ++*a) n -= all[size_t(*a)].tracks.size();
      *t = int(n);
    } while (*a == album && *t == track);
    return;
  }
  const int n = int(all[size_t(album)].tracks.size());
  if (g->order == kShuffleAlbum && n > 1) *t = (track + 1 + int(g->dice() % size_t(n - 1))) % n;
  else *t = (track + 1) % n;
}

void Callback(ma_device*, void* output, const void*, ma_uint32 frames) {
  static thread_local std::vector<float> full;   // before the volume: what the synth hears
  float* out = static_cast<float*>(output);
  full.assign(size_t(frames) * 2, 0.f);
  const bool on = g->on && !g->held;
  if (on) {
    std::lock_guard l(g->m);
    size_t done = 0;
    while (done < frames && g->song) {
      const size_t total = g->song->pcm.size() / 2, n = std::min<size_t>(frames - done, total > g->pos ? total - g->pos : 0);
      const float k = g->song->gain / 32768.f;
      const int16_t* s = g->song->pcm.data() + g->pos * 2;
      for (size_t i = 0; i < n * 2; ++i) full[done * 2 + i] = s[i] * k;
      g->pos += n, done += n;
      if (g->pos < total) continue;
      if (g->next) {
        g->song = std::move(g->next);
        g->next = nullptr;
        g->pos = 0;
        ++g->changes;
      } else g->ended = true;
      g->wake.notify_one();
      if (g->ended) break;
    }
    if (g->song && !g->next && g->pos + kRate * 20 > g->song->pcm.size() / 2) g->wake.notify_one();   // (read ahead)
  }
  const float target = on ? float(g->master * g->volume / 100.0) : 0.f;
  for (ma_uint32 i = 0; i < frames; ++i) {
    g->level += (target - g->level) * 0.002f;
    for (int c = 0; c < 2; ++c) out[i * 2 + ma_uint32(c)] = std::clamp(full[size_t(i) * 2 + size_t(c)] * g->level, -1.f, 1.f);
  }
  if (on && g->hooks.sink) g->hooks.sink(full.data(), frames);
}

bool OpenDevice() {   // (the worker; once)
  if (g->device_ok) return true;
  ma_device_config c = ma_device_config_init(ma_device_type_playback);
  c.playback.format = ma_format_f32;
  c.playback.channels = 2;
  c.sampleRate = kRate;
  c.dataCallback = Callback;
  if (ma_device_init(nullptr, &c, &g->device) != MA_SUCCESS) return false;
  if (ma_device_start(&g->device) != MA_SUCCESS) {
    ma_device_uninit(&g->device);
    return false;
  }
  return g->device_ok = true;
}

void Work() {
  std::vector<fs::path> steam;
#ifdef _WIN32
  if (fs::path p = MusicboxSteamFolder(); !p.empty()) steam.push_back(p);
#endif
  musicbox::SetRoot(g->library);
  musicbox::FindSteam(steam);
  auto found = musicbox::Albums();
  std::unique_lock l(g->m);
  g->albums = std::move(found);
  size_t tracks = 0;
  for (const auto& a : g->albums) tracks += a.tracks.size();
  std::fprintf(stderr, "music player: %d albums, %d tracks (%s)\n", int(g->albums.size()), int(tracks), g->library.string().c_str());
  if (g->on && g->want_album < 0) {   // what played last time, from where it was
    for (size_t i = 0; i < g->albums.size(); ++i)
      if (g->albums[i].id == g->saved_album && g->saved_track >= 0 && g->saved_track < int(g->albums[i].tracks.size()))
        g->want_album = int(i), g->want_track = g->saved_track, g->want_at = g->saved_at;
    if (g->want_album < 0) g->on = false;   // (that game is gone)
  }
  g->listed = true;
  int fails = 0;
  for (;;) {
    auto near_end = [] { return g->song && !g->next && g->pos + kRate * 20 > g->song->pcm.size() / 2; };
    g->wake.wait(l, [&] { return g->quit || (g->on && (g->want_album >= 0 || near_end())); });
    if (g->quit) return;
    const bool asked = g->want_album >= 0;
    int a = g->want_album, t = g->want_track;
    if (!asked) After(g->song->album, g->song->track, &a, &t);
    const SongPtr before = g->song;
    l.unlock();
    SongPtr s = OpenDevice() ? Read(a, t) : nullptr;
    l.lock();
    if (asked ? g->want_album != a || g->want_track != t : g->want_album >= 0 || g->song != before) continue;   // (another choice since)
    if (!s) {
      std::fprintf(stderr, "music player: album %d track %d can't be %s\n", a, t, g->device_ok ? "read" : "played (no sound output)");
      if (++fails > 8 || !g->device_ok) {
        g->on = false;
        g->want_album = -1;
        fails = 0;
      } else {   // the one after
        int a2, t2;
        After(a, t, &a2, &t2);
        g->want_album = a2, g->want_track = t2, g->want_at = 0;
      }
      continue;
    }
    fails = 0;
    if (asked || g->ended) {
      g->pos = asked ? std::min(size_t(std::max(0.0, g->want_at) * kRate), s->pcm.size() / 2 > kRate * 5 ? s->pcm.size() / 2 - kRate * 5 : 0) : 0;
      g->song = std::move(s);
      g->next = nullptr;
      g->want_album = g->want_track = -1;
      g->ended = false;
      ++g->changes;
      l.unlock();
      SaveState();
      l.lock();
    } else g->next = std::move(s);
  }
}

}  // namespace

void Start(const fs::path& udir, const Hooks& hooks, fs::path library) {
  if (g) return;
  std::error_code ec;
  const fs::path full = fs::absolute(udir, ec);
  g = new Player;
  g->hooks = hooks;
  g->file = StateFolder(full) / "music_player.txt";
  g->library = library.empty() ? FindLibrary(full) : library;
  ReadPairs(g->file, [](const std::string& k, const std::string& v) {
    if (k == "on") g->on = std::atoi(v.c_str()) != 0;
    else if (k == "album") g->saved_album = v;
    else if (k == "track") g->saved_track = std::atoi(v.c_str());
    else if (k == "at") g->saved_at = std::atof(v.c_str());
    else if (k == "volume") g->volume = std::clamp(std::atof(v.c_str()), 0.0, 100.0);
    else if (k == "order") g->order = std::clamp(std::atoi(v.c_str()), 0, 2);
  });
  // (the launcher's master volume: written there before each start)
  ReadPairs(g->file.parent_path() / "launcher_settings.txt", [](const std::string& k, const std::string& v) {
    if (k == "master_volume") g->master = std::clamp(std::atof(v.c_str()), 0.0, 1.5);
  });
  Poll();
  g->worker = std::thread(Work);
}

bool Started() { return g != nullptr; }

void Shutdown() {
  if (!g || !g->worker.joinable()) return;
  if (g->listed) SaveState();
  {
    std::lock_guard l(g->m);
    g->quit = true;
  }
  g->wake.notify_all();
  g->worker.join();
  if (g->device_ok) ma_device_uninit(&g->device);
  g->device_ok = false;
}

bool Listed() { return g && g->listed; }
const std::vector<musicbox::Album>& Albums() {
  static const std::vector<musicbox::Album> none;
  return Listed() ? g->albums : none;
}

void Play(int album, int track) {
  if (!Listed() || album < 0 || album >= int(g->albums.size()) || track < 0 || track >= int(g->albums[size_t(album)].tracks.size())) return;
  {
    std::lock_guard l(g->m);
    g->want_album = album, g->want_track = track, g->want_at = 0;
    g->next = nullptr;
    g->on = true;
  }
  g->wake.notify_one();
  Poll();
}

void Step(int d) {
  if (!Listed() || g->albums.empty()) return;
  int a, t;
  Now(&a, &t);
  if (a < 0) return Play(0, 0);
  if (d > 0) {
    int a2, t2;
    std::unique_lock l(g->m);
    After(a, t, &a2, &t2);
    l.unlock();
    return Play(a2, t2);
  }
  const int n = int(g->albums[size_t(a)].tracks.size());
  Play(a, (t + n - 1) % n);
}

void Stop() {
  if (!g || !g->on) return;
  g->on = false;
  Poll();
  if (g->listed) SaveState();
}

bool On() { return g && g->on; }

void Now(int* album, int* track) {
  *album = *track = -1;
  if (!On()) return;
  std::lock_guard l(g->m);
  if (g->want_album >= 0) *album = g->want_album, *track = g->want_track;
  else if (g->song) *album = g->song->album, *track = g->song->track;
}

std::string NowText() {
  int a, t;
  Now(&a, &t);
  if (a < 0) return On() ? "..." : "";
  const musicbox::Album& al = g->albums[size_t(a)];
  return al.title + " - " + al.tracks[size_t(t)].title;
}

int Changes() { return g ? int(g->changes) : 0; }
double Volume() { return g ? double(g->volume) : 70; }
int GetOrder() { return g ? int(g->order) : 0; }

void Set(double volume, int order) {
  if (!g || (volume == g->volume && order == g->order)) return;
  g->volume = std::clamp(volume, 0.0, 100.0);
  if (order != g->order) {
    std::lock_guard l(g->m);
    g->order = std::clamp(order, 0, 2);
    g->next = nullptr;   // (read ahead by the old order)
  }
  if (g->listed) SaveState();
}

void Hold(bool held) { if (g) g->held = held; }

void Poll() {
  if (!g || g->told_on == g->on) return;
  g->told_on = g->on;
  if (g->hooks.on) g->hooks.on(g->told_on);
}

}  // namespace musicplayer
