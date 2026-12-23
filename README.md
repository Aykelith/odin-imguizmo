# odin-imguizmo

[Odin](https://odin-lang.org) bindings for
[ImGuizmo](https://github.com/CedricGuillemet/ImGuizmo): move, rotate and
scale handles for Dear ImGui. They bind the whole C API of
[cimguizmo](https://github.com/cimgui/cimguizmo) (46 functions) and take the
Dear ImGui types from [Capati/odin-imgui](https://github.com/Capati/odin-imgui).

## Versions

| What | Version |
|---|---|
| Dear ImGui | **v1.92.9b-docking** |
| odin-imgui | `5402a803e04966bbaf1c3a4632ed44e1a59f9af8` |
| cimguizmo | `566ff53a4ae6ab148312ffc41eef7ba03b312560` |
| ImGuizmo | 1.10 plus 12 commits (`105e4fde45e4e74aae8973d98750820ef7aca7e2`, the one cimguizmo pins) |
| Odin | dev-2026-12 |

Tags are ImGuizmo's version plus a revision of this binding: `v1.10.0+1`.

Built and tested on Linux x86_64. The build and the imports also name
Windows, macOS and arm64 libraries, which nobody has tried yet.

## Use

The package imports `../odin-imgui`, so the two folders must sit side by side:

```
external/
  odin-imgui/      Capati/odin-imgui, with its library built
  odin-imguizmo/   this repository
```

```sh
git submodule add https://github.com/Aykelith/odin-imguizmo external/odin-imguizmo
git submodule update --init --recursive external/odin-imguizmo
```

Build the library with CMake 3.20 or newer and a C++11 compiler, from
`external/odin-imguizmo`. `IMGUI_DIR` is the Dear ImGui source folder your
odin-imgui library was built from; when odin-imgui's own `premake5.lua` built
it, that is `../odin-imgui/build/deps/imgui`.

```sh
cmake -S . -B build/lib -DCMAKE_BUILD_TYPE=Release -DIMGUI_DIR=../odin-imgui/build/deps/imgui
cmake --build build/lib --config Release
```

This writes `libimguizmo_<os>_<arch>.a` (Windows: `imguizmo_windows_<arch>.lib`)
beside `imguizmo.odin`, where the package looks for it. Dear ImGui must be
built with `IMGUI_DISABLE_OBSOLETE_FUNCTIONS` and
`IMGUI_DISABLE_OBSOLETE_KEYIO`, as odin-imgui builds it.

```odin
import im "external/odin-imgui"
import imguizmo "external/odin-imguizmo"

im.NewFrame()
imguizmo.BeginFrame()
imguizmo.SetRect(0, 0, io.DisplaySize.x, io.DisplaySize.y)
imguizmo.Manipulate(
	cast(^[16]f32)&view,
	cast(^[16]f32)&projection,
	imguizmo.TRANSLATE,
	.WORLD,
	cast(^[16]f32)&model,
)
```

- Matrices are `^[16]f32`, column-major, the layout of Odin's
  `matrix[4, 4]f32`.
- The projection must be Y-up (OpenGL style). If yours flips Y for Vulkan,
  pass ImGuizmo one without the flip.
- Overloaded functions keep cimguizmo's names (`IsOver_Nil`,
  `IsOver_OPERATION`, `IsOver_FloatPtr`) and also form a procedure group
  (`IsOver`).

## Example and tests

On Linux:

```sh
git submodule update --init --recursive
./dev.sh example   # a gizmo over a Dear ImGui window (GLFW, OpenGL 3)
./dev.sh test
```

`dev.sh` needs git, Odin, CMake, make, a C++ compiler, premake5, Python 3
with `venv`, and GLFW's build packages (Debian and Ubuntu: `xorg-dev
libwayland-dev libxkbcommon-dev`). The first run downloads and builds
odin-imgui, Dear ImGui and GLFW under `build/`.

## License

[MIT](LICENSE). ImGuizmo and cimguizmo are MIT too:
[licenses/ImGuizmo.txt](licenses/ImGuizmo.txt),
[licenses/cimguizmo.txt](licenses/cimguizmo.txt).
