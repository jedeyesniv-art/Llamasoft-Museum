#pragma once
// d3dlite - the slice of Direct3D 11 that native Tempest 2000's renderer uses (t2k_runtime/app: triangle_gpu.h,
// feedback_gpu.h, collection_crt.cpp), on SDL's GPU interface: Vulkan on Android, and on Linux one day. So there is
// one renderer, written once; on Windows it is compiled against Microsoft's own headers and this folder is not used.
// The device is the SDL "gpu" renderer's own, so its pictures are the renderer's textures too (shared_texture.h).
// The shaders: res/tempest/t2kn_shaders_spv.bin (tools/tempest/t2kn_shaders.py --spirv).
//
// Not a general Direct3D: one render target, one vertex buffer, one uniform block a stage, one storage picture;
// ClearView clears to black; a multisampled target is resolved when its drawing ends and is read as the result.
#include <SDL3/SDL.h>

#include <algorithm>
#include <array>
#include <atomic>
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <map>
#include <span>
#include <tuple>
#include <type_traits>
#include <utility>
#include <vector>

#include "../../android/winlite.h"   // (BOOL, UINT, LONG, RECT ...)

using HRESULT = int32_t;
constexpr HRESULT S_OK = 0, E_FAIL = HRESULT(0x80004005), E_NOINTERFACE = HRESULT(0x80004002);
#define SUCCEEDED(hr) (HRESULT(hr) >= 0)
#define FAILED(hr) (HRESULT(hr) < 0)
#define IID_PPV_ARGS(p) (p)
#define __uuidof(x) 0

enum DXGI_FORMAT {
  DXGI_FORMAT_UNKNOWN, DXGI_FORMAT_B8G8R8A8_UNORM, DXGI_FORMAT_B8G8R8X8_UNORM, DXGI_FORMAT_R8G8B8A8_UNORM,
  DXGI_FORMAT_R16G16B16A16_FLOAT, DXGI_FORMAT_R32_FLOAT, DXGI_FORMAT_R32_UINT, DXGI_FORMAT_R32G32_UINT, DXGI_FORMAT_R8_UINT,
  DXGI_FORMAT_R8G8_UINT, DXGI_FORMAT_R32G32_FLOAT, DXGI_FORMAT_R32G32B32_FLOAT, DXGI_FORMAT_R32G32B32A32_FLOAT };
enum D3D_FEATURE_LEVEL { D3D_FEATURE_LEVEL_11_0 = 0xb000 };
enum D3D_DRIVER_TYPE { D3D_DRIVER_TYPE_HARDWARE, D3D_DRIVER_TYPE_WARP };
enum : unsigned { D3D11_SDK_VERSION = 7, D3D11_CREATE_DEVICE_SINGLETHREADED = 1, D3D11_REQ_TEXTURE2D_U_OR_V_DIMENSION = 16384 };
enum : unsigned { D3D11_BIND_VERTEX_BUFFER = 1, D3D11_BIND_CONSTANT_BUFFER = 4, D3D11_BIND_SHADER_RESOURCE = 8,
                  D3D11_BIND_RENDER_TARGET = 32, D3D11_BIND_UNORDERED_ACCESS = 128 };
enum D3D11_USAGE { D3D11_USAGE_DEFAULT, D3D11_USAGE_IMMUTABLE, D3D11_USAGE_DYNAMIC, D3D11_USAGE_STAGING };
enum : unsigned { D3D11_CPU_ACCESS_WRITE = 0x10000, D3D11_CPU_ACCESS_READ = 0x20000, D3D11_RESOURCE_MISC_GENERATE_MIPS = 1 };
enum D3D11_MAP { D3D11_MAP_READ = 1, D3D11_MAP_WRITE_DISCARD = 4 };
enum D3D11_PRIMITIVE_TOPOLOGY { D3D11_PRIMITIVE_TOPOLOGY_TRIANGLELIST = 4, D3D11_PRIMITIVE_TOPOLOGY_TRIANGLESTRIP = 5 };
enum D3D11_INPUT_CLASSIFICATION { D3D11_INPUT_PER_VERTEX_DATA, D3D11_INPUT_PER_INSTANCE_DATA };
enum D3D11_FILL_MODE { D3D11_FILL_SOLID = 3 };
enum D3D11_CULL_MODE { D3D11_CULL_NONE = 1 };
enum D3D11_BLEND { D3D11_BLEND_ONE = 2, D3D11_BLEND_INV_SRC_ALPHA = 6 };
enum D3D11_BLEND_OP { D3D11_BLEND_OP_ADD = 1 };
enum : unsigned { D3D11_COLOR_WRITE_ENABLE_ALL = 15 };
enum D3D11_FILTER { D3D11_FILTER_MIN_MAG_MIP_POINT = 0, D3D11_FILTER_MIN_MAG_LINEAR_MIP_POINT = 0x14, D3D11_FILTER_MIN_MAG_MIP_LINEAR = 0x15 };
enum D3D11_TEXTURE_ADDRESS_MODE { D3D11_TEXTURE_ADDRESS_CLAMP = 3 };
enum D3D11_COMPARISON_FUNC { D3D11_COMPARISON_NEVER = 1 };
constexpr float D3D11_FLOAT32_MAX = 3.402823466e+38f;

