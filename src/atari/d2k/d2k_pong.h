// --plazma-pong: Defender 2000 straight into its hidden Plazma Pong (the museum's Pong cabinet). See d2k_pong.cpp.
#pragma once
#include <cstdint>

namespace d2k_pong {

void Enable();
bool On();
// Once a frame, before the frame runs: the buttons to press (host button bits), the game's RAM as it is.
uint16_t Buttons(uint8_t* ram);

}  // namespace d2k_pong
