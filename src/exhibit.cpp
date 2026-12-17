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
  if (!On() || w <= 0 || h <= 0) return false;
  if (!state) state_bytes = 0;
  if (!sound) sound_bytes = 0;
  const int kHead = 24;
  static std::vector<char> buf;
  buf.resize(kHead + size_t(w) * h * 4 + state_bytes + sound_bytes);
  const uint16_t w16 = uint16_t(w), h16 = uint16_t(h);
  std::memcpy(&buf[0], &kFrameMagic, 4);
  std::memcpy(&buf[4], &w16, 2);
  std::memcpy(&buf[6], &h16, 2);
  std::memcpy(&buf[8], &work_us, 4);
  std::memcpy(&buf[12], &g_seq, 4);
  std::memcpy(&buf[16], &state_bytes, 4);
  std::memcpy(&buf[20], &sound_bytes, 4);
  for (int y = 0; y < h; ++y)
    std::memcpy(&buf[kHead + size_t(y) * w * 4], (const char*)rgba + size_t(y) * pitch, size_t(w) * 4);
  if (state_bytes) std::memcpy(&buf[kHead + size_t(w) * h * 4], state, state_bytes);
  if (sound_bytes) std::memcpy(&buf[kHead + size_t(w) * h * 4 + state_bytes], sound, sound_bytes);
  if (!SendAll(buf.data(), buf.size())) { Close(); return false; }
  return true;
}

bool WaitTick(Tick* tick, int* missed) {
  if (!On()) return false;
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
