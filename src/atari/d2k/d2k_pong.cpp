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
//
// --classic (2026-12-27, the museum's Defender cabinet; owner: "Jeff ported the original Defender ... when we start
// playing this cab it boots right into classic Defender, skipping the intros"): the same way in, to type 0 - no flag
// (the selector's pages counted: 4 with NOLAN's bit in the player's own saves, 3 without).
// AFTER A GAME the cartridge goes round by itself (traced, frames): GAME OVER -> the selector on its "Classic Defender"
// page (type $FFFF, 1800) -> Defender 2000's title (type 2, 1540) -> Classic's Hall of Fame (type 0, 1540) -> the
// selector again ... The cabinet stays on the Classic page, its own attract screen: UP / DOWN hidden from the game
// there (Hidden: no other mode on this cabinet; "B" starts a game, OPTION its options), and when the title comes
// the pad is driven back to that page (no "B": the player starts the game).
//
// --gridrunner (2026-12-30, the launcher's version and the Tempest Zone's cartridge): the same way in to the page
// d2k_hidden.cpp opens (5 pages), "B" there. The game type stays $FFFF: in play is d2k_hidden::Gridrunner. C would leave
// for the page, whose UP / DOWN go to the other modes: neither gets through.
#include "d2k_pong.h"

#include <cstdio>

#include "d2k_hidden.h"
#include "host.h"

namespace d2k_pong {
namespace {

bool on = false;
int target = 3;   // (the game type wanted: 3 Plazma Pong, 0 Classic; kGridrunner)
const char* Name() { return target == 3 ? "plazma pong" : target == kGridrunner ? "gridrunner" : "classic"; }
enum Phase { kToSelector, kToPong, kOptions, kDone } phase = kToSelector;
int frame = 0, wait = 0, hold = 0, held = 0, downs = 0, last_type = 2;
bool other = false;   // (another mode came instead)
bool start = true;    // (false: to the selector's page and no further - Classic, after its first game)

}  // namespace

void Enable(int type) { on = true, target = type; }
bool On() { return on && phase != kDone; }
bool ForGridrunner() { return on && target == kGridrunner; }

uint16_t Buttons(uint8_t* ram) {
  if (!on) return 0;
  const int type = ram[0x18CD4A] << 8 | ram[0x18CD4B];
  if (phase == kDone) {   // (Classic: after a game the selector, brought up by the player - to Classic again)
    if (other || target != 0 || type > 3 || type == target) return 0;
    std::fprintf(stderr, "classic: the title (type %d) - back to the Classic page\n", type);
    last_type = type, phase = kToSelector, hold = 0, wait = 0, start = false;
  }
  ++frame;
  if (target == 3) ram[0xB4C00] |= 0x04;   // (the name NOLAN entered)
  if (phase == kToSelector && type <= 3) last_type = type;   // (every frame: it may change while a press is held)
  if (hold > 0) { --hold; return uint16_t(1u << held); }
  if (wait > 0) { --wait; return 0; }
  auto press = [&](int button, int then) { held = button, hold = 8, wait = then; return uint16_t(1u << button); };
  switch (phase) {
    case kToSelector:
      if (type == 0xFFFF) {
        const int pages = d2k_hidden::On() ? 5 : ram[0xB4C00] & 0x04 ? 4 : 3;
        downs = (target - last_type + pages) % pages;   // (DOWN goes one on: Defender 2000 -> Plazma Pong -> Classic -> Plus)
        std::fprintf(stderr, "%s: the selector, on type %d - %d down\n", Name(), last_type, downs);
        phase = kToPong, wait = 60;
        return 0;
      }
      if (frame > 120) return press(host::B, 90);
      return 0;
    case kToPong:
      if (downs > 0) { --downs; return press(host::DOWN, 100); }
      if (!start) {
        phase = kDone;
        return 0;
      }
      phase = kOptions;
      return press(host::B, 150);
    case kOptions:
      if (type == target || (target == kGridrunner && d2k_hidden::Gridrunner(ram))) {
        std::fprintf(stderr, "%s: running (frame %d)\n", Name(), frame);
        phase = kDone;
        return 0;
      }
      if (type <= 3) {   // (another game started instead: left to the player)
        std::fprintf(stderr, "%s: game type %d came instead - stopped\n", Name(), type);
        phase = kDone, other = true;
        return 0;
      }
      return press(host::B, 150);
    case kDone: break;
  }
  return 0;
}

uint16_t Hidden(const uint8_t* ram) {
  if (ForGridrunner() && phase == kDone && !other)
    return uint16_t(1u << host::Y | (d2k_hidden::Gridrunner(ram) ? 0u : 1u << host::UP | 1u << host::DOWN));
  if (!on || target != 0 || phase != kDone || other || (ram[0x18CD4A] << 8 | ram[0x18CD4B]) != 0xFFFF) return 0;
  return uint16_t(1u << host::UP | 1u << host::DOWN);
}

bool Wanted() { return on; }
bool Running() { return on && target == 3 && phase == kDone && !other; }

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
