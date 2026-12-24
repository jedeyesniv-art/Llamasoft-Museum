// d3dlite.cpp - see d3d11.h.
#include "d3d11.h"
#include "d3dcompiler.h"

#include <bit>
#include <string>

SDL_GPUDevice* d3dlite::gpu = nullptr;
using d3dlite::gpu;

namespace {

ID3D11Device* g_device = nullptr;

alignas(4) constexpr uint8_t kFile[] = {
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wc23-extensions"
#embed "../../../res/tempest/t2kn_shaders_spv.bin"
#pragma clang diagnostic pop
};

const std::vector<d3dlite::Program>& Programs() {
  static const auto all = [] {
    static std::vector<std::vector<uint32_t>> words;   // (SPIR-V is 32-bit words: the file's places need not be)
    std::vector<d3dlite::Program> list;
    uint32_t count;
    std::memcpy(&count, kFile + 4, 4);
    words.reserve(count);
    for (size_t at = 8; count-- && at + 16 <= sizeof kFile;) {
      d3dlite::Program p{};
      uint32_t kind, size;
      std::memcpy(&p.key, kFile + at, 8);
      std::memcpy(&kind, kFile + at + 8, 4);
      std::memcpy(&size, kFile + at + 12, 4);
      at += 16;
      if (at + size > sizeof kFile) break;
      auto& w = words.emplace_back(size / 4);
      std::memcpy(w.data(), kFile + at, size);
      at += size;
      p.kind = kind & 255, p.textures = kind >> 8 & 255, p.uniforms = kind >> 16 & 255, p.storage = kind >> 24;
      p.code = {reinterpret_cast<const uint8_t*>(w.data()), size};
      p.entry = "main";
      for (size_t k = 5; k < w.size() && (w[k] >> 16); k += w[k] >> 16)   // (OpEntryPoint: the name follows two words)
        if ((w[k] & 0xffff) == 15 && k + 3 < w.size()) { p.entry = reinterpret_cast<const char*>(&w[k + 3]); break; }
      list.push_back(p);
    }
    return list;
  }();
  return all;
}

const d3dlite::Program* ProgramAt(const void* code) {
  for (const auto& p : Programs()) if (p.code.data() == code) return &p;
  return nullptr;
}

struct Format { SDL_GPUTextureFormat gpu; unsigned bytes; bool whole; };   // whole: whole numbers, never smoothed
Format Of(DXGI_FORMAT f) {
  switch (f) {
    case DXGI_FORMAT_R8G8B8A8_UNORM: return {SDL_GPU_TEXTUREFORMAT_R8G8B8A8_UNORM, 4, false};
    case DXGI_FORMAT_R16G16B16A16_FLOAT: return {SDL_GPU_TEXTUREFORMAT_R16G16B16A16_FLOAT, 8, false};
    case DXGI_FORMAT_R32_FLOAT: return {SDL_GPU_TEXTUREFORMAT_R16_FLOAT, 2, false};   // (phones needn't smooth 32-bit ones)
    case DXGI_FORMAT_R32_UINT: return {SDL_GPU_TEXTUREFORMAT_R32_UINT, 4, true};
    case DXGI_FORMAT_R32G32_UINT: return {SDL_GPU_TEXTUREFORMAT_R32G32_UINT, 8, true};
    case DXGI_FORMAT_R8_UINT: return {SDL_GPU_TEXTUREFORMAT_R8_UINT, 1, true};
    case DXGI_FORMAT_R8G8_UINT: return {SDL_GPU_TEXTUREFORMAT_R8G8_UINT, 2, true};
    default: return {SDL_GPU_TEXTUREFORMAT_B8G8R8A8_UNORM, 4, false};
  }
}

uint16_t Half(float v) {   // (0 .. 1: the light profiles)
  const uint32_t b = std::bit_cast<uint32_t>(v);
  const int e = int(b >> 23 & 255) - 112;
  if (e <= 0) return uint16_t(e < -10 ? 0 : ((b & 0x7fffff) | 0x800000) >> (14 - e));
  return uint16_t(std::min<uint32_t>(0x7bff, (uint32_t(e) << 10 | (b >> 13 & 0x3ff)) + (b >> 12 & 1)));
}

}  // namespace

