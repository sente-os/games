#!/bin/bash
NAME=sdl2_ttf VERSION=2.24.0 REVISION=4
SUMMARY="TrueType fonts for SDL 2, to build Games' native games with"
DESCRIPTION="Draws their text, static: each game is linked with \
it, and needs nothing of this package to run."
LICENSE="Zlib" COPYRIGHT="1997-2025 Sam Lantinga"
HOMEPAGE="https://github.com/libsdl-org/SDL_ttf"
. "$(dirname "$0")/../lib.sh"

# Without HarfBuzz, which only complex scripts need.
cmake_library -DBUILD_SHARED_LIBS=OFF -DSDL2TTF_VENDORED=OFF \
	-DSDL2TTF_SAMPLES=OFF -DSDL2TTF_HARFBUZZ=OFF
create_package
