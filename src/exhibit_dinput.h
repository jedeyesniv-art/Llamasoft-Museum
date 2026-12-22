// exhibit_dinput.h - THE MUSEUM'S PAD AS A DIRECTINPUT DEVICE for our 32-bit d3d9.dll helpers (Space Giraffe,
// Gridrunner Revolution), 2026-12-21. Both games look for pads once, as they start, and ask for the keyboard's Enter
// if there is none - with no pad plugged in (or none that Proton shows them, on the Steam Deck) the museum could not
// play them. So in the museum the game finds one pad, always this one: an Xbox 360 pad by its name and numbers; its
// state comes from the helper's own hook (MuseumJoy: the museum's tick). The real pads are not shown to it.
//   Install(di8, patch, hooks)   after DirectInput8Create
//   Create(guid, out)            in the CreateDevice hook, first: true - it was ours (don't patch its vtable)
//   Ours(dev)                    in the device hooks: true - no real device to ask
#pragma once
#ifndef DIRECTINPUT_VERSION
#define DIRECTINPUT_VERSION 0x0800
#endif
#include <dinput.h>

#include <cstring>

namespace exhibit_dinput {

struct Hooks {   // the helper's hooks, as in the device's vtable
  HRESULT(STDMETHODCALLTYPE* get_state)(void*, DWORD, void*);
  HRESULT(STDMETHODCALLTYPE* set_prop)(void*, REFGUID, const void*);
  HRESULT(STDMETHODCALLTYPE* set_format)(void*, const void*);
};
inline Hooks g_hooks{};

inline const GUID kPad = {0x4c4c414d, 0x4153, 0x4f46, {0x54, 0x4d, 0x55, 0x53, 0x45, 0x55, 0x4d, 0x01}};
inline const GUID kProduct = {0x028e045e, 0x0000, 0x0000, {0x00, 0x00, 0x50, 0x49, 0x44, 0x56, 0x49, 0x44}};
constexpr DWORD kType = 0x00010215;   // (a HID gamepad, as Windows gives the 360 pad)

inline void Fill(DIDEVICEINSTANCEA* i) {
  const DWORD size = i->dwSize;
  std::memset(i, 0, size);
  i->dwSize = size;
  i->guidInstance = kPad;
  i->guidProduct = kProduct;
  i->dwDevType = kType;
  strcpy_s(i->tszInstanceName, "Controller (XBOX 360 For Windows)");
  strcpy_s(i->tszProductName, "Controller (XBOX 360 For Windows)");
}

class Pad final : public IDirectInputDevice8A {
 public:
  STDMETHODIMP QueryInterface(REFIID, void** out) override { *out = this; return S_OK; }
  STDMETHODIMP_(ULONG) AddRef() override { return 2; }   // (one for the whole run)
  STDMETHODIMP_(ULONG) Release() override { return 1; }
  STDMETHODIMP GetCapabilities(DIDEVCAPS* c) override {
    const DWORD size = c->dwSize;
    std::memset(c, 0, size);
    c->dwSize = size;
    c->dwFlags = DIDC_ATTACHED;
    c->dwDevType = kType;
    c->dwAxes = 5, c->dwButtons = 10, c->dwPOVs = 1;
    return DI_OK;
  }
  STDMETHODIMP EnumObjects(LPDIENUMDEVICEOBJECTSCALLBACKA cb, LPVOID ref, DWORD flags) override {
    // (the order Windows gives the 360 pad's in)
    static const struct { const GUID* type; DWORD ofs, id; const char* name; } axes[] = {
        {&GUID_YAxis, DIJOFS_Y, 1, "Y Axis"},   {&GUID_XAxis, DIJOFS_X, 0, "X Axis"},
        {&GUID_RyAxis, DIJOFS_RY, 4, "Y Rotation"}, {&GUID_RxAxis, DIJOFS_RX, 3, "X Rotation"},
        {&GUID_ZAxis, DIJOFS_Z, 2, "Z Axis"}};
    DIDEVICEOBJECTINSTANCEA o;
    auto start = [&](const GUID& type, DWORD ofs, DWORD id, DWORD f) {
      std::memset(&o, 0, sizeof o);
      o.dwSize = sizeof o;
      o.guidType = type, o.dwOfs = ofs, o.dwType = id, o.dwFlags = f;
    };
    if (flags == DIDFT_ALL || (flags & DIDFT_AXIS))
      for (const auto& a : axes) {
        start(*a.type, a.ofs, DIDFT_ABSAXIS | DIDFT_MAKEINSTANCE(a.id), DIDOI_ASPECTPOSITION);
        strcpy_s(o.tszName, a.name);
        if (cb(&o, ref) == DIENUM_STOP) return DI_OK;
      }
    if (flags == DIDFT_ALL || (flags & DIDFT_BUTTON))
      for (DWORD b = 0; b < 10; ++b) {
        start(GUID_Button, DIJOFS_BUTTON(b), DIDFT_PSHBUTTON | DIDFT_MAKEINSTANCE(b), 0);
        wsprintfA(o.tszName, "Button %lu", b);
        if (cb(&o, ref) == DIENUM_STOP) return DI_OK;
      }
    if (flags == DIDFT_ALL || (flags & DIDFT_POV)) {
      start(GUID_POV, DIJOFS_POV(0), DIDFT_POV | DIDFT_MAKEINSTANCE(0), 0);
      strcpy_s(o.tszName, "Hat Switch");
      cb(&o, ref);
    }
    return DI_OK;
  }
  STDMETHODIMP GetProperty(REFGUID prop, DIPROPHEADER* h) override {
    if (&prop != &DIPROP_RANGE || h->dwSize < sizeof(DIPROPRANGE)) return DIERR_UNSUPPORTED;
    reinterpret_cast<DIPROPRANGE*>(h)->lMin = lo_, reinterpret_cast<DIPROPRANGE*>(h)->lMax = hi_;
    return DI_OK;
  }
  STDMETHODIMP SetProperty(REFGUID prop, const DIPROPHEADER* h) override {
    if (&prop == &DIPROP_RANGE && h->dwSize >= sizeof(DIPROPRANGE))
      lo_ = reinterpret_cast<const DIPROPRANGE*>(h)->lMin, hi_ = reinterpret_cast<const DIPROPRANGE*>(h)->lMax;
    return g_hooks.set_prop(this, prop, h);
  }
  STDMETHODIMP Acquire() override { return DI_OK; }
  STDMETHODIMP Unacquire() override { return DI_OK; }
  STDMETHODIMP GetDeviceState(DWORD size, LPVOID data) override { return g_hooks.get_state(this, size, data); }
  STDMETHODIMP GetDeviceData(DWORD, DIDEVICEOBJECTDATA*, DWORD* n, DWORD) override { if (n) *n = 0; return DI_OK; }
  STDMETHODIMP SetDataFormat(const DIDATAFORMAT* f) override { return g_hooks.set_format(this, f); }
  STDMETHODIMP SetEventNotification(HANDLE) override { return DI_OK; }
  STDMETHODIMP SetCooperativeLevel(HWND, DWORD) override { return DI_OK; }
  STDMETHODIMP GetObjectInfo(DIDEVICEOBJECTINSTANCEA*, DWORD, DWORD) override { return DIERR_OBJECTNOTFOUND; }
  STDMETHODIMP GetDeviceInfo(DIDEVICEINSTANCEA* i) override { Fill(i); return DI_OK; }
  STDMETHODIMP RunControlPanel(HWND, DWORD) override { return DI_OK; }
  STDMETHODIMP Initialize(HINSTANCE, DWORD, REFGUID) override { return DI_OK; }
  STDMETHODIMP CreateEffect(REFGUID, const DIEFFECT*, LPDIRECTINPUTEFFECT*, LPUNKNOWN) override { return DIERR_UNSUPPORTED; }
  STDMETHODIMP EnumEffects(LPDIENUMEFFECTSCALLBACKA, LPVOID, DWORD) override { return DI_OK; }
  STDMETHODIMP GetEffectInfo(DIEFFECTINFOA*, REFGUID) override { return DIERR_UNSUPPORTED; }
  STDMETHODIMP GetForceFeedbackState(DWORD*) override { return DIERR_UNSUPPORTED; }
  STDMETHODIMP SendForceFeedbackCommand(DWORD) override { return DIERR_UNSUPPORTED; }
  STDMETHODIMP EnumCreatedEffectObjects(LPDIENUMCREATEDEFFECTOBJECTSCALLBACK, LPVOID, DWORD) override { return DI_OK; }
  STDMETHODIMP Escape(DIEFFESCAPE*) override { return DIERR_UNSUPPORTED; }
  STDMETHODIMP Poll() override { return DI_OK; }
  STDMETHODIMP SendDeviceData(DWORD, const DIDEVICEOBJECTDATA*, DWORD*, DWORD) override { return DIERR_UNSUPPORTED; }
  STDMETHODIMP EnumEffectsInFile(LPCSTR, LPDIENUMEFFECTSINFILECALLBACK, LPVOID, DWORD) override { return DI_OK; }
  STDMETHODIMP WriteEffectToFile(LPCSTR, DWORD, DIFILEEFFECT*, DWORD) override { return DIERR_UNSUPPORTED; }
  STDMETHODIMP BuildActionMap(DIACTIONFORMATA*, LPCSTR, DWORD) override { return DIERR_UNSUPPORTED; }
  STDMETHODIMP SetActionMap(DIACTIONFORMATA*, LPCSTR, DWORD) override { return DIERR_UNSUPPORTED; }
  STDMETHODIMP GetImageInfo(DIDEVICEIMAGEINFOHEADERA*) override { return DIERR_UNSUPPORTED; }

