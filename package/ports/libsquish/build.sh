#!/bin/bash
NAME=libsquish VERSION=1.15 REVISION=4
SUMMARY="A texture compression library, to build Games' native games with"
DESCRIPTION="Packs their textures, static: each game is linked with \
it, and needs nothing of this package to run."
LICENSE="MIT" COPYRIGHT="2006 Simon Brown, 2012-2015 libsquish contributors"
HOMEPAGE="https://sourceforge.net/projects/libsquish/"
. "$(dirname "$0")/../lib.sh"

cat > CMakeLists.txt <<'CMAKE'
cmake_minimum_required(VERSION 3.16)
project(squish CXX)
add_library(squish STATIC alpha.cpp clusterfit.cpp colourblock.cpp colourfit.cpp
  colourset.cpp maths.cpp rangefit.cpp singlecolourfit.cpp squish.cpp)
set_target_properties(squish PROPERTIES POSITION_INDEPENDENT_CODE ON)
install(TARGETS squish ARCHIVE DESTINATION develop/lib)
install(FILES squish.h DESTINATION develop/headers)
CMAKE
cmake_library
create_package
