#!/bin/bash
NAME=sdl2_image VERSION=2.8.12 REVISION=4
SUMMARY="Image loading for SDL 2, to build Games' native games with"
DESCRIPTION="Reads their pictures, static: each game is linked with \
it, and needs nothing of this package to run."
LICENSE="Zlib" COPYRIGHT="1997-2025 Sam Lantinga"
HOMEPAGE="https://github.com/libsdl-org/SDL_image"
. "$(dirname "$0")/../lib.sh"

# PNG and JPEG by the stb_image it carries, VENDORED so that what links with it
# looks for no other; without the formats that need a library of their own.
cmake_library -DBUILD_SHARED_LIBS=OFF -DSDL2IMAGE_DEPS_SHARED=OFF \
	-DSDL2IMAGE_VENDORED=ON -DSDL2IMAGE_SAMPLES=OFF -DSDL2IMAGE_BACKEND_STB=ON \
	-DSDL2IMAGE_AVIF=OFF -DSDL2IMAGE_JXL=OFF -DSDL2IMAGE_TIF=OFF -DSDL2IMAGE_WEBP=OFF
create_package
