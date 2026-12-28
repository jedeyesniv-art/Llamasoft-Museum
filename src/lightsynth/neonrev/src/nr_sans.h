// nr_sans.h - the collection's clean sans (src/sansfont.h's Inter) for Neon Rev's settings menu: menu_look.h's painter
// as a list of textured triangles (screen pixels, Direct3D 9's pre-transformed vertices) that the d3d9 proxy draws over
// the game's frame before it is presented. The letters are rasterised once each into one white picture with alpha
// (Atlas), at the size they are drawn. BeginFrame empties the list; Vertices() is what to draw (a triangle list),
// alpha-blended, the picture's texel times the vertex's colour.
#pragma once

#include <cstdint>
#include <string>
#include <vector>

#include "../../../menu_look.h"

namespace nr_sans {

struct Vertex { float x, y, z, rhw; uint32_t colour; float u, v; };   // D3DFVF_XYZRHW | D3DFVF_DIFFUSE | D3DFVF_TEX1

constexpr int kAtlas = 1024;   // the picture's sides

void BeginFrame();
const std::vector<Vertex>& Vertices();
// The picture's alpha (kAtlas x kAtlas); its generation changes whenever a letter was added.
const std::vector<uint8_t>& Atlas();
unsigned Generation();

struct Painter {   // (menu_look.h)
  float Width(const std::string& s, float size, menulook::Weight w);
  void Text(const std::string& s, float x, float y, float size, menulook::Col c, float a, int align, menulook::Weight w);
  void Rect(float x, float y, float w, float h, menulook::Col c, float a);
};

}  // namespace nr_sans
