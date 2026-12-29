// wma_win.cpp - Windows Media Audio 2, read by the decoder that is part of Windows (a DirectX media object: nothing to
// ship; Wine and Proton have one of the same name). For the tracks in Space Giraffe's and Gridrunner Revolution's banks.
#include <cstddef>
#include <cstdint>
#include <vector>

#ifdef _WIN32
#define WIN32_LEAN_AND_MEAN
#define NOMINMAX
#include <windows.h>
#include <mmreg.h>
#include <objbase.h>
#include <mediaobj.h>
#include <mediaerr.h>

#include <algorithm>
#include <cstring>

namespace musicbox {
namespace {

const GUID kDecoder = {0x2eeb4adf, 0x4578, 0x4d10, {0xbc, 0xa7, 0xbb, 0x95, 0x5f, 0x56, 0x32, 0x0a}};   // CWMADecMediaObject
const GUID kObject = {0xd8ad0f58, 0x5494, 0x4102, {0x97, 0xc5, 0xec, 0x79, 0x8e, 0x59, 0xbc, 0xf4}};    // IMediaObject
const GUID kBuffer = {0x59eff8b9, 0x938c, 0x4a26, {0x82, 0xf2, 0x95, 0xcb, 0x84, 0xcd, 0xc8, 0x37}};    // IMediaBuffer
const GUID kAudio = {0x73647561, 0x0000, 0x0010, {0x80, 0x00, 0x00, 0xaa, 0x00, 0x38, 0x9b, 0x71}};
const GUID kWma2 = {0x00000161, 0x0000, 0x0010, {0x80, 0x00, 0x00, 0xaa, 0x00, 0x38, 0x9b, 0x71}};
const GUID kPcm = {0x00000001, 0x0000, 0x0010, {0x80, 0x00, 0x00, 0xaa, 0x00, 0x38, 0x9b, 0x71}};
const GUID kWaveFormat = {0x05589f81, 0xc356, 0x11ce, {0xbf, 0x01, 0x00, 0xaa, 0x00, 0x55, 0x59, 0x5a}};
const GUID kUnknown = {0x00000000, 0x0000, 0x0000, {0xc0, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x46}};

struct Com {   // (this thread's; a program that set it up its own way keeps it)
  HRESULT hr = CoInitializeEx(nullptr, COINIT_MULTITHREADED);
  ~Com() { if (SUCCEEDED(hr)) CoUninitialize(); }
};

struct Buffer : IMediaBuffer {   // (counted: the decoder may keep its input for a while)
  std::vector<BYTE> bytes;
  DWORD used = 0;
  LONG refs = 1;
  explicit Buffer(size_t n) : bytes(n) {}
  virtual ~Buffer() = default;
  HRESULT STDMETHODCALLTYPE QueryInterface(REFIID id, void** out) override {
    if (!IsEqualGUID(id, kBuffer) && !IsEqualGUID(id, kUnknown)) return *out = nullptr, E_NOINTERFACE;
    *out = this;
    AddRef();
    return S_OK;
  }
  ULONG STDMETHODCALLTYPE AddRef() override { return ULONG(InterlockedIncrement(&refs)); }
  ULONG STDMETHODCALLTYPE Release() override {
    const LONG n = InterlockedDecrement(&refs);
    if (n == 0) delete this;
    return ULONG(n);
  }
  HRESULT STDMETHODCALLTYPE SetLength(DWORD n) override { return n > bytes.size() ? E_INVALIDARG : (used = n, S_OK); }
  HRESULT STDMETHODCALLTYPE GetMaxLength(DWORD* n) override { return *n = DWORD(bytes.size()), S_OK; }
  HRESULT STDMETHODCALLTYPE GetBufferAndLength(BYTE** p, DWORD* n) override {
    if (p) *p = bytes.data();
    if (n) *n = used;
    return S_OK;
  }
};

IMediaObject* Open() {
  IMediaObject* o = nullptr;
  return SUCCEEDED(CoCreateInstance(kDecoder, nullptr, CLSCTX_INPROC_SERVER, kObject, reinterpret_cast<void**>(&o))) ? o : nullptr;
}

}  // namespace

bool CanDecodeWma() {
  static const bool can = [] {
    Com com;
    IMediaObject* o = Open();
    if (o) o->Release();
    return o != nullptr;
  }();
  return can;
}

bool DecodeWma(const uint8_t* data, size_t size, int channels, int rate, int align, int bytes_s, std::vector<int16_t>& stereo) {
  Com com;
  IMediaObject* o = Open();
  if (!o || align <= 0) return false;
#pragma pack(push, 1)
  struct { WAVEFORMATEX w; DWORD samples; WORD options; DWORD super; } in{};
#pragma pack(pop)
  in.w = {0x161, WORD(channels), DWORD(rate), DWORD(bytes_s), WORD(align), 16, 10};
  in.options = 31;   // (every option: how the banks' tool encodes; the banks don't say)
  WAVEFORMATEX pcm{WAVE_FORMAT_PCM, WORD(channels), DWORD(rate), DWORD(rate * channels * 2), WORD(channels * 2), 16, 0};
  auto type = [](const GUID& sub, ULONG sample, void* format, ULONG n) {
    DMO_MEDIA_TYPE t{};
    t.majortype = kAudio, t.subtype = sub, t.bFixedSizeSamples = TRUE, t.lSampleSize = sample;
    t.formattype = kWaveFormat, t.cbFormat = n, t.pbFormat = static_cast<BYTE*>(format);
    return t;
  };
  const DMO_MEDIA_TYPE ti = type(kWma2, ULONG(align), &in, sizeof in), to = type(kPcm, pcm.nBlockAlign, &pcm, sizeof pcm);
  bool ok = SUCCEEDED(o->SetInputType(0, &ti, 0)) && SUCCEEDED(o->SetOutputType(0, &to, 0));
  stereo.clear();
  Buffer* out = new Buffer(size_t(rate) * channels * 2);
  auto drain = [&] {
    for (;;) {
      out->used = 0;
      DMO_OUTPUT_DATA_BUFFER d{};
      d.pBuffer = out;
      DWORD status = 0;
      const HRESULT hr = o->ProcessOutput(0, 1, &d, &status);
      if (FAILED(hr)) return false;
      const int16_t* s = reinterpret_cast<const int16_t*>(out->bytes.data());
      for (size_t i = 0, n = out->used / 2 / size_t(channels); i < n; ++i)
        stereo.push_back(s[i * channels]), stereo.push_back(s[i * channels + channels - 1]);
      if (hr == S_FALSE || !(d.dwStatus & DMO_OUTPUT_DATA_BUFFERF_INCOMPLETE)) return true;
    }
  };
  constexpr size_t kAtOnce = 16;   // blocks
  for (size_t at = 0; ok && at + size_t(align) <= size;) {
    const size_t n = std::min(size - at, kAtOnce * size_t(align)) / size_t(align) * size_t(align);
    Buffer* b = new Buffer(n);
    std::memcpy(b->bytes.data(), data + at, n);
    b->used = DWORD(n);
    const HRESULT hr = o->ProcessInput(0, b, at == 0 ? DMO_INPUT_DATA_BUFFERF_SYNCPOINT : 0, 0, 0);
    b->Release();
    const size_t had = stereo.size();
    ok = (SUCCEEDED(hr) || hr == DMO_E_NOTACCEPTING) && drain();
    if (hr != DMO_E_NOTACCEPTING) at += n;
    else if (stereo.size() == had) ok = false;   // (it takes nothing and gives nothing)
  }
  if (ok) o->Discontinuity(0), drain();
  out->Release();
  o->Release();
  return ok && !stereo.empty();
}

}  // namespace musicbox

#else
namespace musicbox {
bool CanDecodeWma() { return false; }
bool DecodeWma(const uint8_t*, size_t, int, int, int, int, std::vector<int16_t>&) { return false; }
}  // namespace musicbox
#endif
