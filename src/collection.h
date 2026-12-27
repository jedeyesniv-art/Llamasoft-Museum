// collection.h - the name, in one place (owner 2026-12-23: "Llamasoft Museum", without "The": the umbrella title; this
// launcher is its Collection, the 3D walk its museum. Two editions: the Collection alone, and the Collection + the
// museum - tools/package_collection.ps1 -Edition). Change it here, and the play folder / release names in that script.
#pragma once

namespace collection {
inline constexpr const char* kName = "Llamasoft Museum";
inline constexpr const char* kNameUpper = "LLAMASOFT MUSEUM";
inline constexpr const char* kExe = "LlamasoftMuseum.exe";   // the launcher in the play folder
// A play folder's top (owner 2026-12-22): the launcher, Game Files\, README.txt - and everything else (every program,
// the library, the saves, the museum) in this one folder.
inline constexpr const char* kInside = "Collection";
// The releases page the launcher looks for a newer version on (src/update; tools/release_manifest.py):
// "https://github.com/<account>/<repository>/releases". "": it never looks (until the project is published).
inline constexpr const char* kReleases = "https://github.com/jedeyesniv-art/Llamasoft-Museum/releases";
// The online high scores' server (src/scores_online.*; server/scores/README.md). "": there is none, and the launcher
// shows nothing of it (until it is up).
inline constexpr const char* kScores = "https://llamasoft-museum-scores.jedeyesniv.workers.dev";
}  // namespace collection