struct DXGI_SAMPLE_DESC { UINT Count, Quality; };
struct D3D11_TEXTURE2D_DESC { UINT Width, Height, MipLevels, ArraySize; DXGI_FORMAT Format; DXGI_SAMPLE_DESC SampleDesc; D3D11_USAGE Usage; UINT BindFlags, CPUAccessFlags, MiscFlags; };
struct D3D11_BUFFER_DESC { UINT ByteWidth; D3D11_USAGE Usage; UINT BindFlags, CPUAccessFlags, MiscFlags, StructureByteStride; };
struct D3D11_SUBRESOURCE_DATA { const void* pSysMem; UINT SysMemPitch, SysMemSlicePitch; };
struct D3D11_MAPPED_SUBRESOURCE { void* pData; UINT RowPitch, DepthPitch; };
struct D3D11_BOX { UINT left, top, front, right, bottom, back; };
struct D3D11_VIEWPORT { float TopLeftX, TopLeftY, Width, Height, MinDepth, MaxDepth; };
struct D3D11_INPUT_ELEMENT_DESC { const char* SemanticName; UINT SemanticIndex; DXGI_FORMAT Format; UINT InputSlot, AlignedByteOffset; D3D11_INPUT_CLASSIFICATION InputSlotClass; UINT InstanceDataStepRate; };
struct D3D11_RASTERIZER_DESC { D3D11_FILL_MODE FillMode; D3D11_CULL_MODE CullMode; BOOL FrontCounterClockwise; int DepthBias; float DepthBiasClamp, SlopeScaledDepthBias; BOOL DepthClipEnable, ScissorEnable, MultisampleEnable, AntialiasedLineEnable; };
struct D3D11_RENDER_TARGET_BLEND_DESC { BOOL BlendEnable; D3D11_BLEND SrcBlend, DestBlend; D3D11_BLEND_OP BlendOp; D3D11_BLEND SrcBlendAlpha, DestBlendAlpha; D3D11_BLEND_OP BlendOpAlpha; uint8_t RenderTargetWriteMask; };
struct D3D11_BLEND_DESC { BOOL AlphaToCoverageEnable, IndependentBlendEnable; D3D11_RENDER_TARGET_BLEND_DESC RenderTarget[8]; };
struct D3D11_SAMPLER_DESC { D3D11_FILTER Filter; D3D11_TEXTURE_ADDRESS_MODE AddressU, AddressV, AddressW; float MipLODBias; UINT MaxAnisotropy; D3D11_COMPARISON_FUNC ComparisonFunc; float BorderColor[4], MinLOD, MaxLOD; };
using D3D11_RECT = RECT;

struct ID3D11Device;
struct ID3D11DeviceContext;
using ID3D11Device1 = ID3D11Device;
using ID3D11DeviceContext1 = ID3D11DeviceContext;

struct IUnknown {
  std::atomic<unsigned> refs{1};
  virtual ~IUnknown() = default;
  unsigned AddRef() { return ++refs; }
  unsigned Release() { const unsigned n = --refs; if (!n) delete this; return n; }
  template <class T> HRESULT QueryInterface(T** out) {
    *out = dynamic_cast<T*>(this);
    if (*out) (*out)->AddRef();
    return *out ? S_OK : E_NOINTERFACE;
  }
};