HRESULT D3DCompile(const void* source, size_t size, const char*, const D3D_SHADER_MACRO* macros, void*, const char* entry,
                   const char* profile, UINT flags, UINT, ID3DBlob** code, ID3DBlob**) {
  uint64_t h = 14695981039346656037ull;
  const auto add = [&](const char* p, size_t n) {
    for (size_t i = 0; i < n; ++i) if (p[i] != '\r') h = (h ^ uint8_t(p[i])) * 1099511628211ull;
    h *= 1099511628211ull;
  };
  const char* define = macros && macros[0].Name ? macros[0].Name : "";
  const std::string f = std::to_string(flags);
  add(static_cast<const char*>(source), size), add(entry, std::strlen(entry)), add(profile, std::strlen(profile));
  add(define, std::strlen(define)), add(f.data(), f.size());
  for (const auto& p : Programs())
    if (p.key == h) {
      *code = new ID3DBlob;
      (*code)->code = p.code;
      return S_OK;
    }
  SDL_Log("d3dlite: NOT BUILT IN: %s %s %s (tools/tempest/t2kn_shaders.py --spirv)", profile, entry, define);
  return E_FAIL;
}

// ---- what is made ----

ID3D11Buffer::~ID3D11Buffer() {
  if (!d3dlite::gpu) return;
  if (gpu) SDL_ReleaseGPUBuffer(d3dlite::gpu, gpu);
  if (transfer) SDL_ReleaseGPUTransferBuffer(d3dlite::gpu, transfer);
}
ID3D11Texture2D::~ID3D11Texture2D() {
  if (!gpu) return;
  for (SDL_GPUTexture* t : {texture, resolved}) if (t) SDL_ReleaseGPUTexture(gpu, t);
  for (SDL_GPUTransferBuffer* t : {upload, download}) if (t) SDL_ReleaseGPUTransferBuffer(gpu, t);
}
void ID3D11Texture2D::GetDevice(ID3D11Device** out) { *out = g_device; if (g_device) g_device->AddRef(); }
ID3D11VertexShader::~ID3D11VertexShader() { if (gpu && shader) SDL_ReleaseGPUShader(gpu, shader); }
ID3D11PixelShader::~ID3D11PixelShader() { if (gpu && shader) SDL_ReleaseGPUShader(gpu, shader); }
ID3D11ComputeShader::~ID3D11ComputeShader() { if (gpu && pipeline) SDL_ReleaseGPUComputePipeline(gpu, pipeline); }
ID3D11SamplerState::~ID3D11SamplerState() { if (gpu && sampler) SDL_ReleaseGPUSampler(gpu, sampler); }

HRESULT ID3D11Device::CheckMultisampleQualityLevels(DXGI_FORMAT f, UINT samples, UINT* levels) {
  const auto n = samples >= 8 ? SDL_GPU_SAMPLECOUNT_8 : samples >= 4 ? SDL_GPU_SAMPLECOUNT_4 : SDL_GPU_SAMPLECOUNT_2;
  *levels = SDL_GPUTextureSupportsSampleCount(gpu, Of(f).gpu, n) ? 1 : 0;
  return S_OK;
}

HRESULT ID3D11Device::CreateTexture2D(const D3D11_TEXTURE2D_DESC* d, const D3D11_SUBRESOURCE_DATA* data, ID3D11Texture2D** out) {
  if (!gpu) return E_FAIL;
  d3dlite::Ptr<ID3D11Texture2D> t;
  *&t = new ID3D11Texture2D;
  t->desc = *d;
  t->desc.SampleDesc.Count = std::max(1u, d->SampleDesc.Count);
  if (!d->MipLevels) t->desc.MipLevels = unsigned(std::bit_width(std::max(d->Width, d->Height)));
  const Format f = Of(d->Format);
  if (d->Usage == D3D11_USAGE_STAGING) {
    const SDL_GPUTransferBufferCreateInfo b{SDL_GPU_TRANSFERBUFFERUSAGE_DOWNLOAD, d->Width * d->Height * f.bytes, 0};
    if (!(t->download = SDL_CreateGPUTransferBuffer(gpu, &b))) return E_FAIL;
  } else {
    SDL_GPUTextureCreateInfo i{};
    i.type = SDL_GPU_TEXTURETYPE_2D;
    i.format = f.gpu;
    i.width = d->Width, i.height = d->Height, i.layer_count_or_depth = 1, i.num_levels = t->desc.MipLevels;
    i.usage = SDL_GPU_TEXTUREUSAGE_SAMPLER | (d->BindFlags & D3D11_BIND_RENDER_TARGET ? SDL_GPU_TEXTUREUSAGE_COLOR_TARGET : 0) |
              (d->BindFlags & D3D11_BIND_UNORDERED_ACCESS ? SDL_GPU_TEXTUREUSAGE_COMPUTE_STORAGE_SIMULTANEOUS_READ_WRITE : 0);
    if (t->desc.SampleDesc.Count > 1) {
      if (!(t->resolved = SDL_CreateGPUTexture(gpu, &i))) return E_FAIL;
      i.usage = SDL_GPU_TEXTUREUSAGE_COLOR_TARGET;
      i.sample_count = t->desc.SampleDesc.Count >= 4 ? SDL_GPU_SAMPLECOUNT_4 : SDL_GPU_SAMPLECOUNT_2;
    }
    if (!(t->texture = SDL_CreateGPUTexture(gpu, &i))) {
      SDL_Log("d3dlite: texture %ux%u: %s", d->Width, d->Height, SDL_GetError());
      return E_FAIL;
    }
  }
  if (data) {
    if (d->Format == DXGI_FORMAT_R32_FLOAT) {
      std::vector<uint16_t> half(size_t(d->Width) * d->Height);
      for (unsigned y = 0; y < d->Height; ++y) {
        const float* row = reinterpret_cast<const float*>(static_cast<const uint8_t*>(data->pSysMem) + size_t(y) * data->SysMemPitch);
        for (unsigned x = 0; x < d->Width; ++x) half[size_t(y) * d->Width + x] = Half(row[x]);
      }
      context->UpdateSubresource(t.Get(), 0, nullptr, half.data(), d->Width * 2, 0);
    } else {
      context->UpdateSubresource(t.Get(), 0, nullptr, data->pSysMem, data->SysMemPitch, 0);
    }
  }
  *out = t.Get();
  t->AddRef();
  return S_OK;
}

