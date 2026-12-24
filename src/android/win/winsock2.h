// winsock2.h - Android's sockets by the names src/minotaur uses (WSAStartup says no: the phone is the touchscreen).
#pragma once
#include <arpa/inet.h>
#include <netinet/in.h>
#include <sys/socket.h>
#include <unistd.h>

#include "windows.h"

using SOCKET = int;
#define INVALID_SOCKET (-1)
struct WSADATA {};
#define MAKEWORD(a, b) (a)
inline int WSAStartup(int, WSADATA*) { return 1; }
inline void WSACleanup() {}
inline int closesocket(SOCKET s) { return close(s); }
inline int getsockname(SOCKET s, sockaddr* a, int* len) {
  socklen_t n = socklen_t(*len);
  const int r = getsockname(s, a, &n);
  *len = int(n);
  return r;
}
