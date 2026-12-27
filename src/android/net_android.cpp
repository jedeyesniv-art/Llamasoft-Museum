// net_android.cpp - net.h's short texts on Android (the online scores): asked for by LauncherActivity.web, Java's own
// https. Called on the scores' own thread (SDL attaches it to Java, and lets it go when it ends).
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

int Fetch(const std::string& url, std::string* answer) { return Web(url, nullptr, answer); }
int Post(const std::string& url, const std::string& body, std::string* answer) { return Web(url, &body, answer); }
}  // namespace net
