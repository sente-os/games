#!/bin/bash
NAME=ioquake3 VERSION=1.36_20261104 REVISION=2
SUMMARY="ioquake3, an engine for Quake III Arena"
DESCRIPTION="Plays Quake III Arena and Team Arena, the arena shooters, from the \
files of an installed copy: in a window or full screen, alone against bots or \
over the network. A game of Games', which starts it with the files it copied \
into its own folder."
CATEGORIES="games"
LICENSE="GNU GPL v2" COPYRIGHT="1999-2005 id Software, Inc.; 2005-2026 ioquake3 contributors"
HOMEPAGE="https://ioquake3.org"
. "$(dirname "$0")/../lib.sh"

# The main branch's last commit, as its last release is of 2009. Our patch:
# Haiku among its platforms; its window as Games is set, 800x600 at first, and
# full screen at the screen's own size, as a change of mode leaves a window
# here; the folder of Quake III's files as its argument; the game's own code
# found beside its program; and its errors in an alert of Haiku's.
git apply "$REPO/packages/$NAME/haiku.patch"

# SDL as its own CMake file has it, linked in, and C++, which its part for
# Haiku is in.
cat > cmake/FindSDL2.cmake <<'CMAKE'
find_package(SDL2 CONFIG REQUIRED)
set(SDL2_LIBRARIES SDL2::SDL2-static stdc++ gcc_s)
CMAKE

# Its OpenGL 1 renderer alone, as the other wants 3.2 of what the Pi 4 has
# 3.1, inside the program. The game's own code, cgame, qagame and ui, is
# compiled for the processor, as ioquake3 only interprets the copy's on arm64;
# a pure server has it run the copy's all the same. Without OpenAL, voice chat
# and the download of maps from servers.
cmake -B build -S . -DCMAKE_BUILD_TYPE=Release \
	-DCMAKE_C_STANDARD_LIBRARIES="-lnetwork -lbe" \
	-DBUILD_SERVER=OFF -DBUILD_RENDERER_GL2=OFF -DUSE_RENDERER_DLOPEN=OFF \
	-DBUILD_GAME_QVMS=OFF -DUSE_OPENAL=OFF -DUSE_HTTP=OFF -DUSE_VOIP=OFF \
	-DUSE_MUMBLE=OFF -DUSE_CODEC_OPUS=OFF -Wno-dev > "$WORK/configure.log" 2>&1
make -C build -j"$JOBS" > "$WORK/build.log" 2>&1

# A game of Games', in its folder rather than apps/, without a Deskbar entry:
# Games alone shows it and starts it.
GAME=$STAGE$PREFIX/data/Games/games/ioquake3
APP=$GAME/ioquake3
mkdir -p "$GAME"
cp -R build/Release/{ioquake3,baseq3,missionpack} "$GAME/"

# With its signature, which SDL takes for the BApplication.
add_resources "$APP" ioquake3.rdef

# Haiku has OpenGL in a package; air/OS in the system itself.
if [ "$ARCH" = x86_64 ]; then create_package games lib:libgl; else create_package games; fi
