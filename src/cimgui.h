// Stands in for cimgui's cimgui.h, which cimguizmo.h includes, so cimguizmo
// compiles against Dear ImGui alone: odin-imgui's C API comes from
// dear_bindings, not cimgui. It provides the only names cimguizmo takes from
// that header. ImVec2_c has the layout of ImVec2 (and odin-imgui's Vec2).
#pragma once

#include "imgui.h"

#define CIMGUI_API extern "C"

struct ImVec2_c {
	float x, y;
};
static_assert(sizeof(ImVec2_c) == sizeof(ImVec2), "ImVec2 has a custom layout");
