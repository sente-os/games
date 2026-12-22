#!/bin/bash
NAME=freetype VERSION=2.14.3 REVISION=1
SUMMARY="A font rendering library, to build Games' native games with"
DESCRIPTION="Draws their text, static: each game is linked with it, and needs \
nothing of this package to run."
LICENSE="FreeType" COPYRIGHT="1996-2026 David Turner, Robert Wilhelm and Werner Lemberg"
HOMEPAGE="https://freetype.org"
. "$(dirname "$0")/../lib.sh"

# Its CMake file names include/ for its headers, wherever they are put.
sed -i 's|INSTALL_INTERFACE:include/|INSTALL_INTERFACE:${CMAKE_INSTALL_INCLUDEDIR}/|' CMakeLists.txt
cmake_library -DBUILD_SHARED_LIBS=OFF -DCMAKE_POSITION_INDEPENDENT_CODE=ON \
	-DFT_DISABLE_HARFBUZZ=ON -DFT_DISABLE_BROTLI=ON -DFT_DISABLE_BZIP2=ON \
	-DFT_DISABLE_PNG=ON -DFT_DISABLE_ZLIB=ON
add_license docs/FTL.TXT
create_package
