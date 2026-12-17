// proc_audio.exe - one program's sound, recorded (the museum's films with sound: tools/museum/film_arcade.ps1).
// Windows' process loopback (Windows 10 2004 and later): only the named program's sound (and its children's), whatever
// else plays. It waits for the program to start, then records SECONDS of it to a WAV (48 kHz, stereo, 16-bit), its
// silences kept (the sound in step with the clock: where the program plays nothing, silence is written) - and beside
// it OUT.txt: the wall clock (ms since 1970) of its first sample, to line it up with the pictures.
//   proc_audio.exe --exe=Project-A.exe --seconds=90 --out=X.wav [--wait=120]
#include <windows.h>
#include <audioclient.h>
#include <mmdeviceapi.h>
#include <audioclientactivationparams.h>
#include <tlhelp32.h>
#include <cstdio>
#include <cstdint>
#include <string>
#include <vector>

namespace {

DWORD FindProcess(const wchar_t* exe) {
  DWORD pid = 0;
  HANDLE snap = CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0);
  PROCESSENTRY32W e{sizeof e};
  for (BOOL ok = Process32FirstW(snap, &e); ok; ok = Process32NextW(snap, &e))
    if (_wcsicmp(e.szExeFile, exe) == 0) { pid = e.th32ProcessID; break; }
  CloseHandle(snap);
  return pid;
}

// (ActivateAudioInterfaceAsync's answer: a completion handler, agile)
struct Done : IActivateAudioInterfaceCompletionHandler, IAgileObject {
  HANDLE event = CreateEventW(nullptr, TRUE, FALSE, nullptr);
  LONG refs = 1;
  ULONG STDMETHODCALLTYPE AddRef() override { return InterlockedIncrement(&refs); }
  ULONG STDMETHODCALLTYPE Release() override { const LONG r = InterlockedDecrement(&refs); if (!r) delete this; return r; }
  HRESULT STDMETHODCALLTYPE QueryInterface(REFIID id, void** out) override {
    if (id == __uuidof(IUnknown) || id == __uuidof(IActivateAudioInterfaceCompletionHandler))
      *out = static_cast<IActivateAudioInterfaceCompletionHandler*>(this);
    else if (id == __uuidof(IAgileObject)) *out = static_cast<IAgileObject*>(this);
    else { *out = nullptr; return E_NOINTERFACE; }
    AddRef();
    return S_OK;
  }
  HRESULT STDMETHODCALLTYPE ActivateCompleted(IActivateAudioInterfaceAsyncOperation*) override { SetEvent(event); return S_OK; }
};

std::wstring Arg(int argc, wchar_t** argv, const wchar_t* name, const wchar_t* def) {
  const size_t n = wcslen(name);
  for (int i = 1; i < argc; ++i)
    if (wcsncmp(argv[i], name, n) == 0) return argv[i] + n;
  return def;
}

void WriteWav(const std::wstring& path, const std::vector<int16_t>& s, int rate, int ch) {
  FILE* f = _wfopen(path.c_str(), L"wb");
  if (!f) return;
  const uint32_t data = static_cast<uint32_t>(s.size() * 2), riff = 36 + data, fmt = 16, br = rate * ch * 2;
  const uint16_t pcm = 1, chs = static_cast<uint16_t>(ch), ba = static_cast<uint16_t>(ch * 2), bits = 16;
  const uint32_t r = static_cast<uint32_t>(rate);
  fwrite("RIFF", 1, 4, f); fwrite(&riff, 4, 1, f); fwrite("WAVEfmt ", 1, 8, f); fwrite(&fmt, 4, 1, f);
  fwrite(&pcm, 2, 1, f); fwrite(&chs, 2, 1, f); fwrite(&r, 4, 1, f); fwrite(&br, 4, 1, f); fwrite(&ba, 2, 1, f);
  fwrite(&bits, 2, 1, f); fwrite("data", 1, 4, f); fwrite(&data, 4, 1, f); fwrite(s.data(), 2, s.size(), f);
  fclose(f);
}

}  // namespace

