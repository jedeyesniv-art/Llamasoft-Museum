// museum_files.h - the museum's own files on Android (its textures, models, films, documents: ~600 MB): not in the .apk but fetched by the
// launcher the first time the museum is asked for, from the release page (docs/android/ANDROID.md THE MUSEUM'S FILES). The .apk carries
// their list (tools/museum/phone_files.py), so nothing has to be asked first, a file is trusted by its SHA-256, and a new version
// of the app fetches what changed alone.
#pragma once
#include <string>
#include <vector>

namespace museum_files {

#ifdef __ANDROID__
bool Known();   // the app has the museum and the list of its files

void Look(const std::string& base, const std::string& releases);   // at the start: what is here (on a thread)
bool Here();     // all there, as this version wants it (or put there by hand)
void Open();     // asks for them
bool Up();       // its question is on the screen
void Prompt(std::string* title, std::vector<std::string>* lines, std::string* buttons, float* progress);
bool Answer(bool yes);   // true: start the museum now
#else
inline bool Known() { return false; }
inline void Look(const std::string&, const std::string&) {}
inline bool Here() { return true; }
inline void Open() {}
inline bool Up() { return false; }
inline void Prompt(std::string*, std::vector<std::string>*, std::string*, float*) {}
inline bool Answer(bool) { return false; }
#endif

}  // namespace museum_files