HRESULT ID3D11Device::CreateBuffer(const D3D11_BUFFER_DESC* d, const D3D11_SUBRESOURCE_DATA* data, ID3D11Buffer** out) {
  if (!gpu) return E_FAIL;
  auto* b = new ID3D11Buffer;
  b->desc = *d;
  b->data.resize(d->ByteWidth);
  if (data) std::memcpy(b->data.data(), data->pSysMem, d->ByteWidth);
  if (d->BindFlags & D3D11_BIND_VERTEX_BUFFER) {
    const SDL_GPUBufferCreateInfo i{SDL_GPU_BUFFERUSAGE_VERTEX, d->ByteWidth, 0};
    const SDL_GPUTransferBufferCreateInfo t{SDL_GPU_TRANSFERBUFFERUSAGE_UPLOAD, d->ByteWidth, 0};
    b->gpu = SDL_CreateGPUBuffer(gpu, &i);
    b->transfer = SDL_CreateGPUTransferBuffer(gpu, &t);
    if (!b->gpu || !b->transfer) { b->Release(); return E_FAIL; }
  }
  *out = b;
  return S_OK;
}

static SDL_GPUShader* MakeShader(const d3dlite::Program* p, SDL_GPUShaderStage stage) {
  if (!p) return nullptr;
  SDL_GPUShaderCreateInfo i{};
  i.code = p->code.data(), i.code_size = p->code.size(), i.entrypoint = p->entry, i.format = SDL_GPU_SHADERFORMAT_SPIRV;
  i.stage = stage, i.num_samplers = p->textures, i.num_uniform_buffers = p->uniforms;
  SDL_GPUShader* s = SDL_CreateGPUShader(gpu, &i);
  if (!s) SDL_Log("d3dlite: shader: %s", SDL_GetError());
  return s;
}
HRESULT ID3D11Device::CreateVertexShader(const void* code, size_t, void*, ID3D11VertexShader** out) {
  *out = new ID3D11VertexShader;
  (*out)->program = ProgramAt(code);
  return ((*out)->shader = MakeShader((*out)->program, SDL_GPU_SHADERSTAGE_VERTEX)) ? S_OK : E_FAIL;
}
HRESULT ID3D11Device::CreatePixelShader(const void* code, size_t, void*, ID3D11PixelShader** out) {
  *out = new ID3D11PixelShader;
  (*out)->program = ProgramAt(code);
  return ((*out)->shader = MakeShader((*out)->program, SDL_GPU_SHADERSTAGE_FRAGMENT)) ? S_OK : E_FAIL;
}
HRESULT ID3D11Device::CreateComputeShader(const void* code, size_t, void*, ID3D11ComputeShader** out) {
  *out = new ID3D11ComputeShader;
  const auto* p = (*out)->program = ProgramAt(code);
  if (!p) return E_FAIL;
  SDL_GPUComputePipelineCreateInfo i{};
  i.code = p->code.data(), i.code_size = p->code.size(), i.entrypoint = p->entry, i.format = SDL_GPU_SHADERFORMAT_SPIRV;
  i.num_samplers = p->textures, i.num_readwrite_storage_textures = p->storage, i.num_uniform_buffers = p->uniforms;
  i.threadcount_x = i.threadcount_y = 8, i.threadcount_z = 1;
  if ((*out)->pipeline = SDL_CreateGPUComputePipeline(gpu, &i); !(*out)->pipeline) {
    SDL_Log("d3dlite: compute: %s", SDL_GetError());
    return E_FAIL;
  }
  return S_OK;
}

