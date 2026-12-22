#!/bin/bash
NAME=sdl2_mixer VERSION=2.8.2 REVISION=5
SUMMARY="Sound mixing for SDL 2, to build Games' native games with"
DESCRIPTION="Plays their sounds and music, static: each game is linked with \
it, and needs nothing of this package to run."
LICENSE="Zlib" COPYRIGHT="1997-2025 Sam Lantinga"
HOMEPAGE="https://github.com/libsdl-org/SDL_mixer"
. "$(dirname "$0")/../lib.sh"

# Only the decoders it carries in its own source (stb_vorbis, minimp3 and
# dr_flac), so a game needs no other library.
cmake_library -DBUILD_SHARED_LIBS=OFF -DSDL2MIXER_SAMPLES=OFF -DSDL2MIXER_CMD=OFF \
	-DSDL2MIXER_MOD=OFF -DSDL2MIXER_MIDI=OFF -DSDL2MIXER_OPUS=OFF \
	-DSDL2MIXER_WAVPACK=OFF -DSDL2MIXER_VORBIS=STB
create_package
