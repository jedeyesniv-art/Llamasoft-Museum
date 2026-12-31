// sansfont.h - the collection's clean sans (owner 2026-12-19: the launcher's new look - Inter throughout, as the
// museum's signs): text drawn with SDL's 2D renderer from the font built into the program (sansfont_data.cpp, made by
// tools/sans_font.py; stb_truetype reads it). UTF-8 in. Part of the shared kit; pixfont stays for the older looks.
#pragma once
#include <SDL3/SDL.h>

#include <string>
#include <vector>

namespace sans {

struct Col { float r, g, b; };
enum Weight { Regular, Medium, SemiBold, Bold };

// size = the font's size in pixels (its em: a line box). Text's y is the TOP of that box; the baseline sits about
// 0.78 of the size below it (Baseline). align: < 0 left edge at x, 0 centred on x, > 0 right edge at x.
float Width(const std::string& s, float size, Weight w = Regular);
float Baseline(float size);
void Text(SDL_Renderer* ren, const std::string& s, float x, float y, float size, Col c, float a = 1.f, int align = -1,
          Weight w = Regular);
// s cut into lines no wider than `width` (at spaces; an over-long word stays whole).
std::vector<std::string> Wrap(const std::string& s, float size, float width, Weight w = Regular);
// s if it fits in width, else cut with an ellipsis.
std::string Fit(const std::string& s, float size, float width, Weight w = Regular);
// Text no wider than `width`: what doesn't fit shows cut (Fit) for a moment, then rolls by, round and round, so that all
// of it can be read. From its start again whenever it comes back to the screen. Returns the width it takes.
float Roll(SDL_Renderer* ren, const std::string& s, float x, float y, float size, float width, Col c, float a = 1.f,
           Weight w = Regular);

// A filled box with round ends (radius = half its height: a pill; a square box of that height = a disc).
void Pill(SDL_Renderer* ren, float x, float y, float w, float h, Col c, float a = 1.f);

// Text with pad buttons in it: "{A}  Start" - each {TOKEN} (pads::Say's names: A B X Y LB RB LT RT LS RS START BACK)
// drawn as a pill in `ink` with its name in `paper`, the pad in use deciding the name (SetSay); the rest as Text.
// The pixel font's special characters (pixfont.h: \x01 .. \x06) are drawn as their nearest in this font.
// Returns the width drawn. RichWidth: the same, measured.
float Rich(SDL_Renderer* ren, const std::string& s, float x, float y, float size, Col ink, Col paper, float a = 1.f,
           int align = -1, Weight w = Medium);
float RichWidth(const std::string& s, float size, Weight w = Medium);

// Text written in capitals for the pixel font ("ATTACK OF THE MUTANT CAMELS", "ATARI 8-BIT") as written words: each
// word capitalised, small words (of, the ...) not, known abbreviations and names with digits kept. Text that already
// has small letters is returned as it is.
std::string Titled(const std::string& s);

// The pads' names for Rich's tokens: pads::Say (src/pads.h) in a program that has it; without, an Xbox pad's.
void SetSay(std::string (*say)(const std::string&));

// Frees the glyph textures (made per renderer as used). Call before destroying the renderer.
void Shutdown();

}  // namespace sans
