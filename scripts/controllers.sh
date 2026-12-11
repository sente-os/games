#!/bin/bash
# The pictures of the player's Controls window, in package/src/
# data/controllers/: each console's controller, <system>.png, from
# frolovlife's gamepadviewer-skins (MPL 2.0) or else cut out of Evan-Amos's
# public-domain photos on Wikimedia Commons, and the table they lie on,
# table.jpg, from art/table.svg. Run on the Mac, which has Chrome, when a
# picture changes: scripts/controllers.sh
#
# A picture is drawn at twice its size: Systems.cpp places the buttons on it
# at its size, 1000 wide.
set -euo pipefail
CHROME="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
COMMONS=https://upload.wikimedia.org/wikipedia/commons
SKINS=https://raw.githubusercontent.com/frolovlife/gamepadviewer-skins/db6bfa9d03418341120ffe3d3195c44d87cb11b7

# <system> <skin> <SHA-256> <its width and height>
SKIN="
md sega/megadrive2/preview-usa.svg 0eed2c844807fc4b770fd193ee16748d4527d03e4a875d10ec197d89ae61d866 1000 532
nes nintendo/nes/preview.svg 2f88127246c122de7c7a56ea3e49fe5b2798aa83577ff74e7eea07a229f718b4 1000 432
"

# <system> <photo> <SHA-256> <art/cutout.html's arguments: crop, and the
# other pad masked off, the backdrop's lightness, the rim trimmed>
PHOTOS="
sms b/b6/Sega-Master-System-Controllers.jpg 3a17c79ec694ba37d7c5d290693fa08e568041ba4c8b0454e5b89b37f6b87fe7 crop=73,656,2115,1130&mask=1458,620,2188,620,2188,1094,2093,1094,2078,955,2013,901,1823,890,1458,850&white=215
gg 1/18/Game-Gear-Handheld.jpg 9f92875ec398a870823f7677eabb9ecbe863aa1185e225282cc592da164d829e crop=100,250,4000,2170
n64 e/e9/Nintendo-64-Controller-Gray-Flat.jpg 8c7f569e5bac20d19b82b1251d460762632ee70d0fde06d65880953a96ce0468 crop=-300,0,4470,4060&mask=2200,3765,2450,3765,2450,3815,2200,3815
"

WORK=$(mktemp -d)  # the photos, and Chrome's profile, apart from one open
trap 'rm -rf "$WORK"' EXIT
cd "$(dirname "$0")/../package"
OUT=src/data/controllers
mkdir -p "$OUT"

shot() {  # <width,height> <png> <url>
	"$CHROME" --headless --disable-gpu --hide-scrollbars \
		--user-data-dir="$WORK/profile" --allow-file-access-from-files \
		--default-background-color=00000000 --virtual-time-budget=30000 \
		--window-size="$1" --screenshot="$PWD/$2" "$3" > /dev/null 2>&1
}

echo "$PHOTOS" | while read -r system photo sha256 arguments; do
	[ -n "$system" ] || continue
	curl -fsSL -A "Games build script" -o "$WORK/$system.jpg" "$COMMONS/$photo"
	echo "$sha256  $WORK/$system.jpg" | shasum -a 256 -c --quiet
	shot 2000,1200 "$OUT/$system.png" \
		"file://$PWD/art/cutout.html?photo=$WORK/$system.jpg&$arguments"
	echo "$OUT/$system.png"
done

# The skins, at twice their size for the guest's 200% scale, with room
# below for their shadow. Each travels with its source, the SVG, as the
# MPL asks, and a notice of where it is from.
echo "$SKIN" | while read -r system skin sha256 width height; do
	[ -n "$system" ] || continue
	curl -fsSL -o "$OUT/$system.svg" "$SKINS/$skin"
	echo "$sha256  $OUT/$system.svg" | shasum -a 256 -c --quiet
	"$CHROME" --headless --disable-gpu --hide-scrollbars \
		--user-data-dir="$WORK/profile" --allow-file-access-from-files \
		--default-background-color=00000000 --virtual-time-budget=10000 \
		--force-device-scale-factor=2 --window-size="$width,$((height + 40))" \
		--screenshot="$PWD/$OUT/$system.png" \
		"file://$PWD/art/pad.html?svg=file://$PWD/$OUT/$system.svg&width=$width&height=$height" \
		> /dev/null 2>&1
	cat > "$OUT/$system.txt" <<-EOF
	$system.svg is $skin from frolovlife's gamepadviewer-skins,
	https://github.com/frolovlife/gamepadviewer-skins, unchanged; $system.png
	is it as the player shows it. Both are under the Mozilla Public License 2.0,
	in /boot/system/data/licenses/MPL v2.0.
	EOF
	echo "$OUT/$system.png"
done

# The table has no transparency: a JPEG is a tenth of a PNG's size.
shot 1200,800 "$OUT/table.png" "file://$PWD/art/table.svg"
sips -s format jpeg -s formatOptions 85 "$OUT/table.png" --out "$OUT/table.jpg" > /dev/null
rm "$OUT/table.png"
echo "$OUT/table.jpg"
