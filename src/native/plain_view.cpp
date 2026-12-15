// plain_view.cpp - see plain_view.h.
#include "plain_view.h"

#include "atarilite.h"
#include "c64lite.h"
#include "vic20lite.h"
#include "zxlite.h"

namespace plain20view {
void Install() {}
void Reset() {}
void Snapshot(std::vector<uint8_t>& out) { out.clear(); }
void Restore(const std::vector<uint8_t>&) {}
void Reconcile(const std::vector<uint8_t>&) {}
void SetShipFrom(const std::vector<uint8_t>*, double) {}
void Render(lr::Frame& out, double) { vic20lite::RenderScreen(out, nullptr); }
}  // namespace plain20view

namespace plaina8view {
void Install() {}
void Reset() {}
void Snapshot(std::vector<uint8_t>& out) { out.clear(); }
void Restore(const std::vector<uint8_t>&) {}
void Reconcile(const std::vector<uint8_t>&) {}
void SetShipFrom(const std::vector<uint8_t>*, double) {}
void Render(lr::Frame& out, double) { atarilite::RenderScreen(out, nullptr); }
}  // namespace plaina8view

namespace plainzxview {
void Install() {}
void Reset() {}
void Snapshot(std::vector<uint8_t>& out) { out.clear(); }
void Restore(const std::vector<uint8_t>&) {}
void Reconcile(const std::vector<uint8_t>&) {}
void SetShipFrom(const std::vector<uint8_t>*, double) {}
void Render(lr::Frame& out, double) { out = zxlite::LastFrame(); }
}  // namespace plainzxview

namespace plain64view {
void Install() {}
void Reset() {}
void Snapshot(std::vector<uint8_t>& out) { out.clear(); }
void Restore(const std::vector<uint8_t>&) {}
void Reconcile(const std::vector<uint8_t>&) {}
void SetShipFrom(const std::vector<uint8_t>*, double) {}
void Render(lr::Frame& out, double) { c64lite::RenderScreen(out, nullptr); }
}  // namespace plain64view
