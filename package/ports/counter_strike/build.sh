#!/bin/bash
NAME=counter_strike VERSION=20261207 REVISION=11
SUMMARY="The team shooter, played on Xash3D FWGS"
DESCRIPTION="Plays Counter-Strike, the team shooter, from the files of an \
installed copy of Half-Life: its rules, weapons and HUD, as FWGS's cs16-client \
rebuilds it for every processor, with bots to play against offline. A game of \
Games', which starts it with the files it copied into its own folder."
LICENSE="CS16Client" COPYRIGHT="2015-2026 Flying With Gauss, ReGameDLL_CS and YaPB contributors"
HOMEPAGE="https://github.com/FWGS/cs16-client"
. "$(dirname "$0")/../lib.sh"

# The bots' graphs of the official maps, which configure fetches, from a
# commit of their repository rather than its master; and Haiku where the
# game's code knew only Linux and macOS.
git apply "$REPO/packages/$NAME/haiku.patch"

# Beside the engine, in its cstrike/ folder, with the bots and cs16-client's
# own menu; extras.pk3 holds their files. The bots are without mbedtls, which
# they use only to download a map's graph: the official maps' are in the
# package.
GAMES=$PREFIX/data/Games/games/xash3d
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$GAMES" \
	-DMAINUI_USE_STB=ON -DYAPB_LTO=OFF -DYAPB_WITH_TLS=OFF \
	-DCMAKE_DISABLE_PRECOMPILE_HEADERS=ON > "$WORK/configure.log" 2>&1
# The graphs' script goes on when a download fails: a package without them
# would leave the bots lost on the official maps.
if grep "Failed to download" "$WORK/configure.log"; then exit 1; fi
cmake --build build -j"$JOBS" > "$WORK/build.log" 2>&1
DESTDIR="$STAGE" cmake --install build > "$WORK/install.log" 2>&1

# Games starts Counter-Strike as its own program: a copy of the engine's
# launcher named xash3d- and the game's folder, which it starts, with a
# signature of its own (xash3d's haiku.patch).
cp "$GAMES/xash3d" "$STAGE$GAMES/xash3d-cstrike"
add_resources "$STAGE$GAMES/xash3d-cstrike" counter_strike.rdef Icon.rdef

add_license LICENSE
games_run
create_package games xash3d
