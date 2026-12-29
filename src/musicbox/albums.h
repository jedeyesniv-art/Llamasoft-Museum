// albums.h - THE GAMES' OWN MUSIC, read live out of the player's copies: the albums found on this machine and a track of
// one as plain samples. Used by musicbox.exe (the museum's music picker) and by the light synths' music player (player.h).
// Which games, and what each keeps its music in: musicbox.cpp's head. A new game's music = a few lines in Albums().
#pragma once
#include <cstdint>
#include <filesystem>
#include <string>
#include <vector>

namespace musicbox {

struct Track {
  std::string title;
  std::filesystem::path file;
  uint64_t off = 0, size = 0;   // (size 0: the whole file)
  bool larch = false;           // inside a .larch: scrambled
  double secs = 0;              // (0: not known until it is read)
  std::vector<uint8_t> head;    // goes before the bytes read (a WAV's head, for a track in a sound bank)
  int channels = 4;             // (a module: 6 = Llamazap's, whose tag says 4)
};
struct Album {
  std::string id, title, note;
  std::vector<Track> tracks;
};

void SetRoot(const std::filesystem::path& root);          // the collection's game files (the folder with Tempest\ in it)
void FindSteam(std::vector<std::filesystem::path> given);  // Steam folders (empty: the usual places)
std::vector<Album> Albums();                               // reads the disk: not on a drawing thread
bool Decode(const Track& t, std::vector<int16_t>& stereo, int& rate);

}  // namespace musicbox
