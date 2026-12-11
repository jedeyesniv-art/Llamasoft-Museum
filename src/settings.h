// settings.h - userdata\settings.txt: key = value lines, '#' comments. F5 reloads it in game.
#pragma once
#include <string>

namespace settings {

void SetDefaultText(const char* text); // before Load: another program's defaults (default: Tempest 2000's)
void Load(const std::string& path);   // missing file: written with the defaults
bool Reload();                          // true if the file changed
double Num(const std::string& key, double def);
std::string Str(const std::string& key, const std::string& def);
void Set(const std::string& key, const std::string& value);  // in memory only (--set= on the command line)
void Save(const std::string& key, const std::string& value); // in memory and written to the file (comments kept)
// A key's own name for this program (retro8: "romc.crt_mask" for a game with its own CRT settings): Str / Num read
// it, falling back to the plain key while it is missing; Set / Save write it. Unset (or returning the key): plain.
void SetKeyMap(std::string (*map)(const std::string& key));

}  // namespace settings
