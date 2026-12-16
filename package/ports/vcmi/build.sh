#!/bin/bash
NAME=vcmi VERSION=1.7.5 REVISION=9
SUMMARY="VCMI, an open engine for Heroes of Might and Magic III"
DESCRIPTION="Plays Heroes of Might and Magic III, with its expansions, from the \
files of an installed copy: in a window or full screen, at any resolution. A \
game of Games', which starts it with the files it copied into its own \
folder."
CATEGORIES="games"
LICENSE="GNU GPL v2" COPYRIGHT="2007-2026 VCMI team"
HOMEPAGE="https://vcmi.eu"
. "$(dirname "$0")/../lib.sh"

# Haiku's folders for its settings and cache, the folder of Heroes III's files
# Games gives as its argument for its data and saves, its own files found
# from its program's folder rather than the one it was built for, so its
# package can install it anywhere, --windowed and --fullscreen, which set
# whether it plays in a window, as Games is set, no libexecinfo,
# which HaikuPorts' Haiku has and air/OS lacks, and nothing of VCMI calls, a
# renderer without vsync when none has it (SDL's software one), SDL's choice
# of renderer rather than OpenGL by name, which SDL makes even where only the
# processor draws it, and a window rather than the whole screen
# at first, at Heroes III's own 800x600, as Games' other games.
git apply "$REPO/packages/$NAME/haiku.patch"

# The SDL libraries as their own CMake files have them, linked in.
rm cmake_modules/FindSDL2*.cmake
for library in SDL2:SDL2-static:SDL2 SDL2_image:SDL2_image-static:Image \
	SDL2_mixer:SDL2_mixer-static:Mixer SDL2_ttf:SDL2_ttf-static:TTF; do
	IFS=: read -r package target name <<< "$library"
	cat > "cmake_modules/Find$package.cmake" <<CMAKE
find_package($package CONFIG REQUIRED)
if(NOT TARGET SDL2::$name)
  add_library(SDL2::$name INTERFACE IMPORTED)
  set_target_properties(SDL2::$name PROPERTIES
    INTERFACE_LINK_LIBRARIES $package::$target)
endif()
CMAKE
done

# A game of Games', in its folder rather than bin/ and lib/: the client,
# its library and AIs, and its own data, found by the absolute paths VCMI
# builds in. Without the Qt launcher and editor, videos (FFmpeg has no
# headers on air/OS), the machine-learned AI, Lua, the lobby and a dedicated
# server: single player runs its server in the client.
GAME=data/Games/games/vcmi
cmake -B build -S . -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=$PREFIX \
	-DBIN_DIR=$GAME -DLIB_DIR=$GAME/lib -DDATA_DIR=$GAME/data \
	-DCMAKE_C_FLAGS="-DUSE_FILE32API" -DCMAKE_CXX_FLAGS="-D_GNU_SOURCE" \
	-DENABLE_LAUNCHER=OFF -DENABLE_EDITOR=OFF -DENABLE_SERVER=OFF \
	-DENABLE_LOBBY=OFF -DENABLE_VIDEO=OFF -DENABLE_MMAI=OFF -DENABLE_LUA=OFF \
	-DENABLE_ERM=OFF -DENABLE_DISCORD=OFF -DENABLE_TEST=OFF \
	-DENABLE_TRANSLATIONS=OFF -DENABLE_INNOEXTRACT=OFF -DENABLE_GITVERSION=OFF \
	-DENABLE_PCH=OFF -DENABLE_COLORIZED_COMPILER_OUTPUT=OFF \
	-DFORCE_BUNDLED_FL=ON -DBUILD_SHARED_LIBS=ON -Wno-dev > "$WORK/configure.log" 2>&1
make -C build -j"$JOBS" > "$WORK/build.log" 2>&1
make -C build install DESTDIR="$STAGE" > "$WORK/install.log" 2>&1
rm -rf "$STAGE$PREFIX/share"  # its .desktop file and icons, for Linux
rm "$STAGE$PREFIX/$GAME/vcmibuilder"  # a shell script for Linux's installers
# Boost and oneTBB, which its libraries share, beside them.
cp -P $PREFIX/develop/lib/lib{boost_*,tbb}.so.* "$STAGE$PREFIX/$GAME/lib/"

# With its signature, which SDL takes for the BApplication, so Games finds it
# running.
add_resources "$STAGE$PREFIX/$GAME/vcmiclient" vcmi.rdef

# Haiku has OpenGL in a package; air/OS in the system itself.
if [ "$ARCH" = x86_64 ]; then create_package games lib:libgl; else create_package games; fi
