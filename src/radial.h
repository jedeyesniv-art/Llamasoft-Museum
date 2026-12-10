// radial.h - a radial picker over a paused game (owner 2026-12-10, Batalyx's sub-games): the choices named around a
// ring about a quarter of the screen's height across, in the upper right of the middle; the left stick points at one.
// Drawn with the collection's glowing pixel font (pixfont).
#pragma once
#include <SDL3/SDL.h>

#include <string>
#include <vector>

#include "pixfont.h"

namespace radial {

// The choice the stick (x, y: -1..1, y down) points at among n placed clockwise from the top; pushed less than half
// way: `keep` (the last one).
int Pick(float x, float y, int n, int keep);
// The ring over the picture: names[i] at slot i (clockwise from the top), `hi` the one pointed at, `current` the
// one in play (-1: none); `hint` a line under the ring.
void Draw(SDL_Renderer* ren, int out_w, int out_h, const std::vector<std::string>& names, int hi, int current,
          pixfont::Col accent, const std::string& hint);
// The picture behind it pixel-crunched: XRGB pixels (w x h) averaged in blocks of `block` x `block`, dimmed - into
// out (the same size: blocky).
void Crunch(const uint32_t* px, int w, int h, int block, float dim, std::vector<uint32_t>& out);

}  // namespace radial
