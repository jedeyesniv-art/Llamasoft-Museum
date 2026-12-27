// net_none.cpp - net.h's short texts on Android: none yet (the online scores are off there; launcher.cpp).
#include "update/net.h"

namespace net {
int Fetch(const std::string&, std::string*) { return 0; }
int Post(const std::string&, const std::string&, std::string*) { return 0; }
}  // namespace net
