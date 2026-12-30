// filmbox.cpp - THE THEATRE'S FILM PLAYER (2026-12-30: Heart of Neon, the film about Jeff Minter, in the holodeck - its
// trailer, which ships, and the film itself for a visitor who has bought it). One film file, played as an exhibit
// (src/exhibit.h): the museum is its screen, its sound goes to the PC's speakers. Reads what people buy films as (MKV,
// MP4, AVI; H.264, HEVC, VP9 ...; every sound track; text subtitles) with FFmpeg's own decoders, cut down to those and
// linked in (tools/museum/build_ffmpeg.sh): Windows alone has no HEVC, Proton less.
//
//   filmbox --film=FILE --exhibit=PORT [--at=SECONDS] [--audio=N] [--subs=N] [--height=N]
//       --audio: its N-th sound track (0 ..); --subs: its N-th subtitles, -1 none; --height: a taller picture made this
//       high (the Steam Deck: 720)
//   filmbox --film=FILE --info                 what is in it, as the state below; nothing played
//   filmbox --film=FILE --shot=SECONDS:OUT.bmp a picture out of it (tests; --subs as above)
//
// THE MUSEUM'S COMMANDS (exhibit.gd command()): 1 pause (a: 1 / 0)   2 to a place (a * 32768 + b tenths of a second)
//   3 sound track a   4 subtitles a - 1 (0: none)
// THE STATE sent with each picture: "FILM" and lines of text, key=value (src/museum/film.gd reads them):
//   at, long (s), paused, ended, audio, subs, and once a second or on a change audioN= / subsN= the tracks' names.
//
// The sound is the clock: the picture shown at a tick is the newest one due by it. A file with no sound: the steady clock.
// Threads: reading and decoding on one (Reader), the sound card's callback, main (ticks, conversion, sending).
#include <algorithm>
#include <atomic>
#include <chrono>
#include <cmath>
#include <condition_variable>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <deque>
#include <fstream>
#include <memory>
#include <mutex>
#include <string>
#include <thread>
#include <vector>

extern "C" {
#include <libavcodec/avcodec.h>
#include <libavformat/avformat.h>
#include <libavutil/channel_layout.h>
#include <libavutil/display.h>
#include <libavutil/imgutils.h>
#include <libavutil/opt.h>
#include <libswresample/swresample.h>
#include <libswscale/swscale.h>
}

#include "../exhibit.h"
#include "miniaudio.h"
#include "stb_truetype.h"

namespace sans {
extern const unsigned char kSemiBold[];
}

namespace {

constexpr int kRate = 48000;
constexpr double kNone = -1e9;
using Clock = std::chrono::steady_clock;

struct FrameFree { void operator()(AVFrame* f) const { av_frame_free(&f); } };
struct Picture {
  std::unique_ptr<AVFrame, FrameFree> frame;
  double at = 0;
  int gen = 0;
};
struct Line {   // a subtitle
  double from = 0, to = 0;
  std::string text;
};

// ---------------------------------------------------------------------------------------------- the words

// A subtitle's text plain: an ASS event's last field, its {...} and the <i> ... of SRT taken out, \N a new line.
std::string Plain(const AVSubtitleRect& r) {
  std::string s;
  if (r.ass) {
    s = r.ass;
    size_t at = 0;
    for (int commas = 0; commas < 8 && at != std::string::npos; ++commas) at = s.find(',', at ? at + 1 : 0);
    if (at != std::string::npos) s = s.substr(at + 1);
  } else if (r.text) s = r.text;
  std::string out;
  for (size_t i = 0; i < s.size(); ++i) {
    if (s[i] == '{' || (s[i] == '<' && i + 1 < s.size() && (isalpha(uint8_t(s[i + 1])) || s[i + 1] == '/'))) {
      const size_t e = s.find(s[i] == '{' ? '}' : '>', i);
      if (e == std::string::npos) { out += s[i]; continue; }
      i = e;
    } else if (s[i] == '\\' && i + 1 < s.size() && (s[i + 1] == 'N' || s[i + 1] == 'n')) out += '\n', ++i;
    else if (s[i] == '\\' && i + 1 < s.size() && s[i + 1] == 'h') out += ' ', ++i;
    else if (s[i] != '\r') out += s[i];
  }
  while (!out.empty() && (out.back() == '\n' || out.back() == ' ')) out.pop_back();
  return out;
}

std::vector<int> Codepoints(const std::string& s) {
  std::vector<int> out;
  for (size_t i = 0; i < s.size();) {
    const uint8_t c = uint8_t(s[i]);
    const int n = c < 0x80 ? 1 : c < 0xE0 ? 2 : c < 0xF0 ? 3 : 4;
    int v = n == 1 ? c : c & (0xFF >> (n + 1));
    for (int k = 1; k < n && i + size_t(k) < s.size(); ++k) v = v << 6 | (uint8_t(s[i + size_t(k)]) & 0x3F);
    out.push_back(v);
    i += size_t(n);
  }
  return out;
}

// The subtitles drawn into the picture (so they are on the screen, its reflection and both eyes alike): white, a soft
// dark edge, the lines' feet 7 % up.
struct Words {
  stbtt_fontinfo font{};
  bool ok = false;
  std::string made;   // the text the mask is of
  int w = 0, h = 0;
  std::vector<uint8_t> mask, edge;

