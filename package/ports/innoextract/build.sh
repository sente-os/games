#!/bin/bash
NAME=innoextract VERSION=1.10_20250206 REVISION=1
SUMMARY="Unpacks installers for Windows made with Inno Setup"
DESCRIPTION="Takes the files out of an installer for Windows made with Inno \
Setup, as GOG's are, without running it. Games unpacks with it the installer \
of a PC game you own."
LICENSE="Zlib" COPYRIGHT="2011-2020 Daniel Scharrer"
HOMEPAGE="https://constexpr.org/innoextract/"
. "$(dirname "$0")/../lib.sh"

# From the main branch, as its last release, of 2020, reads no installer made
# with a later Inno Setup than 6.0, and GOG makes them with later ones.
#
# HaikuPorts' patches to Boost, those to the libraries it is built with.
(cd boost && patch -p1 < "$REPO/packages/$NAME/haiku.patch")

# All it is built with is linked in, so that it needs the system alone. Boost's
# builder runs here, and compiles zlib and bzip2 into its streams.
DEPS=$WORK/deps
cmake -B "$WORK/xz" -S xz -DCMAKE_BUILD_TYPE=Release \
	-DCMAKE_INSTALL_PREFIX="$DEPS" -DCMAKE_INSTALL_LIBDIR=lib \
	-DBUILD_SHARED_LIBS=OFF -DBUILD_TESTING=OFF -Wno-dev > "$WORK/xz.log" 2>&1
make -C "$WORK/xz" -j"$JOBS" install >> "$WORK/xz.log" 2>&1
case $ARCH in arm64) cpu=arm ;; *) cpu=x86 ;; esac
(
	cd boost
	./bootstrap.sh --without-icu
	echo "using gcc : haiku : $TRIPLE-g++ --sysroot=/sysroot ;" > user-config.jam
	./b2 -q -j"$JOBS" --user-config=user-config.jam toolset=gcc-haiku \
		target-os=haiku architecture=$cpu address-model=64 binary-format=elf \
		variant=release link=static runtime-link=shared threading=multi pch=off \
		-sZLIB_SOURCE="$SRC/zlib" -sBZIP2_SOURCE="$SRC/bzip2" -sNO_LZMA=1 -sNO_ZSTD=1 \
		--layout=system --with-date_time --with-filesystem --with-iostreams \
		--with-program_options --with-system --prefix="$DEPS" install
) > "$WORK/boost.log" 2>&1

# Boost's system library is in its headers alone since 1.89.
sed -i '/^find_package(Boost REQUIRED COMPONENTS/,/^)/{/^\tsystem$/d;}' CMakeLists.txt

# Its own conversion of the installer's text, rather than iconv's. Haiku's
# headers have timegm for GNU's source alone.
cmake -B build -S . -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=$PREFIX \
	-DCMAKE_INSTALL_MANDIR=documentation/man \
	-DCMAKE_PREFIX_PATH="$DEPS" -DCMAKE_FIND_ROOT_PATH="$DEPS" \
	-DLZMA_USE_STATIC_LIBS=ON -DBoost_USE_STATIC_LIBS=ON -DZLIB_USE_STATIC_LIBS=ON \
	-DBZip2_USE_STATIC_LIBS=ON \
	-DZLIB_LIBRARY="$DEPS/lib/libboost_zlib.a" -DZLIB_INCLUDE_DIR="$SRC/zlib" \
	-DBZIP2_LIBRARIES="$DEPS/lib/libboost_bzip2.a" -DBZIP2_INCLUDE_DIR="$SRC/bzip2" \
	-DCMAKE_CXX_FLAGS=-D_GNU_SOURCE -DWITH_CONV=builtin -DUSE_LTO=OFF -DUSE_LD=default \
	-DBUILD_TESTS=OFF -Wno-dev > "$WORK/configure.log" 2>&1
make -C build -j"$JOBS" > "$WORK/build.log" 2>&1
make -C build install DESTDIR="$STAGE" > "$WORK/install.log" 2>&1
strip "$STAGE$PREFIX/bin/innoextract"
create_package
