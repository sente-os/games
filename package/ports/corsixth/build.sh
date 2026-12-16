#!/bin/bash
NAME=corsixth VERSION=0.69.2 REVISION=2
SUMMARY="CorsixTH, an open engine for Theme Hospital"
DESCRIPTION="Plays Theme Hospital, the hospital-building game, from the files of \
an installed copy: in a window or full screen, at any resolution. A game of \
Games', which starts it with the files it copied into its own folder."
CATEGORIES="games"
LICENSE="MIT" COPYRIGHT="2009-2026 Peter Cawley and CorsixTH contributors"
HOMEPAGE="https://corsixth.com"
. "$(dirname "$0")/../lib.sh"

# The last release on SDL 2: 0.70 also asks for libraries air/OS lacks, and the
# next is on SDL 3. Our patch: its scripts found beside its program, its
# settings in Haiku's folder, --windowed and --fullscreen, as Games is set,
# and the folder of Theme Hospital's files after them, where its saves go too;
# a window that is not OpenGL's where SDL draws with the processor, and a
# renderer without vsync when none has it; and music off at first, as it is
# MIDI, which SDL2_mixer cannot play here, and the game says so in a box.
git apply "$REPO/packages/$NAME/haiku.patch"

# Upstream's CMake finds shared libraries alone, so its sources are built here,
# with Lua, LuaFileSystem and LPeg inside it: without films, which FFmpeg
# plays, and the check for updates, which are packages'. FreeType draws the
# languages Theme Hospital's own fonts lack.
sed -E -e 's/#cmakedefine (CORSIX_TH_USE_SDL_MIXER|CORSIX_TH_USE_FREETYPE2|CORSIX_TH_LINK_LUA_MODULES)$/#define \1/' \
	-e 's|#cmakedefine CORSIX_TH_INTERPRETER_NAME .*|#define CORSIX_TH_INTERPRETER_NAME "CorsixTH.lua"|' \
	-e 's|#cmakedefine CORSIX_TH_INTERPRETER_PATH .*|#define CORSIX_TH_INTERPRETER_PATH "CorsixTH.lua"|' \
	-e 's|#cmakedefine CORSIX_TH_OS .*|#define CORSIX_TH_OS "unix"|' \
	-e "s|#cmakedefine CORSIX_TH_ARCH .*|#define CORSIX_TH_ARCH \"$ARCH\"|" \
	-e 's|#cmakedefine CORSIX_TH_FONT .*|#define CORSIX_TH_FONT "/boot/system/data/fonts/ttfonts/NotoSans-Regular.ttf"|' \
	-e '/#cmakedefine/d' CorsixTH/Src/config.h.in > CorsixTH/Src/config.h
cat > CMakeLists.txt <<'CMAKE'
cmake_minimum_required(VERSION 3.16)
project(corsixth C CXX)
find_package(SDL2 REQUIRED)
find_package(SDL2_mixer REQUIRED)
find_package(Freetype REQUIRED)
file(GLOB SOURCES CorsixTH/Src/*.cpp lua/src/*.c lpeg/lp*.c)
list(FILTER SOURCES EXCLUDE REGEX "lua/src/luac?\\.c$")
add_executable(CorsixTH ${SOURCES} CorsixTH/Src/random.c
  CorsixTH/SrcUnshared/main.cpp libs/rnc/rnc.cpp lfs/src/lfs.c)
set_target_properties(CorsixTH PROPERTIES C_STANDARD 99 CXX_STANDARD 17)
target_compile_definitions(CorsixTH PRIVATE $<$<COMPILE_LANGUAGE:C>:LUA_USE_POSIX>)
target_compile_options(CorsixTH PRIVATE -w)
target_include_directories(CorsixTH PRIVATE CorsixTH/Src libs/rnc lua/src)
target_link_libraries(CorsixTH SDL2_mixer::SDL2_mixer-static SDL2::SDL2-static
  Freetype::Freetype be)
CMAKE
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release > "$WORK/configure.log" 2>&1
cmake --build build -j "$JOBS" > "$WORK/build.log" 2>&1

# A game of Games', in its folder rather than apps/, without a Deskbar entry:
# Games alone shows it and starts it.
GAME=$STAGE$PREFIX/data/Games/games/corsixth
APP=$GAME/CorsixTH
mkdir -p "$GAME"
cp build/CorsixTH "$APP"
cp -R CorsixTH/{CorsixTH.lua,Lua,Levels,Campaigns,Bitmap} LICENSE.txt "$GAME/"

# With its signature, which SDL takes for the BApplication.
add_resources "$APP" CorsixTH.rdef

# Haiku has OpenGL in a package; air/OS in the system itself.
if [ "$ARCH" = x86_64 ]; then create_package games lib:libgl; else create_package games; fi
