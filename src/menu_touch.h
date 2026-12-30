// menu_touch.h - a finger on a settings menu, the same in every one of them (src/menu.cpp and its copy blmenu.cpp; the
// folded-in collections' through src/android/menu_finger.h). What it does:
//   a tap on a row chooses it; on a choice's or a number's - or + button (its value's left / right half) steps it, held
//   there it goes on stepping; a number's name only selects it, a choice's name goes to the next;
//   a drag pulls the LIST (not the selection), let go it glides on; a tap stops it;
//   a tap beside the panel closes the menu.
// The pad's next press brings the selection back into view (free = false).
#pragma once
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <vector>

namespace menulook {

struct Touch {
  struct Row { int item; float y0, y1, value_x0, value_mid; bool choice, number; };   // as last drawn
  enum { kOk = 0, kSelect = 2 };   // Tap::dir besides -1 / +1
  struct Tap { int item = -1, dir = kOk; bool close = false; };
  std::vector<Row> rows;
  float x0 = 0, x1 = 0, line = 40;   // the panel's sides, a row's height
  bool free = false;                 // the list is where the finger left it, wherever the selection is

  // what: 0 down, 1 moved, 2 up, 3 lost. can_pull: false while a button or a text is waited for.
  void Finger(int what, float px, float py, bool can_pull, uint64_t now) {
    if (what == 0) {
      down_ = true, dragged_ = false, repeated_ = false;
      caught_ = std::fabs(speed_) > 1.5f;   // (it stops the gliding list: no tap)
      speed_ = 0;
      y0_ = y_ = py, moved_at_ = now, down_at_ = next_ = now;
      held_ = At(px, py);
    } else if (what == 1 && down_) {
      if (!dragged_ && !repeated_ && std::fabs(py - y0_) > line * 0.35f) dragged_ = true, y_ = py;
      if (dragged_ && can_pull) {
        const float by = (y_ - py) / line;
        const double dt = std::max(0.004, double(now - moved_at_) / 1e9);
        pull_ += by, free = true;
        speed_ += (float(by / dt) - speed_) * 0.4f;
      }
      y_ = py, moved_at_ = now;
    } else if (what >= 2 && down_) {
      down_ = false;
      if (now - moved_at_ > 80'000'000ull || !dragged_) speed_ = 0;   // (held still before it was let go)
      speed_ = std::clamp(speed_, -60.f, 60.f);
      if (what == 2 && !dragged_ && !caught_ && !repeated_) tap_ = held_;
    }
  }

  // The tap since the last call, or the next step of a - / + held down.
  Tap Take(uint64_t now) {
    if (down_ && !dragged_ && !caught_ && (held_.dir == -1 || held_.dir == 1) && held_number_ &&
        now >= down_at_ + 400'000'000ull && now >= next_) {
      repeated_ = true;
      next_ = now + 80'000'000ull;
      return held_;
    }
    Tap t = tap_;
    tap_ = Tap{};
    return t;
  }

  // Before each drawing: the list pulled and gliding. opened: when the menu last opened or closed (a fresh start then).
  void Step(uint64_t now, uint64_t opened, float& scroll) {
    if (opened != opened_) {
      opened_ = opened;
      free = down_ = false, speed_ = pull_ = 0, tap_ = Tap{};
    }
    const float dt = std::min(0.05f, float(double(now - stepped_) / 1e9));
    stepped_ = now;
    if (!down_ && speed_ != 0) {
      pull_ += speed_ * dt;
      speed_ *= std::exp(-3.5f * dt);
      if (std::fabs(speed_) < 0.4f) speed_ = 0;
    }
    if (free) scroll += pull_;
    pull_ = 0;
  }

 private:
  Tap At(float px, float py) {
    held_number_ = false;
    if (px < x0 || px > x1) return {-1, kOk, true};
    for (const Row& r : rows)
      if (py >= r.y0 && py < r.y1) {
        held_number_ = r.number;
        if (!r.choice && !r.number) return {r.item, kOk, false};
        if (px >= r.value_x0) return {r.item, px < r.value_mid ? -1 : 1, false};
        return {r.item, r.number ? int(kSelect) : 1, false};
      }
    return {};
  }
  bool down_ = false, dragged_ = false, caught_ = false, repeated_ = false, held_number_ = false;
  float y0_ = 0, y_ = 0, speed_ = 0, pull_ = 0;   // speed: rows a second
  uint64_t moved_at_ = 0, down_at_ = 0, next_ = 0, stepped_ = 0, opened_ = 0;
  Tap held_, tap_;
};

}  // namespace menulook
