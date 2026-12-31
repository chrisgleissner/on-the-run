"""Build the game's own character set: 128 glyphs of eight bytes.

Letters and digits are drawn below. Bars, quadrant blocks for the big letters, frames and icons
follow from code 64 on. Codes 80 to 95 must stay blank: the last lines of the field are shown in
character mode, and its colour bytes then act as these codes.

Usage: font.py OUT.bin [PREVIEW.pbm]
"""

import sys
from pathlib import Path

# Seven rows of up to seven pixels. Strokes are two pixels wide, corners are cut.
LETTERS = """
A .XXXXX. XX...XX XX...XX XXXXXXX XX...XX XX...XX XX...XX
B XXXXXX. XX...XX XX...XX XXXXXX. XX...XX XX...XX XXXXXX.
C .XXXXXX XX..... XX..... XX..... XX..... XX..... .XXXXXX
D XXXXXX. XX...XX XX...XX XX...XX XX...XX XX...XX XXXXXX.
E XXXXXXX XX..... XX..... XXXXX.. XX..... XX..... XXXXXXX
F XXXXXXX XX..... XX..... XXXXX.. XX..... XX..... XX.....
G .XXXXXX XX..... XX..... XX.XXXX XX...XX XX...XX .XXXXXX
H XX...XX XX...XX XX...XX XXXXXXX XX...XX XX...XX XX...XX
I .XXXXX. ...XX.. ...XX.. ...XX.. ...XX.. ...XX.. .XXXXX.
J ....XXX .....XX .....XX .....XX XX...XX XX...XX .XXXXX.
K XX...XX XX..XX. XX.XX.. XXXX... XX.XX.. XX..XX. XX...XX
L XX..... XX..... XX..... XX..... XX..... XX..... XXXXXXX
M XX...XX XXX.XXX XXXXXXX XX.X.XX XX...XX XX...XX XX...XX
N XX...XX XXX..XX XXXX.XX XX.XXXX XX..XXX XX...XX XX...XX
O .XXXXX. XX...XX XX...XX XX...XX XX...XX XX...XX .XXXXX.
P XXXXXX. XX...XX XX...XX XXXXXX. XX..... XX..... XX.....
Q .XXXXX. XX...XX XX...XX XX...XX XX.X.XX XX..XX. .XXX.XX
R XXXXXX. XX...XX XX...XX XXXXXX. XX.XX.. XX..XX. XX...XX
S .XXXXXX XX..... XX..... .XXXXX. .....XX .....XX XXXXXX.
T XXXXXXX ...XX.. ...XX.. ...XX.. ...XX.. ...XX.. ...XX..
U XX...XX XX...XX XX...XX XX...XX XX...XX XX...XX .XXXXX.
V XX...XX XX...XX XX...XX XX...XX .XX.XX. ..XXX.. ...X...
W XX...XX XX...XX XX...XX XX.X.XX XXXXXXX XXX.XXX XX...XX
X XX...XX .XX.XX. ..XXX.. ..XXX.. ..XXX.. .XX.XX. XX...XX
Y XX...XX XX...XX .XX.XX. ..XXX.. ...XX.. ...XX.. ...XX..
Z XXXXXXX ....XX. ...XX.. ..XX... .XX.... XX..... XXXXXXX
0 .XXXXX. XX...XX XX..XXX XX.X.XX XXX..XX XX...XX .XXXXX.
1 ...XX.. ..XXX.. .XXXX.. ...XX.. ...XX.. ...XX.. .XXXXXX
2 XXXXXX. .....XX .....XX .XXXXX. XX..... XX..... XXXXXXX
3 XXXXXX. .....XX .....XX ..XXXX. .....XX .....XX XXXXXX.
4 XX..XX. XX..XX. XX..XX. XXXXXXX ....XX. ....XX. ....XX.
5 XXXXXXX XX..... XX..... XXXXXX. .....XX .....XX XXXXXX.
6 .XXXXX. XX..... XX..... XXXXXX. XX...XX XX...XX .XXXXX.
7 XXXXXXX .....XX ....XX. ...XX.. ..XX... ..XX... ..XX...
8 .XXXXX. XX...XX XX...XX .XXXXX. XX...XX XX...XX .XXXXX.
9 .XXXXX. XX...XX XX...XX .XXXXXX .....XX .....XX .XXXXX.
! ...XX.. ...XX.. ...XX.. ...XX.. ....... ...XX.. ...XX..
' ...XX.. ...XX.. ..XX... ....... ....... ....... .......
( ....XX. ...XX.. ..XX... ..XX... ..XX... ...XX.. ....XX.
) ..XX... ...XX.. ....XX. ....XX. ....XX. ...XX.. ..XX...
+ ....... ...XX.. ...XX.. .XXXXXX ...XX.. ...XX.. .......
, ....... ....... ....... ....... ...XX.. ...XX.. ..XX...
- ....... ....... ....... .XXXXXX ....... ....... .......
. ....... ....... ....... ....... ....... ...XX.. ...XX..
/ .....XX ....XX. ....XX. ...XX.. ..XX... ..XX... .XX....
: ....... ...XX.. ...XX.. ....... ...XX.. ...XX.. .......
< ....XX. ...XX.. ..XX... .XX.... ..XX... ...XX.. ....XX.
> .XX.... ..XX... ...XX.. ....XX. ...XX.. ..XX... .XX....
? XXXXXX. .....XX .....XX ..XXXX. ....... ..XX... ..XX...
* ...X... ...X... .XXXXX. ..XXX.. .XX.XX. .X...X. .......
@ .XXXXX. XX...XX XX.XXXX XX.X.XX XX.XXXX XX..... .XXXXX.
= ....... ....... .XXXXXX ....... .XXXXXX ....... .......
"""
# Icons from code 64 on, eight full rows each. The assembler names them in constants.asm.
ICONS = """
starFull    ...XX... ...XX... XXXXXXXX .XXXXXX. ..XXXX.. .XXXXXX. .XX..XX. X......X
starEmpty   ...XX... ...XX... XXX..XXX .X....X. ..X..X.. .X.XX.X. .XX..XX. X......X
lock        ..XXXX.. .XX..XX. .XX..XX. XXXXXXXX XXX..XXX XXX..XXX XXXXXXXX ........
crown       X..XX..X XX.XX.XX XXXXXXXX XXXXXXXX XXXXXXXX ........ XXXXXXXX ........
ring        ..XXXX.. .XX..XX. XX....XX X......X X......X XX....XX .XX..XX. ..XXXX..
arrowLeft   .....XX. ...XXXX. .XXXXXX. XXXXXXX. XXXXXXX. .XXXXXX. ...XXXX. .....XX.
arrowRight  .XX..... .XXXX... .XXXXXX. .XXXXXXX .XXXXXXX .XXXXXX. .XXXX... .XX.....
dot         ........ ........ ...XX... ..XXXX.. ..XXXX.. ...XX... ........ ........
line        ........ ........ ........ XXXXXXXX XXXXXXXX ........ ........ ........
frameTL     ........ ........ ........ ...XXXXX ..XXXXXX ..XX.... ..XX.... ..XX....
frameTR     ........ ........ ........ XXXXX... XXXXXX.. ....XX.. ....XX.. ....XX..
frameBL     ..XX.... ..XX.... ..XX.... ..XXXXXX ...XXXXX ........ ........ ........
frameBR     ....XX.. ....XX.. ....XX.. XXXXXX.. XXXXX... ........ ........ ........
frameLeft   ..XX.... ..XX.... ..XX.... ..XX.... ..XX.... ..XX.... ..XX.... ..XX....
frameRight  ....XX.. ....XX.. ....XX.. ....XX.. ....XX.. ....XX.. ....XX.. ....XX..
clock       ..XXXX.. .X.XX.X. X..XX..X X..XXX.X X......X X......X .X....X. ..XXXX..
"""
BAR_FIRST = 112                               # Nine cells: 0 to 8 pixels filled.
QUADRANT_FIRST = 96                           # Bits: top left, top right, bottom left, bottom right.


