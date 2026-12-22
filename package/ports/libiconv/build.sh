#!/bin/bash
NAME=libiconv VERSION=1.18 REVISION=1
SUMMARY="A character set converter, to build Games' native games with"
DESCRIPTION="Converts text between encodings, static: a game is linked with \
it, and needs nothing of this package to run."
LICENSE="GNU LGPL v2.1" COPYRIGHT="1999-2024 Free Software Foundation, Inc."
HOMEPAGE="https://www.gnu.org/software/libiconv/"
. "$(dirname "$0")/../lib.sh"

configure --prefix=$PREFIX --libdir=$PREFIX/develop/lib \
	--includedir=$PREFIX/develop/headers --disable-shared --enable-static \
	--with-pic --disable-nls > "$WORK/configure.log" 2>&1
make lib/localcharset.h > "$WORK/build.log" 2>&1
make -C lib -j"$JOBS" >> "$WORK/build.log" 2>&1
DEVELOP=$STAGE$PREFIX/develop
mkdir -p "$DEVELOP/lib" "$DEVELOP/headers"
cp lib/.libs/libiconv.a "$DEVELOP/lib/"
cp include/iconv.h.inst "$DEVELOP/headers/iconv.h"
create_package
