#!/usr/bin/env bash
# Builds the keyboard and packs it for the fonts page. Needs: gcc-mingw-w64-i686, node, python3 with Pillow.
# One 32-bit program runs on 32-bit, 64-bit and ARM Windows.
set -euo pipefail
cd "$(dirname "$0")"
zip="$PWD/../../web/fonts/files/Olitun-Keyboard-Windows.zip"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
node keys.mjs > "$tmp/keys.h"
cp app.rc app.manifest ../../web/fonts/files/*-Regular.ttf "$tmp/"
i=0
echo 'enum { FIRST_FONT = 100 }; static const WCHAR *const FONTS[] = {' > "$tmp/fonts.h"
for file in "$tmp"/*-Regular.ttf; do
  name="$(basename "$file" -Regular.ttf)"
  echo "$((100 + i)) RCDATA \"$name-Regular.ttf\"" >> "$tmp/fonts.rc"
  echo "  L\"$name\"," >> "$tmp/fonts.h"
  [ "$name" = Osar ] && osar=$i
  i=$((i + 1))
done
echo "}; enum { OSAR = $osar };" >> "$tmp/fonts.h"
python3 -c "from PIL import Image; import sys
Image.open('../../web/icons/Icon-192.png').convert('RGBA').save(sys.argv[1], sizes=[(s, s) for s in (16, 24, 32, 48, 64, 128)])" "$tmp/icon.ico"
(cd "$tmp" && i686-w64-mingw32-windres app.rc res.o)
i686-w64-mingw32-gcc -std=c11 -O2 -Wall -Wextra -Werror -s -static -municode -mwindows \
  -Wl,--nxcompat,--dynamicbase,--no-insert-timestamp -I"$tmp" -o "$tmp/Olitun-Keyboard.exe" main.c "$tmp/res.o" -lgdi32 -ladvapi32
cp ../../web/fonts/LICENSE.txt "$tmp/"
python3 -c "import sys, zipfile
with zipfile.ZipFile(sys.argv[1], 'w', zipfile.ZIP_DEFLATED) as pack:
    for name in ('Olitun-Keyboard.exe', 'LICENSE.txt'):
        pack.writestr(zipfile.ZipInfo(name, (2027, 1, 1, 0, 0, 0)), open(sys.argv[2] + '/' + name, 'rb').read(), zipfile.ZIP_DEFLATED)" "$zip" "$tmp"
