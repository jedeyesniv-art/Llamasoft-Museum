#pragma once
// The programs made in advance, found by the sum of their source (tools/tempest/t2kn_shaders.py key()); nothing is
// compiled here. (Windows: app/shader_compiler.h.)
#include "d3d11.h"

struct D3D_SHADER_MACRO { const char *Name, *Definition; };
enum : unsigned { D3DCOMPILE_OPTIMIZATION_LEVEL3 = 1u << 15 };
HRESULT D3DCompile(const void* source, size_t size, const char* name, const D3D_SHADER_MACRO* macros, void* include, const char* entry,
                   const char* profile, UINT flags, UINT, ID3DBlob** code, ID3DBlob** errors);
namespace t2k_shaders { inline void Prepare(ID3D11Device*) {} }
