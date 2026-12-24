#!/bin/bash
NAME=games VERSION=0.6.5 REVISION=1
SUMMARY="A game library and launcher"
DESCRIPTION="Games is the home for everything you play on Haiku. Install free \
games, play a growing list of PC classics from your own copies, and keep your \
console games in the same library."
LICENSE="MIT;MPL v2.0" COPYRIGHT="2026 Sente"
HOMEPAGE="https://github.com/sente-os/games https://getsente.io"
. "$(dirname "$0")/../lib.sh"

# Run from sente-os/packages, which has lib.sh: this folder is its
# packages/games, and this repository its src/games.
#
# Two programs. The library, in OCaml, in apps/. The player, which plays each
# game and holds the Controls window, in Games' data, where no menu shows it:
# libmedia for its sound, libdevice for game pads, libtranslation for the
# controllers' pictures.
ocaml_program bin/main.exe apps/Games Games.rdef Icon.rdef

cxx_program src data/Games/Player Player.rdef -std=c++17 Player.cpp Emulator.cpp \
	Hardware.cpp GameWindow.cpp GameView.cpp Input.cpp ControlsWindow.cpp \
	ControllerView.cpp Library.cpp Attributes.cpp Systems.cpp Log.cpp \
	-lbe -lmedia -ldevice -ltranslation

# The game database, from OpenVGDB by scripts/openvgdb.sh, the
# controllers' pictures, by scripts/controllers.sh, the consoles' icons, by
# scripts/consoles.sh, with HaikuDepot's mark of a native package for the
# native games, the player's icons' licence, by scripts/icons.py, and the
# wallpaper, behind the name of a game with no picture.
cd "$REPO/packages/games/src"
cp -R data/background.jpg data/games.tsv data/controllers data/consoles data/native.hvif \
	data/icons.txt "$STAGE$PREFIX/data/Games/"

# Sente's repository for this system, which Games sets up the first time it
# runs without it: its emulators and PC games come from there, however Games
# itself was installed.
# $REPOSITORY is its folder there, as in airos/arm64, which the build names for
# each system it builds for.
echo "https://pkg.getsente.io/$REPOSITORY" > "$STAGE$PREFIX/data/Games/repository"

deskbar_menu Games
# The emulators are packages of their own (ports/), released beside Games and
# installed from its library.
# It installs through Package Kit's private classes, whose layout is the
# system's it is built against: an older one refuses it.
create_package "haiku >= $(cat $PREFIX/lib/haiku_version)"