HRESULT ID3D11Device::CreateInputLayout(const D3D11_INPUT_ELEMENT_DESC* e, UINT n, const void*, size_t, ID3D11InputLayout** out) {
  *out = new ID3D11InputLayout;
  for (UINT k = 0; k < n; ++k) {
    SDL_GPUVertexElementFormat f = SDL_GPU_VERTEXELEMENTFORMAT_FLOAT4;
    switch (e[k].Format) {
      case DXGI_FORMAT_R32_FLOAT: f = SDL_GPU_VERTEXELEMENTFORMAT_FLOAT; break;
      case DXGI_FORMAT_R32G32_FLOAT: f = SDL_GPU_VERTEXELEMENTFORMAT_FLOAT2; break;
      case DXGI_FORMAT_R32G32B32_FLOAT: f = SDL_GPU_VERTEXELEMENTFORMAT_FLOAT3; break;
      case DXGI_FORMAT_R32_UINT: f = SDL_GPU_VERTEXELEMENTFORMAT_UINT; break;
      default: break;
    }
    (*out)->attributes.push_back({k, 0, f, e[k].AlignedByteOffset});   // (the shaders' inputs: numbered in their order)
    (*out)->instanced |= e[k].InputSlotClass == D3D11_INPUT_PER_INSTANCE_DATA;
  }
  return S_OK;
}

HRESULT ID3D11Device::CreateBlendState(const D3D11_BLEND_DESC* d, ID3D11BlendState** out) {
  const auto& r = d->RenderTarget[0];
  const auto factor = [](D3D11_BLEND b) { return b == D3D11_BLEND_INV_SRC_ALPHA ? SDL_GPU_BLENDFACTOR_ONE_MINUS_SRC_ALPHA : SDL_GPU_BLENDFACTOR_ONE; };
  *out = new ID3D11BlendState;
  auto& b = (*out)->blend;
  b.enable_blend = r.BlendEnable;
  b.src_color_blendfactor = factor(r.SrcBlend), b.dst_color_blendfactor = factor(r.DestBlend);
  b.src_alpha_blendfactor = factor(r.SrcBlendAlpha), b.dst_alpha_blendfactor = factor(r.DestBlendAlpha);
  b.color_blend_op = b.alpha_blend_op = SDL_GPU_BLENDOP_ADD;
  return S_OK;
}

HRESULT ID3D11Device::CreateSamplerState(const D3D11_SAMPLER_DESC* d, ID3D11SamplerState** out) {
  SDL_GPUSamplerCreateInfo i{};
  i.min_filter = i.mag_filter = d->Filter == D3D11_FILTER_MIN_MAG_MIP_POINT ? SDL_GPU_FILTER_NEAREST : SDL_GPU_FILTER_LINEAR;
  i.mipmap_mode = d->Filter == D3D11_FILTER_MIN_MAG_MIP_LINEAR ? SDL_GPU_SAMPLERMIPMAPMODE_LINEAR : SDL_GPU_SAMPLERMIPMAPMODE_NEAREST;
  i.address_mode_u = i.address_mode_v = i.address_mode_w = SDL_GPU_SAMPLERADDRESSMODE_CLAMP_TO_EDGE;
  i.max_lod = std::min(d->MaxLOD, 1000.f);
  *out = new ID3D11SamplerState;
  return ((*out)->sampler = SDL_CreateGPUSampler(gpu, &i)) ? S_OK : E_FAIL;
}

bool ID3D11Device::Open() {
  context.Reset();
  *&context = new ID3D11DeviceContext(this);
  SDL_GPUSamplerCreateInfo i{};
  i.address_mode_u = i.address_mode_v = i.address_mode_w = SDL_GPU_SAMPLERADDRESSMODE_CLAMP_TO_EDGE;
  point = SDL_CreateGPUSampler(gpu, &i);
  i.min_filter = i.mag_filter = SDL_GPU_FILTER_LINEAR;
  smooth = SDL_CreateGPUSampler(gpu, &i);
  D3D11_TEXTURE2D_DESC d{};
  d.Width = d.Height = 4, d.MipLevels = d.ArraySize = d.SampleDesc.Count = 1, d.Format = DXGI_FORMAT_B8G8R8A8_UNORM;
  const uint32_t none[16]{};
  const D3D11_SUBRESOURCE_DATA data{none, 16, 0};
  ID3D11Texture2D* t = nullptr;   // (kept as long as the device)
  if (FAILED(CreateTexture2D(&d, &data, &t))) return false;
  nothing = t->texture;
  return point && smooth;
}

