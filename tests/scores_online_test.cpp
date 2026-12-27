// scores_online_test.cpp - src/scores_online.cpp driven by words, as the launcher drives it (tools/scores_online_check.py).
//   scores_online_test ADDRESS USERDATA word ...
//     send:NAME:BOARD=SCORE[:BOARD=SCORE...]   forget   look:GAMES   close
// Each waits for its end (10 s at most) and prints a line.
#include <chrono>
#include <cstdio>
#include <string>
#include <thread>

#include "scores_online.h"

int main(int argc, char** argv) {
  if (argc < 3) return 2;
  online::Init(argv[1], argv[2]);
  const auto nap = [] { std::this_thread::sleep_for(std::chrono::milliseconds(20)); };
  for (int i = 3; i < argc; ++i) {
    std::string a = argv[i], word = a.substr(0, a.find(':')), rest = a.size() > word.size() ? a.substr(word.size() + 1) : "";
    if (word == "send") {
      const std::string name = rest.substr(0, rest.find(';'));
      std::vector<online::Best> best;
      for (size_t p = rest.find(';'); p != std::string::npos;) {   // ;board=score
        const size_t e = rest.find(';', p + 1);
        const std::string one = rest.substr(p + 1, e == std::string::npos ? e : e - p - 1);
        const size_t eq = one.find('=');
        best.push_back({one.substr(0, eq), std::atoll(one.c_str() + eq + 1), 1798300000, "test", one.find("3d_") == 0});
        p = e;
      }
      online::Send(name, best);
    } else if (word == "forget") {
      online::Forget();
    } else if (word == "look") {
      online::Boards b;
      online::State s = online::State::Asking;
      for (int k = 0; k < 500 && s == online::State::Asking; ++k) s = online::Look(rest, &b), nap();
      std::printf("look %s:", s == online::State::Here ? "here" : s == online::State::NoAnswer ? "no answer" : "nothing");
      for (const auto& [board, rows] : b)
        for (const auto& r : rows) std::printf(" [%s %lld %s%s]", board.c_str(), (long long)r.score, r.name.c_str(), r.you ? " YOU" : "");
      std::printf("\n");
      online::Again(rest);
      continue;
    } else if (word == "close") {
      const auto t = std::chrono::steady_clock::now();
      online::Close();
      const double s = std::chrono::duration<double>(std::chrono::steady_clock::now() - t).count();
      std::printf("closed %s\n", s < 2 ? "soon" : "LATE");
      return 0;
    }
    online::Said said = online::Said::Nothing;
    for (int k = 0; k < (word == "send" ? 60 : 500) && said == online::Said::Nothing; ++k) said = online::News(), nap();
    static const char* const kSaid[] = {"nothing", "sent", "name refused", "blocked", "forgotten", "not forgotten"};
    std::printf("%s: %s\n", word.c_str(), kSaid[int(said)]);
  }
  online::Close();
}
