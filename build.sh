#!/bin/sh
# Builds the three versions into build/. Needs python3, 64tass, zx02 and sidwave.
# ZX02 and SIDWAVE may name the commands; a local .env file is read.
set -e
cd "$(dirname "$0")"; mkdir -p build
[ -f .env ] && . ./.env

fits() {
    SIZE=$(wc -c < build/$1.prg); echo "$1: $SIZE bytes, limit $2"
    [ "$SIZE" -le "$2" ]
}
packed() {                      # name, source, EXT of the loader, limit
    64tass -q -b -a -C --vice-labels -l build/$1.lbl -L build/$1.lst -o build/game.bin $2
    "${ZX02:-zx02}" -f build/game.bin build/game.zx02 >/dev/null 2>&1
    START=$(sed -n 's/^al \([0-9a-f]*\) \.start$/\1/p' build/$1.lbl)
    64tass -q -a -C -D EXT=$3 -D START=\$$START -o build/$1.prg shared/boot.asm
    fits $1 $4
}

# 1991: must be the submitted program, byte for byte
64tass -q -a -o build/ontherun-original-2k.prg original-2k/ontherun.asm
fits ontherun-original-2k 2048
(cd build && sha256sum -c ../original-2k/ontherun.sha256)

# 2026, 2 KB
python3 shared/sprites.py build/sprites-2k.bin
packed ontherun-new-2k new-2k/ontherun.asm 0 2048

# 2026, extended
python3 shared/sprites.py build/sprites-extended.bin ext
${SIDWAVE:-sidwave} compile new-extended/music.sidwave.yaml --target game --origin '$4000' --zp '$f7' --symbols 64tass -o build/music.bin >/dev/null
packed ontherun-new-extended new-extended/ontherun.asm 1 16384
