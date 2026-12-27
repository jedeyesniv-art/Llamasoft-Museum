// scores_online.cpp - the scores everyone shares; see scores_online.h. The server's lines: server/scores/worker.js.
#include "scores_online.h"

#include <chrono>
#include <condition_variable>
#include <cstdio>
#include <cstdlib>
#include <deque>
#include <fstream>
#include <functional>
#include <memory>
#include <mutex>
#include <random>
#include <thread>

#include "update/net.h"
#include "update/sha256.h"

namespace fs = std::filesystem;

namespace online {
namespace {

using Clock = std::chrono::steady_clock;

std::vector<std::vector<std::string>> Lines(const std::string& text) {
  std::vector<std::vector<std::string>> out;
  for (size_t i = 0; i < text.size();) {
    size_t e = text.find('\n', i);
    if (e == std::string::npos) e = text.size();
    std::vector<std::string> v(1);
    for (size_t k = i; k < e; ++k) {
      if (text[k] == '\t') v.emplace_back();
      else if (text[k] != '\r') v.back() += text[k];
    }
    if (v.size() > 1 || !v[0].empty()) out.push_back(std::move(v));
    i = e + 1;
  }
  return out;
}

struct Look_ { State state = State::None; Boards boards; Clock::time_point at; };

// Shared with the thread, which may still wait for an answer when the program leaves.
struct Shared {
  std::string address;
  fs::path file;
  std::mutex m;
  std::condition_variable wake, done;
  std::deque<std::function<void(Shared&)>> work;
  bool stop = false, gone = false;
  std::map<std::string, Look_> looks;
  std::deque<Said> news;
  // the thread's own (after Init):
  std::string key, sent_name;
  std::map<std::string, int64_t> sent;