  Words() { ok = stbtt_InitFont(&font, sans::kSemiBold, 0) != 0; }

  void Make(const std::string& text, int pw, int ph) {
    made = text, w = pw;
    const float size = float(ph) * 0.052f, scale = stbtt_ScaleForPixelHeight(&font, size);
    const int step = int(size * 1.15f);
    std::vector<std::vector<int>> lines(1);
    const float most = float(pw) * 0.82f;
    auto wide = [&](const std::vector<int>& l) {
      float x = 0;
      for (int c : l) { int adv, lsb; stbtt_GetCodepointHMetrics(&font, c, &adv, &lsb); x += float(adv) * scale; }
      return x;
    };
    for (int c : Codepoints(text)) {
      if (c == '\n') { lines.emplace_back(); continue; }
      lines.back().push_back(c);
      if (wide(lines.back()) > most) {   // (too long: over at its last space)
        auto& l = lines.back();
        const auto sp = std::find(l.rbegin(), l.rend(), int(' '));
        if (sp != l.rend()) {
          std::vector<int> rest(sp.base(), l.end());
          l.erase(sp.base() - 1, l.end());
          lines.push_back(rest);
        }
      }
    }
    const int pad = std::max(2, int(size * 0.12f));
    h = step * int(lines.size()) + pad * 2 + int(size * 0.3f);
    mask.assign(size_t(w) * h, 0);
    int asc, desc, gap;
    stbtt_GetFontVMetrics(&font, &asc, &desc, &gap);
    std::vector<uint8_t> glyph;
    for (size_t n = 0; n < lines.size(); ++n) {
      float x = (float(pw) - wide(lines[n])) / 2;
      const int base = pad + int(n) * step + int(float(asc) * scale);
      for (int c : lines[n]) {
        int x0, y0, x1, y1, adv, lsb;
        const float sub = x - std::floor(x);
        stbtt_GetCodepointBitmapBoxSubpixel(&font, c, scale, scale, sub, 0, &x0, &y0, &x1, &y1);
        const int gw = x1 - x0, gh = y1 - y0;
        if (gw > 0 && gh > 0) {
          glyph.assign(size_t(gw) * gh, 0);
          stbtt_MakeCodepointBitmapSubpixel(&font, glyph.data(), gw, gh, gw, scale, scale, sub, 0, c);
          for (int gy = 0; gy < gh; ++gy)
            for (int gx = 0; gx < gw; ++gx) {
              const int px = int(std::floor(x)) + x0 + gx, py = base + y0 + gy;
              if (px >= 0 && px < w && py >= 0 && py < h) {
                uint8_t& m = mask[size_t(py) * w + px];
                m = std::max(m, glyph[size_t(gy) * gw + gx]);
              }
            }
        }
        stbtt_GetCodepointHMetrics(&font, c, &adv, &lsb);
        x += float(adv) * scale;
      }
    }
    // (the edge: the letters grown by `pad`, across then down, and softened by the box they are grown with)
    std::vector<uint8_t> across(mask.size());
    edge.assign(mask.size(), 0);
    for (int y = 0; y < h; ++y)
      for (int px = 0; px < w; ++px) {
        int m = 0;
        for (int k = -pad; k <= pad; ++k)
          if (px + k >= 0 && px + k < w) m = std::max(m, mask[size_t(y) * w + px + k] * (pad + 1 - std::abs(k) / 2) / (pad + 1));
        across[size_t(y) * w + px] = uint8_t(m);
      }
    for (int y = 0; y < h; ++y)
      for (int px = 0; px < w; ++px) {
        int m = 0;
        for (int k = -pad; k <= pad; ++k)
          if (y + k >= 0 && y + k < h) m = std::max(m, across[size_t(y + k) * w + px] * (pad + 1 - std::abs(k) / 2) / (pad + 1));
        edge[size_t(y) * w + px] = uint8_t(m);
      }
  }

