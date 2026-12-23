// Bindings for ImGuizmo (move, rotate and scale handles for Dear ImGui)
// through cimguizmo's C API. Dear ImGui types come from Capati/odin-imgui,
// which must be checked out beside this folder.
//
// Matrices are 16 floats, column-major, as Odin's matrix[4, 4]f32 is stored:
// pass cast(^[16]f32)&m.
package imguizmo

import im "../odin-imgui"

when ODIN_OS == .Windows {
	when ODIN_ARCH == .amd64 {
		foreign import lib "imguizmo_windows_x86_64.lib"
	} else {
		foreign import lib "imguizmo_windows_arm64.lib"
	}
} else when ODIN_OS == .Linux {
	when ODIN_ARCH == .amd64 {
		foreign import lib "libimguizmo_linux_x86_64.a"
	} else {
		foreign import lib "libimguizmo_linux_arm64.a"
	}
} else when ODIN_OS == .Darwin {
	when ODIN_ARCH == .amd64 {
		foreign import lib "libimguizmo_macosx_x86_64.a"
	} else {
		foreign import lib "libimguizmo_macosx_arm64.a"
	}
}

// The handles Manipulate shows (C: OPERATION).
Operations :: bit_set[Operation; u32]
Operation :: enum u32 {
	TRANSLATE_X   = 0,
	TRANSLATE_Y   = 1,
	TRANSLATE_Z   = 2,
	ROTATE_X      = 3,
	ROTATE_Y      = 4,
	ROTATE_Z      = 5,
	ROTATE_SCREEN = 6,
	SCALE_X       = 7,
	SCALE_Y       = 8,
	SCALE_Z       = 9,
	BOUNDS        = 10,
	SCALE_XU      = 11,
	SCALE_YU      = 12,
	SCALE_ZU      = 13,
}

TRANSLATE :: Operations{.TRANSLATE_X, .TRANSLATE_Y, .TRANSLATE_Z}
ROTATE :: Operations{.ROTATE_X, .ROTATE_Y, .ROTATE_Z, .ROTATE_SCREEN}
SCALE :: Operations{.SCALE_X, .SCALE_Y, .SCALE_Z}
SCALEU :: Operations{.SCALE_XU, .SCALE_YU, .SCALE_ZU}
UNIVERSAL :: TRANSLATE + ROTATE + SCALEU

// The axes a gizmo follows (C: MODE). Scaling is always LOCAL.
Mode :: enum i32 {
	LOCAL,
	WORLD,
}

// One handle of the gizmo (C: MOVETYPE).
Move_Type :: enum i32 {
	NONE,
	MOVE_X,
	MOVE_Y,
	MOVE_Z,
	MOVE_YZ,
	MOVE_ZX,
	MOVE_XY,
	MOVE_SCREEN,
	ROTATE_X,
	ROTATE_Y,
	ROTATE_Z,
	ROTATE_SCREEN,
	SCALE_X,
	SCALE_Y,
	SCALE_Z,
	SCALE_XYZ,
}

// Index into Style.Colors (C: COLOR).
Color :: enum i32 {
	DIRECTION_X,
	DIRECTION_Y,
	DIRECTION_Z,
	PLANE_X,
	PLANE_Y,
	PLANE_Z,
	SELECTION,
	INACTIVE,
	TRANSLATION_LINE,
	SCALE_LINE,
	ROTATION_USING_BORDER,
	ROTATION_USING_FILL,
	HATCHED_AXIS_LINES,
	TEXT,
	TEXT_SHADOW,
}

Style :: struct {
	TranslationLineThickness:   f32, // Thickness of lines for translation gizmo
	TranslationLineArrowSize:   f32, // Size of arrow at the end of lines for translation gizmo
	RotationLineThickness:      f32, // Thickness of lines for rotation gizmo
	RotationOuterLineThickness: f32, // Thickness of line surrounding the rotation gizmo
	ScaleLineThickness:         f32, // Thickness of lines for scale gizmo
	ScaleLineCircleSize:        f32, // Size of circle at the end of lines for scale gizmo
	HatchedAxisLineThickness:   f32, // Thickness of hatched axis lines
	CenterCircleSize:           f32, // Size of circle at the center of the translate/scale gizmo
	Colors:                     [Color]im.Vec4,
}

// Dear ImGui's internal ImGuiWindow, which odin-imgui does not bind.
Window :: struct {}

IsOver :: proc {
	IsOver_Nil,
	IsOver_OPERATION,
	IsOver_FloatPtr,
}

PushID :: proc {
	PushID_Str,
	PushID_StrStr,
	PushID_Ptr,
	PushID_Int,
}

GetID :: proc {
	GetID_Str,
	GetID_StrStr,
	GetID_Ptr,
}

ViewManipulate :: proc {
	ViewManipulate_Float,
	ViewManipulate_FloatPtr,
}

