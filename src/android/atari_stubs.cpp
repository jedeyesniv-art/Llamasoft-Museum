// Llamasoft on the Atari's Windows-only parts (steam.cpp, external.cpp) on Android: the launcher does both jobs.
#include "../atari/external.h"
#include "../atari/steam.h"

namespace steam {
std::string AddToSteam() { return "WINDOWS ONLY"; }
}  // namespace steam

namespace external {
bool Run(SDL_Window*, const std::filesystem::path& exe, const std::vector<std::string>&, std::string* error, int* exit_code) {
  if (error) *error = "start " + exe.stem().string() + " from the launcher";
  if (exit_code) *exit_code = -1;
  return false;
}
}  // namespace external
