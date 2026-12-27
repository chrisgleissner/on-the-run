#!/bin/sh
# Builds build/ontherun-2k.prg. Needs python3, 64tass and zx02 (ZX02=path).
set -e
cd "$(dirname "$0")"; mkdir -p build
[ -f .env ] && . ./.env
python3 tools/sprites.py build/sprites.bin
64tass -q -b -a -C -Wall -Wno-implied-reg --vice-labels -l build/game.lbl -L build/game.lst -o build/game.bin src/game.asm
"${ZX02:-zx02}" -f build/game.bin build/game.zx02 >/dev/null
START=$(sed -n 's/^al \([0-9a-f]*\) \.start$/\1/p' build/game.lbl)
64tass -q -a -C -D START=\$$START -L build/boot.lst -o build/ontherun-2k.prg src/boot.asm
wc -c build/game.bin build/ontherun-2k.prg