  std::string PublicId() const {
    Sha256 h;
    h.Add(key.data(), key.size());
    return h.Hex().substr(0, 12);
  }
  void NewKey() {
    std::random_device r;   // (Windows' and Android's: the system's own generator)
    key.clear();
    char s[9];
    for (int i = 0; i < 5; ++i) std::snprintf(s, sizeof s, "%08x", unsigned(r())), key += s;
    sent.clear(), sent_name.clear();
  }
  void Load() {
    std::ifstream f(file, std::ios::binary);
    for (const auto& v : Lines(std::string(std::istreambuf_iterator<char>(f), {}))) {
      if (v[0] == "key" && v.size() > 1) key = v[1];
      else if (v[0] == "name" && v.size() > 1) sent_name = v[1];
      else if (v[0] == "sent" && v.size() > 2) sent[v[1]] = std::atoll(v[2].c_str());
    }
  }
  bool Save() {
    const fs::path t = fs::path(file).concat(".new");
    std::ofstream f(t, std::ios::binary | std::ios::trunc);
    f << "# the online high scores: this copy's own key (keep it to yourself: it is what your scores are known by), and what was sent\n"
      << "key\t" << key << "\nname\t" << sent_name << "\n";
    for (const auto& [b, s] : sent) f << "sent\t" << b << "\t" << s << "\n";
    f.close();
    std::error_code e;
    if (f) fs::rename(t, file, e);
    return f && !e;
  }
  void Tell(Said s) {
    const std::lock_guard<std::mutex> l(m);
    news.push_back(s);
  }
};
std::shared_ptr<Shared> g;

void Run(std::shared_ptr<Shared> s) {
  for (;;) {
    std::function<void(Shared&)> f;
    {
      std::unique_lock<std::mutex> l(s->m);
      s->wake.wait(l, [&] { return s->stop || !s->work.empty(); });
      if (s->stop) break;
      f = std::move(s->work.front());
      s->work.pop_front();
    }
    f(*s);
  }
  const std::lock_guard<std::mutex> l(s->m);
  s->gone = true;
  s->done.notify_all();
}
void Do(std::function<void(Shared&)> f) {
  if (!g) return;
  const std::lock_guard<std::mutex> l(g->m);
  g->work.push_back(std::move(f));
  g->wake.notify_one();
}

void SendNow(Shared& s, const std::string& name, const std::vector<Best>& best) {
  std::map<std::string, const Best*> better;
  for (const Best& b : best) {
    if (const auto it = s.sent.find(b.board); it != s.sent.end() && (b.low ? b.score >= it->second : b.score <= it->second)) continue;
    const Best*& have = better[b.board];
    if (!have || (b.low ? b.score < have->score : b.score > have->score)) have = &b;
  }
  if (better.empty() && name == s.sent_name) return;
  if (s.key.empty()) {
    s.NewKey();
    if (!s.Save()) return;   // (a key that can't be kept would be a new player each time)
  }
  for (auto it = better.begin(); it != better.end() || name != s.sent_name;) {   // (300 at a time; the name alone goes too)
    std::string body = "player\t" + s.key + "\t" + name + "\n";
    std::vector<const Best*> part;
    for (; it != better.end() && part.size() < 300; ++it) {
      const Best& b = *it->second;
      body += "score\t" + b.board + "\t" + std::to_string(b.score) + "\t" + std::to_string(b.time) + "\t" + b.version + "\n";
      part.push_back(&b);
    }
    std::string answer;
    const int status = net::Post(s.address + "/v1/scores", body, &answer);
    if (status != 200) {
      if (status == 422) s.Tell(Said::NameRefused);
      if (status == 403) s.Tell(Said::Blocked);
      std::fprintf(stderr, "online scores: not sent (%d)\n", status);
      return;
    }
    for (const auto& v : Lines(answer))
      if (v[0] == "refused" && v.size() > 2) std::fprintf(stderr, "online scores: %s refused (%s)\n", v[1].c_str(), v[2].c_str());
    for (const Best* b : part) s.sent[b->board] = b->score;   // (a refused one too: it would be refused again)
    s.sent_name = name;
    s.Save();
    std::fprintf(stderr, "online scores: %d sent\n", int(part.size()));
  }
  const std::lock_guard<std::mutex> l(s.m);
  s.news.push_back(Said::Sent);
  s.looks.clear();   // (the boards have changed)
}

void LookNow(Shared& s, const std::string& games) {
  std::string answer;
  const int status = net::Fetch(s.address + "/v1/game?g=" + games, &answer);
  Look_ got;
  got.state = status == 200 ? State::Here : State::NoAnswer;
  got.at = Clock::now();
  const std::string me = s.key.empty() ? "" : s.PublicId();
  if (status == 200)
    for (const auto& v : Lines(answer))
      if (v.size() >= 5) got.boards[v[0]].push_back({std::atoll(v[1].c_str()), std::atoll(v[2].c_str()), v[4], v[3] == me});
  const std::lock_guard<std::mutex> l(s.m);
  s.looks[games] = std::move(got);
}
}  // namespace

void Init(const std::string& address, const fs::path& userdata) {
  Close();
  if (address.empty()) return;
  g = std::make_shared<Shared>();
  g->address = address;
  while (!g->address.empty() && g->address.back() == '/') g->address.pop_back();
  g->file = userdata / "scores_online.txt";
  g->Load();
  std::thread(Run, g).detach();
}
bool Ready() { return g != nullptr; }

void Close() {
  if (!g) return;
  std::unique_lock<std::mutex> l(g->m);
  g->stop = true;
  g->wake.notify_all();
  g->done.wait_for(l, std::chrono::milliseconds(1500), [] { return g->gone; });
  l.unlock();
  g.reset();
}

void Send(const std::string& name, std::vector<Best> best) {
  if (!name.empty()) Do([name, best = std::move(best)](Shared& s) { SendNow(s, name, best); });
}

void Forget() {
  Do([](Shared& s) {
    std::string answer;
    if (!s.key.empty() && net::Post(s.address + "/v1/forget", "player\t" + s.key + "\n", &answer) != 200) {
      s.Tell(Said::NotForgotten);
      return;
    }
    s.key.clear(), s.sent.clear(), s.sent_name.clear();
    std::error_code e;
    fs::remove(s.file, e);
    const std::lock_guard<std::mutex> l(s.m);
    s.looks.clear();
    s.news.push_back(Said::Forgotten);
  });
}

State Look(const std::string& games, Boards* out) {
  if (!g || games.empty()) return State::None;
  bool ask = false;
  State state;
  {
    const std::lock_guard<std::mutex> l(g->m);
    Look_& k = g->looks[games];
    if (k.state == State::None || (k.state != State::Asking && Clock::now() - k.at > std::chrono::minutes(2))) {
      ask = true;   // (an old one is shown until the new one is here)
      k.at = Clock::now();
      if (k.state == State::None) k.state = State::Asking;
    }
    state = k.state;
    if (out) *out = k.boards;
  }
  if (ask) Do([games](Shared& s) { LookNow(s, games); });
  return state;
}
void Again(const std::string& games) {
  if (!g) return;
  const std::lock_guard<std::mutex> l(g->m);
  g->looks.erase(games);
}

Said News() {
  if (!g) return Said::Nothing;
  const std::lock_guard<std::mutex> l(g->m);
  if (g->news.empty()) return Said::Nothing;
  const Said s = g->news.front();
  g->news.pop_front();
  return s;
}
}  // namespace online
