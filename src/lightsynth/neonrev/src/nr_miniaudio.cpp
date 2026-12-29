// nr_miniaudio.cpp - miniaudio and stb_vorbis for the music player inside Neon Rev (src/musicbox/player.cpp).
#define STB_VORBIS_HEADER_ONLY
#include "stb_vorbis.c"
#define MA_ENABLE_ONLY_SPECIFIC_BACKENDS
#define MA_ENABLE_WASAPI
#define MA_NO_ENCODING
#define MA_NO_GENERATION
#define MINIAUDIO_IMPLEMENTATION
#include "miniaudio.h"
#undef STB_VORBIS_HEADER_ONLY
#include "stb_vorbis.c"
