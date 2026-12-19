#!/bin/bash
NAME=d2decomp VERSION=0.18.0 REVISION=1
SUMMARY="D2Decomp, an open engine for Diablo II"
DESCRIPTION="Plays Diablo II with its expansion, Lord of Destruction, from the \
files of an installed copy: in a window or full screen. A game of Games', which \
starts it with the files it copied into its own folder."
LICENSE="GNU GPL v3" COPYRIGHT="2026 the D2Decomp contributors"
HOMEPAGE="https://github.com/psi29a/d2decomped"
. "$(dirname "$0")/../lib.sh"

# Our patch: settings in Haiku's folder, characters in the Save folder of the
# game's own files, where the original keeps them, --windowed and --fullscreen,
# as Games is set, the folder of those files as its argument, and what to do
# about a copy older than 1.14d said without the launcher, which is Qt's and
# left out.
# It also closes its sound before SDL, which OpenAL plays through: closed after,
# the game crashed each time it quit.
git apply "$REPO/packages/$NAME/haiku.patch"

# The version it gives itself, from git where there is one.
echo "v$VERSION" > VERSION

# What it is linked with, and air/OS lacks: OpenAL, which plays through SDL.
DEPS=$WORK/deps
cmake -B "$WORK/openal" -S openal -DCMAKE_BUILD_TYPE=Release \
	-DCMAKE_INSTALL_PREFIX="$DEPS" -DCMAKE_INSTALL_LIBDIR=lib -DLIBTYPE=STATIC \
	-DALSOFT_BACKEND_SDL3=ON -DALSOFT_REQUIRE_SDL3=ON -DALSOFT_BACKEND_OSS=OFF \
	-DALSOFT_BACKEND_WAVE=OFF -DALSOFT_UTILS=OFF -DALSOFT_EXAMPLES=OFF \
	-DALSOFT_INSTALL_CONFIG=OFF -DALSOFT_INSTALL_HRTF_DATA=OFF \
	-DALSOFT_INSTALL_AMBDEC_PRESETS=OFF -Wno-dev > "$WORK/openal.log" 2>&1
make -C "$WORK/openal" -j"$JOBS" install >> "$WORK/openal.log" 2>&1

# The game alone. StormLib, CLI11 and an FFmpeg of Bink alone, for its films,
# are built into it from the sources above, not fetched.
cmake -B build -S . -DCMAKE_BUILD_TYPE=Release -DD2D_GAME_ONLY=ON -DD2D_WERROR=OFF \
	-DD2D_CCACHE=OFF -DD2D_BUNDLED_STORMLIB=ON \
	-DFETCHCONTENT_SOURCE_DIR_STORMLIB="$PWD/stormlib" \
	-DFETCHCONTENT_SOURCE_DIR_CLI11="$PWD/cli11" \
	-DD2D_FFMPEG_SOURCE_DIR="$PWD/ffmpeg" \
	-DOPENAL_INCLUDE_DIR="$DEPS/include" -DOPENAL_LIBRARY="$DEPS/lib/libopenal.a" \
	-Wno-dev > "$WORK/configure.log" 2>&1
# Three at a time at most: its files take over a gigabyte each to compile.
make -C build -j"$((JOBS < 3 ? JOBS : 3))" d2d > "$WORK/build.log" 2>&1

# A game of Games', in its folder rather than apps/, without a Deskbar entry:
# Games alone shows it and starts it.
GAME=$STAGE$PREFIX/data/Games/games/d2decomp
APP=$GAME/D2Decomp
mkdir -p "$GAME"
cp build/apps/d2d/d2d "$APP"
strip --strip-debug "$APP"
cp LICENSE README.md "$GAME/"
cp openal/COPYING "$GAME/LICENSE.OpenAL"
cp stormlib/LICENSE "$GAME/LICENSE.StormLib"
cp cli11/LICENSE "$GAME/LICENSE.CLI11"
cp ffmpeg/COPYING.LGPLv2.1 "$GAME/LICENSE.FFmpeg"

# With its signature, which SDL takes for the BApplication.
add_resources "$APP" D2Decomp.rdef Icon.rdef

create_package games
