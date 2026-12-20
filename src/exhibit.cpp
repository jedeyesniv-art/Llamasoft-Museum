// exhibit.cpp - see exhibit.h. The one file here that talks to the sockets (Winsock / BSD).
#include "exhibit.h"

#include <cstdio>
#include <cstring>
#include <vector>

#ifdef _WIN32
#include <winsock2.h>
#include <ws2tcpip.h>
typedef SOCKET sock_t;
static const sock_t kNoSock = INVALID_SOCKET;
static void CloseSock(sock_t s) { closesocket(s); }
#else
#include <arpa/inet.h>
#include <netinet/in.h>
#include <netinet/tcp.h>
#include <sys/ioctl.h>
#include <sys/select.h>
#include <sys/socket.h>
#include <unistd.h>
typedef int sock_t;
static const sock_t kNoSock = -1;
static void CloseSock(sock_t s) { close(s); }
#endif

namespace exhibit {
namespace {

sock_t g_sock = kNoSock;
uint32_t g_link = 0;
// THE MUSEUM GONE MID-SEND (owner 2026-12-20, the Steam Deck: Llamatron "did not quit and continued to run through
// the Tempest and VLM2 tunnels. Even when I quit the museum I could still hear it"): a picture's send failing used
// to close the link at once - On() false, so the program took itself for a game of its own and ran on in its hidden
// window, its sound playing, never waiting for the tick that would have told it the museum was gone. Now a failed
// send only marks the link broken; the next WaitTick closes it and says the museum is gone, and every program quits
// as it does when that wait fails.
bool g_broken = false;  // the links made so far (SendFrame: a new one gets the whole picture first)
uint32_t g_seq = 0;   // the last tick's number
const uint32_t kTickMagic = 0x4B434954;    // "TICK"
const uint32_t kFrameMagic = 0x4D415246;   // "FRAM"
const int kTickBytes = 32;
const uint32_t kViewMagic = 0x57454956;    // "VIEW" (a VR game's head: 56 bytes - see View)
const int kViewBytes = 56;
float g_view[12] = {1, 0, 0, 0, 0, 1, 0, 1.6f, 0, 0, 1, 0};
uint32_t g_view_seq = 0;

bool SendAll(const char* p, size_t n) {
  while (n > 0) {
    const int k = send(g_sock, p, int(n > (1u << 30) ? (1u << 30) : n), 0);
    if (k <= 0) return false;
    p += k;
    n -= size_t(k);
  }
  return true;
}

bool RecvAll(char* p, int n) {
  while (n > 0) {
    const int k = recv(g_sock, p, n, 0);
    if (k <= 0) return false;
    p += k;
    n -= k;
  }
  return true;
}

int Waiting() {
#ifdef _WIN32
  u_long n = 0;
  return ioctlsocket(g_sock, FIONREAD, &n) == 0 ? int(n) : 0;
#else
  int n = 0;
  return ioctl(g_sock, FIONREAD, &n) == 0 ? n : 0;
#endif
}

}  // namespace

bool Open(int port, int wait_ms) {
#ifdef _WIN32
  WSADATA wsa;
  if (WSAStartup(MAKEWORD(2, 2), &wsa) != 0) return false;
#endif
  const sock_t ls = socket(AF_INET, SOCK_STREAM, IPPROTO_TCP);
  if (ls == kNoSock) return false;
  int yes = 1;
  setsockopt(ls, SOL_SOCKET, SO_REUSEADDR, (const char*)&yes, sizeof yes);
  sockaddr_in addr{};
  addr.sin_family = AF_INET;
  addr.sin_port = htons(uint16_t(port));
  addr.sin_addr.s_addr = htonl(INADDR_LOOPBACK);   // (this machine only)
  if (bind(ls, (sockaddr*)&addr, sizeof addr) != 0 || listen(ls, 1) != 0) {
    std::fprintf(stderr, "exhibit: port %d is taken\n", port);
    CloseSock(ls);
    return false;
  }
  fd_set fds;
  FD_ZERO(&fds);
  FD_SET(ls, &fds);
  timeval tv{wait_ms / 1000, (wait_ms % 1000) * 1000};
  if (select(int(ls) + 1, &fds, nullptr, nullptr, &tv) <= 0) {
    std::fprintf(stderr, "exhibit: the museum didn't connect\n");
    CloseSock(ls);
    return false;
  }
  g_sock = accept(ls, nullptr, nullptr);
  CloseSock(ls);
  if (g_sock == kNoSock) return false;
  ++g_link;
  g_broken = false;
  setsockopt(g_sock, IPPROTO_TCP, TCP_NODELAY, (const char*)&yes, sizeof yes);
  int big = 16 << 20;   // (a whole picture leaves in one go)
  setsockopt(g_sock, SOL_SOCKET, SO_SNDBUF, (const char*)&big, sizeof big);
  return true;
}

bool On() { return g_sock != kNoSock; }

void Close() {
  if (g_sock != kNoSock) CloseSock(g_sock);
  g_sock = kNoSock;
}

bool SendFrame(const void* rgba, int w, int h, int pitch, uint32_t work_us, const void* state, uint32_t state_bytes,
               const void* sound, uint32_t sound_bytes) {
  if (!On() || g_broken || w <= 0 || h <= 0) return false;
  if (!state) state_bytes = 0;
  if (!sound) sound_bytes = 0;
  const int kHead = 24;
  // THE SAME PICTURE AGAIN (owner 2026-12-20, the museum on the Steam Deck: every game sent its whole picture at each
  // of the museum's refreshes - 120 a second here, half of them the same as the last; Gridrunner played 590 MB a
  // second): a picture byte for byte the last one sent goes as its header alone, 0 x 0 - the museum keeps what it
  // shows (exhibit.gd). buf keeps the last picture sent: each row compared as it is copied over it.
  static std::vector<char> buf;
  static int last_w = 0, last_h = 0;
  static uint32_t last_link = 0;   // (a new link - the museum back - always gets the whole picture first)
  const size_t px = size_t(w) * h * 4;
  bool same = w == last_w && h == last_h && g_link == last_link && buf.size() >= kHead + px;
  if (!same) buf.resize(kHead + px);
  for (int y = 0; y < h; ++y) {
    char* row = &buf[kHead + size_t(y) * w * 4];
    const char* src = (const char*)rgba + size_t(y) * pitch;
    if (same && std::memcmp(row, src, size_t(w) * 4) == 0) continue;
    if (same)   // (the rows before this one were the same: the rest copied as they come)
      same = false;
    std::memcpy(row, src, size_t(w) * 4);
  }
  last_w = w;
  last_h = h;
  last_link = g_link;
  // the message: the header, the picture (unless the same), the state, the sound - each written as it is
  const uint16_t w16 = same ? 0 : uint16_t(w), h16 = same ? 0 : uint16_t(h);
  std::memcpy(&buf[0], &kFrameMagic, 4);
  std::memcpy(&buf[4], &w16, 2);
  std::memcpy(&buf[6], &h16, 2);
  std::memcpy(&buf[8], &work_us, 4);
  std::memcpy(&buf[12], &g_seq, 4);
  std::memcpy(&buf[16], &state_bytes, 4);
  std::memcpy(&buf[20], &sound_bytes, 4);
  if (!SendAll(buf.data(), kHead + (same ? 0 : px)) || (state_bytes && !SendAll((const char*)state, state_bytes)) ||
      (sound_bytes && !SendAll((const char*)sound, sound_bytes))) {
    g_broken = true;   // (the next WaitTick: the museum gone)
    return false;
  }
  return true;
}

bool SendRaw(const void* xrgb, int w, int h, int pitch, const float look[kLookFloats], uint32_t work_us,
             const void* state, uint32_t state_bytes, const void* sound, uint32_t sound_bytes) {
  if (!On() || g_broken || w <= 0 || h <= 0) return false;
  if (!state) state_bytes = 0;
  if (!sound) sound_bytes = 0;
  const int kHead = 24, kLook = kLookFloats * 4;
  static const uint32_t kRawMagic = 0x57415246;   // "FRAW"
  // the picture as R, G, B, A bytes (the museum's textures), compared with the last one sent (a repeat: none)
  static std::vector<uint32_t> cur, last;
  static int last_w = 0, last_h = 0;
  static uint32_t last_link = 0;
  cur.resize(size_t(w) * h);
  for (int y = 0; y < h; ++y) {
    const uint32_t* s = (const uint32_t*)((const char*)xrgb + size_t(y) * pitch);
    uint32_t* d = &cur[size_t(y) * w];
    for (int x = 0; x < w; ++x) {
      const uint32_t c = s[x];   // 0x00RRGGBB -> bytes R, G, B, 255
      d[x] = (c >> 16 & 0xFF) | (c & 0xFF00) | (c & 0xFF) << 16 | 0xFF000000u;
    }
  }
  const bool same = w == last_w && h == last_h && g_link == last_link && last.size() == cur.size() &&
                    std::memcmp(cur.data(), last.data(), cur.size() * 4) == 0;
  if (!same) std::swap(cur, last);
  last_w = w, last_h = h, last_link = g_link;
  char head[kHead + kLook];
  const uint16_t w16 = same ? 0 : uint16_t(w), h16 = same ? 0 : uint16_t(h);
  std::memcpy(&head[0], &kRawMagic, 4);
  std::memcpy(&head[4], &w16, 2);
  std::memcpy(&head[6], &h16, 2);
  std::memcpy(&head[8], &work_us, 4);
  std::memcpy(&head[12], &g_seq, 4);
  std::memcpy(&head[16], &state_bytes, 4);
  std::memcpy(&head[20], &sound_bytes, 4);
  std::memcpy(&head[kHead], look, kLook);
  if (!SendAll(head, sizeof head) || (!same && !SendAll((const char*)last.data(), last.size() * 4)) ||
      (state_bytes && !SendAll((const char*)state, state_bytes)) ||
      (sound_bytes && !SendAll((const char*)sound, sound_bytes))) {
    g_broken = true;   // (the next WaitTick: the museum gone)
    return false;
  }
  return true;
}

bool WaitTick(Tick* tick, int* missed) {
  if (!On()) return false;
  if (g_broken) { Close(); return false; }
  if (missed) *missed = -1;
  char b[kTickBytes];
  bool have = false;
  // (the ticks, the newest kept; a VIEW between them - a VR game's head, the museum's addition 2026-12-17 - kept too)
  while (!have || Waiting() >= 4) {
    uint32_t magic = 0;
    if (!RecvAll(reinterpret_cast<char*>(&magic), 4)) { Close(); return false; }
    if (magic == kViewMagic) {
      char v[kViewBytes - 4];
      if (!RecvAll(v, kViewBytes - 4)) { Close(); return false; }
      std::memcpy(&g_view_seq, v, 4);
      std::memcpy(g_view, v + 4, sizeof g_view);
      continue;
    }
    if (magic != kTickMagic) { std::fprintf(stderr, "exhibit: not a tick\n"); Close(); return false; }
    std::memcpy(b, &magic, 4);
    if (!RecvAll(b + 4, kTickBytes - 4)) { Close(); return false; }
    have = true;
    if (missed) ++*missed;
  }
  std::memcpy(&tick->seq, &b[4], 4);
  std::memcpy(&tick->hz, &b[8], 4);
  std::memcpy(&tick->buttons, &b[12], 4);
  std::memcpy(tick->axes, &b[16], 12);
  std::memcpy(&tick->flags, &b[28], 2);
  tick->volume = uint8_t(b[30]);
  tick->slot = uint8_t(b[31]);
  g_seq = tick->seq;
  return true;
}

uint32_t View(float m[12]) {
  std::memcpy(m, g_view, sizeof g_view);
  return g_view_seq;
}

}  // namespace exhibit
