#!/bin/bash
NAME=lovat VERSION=0.2.0 REVISION=1
SUMMARY="A Commandos: Behind Enemy Lines engine"
DESCRIPTION="Plays Commandos: Behind Enemy Lines, with its training, films and \
saved games, from the files of an installed copy: in a window or full screen. A \
game of Games', which starts it with the files it copied into its own folder."
LICENSE="MIT" COPYRIGHT="2026 Sente"
HOMEPAGE="https://getsente.io"
. "$(dirname "$0")/../lib.sh"

# Our own engine, in OCaml, from a release of its repository, as the others are
# from their authors'.
#
# No pkg-config here knows of Haiku's libraries, so it is told where SDL is: a
# static library, part of which is in C++.
develop=/sysroot$PREFIX/develop
export SDL2_CFLAGS="-I$develop/headers -I$develop/headers/SDL2"
SDL2_LIBS="-L$develop/lib $(sed -n 's/^Libs\(.private\)\{0,1\}://p' \
	"$develop/lib/pkgconfig/sdl2.pc" | sed 's/-L[^ ]*//g; s/-Wl,-rpath[^ ]*//g' | tr '\n' ' ') -lstdc++"
export SDL2_LIBS

# Where Games looks for its native games: it is in no menu of its own.
ocaml_program bin/lovat.exe data/Games/games/lovat/Lovat Lovat.rdef Icon.rdef

games_run
create_package games
