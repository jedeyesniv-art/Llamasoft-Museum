// net_win.cpp - net.h by WinHTTP (Windows; Wine has it too).
#define NOMINMAX
#include <windows.h>
#include <winhttp.h>

#include "update/net.h"

namespace net {

struct Get::Impl {
  HINTERNET session = nullptr, connect = nullptr, request = nullptr;
  ~Impl() { Close(); }
  void Close() {
    for (HINTERNET* h : {&request, &connect, &session})
      if (*h) WinHttpCloseHandle(*h), *h = nullptr;
  }
};

Get::Get() : p_(new Impl) {}
Get::~Get() = default;

bool Get::Open(const std::string& url, uint64_t offset, uint64_t length) {
  status_ = 0;
  p_->Close();
  const bool https = url.rfind("https://", 0) == 0;
  if (!https && url.rfind("http://127.0.0.1:", 0) != 0) return false;
  const std::wstring w(url.begin(), url.end());   // (ASCII: update.cpp's names)
  wchar_t host[256] = {}, path[2048] = {};
  URL_COMPONENTS u{};
  u.dwStructSize = sizeof(u);
  u.lpszHostName = host, u.dwHostNameLength = DWORD(std::size(host));
  u.lpszUrlPath = path, u.dwUrlPathLength = DWORD(std::size(path));
  if (!WinHttpCrackUrl(w.c_str(), 0, 0, &u)) return false;
  // (AUTOMATIC_PROXY: Windows 8.1 on; an older Wine may not know it)
  for (const DWORD kind : {DWORD(WINHTTP_ACCESS_TYPE_AUTOMATIC_PROXY), DWORD(WINHTTP_ACCESS_TYPE_DEFAULT_PROXY)}) {
    p_->session = WinHttpOpen(L"LlamasoftMuseum", kind, WINHTTP_NO_PROXY_NAME, WINHTTP_NO_PROXY_BYPASS, 0);
    if (p_->session) break;
  }
  if (!p_->session) return false;
  WinHttpSetTimeouts(p_->session, 10000, 10000, 20000, 30000);
  p_->connect = WinHttpConnect(p_->session, host, u.nPort, 0);
  if (!p_->connect) return false;
  p_->request = WinHttpOpenRequest(p_->connect, L"GET", path, nullptr, WINHTTP_NO_REFERER, WINHTTP_DEFAULT_ACCEPT_TYPES,
                                   (https ? WINHTTP_FLAG_SECURE : 0) | WINHTTP_FLAG_REFRESH);
  if (!p_->request) return false;
  std::wstring head;
  if (length) head = L"Range: bytes=" + std::to_wstring(offset) + L"-" + std::to_wstring(offset + length - 1);
  if (!WinHttpSendRequest(p_->request, head.empty() ? WINHTTP_NO_ADDITIONAL_HEADERS : head.c_str(),
                          head.empty() ? 0 : DWORD(-1), WINHTTP_NO_REQUEST_DATA, 0, 0, 0) ||
      !WinHttpReceiveResponse(p_->request, nullptr))
    return false;
  DWORD status = 0, size = sizeof(status);
  WinHttpQueryHeaders(p_->request, WINHTTP_QUERY_STATUS_CODE | WINHTTP_QUERY_FLAG_NUMBER, WINHTTP_HEADER_NAME_BY_INDEX,
                      &status, &size, WINHTTP_NO_HEADER_INDEX);
  status_ = int(status);
  return status == DWORD(length ? 206 : 200);
}

int Get::Read(void* to, int most) {
  DWORD got = 0;
  if (!p_->request || !WinHttpReadData(p_->request, to, DWORD(most), &got)) return -1;
  return int(got);
}

}  // namespace net
