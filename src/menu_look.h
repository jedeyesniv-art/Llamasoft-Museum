// menu_look.h - THE LOOK of every settings menu in the collection (owner 2026-12-28: the same in all the games): the
// launcher's - a near-black panel, warm white text in the clean sans (Inter), the selection a warm white bar with
// rust red text; square, still, no glow. The menus themselves (src/menu.cpp and the folded-in collections' own:
// src/tempest, src/lightsynth, src/atari/d2k, Trip-A-Tron's, Neon Rev's) keep their items, settings and input; each
// hands its shown rows to Draw here, so a change to the look is made once.
//
// The painter P draws: menu_look_sdl.h's for SDL's 2D renderer; Neon Rev's own (Direct3D 9). It has
//   float Width(const std::string&, float size, Weight);
//   void Text(const std::string&, float x, float y, float size, Col, float a, int align, Weight);   (as sans::Text)
//   void Rect(float x, float y, float w, float h, Col, float a);
// Sizes in units of a 1080-line screen.
#pragma once
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <string>
#include <utility>
#include <vector>

#include "titled.h"

namespace menulook {

struct Col { float r, g, b; };
enum class Weight { Regular, Medium, SemiBold, Bold };   // (as sansfont.h's)

constexpr Col kPanel{24 / 255.f, 20 / 255.f, 18 / 255.f}, kInk{250 / 255.f, 238 / 255.f, 214 / 255.f};
constexpr Col kSoft{200 / 255.f, 188 / 255.f, 168 / 255.f}, kRust{170 / 255.f, 70 / 255.f, 20 / 255.f};

#ifdef __ANDROID__   // (a phone: read closer, its rows tapped with a finger - about 5 mm each)
constexpr float kRow = 58;
inline float Unit(int h) { return std::max(0.5f, h / 1080.f) * 1.35f; }
#else
constexpr float kRow = 40;
inline float Unit(int h) { return std::max(0.5f, h / 1080.f); }
#endif

struct Line {              // one shown row
  int item = 0;            // its index in the menu's items (for the hits)
  std::string label, value;   // (pad buttons' names already filled in; the label's leading spaces indent it further)
  int indent = 0;          // steps in from the left
  bool head = false;       // a section's or a fold's name
  bool folds = false, open = false;   // it folds; it is open
  bool selected = false;
  bool steps = false;      // Left / Right change it: < value > while selected
  bool number = false;     // its value is a number (its touch buttons: - and +, else < and >)
  bool changed = false;    // not its default (marked *)
};

// Item k of a menu as a row (the menus' Item / Kind are alike, each in its own namespace). value: its value as text; folds / open: a section or fold; fullscreen: the button that
// shows On / Off (it steps too).
template <class Item>
Line LineOf(const Item& it, int k, int selected, bool folds, bool open, bool fullscreen, std::string label, std::string value) {
  using K = decltype(it.kind);
  Line l;
  l.item = k;
  l.label = std::move(label), l.value = std::move(value);
  // sections' items 2 steps in, a fold's items 4
  l.indent = it.kind == K::Header || it.section < 0 ? 0 : it.sub >= 0 ? 4 : 2;
  l.head = it.kind == K::Header || it.kind == K::Sub || folds;
  l.folds = folds, l.open = open;
  l.selected = k == selected;
  l.number = it.kind == K::Number;
  l.steps = it.kind == K::Choice || it.kind == K::Number || fullscreen;
  return l;
}

struct Panel {
  std::string title;       // "GAME - SETTINGS": the game big, the rest under it
  std::string help;        // at the bottom, wrapped
  std::string typed, typed_label;   // (a phone's keyboard over the rows: what is typed, shown in the title's place)
  bool paused_note = false;   // "game paused" beside the subtitle
  bool right = false;      // from the right side
  bool fingers = false;    // worked by touch: a stepping row has buttons either side of its value
  bool free = false;       // the list stands where a finger left it (menu_touch.h), wherever the selection is
  float shown = 1;         // the slide: 0 out .. 1 in (Shown01)
  std::vector<Line> lines;
};

struct Hits { float x0 = 0, x1 = 0, line = 40; };   // the panel's sides and a row's height as drawn

// How far in the panel is: since_ns after it opened / closed, over slide_ns, eased.
inline float Shown01(bool open, unsigned long long since_ns, unsigned long long slide_ns) {
  const float t = std::clamp(float(double(since_ns) / double(slide_ns)), 0.f, 1.f);
  const float s = open ? t : 1 - t;
  return 1 - (1 - s) * (1 - s);
}

template <class P>
std::vector<std::string> Wrap(P& p, const std::string& s, float size, float width, Weight w) {
  std::vector<std::string> lines;
  std::string cur;
  for (size_t i = 0; i <= s.size();) {
    const size_t sp = s.find(' ', i);
    const std::string word = s.substr(i, sp == std::string::npos ? std::string::npos : sp - i);
    const std::string t = cur.empty() ? word : cur + " " + word;
    if (!cur.empty() && p.Width(t, size, w) > width) {
      lines.push_back(cur);
      cur = word;
    } else {
      cur = t;
    }
    if (sp == std::string::npos) break;
    i = sp + 1;
  }
  if (!cur.empty()) lines.push_back(cur);
  return lines;
}

// Draws the panel. scroll: the menu's own (in rows), kept so the selection is in view. hit(item, y0, y1, value_x0,
// value_mid): each row as drawn, for a finger.
template <class P, class Hit>
Hits Draw(P& p, int w, int h, const Panel& m, float& scroll, Hit hit) {
  const float u = Unit(h);
  const float ts = 26 * u, lh = std::round(kRow * u), step = 15 * u;   // text size / line height / one indent step
  const float pad = 40 * u;
  const float pw = std::floor(std::min(float(w), std::max(w * 0.46f, 880 * u)));                // panel width
  const float ox = std::round(m.right ? w - pw * m.shown : -pw * (1 - m.shown));   // the slide (in from its side)
  const float x0 = ox + pad, room = pw - 2 * pad;

  p.Rect(0, 0, float(w), float(h), kPanel, 0.45f * m.shown);   // the game behind, dimmed
  p.Rect(ox, 0, pw, float(h), kPanel, 0.97f);

  // Title: the game (big) and "Settings - game paused" under it; a rule.
  std::string name = m.title, sub = "Settings";
  if (size_t d = m.title.find(" - "); d != std::string::npos) name = m.title.substr(0, d), sub = m.title.substr(d + 3);
  name = sans::TitledText(name), sub = sans::TitledText(sub);
  const bool typing = !m.typed_label.empty();
  if (typing) name = m.typed, sub = m.typed_label;
  float tu = 40 * u;
  if (const float tw = p.Width(name, tu, Weight::SemiBold); tw > room) tu *= room / tw;
  p.Text(name, x0, pad - 6 * u, tu, kInk, 1.f, -1, Weight::SemiBold);
  const float sub_y = pad + 46 * u;
  p.Text(m.paused_note && !typing ? sub + "  -  game paused" : sub, x0, sub_y, 22 * u, kSoft, 1.f, -1, Weight::Regular);
  const float rule_y = sub_y + 44 * u;
  p.Rect(x0, rule_y, room, std::max(1.f, std::round(2 * u)), kInk, 0.5f);

  // Help at the bottom (wrapped), under its own faint rule.
  const float hs = 20 * u, hlh = std::round(30 * u);
  const auto help_lines = Wrap(p, m.help, hs, room, Weight::Regular);
  const float help_top = h - pad - float(help_lines.size()) * hlh + 6 * u;
  for (size_t k = 0; k < help_lines.size(); ++k)
    p.Text(help_lines[k], x0, help_top + float(k) * hlh, hs, kSoft, 1.f, -1, Weight::Regular);
  const float help_rule = help_top - 20 * u;
  p.Rect(x0, help_rule, room, std::max(1.f, std::round(1 * u)), kInk, 0.25f);
  const float list_top = rule_y + 24 * u, list_bottom = help_rule - 16 * u;

  // Lay out the rows: label wrapped beside a right-aligned value; a long value gets its own line.
  // (fingers: a value stands between its two buttons, in a place as wide for a short one as for most)
  const float bw = 78 * u, least = 4.5f * ts;
  struct Row { const Line* line; std::vector<std::string> label; std::string value; bool value_below; int indent; bool buttons; };
  std::vector<Row> rows;
  int sel_line0 = 0, sel_lines = 1, total = 0;
  for (const Line& it : m.lines) {
    Row r{&it, {}, "", false, 0, false};
    const Weight wt = it.head || it.selected ? Weight::SemiBold : Weight::Regular;
    const size_t lead = std::min(it.label.find_first_not_of(' '), it.label.size());
    std::string text = it.label.substr(lead);
    if (it.head) text = sans::TitledText(text);
    r.indent = it.indent + int(lead);
    const float avail = room - r.indent * step;
    if (it.folds) {
      r.label = Wrap(p, text, ts, avail - 2 * step, wt);
    } else {
      r.value = it.value;
      r.buttons = m.fingers && it.steps && !r.value.empty();
      if (it.selected && it.steps && !r.value.empty() && !r.buttons) r.value = "<  " + r.value + "  >";
      float vw = r.value.empty() ? 0 : p.Width(r.value, ts, Weight::Medium) + 2 * step;
      if (r.buttons) vw = std::max(vw - 2 * step, least) + 2 * bw + 3 * step;
      float lw = avail - vw;
      if (vw > 0 && p.Width(text, ts, wt) > lw && lw < avail / 2) { r.value_below = true; lw = avail; }
      r.label = Wrap(p, text, ts, lw, wt);
    }
    if (r.label.empty()) r.label.push_back("");
    const int n = int(r.label.size()) + (r.value_below ? 1 : 0);
    if (it.selected) sel_line0 = total, sel_lines = n;
    total += n;
    rows.push_back(std::move(r));
  }
  // Scroll so the selection is in view.
  const int view_lines = std::max(1, int((list_bottom - list_top) / lh));
  if (!m.free && sel_line0 < scroll) scroll = float(sel_line0);
  if (!m.free && sel_line0 + sel_lines > scroll + view_lines) scroll = float(sel_line0 + sel_lines - view_lines);
  scroll = std::clamp(scroll, 0.f, float(std::max(0, total - view_lines)));

  if (!m.free) scroll = std::round(scroll);   // (whole rows, but under a finger)
  const float text_dy = std::round((lh - ts) / 2 - 2 * u);
  float y = list_top - scroll * lh;
  for (const Row& r : rows) {
    const Line& it = *r.line;
    const int n = int(r.label.size()) + (r.value_below ? 1 : 0);
    if (const float y0 = std::max(y, list_top), y1 = std::min(y + n * lh, list_bottom); y1 > y0) {
      const float vw = r.value.empty() ? 0 : p.Width(r.value, ts, Weight::Medium);
      if (r.buttons) {
        const float place = std::max(vw, least) + 2 * bw + 2 * step;
        hit(it.item, y0, y1, ox + pw - pad - place - step, ox + pw - pad - place / 2);
      } else {
        hit(it.item, y0, y1, ox + pw - pad - vw - 2 * step, ox + pw - pad - vw / 2);
      }
      if (it.selected)   // the selection: a warm white bar, its text rust red
        p.Rect(ox + pad - 14 * u, y0, room + 28 * u, y1 - y0, kInk, 1.f);
    }
    // how much of a line at ly is seen: all or nothing; pulled by a finger it fades at the list's edges
    auto seen = [&](float ly) {
      const float over = std::max(list_top - ly, ly + lh - list_bottom);
      return over <= 0.5f ? 1.f : m.free ? std::clamp(1 - over / (lh * 0.4f), 0.f, 1.f) : 0.f;
    };
    auto in_view = [&](float ly) { return seen(ly) > 0; };
    float lx = x0 + r.indent * step;
    const Col lc = it.selected ? kRust : it.head ? kInk : kSoft;
    const Weight wt = it.head || it.selected ? Weight::SemiBold : Weight::Regular;
    if (it.folds) {
      if (in_view(y)) p.Text(it.open ? "\xe2\x80\x93" : "+", lx + step * 0.6f, y + text_dy, ts, lc, seen(y), 0, Weight::SemiBold);
      lx += 2 * step;
    }
    if (it.changed && in_view(y)) p.Text("*", lx - step * 0.8f, y + text_dy, ts, it.selected ? kRust : kInk, seen(y), 0, Weight::Medium);
    for (size_t k = 0; k < r.label.size(); ++k)
      if (in_view(y + k * lh)) p.Text(r.label[k], lx, y + k * lh + text_dy, ts, lc, seen(y + k * lh), -1, wt);
    if (!r.value.empty()) {
      const float vy = r.value_below ? y + r.label.size() * lh : y;
      const float a = seen(vy);
      const Col vc = it.selected ? kRust : kInk;
      if (a > 0 && r.buttons) {
        const float place = std::max(p.Width(r.value, ts, Weight::Medium), least) + 2 * bw + 2 * step, right = ox + pw - pad;
        const float gap = 5 * u, bs = ts * 1.25f, by = vy + std::round((lh - bs) / 2 - 2 * u);
        for (const float bx : {right - place, right - bw}) p.Rect(bx, vy + gap, bw, lh - 2 * gap, vc, 0.16f * a);
        p.Text(it.number ? "\xe2\x80\x93" : "<", right - place + bw / 2, by, bs, vc, a, 0, Weight::SemiBold);
        p.Text(it.number ? "+" : ">", right - bw / 2, by, bs, vc, a, 0, Weight::SemiBold);
        p.Text(r.value, right - place / 2, vy + text_dy, ts, vc, a, 0, Weight::Medium);
      } else if (a > 0) {
        p.Text(r.value, ox + pw - pad, vy + text_dy, ts, vc, a, 1, Weight::Medium);
      }
    }
    y += n * lh;
  }
  // Where in the list: a thin bar at the panel's edge.
  if (total > view_lines) {
    const float view = view_lines * lh, bh = view * view_lines / total, by = list_top + (view - bh) * scroll / (total - view_lines);
    p.Rect(ox + pw - 14 * u, list_top, 5 * u, view, kInk, 0.15f);
    p.Rect(ox + pw - 14 * u, by, 5 * u, bh, kInk, 1.f);
  }
  return {ox, ox + pw, lh};
}

// A short message (a track's title, an effect's name, a setting changed): small, in the lower left corner, on a faint
// dark backing; it comes and goes quickly (owner 2026-12-30: "less obtrusive" - it was a big light box in the middle).
// Every frame while now < until. Kept up from frame to frame it stays; new words change in place.
template <class P>
void DrawToast(P& p, int w, int h, const std::string& message, uint64_t now, uint64_t until) {
  constexpr uint64_t kIn = 150000000, kOut = 250000000;
  static uint64_t from = 0, last = 0;
  if (now < last || now - last > kOut) from = now;   // (not up a moment ago)
  last = now;
  const float a = std::min(std::min(1.f, float(now - from) / kIn), until > now ? std::min(1.f, float(until - now) / kOut) : 0.f);
  if (a <= 0) return;
  const float u = Unit(h), edge = 36 * u, pad = 14 * u;
  const std::string text = sans::TitledText(message);
  float ts = 19 * u, tw = p.Width(text, ts, Weight::Medium);
  if (const float room = w - 2 * edge - 2 * pad; tw > room && room > 0) ts *= room / tw, tw = room;   // (a narrow window)
  const float bh = ts * 1.9f, by = std::round(h - edge - bh);
  p.Rect(edge, by, tw + 2 * pad, bh, kPanel, 0.55f * a);
  p.Text(text, edge + pad, by + (bh - ts) / 2 - 2 * u, ts, kInk, a, -1, Weight::Medium);
}

}  // namespace menulook
