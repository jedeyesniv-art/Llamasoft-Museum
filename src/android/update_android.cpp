// update_android.cpp - src/update/update.h on Android: the app's next .apk, whole, from the release page
// (latest-android.tsv: tools/release_manifest.py), checked, then handed to Android's own installer, which asks the player
// (Installer.java). Android replaces the app by itself, or leaves it as it was: no journal, nothing to put back.
#include "update/update.h"

#include <SDL3/SDL.h>
#include <jni.h>

#include <chrono>
#include <cstdio>
#include <cstdlib>
#include <fstream>

#include "update/latest.h"
#include "update/net.h"

namespace fs = std::filesystem;

namespace update {
namespace {

// A method of LauncherActivity: `kind` S text (one text given, or none), Z yes / no, V nothing.
std::string Ask(const char* name, char kind, const char* text = nullptr) {
  JNIEnv* env = static_cast<JNIEnv*>(SDL_GetAndroidJNIEnv());
  if (!env || env->PushLocalFrame(8) < 0) return "";
  std::string out;
  if (const jobject activity = static_cast<jobject>(SDL_GetAndroidActivity())) {
    const std::string sig = std::string(text ? "(Ljava/lang/String;)" : "()") + (kind == 'S' ? "Ljava/lang/String;" : std::string(1, kind));
    if (const jmethodID m = env->GetMethodID(env->GetObjectClass(activity), name, sig.c_str())) {
      jvalue a[1];
      a[0].l = text ? env->NewStringUTF(text) : nullptr;
      if (kind == 'S') {
        if (const jstring s = static_cast<jstring>(env->CallObjectMethodA(activity, m, a)); s && !env->ExceptionCheck())
          if (const char* c = env->GetStringUTFChars(s, nullptr)) out = c, env->ReleaseStringUTFChars(s, c);
      } else if (kind == 'Z') out = env->CallBooleanMethodA(activity, m, a) ? "1" : "";
      else env->CallVoidMethodA(activity, m, a);
    }
  }
  if (env->ExceptionCheck()) env->ExceptionClear();
  env->PopLocalFrame(nullptr);
  return out;
}

fs::path Work() {   // (the app's own folder, not its cache: Android may empty that half way)
  const char* home = std::getenv("HOME");
  return fs::path(home ? home : "/") / "update";
}
void Say(const std::string& s) { SDL_Log("update: %s", s.c_str()); }

}  // namespace

bool Metered() { return !Ask("metered", 'Z').empty(); }   // (museum_files.cpp too)

std::string Installed(const fs::path&) {
  static const std::string v = Ask("appVersion", 'S');
  return PlainName(v) ? v : "";
}
At Recover(const fs::path&) { return At::Normal; }
bool Pending(const fs::path&) { return false; }
void Watch(const fs::path&, const std::wstring&) {}

// What is no newer than this one goes: it is this one, or older.
void Started(const fs::path& top) {
  std::error_code ec;
  for (fs::directory_iterator it(Work(), ec), end; !ec && it != end; it.increment(ec)) {
    const std::string v = it->path().stem().string();   // "1.1.1.apk"
    std::error_code e;
    if (!PlainName(v) || Compare(v, Installed(top)) <= 0) fs::remove(it->path(), e);
  }
}

Updater::~Updater() { stop_ = true, Join(); }
void Updater::Join() { if (thread_.joinable()) thread_.join(); }
bool Updater::Fail(const std::string& why) {
  Say(why);
  std::lock_guard<std::mutex> l(mutex_);
  error_ = why;
  return false;
}
std::string Updater::error() { std::lock_guard<std::mutex> l(mutex_); return error_; }
std::string Updater::version() { std::lock_guard<std::mutex> l(mutex_); return version_; }
std::vector<std::string> Updater::notes() { std::lock_guard<std::mutex> l(mutex_); return notes_; }

std::string Updater::hint() {   // (asked every frame: looked up once a second)
  static Uint64 at = 0;
  static std::string is;
  if (const Uint64 now = SDL_GetTicks(); !at || now - at > 1000) {
    at = now ? now : 1;
    is = Ask("installAllowed", 'Z').empty() ? "Android asks you first to let Llamasoft Museum install apps: turn that on, then come back."
         : Metered() ? "You seem to be on mobile data."
                                        : "";
  }
  return is;
}

void Updater::Check(const fs::path& top, const std::string& releases) {
  if (state_ == State::Checking || state_ == State::Getting || state_ == State::Ready) return;
  Join();
  if (releases.empty() || Installed(top).empty()) return;
  top_ = top, releases_ = releases;
  while (!releases_.empty() && releases_.back() == '/') releases_.pop_back();
  stop_ = false;
  state_ = State::Checking;
  thread_ = std::thread([this] { Run(false); });
}

void Updater::Fetch() {
  if (state_ != State::Offer && state_ != State::Failed) return;
  if (Ask("installAllowed", 'Z').empty()) {   // (first, not after 400 MB. Android may end the app when it is turned on)
    Ask("installAsk", 'V');
    return;
  }
  Join();
  stop_ = false;
  got_ = 0;
  state_ = State::Getting;
  thread_ = std::thread([this] { Run(true); });
}

void Updater::Cancel() {
  if (state_ != State::Getting && state_ != State::Ready) return;
  stop_ = true;
  Join();
  state_ = State::Offer;
}

void Updater::Run(bool fetch) {
  if (!fetch) { FindNew(); return; }
  const bool ok = FetchAll();
  state_ = ok ? State::Ready : stop_ ? State::Offer : State::Failed;
}

bool Updater::FindNew() {
  std::string text;
  Latest latest;
  if (!GetText(releases_ + "/latest/download/latest-android.tsv", 256 * 1024, &text, stop_) || !ParseLatest(text, &latest)) {
    state_ = State::NoAnswer;
    return false;
  }
  if (Compare(latest.version, Installed(top_)) <= 0) { state_ = State::UpToDate; return true; }
  {
    std::lock_guard<std::mutex> l(mutex_);
    version_ = latest.version, notes_ = latest.notes;
  }
  if (!latest.known) { state_ = State::Elsewhere; return true; }
  uint64_t size = 0;
  if (latest.apk.size() != 4 || !PlainName(latest.tag) || !PlainName(latest.apk[1]) || !Number(latest.apk[2], &size) || !size ||
      size > (4ull << 30) || latest.apk[3].size() != 64) {
    state_ = State::NoAnswer;
    return Fail("the new version's list is not right");
  }
  tag_ = latest.tag, next_.zip = latest.apk[1], list_text_ = latest.apk[3];   // (the .apk's name, its SHA-256)
  total_ = size;
  Say(latest.version + " is out (this is " + Installed(top_) + ")");
  state_ = State::Offer;
  return true;
}

bool Updater::FetchAll() {
  std::error_code ec;
  fs::create_directories(Work(), ec);
  const fs::path at = Work() / (version() + ".apk");
  for (fs::directory_iterator it(Work(), ec), end; !ec && it != end; it.increment(ec))   // (an older one, never finished)
    if (std::error_code e; it->path() != at) fs::remove(it->path(), e);
  const std::string url = releases_ + "/download/" + tag_ + "/" + next_.zip;
  std::vector<char> b(1 << 18);
  std::string why = "the download stopped: is this device online?";
  for (int tries = 0, damaged = 0; tries < 5 && damaged < 2;) {
    if (tries > 0)   // (1, 2, 4, 8 s)
      for (int k = 0; k < 10 << (tries - 1); ++k) {
        if (stop_) return false;
        std::this_thread::sleep_for(std::chrono::milliseconds(100));
      }
    uint64_t have = fs::exists(at, ec) ? uint64_t(fs::file_size(at, ec)) : 0;   // what an earlier try left is used
    if (have > total_) fs::remove(at, ec), have = 0;
    got_ = have;
    if (have < total_) {
      // the rest of it, the installer's own copy, and the files it unpacks (about as much again)
      const fs::space_info room = fs::space(Work(), ec);
      if (const uint64_t need = total_ - have + 2 * total_ + (64ull << 20); !ec && room.available < need) {
        char m[96];
        std::snprintf(m, sizeof(m), "not enough free space: %.0f MB needed", need / 1e6);
        return Fail(m);
      }
      net::Get g;
      bool ok = g.Open(url, have, total_ - have);
      if (!ok && g.status() == 200) return Fail("the server cannot send a part of a file");
      if (ok) {
        std::ofstream f(at, std::ios::binary | std::ios::app);
        while (got_ < total_) {
          if (stop_) return false;
          const int n = g.Read(b.data(), int(b.size()));
          if (n <= 0) break;
          f.write(b.data(), n);
          if (!f) return Fail("could not write to the storage");
          got_ += uint64_t(n);
          tries = 0;
        }
      }
      if (got_ < total_) { ++tries; continue; }
    }
    if (HashFile(at) == list_text_) return true;
    fs::remove(at, ec);
    why = "it came damaged";
    ++damaged;
  }
  return Fail(why);
}

// Ready: handed over on the thread (a copy is made), which then waits for what comes of it. If it is installed this
// process is ended by Android; else Failed, with why - the file is kept for the next try.
bool Updater::Install(std::string*) {
  if (state_ != State::Ready) return false;
  Join();
  stop_ = false;
  thread_ = std::thread([this] { InstallNow(); });
  return false;
}
void Updater::InstallNow() {
  std::string why = Ask("installApk", 'S', (Work() / (version() + ".apk")).string().c_str());
  while (why.empty() && !stop_) {
    std::this_thread::sleep_for(std::chrono::milliseconds(200));
    why = Ask("installStatus", 'S');
  }
  if (stop_) return;
  Fail(why);
  state_ = State::Failed;
}

}  // namespace update
