// museum_mem.cpp - libmuseum_mem.so: the museum's memory handed back at once (MuseumActivity.java, before Godot is loaded).
// The allocator keeps what is freed for a while, in every thread's own store; the museum makes and throws away gigabytes
// while it is built (shaders compiled, pictures unpacked), and Android ends whoever holds the most (docs/android/ANDROID.md THE MUSEUM).
#include <jni.h>
#include <malloc.h>

extern "C" JNIEXPORT void JNICALL Java_org_llamasoftmuseum_MuseumActivity_keepNothing(JNIEnv*, jclass) {
  mallopt(M_DECAY_TIME, 0);
}
extern "C" JNIEXPORT void JNICALL Java_org_llamasoftmuseum_MuseumActivity_handBack(JNIEnv*, jclass) {
#ifdef M_PURGE_ALL
  if (mallopt(M_PURGE_ALL, 0)) return;
#endif
  mallopt(M_PURGE, 0);
}