// ---- the work ----

ID3D11DeviceContext::ID3D11DeviceContext(ID3D11Device* d) : device_(d) { *&state_ = new ID3DDeviceContextState; }

void ID3D11DeviceContext::SwapDeviceContextState(ID3DDeviceContextState* next, ID3DDeviceContextState** previous) {
  if (previous) { *previous = state_.Get(); state_->AddRef(); }
  if (next) state_ = next;
}

SDL_GPUCommandBuffer* ID3D11DeviceContext::Commands() {
  if (!commands_ && gpu) {
    commands_ = SDL_AcquireGPUCommandBuffer(gpu);
    for (auto& p : pushed_) p = {};
    if (!commands_) SDL_Log("d3dlite: commands: %s", SDL_GetError());
  }
  return commands_;
}

void ID3D11DeviceContext::EndPass() {
  if (pass_) SDL_EndGPURenderPass(pass_);
  pass_ = nullptr;
  pass_target_.Reset();
}

void ID3D11DeviceContext::Submit(bool wait) {
  EndPass();
  SDL_GPUCommandBuffer* c = std::exchange(commands_, nullptr);
  if (!gpu) return;
  if (!wait) {
    if (c) SDL_SubmitGPUCommandBuffer(c);
    return;
  }
  if (!c) return;
  if (SDL_GPUFence* f = SDL_SubmitGPUCommandBufferAndAcquireFence(c)) {
    SDL_WaitForGPUFences(gpu, true, &f, 1);
    SDL_ReleaseGPUFence(gpu, f);
  }
}

// The pass that draws into v: the one open, if it does; clear: a new one, wiped first.
bool ID3D11DeviceContext::Begin(ID3D11RenderTargetView* v, const float* clear) {
  ID3D11Texture2D* t = v ? v->of.Get() : nullptr;
  if (!t || !t->texture) return false;
  if (pass_ && pass_target_.Get() == t && !clear) return true;
  EndPass();
  if (!Commands()) return false;
  SDL_GPUColorTargetInfo i{};
  i.texture = t->texture;
  i.load_op = clear ? SDL_GPU_LOADOP_CLEAR : SDL_GPU_LOADOP_LOAD;
  if (clear) i.clear_color = {clear[0], clear[1], clear[2], clear[3]};
  i.store_op = t->resolved ? SDL_GPU_STOREOP_RESOLVE : SDL_GPU_STOREOP_STORE;
  i.resolve_texture = t->resolved;
  pass_ = SDL_BeginGPURenderPass(commands_, &i, 1, nullptr);
  if (pass_) pass_target_ = t;
  return pass_ != nullptr;
}

SDL_GPUGraphicsPipeline* ID3D11DeviceContext::Pipeline() {
  auto& s = at();
  const D3D11_TEXTURE2D_DESC& d = s.target->of->desc;
  const Key key{s.vs.Get(), s.ps.Get(), s.layout.Get(), s.blend.Get(), int(s.topology), s.layout ? s.stride : 0, int(Of(d.Format).gpu), d.SampleDesc.Count};
  if (const auto f = pipelines_.find(key); f != pipelines_.end()) return f->second;
  SDL_GPUGraphicsPipelineCreateInfo i{};
  i.vertex_shader = s.vs->shader, i.fragment_shader = s.ps->shader;
  SDL_GPUVertexBufferDescription b{0, s.stride, SDL_GPU_VERTEXINPUTRATE_VERTEX, 0};
  if (s.layout) {
    if (s.layout->instanced) b.input_rate = SDL_GPU_VERTEXINPUTRATE_INSTANCE;
    i.vertex_input_state = {&b, 1, s.layout->attributes.data(), Uint32(s.layout->attributes.size())};
  }
  i.primitive_type = s.topology == D3D11_PRIMITIVE_TOPOLOGY_TRIANGLESTRIP ? SDL_GPU_PRIMITIVETYPE_TRIANGLESTRIP : SDL_GPU_PRIMITIVETYPE_TRIANGLELIST;
  i.rasterizer_state.enable_depth_clip = true;
  i.multisample_state.sample_count = d.SampleDesc.Count >= 4 ? SDL_GPU_SAMPLECOUNT_4 : d.SampleDesc.Count == 2 ? SDL_GPU_SAMPLECOUNT_2 : SDL_GPU_SAMPLECOUNT_1;
  SDL_GPUColorTargetDescription t{};
  t.format = Of(d.Format).gpu;
  if (s.blend) t.blend_state = s.blend->blend;
  i.target_info.color_target_descriptions = &t, i.target_info.num_color_targets = 1;
  SDL_GPUGraphicsPipeline* p = SDL_CreateGPUGraphicsPipeline(gpu, &i);
  if (!p) SDL_Log("d3dlite: pipeline: %s", SDL_GetError());
  for (ID3D11DeviceChild* c : {static_cast<ID3D11DeviceChild*>(s.vs.Get()), static_cast<ID3D11DeviceChild*>(s.ps.Get()),
                               static_cast<ID3D11DeviceChild*>(s.layout.Get()), static_cast<ID3D11DeviceChild*>(s.blend.Get())})
    if (c) kept_.emplace_back(c);
  return pipelines_[key] = p;
}

