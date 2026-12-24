#pragma once
// (collection) The game's renderer and SDL's share one graphics device and each other's pictures: how, on each system.
// Windows: SDL's direct3d11 renderer. Elsewhere: SDL's gpu renderer (src/tempest/d3dlite). T2KN_GPU: there is such a
// renderer in this build (Enhanced / Remaster graphics and the CRT looks).
#if defined(_WIN32) || defined(T2KN_D3DLITE)
#define T2KN_GPU 1
#include <SDL3/SDL.h>
#ifndef NOMINMAX
#define NOMINMAX
#endif
#include <d3d11.h>

namespace shared_texture {
#ifdef _WIN32
inline ID3D11Device* device(SDL_Renderer* r){
    return static_cast<ID3D11Device*>(SDL_GetPointerProperty(SDL_GetRendererProperties(r),SDL_PROP_RENDERER_D3D11_DEVICE_POINTER,nullptr));
}
// An SDL texture showing t (props: the rest of it).
inline SDL_Texture* show(SDL_Renderer* r,SDL_PropertiesID props,ID3D11Texture2D* t){
    return SDL_SetPointerProperty(props,SDL_PROP_TEXTURE_CREATE_D3D11_TEXTURE_POINTER,t)?SDL_CreateTextureWithProperties(r,props):nullptr;
}
inline ID3D11Texture2D* of(SDL_Texture* t){
    return static_cast<ID3D11Texture2D*>(SDL_GetPointerProperty(SDL_GetTextureProperties(t),SDL_PROP_TEXTURE_D3D11_TEXTURE_POINTER,nullptr));
}
inline bool update(SDL_Texture* t,const void* pixels,int pitch){return SDL_UpdateTexture(t,nullptr,pixels,pitch);}
inline void submit(){}
inline void close(){}
#else
inline constexpr const char* kOurs="lm.d3dlite.texture";
inline ID3D11Device* device(SDL_Renderer* r){return d3dlite::DeviceOf(r);}
inline bool keep(SDL_Texture* view,ID3D11Texture2D* t){   // (t lives as long as the SDL texture)
    t->AddRef();
    return SDL_SetPointerPropertyWithCleanup(SDL_GetTextureProperties(view),kOurs,t,
        [](void*,void* p){static_cast<ID3D11Texture2D*>(p)->Release();},nullptr);
}
inline SDL_Texture* show(SDL_Renderer* r,SDL_PropertiesID props,ID3D11Texture2D* t){
    SDL_SetPointerProperty(props,SDL_PROP_TEXTURE_CREATE_GPU_TEXTURE_POINTER,t->read());
    SDL_Texture* view=SDL_CreateTextureWithProperties(r,props);
    if(view)keep(view,t);
    return view;
}
inline ID3D11Texture2D* of(SDL_Texture* t){return static_cast<ID3D11Texture2D*>(SDL_GetPointerProperty(SDL_GetTextureProperties(t),kOurs,nullptr));}
// SDL's own copy goes up only with its picture, after ours is drawn: the CRT reads one of ours.
inline bool update(SDL_Texture* t,const void* pixels,int pitch){
    if(!SDL_UpdateTexture(t,nullptr,pixels,pitch))return false;
    ID3D11Device* d=device(SDL_GetRendererFromTexture(t));
    if(!d)return true;
    if(!of(t)){
        D3D11_TEXTURE2D_DESC want{};want.Width=unsigned(t->w);want.Height=unsigned(t->h);want.MipLevels=want.ArraySize=want.SampleDesc.Count=1;
        want.Format=DXGI_FORMAT_B8G8R8A8_UNORM;want.BindFlags=D3D11_BIND_SHADER_RESOURCE;
        Microsoft::WRL::ComPtr<ID3D11Texture2D> ours;
        if(FAILED(d->CreateTexture2D(&want,nullptr,&ours)))return true;
        keep(t,ours.Get());
    }
    d->context->UpdateSubresource(of(t),0,nullptr,pixels,unsigned(pitch),0);
    return true;
}
inline void submit(){d3dlite::Submit();}
inline void close(){d3dlite::Close();}
#endif
}
#endif