def rows(art):
    """Turn rows of X and . into bytes, left aligned."""
    return [int(line.ljust(8, ".").replace("X", "1").replace(".", "0"), 2) for line in art]


def build():
    """Return the 1 KiB character set."""
    font = bytearray(1024)
    for entry in LETTERS.strip().splitlines():
        name, *art = entry.split()
        code = ord(name) - 64 if "@" <= name <= "Z" else ord(name)
        assert len(art) == 7 and all(len(line) == 7 for line in art), name
        font[8 * code:8 * code + 7] = bytes(rows(art))
    for offset, entry in enumerate(ICONS.strip().splitlines()):
        name, *art = entry.split()
        assert len(art) == 8 and all(len(line) == 8 for line in art), name
        font[8 * (64 + offset):8 * (65 + offset)] = bytes(rows(art))
    for filled in range(9):
        body = (0xFF00 >> filled) & 0xFF
        dots = 0x11 & ~body
        font[8 * (BAR_FIRST + filled):8 * (BAR_FIRST + filled + 1)] = bytes([0, body, body, body, body | dots, body, body, 0])
    for bits in range(16):
        top = (0xF0 if bits & 8 else 0) | (0x0F if bits & 4 else 0)
        bottom = (0xF0 if bits & 2 else 0) | (0x0F if bits & 1 else 0)
        font[8 * (QUADRANT_FIRST + bits):8 * (QUADRANT_FIRST + bits + 1)] = bytes([top] * 4 + [bottom] * 4)
    return bytes(font)


def main():
    """Write the character set and an optional preview of sixteen glyphs per line."""
    font = build()
    Path(sys.argv[1]).write_bytes(font)
    if len(sys.argv) > 2:
        lines = [bytes(font[8 * (16 * line + column) + row] for column in range(16))
                 for line in range(8) for row in range(8)]
        Path(sys.argv[2]).write_bytes(b"P4 128 64\n" + b"".join(lines))


if __name__ == "__main__":
    main()
