# ImGuizmo and its C API (cimguizmo) as the static library imguizmo.odin
# imports, compiled against the Dear ImGui sources of the consumer's
# odin-imgui. Dear ImGui itself is not in the library: odin-imgui links it.
#
#   cmake -S . -B build/lib -DIMGUI_DIR=<Dear ImGui sources> -DCMAKE_BUILD_TYPE=Release
#   cmake --build build/lib --config Release
#
# The library is written beside imguizmo.odin; set
# CMAKE_ARCHIVE_OUTPUT_DIRECTORY for another folder. `cmake --install` also
# works.
cmake_minimum_required(VERSION 3.20)
project(odin_imguizmo LANGUAGES CXX)

set(IMGUI_DIR "" CACHE PATH "Dear ImGui sources odin-imgui was built from (holds imgui.h)")
if(NOT EXISTS "${IMGUI_DIR}/imgui_internal.h")
	message(FATAL_ERROR "IMGUI_DIR must name the Dear ImGui sources, got '${IMGUI_DIR}'")
endif()

set(CIMGUIZMO_DIR "${CMAKE_CURRENT_SOURCE_DIR}/external/cimguizmo")
if(NOT EXISTS "${CIMGUIZMO_DIR}/ImGuizmo/src/ImGuizmo.cpp")
	message(FATAL_ERROR "submodules missing: run git submodule update --init --recursive")
endif()

# odin-imgui's library naming: Android gets the Linux names and iOS the macOS
# names, as Odin's ODIN_OS does.
if(WIN32)
	set(lib_os windows)
elseif(APPLE)
	set(lib_os macosx)
else()
	set(lib_os linux)
endif()
# CMake leaves CMAKE_SYSTEM_PROCESSOR unset for iOS; the architectures decide.
if(CMAKE_SYSTEM_PROCESSOR MATCHES "^(aarch64|arm64|ARM64)$" AND NOT CMAKE_OSX_ARCHITECTURES
	OR CMAKE_OSX_ARCHITECTURES STREQUAL "arm64")
	set(lib_arch arm64)
else()
	set(lib_arch x86_64)
endif()

if(NOT CMAKE_ARCHIVE_OUTPUT_DIRECTORY)
	set(CMAKE_ARCHIVE_OUTPUT_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}")
endif()

add_library(imguizmo STATIC
	"${CIMGUIZMO_DIR}/cimguizmo.cpp"
	"${CIMGUIZMO_DIR}/ImGuizmo/src/ImGuizmo.cpp"
)
set_target_properties(imguizmo PROPERTIES
	OUTPUT_NAME "imguizmo_${lib_os}_${lib_arch}"
	# The generator expression stops Visual Studio appending Debug/ or Release/.
	ARCHIVE_OUTPUT_DIRECTORY "$<1:${CMAKE_ARCHIVE_OUTPUT_DIRECTORY}>"
	CXX_STANDARD 11
	CXX_STANDARD_REQUIRED ON
	POSITION_INDEPENDENT_CODE ON
)
target_include_directories(imguizmo PRIVATE
	"${CMAKE_CURRENT_SOURCE_DIR}/src"
	"${IMGUI_DIR}"
)
# The defines odin-imgui builds Dear ImGui with. They must agree: they change
# Dear ImGui's struct layouts.
target_compile_definitions(imguizmo PRIVATE
	IMGUI_DISABLE_OBSOLETE_FUNCTIONS
	IMGUI_DISABLE_OBSOLETE_KEYIO
)

include(GNUInstallDirs)
install(TARGETS imguizmo ARCHIVE DESTINATION "${CMAKE_INSTALL_LIBDIR}")
