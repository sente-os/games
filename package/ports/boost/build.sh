#!/bin/bash
NAME=boost VERSION=1.90.0 REVISION=4
SUMMARY="C++ libraries, to build Games' native games with"
DESCRIPTION="C++ libraries: a game that uses them carries them in its own \
folder, and needs nothing of this package to run."
LICENSE="Boost v1.0" COPYRIGHT="1998-2025 Boost contributors"
HOMEPAGE="https://www.boost.org"
. "$(dirname "$0")/../lib.sh"

# HaikuPorts' patches: Boost's platform config for Haiku, and the locale,
# filesystem and process sources Haiku's POSIX gaps break.
git apply "$REPO/packages/$NAME/haiku.patch"

# Only the libraries a game links with; every header is installed. Locale
# converts text with iconv rather than ICU. Its builder runs here.
./bootstrap.sh --without-icu > "$WORK/configure.log" 2>&1
echo "using gcc : haiku : $TRIPLE-g++ --sysroot=/sysroot ;" > user-config.jam
case $ARCH in arm64) cpu=arm ;; *) cpu=x86 ;; esac
DEVELOP=$STAGE$PREFIX/develop
./b2 -q -j"$JOBS" --user-config=user-config.jam toolset=gcc-haiku target-os=haiku \
	architecture=$cpu address-model=64 binary-format=elf variant=release \
	link=shared runtime-link=shared threading=multi pch=off \
	boost.locale.icu=off boost.locale.iconv=on \
	--with-atomic --with-date_time --with-filesystem --with-locale \
	--with-program_options --with-system --with-thread \
	--prefix="$DEVELOP" --libdir="$DEVELOP/lib" --includedir="$DEVELOP/headers" \
	install > "$WORK/build.log" 2>&1
add_license LICENSE_1_0.txt
create_package
