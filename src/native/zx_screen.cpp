// zx_screen.cpp - the cell view's Spectrum screen (cellview::kZxScreen): zxlite's 32 x 24 cells.
#include "cell_view.h"
#include "zxlite.h"

namespace cellview {
const Screen kZxScreen{[] { return 32; }, [] { return 24; }, zxlite::CellShows, zxlite::CellInk, zxlite::RenderScreen,
                       zxlite::DrawGlyph, [](void (*fn)(double), uint16_t) { zxlite::SetObserver(fn); },
                       zxlite::Refine, zxlite::DrawGlyphFine};
}  // namespace cellview
