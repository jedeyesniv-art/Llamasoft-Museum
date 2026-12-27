// net_win.cpp - net.h by WinHTTP (Windows; Wine has it too).
#define NOMINMAX
#include <windows.h>
#include <winhttp.h>

#include "update/net.h"

namespace net {

struct Get::Impl {
  HINTERNET session = nullptr, connect = nullptr, request = nullptr;
  ~Impl() { Close(); }
  bool Start(const std::string& url, const wchar_t* verb, int wait_ms);   // a request, ready to be sent
  int Status() {
    DWORD status = 0, size = sizeof(status);
    WinHttpQueryHeaders(request, WINHTTP_QUERY_STATUS_CODE | WINHTTP_QUERY_FLAG_NUMBER, WINHTTP_HEADER_NAME_BY_INDEX,
                        &status, &size, WINHTTP_NO_HEADER_INDEX);
    return int(status);
  }
  void Close() {
    for (HINTERNET* h : {&request, &connect, &session})
      if (*h) WinHttpCloseHandle(*h), *h = nullptr;
  }
};

Get::Get() : p_(new Impl) {}
Get::~Get() = default;

bool Get::Impl::Start(const std::string& url, const wchar_t* verb, int wait_ms) {
  Close();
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
    session = WinHttpOpen(L"LlamasoftMuseum", kind, WINHTTP_NO_PROXY_NAME, WINHTTP_NO_PROXY_BYPASS, 0);
    if (session) break;
  }
  if (!session) return false;
  WinHttpSetTimeouts(session, wait_ms, wait_ms, wait_ms * 2, wait_ms * 3);
  connect = WinHttpConnect(session, host, u.nPort, 0);
  if (!connect) return false;
  request = WinHttpOpenRequest(connect, verb, path, nullptr, WINHTTP_NO_REFERER, WINHTTP_DEFAULT_ACCEPT_TYPES,
                               (https ? WINHTTP_FLAG_SECURE : 0) | WINHTTP_FLAG_REFRESH);
  return request != nullptr;
}

bool Get::Open(const std::string& url, uint64_t offset, uint64_t length) {
  status_ = 0;
  if (!p_->Start(url, L"GET", 10000)) return false;
  std::wstring head;
  if (length) head = L"Range: bytes=" + std::to_wstring(offset) + L"-" + std::to_wstring(offset + length - 1);
  if (!WinHttpSendRequest(p_->request, head.empty() ? WINHTTP_NO_ADDITIONAL_HEADERS : head.c_str(),
                          head.empty() ? 0 : DWORD(-1), WINHTTP_NO_REQUEST_DATA, 0, 0, 0) ||
      !WinHttpReceiveResponse(p_->request, nullptr))
    return false;
  status_ = p_->Status();
  return status_ == (length ? 206 : 200);
}

int Get::Read(void* to, int most) {
  DWORD got = 0;
  if (!p_->request || !WinHttpReadData(p_->request, to, DWORD(most), &got)) return -1;
  return int(got);
}

int Short(const std::string& url, const wchar_t* verb, const std::string& body, std::string* answer) {
  answer->clear();
  Get::Impl r;
  if (!r.Start(url, verb, 4000)) return 0;
  const DWORD n = DWORD(body.size());
  if (!WinHttpSendRequest(r.request, n ? L"Content-Type: text/plain; charset=utf-8" : WINHTTP_NO_ADDITIONAL_HEADERS, n ? DWORD(-1) : 0,
                          n ? const_cast<char*>(body.data()) : WINHTTP_NO_REQUEST_DATA, n, n, 0) ||
      !WinHttpReceiveResponse(r.request, nullptr))
    return 0;
  char part[8192];
  for (DWORD got = 0; answer->size() < (4u << 20);) {
    if (!WinHttpReadData(r.request, part, sizeof part, &got)) return 0;
    if (!got) break;
    answer->append(part, got);
  }
  return r.Status();
}
int Fetch(const std::string& url, std::string* answer) { return Short(url, L"GET", "", answer); }
int Post(const std::string& url, const std::string& body, std::string* answer) { return Short(url, L"POST", body, answer); }

}  // namespace net
