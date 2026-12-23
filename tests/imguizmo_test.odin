package imguizmo_test

import "core:math"
import "core:math/linalg"
import "core:strings"
import "core:testing"

import imguizmo ".."
import im "../../odin-imgui"

HEADER :: #load("../external/cimguizmo/cimguizmo.h", string)
SIZE :: im.Vec2{800, 800}

// Every bound name links, and the header declares no function beyond them.
@(test)
whole_c_api_is_bound :: proc(t: ^testing.T) {
	procs := []rawptr {
		rawptr(imguizmo.SetDrawlist), rawptr(imguizmo.BeginFrame), rawptr(imguizmo.SetImGuiContext),
		rawptr(imguizmo.IsOver_Nil), rawptr(imguizmo.IsOver_OPERATION), rawptr(imguizmo.IsOver_FloatPtr),
		rawptr(imguizmo.IsUsing), rawptr(imguizmo.IsUsingViewManipulate), rawptr(imguizmo.IsViewManipulateHovered),
		rawptr(imguizmo.IsUsingAny), rawptr(imguizmo.Enable), rawptr(imguizmo.DecomposeMatrixToComponents),
		rawptr(imguizmo.RecomposeMatrixFromComponents), rawptr(imguizmo.SetRect), rawptr(imguizmo.SetOrthographic),
		rawptr(imguizmo.DrawAxes), rawptr(imguizmo.DrawCubes), rawptr(imguizmo.DrawGrid),
		rawptr(imguizmo.DrawGridCustom), rawptr(imguizmo.DrawGridCustomColor), rawptr(imguizmo.Manipulate),
		rawptr(imguizmo.ViewManipulate_Float), rawptr(imguizmo.ViewManipulate_FloatPtr),
		rawptr(imguizmo.SetAlternativeWindow), rawptr(imguizmo.SetID), rawptr(imguizmo.PushID_Str),
		rawptr(imguizmo.PushID_StrStr), rawptr(imguizmo.PushID_Ptr), rawptr(imguizmo.PushID_Int),
		rawptr(imguizmo.PopID), rawptr(imguizmo.GetID_Str), rawptr(imguizmo.GetID_StrStr), rawptr(imguizmo.GetID_Ptr),
		rawptr(imguizmo.SetGizmoSizeClipSpace), rawptr(imguizmo.GetActiveHandleType),
		rawptr(imguizmo.GetHoveredHandleType), rawptr(imguizmo.GetActiveMoveType), rawptr(imguizmo.GetHoveredMoveType),
		rawptr(imguizmo.AllowAxisFlip), rawptr(imguizmo.SetAxisLimit), rawptr(imguizmo.SetAxisMask),
		rawptr(imguizmo.SetPlaneLimit), rawptr(imguizmo.ComputeMouseRay), rawptr(imguizmo.GetStyle),
		rawptr(imguizmo.Style_Style), rawptr(imguizmo.Style_destroy),
	}
	for p in procs {
		testing.expect(t, p != nil)
	}
	testing.expect_value(t, len(procs), strings.count(HEADER, "\nCIMGUI_API "))
}

