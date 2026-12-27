// net_android.cpp - net.h on Android, by Java's own https: the short texts (the online scores) through LauncherActivity.web,
// a file or a piece of one (the updater) through WebGet.java. Called on threads of ours (SDL attaches them to Java, and
// lets them go when they end).
#include <SDL3/SDL.h>
#include <jni.h>

#include <cstdlib>

#include "update/net.h"

namespace net {
namespace {
int Web(const std::string& url, const std::string* body, std::string* answer) {
  JNIEnv* env = static_cast<JNIEnv*>(SDL_GetAndroidJNIEnv());
  if (!env || env->PushLocalFrame(16) < 0) return 0;
  int status = 0;
  if (const jobject activity = static_cast<jobject>(SDL_GetAndroidActivity())) {   // (null: it is on its way out)
    const jmethodID web = env->GetMethodID(env->GetObjectClass(activity), "web", "(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;");
    jstring got = nullptr;
    if (web) got = static_cast<jstring>(env->CallObjectMethod(activity, web, env->NewStringUTF(url.c_str()), body ? env->NewStringUTF(body->c_str()) : nullptr));
    if (env->ExceptionCheck()) env->ExceptionClear(), got = nullptr;
    if (got) {   // "200\n" and the text
      if (const char* s = env->GetStringUTFChars(got, nullptr)) {
        const std::string all = s;
        env->ReleaseStringUTFChars(got, s);
        const size_t nl = all.find('\n');
        status = std::atoi(all.c_str());
        if (answer) *answer = nl == std::string::npos ? "" : all.substr(nl + 1);
      }
    }
  }
  env->PopLocalFrame(nullptr);
  return status;
}
}  // namespace

struct Get::Impl {
  jobject get = nullptr;     // the WebGet
  jbyteArray buffer = nullptr;
  static constexpr int kBuffer = 1 << 18;
  static JNIEnv* Env() { return static_cast<JNIEnv*>(SDL_GetAndroidJNIEnv()); }
  jint Call(const char* name, const char* sig, const jvalue* args) {
    JNIEnv* env = Env();
    if (!env || !get) return -1;
    const jclass cls = env->GetObjectClass(get);
    const jmethodID m = env->GetMethodID(cls, name, sig);
    env->DeleteLocalRef(cls);
    const jint n = m ? env->CallIntMethodA(get, m, args) : -1;
    if (env->ExceptionCheck()) { env->ExceptionClear(); return -1; }
    return n;
  }
  void Close() {
    if (!get) return;
    Call("close", "()I", nullptr);
    if (JNIEnv* env = Env()) env->DeleteGlobalRef(get), env->DeleteGlobalRef(buffer);
    get = nullptr, buffer = nullptr;
  }
  ~Impl() { Close(); }
};
Get::Get() : p_(new Impl) {}
Get::~Get() = default;

bool Get::Open(const std::string& url, uint64_t offset, uint64_t length) {
  p_->Close();
  status_ = 0;
  JNIEnv* env = Impl::Env();
  if (!env || env->PushLocalFrame(16) < 0) return false;
  if (const jobject activity = static_cast<jobject>(SDL_GetAndroidActivity())) {   // (its class loader knows ours: a method makes it)
    const jmethodID make = env->GetMethodID(env->GetObjectClass(activity), "webGet", "()Lorg/llamasoftmuseum/WebGet;");
    const jobject got = make ? env->CallObjectMethod(activity, make) : nullptr;
    if (env->ExceptionCheck()) env->ExceptionClear();
    else if (got) {
      p_->get = env->NewGlobalRef(got);
      p_->buffer = static_cast<jbyteArray>(env->NewGlobalRef(env->NewByteArray(Impl::kBuffer)));
      jvalue a[3];
      a[0].l = env->NewStringUTF(url.c_str()), a[1].j = jlong(offset), a[2].j = jlong(length);
      status_ = p_->Call("open", "(Ljava/lang/String;JJ)I", a);
      if (status_ < 0) status_ = 0;
    }
  }
  env->PopLocalFrame(nullptr);
  return status_ == (length ? 206 : 200);
}

int Get::Read(void* to, int most) {
  if (!p_->get) return -1;
  jvalue a[2];
  a[0].l = p_->buffer, a[1].i = most < Impl::kBuffer ? most : Impl::kBuffer;
  const int n = p_->Call("read", "([BI)I", a);
  if (n > 0) Impl::Env()->GetByteArrayRegion(p_->buffer, 0, n, static_cast<jbyte*>(to));
  return n;
}

int Fetch(const std::string& url, std::string* answer) { return Web(url, nullptr, answer); }
int Post(const std::string& url, const std::string& body, std::string* answer) { return Web(url, &body, answer); }
}  // namespace net
