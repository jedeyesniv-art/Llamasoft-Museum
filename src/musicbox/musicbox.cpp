// musicbox.cpp - THE MUSIC BOX (owner 2026-12-19: "a music picker ... pick tracks from any game we have access to with
// music in the collection ... pull music from the games live rather than dumping ahead of time and access them all
// through a menu like albums ... a distinct module we can access in other contexts").
//
// One small program that knows where each game keeps its music and how to read it. Nothing is ripped ahead of time:
// the track asked for is read out of the visitor's own copy of the game when it is chosen, and handed over as one
// plain WAV (16-bit stereo) that the museum plays and the lightsynths listen to (vlm.exe --music=).
//
//   musicbox --list [--root=DIR] [--steam=DIR ...]
//       the albums found on this machine, one line each, and their tracks (tab-separated, UTF-8):
//         A <id> <title> <note>
//         T <id> <number from 0> <title> <seconds, 0 = not known>
//   musicbox --album=ID --track=N --out=FILE.wav [--gain=X] [--float] [--root=DIR] [--steam=DIR ...]
//       that track, decoded, written to FILE.wav (through FILE.wav.part: never a half-written file). --gain: its
//       level times X; --float: 32-bit float samples (a very quiet copy keeps its detail - the museum's Tempest Zone
//       VLM2 hears Tempest 3000's track 1 at x0.0008: src/museum/tempest_music.gd).
//   musicbox --listen
//       the PC's own sound (what any program plays), as levels: a line "L <bass> <level>" sixty times a second on
//       stdout until stdout closes (musicbox_listen.cpp; Windows: WASAPI loopback).
//
// --root: the collection's folder (the game files in it: Tempest\...). --steam: a Steam folder (default: the usual
// places and every library in libraryfolders.vdf).
//
// THE ALBUMS (each a few lines in Albums(), albums.cpp; a game that is not here is simply not listed):
//   t2k       Tempest 2000 (Jaguar)    the ProTracker modules as they lie in the cartridge, played by rmodtracker
//   t3k       Tempest 3000 (Nuon)      the Ogg streams in our .nuz disc image
//   txk       TxK (the PC beta)        its Ogg files
//   t4k       Tempest 4000 (Steam)     its ADPCM WAVs (the Windows 7 build's; the Windows 10 build's are xWMA)
//   polybius  Polybius (Steam)         the WAVs inside 001.larch
//   moose     Moose Life (Steam)       the same
//   d2k       Defender 2000 (Jaguar)   modules in the cartridge, as Tempest 2000's
//   llamazap  Llamazap (Falcon)        modules on the disk image, six channels each
//   giraffe   Space Giraffe (Steam)    an XACT wave bank: MS-ADPCM and Windows Media (wma_win.cpp: Windows' decoder)
//   grrev     Gridrunner Revolution    the same (Steam)
//   heartofneon                        Tony Longworth & d0kk's music for the film: the tracks that ship (library\Music\Heart of
//                                      Neon), the rest of the album from the player's Game Files\Music\Heart of Neon
//   own<number>                        every folder of music in the player's Game Files\Music (own_music.h)
// LEFT OUT: Akka Arrh, I, Robot (a couple of whole recordings each, the rest played from notes: owner 2026-12-29).
// NOT YET: the 8-bit games (their tunes are code), Llamasoft: The Jeff Minter Story (assets.pie).
//
// Portable: the C++ library and three decoders (stb_vorbis, rmodtracker, our MS-ADPCM); no windows.h here.
#define _CRT_SECURE_NO_WARNINGS
#include <algorithm>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <filesystem>
#include <fstream>
#include <string>
#include <vector>

#include "albums.h"

int Listen();   // musicbox_listen.cpp

namespace fs = std::filesystem;
using namespace musicbox;

