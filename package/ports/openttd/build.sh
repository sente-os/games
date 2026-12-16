#!/bin/bash
NAME=openttd VERSION=15.3 REVISION=2
SUMMARY="OpenTTD, a transport company simulation"
DESCRIPTION="Builds a transport company of trains, road vehicles, ships and \
aircraft, after Transport Tycoon Deluxe: in a window or full screen, alone or \
over the network. Its graphics and sounds are the free OpenGFX and OpenSFX, so \
it needs no other game's files. A game of Games', which starts it."
CATEGORIES="games"
LICENSE="GNU GPL v2;CC BY-SA 3.0" COPYRIGHT="2004-2026 the OpenTTD team"
HOMEPAGE="https://www.openttd.org"
. "$(dirname "$0")/../lib.sh"

# Our patch: --windowed and --fullscreen, as Games is set, an 800x600 window at
# first, as Games' other games, and full screen at the screen's own size, as a
# change of mode leaves a window here; the compile fixes upstream made after
# 15; links opened with Haiku's open; Haiku's certificates, for the content it
# downloads, and its random numbers; no question at first about sending its
# makers a survey; and no MIDI driver, as air/OS has no synthesizer for it.
git apply "$REPO/packages/$NAME/haiku.patch"

# What air/OS has the library of but no headers, or neither, linked in: LZMA,
# which saved games are packed with, and PNG, for screenshots and height maps.
DEPS=$WORK/deps
library() {  # folder, CMake's options
	cmake -B "$WORK/$1" -S "$1" -DCMAKE_BUILD_TYPE=Release \
		-DCMAKE_INSTALL_PREFIX="$DEPS" -DCMAKE_INSTALL_LIBDIR=lib \
		-DCMAKE_INSTALL_INCLUDEDIR=include "${@:2}" -Wno-dev
	make -C "$WORK/$1" -j"$JOBS" install
}
library xz -DBUILD_SHARED_LIBS=OFF -DBUILD_TESTING=OFF > "$WORK/xz.log" 2>&1
library png -DPNG_SHARED=OFF -DPNG_TESTS=OFF -DPNG_TOOLS=OFF \
	-DPNG_ARM_NEON=off > "$WORK/png.log" 2>&1

# SDL as its own CMake file has it, linked in. It asks for Haiku's media by a
# name that is a target of OpenTTD's, and so by its flag.
cat > cmake/FindSDL2.cmake <<'CMAKE'
find_package(SDL2 CONFIG REQUIRED)
get_target_property(needs SDL2::SDL2-static INTERFACE_LINK_LIBRARIES)
string(REPLACE "LINK_ONLY:media>" "LINK_ONLY:-lmedia>" needs "${needs}")
set_target_properties(SDL2::SDL2-static PROPERTIES INTERFACE_LINK_LIBRARIES "${needs}")
CMAKE

# What writes some of its source as it is built, run here.
linux_cmake -B build-tools -S . -DOPTION_TOOLS_ONLY=ON > "$WORK/tools.log" 2>&1
linux_cmake --build build-tools -j "$JOBS" --target tools >> "$WORK/tools.log" 2>&1

# The program alone, not its tests. Drawn without OpenGL, as it wants 3.2 and
# the Pi 4 has 3.1. Its own files are found beside the program; air/OS's XDG
# variables put settings in ~/config/settings/OpenTTD, and saved games in
# ~/config/non-packaged/data/OpenTTD.
cmake -B build -S . -DCMAKE_BUILD_TYPE=Release -DCMAKE_PREFIX_PATH="$DEPS;$PREFIX/develop" -DCMAKE_FIND_ROOT_PATH="$DEPS" \
	-DHOST_BINARY_DIR="$PWD/build-tools" -DOPTION_INSTALL_FHS=OFF -DPERSONAL_DIR=OpenTTD \
	-DSHARED_DIR="(not set)" -DGLOBAL_DIR="(not set)" \
	-DCMAKE_DISABLE_FIND_PACKAGE_OpenGL=ON \
	-Wno-dev > "$WORK/configure.log" 2>&1
make -C build -j"$JOBS" openttd > "$WORK/build.log" 2>&1

# A game of Games', in its folder rather than apps/, without a Deskbar entry:
# Games alone shows it and starts it.
GAME=$STAGE$PREFIX/data/Games/games/openttd
APP=$GAME/OpenTTD
mkdir -p "$GAME" "$STAGE$PREFIX/data/licenses"
cp build/openttd "$APP"
strip --strip-debug "$APP"
cp -R build/{lang,baseset,ai,game} bin/scripts COPYING.md CREDITS.md "$GAME/"
cp sets/*.tar "$GAME/baseset/"
tar -xOf sets/opensfx-*.tar --wildcards '*/license.txt' \
	> "$STAGE$PREFIX/data/licenses/CC BY-SA 3.0"

# With its signature, which SDL takes for the BApplication.
add_resources "$APP" OpenTTD.rdef

# Haiku has OpenGL in a package; air/OS in the system itself.
if [ "$ARCH" = x86_64 ]; then create_package games lib:libgl; else create_package games; fi
