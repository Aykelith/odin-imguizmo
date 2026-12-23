// A gizmo over a Dear ImGui window, with GLFW and OpenGL 3. Hold the right
// mouse button to orbit the camera. `-frames:<n>` closes after n frames.
package gizmo

import "core:fmt"
import "core:math"
import "core:math/linalg"
import "core:os"
import "core:strconv"
import "core:strings"

import gl "vendor:OpenGL"
import "vendor:glfw"

import im "../../../odin-imgui"
import im_glfw "../../../odin-imgui/backends/glfw"
import im_gl "../../../odin-imgui/backends/opengl3"
import imguizmo "../.."

main :: proc() {
	max_frames := -1
	for arg in os.args[1:] {
		n, ok := strconv.parse_int(strings.trim_prefix(arg, "-frames:"))
		if !strings.has_prefix(arg, "-frames:") || !ok || n < 1 {
			fmt.eprintln("usage: gizmo [-frames:<n>]")
			os.exit(2)
		}
		max_frames = n
	}

	if !glfw.Init() {
		description, _ := glfw.GetError()
		fmt.eprintln("cannot start GLFW:", description)
		os.exit(1)
	}
	defer glfw.Terminate()
	glfw.WindowHint(glfw.CONTEXT_VERSION_MAJOR, 3)
	glfw.WindowHint(glfw.CONTEXT_VERSION_MINOR, 3)
	glfw.WindowHint(glfw.OPENGL_PROFILE, glfw.OPENGL_CORE_PROFILE)
	glfw.WindowHint(glfw.OPENGL_FORWARD_COMPAT, true)
	window := glfw.CreateWindow(1280, 800, "odin-imguizmo example", nil, nil)
	if window == nil {
		description, _ := glfw.GetError()
		fmt.eprintln("cannot create an OpenGL 3.3 window:", description)
		os.exit(1)
	}
	defer glfw.DestroyWindow(window)
	glfw.MakeContextCurrent(window)
	glfw.SwapInterval(1)
	gl.load_up_to(3, 3, glfw.gl_set_proc_address)

	im.CHECKVERSION()
	im.CreateContext()
	defer im.DestroyContext()
	io := im.GetIO()
	io.IniFilename = nil
	im.StyleColorsDark()
	im_glfw.InitForOpenGL(window, true)
	defer im_glfw.Shutdown()
	im_gl.Init("#version 330")
	defer im_gl.Shutdown()

	model := linalg.MATRIX4F32_IDENTITY
	grid := linalg.MATRIX4F32_IDENTITY
	operation := imguizmo.TRANSLATE
	mode := imguizmo.Mode.WORLD
	use_snap := false
	yaw, pitch: f32 = 0.7, 0.5

	for frame := 0; !glfw.WindowShouldClose(window) && frame != max_frames; frame += 1 {
		glfw.PollEvents()
		im_gl.NewFrame()
		im_glfw.NewFrame()
		im.NewFrame()
		imguizmo.BeginFrame()

		if im.IsMouseDown(.Right) && !io.WantCaptureMouse {
			yaw -= io.MouseDelta.x * 0.01
			pitch = clamp(pitch + io.MouseDelta.y * 0.01, -1.5, 1.5)
		}
		eye := 8 * [3]f32{math.sin(yaw) * math.cos(pitch), math.sin(pitch), math.cos(yaw) * math.cos(pitch)}
		view := linalg.matrix4_look_at_f32(eye, {0, 0, 0}, {0, 1, 0})
		// A minimized window has no size.
		aspect := io.DisplaySize.x / io.DisplaySize.y if io.DisplaySize.y > 0 else 1
		proj := linalg.matrix4_perspective_f32(math.to_radians(f32(45)), aspect, 0.1, 100)
		view_ptr, proj_ptr := cast(^[16]f32)&view, cast(^[16]f32)&proj
		model_ptr := cast(^[16]f32)&model

		imguizmo.SetRect(0, 0, io.DisplaySize.x, io.DisplaySize.y)
		imguizmo.DrawGrid(view_ptr, proj_ptr, cast(^[16]f32)&grid, 10)
		imguizmo.DrawCubes(view_ptr, proj_ptr, cast([^][16]f32)&model, 1)
		// Translation steps, or one rotation step in degrees, or one scale step.
		snap: [3]f32 = 15 if operation == imguizmo.ROTATE else 0.5
		imguizmo.Manipulate(view_ptr, proj_ptr, operation, mode, model_ptr, snap = &snap if use_snap else nil)

		im.SetNextWindowPos({20, 20}, .FirstUseEver)
		im.Begin("Gizmo", nil, {.AlwaysAutoResize})
		if im.RadioButton("Translate", operation == imguizmo.TRANSLATE) do operation = imguizmo.TRANSLATE
		im.SameLine()
		if im.RadioButton("Rotate", operation == imguizmo.ROTATE) do operation = imguizmo.ROTATE
		im.SameLine()
		if im.RadioButton("Scale", operation == imguizmo.SCALE) do operation = imguizmo.SCALE
		if im.RadioButton("World", mode == .WORLD) do mode = .WORLD
		im.SameLine()
		if im.RadioButton("Local", mode == .LOCAL) do mode = .LOCAL
		im.Checkbox("Snap", &use_snap)
		translation, rotation, scale: [3]f32
		imguizmo.DecomposeMatrixToComponents(model_ptr, &translation, &rotation, &scale)
		edited := im.InputFloat3("Translation", &translation)
		edited |= im.InputFloat3("Rotation", &rotation)
		edited |= im.InputFloat3("Scale", &scale)
		if edited {
			imguizmo.RecomposeMatrixFromComponents(&translation, &rotation, &scale, model_ptr)
		}
		im.End()

		im.Render()
		width, height := glfw.GetFramebufferSize(window)
		gl.Viewport(0, 0, width, height)
		gl.ClearColor(0.15, 0.16, 0.18, 1)
		gl.Clear(gl.COLOR_BUFFER_BIT)
		im_gl.RenderDrawData(im.GetDrawData())
		glfw.SwapBuffers(window)
	}
}