  void Draw(const std::string& text, uint8_t* rgba, int pw, int ph) {
    if (!ok || text.empty()) return;
    if (text != made || w != pw) Make(text, pw, ph);
    const int top = std::max(0, ph - h - int(float(ph) * 0.06f));
    for (int y = 0; y < h && top + y < ph; ++y) {
      uint8_t* d = rgba + (size_t(top + y) * pw) * 4;
      for (int x = 0; x < w; ++x, d += 4) {
        const int e = edge[size_t(y) * w + x] * 210 / 255, m = mask[size_t(y) * w + x];
        if (!e && !m) continue;
        for (int c = 0; c < 3; ++c) {
          const int v = d[c] * (255 - e) / 255;
          d[c] = uint8_t(v + (245 - v) * m / 255);
        }
      }
    }
  }
};

// ---------------------------------------------------------------------------------------------- the film

struct Film {
  AVFormatContext* fmt = nullptr;
  AVCodecContext *video = nullptr, *audio = nullptr, *subs = nullptr;
  int vs = -1;
  std::vector<int> as, ss;     // its sound tracks, its (text) subtitles: their streams
  std::vector<std::string> an, sn;
  double start = 0, length = 0;
  int w = 0, h = 0;            // the picture as sent
  double pixel_long = 0;       // one picture (s)

  std::string Name(int stream, const char* what, int n) const {
    const AVDictionary* m = fmt->streams[stream]->metadata;
    const AVDictionaryEntry* t = av_dict_get(m, "title", nullptr, 0);
    const AVDictionaryEntry* l = av_dict_get(m, "language", nullptr, 0);
    std::string s = t && *t->value ? t->value : l && *l->value && strcmp(l->value, "und") ? l->value : std::string(what) + " " + std::to_string(n + 1);
    for (char& c : s) if (c == '\n' || c == '\r') c = ' ';
    return s;
  }

  AVCodecContext* Decoder(int stream) const {
    if (stream < 0) return nullptr;
    const AVCodecParameters* p = fmt->streams[stream]->codecpar;
    const AVCodec* c = avcodec_find_decoder(p->codec_id);
    if (!c) return nullptr;
    AVCodecContext* x = avcodec_alloc_context3(c);
    avcodec_parameters_to_context(x, p);
    x->pkt_timebase = fmt->streams[stream]->time_base;
    if (p->codec_type == AVMEDIA_TYPE_VIDEO) x->thread_count = std::clamp(int(std::thread::hardware_concurrency()) / 2, 2, 8);
    if (avcodec_open2(x, c, nullptr) < 0) avcodec_free_context(&x);
    return x;
  }

  bool Open(const std::string& file, int height) {
    if (avformat_open_input(&fmt, file.c_str(), nullptr, nullptr) < 0 || avformat_find_stream_info(fmt, nullptr) < 0) return false;
    vs = av_find_best_stream(fmt, AVMEDIA_TYPE_VIDEO, -1, -1, nullptr, 0);
    if (vs < 0) return false;
    for (unsigned i = 0; i < fmt->nb_streams; ++i) {
      const AVCodecParameters* p = fmt->streams[i]->codecpar;
      const AVCodecDescriptor* d = avcodec_descriptor_get(p->codec_id);
      if (!avcodec_find_decoder(p->codec_id)) continue;
      if (p->codec_type == AVMEDIA_TYPE_AUDIO) an.push_back(Name(int(i), "Sound", int(as.size()))), as.push_back(int(i));
      if (p->codec_type == AVMEDIA_TYPE_SUBTITLE && d && (d->props & AV_CODEC_PROP_TEXT_SUB)) sn.push_back(Name(int(i), "Subtitles", int(ss.size()))), ss.push_back(int(i));
    }
    start = fmt->start_time == AV_NOPTS_VALUE ? 0 : double(fmt->start_time) / AV_TIME_BASE;
    length = fmt->duration == AV_NOPTS_VALUE ? 0 : double(fmt->duration) / AV_TIME_BASE;
    video = Decoder(vs);
    if (!video || video->width <= 0) return false;
    const AVRational sar = av_guess_sample_aspect_ratio(fmt, fmt->streams[vs], nullptr);
    const double shape = double(video->width) / video->height * (sar.num > 0 && sar.den > 0 ? av_q2d(sar) : 1.0);
    h = std::min(video->height, height);
    w = int(std::lround(h * shape / 2.0)) * 2;
    h &= ~1;
    const AVRational r = av_guess_frame_rate(fmt, fmt->streams[vs], nullptr);
    pixel_long = r.num > 0 ? av_q2d(av_inv_q(r)) : 1.0 / 25;
    return true;
  }
  double Time(int stream, int64_t pts) const { return pts == AV_NOPTS_VALUE ? kNone : double(pts) * av_q2d(fmt->streams[stream]->time_base) - start; }
};

struct Player {
  Film f;
  std::mutex m;                       // everything below but the ring
  std::condition_variable room;
  std::deque<Picture> pictures;       // decoded, in order
  std::deque<Line> lines;             // the subtitles not yet over
  int gen = 0;                        // + 1 a seek
  double seek = kNone;                // asked for
  int want_audio = 0, want_subs = -1; // (their numbers in as / ss)
  bool eof = false, quit = false;
  std::atomic<bool> paused{false};

