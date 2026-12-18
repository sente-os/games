#!/bin/bash
NAME=xash3d VERSION=0.21_20261206 REVISION=11
SUMMARY="Xash3D FWGS, an open engine for Half-Life"
DESCRIPTION="Plays Half-Life and the games made on its engine from the files \
of an installed copy, drawn with OpenGL on the GPU where there is one, and by \
the processor elsewhere. The engine of Games' Half-Life and Counter-Strike, \
which are installed with it."
LICENSE="GNU GPL v3" COPYRIGHT="2011-2026 Uncle Mike, FWGS and Xash3D FWGS contributors"
HOMEPAGE="https://github.com/FWGS/xash3d-fwgs"
. "$(dirname "$0")/../lib.sh"

# Haiku's case where the engine finds its own path; libogg's 64-bit type as
# the engine has it; the folder Games gives, the game's files, as the engine's
# base, with the game's libraries in the read-only one beside it; a copy of the
# launcher named xash3d-<game> starting <game>, through YaPB's bots when the
# game's dlls/ has them; mbedTLS without the AES instructions the Raspberry Pi
# 4 lacks; software, where there is no GPU, said in the console rather than a
# box and not kept as the renderer to start with; and the build's date, which
# waf reads from a history our source has not.
git apply "$REPO/packages/$NAME/haiku.patch"
DATE=${VERSION#*_}
export XASH_COMMIT_DATE="${DATE:0:4}-${DATE:4:2}-${DATE:6:2}"

# A game of Games', in its folder rather than apps/, without a Deskbar entry.
# half_life puts the game's libraries in its valve/, counter_strike in cstrike/.
GAMES=$PREFIX/data/Games/games/xash3d

# waf, its source's own build, with the cross-compilers. It takes the system it
# runs on for the one it builds for, so Python says it is on Haiku.
waf() {
	CC="$TRIPLE-gcc --sysroot=/sysroot" CXX="$TRIPLE-g++ --sysroot=/sysroot" \
		AR="$TRIPLE-ar" STRIP="$TRIPLE-strip" LDFLAGS=-lgcc_s \
		python3 -c 'import runpy, sys; sys.platform = "haiku1"; runpy.run_path("waf", run_name="__main__")' "$@"
}

# SDL as waf asks for it, linked in: the library is static, and the engine,
# which alone calls it, is in C, so it names what SDL is linked with.
cat > "$WORK/sdl2-config" <<CONFIG
#!/bin/sh
echo "-I$PREFIX/develop/headers/SDL2 -L$PREFIX/develop/lib -lSDL2 -lbe -lgame -ldevice -lmedia -lGL -lnetwork -lstdc++ -lgcc_s"
CONFIG
chmod +x "$WORK/sdl2-config"

# Two renderers: OpenGL, tried first, on a GPU alone; and software, far faster
# than Mesa's on the processor. Its libraries are built from 3rdparty/, as
# Haiku has none of them but zlib.
SDLCONFIG="$WORK/sdl2-config" waf configure --prefix="$GAMES" --enable-soft \
	--enable-bundled-deps --enable-stbtt --build-type=release > "$WORK/configure.log" 2>&1
waf build -j"$JOBS" > "$WORK/build.log" 2>&1
waf install --destdir="$STAGE" > "$WORK/install.log" 2>&1

# With its signature, which SDL takes for the BApplication, so Games finds it
# running.
add_resources "$STAGE$GAMES/xash3d" xash3d.rdef Icon.rdef

# Haiku has OpenGL in a package; air/OS in the system itself.
if [ "$ARCH" = x86_64 ]; then create_package games lib:libgl; else create_package games; fi
