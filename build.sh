#!/bin/sh
# Build the original and both new versions into build/.
# Needs Python 3, 64tass and ZX02. A local .env can set ZX02.
set -e

cd "$(dirname "$0")"
mkdir -p build
if [ -f .env ]; then
    . ./.env
fi

# Print the PRG size, including its load address, and enforce the byte limit.
check_size() {
    program_name=$1
    byte_limit=$2
    file_size=$(wc -c < "build/$program_name.prg")
    echo "$program_name: $file_size bytes, limit $byte_limit"
    [ "$file_size" -le "$byte_limit" ]
}

pack() {
    "${ZX02:-zx02}" -f ${3:+"$3"} "$1" "$2" >/dev/null 2>&1
}

# The .lbl file names addresses for the monitor. The .sym file adds the constants for the tests.
assemble() {
    64tass -q -b -a -C -D "PASS=${3:-2}" --vice-labels -l "build/$1.lbl" \
        --normal-labels -l "build/$1.sym" -L "build/$1.lst" -o build/game.bin "$2"
}

# Assemble a new version with monitor labels, compress it and wrap it in the BASIC loader.
build_packed() (
    program_name=$1
    assembly_source=$2
    extended_loader=$3
    byte_limit=$4
    label_file="build/$program_name.lbl"

    assemble "$program_name" "$assembly_source"
    # QUICK=1 packs fast for test runs. A release is always packed with full effort.
    pack build/game.bin build/game.zx02 ${QUICK:+-q}

    entry_address=$(sed -n 's/^al \([0-9a-f]*\) \.start$/\1/p' "$label_file")
    64tass -q -a -C -D "EXT=$extended_loader" -D "START=\$$entry_address" \
        -D "GAME=\$$(sed -n 's/^al \([0-9a-f]*\) \.imageStart$/\1/p' "$label_file" | grep . || echo 2000)" \
        -o "build/$program_name.prg" shared/boot.asm
    check_size "$program_name" "$byte_limit"
)

# Validate the original 1991 submission against its recorded checksum.
64tass -q -a -o build/ontherun-original-2k.prg original-2k/ontherun.asm
check_size ontherun-original-2k 2048
(
    cd build
    sha256sum -c ../original-2k/ontherun.sha256
)

python3 shared/sprites.py build/sprites-2k.bin
build_packed ontherun-new-2k new-2k/ontherun.asm 0 2048

python3 shared/sprites.py build/sprites-extended.bin ext
python3 shared/sprites.py build/steps.bin steps
python3 new-extended/art/font.py build/font.bin
python3 new-extended/art/title.py build/title.bin
python3 -B new-extended/art/music.py build base=0xb40 new-extended/music/*.sidsource.yaml

# The first pass tells where the parts of the store begin.
assemble ontherun-new-extended new-extended/ontherun.asm 1
64tass -q -b -a -C -o build/arenas.bin new-extended/art/arenas.asm
python3 - build/ontherun-new-extended.sym <<'END'
import re, sys
text = open(sys.argv[1]).read()
at = {name: int(re.search(rf"^{name}\s*= \$([0-9a-f]+)$", text, re.M)[1], 16) for name in ("imageStart", "frontStart", "frontEnd")}
code = open("build/game.bin", "rb").read()
open("build/front.bin", "wb").write(code[at["frontStart"] - at["imageStart"]:at["frontEnd"] - at["imageStart"]])
END
songs="catch party seek rooftops seven breath anthem home"
for name in title arenas front $(printf "song-%s " $songs); do
    pack "build/$name.bin" "build/$name.zx02" &
done
wait
# The order is that of the block numbers in constants.asm.
python3 tools/store.py build/ontherun-new-extended.sym picture=build/title.zx02@0xa000 \
    arenas=build/arenas.zx02@0xa000 \
    front=build/front.zx02@0xe000 \
    $(for name in $songs; do echo "$name=build/song-$name.zx02@0xb40"; done)
build_packed ontherun-new-extended new-extended/ontherun.asm 1 51199
python3 tools/make_d64.py build/ontherun-new-extended.prg build/ontherun-new-extended.d64 "on the run" "on the run"
