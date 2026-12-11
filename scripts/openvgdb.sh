#!/bin/bash
# Games' game database, package/src/data/games.tsv, from
# OpenVGDB: OpenEmu's database of games, cut to the consoles Games plays.
# Run on the Mac (it has sqlite3) when a system is added: scripts/openvgdb.sh
#
# One game a line, tab-separated: system, CRC-32, No-Intro name (libretro's
# covers are named by it), title, developer, publisher, genre, date and
# description, its line breaks written \n.
set -euo pipefail
URL=https://github.com/OpenVGDB/OpenVGDB/releases/download/v29.0/openvgdb.zip
SHA256=2441ff51ce4b8d942d342c057eaccc83bd3f4eba3118bc73bbc2ae269cb0f329
SYSTEMS="'MD', 'SMS', 'GG', 'NES', 'N64'"  # OpenVGDB's short names, as Games' Console has them

cd "$(dirname "$0")/.."
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
curl -fsSL -o "$WORK/openvgdb.zip" "$URL"
echo "$SHA256  $WORK/openvgdb.zip" | shasum -a 256 -c --quiet
unzip -q "$WORK/openvgdb.zip" openvgdb.sqlite -d "$WORK"

clean() { echo "replace(replace(replace(coalesce($1, ''), char(9), ' '), char(13), ''), char(10), '\\n')"; }
sqlite3 -separator $'\t' "$WORK/openvgdb.sqlite" > package/src/data/games.tsv <<SQL
SELECT s.systemShortName, upper(rom.romHashCRC), $(clean rom.romExtensionlessFileName),
	$(clean r.releaseTitleName), $(clean r.releaseDeveloper), $(clean r.releasePublisher),
	$(clean r.releaseGenre), $(clean r.releaseDate), $(clean r.releaseDescription)
FROM ROMs rom
JOIN SYSTEMS s ON s.systemID = rom.systemID
JOIN RELEASES r ON r.releaseID = (SELECT min(releaseID) FROM RELEASES WHERE romID = rom.romID)
WHERE s.systemShortName IN ($SYSTEMS) AND rom.romHashCRC <> ''
ORDER BY 1, 4, 3;
SQL
wc -l package/src/data/games.tsv
