# Games

**A game library and launcher for [Haiku](https://www.haiku-os.org).**

Games keeps Mega Drive, Master System, Game Gear, NES and Nintendo 64 games
together with PC games, in one library. Each game has a page of its own, with
its cover, description and screenshots. Console games play from the keyboard or
a gamepad, with every button yours to set, and a missing emulator installs from
the game's page. PC games install from theirs, some with the files of your own
copy.

[![ci](https://img.shields.io/github/actions/workflow/status/sente-os/games/ci.yml?branch=main&label=ci)](https://github.com/sente-os/games/actions/workflows/ci.yml)
[![release](https://img.shields.io/github/v/release/sente-os/games?label=release)](https://github.com/sente-os/games/releases)
[![licence](https://img.shields.io/badge/licence-MIT-blue)](LICENSE)
![For Haiku](https://img.shields.io/badge/for-Haiku-f2cb5c)

<p align="center"><img src="https://raw.githubusercontent.com/sente-os/packages/main/registry/games/screenshot-1.png" width="820" alt="Every game in Games, as boxes on a shelf"></p>

## Features

- **Consoles**: Mega Drive, Master System, Game Gear, NES and Nintendo 64.
- **PC games**: each installed from its page, some with the files or the installer of your own copy.
- **A page for each game**: its cover, what it is about, and its screenshots.
- **Keyboard or gamepad**: every button of a console's pad yours to set.

<p align="center"><img src="https://raw.githubusercontent.com/sente-os/packages/main/registry/games/screenshot-4.png" width="820" alt="Commandos: Behind Enemy Lines' page in Games"></p>

<p align="center"><img src="https://raw.githubusercontent.com/sente-os/packages/main/registry/games/screenshot-6.png" width="820" alt="A Mega Drive pad, and the key for each of its buttons"></p>

## Install

On Haiku, 64-bit Intel or AMD:

```sh
pkgman add-repo https://pkg.getsente.io/haiku/x86_64
pkgman install games
```

On [air/OS](https://airos.works), 64-bit ARM:

```sh
pkgman add-repo https://pkg.getsente.io/airos/arm64
pkgman install games
```

A game whose emulator is missing has Install where Play would be, and Games'
settings list every emulator. Games adds Sente's repository for these the first time it
runs; Repositories…, in its Games menu, turns it off and on.

## Contributing

See [AGENTS.md](AGENTS.md).

## Licence

MIT, copyright Sente. See [LICENSE](LICENSE).
