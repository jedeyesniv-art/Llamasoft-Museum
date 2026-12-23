// --plazma-pong: Defender 2000 straight into its hidden Plazma Pong (the museum's Pong cabinet). See d2k_pong.cpp.
#pragma once
#include <cstdint>

namespace d2k_pong {

void Enable();
bool On();
// Once a frame, before the frame runs: the buttons to press (host button bits), the game's RAM as it is.
uint16_t Buttons(uint8_t* ram);

// Once it runs (2026-12-23): the match kept as the cabinet wants it, before each frame. two: somebody holds the second
// pad - theirs is the right paddle from that moment (the computer's again when they go), the score from 0 - 0. The
// match over (9): any button starts another. Takes what the game must not see out of both pads' buttons.
bool Wanted();   // --plazma-pong asked for
bool Running();
void Match(uint8_t* ram, bool two, uint16_t* b1, uint16_t* b2);

}  // namespace d2k_pong
