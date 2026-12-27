#!/bin/sh
# Builds both editions into build/. Needs python3, 64tass, zx02 and sidwave.
# ZX02 and SIDWAVE may name the commands; a local .env file is read.
set -e
cd "$(dirname "$0")"; mkdir -p build
[ -f .env ] && . ./.env
python3 tools/sprites.py build/sprites.bin
python3 tools/sprites.py build/sprites-ext.bin ext
${SIDWAVE:-sidwave} compile music/ontherun.sidwave.yaml --target game --origin '$4000' --zp '$f7' --symbols 64tass -o build/music.bin >/dev/null
edition() {
    64tass -q -b -a -C -D EXT=$1 --vice-labels -l build/$2.lbl -L build/$2.lst -o build/game.bin src/game.asm
    "${ZX02:-zx02}" -f build/game.bin build/game.zx02 >/dev/null
    START=$(sed -n 's/^al \([0-9a-f]*\) \.start$/\1/p' build/$2.lbl)
    64tass -q -a -C -D EXT=$1 -D START=\$$START -o build/$2.prg src/boot.asm
    SIZE=$(wc -c < build/$2.prg); echo "$2: $SIZE bytes, limit $3"
    [ "$SIZE" -le "$3" ]
}
edition 0 ontherun-2k 2048
edition 1 ontherun-ext 16384