namespace Microsoft::WRL {
template <class T> class ComPtr {
  T* p_ = nullptr;
 public:
  ComPtr() = default;
  ComPtr(std::nullptr_t) {}
  ComPtr(T* p) : p_(p) { if (p_) p_->AddRef(); }
  ComPtr(const ComPtr& o) : ComPtr(o.p_) {}
  ComPtr(ComPtr&& o) noexcept : p_(std::exchange(o.p_, nullptr)) {}
  template <class U> requires std::is_convertible_v<U*, T*> ComPtr(const ComPtr<U>& o) : ComPtr(static_cast<T*>(o.Get())) {}
  ~ComPtr() { Reset(); }
  ComPtr& operator=(ComPtr o) noexcept { std::swap(p_, o.p_); return *this; }
  void Reset() { if (T* p = std::exchange(p_, nullptr)) p->Release(); }
  T* Get() const { return p_; }
  T* operator->() const { return p_; }
  explicit operator bool() const { return p_ != nullptr; }
  T* const* GetAddressOf() const { return &p_; }
  T** GetAddressOf() { return &p_; }
  T** ReleaseAndGetAddressOf() { Reset(); return &p_; }
  T** operator&() { return ReleaseAndGetAddressOf(); }
  template <class U> HRESULT As(U** out) const { return p_ ? p_->QueryInterface(out) : E_NOINTERFACE; }
};
}  // namespace Microsoft::WRL

struct ID3DBlob : IUnknown {
  std::span<const uint8_t> code;
  void* GetBufferPointer() { return const_cast<uint8_t*>(code.data()); }
  size_t GetBufferSize() { return code.size(); }
};

namespace d3dlite {
extern SDL_GPUDevice* gpu;   // null once the renderer has gone (what is released after that goes with it)
struct Program { uint64_t key; unsigned kind, textures, uniforms, storage; std::span<const uint8_t> code; const char* entry; };
template <class T> using Ptr = Microsoft::WRL::ComPtr<T>;
}  // namespace d3dlite

struct ID3D11DeviceChild : IUnknown {};
struct ID3D11Resource : ID3D11DeviceChild {};
struct ID3D11Buffer final : ID3D11Resource {
  D3D11_BUFFER_DESC desc{};
  std::vector<uint8_t> data;
  uint64_t version = 0;
  SDL_GPUBuffer* gpu = nullptr;
  SDL_GPUTransferBuffer* transfer = nullptr;
  ~ID3D11Buffer() override;
};
struct ID3D11Texture2D final : ID3D11Resource {
  D3D11_TEXTURE2D_DESC desc{};
  SDL_GPUTexture* texture = nullptr;    // what is drawn into
  SDL_GPUTexture* resolved = nullptr;   // multisampled: what is read
  SDL_GPUTransferBuffer *upload = nullptr, *download = nullptr;
  std::vector<uint8_t> data;            // USAGE_DYNAMIC
  SDL_GPUTexture* read() const { return resolved ? resolved : texture; }
  void GetDesc(D3D11_TEXTURE2D_DESC* d) const { *d = desc; }
  void GetDevice(ID3D11Device** out);
  ~ID3D11Texture2D() override;
};
struct ID3D11View : ID3D11DeviceChild {
  d3dlite::Ptr<ID3D11Texture2D> of;
  void GetResource(ID3D11Resource** out) { *out = of.Get(); (*out)->AddRef(); }
};
struct ID3D11ShaderResourceView final : ID3D11View {};
struct ID3D11RenderTargetView final : ID3D11View {};
struct ID3D11UnorderedAccessView final : ID3D11View {};
struct ShaderBase : ID3D11DeviceChild { const d3dlite::Program* program = nullptr; };
struct ID3D11VertexShader final : ShaderBase { SDL_GPUShader* shader = nullptr; ~ID3D11VertexShader() override; };
struct ID3D11PixelShader final : ShaderBase { SDL_GPUShader* shader = nullptr; ~ID3D11PixelShader() override; };
struct ID3D11ComputeShader final : ShaderBase { SDL_GPUComputePipeline* pipeline = nullptr; ~ID3D11ComputeShader() override; };
struct ID3D11InputLayout final : ID3D11DeviceChild { std::vector<SDL_GPUVertexAttribute> attributes; bool instanced = false; };
struct ID3D11BlendState final : ID3D11DeviceChild { SDL_GPUColorTargetBlendState blend{}; };
struct ID3D11RasterizerState final : ID3D11DeviceChild {};
struct ID3D11SamplerState final : ID3D11DeviceChild { SDL_GPUSampler* sampler = nullptr; ~ID3D11SamplerState() override; };

struct ID3DDeviceContextState final : ID3D11DeviceChild {
  template <class T> using Ptr = d3dlite::Ptr<T>;
  Ptr<ID3D11RenderTargetView> target;
  Ptr<ID3D11VertexShader> vs;
  Ptr<ID3D11PixelShader> ps;
  Ptr<ID3D11ComputeShader> cs;
  Ptr<ID3D11InputLayout> layout;
  Ptr<ID3D11BlendState> blend;
  Ptr<ID3D11Buffer> vertices, vs_block, ps_block, cs_block;
  unsigned stride = 0, offset = 0;
  std::array<Ptr<ID3D11ShaderResourceView>, 8> ps_read, cs_read;
  std::array<Ptr<ID3D11SamplerState>, 8> samplers;
  Ptr<ID3D11UnorderedAccessView> cs_write;
  D3D11_VIEWPORT viewport{};
  D3D11_PRIMITIVE_TOPOLOGY topology = D3D11_PRIMITIVE_TOPOLOGY_TRIANGLELIST;
};

