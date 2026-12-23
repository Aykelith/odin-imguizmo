#!/usr/bin/env bash
#
# dev.sh - builds this binding with its pinned odin-imgui and tests it (Linux).
#
# Usage: ./dev.sh test
#        ./dev.sh example [-frames:<n>]
#
#   test      build everything, run the tests, compile the example
#   example   build everything, then run the example; arguments go to it
#
# The package imports ../odin-imgui, so everything is built in the consumer's
# layout under the git-ignored build/stage/, on a copy of the sources. The
# first run clones odin-imgui, Dear ImGui, dear_bindings and GLFW and installs
# dear_bindings' Python packages into a venv there. `rm -rf build` starts over.
set -euo pipefail

ODIN_IMGUI_URL="https://github.com/Capati/odin-imgui"
ODIN_IMGUI_COMMIT="5402a803e04966bbaf1c3a4632ed44e1a59f9af8" # Dear ImGui v1.92.9b-docking

usage() {
	sed -n '3,15s/^# \{0,1\}//p' "$0"
}

check_tools() {
	local tool missing=0
	for tool in git odin cmake make c++ python3 premake5; do
		if ! command -v "$tool" >/dev/null; then
			echo "dev.sh: $tool is not installed" >&2
			missing=1
		fi
	done
	((missing == 0)) || exit 1
}

# odin-imgui with its GLFW and OpenGL backends, once per pin.
build_odin_imgui() {
	local stage="$1" config=release_x86_64
	local imgui="$stage/odin-imgui" stamp="$stage/$ODIN_IMGUI_COMMIT.done"
	[[ -e "$stamp" ]] && return
	rm -rf -- "${imgui:?}" "$stage/glfw"
	git clone --quiet "$ODIN_IMGUI_URL" "$imgui"
	git -C "$imgui" checkout --quiet "$ODIN_IMGUI_COMMIT"
	[[ "$(uname -m)" == x86_64 ]] || config=release_arm64
	(
		cd "$imgui"
		premake5 --backends=glfw,opengl3 gmake
		make -C build/make/linux -j"$(nproc)" config="$config"
	)
	touch "$stamp"
}

# The GLFW odin-imgui's backend was compiled against; vendor:glfw links it.
build_glfw() {
	local stage="$1"
	[[ -e "$stage/glfw/src/libglfw.so" ]] && return
	cmake -S "$stage/odin-imgui/build/deps/glfw" -B "$stage/glfw" -DCMAKE_BUILD_TYPE=Release \
		-DBUILD_SHARED_LIBS=ON -DGLFW_BUILD_EXAMPLES=OFF -DGLFW_BUILD_TESTS=OFF -DGLFW_BUILD_DOCS=OFF
	cmake --build "$stage/glfw" -j"$(nproc)"
}

# This repository's sources, copied fresh, and its library.
build_binding() {
	local root="$1" stage="$2" repo="$2/odin-imguizmo"
	rm -rf -- "${repo:?}"
	mkdir -p "$repo"
	cp -r "$root"/{imguizmo.odin,CMakeLists.txt,src,tests,examples,external} "$repo/"
	cmake -S "$repo" -B "$stage/imguizmo" -DCMAKE_BUILD_TYPE=Release \
		-DIMGUI_DIR="$stage/odin-imgui/build/deps/imgui"
	cmake --build "$stage/imguizmo" -j"$(nproc)"
}

main() {
	local command="${1:-}" root stage
	case "$command" in
	test | example) shift ;;
	-h | --help)
		usage
		return
		;;
	*)
		usage >&2
		exit 2
		;;
	esac
	check_tools
	root="$(cd "$(dirname "$0")" && pwd)"
	stage="$root/build/stage"
	mkdir -p "$stage"
	build_odin_imgui "$stage"
	build_glfw "$stage"
	build_binding "$root" "$stage"

	local flags=(-vet -strict-style -warnings-as-errors -debug)
	local repo="$stage/odin-imguizmo"
	if [[ "$command" == test ]]; then
		odin test "$repo/tests" "${flags[@]}" -define:ODIN_TEST_FAIL_ON_BAD_MEMORY=true -out:"$stage/tests"
	fi
	odin build "$repo/examples/gizmo" "${flags[@]}" -out:"$stage/gizmo" \
		-extra-linker-flags:"-L$stage/glfw/src -Wl,-rpath,$stage/glfw/src"
	if [[ "$command" == example ]]; then
		"$stage/gizmo" "$@"
	fi
}

main "$@"
