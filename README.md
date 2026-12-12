# Games

A library of games for [Haiku](https://www.haiku-os.org) and
[air/OS](https://airos.works).

It plays Mega Drive, Master System, Game Gear, NES and Nintendo 64 games, from
the keyboard or a game pad, each with a page of its cover, description and screenshots. PC
games are installed from their pages.

## Install

On Haiku, 64-bit Intel or AMD:

```sh
pkgman add-repo https://pkg.getsente.io/haiku/x86_64
pkgman install games
```

On air/OS, 64-bit ARM:

```sh
pkgman add-repo https://pkg.getsente.io/airos/arm64
pkgman install games
```

A console's emulator is installed as its first game is played. Each release
has Games and the emulators for both systems, to install without the
repository: `pkgman install ./games-*.hpkg`, and the emulators wanted beside
it.