struct ID3D11DeviceContext final : IUnknown {
  ID3D11DeviceContext(ID3D11Device* d);
  // state
  void SwapDeviceContextState(ID3DDeviceContextState* next, ID3DDeviceContextState** previous);
  void OMSetRenderTargets(UINT n, ID3D11RenderTargetView* const* v, void*) { at().target = n ? *v : nullptr; }
  void OMSetBlendState(ID3D11BlendState* b, const float*, UINT) { at().blend = b; }
  void RSSetViewports(UINT, const D3D11_VIEWPORT* v) { at().viewport = *v; }
  void RSSetState(ID3D11RasterizerState*) {}
  void IASetInputLayout(ID3D11InputLayout* l) { at().layout = l; }
  void IASetPrimitiveTopology(D3D11_PRIMITIVE_TOPOLOGY t) { at().topology = t; }
  void IASetVertexBuffers(UINT, UINT, ID3D11Buffer* const* b, const UINT* stride, const UINT* offset) { at().vertices = *b; at().stride = *stride; at().offset = *offset; }
  void VSSetShader(ID3D11VertexShader* s, void*, UINT) { at().vs = s; }
  void PSSetShader(ID3D11PixelShader* s, void*, UINT) { at().ps = s; }
  void CSSetShader(ID3D11ComputeShader* s, void*, UINT) { at().cs = s; }
  void VSSetConstantBuffers(UINT, UINT, ID3D11Buffer* const* b) { at().vs_block = *b; }
  void PSSetConstantBuffers(UINT, UINT, ID3D11Buffer* const* b) { at().ps_block = *b; }
  void CSSetConstantBuffers(UINT, UINT, ID3D11Buffer* const* b) { at().cs_block = *b; }
  void PSSetShaderResources(UINT from, UINT n, ID3D11ShaderResourceView* const* v) { for (UINT k = 0; k < n && from + k < 8; ++k) at().ps_read[from + k] = v[k]; }
  void CSSetShaderResources(UINT from, UINT n, ID3D11ShaderResourceView* const* v) { for (UINT k = 0; k < n && from + k < 8; ++k) at().cs_read[from + k] = v[k]; }
  void CSSetUnorderedAccessViews(UINT, UINT, ID3D11UnorderedAccessView* const* v, const UINT*) { at().cs_write = *v; }
  void PSSetSamplers(UINT from, UINT n, ID3D11SamplerState* const* s) { for (UINT k = 0; k < n && from + k < 8; ++k) at().samplers[from + k] = s[k]; }
  // work
  void Draw(UINT count, UINT first) { DrawInstanced(count, 1, first, 0); }
  void DrawInstanced(UINT count, UINT instances, UINT first, UINT first_instance);
  void Dispatch(UINT x, UINT y, UINT z);
  void ClearRenderTargetView(ID3D11RenderTargetView* v, const float colour[4]);
  void ClearView(ID3D11RenderTargetView* v, const float colour[4], const D3D11_RECT* rects, UINT n);   // (black alone)
  void UpdateSubresource(ID3D11Resource* r, UINT, const D3D11_BOX* box, const void* data, UINT pitch, UINT);
  void CopyResource(ID3D11Texture2D* to, ID3D11Texture2D* from);
  void CopySubresourceRegion(ID3D11Texture2D* to, UINT, UINT x, UINT y, UINT z, ID3D11Texture2D* from, UINT, const D3D11_BOX* box);
  void GenerateMips(ID3D11ShaderResourceView* v);
  HRESULT Map(ID3D11Resource* r, UINT, D3D11_MAP how, UINT, D3D11_MAPPED_SUBRESOURCE* out);
  void Unmap(ID3D11Resource* r, UINT);
  void Flush() { Submit(false); }

