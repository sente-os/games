#!/bin/bash
# The pictures of the player's Controls window, in package/src/
# data/controllers/: each console's controller, <system>.png, from
# frolovlife's gamepadviewer-skins (MPL 2.0), or for a console it has none
# of, from Games' own drawing in its style, art/<system>.svg; and the table
# they lie on, table.jpg, from art/table.svg. Run on the Mac, which has
# Chrome, when a picture changes: scripts/controllers.sh
#
# A picture is drawn at twice its size: Systems.cpp places the buttons on it
# at its size, 1000 wide.
set -euo pipefail
CHROME="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
SKINS=https://raw.githubusercontent.com/frolovlife/gamepadviewer-skins/db6bfa9d03418341120ffe3d3195c44d87cb11b7

# <system> <skin> <SHA-256> <its width and height>
SKIN="
md sega/megadrive2/preview-usa.svg 0eed2c844807fc4b770fd193ee16748d4527d03e4a875d10ec197d89ae61d866 1000 532
nes nintendo/nes/preview.svg 2f88127246c122de7c7a56ea3e49fe5b2798aa83577ff74e7eea07a229f718b4 1000 432
"

# Games' own drawings: <system> <its width and height> <its cable, or none>
OWN="
sms 1000 420 cable
gg 1000 530 none
n64 1000 970 cable
"

WORK=$(mktemp -d)  # Chrome's profile, apart from one open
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

# Games' own, drawn as the skins are, with no notice: they are Games'.
echo "$OWN" | while read -r system width height cable; do
	[ -n "$system" ] || continue
	"$CHROME" --headless --disable-gpu --hide-scrollbars \
		--user-data-dir="$WORK/profile" --allow-file-access-from-files \
		--default-background-color=00000000 --virtual-time-budget=10000 \
		--force-device-scale-factor=2 --window-size="$width,$((height + 40))" \
		--screenshot="$PWD/$OUT/$system.png" \
		"file://$PWD/art/pad.html?svg=file://$PWD/art/$system.svg&width=$width&height=$height&cable=$cable" \
		> /dev/null 2>&1
	echo "$OUT/$system.png"
done

# The table has no transparency: a JPEG is a tenth of a PNG's size.
shot 1200,800 "$OUT/table.png" "file://$PWD/art/table.svg"
sips -s format jpeg -s formatOptions 85 "$OUT/table.png" --out "$OUT/table.jpg" > /dev/null
rm "$OUT/table.png"
echo "$OUT/table.jpg"