  // the sound: a ring the callback empties; `ring_at` = the film's time at its reading end
  static constexpr size_t kRing = kRate / 2;   // (frames: half a second)
  std::mutex rm;
  std::vector<float> ring = std::vector<float>(kRing * 2);
  size_t head = 0, held = 0;
  double ring_at = kNone;
  Clock::time_point ring_when{};
  std::atomic<float> volume{1.f};
  float vol_now = 0;
  ma_device dev{};
  bool dev_on = false;
  // no sound track: the steady clock
  double free_at = 0;
  Clock::time_point free_when = Clock::now();

  static void Sound(ma_device* d, void* out, const void*, ma_uint32 frames) {
    Player& p = *static_cast<Player*>(d->pUserData);
    float* o = static_cast<float*>(out);
    std::lock_guard<std::mutex> l(p.rm);
    const float want = p.volume.load();
    ma_uint32 n = 0;
    if (!p.paused) {
      n = ma_uint32(std::min<size_t>(frames, p.held));
      for (ma_uint32 i = 0; i < n; ++i) {
        p.vol_now += (want - p.vol_now) * 0.002f;
        const size_t at = (p.head + i) % kRing;
        o[i * 2] = p.ring[at * 2] * p.vol_now, o[i * 2 + 1] = p.ring[at * 2 + 1] * p.vol_now;
      }
      p.head = (p.head + n) % kRing, p.held -= n;
      if (p.ring_at > kNone && n) p.ring_at += double(n) / kRate, p.ring_when = Clock::now();
    }
    std::fill(o + n * 2, o + frames * 2, 0.f);
  }

  bool HasSound() const { return dev_on && !f.as.empty(); }

  // The film's time now (what is heard now: the last buffer handed over, and the time since).
  double Now() {
    if (!HasSound()) return free_at + (paused ? 0 : std::chrono::duration<double>(Clock::now() - free_when).count());
    std::lock_guard<std::mutex> l(rm);
    if (ring_at <= kNone) return kNone;
    const double since = std::chrono::duration<double>(Clock::now() - ring_when).count();
    const double block = double(dev.playback.internalPeriodSizeInFrames) / std::max(1u, dev.playback.internalSampleRate);
    return ring_at - block * 2 + (paused ? 0 : std::min(since, 0.1));
  }

  void SetPaused(bool on) {
    if (on == paused) return;
    if (!HasSound()) free_at = Now(), free_when = Clock::now();
    paused = on;
    std::lock_guard<std::mutex> l(rm);
    ring_when = Clock::now();
  }

  // ------------------------------------------------------------------------------------------ the reader's thread

  bool Stop() { std::lock_guard<std::mutex> l(m); return quit || seek > kNone; }

  void PutSound(const float* s, size_t n, double at) {
    while (n) {
      size_t k;
      {
        std::lock_guard<std::mutex> l(rm);
        if (ring_at <= kNone) ring_at = at, ring_when = Clock::now();
        k = std::min(n, kRing - held);
        for (size_t i = 0; i < k; ++i) {
          const size_t to = (head + held + i) % kRing;
          ring[to * 2] = s[i * 2], ring[to * 2 + 1] = s[i * 2 + 1];
        }
        held += k;
      }
      s += k * 2, n -= k, at += double(k) / kRate;
      if (n) {
        std::this_thread::sleep_for(std::chrono::milliseconds(10));
        if (Stop()) return;
      }
    }
  }