void ID3D11DeviceContext::DrawInstanced(UINT count, UINT instances, UINT first, UINT first_instance) {
  auto& s = at();
  if (!gpu || !count || !instances || !s.target || !s.vs || !s.ps || s.viewport.Width <= 0 || s.viewport.Height <= 0) return;
  SDL_GPUGraphicsPipeline* p = Pipeline();
  if (!p || !Begin(s.target.Get(), nullptr)) return;
  SDL_BindGPUGraphicsPipeline(pass_, p);
  const SDL_GPUViewport v{s.viewport.TopLeftX, s.viewport.TopLeftY, s.viewport.Width, s.viewport.Height, 0, 1};
  SDL_SetGPUViewport(pass_, &v);
  if (s.layout && s.vertices) {
    const SDL_GPUBufferBinding b{s.vertices->gpu, s.offset};
    SDL_BindGPUVertexBuffers(pass_, 0, &b, 1);
  }
  if (const unsigned n = std::min(8u, s.ps->program->textures)) {
    SDL_GPUTextureSamplerBinding b[8]{};
    for (unsigned k = 0; k < n; ++k) {
      ID3D11Texture2D* t = s.ps_read[k] ? s.ps_read[k]->of.Get() : nullptr;
      const auto& mine = s.samplers[k] ? s.samplers[k] : s.samplers[0];
      b[k].texture = t ? t->read() : device_->nothing;
      b[k].sampler = !t || Of(t->desc.Format).whole ? device_->point : mine ? mine->sampler : device_->smooth;
    }
    SDL_BindGPUFragmentSamplers(pass_, 0, b, n);
  }
  const auto push = [&](int stage, const ShaderBase* shader, ID3D11Buffer* b) {
    if (!shader->program->uniforms || !b || pushed_[stage] == std::pair<const void*, uint64_t>{b, b->version}) return;
    pushed_[stage] = {b, b->version};
    if (stage) SDL_PushGPUFragmentUniformData(commands_, 0, b->data.data(), Uint32(b->data.size()));
    else SDL_PushGPUVertexUniformData(commands_, 0, b->data.data(), Uint32(b->data.size()));
  };
  push(0, s.vs.Get(), s.vs_block.Get());
  push(1, s.ps.Get(), s.ps_block.Get());
  SDL_DrawGPUPrimitives(pass_, count, instances, first, first_instance);
}

void ID3D11DeviceContext::Dispatch(UINT x, UINT y, UINT z) {
  auto& s = at();
  EndPass();
  if (!s.cs || !s.cs->pipeline || !s.cs_write || !Commands()) return;
  SDL_GPUStorageTextureReadWriteBinding w{};
  w.texture = s.cs_write->of->texture;
  SDL_GPUComputePass* c = SDL_BeginGPUComputePass(commands_, &w, 1, nullptr, 0);
  if (!c) return;
  SDL_BindGPUComputePipeline(c, s.cs->pipeline);
  if (const unsigned n = std::min(8u, s.cs->program->textures)) {
    SDL_GPUTextureSamplerBinding b[8]{};
    for (unsigned k = 0; k < n; ++k) b[k] = {s.cs_read[k] ? s.cs_read[k]->of->read() : device_->nothing, device_->point};
    SDL_BindGPUComputeSamplers(c, 0, b, n);
  }
  if (s.cs_block) SDL_PushGPUComputeUniformData(commands_, 0, s.cs_block->data.data(), Uint32(s.cs_block->data.size()));
  SDL_DispatchGPUCompute(c, x, y, z);
  SDL_EndGPUComputePass(c);
}

void ID3D11DeviceContext::ClearRenderTargetView(ID3D11RenderTargetView* v, const float colour[4]) { Begin(v, colour); }

