// player.h - THE LIGHT SYNTHS' MUSIC PLAYER (owner 2026-12-29: "Lightshow mode in the Launcher could have access to a
// similar music player we have in the museum ... could all the individual lightsynths get the music player too?"): the
// games' own music (albums.h) played aloud inside the synth's own program, a track after another.
//
// A program: Start() before its menu is made; player_menu.h's Add() puts the section in the menu, Do() takes its
// actions, Tick() once a frame. Not started in the Lightshow's synths, the museum's exhibits and the tests: then
// nothing is shown and nothing plays.
// What is chosen (track, place in it, volume, order) is one file for all the synths: the next one started plays on.
// THE SYNTH HEARS the player through the sink, at full level whatever the volume; the Lightshow's synths, programs
// of their own, hear it as they hear the PC.
#pragma once
#include <cstdint>
#include <filesystem>
#include <string>
#include <vector>

#include "albums.h"

namespace musicplayer {

constexpr uint32_t kRate = 48000;

struct Hooks {
  void (*sink)(const float* stereo, uint32_t frames) = nullptr;   // what plays, on the audio thread, at kRate
  void (*on)(bool playing) = nullptr;   // the player took over / let go (from Tick or Start: the program's own thread)
};
// udir: the program's settings folder (the shared file goes in the light synths' own, when it is inside it).
// library: the game files' folder; empty = found from the program's place.
void Start(const std::filesystem::path& udir, const Hooks& hooks, std::filesystem::path library = {});
bool Started();
void Shutdown();   // keeps the place in the track; safe without Start

bool Listed();     // the albums are known (a moment after Start)
const std::vector<musicbox::Album>& Albums();   // (once Listed)

void Play(int album, int track);
void Step(int d);        // the next / the one before
void Stop();             // back to the PC's sound
bool On();
void Now(int* album, int* track);   // -1: nothing
std::string NowText();   // "Tempest 2000 - Tune 3" ("" off)
int Changes();           // + 1 each time another track begins

enum Order { kInTurn, kShuffleAlbum, kShuffleAll };
double Volume();         // 0 .. 100
int GetOrder();
void Set(double volume, int order);
void Hold(bool held);    // a phone: silent while the app is away
void Poll();             // once a frame, the program's own thread

}  // namespace musicplayer
