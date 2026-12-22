#!/bin/bash
NAME=xonotic VERSION=0.8.6 REVISION=3
SUMMARY="A fast arena shooter"
DESCRIPTION="The engine of Xonotic, a free arena shooter, against bots or over \
the network: in a window or full screen, drawn with OpenGL on the GPU, which it \
needs. A game of Games', which starts it with the game's files, fetched from \
Xonotic's makers into its own folder."
LICENSE="GNU GPL v2" COPYRIGHT="1996-1997 id Software, Inc.; 2000-2023 Forest Hale and DarkPlaces contributors"
HOMEPAGE="https://xonotic.org"
. "$(dirname "$0")/../lib.sh"

# The sound files are Ogg Vorbis, which air/OS has no library for: linked in.
DEPS=$WORK/deps
for library in libogg libvorbis; do
	cmake -B "$WORK/$library" -S "deps/$library" -DCMAKE_BUILD_TYPE=Release \
		-DCMAKE_POLICY_VERSION_MINIMUM=3.5 -DCMAKE_INSTALL_PREFIX="$DEPS" \
		-DOGG_INCLUDE_DIR="$DEPS/include" -DOGG_LIBRARY="$DEPS/lib/libogg.a" \
		-DCMAKE_INSTALL_LIBDIR=lib -DCMAKE_INSTALL_INCLUDEDIR=include \
		-DBUILD_SHARED_LIBS=OFF -DBUILD_TESTING=OFF -DINSTALL_DOCS=OFF -Wno-dev
	make -C "$WORK/$library" -j"$JOBS" install
done > "$WORK/deps.log" 2>&1

# Its engine, DarkPlaces, as Xonotic's release has it. Our patch: Haiku among
# its platforms; the folder of the game's files as its argument; the player's
# own in ~/config/settings/xonotic; and its own image.h kept from the system's
# headers. Without the recording of video, which wants Theora, and CDs.
# Its makefile takes the machine it builds on for the one it builds for, so it
# is told: SSE is x86_64's alone, and the program is stripped here, not there.
SSE=0; [ "$ARCH" != x86_64 ] || SSE=1
git apply "$REPO/packages/$NAME/haiku.patch"
make sdl-release -j"$JOBS" DP_MAKE_TARGET=linux DP_MACHINE="$ARCH" DP_SSE=$SSE STRIP=: \
	DP_LINK_JPEG=dlopen DP_CDDA=disabled DP_VIDEO_CAPTURE=disabled \
	SDLCONFIG_UNIXCFLAGS="-I/sysroot$PREFIX/develop/headers/SDL2" \
	SDLCONFIG_UNIXCFLAGS_X11= \
	CFLAGS_EXTRA="-DLINK_TO_LIBVORBIS -I$DEPS/include" \
	LDFLAGS_LINUXSDL="-L$DEPS/lib -lvorbisfile -lvorbis -logg -lz -lSDL2 -lgame -ldevice -lmedia -lGL -lnetwork -lbe -lstdc++ -lgcc_s" \
	> "$WORK/build.log" 2>&1
strip darkplaces-sdl

# A game of Games', in its folder rather than apps/, without a Deskbar entry:
# Games alone shows it and starts it. The engine knows the game by its
# program's name.
GAME=$STAGE$PREFIX/data/Games/games/xonotic
mkdir -p "$GAME"
cp darkplaces-sdl "$GAME/xonotic"

# With its signature, which SDL takes for the BApplication.
add_resources "$GAME/xonotic" xonotic.rdef Icon.rdef

# Haiku has OpenGL in a package; air/OS in the system itself.
games_run
if [ "$ARCH" = x86_64 ]; then create_package games lib:libgl; else create_package games; fi
