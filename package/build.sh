#!/bin/bash
NAME=games VERSION=0.4 REVISION=44
SUMMARY="Games, which plays console and PC games"
DESCRIPTION="Plays Mega Drive, Master System and Game Gear games with the \
Genesis Plus GX emulator, NES games with FCEUmm and Nintendo 64 games with \
Mupen64Plus-Next, from a library of their covers and descriptions: in a window \
or full screen, from the keyboard or game pads such as the PlayStation 4 \
controller, each button set in its Controls window. The library offers the \
PC games of Sente's repository, such as Caesar III, each with its page and \
installed from it, its settings the emulators, and writes each game's \
details on its file, for Tracker's columns and queries."
CATEGORIES="games"
LICENSE="MIT;MPL v2.0" COPYRIGHT="2026 Sente"
HOMEPAGE="https://getsente.io"
. "$(dirname "$0")/../lib.sh"

# Run on Haiku from sente-os/packages, which has lib.sh: this folder is its
# packages/games, and this repository its src/games.
#
# Two programs. The library, in OCaml, in apps/. The player, which plays each
# game and holds the Controls window, in Games' data, where no menu shows it:
# libmedia for its sound, libdevice for game pads, libtranslation for the
# controllers' pictures.
ocaml_libraries
opam exec -- dune build --profile release bin/main.exe > "$WORK/build.log" 2>&1
APP=$STAGE$PREFIX/apps/Games
mkdir -p "$(dirname "$APP")"
cp _build/default/bin/main.exe "$APP"
chmod 755 "$APP"
rc -o "$WORK/Games.rsrc" "$REPO/packages/games/Games.rdef" \
	"$REPO/packages/games/Icon.rdef"
xres -o "$APP" "$WORK/Games.rsrc"
mimeset -f "$APP"

cd "$REPO/packages/games/src"
PLAYER=$STAGE$PREFIX/data/Games/Player
mkdir -p "$(dirname "$PLAYER")"
# air/OS names a game pad's maker, which Haiku cannot tell (Input.cpp).
IDS=
if grep -q GetDeviceIDs /boot/system/develop/headers/os/device/Joystick.h; then
	IDS=-DJOYSTICK_DEVICE_IDS
fi
g++ -O2 -Wall -std=c++17 $IDS -o "$PLAYER" Player.cpp Emulator.cpp Hardware.cpp GameWindow.cpp \
	GameView.cpp Input.cpp ControlsWindow.cpp ControllerView.cpp Library.cpp \
	Attributes.cpp Systems.cpp Log.cpp -lbe -lmedia -ldevice -ltranslation \
	>> "$WORK/build.log" 2>&1
rc -o "$WORK/Player.rsrc" Player.rdef
xres -o "$PLAYER" "$WORK/Player.rsrc"
mimeset -f "$PLAYER"

# The game database, from OpenVGDB by scripts/openvgdb.sh, the
# controllers' pictures, by scripts/controllers.sh, the consoles' icons, by
# scripts/consoles.sh, with HaikuDepot's mark of a native package for the
# native games, the player's icons' licence, by scripts/icons.py, and the
# wallpaper, behind the name of a game with no picture.
cp -R data/background.jpg data/games.tsv data/controllers data/consoles data/native.hvif \
	data/icons.txt "$STAGE$PREFIX/data/Games/"

# Sente's repository for this system, which Games sets up the first time it
# runs without it: its emulators and PC games come from there, however Games
# itself was installed.
SYSTEM=haiku
if ls /boot/system/packages/airos_release-*.hpkg > /dev/null 2>&1; then
	SYSTEM=airos
fi
echo "https://pkg.getsente.io/$SYSTEM/$ARCH" > "$STAGE$PREFIX/data/Games/repository"

MENU=$STAGE$PREFIX/data/deskbar/menu/Applications
mkdir -p "$MENU"
ln -s ../../../../apps/Games "$MENU/Games"
# The emulators are packages of their own (ports/), released beside Games and
# installed from its library.
create_package lib:libcurl
