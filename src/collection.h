// collection.h - the name, in one place (owner 2026-12-17: "The Llamasoft Museum" is the umbrella title; this
// launcher is its Collection, the 3D walk its museum. Two editions: the Collection alone, and the Collection + the
// museum - tools/package_collection.ps1 -Edition). Change it here, and the play folder / release names in that script.
#pragma once

namespace collection {
inline constexpr const char* kName = "The Llamasoft Museum";
inline constexpr const char* kNameUpper = "THE LLAMASOFT MUSEUM";
inline constexpr const char* kExe = "LlamasoftMuseum.exe";   // the launcher in the play folder
// A play folder's top (owner 2026-12-22): the launcher, Game Files\, README.txt - and everything else (every program,
// the library, the saves, the museum) in this one folder.
inline constexpr const char* kInside = "Collection";
}  // namespace collection
