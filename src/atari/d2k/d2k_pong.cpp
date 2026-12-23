// --plazma-pong (2026-12-17, the museum's Pong cabinet; owner: "I heard there's a secret version of Pong Jeff made
// inside Defender 2000 ... Can we made a hook to load right into that mode and have it on the pong machine?").
//
// THE GAME'S OWN WAY IN (found in its RAM, 2026-12-17): a high-score name checked against "NOLAN", "OVINE", "BEEST"
// (the strings at $0B50C3 / $0B50C9 / $0B50CF; the check at $09E342): NOLAN sets bit 2 of the byte at $B4C00 (OVINE bit
// 1, BEEST bit 0) - a word the game keeps in its EEPROM. With bit 2 set, the title's selector (UP / DOWN, "B" to start)
// has a fourth page, "Plazma Pong" ($09FF28: its item count 3 -> 4), one down from Defender 2000.
// The word at $18CD4A is the game type: 0 Classic, 1 Plus, 2 Defender 2000, 3 Plazma Pong; $FFFF while the selector
// is up (the selector opens on the type it held before).
//
// So: the bit kept set until Plazma Pong runs, and the pad driven by what the RAM says - "B" until the selector is
// up, DOWN to Plazma Pong, "B", then "B" through its play options until the type is 3. Then the pad is the player's.
// THE MATCH (2026-12-23; the code at $0A1F78, $09E..): the long at $18F614 holds it - bit 1 the right paddle a human's
// (pad 2; set from the play options' 1 / 2 at the start, but read all along: it can change in the middle of a
// game), bit 2 in play, bit 0 the match over - at 9: the winner's score flashes, both paddles play by themselves, and a
// button goes back to Defender 2000's title ($0986A8). The scores are the picture numbers of two sprites ($190A84,
// $190B04: +$10, the digit + 2 in its high byte; the first word $0113, $0013 while it flashes off).
// (The bit reaches the EEPROM if the game saves: the museum gives the Pong cabinet saves of its own.)
#include "d2k_pong.h"

#include <cstdio>

#include "host.h"

namespace d2k_pong {
namespace {

bool on = false;
enum Phase { kToSelector, kToPong, kOptions, kDone } phase = kToSelector;
int frame = 0, wait = 0, hold = 0, held = 0, downs = 0, last_type = 2;
bool other = false;   // (another mode came instead)

}  // namespace

void Enable() { on = true; }
bool On() { return on && phase != kDone; }

uint16_t Buttons(uint8_t* ram) {
  if (!on || phase == kDone) return 0;
  ++frame;
  ram[0xB4C00] |= 0x04;   // (the name NOLAN entered)
  const int type = ram[0x18CD4A] << 8 | ram[0x18CD4B];
  if (phase == kToSelector && type <= 2) last_type = type;   // (every frame: it may change while a press is held)
  if (hold > 0) { --hold; return uint16_t(1u << held); }
  if (wait > 0) { --wait; return 0; }
  auto press = [&](int button, int then) { held = button, hold = 8, wait = then; return uint16_t(1u << button); };
  switch (phase) {
    case kToSelector:
      if (type == 0xFFFF) {
        downs = (3 - last_type + 4) % 4;   // (DOWN goes one on: Defender 2000 -> Plazma Pong -> Classic -> Plus)
        std::fprintf(stderr, "plazma pong: the selector, on type %d - %d down\n", last_type, downs);
        phase = kToPong, wait = 60;
        return 0;
      }
      if (frame > 120) return press(host::B, 90);
      return 0;
    case kToPong:
      if (downs > 0) { --downs; return press(host::DOWN, 100); }
      phase = kOptions;
      return press(host::B, 150);
    case kOptions:
      if (type == 3) {
        std::fprintf(stderr, "plazma pong: running (frame %d)\n", frame);
        phase = kDone;
        return 0;
      }
      if (type <= 2) {   // (a Defender game started instead: left to the player)
        std::fprintf(stderr, "plazma pong: game type %d came instead - stopped\n", type);
        phase = kDone, other = true;
        return 0;
      }
      return press(host::B, 150);
    case kDone: break;
  }
  return 0;
}

bool Wanted() { return on; }
bool Running() { return on && phase == kDone && !other; }

void Match(uint8_t* ram, bool two, uint16_t* b1, uint16_t* b2) {
  if (!Running() || (ram[0x18CD4A] << 8 | ram[0x18CD4B]) != 3) return;
  uint8_t& flags = ram[0x18F617];
  if (!(flags & 4)) return;   // (not in play yet)
  static bool was_two = false;
  static uint16_t was = 0xFFFF;
  constexpr uint16_t kWays = 1u << host::UP | 1u << host::DOWN | 1u << host::LEFT | 1u << host::RIGHT;
  const uint16_t press = uint16_t((*b1 | *b2) & ~kWays);
  const bool over = flags & 1;
  if ((over && (press & ~was)) || (two && !was_two)) {   // another match, from 0 - 0
    for (const uint32_t s : {0x190A84u, 0x190B04u}) {
      ram[s] = 0x01, ram[s + 1] = 0x13;
      ram[s + 0x10] = 0x02, ram[s + 0x11] = 0;
    }
    flags &= uint8_t(~1);
    std::fprintf(stderr, "plazma pong: a match, %s\n", two ? "two players" : "one player");
  }
  flags = uint8_t(two ? flags | 2 : flags & ~2);
  was_two = two;
  was = press;
  *b1 &= kWays, *b2 &= kWays;   // (nothing here is on a button; at the match's end one would leave for the title)
}

}  // namespace d2k_pong