  void Read(double from) {
    AVPacket* pk = av_packet_alloc();
    AVFrame* fr = av_frame_alloc();
    SwrContext* swr = nullptr;
    AVChannelLayout swr_in{};
    int swr_rate = 0, swr_fmt = -1, a_on = -2, s_on = -2, g = 0;
    double begin = from;   // (nothing before this is shown or heard: a seek lands on the key picture before it)
    std::vector<float> pcm;
    if (from > 0) SeekTo(from);
    std::deque<AVPacket*> vq, aq;
    // (video packets held while the pictures' queue is full, so that the sound never starves behind them)
    auto drop = [&] { for (auto* q : {&vq, &aq}) { for (AVPacket* p : *q) av_packet_free(&p); q->clear(); } };
    bool at_end = false, v_flushed = false, a_flushed = false;
    for (;;) {
      double to = kNone;
      int a_want, s_want;
      size_t have;
      {
        std::unique_lock<std::mutex> l(m);
        if (quit) break;
        if (seek > kNone) {
          to = seek, seek = kNone, g = ++gen;
          pictures.clear(), lines.clear();
          eof = false;
        }
        a_want = want_audio, s_want = want_subs, have = pictures.size();
      }
      if (to > kNone) {
        drop();
        SeekTo(to);
        begin = to, at_end = v_flushed = a_flushed = false;
        avcodec_flush_buffers(f.video);
        if (f.audio) avcodec_flush_buffers(f.audio);
        if (f.subs) avcodec_flush_buffers(f.subs);
        std::lock_guard<std::mutex> l(rm);
        held = 0, ring_at = kNone;
      }
      if (a_want != a_on) {
        avcodec_free_context(&f.audio);
        if (a_want < int(f.as.size())) f.audio = f.Decoder(a_want >= 0 ? f.as[size_t(a_want)] : -1);
        a_on = a_want;
      }
      if (s_want != s_on) {
        avcodec_free_context(&f.subs);
        if (s_want < int(f.ss.size())) f.subs = f.Decoder(s_want >= 0 ? f.ss[size_t(s_want)] : -1);
        s_on = s_want;
        std::lock_guard<std::mutex> l(m);
        lines.clear();
      }
      // a picture decoded, when there is room for it
      bool did = false;
      if (have < 12) {
        if (!vq.empty()) {
          AVPacket* p = vq.front();
          const int r = avcodec_send_packet(f.video, p);
          if (r != AVERROR(EAGAIN)) av_packet_free(&p), vq.pop_front();
          did = true;
        } else if (at_end && !v_flushed) avcodec_send_packet(f.video, nullptr), v_flushed = true, did = true;
        while (avcodec_receive_frame(f.video, fr) == 0) {
          did = true;
          const double at = f.Time(f.vs, fr->best_effort_timestamp);
          if (at + f.pixel_long > begin) {
            Picture p;
            p.frame.reset(av_frame_clone(fr)), p.at = at, p.gen = g;
            std::lock_guard<std::mutex> l(m);
            pictures.push_back(std::move(p));
          }
          av_frame_unref(fr);
        }
      }
      // the sound of the packets read, as far as the ring has room
      size_t in_ring;
      { std::lock_guard<std::mutex> l(rm); in_ring = held; }
      const bool heard = f.audio && HasSound();
      if (heard && in_ring < kRing * 3 / 4 && (!aq.empty() || (at_end && !a_flushed))) {
        did = true;
        if (!aq.empty()) {
          AVPacket* p = aq.front();
          avcodec_send_packet(f.audio, p);
          av_packet_free(&p), aq.pop_front();
        } else avcodec_send_packet(f.audio, nullptr), a_flushed = true;
        while (avcodec_receive_frame(f.audio, fr) == 0) {
          if (!swr || swr_rate != fr->sample_rate || swr_fmt != fr->format || av_channel_layout_compare(&swr_in, &fr->ch_layout) != 0) {
            swr_free(&swr);
            const AVChannelLayout two = AV_CHANNEL_LAYOUT_STEREO;
            swr_alloc_set_opts2(&swr, &two, AV_SAMPLE_FMT_FLT, kRate, &fr->ch_layout, AVSampleFormat(fr->format), fr->sample_rate, 0, nullptr);
            swr_init(swr);
            av_channel_layout_copy(&swr_in, &fr->ch_layout);
            swr_rate = fr->sample_rate, swr_fmt = fr->format;
          }
          double at = f.Time(f.as[size_t(a_on)], fr->best_effort_timestamp);
          pcm.resize(size_t(swr_get_out_samples(swr, fr->nb_samples)) * 2);
          uint8_t* o = reinterpret_cast<uint8_t*>(pcm.data());
          int n = swr_convert(swr, &o, int(pcm.size() / 2), const_cast<const uint8_t**>(fr->extended_data), fr->nb_samples);
          int skip = 0;
          if (at <= kNone) at = begin;
          if (at < begin) skip = std::min(n, int((begin - at) * kRate)), at += double(skip) / kRate;
          if (n > skip) PutSound(pcm.data() + skip * 2, size_t(n - skip), at);
          av_frame_unref(fr);
        }
      }
      // more read (a few seconds of packets at the most: the two kinds are never far apart in a film)
      if (!at_end && (vq.size() < 48 || (heard && aq.empty())) && vq.size() < 2000) {
        did = true;
        if (av_read_frame(f.fmt, pk) < 0) at_end = true;
        else {
          if (pk->stream_index == f.vs) vq.push_back(av_packet_clone(pk));
          else if (heard && pk->stream_index == f.as[size_t(a_on)]) aq.push_back(av_packet_clone(pk));
          else if (f.subs && pk->stream_index == f.ss[size_t(s_on)]) {
            AVSubtitle sub{};
            int got = 0;
            if (avcodec_decode_subtitle2(f.subs, &sub, &got, pk) >= 0 && got) {
              Line ln;
              const double at = f.Time(pk->stream_index, pk->pts);
              ln.from = at + sub.start_display_time / 1000.0;
              ln.to = pk->duration > 0 ? at + double(pk->duration) * av_q2d(f.fmt->streams[pk->stream_index]->time_base) : at + sub.end_display_time / 1000.0;
              for (unsigned i = 0; i < sub.num_rects; ++i) {
                const std::string t = Plain(*sub.rects[i]);
                if (!t.empty()) ln.text += (ln.text.empty() ? "" : "\n") + t;
              }
              avsubtitle_free(&sub);
              std::lock_guard<std::mutex> l(m);
              if (!ln.text.empty()) lines.push_back(ln);
            }
          }
          av_packet_unref(pk);
        }
      }
      if (at_end && v_flushed && vq.empty() && (!heard || a_flushed)) {
        std::lock_guard<std::mutex> l(m);
        eof = true;
      }
      if (!did) {
        std::unique_lock<std::mutex> l(m);
        room.wait_for(l, std::chrono::milliseconds(8));
      }
    }
    drop();
    swr_free(&swr);
    av_frame_free(&fr);
    av_packet_free(&pk);
  }

