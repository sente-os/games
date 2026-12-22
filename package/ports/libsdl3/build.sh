#!/bin/bash
NAME=libsdl3 VERSION=3.4.22 REVISION=1
SUMMARY="A multimedia library, version 3, to build Games' native games with"
DESCRIPTION="The library their screen, sound and controls go through, static: \
each game is linked with it, and needs nothing of this package to run."
LICENSE="Zlib" COPYRIGHT="1997-2026 Sam Lantinga"
HOMEPAGE="https://www.libsdl.org"
. "$(dirname "$0")/../lib.sh"

# Our patch, what libsdl2's does for a game drawn by the processor: frames put
# on the screen before the program draws the next, the display's modes in
# points, as air/OS's scaled windows are measured, and a window kept on the
# screen, its framebuffer never smaller than it, and closed on its own thread,
# as Haiku R1/beta6 can hang a program that closes it from another. Without
# OpenGL, which libsdl2's patch has and no game on SDL 3 asks for yet.
git apply "$REPO/packages/$NAME/haiku.patch"
cmake_library -DSDL_SHARED=OFF -DSDL_STATIC=ON -DCMAKE_POSITION_INDEPENDENT_CODE=ON \
	-DSDL_TEST_LIBRARY=OFF -DSDL_TESTS=OFF -DSDL_EXAMPLES=OFF -DSDL_INSTALL_DOCS=OFF \
	-DSDL_OPENGL=OFF -DSDL_OPENGLES=OFF -DSDL_VULKAN=OFF -DSDL_GPU=OFF \
	-DSDL_HIDAPI=OFF -DSDL_CAMERA=OFF
rm -rf "$STAGE$PREFIX/data/licenses"  # Haiku has Zlib's
create_package
