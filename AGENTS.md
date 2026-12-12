# AGENTS.md

Games is in OCaml: a program for Haiku and air/OS on guitype, with a player of
its games in C++.

## Commands

```sh
make setup    # once
make test
make lint
scripts/openvgdb.sh      # the game database, package/src/data/games.tsv
scripts/controllers.sh   # the controllers' pictures, with the Mac's Chrome
scripts/consoles.sh      # the consoles' icons
python3 scripts/icons.py # the player's icons, package/src/Icons.h
```

They run on any system: what only Haiku has is stubs elsewhere
(`elsewhere_stubs.c`).

## Layout

```
games/        what it knows of games: consoles, the library, the catalogue
package_kit/  Package Kit for OCaml, which installs native games: a copy of
              Bento's, changed there first
views/        covers, galleries and banners its pages are made of
bin/          the library's window
test/         tests
package/      its package's build and icons; src/, the player
```

## Rules

- A console is an entry in `games/console.ml`, one with its pad's buttons in
  the player's `package/src/Systems.cpp`, and its libretro core's recipe in
  `package/ports/`, which Games' release builds and releases beside it. Games
  does not require a core: it installs one as its games are first played.
- Games is the one place for games and keeps their files in its own folders,
  in `~/config/non-packaged/data/Games`: ROMs and the original games' files in
  `Games/`, saves and states in `saves/`.
- Each game runs in a process of its own, which outlives the library:
  `Player <system> <path>`, copied under the game's name, as Deskbar names a
  process by its file.
- A native game's package puts its program in `data/Games/games/<package>`,
  where Games looks for it, and it shows nowhere else. Games shows it only
  while the repository has that package or it is installed. Its page is read from
  the repository's `games/`, and it is installed by its page's button.
- Each ROM carries `Game:` attributes and the type
  `application/x-vnd.sente-game`. BFS indexes no time attribute, so
  `Game:Played` is an int64.
- It was Cartridge: `games/cartridge.ml` takes over what that kept.
- The program follows Haiku's Human Interface Guidelines, through guitype's
  components.
