# AGENTS.md - odin-imguizmo

## What this is

Odin bindings for ImGuizmo through cimguizmo's C API, using the Dear ImGui
types of Capati/odin-imgui. Public repository; first consumer: the XGE game
engine, as a git submodule beside its own `odin-imgui`.

## Install & consume

See [README.md](README.md#use). The package imports `../odin-imgui` by relative
path so that its types are the consumer's. Do not vendor odin-imgui or Dear
ImGui here: a second copy would be a different set of types.

## API surface

- `imguizmo.odin`: the whole binding, written by hand.
- `CMakeLists.txt`: the library build consumers run, with `IMGUI_DIR` set to
  their Dear ImGui sources.

## Conventions & gotchas

- cimguizmo includes cimgui's `cimgui.h`, but odin-imgui uses dear_bindings.
  `src/cimgui.h` stands in for it and declares the only names cimguizmo needs
  (`CIMGUI_API`, `ImVec2_c`).
- ImGuizmo is cimguizmo's nested submodule, not a second one here: the C API
  is generated from exactly that commit, so the two cannot disagree.
- The library must be compiled with the defines odin-imgui's `premake5.lua`
  uses for Dear ImGui; they change struct layouts.
- Library file names follow odin-imgui's (`<os>_<arch>`: `linux`, `macosx`,
  `windows`; `x86_64`, `arm64`).
- Procedures keep the C names without `ImGuizmo_`; overloads also get a
  procedure group. Matrices are `^[16]f32`.
- ImGuizmo.h's comments are not always what its code does: read
  `ImGuizmo.cpp` before documenting a procedure.
- ImGuizmo's state is global: keep everything that uses a context in one test,
  as Odin runs tests on several threads.

## Building & testing

- `./dev.sh test` builds everything, runs `tests/` and compiles the example
  with `-vet -strict-style -warnings-as-errors`. Needs no display.
- `./dev.sh example -frames:120` runs the example for 120 frames; needs one.
- Both build a copy of the sources in `build/stage/`, in the consumer's
  layout. `odin check .` in the root works only with `../odin-imgui` present.
- The first run needs the network and the packages listed in the README.

Changing a version:

- cimguizmo: check out the new commit in `external/cimguizmo`, run
  `git submodule update --init --recursive`, then compare `cimguizmo.h` with
  `imguizmo.odin`. The tests catch a missing function, not a changed
  signature, enum or struct.
- odin-imgui: `ODIN_IMGUI_COMMIT` in `dev.sh`; it must match XGE's pin.
- Update the README's version table and `licenses/` with either.

## Commits & MRs

No commit message convention is recorded. Releases are annotated tags,
`v<ImGuizmo version>+<binding revision>`; the revision restarts at 1 when
ImGuizmo's version changes. Ask the user before any push or tag.

## What done means

`./dev.sh test` passes, the example shows a working gizmo, `shellcheck dev.sh`
is clean, and the README's version table matches the pins.

## Boundaries

- Never edit `external/`; it holds upstream sources.
- Never commit built libraries or `build/`.
- `CLAUDE.md` only imports this file.