int wmain(int argc, wchar_t** argv) {
  const std::wstring exe = Arg(argc, argv, L"--exe=", L""), out = Arg(argc, argv, L"--out=", L"");
  const double seconds = _wtof(Arg(argc, argv, L"--seconds=", L"60").c_str());
  const double wait = _wtof(Arg(argc, argv, L"--wait=", L"120").c_str());
  if (exe.empty() || out.empty()) { fprintf(stderr, "proc_audio --exe=NAME.exe --seconds=N --out=X.wav [--wait=S]\n"); return 2; }
  DWORD pid = 0;
  for (double t = 0; t < wait && !(pid = FindProcess(exe.c_str())); t += 0.1) Sleep(100);
  if (!pid) { fprintf(stderr, "proc_audio: %ls never started\n", exe.c_str()); return 1; }
  CoInitializeEx(nullptr, COINIT_MULTITHREADED);
  AUDIOCLIENT_ACTIVATION_PARAMS ap{};
  ap.ActivationType = AUDIOCLIENT_ACTIVATION_TYPE_PROCESS_LOOPBACK;
  ap.ProcessLoopbackParams.TargetProcessId = pid;
  ap.ProcessLoopbackParams.ProcessLoopbackMode = PROCESS_LOOPBACK_MODE_INCLUDE_TARGET_PROCESS_TREE;
  PROPVARIANT pv{};
  pv.vt = VT_BLOB;
  pv.blob.cbSize = sizeof ap;
  pv.blob.pBlobData = reinterpret_cast<BYTE*>(&ap);
  Done* done = new Done;
  IActivateAudioInterfaceAsyncOperation* op = nullptr;
  HRESULT hr = ActivateAudioInterfaceAsync(VIRTUAL_AUDIO_DEVICE_PROCESS_LOOPBACK, __uuidof(IAudioClient), &pv, done, &op);
  if (FAILED(hr)) { fprintf(stderr, "proc_audio: activation 0x%lx\n", hr); return 1; }
  WaitForSingleObject(done->event, 10000);
  HRESULT ahr = E_FAIL;
  IUnknown* unk = nullptr;
  op->GetActivateResult(&ahr, &unk);
  if (FAILED(ahr) || !unk) { fprintf(stderr, "proc_audio: activation result 0x%lx\n", ahr); return 1; }
  IAudioClient* client = nullptr;
  unk->QueryInterface(__uuidof(IAudioClient), reinterpret_cast<void**>(&client));
  const int rate = 48000, ch = 2;
  WAVEFORMATEX wf{WAVE_FORMAT_PCM, ch, rate, rate * ch * 2, ch * 2, 16, 0};
  hr = client->Initialize(AUDCLNT_SHAREMODE_SHARED, AUDCLNT_STREAMFLAGS_LOOPBACK | AUDCLNT_STREAMFLAGS_EVENTCALLBACK,
                          200000, 0, &wf, nullptr);
  if (FAILED(hr)) { fprintf(stderr, "proc_audio: Initialize 0x%lx\n", hr); return 1; }
  HANDLE ev = CreateEventW(nullptr, FALSE, FALSE, nullptr);
  client->SetEventHandle(ev);
  IAudioCaptureClient* cap = nullptr;
  client->GetService(__uuidof(IAudioCaptureClient), reinterpret_cast<void**>(&cap));
  std::vector<int16_t> s;
  const size_t want = static_cast<size_t>(seconds * rate) * ch;
  s.reserve(want);
  FILETIME ft;
  GetSystemTimePreciseAsFileTime(&ft);
  const uint64_t start_ms = ((static_cast<uint64_t>(ft.dwHighDateTime) << 32 | ft.dwLowDateTime) - 116444736000000000ULL) / 10000;
  LARGE_INTEGER f, t0, t;
  QueryPerformanceFrequency(&f);
  QueryPerformanceCounter(&t0);
  client->Start();
  printf("proc_audio: recording %ls (pid %lu) for %.0f s\n", exe.c_str(), pid, seconds);
  while (s.size() < want) {
    WaitForSingleObject(ev, 50);
    UINT32 n = 0;
    while (SUCCEEDED(cap->GetNextPacketSize(&n)) && n > 0) {
      BYTE* data = nullptr;
      UINT32 frames = 0;
      DWORD flags = 0;
      if (FAILED(cap->GetBuffer(&data, &frames, &flags, nullptr, nullptr))) break;
      const int16_t* p = reinterpret_cast<const int16_t*>(data);
      for (UINT32 i = 0; i < frames * ch; ++i) s.push_back((flags & AUDCLNT_BUFFERFLAGS_SILENT) ? 0 : p[i]);
      cap->ReleaseBuffer(frames);
    }
    // (the clock: where nothing came, silence - the sound stays in step with the pictures)
    QueryPerformanceCounter(&t);
    const size_t due = static_cast<size_t>(static_cast<double>(t.QuadPart - t0.QuadPart) / f.QuadPart * rate) * ch;
    if (due > s.size() + rate / 10 * ch) s.resize(due - rate / 20 * ch, 0);
    if (!FindProcess(exe.c_str())) break;
  }
  client->Stop();
  if (s.size() > want) s.resize(want);
  WriteWav(out, s, rate, ch);
  if (FILE* m = _wfopen((out + L".txt").c_str(), L"w")) { fprintf(m, "%llu\n", static_cast<unsigned long long>(start_ms)); fclose(m); }
  printf("proc_audio: %.1f s -> %ls\n", static_cast<double>(s.size()) / ch / rate, out.c_str());
  return 0;
}