 private:
  LONG lo_ = 0, hi_ = 65535;
};

inline Pad g_pad;
inline bool Ours(const void* dev) { return dev == static_cast<const void*>(&g_pad); }

inline bool Create(REFGUID guid, void** out) {
  if (!IsEqualGUID(guid, kPad) || !out) return false;
  *out = &g_pad;
  return true;
}

using EnumFn = HRESULT(STDMETHODCALLTYPE*)(void*, DWORD, LPDIENUMDEVICESCALLBACKA, LPVOID, DWORD);
using StatusFn = HRESULT(STDMETHODCALLTYPE*)(void*, REFGUID);
inline EnumFn g_enum = nullptr;
inline StatusFn g_status = nullptr;

struct Pass { LPDIENUMDEVICESCALLBACKA cb; LPVOID ref; };
inline BOOL CALLBACK NoPads(LPCDIDEVICEINSTANCEA i, LPVOID p) {
  const DWORD t = i->dwDevType & 0xff;
  if (t >= DI8DEVTYPE_JOYSTICK && t <= DI8DEVTYPE_1STPERSON) return DIENUM_CONTINUE;
  return static_cast<Pass*>(p)->cb(i, static_cast<Pass*>(p)->ref);
}
inline HRESULT STDMETHODCALLTYPE HookEnum(void* di, DWORD type, LPDIENUMDEVICESCALLBACKA cb, LPVOID ref, DWORD flags) {
  const bool all = type == DI8DEVCLASS_ALL;
  if (!all && type != DI8DEVCLASS_GAMECTRL && type != DI8DEVTYPE_GAMEPAD && type != DI8DEVTYPE_JOYSTICK)
    return g_enum(di, type, cb, ref, flags);
  DIDEVICEINSTANCEA i;
  i.dwSize = sizeof i;
  Fill(&i);
  if (type != DI8DEVTYPE_JOYSTICK && !(flags & DIEDFL_FORCEFEEDBACK) && cb(&i, ref) == DIENUM_STOP) return DI_OK;
  if (!all) return DI_OK;
  Pass p{cb, ref};
  return g_enum(di, type, NoPads, &p, flags);
}
inline HRESULT STDMETHODCALLTYPE HookStatus(void* di, REFGUID guid) {
  return IsEqualGUID(guid, kPad) ? DI_OK : g_status(di, guid);
}

template <class Patch> void Install(void* di8, Patch patch, const Hooks& hooks) {
  g_hooks = hooks;
  patch(di8, 4, reinterpret_cast<void*>(&HookEnum), reinterpret_cast<void**>(&g_enum));
  patch(di8, 5, reinterpret_cast<void*>(&HookStatus), reinterpret_cast<void**>(&g_status));
}

}  // namespace exhibit_dinput