  void SeekTo(double t) {
    const int64_t at = int64_t((t + f.start) * AV_TIME_BASE);
    if (avformat_seek_file(f.fmt, -1, INT64_MIN, at, at, 0) < 0) av_seek_frame(f.fmt, -1, at, AVSEEK_FLAG_BACKWARD);
  }

  // A place in it asked for (main's thread).
  void Go(double t) {
    t = std::clamp(t, 0.0, std::max(0.0, f.length - 0.5));
    std::lock_guard<std::mutex> l(m);
    seek = t;
    free_at = t, free_when = Clock::now();
    room.notify_all();
  }
};

// ---------------------------------------------------------------------------------------------- main's side

struct Maker {   // a decoded picture -> RGBA at the size sent
  SwsContext* sws = nullptr;
  std::vector<uint8_t> rgba;
  void Make(const AVFrame* a, int w, int h) {
    rgba.resize(size_t(w) * h * 4);
    sws = sws_getCachedContext(sws, a->width, a->height, AVPixelFormat(a->format), w, h, AV_PIX_FMT_RGBA,
                               a->width == w && a->height == h ? SWS_BILINEAR | SWS_ACCURATE_RND | SWS_FULL_CHR_H_INT : SWS_BICUBIC | SWS_ACCURATE_RND, nullptr, nullptr, nullptr);
    if (!sws) return;
    // (its own colours: HD's matrix when it says nothing and is HD)
    const int cs = a->colorspace != AVCOL_SPC_UNSPECIFIED ? a->colorspace : a->height >= 720 ? AVCOL_SPC_BT709 : AVCOL_SPC_SMPTE170M;
    sws_setColorspaceDetails(sws, sws_getCoefficients(cs), a->color_range == AVCOL_RANGE_JPEG, sws_getCoefficients(SWS_CS_DEFAULT), 1, 0, 1 << 16, 1 << 16);
    uint8_t* d[4] = {rgba.data()};
    const int p[4] = {w * 4};
    sws_scale(sws, a->data, a->linesize, 0, a->height, d, p);
  }
  ~Maker() { sws_freeContext(sws); }
};

std::string Names(const Film& f) {
  std::string s;
  for (size_t i = 0; i < f.an.size(); ++i) s += "audio" + std::to_string(i) + "=" + f.an[i] + "\n";
  for (size_t i = 0; i < f.sn.size(); ++i) s += "subs" + std::to_string(i) + "=" + f.sn[i] + "\n";
  return s;
}

bool Bmp(const std::string& file, const std::vector<uint8_t>& rgba, int w, int h) {
  std::ofstream o(file, std::ios::binary);
  uint8_t head[54] = {'B', 'M'};
  auto p32 = [&](int at, uint32_t v) { memcpy(head + at, &v, 4); };
  p32(2, 54 + uint32_t(w) * h * 4), p32(10, 54), p32(14, 40), p32(18, uint32_t(w)), p32(22, uint32_t(-h));
  head[26] = 1, head[28] = 32;
  o.write(reinterpret_cast<char*>(head), 54);
  std::vector<uint8_t> b = rgba;
  for (size_t i = 0; i < b.size(); i += 4) std::swap(b[i], b[i + 2]);
  o.write(reinterpret_cast<char*>(b.data()), std::streamsize(b.size()));
  return bool(o);
}

}  // namespace

