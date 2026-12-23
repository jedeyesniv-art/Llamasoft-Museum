// launcher_docs.cpp - the games' documents in the launcher; see launcher_docs.h.
#include "launcher_docs.h"

#include "sansfont.h"
#include "src/webp/decode.h"

#include <algorithm>
#include <atomic>
#include <cctype>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <fstream>
#include <iterator>
#include <map>
#include <memory>
#include <thread>

namespace fs = std::filesystem;

namespace ldocs {
namespace {

using sans::Col;
constexpr Col kInk{250 / 255.f, 238 / 255.f, 214 / 255.f};   // (launcher_view.cpp's colours)
constexpr Col kDark{24 / 255.f, 20 / 255.f, 18 / 255.f};
constexpr Col kSoft{236 / 255.f, 214 / 255.f, 190 / 255.f};
constexpr Col kDim{200 / 255.f, 188 / 255.f, 168 / 255.f};
constexpr Col kHead{236 / 255.f, 140 / 255.f, 74 / 255.f};

constexpr float kFoot = 72;        // the bar under the page, in 1080ths of the height
constexpr float kStripW = 820;     // a tall strip opens this wide (an instruction sheet much taller than wide)
constexpr float kTall = 2;
constexpr float kSharp = 2.5f, kClosest = 3;   // the closest: a page's dot this many of the screen's, or so many times the first size

SDL_Renderer* g_ren = nullptr;
fs::path g_dir;
std::map<std::string, std::vector<Doc>> g_lists;
std::map<std::string, SDL_Texture*> g_thumbs;

std::string ReadFile(const fs::path& p) {
  std::ifstream f(p, std::ios::binary);
  return std::string(std::istreambuf_iterator<char>(f), {});
}

// ---- the lists: documents.py's JSON - an array of objects of strings, true, and pages [[w, h], ...] ----
struct Json {
  const std::string& s;
  size_t i = 0;
  bool ok = true;
  char Peek() {
    while (i < s.size() && std::isspace(static_cast<unsigned char>(s[i]))) ++i;
    return i < s.size() ? s[i] : 0;
  }
  bool Take(char c) {
    if (Peek() != c) return false;
    ++i;
    return true;
  }
  static void Utf8(std::string& out, unsigned c) {
    if (c < 0x80) out += char(c);
    else if (c < 0x800) out += char(0xc0 | c >> 6), out += char(0x80 | (c & 63));
    else if (c < 0x10000) out += char(0xe0 | c >> 12), out += char(0x80 | (c >> 6 & 63)), out += char(0x80 | (c & 63));
    else out += char(0xf0 | c >> 18), out += char(0x80 | (c >> 12 & 63)), out += char(0x80 | (c >> 6 & 63)), out += char(0x80 | (c & 63));
  }
  unsigned Hex4() {
    const unsigned c = i + 4 <= s.size() ? unsigned(std::strtoul(s.substr(i, 4).c_str(), nullptr, 16)) : 0;
    i = std::min(s.size(), i + 4);
    return c;
  }
  std::string String() {
    std::string out;
    if (!Take('"')) { ok = false; return out; }
    while (i < s.size() && s[i] != '"') {
      if (s[i] != '\\') { out += s[i++]; continue; }
      if (++i >= s.size()) break;
      const char c = s[i++];
      if (c == 'u') {
        unsigned cp = Hex4();
        if (cp >= 0xd800 && cp < 0xdc00 && s.compare(i, 2, "\\u") == 0) i += 2, cp = 0x10000 + ((cp - 0xd800) << 10) + (Hex4() - 0xdc00);
        Utf8(out, cp);
      } else out += c == 'n' ? '\n' : c == 't' ? '\t' : c;
    }
    if (i < s.size()) ++i; else ok = false;
    return out;
  }
  int Number() {
    Peek();
    char* end = nullptr;
    const double v = std::strtod(s.c_str() + i, &end);
    if (end == s.c_str() + i) ok = false;
    i = size_t(end - s.c_str());
    return int(v);
  }
  void Skip() {   // a value of no interest: true, a number
    while (i < s.size() && s[i] != ',' && s[i] != '}' && s[i] != ']') ++i;
  }
};

std::vector<Doc> ReadList(const std::string& text) {
  std::vector<Doc> out;
  Json j{text};
  if (!j.Take('[')) return out;
  while (j.ok && j.Take('{')) {
    Doc d;
    bool words = false;
    std::string path;
    do {
      const std::string key = j.String();
      if (!j.Take(':')) { j.ok = false; break; }
      if (key == "pages") {
        if (!j.Take('[')) j.ok = false;
        while (j.ok && j.Take('[')) {
          const int w = j.Number();
          j.Take(',');
          const int h = j.Number();
          if (!j.Take(']') || w < 1 || h < 1) j.ok = false;
          d.pages.push_back({w, h});
          j.Take(',');
        }
        if (!j.Take(']')) j.ok = false;
      } else if (j.Peek() == '"') {
        const std::string v = j.String();
        if (key == "path") path = v;
        else if (key == "kind") d.kind = v;
        else if (key == "about") d.about = v;
      } else {
        words |= key == "text";
        j.Skip();
      }
    } while (j.ok && j.Take(','));
    if (!j.Take('}')) j.ok = false;
    if (!j.ok) break;
    const fs::path at = g_dir / fs::path(std::u8string(path.begin(), path.end()));
    d.path = words ? fs::path(at.wstring() + L".txt") : at;
    std::error_code ec;
    if (!path.empty() && words == d.pages.empty() && fs::exists(d.path, ec)) out.push_back(std::move(d));
    j.Take(',');
  }
  if (!j.ok) std::fprintf(stderr, "documents: a list could not be read whole\n");
  return out;
}

// ---- the pictures: a page and its halves (a big scan drawn small stays smooth: SDL has no mipmaps) ----
struct Level { int w = 0, h = 0; std::vector<uint8_t> px; };   // RGBA
std::vector<Level> Decode(const fs::path& file, int least) {
  const std::string raw = ReadFile(file);
  Level a;
  const auto* data = reinterpret_cast<const uint8_t*>(raw.data());
  if (!WebPGetInfo(data, raw.size(), &a.w, &a.h)) return {};
  a.px.resize(size_t(a.w) * a.h * 4);
  if (!WebPDecodeRGBAInto(data, raw.size(), a.px.data(), a.px.size(), a.w * 4)) return {};
  std::vector<Level> out;
  out.push_back(std::move(a));
  while (out.back().w / 2 >= least) {
    const Level& b = out.back();
    Level c;
    c.w = b.w / 2, c.h = std::max(1, b.h / 2);
    c.px.resize(size_t(c.w) * c.h * 4);
    for (int y = 0; y < c.h; ++y) {
      const uint8_t* r0 = &b.px[size_t(y) * 2 * b.w * 4];
      const uint8_t* r1 = &b.px[size_t(std::min(y * 2 + 1, b.h - 1)) * b.w * 4];
      uint8_t* o = &c.px[size_t(y) * c.w * 4];
      for (int x = 0; x < c.w; ++x)
        for (int k = 0; k < 4; ++k) o[x * 4 + k] = uint8_t((r0[x * 8 + k] + r0[x * 8 + 4 + k] + r1[x * 8 + k] + r1[x * 8 + 4 + k] + 2) / 4);
    }
    out.push_back(std::move(c));
  }
  return out;
}
SDL_Texture* Upload(const Level& l) {
  SDL_Texture* t = SDL_CreateTexture(g_ren, SDL_PIXELFORMAT_RGBA32, SDL_TEXTUREACCESS_STATIC, l.w, l.h);
  if (!t) return nullptr;
  SDL_UpdateTexture(t, nullptr, l.px.data(), l.w * 4);
  SDL_SetTextureBlendMode(t, SDL_BLENDMODE_BLEND);
  SDL_SetTextureScaleMode(t, SDL_SCALEMODE_LINEAR);
  return t;
}

// ---- the reader ----
struct Job {   // a page read off the main thread; let go of early, it ends by itself
  std::atomic<bool> done{false};
  std::vector<Level> levels;
};
struct Page {
  std::shared_ptr<Job> job;
  std::vector<SDL_Texture*> tex;   // whole, half, quarter ...
  bool failed = false;
};
struct Para { char kind; std::string text; };   // 'p' a paragraph, 'h' a heading, 's' a small one, 'b' a bullet
struct Line { std::string text; char kind; float y; bool dot; };

bool g_open = false;
Doc g_doc;
std::string g_title;
int g_page = 0;
float g_zoom = 1, g_ax = 0.5f, g_ay = 0;   // over the first size; what the view's middle looks at (0 .. 1 of the page)
std::map<int, Page> g_pages;
std::vector<Para> g_paras;
std::vector<Line> g_lines;
float g_wrapped = 0, g_length = 0, g_scroll = 0, g_most = 0;
bool g_drag = false;
float g_dragged = 0;
struct Button { float x, y, w, h; int act; };   // the foot's words, tapped: 1 page on, 2 back, -1 page back
std::vector<Button> g_buttons;
int g_w = 1, g_h = 1;

float U() { return g_h / 1080.f; }
void Fill(float x, float y, float w, float h, Col c, float a = 1) {
  SDL_SetRenderDrawBlendMode(g_ren, SDL_BLENDMODE_BLEND);
  SDL_SetRenderDrawColorFloat(g_ren, c.r, c.g, c.b, a);
  const SDL_FRect r{std::round(x), std::round(y), std::round(w), std::round(h)};
  SDL_RenderFillRect(g_ren, &r);
}

bool Scan() { return !g_doc.pages.empty(); }
float Pw() { return float(g_doc.pages[g_page].first); }
float Ph() { return float(g_doc.pages[g_page].second); }
SDL_FRect Area() { return {24 * U(), 24 * U(), g_w - 48 * U(), g_h - (48 + kFoot) * U()}; }
float Whole() { return std::min(Area().w / Pw(), Area().h / Ph()); }
bool Tall() { return Ph() / Pw() > kTall; }
float First() { return Tall() ? std::min(kStripW * U(), Area().w) / Pw() : Whole(); }
void SetZoom(float z) { g_zoom = std::clamp(z, Whole() / First(), std::max(kClosest, kSharp / First())); }

SDL_FRect Hold() {   // the page's place, the view kept on it (a side that fits stands in the middle)
  const SDL_FRect a = Area();
  const float w = Pw() * First() * g_zoom, h = Ph() * First() * g_zoom;
  auto keep = [](float at, float room, float size) {
    const float half = room / size / 2;
    return half >= 0.5f ? 0.5f : std::clamp(at, half, 1 - half);
  };
  g_ax = keep(g_ax, a.w, w), g_ay = keep(g_ay, a.h, h);
  return {a.x + a.w / 2 - g_ax * w, a.y + a.h / 2 - g_ay * h, w, h};
}

void Drop(Page& p) {
  for (SDL_Texture* t : p.tex)
    if (t) SDL_DestroyTexture(t);
  p.tex.clear();
}
void GoPage(int p) {
  if (!Scan() || p < 0 || p >= int(g_doc.pages.size())) return;
  const bool first = g_pages.empty();
  g_page = p;
  if (first || Tall()) g_zoom = 1;   // (else as close as the page before)
  g_ax = 0.5f, g_ay = 0;             // (its top: Hold keeps the page in the view)
  for (auto it = g_pages.begin(); it != g_pages.end();) {
    if (std::abs(it->first - p) > 1) Drop(it->second), it = g_pages.erase(it);
    else ++it;
  }
  for (const int k : {p, p + 1, p - 1}) {
    if (k < 0 || k >= int(g_doc.pages.size()) || g_pages.count(k)) continue;
    char name[16];
    std::snprintf(name, sizeof(name), "%02d.webp", k + 1);
    auto job = std::make_shared<Job>();
    g_pages[k].job = job;
    std::thread([job, file = g_doc.path / name] {
      job->levels = Decode(file, 400);
      job->done = true;
    }).detach();
  }
}

std::string Plain(std::string s) {   // the few marks the launcher's font lacks
  for (const auto& [a, b] : {std::pair{"\xe2\x80\xb3", "\""}, {"\xe2\x80\xb2", "'"}, {"\xe2\x8c\x90", ""}, {"\xc2\x81", ""}})
    for (size_t at; (at = s.find(a)) != std::string::npos;) s.replace(at, std::string(a).size(), b);
  return s;
}
float PanelW() { return std::min(g_w - 48 * U(), 1180 * U()); }
void LayWords() {   // the words in lines, once a size
  const float u = U(), width = PanelW() - 140 * u;
  if (g_wrapped == width) return;
  const float part = g_length > 0 ? g_scroll / g_length : 0;
  g_wrapped = width;
  g_lines.clear();
  float y = 0;
  for (const Para& p : g_paras) {
    const bool head = p.kind == 'h' || p.kind == 's';
    const float size = (p.kind == 'h' ? 30 : 23) * u, step = size * 1.5f, in = p.kind == 'b' ? 28 * u : 0;
    if (head && y > 0) y += 18 * u;
    bool first = true;
    for (const std::string& l : sans::Wrap(p.text, size, width - in, head ? sans::SemiBold : sans::Regular))
      g_lines.push_back({l, p.kind, y, p.kind == 'b' && first}), y += step, first = false;
    y += (p.kind == 'b' ? 6 : head ? 4 : 16) * u;
  }
  g_length = y;
  g_scroll = part * y;
}

void Pan(float dx, float dy) {   // the picture moved by so many pixels
  if (Scan()) {
    const SDL_FRect r = Hold();
    g_ax -= dx / r.w, g_ay -= dy / r.h;
  } else g_scroll = std::clamp(g_scroll - dy, 0.f, g_most);
}

void Foot() {
  const float u = U(), h = kFoot * u, y = g_h - h, size = 20 * u, ty = y + (h - size) / 2 - 2 * u;
  Fill(0, y, float(g_w), h, kDark);
  g_buttons.clear();
  float x = g_w - 40 * u;
  auto part = [&](const std::string& s, int act) {
    const float w = sans::RichWidth(s, size, sans::Medium);
    x -= w;
    sans::Rich(g_ren, s, x, ty, size, kInk, kDark, 1, -1, sans::Medium);
    if (act) g_buttons.push_back({x - 16 * u, y, w + 32 * u, h, act});
    x -= 36 * u;
  };
  part("{B}  Back", 2);
  part(Scan() ? "\xe2\x86\x91 \xe2\x86\x93  Move" : "\xe2\x86\x91 \xe2\x86\x93  Scroll", 0);
  if (Scan()) part("{LT} {RT}  Zoom", 0);
  if (g_doc.pages.size() > 1) {
    part("{RB}  Next page", 1);
    part("{LB}", -1);
  }
  std::string where;
  if (g_doc.pages.size() > 1) where = "     " + std::to_string(g_page + 1) + " / " + std::to_string(g_doc.pages.size());
  const float room = x - 40 * u - sans::Width(where, size, sans::Medium);
  const std::string name = sans::Fit(g_title + ": " + g_doc.kind + ", " + g_doc.about, size, room, sans::SemiBold);
  sans::Text(g_ren, name, 40 * u, ty, size, kInk, 1, -1, sans::SemiBold);
  sans::Text(g_ren, where, 40 * u + sans::Width(name, size, sans::SemiBold), ty, size, kDim, 1, -1, sans::Medium);
}

}  // namespace

void Init(SDL_Renderer* ren, const fs::path& base) {
  g_ren = ren;
  std::error_code ec;
  for (const fs::path& d : {base / "museum" / "files" / "documents", base / "documents", base / ".." / "Museum" / "documents"})
    if (fs::is_directory(d, ec)) { g_dir = d; return; }
}

void Shutdown() {
  Close();
  for (auto& [k, t] : g_thumbs)
    if (t) SDL_DestroyTexture(t);
  g_thumbs.clear();
}

const std::vector<Doc>& For(const std::string& id) {
  if (auto it = g_lists.find(id); it != g_lists.end()) return it->second;
  std::vector<Doc> list;
  std::error_code ec;
  if (const fs::path f = g_dir / (id + ".json"); !g_dir.empty() && fs::exists(f, ec)) list = ReadList(ReadFile(f));
  return g_lists[id] = std::move(list);
}

SDL_Texture* Thumb(const Doc& d) {
  if (d.pages.empty()) return nullptr;
  const std::string key = d.path.string();
  if (auto it = g_thumbs.find(key); it != g_thumbs.end()) return it->second;
  const std::vector<Level> l = Decode(d.path / "thumb.webp", 1 << 20);
  return g_thumbs[key] = l.empty() ? nullptr : Upload(l[0]);
}

bool IsOpen() { return g_open; }

void Open(const Doc& d, const std::string& game) {
  Close();
  g_doc = d;
  g_title = game;
  g_open = true;
  g_page = 0;
  g_scroll = g_length = g_wrapped = 0;
  SDL_GetRenderOutputSize(g_ren, &g_w, &g_h);
  if (Scan()) { GoPage(0); return; }
  const std::string text = Plain(ReadFile(d.path));
  for (size_t i = 0; i < text.size();) {
    size_t e = text.find('\n', i);
    if (e == std::string::npos) e = text.size();
    std::string l = text.substr(i, e - i);
    i = e + 1;
    while (!l.empty() && (l.back() == '\r' || l.back() == ' ')) l.pop_back();
    if (l.empty()) continue;
    if (l.rfind("## ", 0) == 0) g_paras.push_back({'s', l.substr(3)});
    else if (l.rfind("# ", 0) == 0) g_paras.push_back({'h', l.substr(2)});
    else if (l.rfind("- ", 0) == 0) g_paras.push_back({'b', l.substr(2)});
    else g_paras.push_back({'p', l});
  }
}

void Close() {
  g_open = g_drag = false;
  for (auto& [k, p] : g_pages) Drop(p);
  g_pages.clear();
  g_paras.clear();
  g_lines.clear();
}

void HandleEvent(const SDL_Event& e, bool live) {
  if (!g_open) return;
  if (e.type == SDL_EVENT_MOUSE_BUTTON_UP) {
    const bool tap = g_drag && g_dragged < 12 * U();
    g_drag = false;
    if (!tap || !live) return;
    SDL_Event at = e;
    SDL_ConvertEventToRenderCoordinates(g_ren, &at);
    for (const Button& b : g_buttons)
      if (at.button.x >= b.x && at.button.x < b.x + b.w && at.button.y >= b.y && at.button.y < b.y + b.h) {
        if (b.act == 2) Close();
        else GoPage(g_page + b.act);
        return;
      }
    return;
  }
  if (!live) return;
  if (e.type == SDL_EVENT_MOUSE_BUTTON_DOWN && e.button.button == SDL_BUTTON_LEFT) g_drag = true, g_dragged = 0;
  else if (e.type == SDL_EVENT_MOUSE_MOTION && g_drag) {
    SDL_Event at = e;
    SDL_ConvertEventToRenderCoordinates(g_ren, &at);
    g_dragged += std::fabs(at.motion.xrel) + std::fabs(at.motion.yrel);
    Pan(at.motion.xrel, at.motion.yrel);
  } else if (e.type == SDL_EVENT_MOUSE_WHEEL) {
    if (Scan()) SetZoom(g_zoom * std::pow(1.15f, e.wheel.y));
    else Pan(0, e.wheel.y * 90 * U());
  }
  const int b = e.type == SDL_EVENT_GAMEPAD_BUTTON_DOWN ? int(e.gbutton.button) : -1;
  const SDL_Scancode k = e.type == SDL_EVENT_KEY_DOWN ? e.key.scancode : SDL_SCANCODE_UNKNOWN;
  if (b == SDL_GAMEPAD_BUTTON_EAST || b == SDL_GAMEPAD_BUTTON_LEFT_STICK || b == SDL_GAMEPAD_BUTTON_BACK ||
      k == SDL_SCANCODE_ESCAPE || k == SDL_SCANCODE_BACKSPACE || k == SDL_SCANCODE_D) {
    if (k == SDL_SCANCODE_UNKNOWN || !e.key.repeat) Close();
  } else if (Scan() && (b == SDL_GAMEPAD_BUTTON_LEFT_SHOULDER || b == SDL_GAMEPAD_BUTTON_DPAD_LEFT || k == SDL_SCANCODE_PAGEUP ||
                        k == SDL_SCANCODE_LEFT)) GoPage(g_page - 1);
  else if (Scan() && (b == SDL_GAMEPAD_BUTTON_RIGHT_SHOULDER || b == SDL_GAMEPAD_BUTTON_DPAD_RIGHT || k == SDL_SCANCODE_PAGEDOWN ||
                      k == SDL_SCANCODE_RIGHT)) GoPage(g_page + 1);
  else if (!Scan() && (b == SDL_GAMEPAD_BUTTON_RIGHT_SHOULDER || k == SDL_SCANCODE_PAGEDOWN)) Pan(0, -g_h * 0.75f);
  else if (!Scan() && (b == SDL_GAMEPAD_BUTTON_LEFT_SHOULDER || k == SDL_SCANCODE_PAGEUP)) Pan(0, g_h * 0.75f);
}

void Draw(double dt_in, SDL_Gamepad* pad, bool keys) {
  if (!g_open) return;
  SDL_GetRenderOutputSize(g_ren, &g_w, &g_h);
  const float dt = float(std::min(dt_in, 0.05)), u = U();
  float closer = 0, mx = 0, my = 0;
  if (pad) {
    auto axis = [&](SDL_GamepadAxis a) { return SDL_GetGamepadAxis(pad, a) / 32767.f; };
    closer = axis(SDL_GAMEPAD_AXIS_RIGHT_TRIGGER) - axis(SDL_GAMEPAD_AXIS_LEFT_TRIGGER);
    for (const auto& [ax, ay] : {std::pair{SDL_GAMEPAD_AXIS_LEFTX, SDL_GAMEPAD_AXIS_LEFTY}, {SDL_GAMEPAD_AXIS_RIGHTX, SDL_GAMEPAD_AXIS_RIGHTY}}) {
      const float x = axis(ax), y = axis(ay), l = std::hypot(x, y);
      if (l > 0.2f && l > std::hypot(mx, my)) {
        const float k = std::min((l - 0.2f) / 0.8f, 1.f) / l;
        mx = x * k, my = y * k;
      }
    }
    if (SDL_GetGamepadButton(pad, SDL_GAMEPAD_BUTTON_DPAD_DOWN)) my = 1;
    if (SDL_GetGamepadButton(pad, SDL_GAMEPAD_BUTTON_DPAD_UP)) my = -1;
  }
  if (keys) {
    const bool* k = SDL_GetKeyboardState(nullptr);
    if (k[SDL_SCANCODE_DOWN]) my = 1;
    if (k[SDL_SCANCODE_UP]) my = -1;
    if (k[SDL_SCANCODE_SPACE] || k[SDL_SCANCODE_EQUALS]) closer = 1;
    if (k[SDL_SCANCODE_C] || k[SDL_SCANCODE_MINUS]) closer = -1;
  }
  if (Scan() && std::fabs(closer) > 0.08f) SetZoom(g_zoom * std::exp(closer * 1.5f * dt));
  if (mx != 0 || my != 0) {
    const float k = std::hypot(mx, my) * 1300 * u * dt;
    Pan(-mx * k, -my * k);
  }

  SDL_SetRenderClipRect(g_ren, nullptr);
  Fill(0, 0, float(g_w), float(g_h), kDark, 0.93f);
  if (Scan()) {
    for (auto& [n, p] : g_pages)   // (one a frame: each is a copy to the card)
      if (p.job && p.job->done) {
        for (const Level& l : p.job->levels) p.tex.push_back(Upload(l));
        p.failed = p.tex.empty();
        if (p.failed) std::fprintf(stderr, "documents: page %d of %s could not be read\n", n + 1, g_doc.path.string().c_str());
        p.job.reset();
        break;
      }
    SetZoom(g_zoom);   // (the window may have changed)
    const SDL_FRect r = Hold();
    Fill(r.x, r.y, r.w, r.h, {0.2f, 0.19f, 0.18f});   // (the paper to come)
    const Page& p = g_pages[g_page];
    SDL_Texture* best = nullptr;
    for (SDL_Texture* t : p.tex)   // the smallest that is still as fine as the screen
      if (t && (!best || float(t->w) >= r.w)) best = t;
    if (best) SDL_RenderTexture(g_ren, best, nullptr, &r);
    if (p.failed) sans::Text(g_ren, "This page could not be opened.", g_w / 2.f, g_h * 0.45f, 24 * u, kInk, 1, 0);
  } else {
    const float pw = PanelW(), px = std::round((g_w - pw) / 2), top = 24 * u, bottom = g_h - (kFoot + 24) * u, pad_x = 70 * u;
    LayWords();
    const float head = 150 * u, vt = top + head, view = bottom - vt;
    g_most = std::max(0.f, g_length - view + 40 * u);
    g_scroll = std::clamp(g_scroll, 0.f, g_most);
    Fill(px, top, pw, bottom - top, {0.13f, 0.115f, 0.105f});
    sans::Text(g_ren, sans::Fit(g_doc.kind, 38 * u, pw - 2 * pad_x, sans::SemiBold), px + pad_x, top + 34 * u, 38 * u, kInk, 1, -1, sans::SemiBold);
    sans::Text(g_ren, sans::Fit(g_doc.about, 21 * u, pw - 2 * pad_x), px + pad_x, top + 88 * u, 21 * u, kDim);
    const SDL_Rect clip{int(px), int(vt), int(pw), int(view)};
    SDL_SetRenderClipRect(g_ren, &clip);
    for (const Line& l : g_lines) {
      const float y = vt + l.y - g_scroll;
      if (y < vt - 60 * u || y > bottom) continue;
      if (l.dot) sans::Text(g_ren, "\xe2\x80\xa2", px + pad_x + 6 * u, y, 23 * u, kDim);
      sans::Text(g_ren, l.text, px + pad_x + (l.kind == 'b' ? 28 * u : 0), y, (l.kind == 'h' ? 30 : 23) * u,
                 l.kind == 'h' ? kHead : l.kind == 's' ? kInk : kSoft, 1, -1, l.kind == 'h' || l.kind == 's' ? sans::SemiBold : sans::Regular);
    }
    SDL_SetRenderClipRect(g_ren, nullptr);
    if (g_most > 0) {
      const float bh = std::max(24 * u, view * view / (view + g_most));
      Fill(px + pw - 22 * u, vt, 6 * u, view, {0.2f, 0.18f, 0.16f});
      Fill(px + pw - 22 * u, vt + (view - bh) * g_scroll / g_most, 6 * u, bh, kInk);
    }
  }
  Foot();
}

bool Ready() {
  if (!g_open || !Scan()) return true;
  const auto it = g_pages.find(g_page);
  return it != g_pages.end() && !it->second.job;
}

std::string State() {
  if (!g_open) return "closed";
  char s[96];
  if (Scan()) std::snprintf(s, sizeof(s), "page %d/%d zoom %.2f %s", g_page + 1, int(g_doc.pages.size()), g_zoom,
                            g_pages[g_page].tex.empty() ? "NO PICTURE" : "shown");
  else std::snprintf(s, sizeof(s), "words %d lines scrolled %.0f of %.0f", int(g_lines.size()), g_scroll, g_most);
  return s;
}

}  // namespace ldocs
