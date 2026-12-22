#!/bin/bash
NAME=minizip VERSION=1.3.1 REVISION=4
SUMMARY="A zip archive library, to build Games' native games with"
DESCRIPTION="Reads their archives, static: each game is linked with \
it, and needs nothing of this package to run."
LICENSE="Zlib" COPYRIGHT="1998-2010 Gilles Vollant, 2009-2010 Mathias Svensson"
HOMEPAGE="https://www.winimage.com/zLibDll/minizip.html"
. "$(dirname "$0")/../lib.sh"

# Its own build makes commands alone. Haiku's fopen is of 64 bits already, and
# it has no fopen64.
cat > CMakeLists.txt <<'CMAKE'
cmake_minimum_required(VERSION 3.16)
project(minizip C)
add_library(minizip STATIC contrib/minizip/ioapi.c contrib/minizip/unzip.c
  contrib/minizip/zip.c contrib/minizip/mztools.c)
set_target_properties(minizip PROPERTIES POSITION_INDEPENDENT_CODE ON)
target_compile_definitions(minizip PRIVATE USE_FILE32API)
install(TARGETS minizip ARCHIVE DESTINATION develop/lib)
file(GLOB HEADERS contrib/minizip/*.h)
install(FILES ${HEADERS} DESTINATION develop/headers/minizip)
CMAKE
cmake_library
create_package
