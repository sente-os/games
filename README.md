# Games

A library of games for [Haiku](https://www.haiku-os.org) and
[air/OS](https://airos.works).

![Games on the desktop](https://raw.githubusercontent.com/sente-os/packages/main/registry/games/screenshot-1.png)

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

Games needs nothing else: PC games lists what Sente's repository has, each
installed from its page, its settings (Alt+comma) every emulator, each with
Install and its consoles' controllers, and a game whose emulator is missing
has Install where Play would be. Each emulator is a release of its own here,
apart from Games', so both are to be had without the repository:
`pkgman install ./games-*.hpkg`, and the emulators wanted beside it. Games then
adds Sente's repository the first time it runs, for the rest; Repositories…, in
its Games menu, turns it off and on.