@(default_calling_convention = "c", link_prefix = "ImGuizmo_")
foreign lib {
	// Draws into the given list; nil: the current window's. Call it inside a
	// window, before Manipulate.
	SetDrawlist :: proc(drawlist: ^im.DrawList = nil) ---
	// Call right after im.NewFrame().
	BeginFrame :: proc() ---
	// Needed only when ImGuizmo and Dear ImGui are in different shared
	// libraries, which do not share globals.
	SetImGuiContext :: proc(ctx: ^im.Context) ---

	// True if the mouse is over any handle.
	IsOver_Nil :: proc() -> bool ---
	// True if the mouse is over a handle of op.
	IsOver_OPERATION :: proc(op: Operations) -> bool ---
	// True if the mouse is within pixelRadius of the world-space position,
	// projected with the matrices of the last Manipulate.
	IsOver_FloatPtr :: proc(position: ^[3]f32, pixelRadius: f32) -> bool ---
	// True while the gizmo of the current ID is dragged (ImGuizmo.h also says
	// hovered; its code does not). Call it inside that gizmo's PushID scope.
	IsUsing :: proc() -> bool ---
	// True if the view gizmo is being dragged.
	IsUsingViewManipulate :: proc() -> bool ---
	// True if the mouse is over the view gizmo, active or not.
	IsViewManipulateHovered :: proc() -> bool ---
	// True if any gizmo is being dragged.
	IsUsingAny :: proc() -> bool ---
	// Stays in effect until the next call. A disabled gizmo is drawn gray.
	Enable :: proc(enable: bool) ---

	// Helpers for editing a transform as numbers. Rotation is in degrees.
	// ImGuizmo warns of numerical stability issues: use with caution.
	DecomposeMatrixToComponents :: proc(mat: ^[16]f32, translation, rotation, scale: ^[3]f32) ---
	RecomposeMatrixFromComponents :: proc(translation, rotation, scale: ^[3]f32, mat: ^[16]f32) ---

	// The viewport the gizmo is projected into, in Dear ImGui coordinates.
	SetRect :: proc(x, y, width, height: f32) ---
	// Default: false.
	SetOrthographic :: proc(isOrthographic: bool) ---

	// Debug drawing: axes (red X, green Y, blue Z), cubes and grids.
	DrawAxes :: proc(view, projection: ^[16]f32, matrices: [^][16]f32, matrixCount: i32) ---
	DrawCubes :: proc(view, projection: ^[16]f32, matrices: [^][16]f32, matrixCount: i32) ---
	DrawGrid :: proc(view, projection, mat: ^[16]f32, gridSize: f32) ---
	DrawGridCustom :: proc(view, projection, mat: ^[16]f32, gridSize, majorStep: f32, subdivision: u32) ---
	DrawGridCustomColor :: proc(view, projection, mat: ^[16]f32, gridSize, majorStep: f32, subdivision: u32, majorCol, minorCol, centerCol: u32) ---

	// Draws the gizmo at mat and applies the user's drag to it; returns true
	// when mat changed.
	//   deltaMatrix: receives this call's change.
	//   snap:        step per axis when translating; rotation (degrees) and
	//                scale read snap[0] only.
	//   localBounds: box minimum then maximum, for .BOUNDS.
	//   boundsSnap:  step per axis for .BOUNDS.
	Manipulate :: proc(view, projection: ^[16]f32, operation: Operations, mode: Mode, mat: ^[16]f32, deltaMatrix: ^[16]f32 = nil, snap: ^[3]f32 = nil, localBounds: ^[6]f32 = nil, boundsSnap: ^[3]f32 = nil) -> bool ---

	// The view cube. ImGuizmo.h warns that it is patented by Autodesk
	// (US7782319B2).
	ViewManipulate_Float :: proc(view: ^[16]f32, length: f32, position, size: im.Vec2, backgroundColor: u32) ---
	// For use without a Manipulate call before it.
	ViewManipulate_FloatPtr :: proc(view, projection: ^[16]f32, operation: Operations, mode: Mode, mat: ^[16]f32, length: f32, position, size: im.Vec2, backgroundColor: u32) ---

	// A second window in which the mouse may use the gizmo.
	SetAlternativeWindow :: proc(window: ^Window) ---

	// The ID stack. Several gizmos in one frame each need their own ID.
	// Deprecated in ImGuizmo: use PushID and PopID. (Not marked so here: the
	// attribute fails the test that links every procedure.)
	SetID :: proc(id: i32) ---
	PushID_Str :: proc(str_id: cstring) ---
	PushID_StrStr :: proc(str_id_begin, str_id_end: cstring) ---
	PushID_Ptr :: proc(ptr_id: rawptr) ---
	PushID_Int :: proc(int_id: i32) ---
	PopID :: proc() ---
	GetID_Str :: proc(str_id: cstring) -> im.ID ---
	GetID_StrStr :: proc(str_id_begin, str_id_end: cstring) -> im.ID ---
	GetID_Ptr :: proc(ptr_id: rawptr) -> im.ID ---

	SetGizmoSizeClipSpace :: proc(value: f32) ---

	// The handle being dragged on the gizmo of the current ID, or .NONE. Call
	// it inside the same PushID scope as that Manipulate.
	GetActiveHandleType :: proc() -> Move_Type ---
	// The handle of the last Manipulate under the mouse, or .NONE.
	GetHoveredHandleType :: proc() -> Move_Type ---
	// Aliases of the two above.
	GetActiveMoveType :: proc() -> Move_Type ---
	GetHoveredMoveType :: proc() -> Move_Type ---

	// True (default): axes flip toward the camera. False: they stay on the
	// positive axis.
	AllowAxisFlip :: proc(value: bool) ---
	// The limit below which axes are hidden.
	SetAxisLimit :: proc(value: f32) ---
	// True hides that axis.
	SetAxisMask :: proc(x, y, z: bool) ---
	// The limit below which planes are hidden.
	SetPlaneLimit :: proc(value: f32) ---

	// The world-space ray under mousePosition, without reading Dear ImGui's IO.
	ComputeMouseRay :: proc(view, projection: ^[16]f32, mousePosition, rectPosition, rectSize: im.Vec2, rayOrigin, rayDirection: ^[3]f32) ---

	// The live style; edit it in place.
	GetStyle :: proc() -> ^Style ---
}

@(default_calling_convention = "c")
foreign lib {
	// Allocates a Style holding the defaults; free it with Style_destroy.
	Style_Style :: proc() -> ^Style ---
	Style_destroy :: proc(self: ^Style) ---
}