  void Submit(bool wait);   // hands what is recorded to the GPU (before the SDL renderer's own work that shows it)
 private:
  ID3DDeviceContextState& at() { return *state_.Get(); }
  SDL_GPUCommandBuffer* Commands();
  bool Begin(ID3D11RenderTargetView* v, const float* clear);
  void EndPass();
  SDL_GPUGraphicsPipeline* Pipeline();
  void UploadTexture(ID3D11Texture2D* t, const D3D11_BOX& box, const void* data, UINT pitch);
  ID3D11Device* device_;
  d3dlite::Ptr<ID3DDeviceContextState> state_;
  SDL_GPUCommandBuffer* commands_ = nullptr;
  SDL_GPURenderPass* pass_ = nullptr;
  d3dlite::Ptr<ID3D11Texture2D> pass_target_;
  using Key = std::tuple<const void*, const void*, const void*, const void*, int, unsigned, int, unsigned>;
  std::map<Key, SDL_GPUGraphicsPipeline*> pipelines_;
  std::vector<d3dlite::Ptr<ID3D11DeviceChild>> kept_;   // (what the pipelines are known by: never another's address)
  std::pair<const void*, uint64_t> pushed_[3]{};
  d3dlite::Ptr<ID3D11VertexShader> full_vs_;
  d3dlite::Ptr<ID3D11PixelShader> black_ps_;
};

struct ID3D11Device final : IUnknown {
  d3dlite::Ptr<ID3D11DeviceContext> context;
  SDL_GPUTexture* nothing = nullptr;       // what an empty place reads: 0
  SDL_GPUSampler *point = nullptr, *smooth = nullptr;
  bool Open();
  void GetImmediateContext(ID3D11DeviceContext** c) { *c = context.Get(); (*c)->AddRef(); }
  void GetImmediateContext1(ID3D11DeviceContext** c) { GetImmediateContext(c); }
  UINT GetCreationFlags() const { return 0; }
  D3D_FEATURE_LEVEL GetFeatureLevel() const { return D3D_FEATURE_LEVEL_11_0; }
  HRESULT CreateDeviceContextState(UINT, const D3D_FEATURE_LEVEL*, UINT, UINT, int, void*, ID3DDeviceContextState** out) { *out = new ID3DDeviceContextState; return S_OK; }
  HRESULT CheckMultisampleQualityLevels(DXGI_FORMAT f, UINT samples, UINT* levels);
  HRESULT CreateTexture2D(const D3D11_TEXTURE2D_DESC* d, const D3D11_SUBRESOURCE_DATA* data, ID3D11Texture2D** out);
  HRESULT CreateBuffer(const D3D11_BUFFER_DESC* d, const D3D11_SUBRESOURCE_DATA* data, ID3D11Buffer** out);
  HRESULT CreateShaderResourceView(ID3D11Texture2D* t, const void*, ID3D11ShaderResourceView** out) { return View(t, out); }
  HRESULT CreateRenderTargetView(ID3D11Texture2D* t, const void*, ID3D11RenderTargetView** out) { return View(t, out); }
  HRESULT CreateUnorderedAccessView(ID3D11Texture2D* t, const void*, ID3D11UnorderedAccessView** out) { return View(t, out); }
  HRESULT CreateVertexShader(const void* code, size_t size, void*, ID3D11VertexShader** out);
  HRESULT CreatePixelShader(const void* code, size_t size, void*, ID3D11PixelShader** out);
  HRESULT CreateComputeShader(const void* code, size_t size, void*, ID3D11ComputeShader** out);
  HRESULT CreateInputLayout(const D3D11_INPUT_ELEMENT_DESC* e, UINT n, const void*, size_t, ID3D11InputLayout** out);
  HRESULT CreateBlendState(const D3D11_BLEND_DESC* d, ID3D11BlendState** out);
  HRESULT CreateRasterizerState(const D3D11_RASTERIZER_DESC*, ID3D11RasterizerState** out) { *out = new ID3D11RasterizerState; return S_OK; }
  HRESULT CreateSamplerState(const D3D11_SAMPLER_DESC* d, ID3D11SamplerState** out);
 private:
  template <class V> HRESULT View(ID3D11Texture2D* t, V** out) {
    if (!t) return E_FAIL;
    *out = new V;
    (*out)->of = t;
    return S_OK;
  }
};

inline HRESULT D3D11CreateDevice(void*, D3D_DRIVER_TYPE, void*, UINT, const D3D_FEATURE_LEVEL*, UINT, UINT, ID3D11Device** d,
                                 D3D_FEATURE_LEVEL*, ID3D11DeviceContext**) { *d = nullptr; return E_FAIL; }   // (the SDL renderer's alone)

namespace d3dlite {
ID3D11Device* DeviceOf(SDL_Renderer* r);   // made once; null: not SDL's gpu renderer with SPIR-V
void Submit();
void Close();                              // before the renderer goes
}  // namespace d3dlite
