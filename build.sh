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

# Assemble a new version with monitor labels, compress it and wrap it in the BASIC loader.
build_packed() (
    program_name=$1
    assembly_source=$2
    extended_loader=$3
    byte_limit=$4
    label_file="build/$program_name.lbl"
    listing_file="build/$program_name.lst"

    # The .lbl file names addresses for the monitor. The .sym file adds the constants for the tests.
    64tass -q -b -a -C --vice-labels -l "$label_file" \
        --normal-labels -l "build/$program_name.sym" -L "$listing_file" \
        -o build/game.bin "$assembly_source"
    if [ "$extended_loader" = 1 ]; then
        # The front end starts $4100 bytes into the image. Pack it apart from the resident part.
        tail -c +16641 build/game.bin >build/front.bin
        "${ZX02:-zx02}" -f build/front.bin build/front.zx02 >/dev/null 2>&1
        head -c 16384 build/game.bin >build/resident.bin
        cat build/resident.bin build/front.zx02 >build/game.bin
        front_size=$(wc -c <build/front.zx02)
        echo "packed front end: $front_size bytes, limit 5376"
        [ "$front_size" -le 5376 ]
    fi
    "${ZX02:-zx02}" -f build/game.bin build/game.zx02 >/dev/null 2>&1

    entry_address=$(sed -n 's/^al \([0-9a-f]*\) \.start$/\1/p' "$label_file")
    64tass -q -a -C -D "EXT=$extended_loader" -D "START=\$$entry_address" \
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
python3 new-extended/art/font.py build/font.bin
python3 new-extended/art/title.py build/title.bin
"${ZX02:-zx02}" -f build/title.bin build/title.zx02 >/dev/null 2>&1
build_packed ontherun-new-extended new-extended/ontherun.asm 1 16384
python3 tools/make_d64.py build/ontherun-new-extended.prg build/ontherun-new-extended.d64 "on the run" "on the run"
