#!/bin/bash
NAME=dhewm3 VERSION=1.5.5 REVISION=1
SUMMARY="An engine for Doom 3"
DESCRIPTION="Plays Doom 3 and its expansion, Resurrection of Evil, from the \
files of an installed copy: in a window or full screen. A game of Games', which \
starts it with the files it copied into its own folder."
LICENSE="GNU GPL v3" COPYRIGHT="1999-2011 id Software LLC; 2011-2026 the dhewm3 contributors"
HOMEPAGE="https://dhewm3.org"
. "$(dirname "$0")/../lib.sh"

# Our patch: Haiku among its Unixes, whose one user is root; its window
# 800x600 at first, and full screen at the screen's own size, as a change of
# mode leaves a window here; --windowed and --fullscreen, as Games is set, and
# the folder of the game's files as its argument, where saves go too; settings
# in Haiku's folder; its errors in an alert of Haiku's; and its copy of the
# screen's depth, for soft particles, in the window's own format, as OpenGL ES,
# which draws for QEMU on a Mac, refuses another and then draws nothing more.
git apply "$REPO/packages/$NAME/haiku.patch"

# SDL as its own CMake file has it, linked in.
cat > neo/sys/cmake/FindSDL2.cmake <<'CMAKE'
find_package(SDL2 CONFIG REQUIRED)
set(SDL2_LIBRARY SDL2::SDL2-static)
CMAKE

# What it is linked with, and air/OS lacks: OpenAL, which plays through SDL.
DEPS=$WORK/deps
cmake -B "$WORK/openal" -S openal -DCMAKE_BUILD_TYPE=Release \
	-DCMAKE_INSTALL_PREFIX="$DEPS" -DCMAKE_INSTALL_LIBDIR=lib -DLIBTYPE=STATIC \
	-DALSOFT_BACKEND_SDL2=ON -DALSOFT_REQUIRE_SDL2=ON -DALSOFT_BACKEND_OSS=OFF \
	-DALSOFT_BACKEND_WAVE=OFF -DALSOFT_UTILS=OFF -DALSOFT_EXAMPLES=OFF \
	-DALSOFT_INSTALL_CONFIG=OFF -DALSOFT_INSTALL_HRTF_DATA=OFF \
	-DALSOFT_INSTALL_AMBDEC_PRESETS=OFF -Wno-dev > "$WORK/openal.log" 2>&1
make -C "$WORK/openal" -j"$JOBS" install >> "$WORK/openal.log" 2>&1

# The game's own code, base and d3xp, is a library each beside the program.
# Without curl, which only downloads from servers.
cmake -B build -S neo -DCMAKE_BUILD_TYPE=Release \
	-DCMAKE_CXX_STANDARD_LIBRARIES="-lnetwork -lbe -lgcc_s" \
	-DCMAKE_DISABLE_FIND_PACKAGE_CURL=ON -DREPRODUCIBLE_BUILD=ON \
	-DOPENAL_INCLUDE_DIR="$DEPS/include" -DOPENAL_LIBRARY="$DEPS/lib/libopenal.a" \
	-Wno-dev > "$WORK/configure.log" 2>&1
make -C build -j"$JOBS" > "$WORK/build.log" 2>&1

# A game of Games', in its folder rather than apps/, without a Deskbar entry:
# Games alone shows it and starts it.
GAME=$STAGE$PREFIX/data/Games/games/dhewm3
APP=$GAME/dhewm3
mkdir -p "$GAME"
cp build/{dhewm3,base.so,d3xp.so} "$GAME/"
cp COPYING.txt "$GAME/LICENSE"
cp openal/COPYING "$GAME/LICENSE.OpenAL"

# With its signature, which SDL takes for the BApplication.
add_resources "$APP" dhewm3.rdef Icon.rdef

# Haiku has OpenGL in a package; air/OS in the system itself.
games_run
if [ "$ARCH" = x86_64 ]; then create_package games lib:libgl; else create_package games; fi