int Main(const std::vector<std::string>& args) {
  std::string file, shot;
  int port = 0, height = 1080;
  double at = 0;
  bool info = false;
  static Player p;
  for (const std::string& a : args) {
    auto val = [&](const char* k) -> const char* { return a.rfind(k, 0) == 0 ? a.c_str() + strlen(k) : nullptr; };
    if (const char* v = val("--film=")) file = v;
    else if (const char* v = val("--exhibit=")) port = atoi(v);
    else if (const char* v = val("--at=")) at = atof(v);
    else if (const char* v = val("--audio=")) p.want_audio = std::max(0, atoi(v));
    else if (const char* v = val("--subs=")) p.want_subs = atoi(v);
    else if (const char* v = val("--height=")) height = std::max(120, atoi(v));
    else if (const char* v = val("--shot=")) shot = v;
    else if (a == "--info") info = true;
  }
  av_log_set_level(AV_LOG_ERROR);
  if (file.empty() || (!info && shot.empty() && port <= 0)) {
    std::fprintf(stderr, "filmbox --film=FILE --exhibit=PORT | --info | --shot=SECONDS:OUT.bmp\n");
    return 2;
  }
  if (!p.f.Open(file, height)) {
    std::fprintf(stderr, "filmbox: %s can't be played\n", file.c_str());
    return 1;
  }
  Film& f = p.f;
  p.want_audio = f.as.empty() ? 0 : std::min(p.want_audio, int(f.as.size()) - 1);
  p.want_subs = std::clamp(p.want_subs, -1, int(f.ss.size()) - 1);
  if (at > f.length - 5) at = 0;   // (left at its end: from the start again)
  if (info) {
    std::printf("size=%dx%d\nlong=%.1f\n%s", f.w, f.h, f.length, Names(f).c_str());
    return 0;
  }
  Maker maker;
  Words words;
  if (!shot.empty()) {
    at = atof(shot.c_str());
    p.free_at = at, p.paused = true;
    std::thread t([&] { p.Read(at); });
    bool ok = false;
    for (int i = 0; i < 3000 && !ok; ++i) {
      std::this_thread::sleep_for(std::chrono::milliseconds(5));
      std::lock_guard<std::mutex> l(p.m);
      if (p.pictures.size() < 12 && !p.eof) continue;
      if (p.pictures.empty()) break;
      const Picture& pic = p.pictures.front();
      maker.Make(pic.frame.get(), f.w, f.h);
      for (const Line& ln : p.lines) if (ln.from <= pic.at && pic.at < ln.to) words.Draw(ln.text, maker.rgba.data(), f.w, f.h), std::printf("%s\n", ln.text.c_str());
      std::printf("picture at %.3f\n", pic.at);
      ok = Bmp(shot.substr(shot.find(':') + 1), maker.rgba, f.w, f.h);
    }
    { std::lock_guard<std::mutex> l(p.m); p.quit = true; }
    p.room.notify_all();
    t.join();
    return ok ? 0 : 1;
  }

  if (!exhibit::Open(port)) return 1;
  exhibit::Watch([](const char* s) { std::fprintf(stderr, "%s\n", s); });
  if (!f.as.empty()) {
    ma_device_config c = ma_device_config_init(ma_device_type_playback);
    c.playback.format = ma_format_f32, c.playback.channels = 2, c.sampleRate = kRate;
    c.dataCallback = &Player::Sound, c.pUserData = &p;
    p.dev_on = ma_device_init(nullptr, &c, &p.dev) == MA_SUCCESS;
    if (p.dev_on) ma_device_start(&p.dev);
  }
  p.free_at = at, p.free_when = Clock::now();
  std::thread reader([&] { p.Read(at); });

  std::vector<uint8_t> shown(size_t(f.w) * f.h * 4, 0);
  for (size_t i = 3; i < shown.size(); i += 4) shown[i] = 255;
  std::string shown_words, state;
  const std::string names = Names(f);
  double pic_at = at, seen = at;
  int last_cmd = -1, gen = 0, ticks = 0;
  bool ended = false, any = false, fresh = true;
  exhibit::Tick t;
  while (exhibit::WaitTick(&t)) {
    const auto t0 = Clock::now();
    p.volume = std::pow(t.volume / 255.f, 1.5f);
    const int n = t.flags >> 12 & 15;
    if (last_cmd >= 0 && n != last_cmd && t.slot) {
      const int a = t.axes[4], b = t.axes[5];
      if (t.slot == 1) p.SetPaused(a != 0);
      if (t.slot == 2) p.Go((a * 32768.0 + b) / 10), ended = false;
      if (t.slot == 3 && a < int(f.as.size())) {   // (from the same place, so that the ring is the new track's at once)
        { std::lock_guard<std::mutex> l(p.m); p.want_audio = a; }
        p.Go(seen);
      }
      if (t.slot == 4 && a <= int(f.ss.size())) {
        { std::lock_guard<std::mutex> l(p.m); p.want_subs = a - 1; }
        p.Go(seen);
      }
      fresh = true;
    }
    last_cmd = n;
    // the newest picture due
    double now = p.Now();
    Picture due;
    std::string text;
    {
      std::lock_guard<std::mutex> l(p.m);
      if (p.seek <= kNone) {
        if (gen != p.gen) gen = p.gen, any = false;
        if (now <= kNone && any) now = seen;
        while (!p.pictures.empty() && (!any || p.pictures.front().at <= now + 0.004)) {
          due = std::move(p.pictures.front());
          p.pictures.pop_front();
          any = true;
          if (now <= kNone) break;
        }
        if (due.frame) pic_at = due.at;
        while (!p.lines.empty() && p.lines.front().to < pic_at - 1) p.lines.pop_front();
        for (const Line& ln : p.lines) if (ln.from <= pic_at && pic_at < ln.to) text += (text.empty() ? "" : "\n") + ln.text;
        size_t held;
        { std::lock_guard<std::mutex> r(p.rm); held = p.held; }
        ended = p.eof && p.pictures.empty() && (held == 0 || !p.HasSound());
        if (any) seen = ended ? f.length : pic_at;
      }
    }
    p.room.notify_all();
    if (due.frame || text != shown_words) {
      if (due.frame) maker.Make(due.frame.get(), f.w, f.h);
      if (maker.rgba.size() == shown.size()) shown = maker.rgba;
      words.Draw(text, shown.data(), f.w, f.h);
      shown_words = text;
    }
    char b[200];
    int au, su;
    { std::lock_guard<std::mutex> l(p.m); au = p.want_audio, su = p.want_subs; }
    std::snprintf(b, sizeof b, "FILM\nat=%.2f\nlong=%.2f\npaused=%d\nended=%d\nready=%d\naudio=%d\nsubs=%d\n", seen, f.length, int(p.paused), int(ended), int(any), au, su);
    state = b;
    if (fresh || ticks % 60 == 0) state += names, fresh = false;
    ++ticks;
    const uint32_t us = uint32_t(std::chrono::duration_cast<std::chrono::microseconds>(Clock::now() - t0).count());
    if (!exhibit::SendFrame(shown.data(), f.w, f.h, f.w * 4, us, state.data(), uint32_t(state.size()))) break;
  }
  if (p.dev_on) ma_device_uninit(&p.dev);
  { std::lock_guard<std::mutex> l(p.m); p.quit = true; }
  p.room.notify_all();
  reader.join();
  return 0;
}

#ifdef _WIN32
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <shellapi.h>
// (a windows program: no console over the museum; the arguments as UTF-8, whatever the film is called)
int WINAPI wWinMain(HINSTANCE, HINSTANCE, PWSTR, int) {
  int n = 0;
  LPWSTR* w = CommandLineToArgvW(GetCommandLineW(), &n);
  std::vector<std::string> args;
  for (int i = 1; i < n; ++i) {
    char b[4096];
    if (WideCharToMultiByte(CP_UTF8, 0, w[i], -1, b, sizeof b, nullptr, nullptr) > 0) args.push_back(b);
  }
  const int r = Main(args);
  std::fflush(nullptr);
  return r;
}
#else
int main(int argc, char** argv) { return Main({argv + 1, argv + argc}); }
#endif