void ID3D11DeviceContext::ClearView(ID3D11RenderTargetView* v, const float colour[4], const D3D11_RECT* rects, UINT n) {
  const auto& d = v->of->desc;
  if (d.SampleDesc.Count > 1) {   // (drawn anew each time, and only there: all of it wiped is as good, and free)
    Begin(v, colour);
    return;
  }
  if (!black_ps_) {
    static constexpr char vs[] = "float4 main(uint id:SV_VertexID):SV_Position{return float4(id==1?3:-1,id==2?-3:1,0,1);}";
    static constexpr char ps[] = "float4 main(float4 p:SV_Position):SV_Target{return 0;}";
    d3dlite::Ptr<ID3DBlob> a, b;
    if (FAILED(D3DCompile(vs, sizeof vs - 1, nullptr, nullptr, nullptr, "main", "vs_5_0", 0, 0, &a, nullptr)) ||
        FAILED(D3DCompile(ps, sizeof ps - 1, nullptr, nullptr, nullptr, "main", "ps_5_0", 0, 0, &b, nullptr)) ||
        FAILED(device_->CreateVertexShader(a->GetBufferPointer(), 0, nullptr, &full_vs_)) ||
        FAILED(device_->CreatePixelShader(b->GetBufferPointer(), 0, nullptr, &black_ps_))) return;
  }
  const auto mine = state_;
  *&state_ = new ID3DDeviceContextState;
  at().target = v, at().vs = full_vs_, at().ps = black_ps_;
  for (UINT k = 0; k < n; ++k) {
    const LONG l = std::max<LONG>(0, rects[k].left), t = std::max<LONG>(0, rects[k].top);
    const LONG r = std::min<LONG>(LONG(d.Width), rects[k].right), b = std::min<LONG>(LONG(d.Height), rects[k].bottom);
    if (r <= l || b <= t) continue;
    at().viewport = {float(l), float(t), float(r - l), float(b - t), 0, 1};
    Draw(3, 0);
  }
  state_ = mine;
}

void ID3D11DeviceContext::UploadTexture(ID3D11Texture2D* t, const D3D11_BOX& box, const void* data, UINT pitch) {
  const unsigned bytes = Of(t->desc.Format).bytes, w = box.right - box.left, h = box.bottom - box.top;
  if (!gpu || !w || !h) return;
  if (!t->upload) {
    const SDL_GPUTransferBufferCreateInfo i{SDL_GPU_TRANSFERBUFFERUSAGE_UPLOAD, t->desc.Width * t->desc.Height * bytes, 0};
    if (!(t->upload = SDL_CreateGPUTransferBuffer(gpu, &i))) return;
  }
  auto* to = static_cast<uint8_t*>(SDL_MapGPUTransferBuffer(gpu, t->upload, true));
  if (!to) return;
  for (unsigned y = 0; y < h; ++y) std::memcpy(to + size_t(y) * w * bytes, static_cast<const uint8_t*>(data) + size_t(y) * pitch, size_t(w) * bytes);
  SDL_UnmapGPUTransferBuffer(gpu, t->upload);
  EndPass();
  if (!Commands()) return;
  SDL_GPUCopyPass* c = SDL_BeginGPUCopyPass(commands_);
  const SDL_GPUTextureTransferInfo from{t->upload, 0, w, h};
  SDL_GPUTextureRegion where{};
  where.texture = t->texture, where.x = box.left, where.y = box.top, where.w = w, where.h = h, where.d = 1;
  SDL_UploadToGPUTexture(c, &from, &where, false);
  SDL_EndGPUCopyPass(c);
}

void ID3D11DeviceContext::UpdateSubresource(ID3D11Resource* r, UINT, const D3D11_BOX* box, const void* data, UINT pitch, UINT) {
  if (auto* b = dynamic_cast<ID3D11Buffer*>(r)) {
    std::memcpy(b->data.data(), data, b->data.size());
    ++b->version;
  } else if (auto* t = dynamic_cast<ID3D11Texture2D*>(r)) {
    UploadTexture(t, box ? *box : D3D11_BOX{0, 0, 0, t->desc.Width, t->desc.Height, 1}, data, pitch);
  }
}

void ID3D11DeviceContext::CopyResource(ID3D11Texture2D* to, ID3D11Texture2D* from) {
  if (!to->download) return CopySubresourceRegion(to, 0, 0, 0, 0, from, 0, nullptr);
  EndPass();
  if (!Commands()) return;
  SDL_GPUCopyPass* c = SDL_BeginGPUCopyPass(commands_);
  SDL_GPUTextureRegion where{};
  where.texture = from->read(), where.w = from->desc.Width, where.h = from->desc.Height, where.d = 1;
  const SDL_GPUTextureTransferInfo info{to->download, 0, from->desc.Width, from->desc.Height};
  SDL_DownloadFromGPUTexture(c, &where, &info);
  SDL_EndGPUCopyPass(c);
}

