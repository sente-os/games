#!/bin/bash
# The consoles' icons of Games' library, in package/src/
# data/consoles/: each console's, <system>.png, OpenEmu's library icon at
# twice its size, 32 pixels, which is 16 points at air/OS's 200%. Run on
# the Mac when a console is added: scripts/consoles.sh
set -euo pipefail
OPENEMU=https://raw.githubusercontent.com/OpenEmu/OpenEmu/1d205104640d8410659d321809889cbfd06b99a9/OpenEmu/SystemPlugins

# <system> <icon> <SHA-256>
ICONS="
md Genesis/Images.xcassets/megadrive_library.imageset/megadrive_library@2x.png 5324c82dc39d605a7a42df712198d70c8041768e452a2333c3bd965dc79d8856
sms SegaMasterSystem/Images.xcassets/sms_library.imageset/sms_library@2x.png 936c228bc77035eed3f10d7f66426cd6cd6cd04c47cad8b13c2ee37c7d4f2d16
gg GameGear/Images.xcassets/gamegear_library.imageset/gamegear_library@2x.png 7c6109ee6265655f589e0e4020c393180f912ac7445d82d4fff5074f1ee9580a
"

OUT=$(dirname "$0")/../package/src/data/consoles
mkdir -p "$OUT"
echo "$ICONS" | while read -r system icon sum; do
	[ -n "$system" ] || continue
	curl -fsSL -o "$OUT/$system.png" "$OPENEMU/$icon"
	echo "$sum  $OUT/$system.png" | shasum -a 256 -c --quiet
done
cat > "$OUT/notice.txt" <<NOTICE
The consoles' icons, <system>.png, are OpenEmu's library icons,
https://github.com/OpenEmu/OpenEmu (OpenEmu/SystemPlugins), unchanged:
Copyright (c) OpenEmu Team, under OpenEmu's licence (BSD).
NOTICE
