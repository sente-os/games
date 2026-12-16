#!/bin/bash
NAME=julius VERSION=1.8.0 REVISION=7
SUMMARY="Julius, an open engine for Caesar III"
DESCRIPTION="Plays Caesar III, the city-building game of ancient Rome, from the \
files of an installed copy: in a window or full screen, at any resolution. A game \
of Games', which starts it with the files it copied into its own folder."
CATEGORIES="games"
LICENSE="GNU AGPL v3" COPYRIGHT="2018-2025 Bianca van Schaik and Julius contributors"
HOMEPAGE="https://github.com/bvschaik/julius"
. "$(dirname "$0")/../lib.sh"

# Our patch: Haiku's own file panel where other systems ask zenity or kdialog
# for the Caesar III folder. Upstream's CMake finds shared SDL libraries
# alone, so its sources are built here, all but the other platforms'.
git apply "$REPO/packages/$NAME/haiku.patch"
sed -e "s/@PROJECT_VERSION_MAJOR@.@PROJECT_VERSION_MINOR@.@PROJECT_VERSION_PATCH@/$VERSION/" \
	-e 's/@VERSION_REVISION@//' gen/version.c.in > src/platform/version.c
cat > CMakeLists.txt <<'CMAKE'
cmake_minimum_required(VERSION 3.16)
project(julius C CXX)
find_package(SDL2 REQUIRED)
find_package(SDL2_mixer REQUIRED)
file(GLOB_RECURSE SOURCES src/*.c src/platform/haiku/*.cpp)
list(FILTER SOURCES EXCLUDE REGEX "src/platform/(android|emscripten|ios|switch|vita)/")
foreach(name png pngerror pngmem pngset pngwio pngwrite pngwutil)
  list(APPEND SOURCES ext/png/${name}.c)
endforeach()
foreach(name adler32 crc32 deflate trees zutil)
  list(APPEND SOURCES ext/zlib/${name}.c)
endforeach()
add_executable(Julius ${SOURCES})
set_target_properties(Julius PROPERTIES C_STANDARD 99 LINKER_LANGUAGE CXX)
target_include_directories(Julius PRIVATE src)
target_include_directories(Julius SYSTEM PRIVATE ext ext/png)
target_link_libraries(Julius SDL2_mixer::SDL2_mixer-static SDL2::SDL2-static be tracker)
CMAKE
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release > "$WORK/configure.log" 2>&1
cmake --build build -j "$JOBS" > "$WORK/build.log" 2>&1

# In Games' folder rather than apps/, with no entry in Deskbar: Games alone
# shows it, and starts it with the folder of Caesar III's files.
APP=$STAGE$PREFIX/data/Games/games/julius/Julius
mkdir -p "$(dirname "$APP")"
cp build/Julius "$APP"
add_resources "$APP" Julius.rdef

add_license LICENSE.txt
# Haiku has OpenGL in a package; air/OS in the system itself.
if [ "$ARCH" = x86_64 ]; then create_package games lib:libgl; else create_package games; fi
