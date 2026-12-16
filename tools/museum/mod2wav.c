/* The museum's tune renderer (2026-12-16): a ProTracker .mod to a 16-bit stereo WAV, through libretro-common's
   rmodtracker (vendored in third_party/vice-libretro). For the Tempest Zone (src/museum/room4.gd): Tempest 2000's own
   tunes, from the game's files, into Museum\audio\t2k\ (git-ignored, never shipped).
   Build: clang -O2 -Ithird_party/vice-libretro/libretro-common/include tools/museum/mod2wav.c
          third_party/vice-libretro/libretro-common/formats/mod/rmodtracker.c -o build/mod2wav.exe
     mod2wav IN.mod OUT.wav */
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <formats/rmodtracker.h>

static void put32(FILE* f, uint32_t v) { fwrite(&v, 4, 1, f); }
static void put16(FILE* f, uint16_t v) { fwrite(&v, 2, 1, f); }

int main(int argc, char** argv) {
  if (argc != 3) { fprintf(stderr, "mod2wav IN.mod OUT.wav\n"); return 2; }
  FILE* in = fopen(argv[1], "rb");
  if (!in) { fprintf(stderr, "can't read %s\n", argv[1]); return 1; }
  fseek(in, 0, SEEK_END);
  long n = ftell(in);
  fseek(in, 0, SEEK_SET);
  void* data = malloc(n);
  fread(data, 1, n, in);
  fclose(in);
  rmodtracker* m = rmodtracker_open_memory(data, (size_t)n);
  if (!m) { fprintf(stderr, "not a module: %s\n", argv[1]); return 1; }
  const int rate = rmodtracker_sample_rate(m);
  const int frames = rmodtracker_duration_frames(m);
  FILE* out = fopen(argv[2], "wb");
  if (!out) { fprintf(stderr, "can't write %s\n", argv[2]); return 1; }
  const uint32_t bytes = (uint32_t)frames * 4;
  fwrite("RIFF", 4, 1, out); put32(out, 36 + bytes); fwrite("WAVEfmt ", 8, 1, out);
  put32(out, 16); put16(out, 1); put16(out, 2); put32(out, rate); put32(out, rate * 4); put16(out, 4); put16(out, 16);
  fwrite("data", 4, 1, out); put32(out, bytes);
  int16_t buf[4096 * 2];
  int left = frames;
  while (left > 0) {
    const int k = left < 4096 ? left : 4096;
    const size_t got = rmodtracker_get_samples_s16_interleaved(m, buf, k);
    if (got == 0) break;
    fwrite(buf, 4, got, out);
    left -= (int)got;
  }
  fclose(out);
  printf("%s: %d Hz, %.1f s\n", argv[2], rate, frames / (double)rate);
  rmodtracker_close(m);
  free(data);
  return 0;
}
