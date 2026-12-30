// own_music.h - MUSIC AS PLAIN FILES in the music box (2026-12-30): the Heart of Neon tracks that come with the museum,
// and any folder of music a player adds. A folder of sound files = one album.
//
//   <library>\Music\<album>\               what ships (tools/gamefiles.py: "ship")
//   Game Files\Music\<album>\...           the player's own: mp3, wav, ogg, flac; a folder in a folder is an album of
//                                          its own ("Artist - Album"); loose files in Music\ are "Your music"
// One name in both: one album, each track once - the rest of Heart of Neon's album goes in Game Files\Music\Heart of
// Neon and joins the tracks that ship. In order of their track numbers (tags, else the name's own), then of name.
#pragma once
#include <filesystem>
#include <vector>

#include "albums.h"

namespace musicbox {

std::vector<Album> OwnAlbums(const std::filesystem::path& library);
// Where the player's game files are, from the library's place and the launcher's setting ("": not found).
std::filesystem::path GameFilesFolder(const std::filesystem::path& library);
// MP3, FLAC, and the WAVs albums.cpp's own reader doesn't take.
bool DecodeFile(const std::vector<uint8_t>& bytes, std::vector<int16_t>& stereo, int& rate);

}  // namespace musicbox
