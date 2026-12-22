# AGENTS.md

Games is in OCaml: a program for Haiku on guitype, with a player of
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

They run on any system: what only Haiku has is guitype's, which fails or
finds nothing elsewhere.

## Layout

```
games/        what it knows of games: consoles, emulators, the library, the
              catalogue, Sente's repository
views/        covers, galleries and banners its pages are made of, and the
              foot that says what is going on under any of them
screens/      the library's window, its settings window (the emulators, each
              with its controllers), and its Repositories window, Bento's,
              changed there first. What they read of the computer and do to it
              is `computer.mli`'s, which a test gives another of
bin/          the program: Games' folders, its file type, and the window on
              this computer
test/         tests
package/      its package's build and icons; src/, the player
```

## Rules

- Native games and emulators are installed through guitype's
  `Guitype_haiku.Package_kit`, which Bento uses too.
- A console is an entry in `games/console.ml`, one with its pad's buttons in
  the player's `package/src/Systems.cpp`, and its emulator in
  `games/emulator.ml`: a libretro core whose recipe is in `package/ports/`,
  released alone by *Release a port*; Games' own release builds none.
- Games requires no emulator and no game. It lists every native game Sente's
  repository has, installed or not, each with a page that installs or
  uninstalls it, and every emulator in its settings, each with Install or
  Uninstall and the controllers of the consoles it plays. Every console is in
  the library's sidebar, its emulator installed or not, unless the person
  hides it in the settings, which leaves its games under All games; a game
  added brings its emulator. Games plays what is installed, however it came:
  from the repository, a package file or by hand. It looks again every few seconds,
  as Haiku tells a program nothing of a package installed or a repository
  changed elsewhere.
- What is not installed comes from Sente's repository alone. Games' package
  carries its address for the system it was built on (`data/Games/repository`),
  and Games adds the repository the first time it runs without it, unless the
  person disabled it; Repositories…, in the Games menu, enables, disables,
  adds and deletes repositories as Bento's does. While Sente's is disabled,
  what is not installed stays listed and cannot be installed.
- Games is the one place for games and keeps their files in its own folders,
  in `~/config/non-packaged/data/Games`: ROMs and the original games' files in
  `Games/`, saves and states in `saves/`.
- Each game runs in a process of its own, which outlives the library:
  `Player <system> <path>`, copied under the game's name, as Deskbar names a
  process by its file.
- A native game's package puts its program in `data/Games/games/<package>`,
  where Games looks for it, and it shows nowhere else. Its page is read from
  the repository's `games/`; while the repository is enabled, a game it has no
  package of for this computer, and that is not installed, is left out.
- An engine is a port, its recipe and page in `package/ports/`, built from its
  authors' release with the one SDL2 or SDL3 here: Lovat too, though it is our
  own, from a release of `sente-os/lovat`. So a fix to SDL reaches each by
  raising its `REVISION`.
- Games and each engine are checked, built and released apart: a change to one
  starts no other's. So a pull request changes Games or an engine, never both,
  and nothing of Games' reads `package/ports/`.
- A native game's files are its player's own, asked for once, unless its makers
  give them to anyone: its page's `info` then has a `download` line for each,
  read by `games/downloads.ml`, a piece of their own archive with its place,
  size and BLAKE2b-256. Games fetches them from there, never from Sente's
  repository, which has the engine alone.
- Those files are taken from the folder the game is installed in or from its
  installer, as GOG gives one: `games/installer.ml` unpacks it with
  `innoextract`, a port of ours that Games installs with the first, and runs
  nothing of it. A game whose shop gives no installer, as Steam gives none,
  says in its page's `data-help` how to come by its folder. One that GOG sells
  has its page there as `gog`, without a language, which GOG chooses: a link in
  the game's details, as Bento's to donate is, never a button or a prompt.
- Each ROM carries `Game:` attributes and the type
  `application/x-vnd.sente-game`. BFS indexes no time attribute, so
  `Game:Played` is an int64.
- It was Cartridge: `games/cartridge.ml` takes over what that kept.
- The program follows Haiku's Human Interface Guidelines, through guitype's
  components.
