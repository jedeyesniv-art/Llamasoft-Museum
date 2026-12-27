// net.h - a file from the web, or a piece of one (net_win.cpp: WinHTTP; another system: another net_*.cpp).
#pragma once
#include <cstdint>
#include <memory>
#include <string>

namespace net {

// A GET, read as it comes. https only (plain http from this PC itself: the tests' server). Redirects are followed.
class Get {
 public:
  Get();
  ~Get();
  // length 0: the whole file; else `length` bytes from `offset` (a server that sends the whole file instead: fails).
  bool Open(const std::string& url, uint64_t offset = 0, uint64_t length = 0);
  int Read(void* to, int most);        // bytes, 0 at the end, -1 failed
  int status() const { return status_; }   // the HTTP status (0: no answer)
  struct Impl;   // (net_*.cpp's own)
 private:
  std::unique_ptr<Impl> p_;
  int status_ = 0;
};

// Short texts (the online high scores: src/scores_online.cpp), whole, with short waits. The HTTP status; 0: no answer.
int Fetch(const std::string& url, std::string* answer);
int Post(const std::string& url, const std::string& body, std::string* answer);

}  // namespace net
