#!/bin/bash
NAME=half_life VERSION=20261121 REVISION=6
SUMMARY="The science-fiction shooter, played on Xash3D FWGS"
DESCRIPTION="Plays Half-Life, the shooter, from the files of an installed copy: \
its rules, monsters and weapons, from Valve's SDK as FWGS keeps it for every \
processor. A game of Games', which starts it with the files it copied into its \
own folder."
LICENSE="Half-Life 1 SDK" COPYRIGHT="1996-2002 Valve LLC; 2016-2026 FWGS and hlsdk-portable contributors"
HOMEPAGE="https://github.com/FWGS/hlsdk-portable"
. "$(dirname "$0")/../lib.sh"

# waf, its source's own build, with the cross-compilers. It takes the system it
# runs on for the one it builds for, so Python says it is on Haiku.
waf() {
	CC="$TRIPLE-gcc --sysroot=/sysroot" CXX="$TRIPLE-g++ --sysroot=/sysroot" \
		AR="$TRIPLE-ar" STRIP="$TRIPLE-strip" LDFLAGS=-lgcc_s \
		python3 -c 'import runpy, sys; sys.platform = "haiku1"; runpy.run_path("waf", run_name="__main__")' "$@"
}

# Beside the engine, in its valve/ folder, where Xash3D looks for the game's
# libraries by the names library_suffix gives them on Haiku
# (dlls/hl_haiku_arm64.so): a copy of the game brings other systems' alone.
waf configure --prefix="$PREFIX/data/Games/games/xash3d" \
	--build-type=release > "$WORK/configure.log" 2>&1
waf build -j"$JOBS" > "$WORK/build.log" 2>&1
waf install --destdir="$STAGE" > "$WORK/install.log" 2>&1

add_license LICENSE
games_run
create_package games xash3d