void ID3D11DeviceContext::CopySubresourceRegion(ID3D11Texture2D* to, UINT, UINT x, UINT y, UINT, ID3D11Texture2D* from, UINT, const D3D11_BOX* box) {
  const D3D11_BOX b = box ? *box : D3D11_BOX{0, 0, 0, from->desc.Width, from->desc.Height, 1};
  const unsigned w = std::min(b.right - b.left, to->desc.Width - x), h = std::min(b.bottom - b.top, to->desc.Height - y);
  EndPass();
  if (!w || !h || !Commands()) return;
  SDL_GPUCopyPass* c = SDL_BeginGPUCopyPass(commands_);
  SDL_GPUTextureLocation source{}, dest{};
  source.texture = from->read(), source.x = b.left, source.y = b.top;
  dest.texture = to->texture, dest.x = x, dest.y = y;
  SDL_CopyGPUTextureToTexture(c, &source, &dest, w, h, 1, false);
  SDL_EndGPUCopyPass(c);
}

void ID3D11DeviceContext::GenerateMips(ID3D11ShaderResourceView* v) {
  EndPass();
  if (Commands()) SDL_GenerateMipmapsForGPUTexture(commands_, v->of->texture);
}

HRESULT ID3D11DeviceContext::Map(ID3D11Resource* r, UINT, D3D11_MAP how, UINT, D3D11_MAPPED_SUBRESOURCE* out) {
  if (auto* b = dynamic_cast<ID3D11Buffer*>(r)) {
    *out = {b->data.data(), UINT(b->data.size()), 0};
    return S_OK;
  }
  auto* t = dynamic_cast<ID3D11Texture2D*>(r);
  if (!t || !gpu) return E_FAIL;
  const UINT pitch = t->desc.Width * Of(t->desc.Format).bytes;
  if (how == D3D11_MAP_READ) {
    if (!t->download) return E_FAIL;
    Submit(true);
    *out = {SDL_MapGPUTransferBuffer(gpu, t->download, false), pitch, 0};
    return out->pData ? S_OK : E_FAIL;
  }
  t->data.resize(size_t(pitch) * t->desc.Height);
  *out = {t->data.data(), pitch, 0};
  return S_OK;
}

void ID3D11DeviceContext::Unmap(ID3D11Resource* r, UINT) {
  if (!gpu) return;
  if (auto* t = dynamic_cast<ID3D11Texture2D*>(r)) {
    if (t->download) SDL_UnmapGPUTransferBuffer(gpu, t->download);
    else UploadTexture(t, {0, 0, 0, t->desc.Width, t->desc.Height, 1}, t->data.data(), t->desc.Width * Of(t->desc.Format).bytes);
    return;
  }
  auto* b = dynamic_cast<ID3D11Buffer*>(r);
  ++b->version;
  if (!b->gpu) return;
  void* to = SDL_MapGPUTransferBuffer(gpu, b->transfer, true);
  if (!to) return;
  std::memcpy(to, b->data.data(), b->data.size());
  SDL_UnmapGPUTransferBuffer(gpu, b->transfer);
  EndPass();
  if (!Commands()) return;
  SDL_GPUCopyPass* c = SDL_BeginGPUCopyPass(commands_);
  const SDL_GPUTransferBufferLocation from{b->transfer, 0};
  const SDL_GPUBufferRegion where{b->gpu, 0, Uint32(b->data.size())};
  SDL_UploadToGPUBuffer(c, &from, &where, true);
  SDL_EndGPUCopyPass(c);
}

namespace d3dlite {

ID3D11Device* DeviceOf(SDL_Renderer* r) {
  if (g_device) return g_device;
  gpu = static_cast<SDL_GPUDevice*>(SDL_GetPointerProperty(SDL_GetRendererProperties(r), SDL_PROP_RENDERER_GPU_DEVICE_POINTER, nullptr));
  if (!gpu || !(SDL_GetGPUShaderFormats(gpu) & SDL_GPU_SHADERFORMAT_SPIRV)) { gpu = nullptr; return nullptr; }
  auto* d = new ID3D11Device;
  if (!d->Open()) { gpu = nullptr; return nullptr; }
  SDL_Log("d3dlite: %s, %zu shaders", SDL_GetGPUDeviceDriver(gpu), Programs().size());
  return g_device = d;
}

void Submit() { if (g_device && gpu) g_device->context->Submit(false); }

void Close() {
  if (!gpu) return;
  Submit();
  SDL_WaitForGPUIdle(gpu);
  gpu = nullptr;
}

}  // namespace d3dlite
