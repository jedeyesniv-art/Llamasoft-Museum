// music_source.h - what the light synths listen to on Android, where a program may not hear what the others play (their
// PC versions listen to the PC's sound): the player's own music - the files in the Music folder beside Game Files,
// played aloud one after another - or, with none there, the microphone (Android asks the player first).
#pragma once
#include <cstdint>

namespace music_source {
using Sink = void (*)(const float* interleaved_stereo, uint32_t frames);
// The sound arrives on the audio thread, at *rate. False: neither can be had. (Before the player has answered Android
// about the microphone: true, and silence.)
bool Start(Sink sink, uint32_t* rate);
void Hold(bool held);   // stopped while the light synths' music player plays (src/musicbox/player.h)
}  // namespace music_source