// One test, not several: Dear ImGui and ImGuizmo keep their state in globals
// and the test runner is multithreaded.
@(test)
gizmo_without_a_renderer :: proc(t: ^testing.T) {
	im.CHECKVERSION()
	ctx := im.CreateContext()
	defer im.DestroyContext(ctx)
	io := im.GetIO()
	io.IniFilename = nil
	io.DisplaySize = SIZE
	io.BackendFlags += {.RendererHasTextures}

	// Struct layout: the first field, the last float and the last color.
	style := imguizmo.Style_Style()
	testing.expect_value(t, style.TranslationLineThickness, 3)
	testing.expect_value(t, style.CenterCircleSize, 6)
	testing.expect_value(t, style.Colors[.SELECTION], im.Vec4{1, 0.5, 0.062, 0.541})
	testing.expect_value(t, style.Colors[.TEXT_SHADOW], im.Vec4{0, 0, 0, 1})
	imguizmo.Style_destroy(style)

	// Decompose and recompose.
	{
		tr, rot, scale := [3]f32{1, 2, 3}, [3]f32{10, 20, 30}, [3]f32{2, 2, 2}
		m: [16]f32
		imguizmo.RecomposeMatrixFromComponents(&tr, &rot, &scale, &m)
		testing.expect_value(t, [3]f32{m[12], m[13], m[14]}, tr)
		tr2, rot2, scale2: [3]f32
		imguizmo.DecomposeMatrixToComponents(&m, &tr2, &rot2, &scale2)
		testing.expect(t, linalg.distance(rot, rot2) < 0.01)
		testing.expect(t, linalg.distance(scale, scale2) < 0.01)
	}

	view := linalg.matrix4_look_at_f32({0, 0, 10}, {0, 0, 0}, {0, 1, 0})
	proj := linalg.matrix4_perspective_f32(math.to_radians(f32(60)), 1, 0.1, 100)
	view_ptr, proj_ptr := cast(^[16]f32)&view, cast(^[16]f32)&proj

	// Vec2 by value: the center of the rect looks down -Z.
	origin, dir: [3]f32
	imguizmo.ComputeMouseRay(view_ptr, proj_ptr, {500, 450}, {100, 50}, SIZE, &origin, &dir)
	testing.expect(t, linalg.distance(dir, [3]f32{0, 0, -1}) < 0.001)

	// Drag the X arrow to the right: the object moves along X only.
	model := linalg.MATRIX4F32_IDENTITY
	model_ptr := cast(^[16]f32)&model
	CENTER :: im.Vec2{400, 400}
	frame :: proc(view, proj, model: ^[16]f32, mouse: im.Vec2, down: bool) -> (changed: bool, active: imguizmo.Move_Type) {
		io := im.GetIO()
		io.DeltaTime = 1.0 / 60
		im.IO_AddMousePosEvent(io, mouse.x, mouse.y)
		im.IO_AddMouseButtonEvent(io, 0, down)
		im.NewFrame()
		imguizmo.BeginFrame()
		imguizmo.SetRect(0, 0, SIZE.x, SIZE.y)
		imguizmo.PushID("object")
		changed = imguizmo.Manipulate(view, proj, imguizmo.TRANSLATE, .WORLD, model)
		active = imguizmo.GetActiveHandleType()
		imguizmo.PopID()
		im.Render()
		return
	}
	grab := im.Vec2{CENTER.x + 50, CENTER.y}
	for _ in 0 ..< 3 {
		frame(view_ptr, proj_ptr, model_ptr, grab, false)
	}
	testing.expect_value(t, imguizmo.GetHoveredHandleType(), imguizmo.Move_Type.MOVE_X)
	testing.expect(t, imguizmo.IsOver(imguizmo.Operations{.TRANSLATE_X}))
	testing.expect(t, !imguizmo.IsOver(imguizmo.Operations{.TRANSLATE_Y}))
	testing.expect_value(t, model, linalg.MATRIX4F32_IDENTITY)

	frame(view_ptr, proj_ptr, model_ptr, grab, true)
	changed, active := frame(view_ptr, proj_ptr, model_ptr, {grab.x + 100, grab.y + 30}, true)
	testing.expect(t, changed)
	testing.expect_value(t, active, imguizmo.Move_Type.MOVE_X)
	// 100 px at distance 10 with a 60 degree, 800 px high view.
	want := 100 * 2 * 10 * math.tan(math.to_radians(f32(30))) / SIZE.y
	testing.expectf(t, abs(model[0, 3] - want) < 0.01, "moved %v, want %v", model[0, 3], want)
	testing.expect(t, abs(model[1, 3]) < 0.001 && abs(model[2, 3]) < 0.001)

	frame(view_ptr, proj_ptr, model_ptr, {grab.x + 100, grab.y + 30}, false)
	testing.expect(t, !imguizmo.IsUsingAny())
}