namespace {

bool WriteWav(const fs::path& out, const std::vector<int16_t>& pcm, int rate, double gain = 1.0, bool as_float = false) {
  fs::path part = out;
  part += ".part";
  std::error_code ec;
  fs::create_directories(out.parent_path(), ec);
  {
    std::ofstream f(part, std::ios::binary);
    if (!f) return false;
    const int width = as_float ? 4 : 2;
    const uint32_t bytes = uint32_t(pcm.size() * width);
    auto p32 = [&](uint32_t v) { f.write(reinterpret_cast<const char*>(&v), 4); };
    auto p16 = [&](uint16_t v) { f.write(reinterpret_cast<const char*>(&v), 2); };
    f.write("RIFF", 4); p32(36 + bytes); f.write("WAVEfmt ", 8);
    p32(16); p16(as_float ? 3 : 1); p16(2); p32(uint32_t(rate)); p32(uint32_t(rate) * 2 * width); p16(uint16_t(2 * width));
    p16(uint16_t(8 * width));
    f.write("data", 4); p32(bytes);
    if (as_float) {
      std::vector<float> fl(pcm.size());
      for (size_t i = 0; i < pcm.size(); i++) fl[i] = float(pcm[i] / 32768.0 * gain);
      f.write(reinterpret_cast<const char*>(fl.data()), std::streamsize(bytes));
    } else if (gain != 1.0) {
      std::vector<int16_t> g(pcm.size());
      for (size_t i = 0; i < pcm.size(); i++) g[i] = int16_t(std::clamp(pcm[i] * gain, -32768.0, 32767.0));
      f.write(reinterpret_cast<const char*>(g.data()), std::streamsize(bytes));
    } else {
      f.write(reinterpret_cast<const char*>(pcm.data()), std::streamsize(bytes));
    }
    if (!f) return false;
  }
  fs::remove(out, ec);
  fs::rename(part, out, ec);
  return !ec;
}

}  // namespace

int main(int argc, char** argv) {
  bool list = false;
  std::string album, out;
  int track = -1;
  double gain = 1.0;
  bool as_float = false;
  std::vector<fs::path> steam;
  SetRoot(fs::current_path());
  for (int i = 1; i < argc; i++) {
    const std::string a = argv[i];
    auto val = [&](const char* k) -> const char* { return a.rfind(k, 0) == 0 ? a.c_str() + strlen(k) : nullptr; };
    if (a == "--list") list = true;
    else if (a == "--listen") return Listen();
    else if (const char* v = val("--root=")) SetRoot(fs::path(v));
    else if (const char* v = val("--steam=")) steam.push_back(fs::path(v));
    else if (const char* v = val("--album=")) album = v;
    else if (const char* v = val("--track=")) track = atoi(v);
    else if (const char* v = val("--out=")) out = v;
    else if (const char* v = val("--gain=")) gain = atof(v);
    else if (a == "--float") as_float = true;
  }
  if (!list && (album.empty() || track < 0 || out.empty())) {
    fprintf(stderr, "musicbox --list | --album=ID --track=N --out=FILE.wav | --listen   [--root=DIR] [--steam=DIR]\n");
    return 2;
  }
  FindSteam(steam);
  const std::vector<Album> albums = Albums();
  if (list) {
    for (const Album& a : albums) {
      printf("A\t%s\t%s\t%s\n", a.id.c_str(), a.title.c_str(), a.note.c_str());
      for (size_t i = 0; i < a.tracks.size(); i++)
        printf("T\t%s\t%d\t%s\t%d\n", a.id.c_str(), int(i), a.tracks[i].title.c_str(), int(a.tracks[i].secs + 0.5));
    }
    return 0;
  }
  for (const Album& a : albums) {
    if (a.id != album) continue;
    if (track >= int(a.tracks.size())) break;
    std::vector<int16_t> pcm;
    int rate = 44100;
    if (!Decode(a.tracks[size_t(track)], pcm, rate)) {
      fprintf(stderr, "musicbox: can't read %s track %d\n", album.c_str(), track);
      return 1;
    }
    if (!WriteWav(fs::path(out), pcm, rate, gain, as_float)) {
      fprintf(stderr, "musicbox: can't write %s\n", out.c_str());
      return 1;
    }
    printf("%s\t%d\t%s\t%d Hz\t%.1f s\n", album.c_str(), track, a.tracks[size_t(track)].title.c_str(), rate, pcm.size() / 2.0 / rate);
    return 0;
  }
  fprintf(stderr, "musicbox: no such track: %s %d\n", album.c_str(), track);
  return 1;
}
