# Games

**A game library and launcher for [Haiku](https://www.haiku-os.org).**

Games is the home for everything you play on Haiku. Install free games, play a
growing list of PC classics from your own copies, and keep your console games in
the same library.

[![ci](https://img.shields.io/github/actions/workflow/status/sente-os/games/ci.yml?branch=main&label=ci)](https://github.com/sente-os/games/actions/workflows/ci.yml)
[![release](https://img.shields.io/github/v/release/sente-os/games?label=release)](https://github.com/sente-os/games/releases)
[![licence](https://img.shields.io/badge/licence-MIT-blue)](LICENSE)
![For Haiku](https://img.shields.io/badge/for-Haiku-f2cb5c)

<p align="center"><img src="https://raw.githubusercontent.com/sente-os/packages/main/registry/games/screenshot-1.png" width="820" alt="The library in Games, its console and PC games as boxes on a shelf"></p>

## Features

- **Your console games too**: Mega Drive, Master System, Game Gear, NES and Nintendo 64 games, each with its cover and screenshots. If one needs an emulator, you can install it from the game's page.
- **Free games to start with**: OpenTTD and Solitaire are ready to play once installed, and Xonotic downloads the rest of itself the first time.
- **The classics you own**: bring your copy of Half-Life, Diablo II, Heroes of Might and Magic III or Commandos, and play it on Haiku.
- **Straight from the installer**: give Games the installer you downloaded from GOG, and it takes the game's files out for you.
- **A controller that fits**: see the console's own pad on screen, and choose a key or a gamepad button for each of its buttons.

<p align="center"><img src="https://raw.githubusercontent.com/sente-os/packages/main/registry/games/screenshot-4.png" width="820" alt="The page of Commandos: Behind Enemy Lines in Games, with its story and screenshots"></p>

<p align="center"><img src="https://raw.githubusercontent.com/sente-os/packages/main/registry/games/screenshot-5.png" width="820" alt="Commandos: Behind Enemy Lines, being played"></p>

<p align="center"><img src="https://raw.githubusercontent.com/sente-os/packages/main/registry/games/screenshot-6.png" width="820" alt="A Mega Drive pad in Games, and the key for each of its buttons"></p>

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

The first time it runs, Games adds Sente's repository, where its emulators and PC
games come from. You can turn it off in Repositories…, in the Games menu.

## Contributing

See [AGENTS.md](AGENTS.md).

## Licence

MIT, copyright Sente. See [LICENSE](LICENSE).
