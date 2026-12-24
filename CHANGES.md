# Changes

## 0.6.5 (2026-12-24)

Games installs on the newest air/OS again.

### Fixed

- An emulator or a game installs, updates and uninstalls on the newest air/OS,
  where Games crashed. It needs air/OS of 24 December 2026 or newer.
- Games stays open once a game is installed. It closed as it gave the game its
  cover.

## 0.6.4 (2026-12-24)

The sidebar can be dragged, and covers fill the width.

### Changed

- The library's sidebar can be made wider or narrower by the dotted line
  beside it. Made too narrow for names, it folds to its icons, with a button
  on top to open it again. It is as tall as the window, with the bar over the
  page alone.
- Covers grow with the window and fill its width, with no empty strip on the
  right.
- The search has a magnifying glass and a hint in it, in place of a label.
- Its description in Bento and HaikuDepot is the one on its page at
  getsente.io.

### Fixed

- A console's menu no longer offers, for a moment, to uninstall an emulator that
  has just been uninstalled.
- A game's page can be used at once after Cancel in the question whether to
  uninstall it.

## 0.6.3 (2026-12-22)

PC games play with no repository, and screenshots fill a game's page.

### New

- A PC game that is installed plays with no repository enabled: what starts it
  comes with its package.
- The details of a PC game that any shop sells, not GOG alone, have a link to
  buy it there, Buy the game.

### Changed

- Games' link in HaikuDepot opens its page on GitHub, where its source is.
- A PC game's page says Engine version where it is played on an engine of
  another name, as Commandos is on Lovat, and Version where it is not.

### Fixed

- Screenshots on a game's page grow and shrink with the window and fill the
  width they are given, where they kept one size and left a gap beside them.
  Each appears in its place, and moves none of the others.
- A game's details stand as far from its description as a package's do in
  Bento, and no empty line parts the description from the screenshots.

## 0.6.2 (2026-12-21)

A game's page shows its version, and where to buy it.

### New

- A game's page shows its version, its engine's where the game's files are your
  own, or its emulator's.
- The window's foot says when the list of games is being updated.
- The details of a PC game that GOG sells have a link to buy it there.

### Fixed

- Games comes to the front when a game is opened in it while it runs: it stayed
  behind the program it was opened from.
- The list of games and their covers are fetched when Sente's repository changes
  address while Games is open: they stayed the old ones until it was reopened.
- About shows the version that is installed: it showed the one before.

## 0.6.1 (2026-12-21)

Text stands in the middle of buttons and fields, whatever its font.

### Fixed

- Text stands in the middle of its buttons and fields, whatever its font.
- Games says so and stops when the system names no folder for its settings, and
  no longer goes on without one.

## 0.6.0 (2026-12-19)

A PC game's installer, as GOG gives it, is all Games needs.

### New

- A PC game takes its files from the installer you downloaded, such as GOG's,
  as well as from the folder it is installed in: Games unpacks it and runs
  nothing of it. An installer in two parts is chosen by its .exe.
- Diablo II, with its expansion, Lord of Destruction, from the files of your
  own copy, at version 1.14d.
- Half-Life and Counter-Strike say how to bring their files from Steam, which
  has no installer to download.

### Changed

- A game's page shows far more of its picture: its head is taller, and grows
  with the window.
- A screenshot opens large in a window without a border, with arrows to the
  others. Escape or a click outside it closes it.

### Fixed

- The settings page grows as wide as the library, and no wider, and its window
  has no zoom button, as Haiku's guidelines ask of settings.
- A PC game's files that could not all be copied, as on a full disk, are asked
  for again: the game was started with those there were.
- A game whose file could not be moved to the Trash stays in the library, and
  Games says why.
- Games says so when a file added is not a game, or could not be copied.
- Games can be closed while a game is copied into it.

## 0.5.0 (2026-12-18)

Half-Life, Counter-Strike and Xonotic, and every console from the first run.

### New

- Two more PC games, Half-Life and Counter-Strike, each from the files of your
  own copy; Counter-Strike has bots to play against.
- Xonotic, a free game, whole: Games downloads its files, 1.2 GB, from its
  makers when it is first played, and goes on from where it was if stopped. It
  needs a graphics chip that Haiku draws OpenGL with.
- Every console is in the sidebar from the first run, and adding a game
  installs the emulator that plays it. Games' settings hide a console you do
  not use.
- The secondary mouse button on a console in the sidebar, or an emulator in
  Games' settings, opens a menu: its controls, installing or uninstalling its
  emulator, and for a console its settings and hiding it.

### Fixed

- An emulator's controllers are under its description in the settings, as a
  game's screenshots are under its own, and no longer at the foot of the page.
- Every PC game has its cover, its page its pictures, and its program an icon
  in Deskbar as it runs.
- A game's screenshots are under what it is about, beside its details, as
  Bento's are.
- A game that comes twice among those added together is in the library once.
- What an install is doing is said once, at the foot of the window it was
  asked for in, not in Games' settings and the library both.
- The library widens to seven columns of covers, about as wide as Bento.

## 0.4.0 (2026-12-16)

First public release.

### New

- A library of games for the Mega Drive, Master System, Game Gear, NES and
  Nintendo 64, with their covers, what each is about and its screenshots.
- Each console's emulator is installed from Games' settings, or from the page
  of a game that needs it.
- PC games are installed from their pages: Solitaire and OpenTTD, and the
  engines of Caesar III, Theme Hospital, Quake III Arena and Heroes of Might
  and Magic III, which play the original games' files.
- Keyboard or game pad: Controls draws each console's pad, and every button is
  yours to set.
