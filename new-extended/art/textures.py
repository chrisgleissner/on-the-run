"""The wall patterns: one tile of eight by sixteen multicolour pixels per layout, with its two shades.

X takes the wall colour, a dot stays black. The upper half of a tile is painted in the light shade
and the lower half in the dark one, so every pattern gets its depth from the colours. layouts.py
writes them into layouts.asm.
"""

# Name and pattern, dark and light shade, sixteen lines.
TILES = [
    ("brackets: riveted blocks", (11, 12), """
XXXXXXX. XXXXXXX. X.XXX.X. XXXXXXX. XXXXXXX. XXXXXXX. XXXXXXX. XXXXXXX.
XXXXXXX. XXXXXXX. XXXXXXX. XXXXXXX. X.XXX.X. XXXXXXX. XXXXXXX. ........"""),
    ("gates: bricks", (6, 14), """
XXXXXXX. XXXXXXX. XXXXXXX. ........ XXX.XXXX XXX.XXXX XXX.XXXX ........
XXXXXXX. XXXXXXX. XXXXXXX. ........ XXX.XXXX XXX.XXXX XXX.XXXX ........"""),
    ("rooms: planks", (9, 8), """
XXXXXXXX XXXXXXXX XXX..XXX XXXXXXXX ........ XXXXXXXX XXXXXXXX XXXXXXXX
XXXXXXXX ........ XXXXXXXX XXXXXXXX X..XXXXX XXXXXXXX XXXXXXXX ........"""),
    ("columns: fluted stone", (11, 15), """
XXXXXXXX XXXXXXXX ........ XX.XX.XX XX.XX.XX XX.XX.XX XX.XX.XX XX.XX.XX
XX.XX.XX XX.XX.XX XX.XX.XX XX.XX.XX XX.XX.XX ........ XXXXXXXX XXXXXXXX"""),
    ("maze: hollow plates", (2, 10), """
.XXXXXX. XXXXXXXX XX.XX.XX XXXXXXXX XXXXXXXX XXX..XXX XX....XX XX....XX
XX....XX XX....XX XXX..XXX XXXXXXXX XXXXXXXX XX.XX.XX XXXXXXXX .XXXXXX."""),
    ("islands: pebbles", (6, 3), """
..XXXX.. .XXXXXX. XXXXXXXX XXXXXXXX XXXXXXXX XXXXXXXX .XXXXXX. ..XXXX..
..XXXX.. .XXXXXX. XXXXXXXX XXXXXXXX XXXXXXXX XXXXXXXX .XXXXXX. ..XXXX.."""),
    ("castle: ashlar with slits", (12, 15), """
XXXXXXXX XXXXXXXX XXX..XXX XXX..XXX XXX..XXX XXX..XXX XXXXXXXX ........
XXXX.XXX XXXX.XXX XXXX.XXX ........ X.XXXXXX X.XXXXXX X.XXXXXX ........"""),
    ("tunnels: pipes", (9, 10), """
........ XXXXXXXX XXXXXXXX ........ XXXXXXXX XXXXXXXX XXXXXXXX XXXXXXXX
XXXXXXXX XXXXXXXX XXXXXXXX XXXXXXXX ........ XXXXXXXX XXXXXXXX ........"""),
    ("skull: bones", (8, 1), """
XX....XX XXX..XXX XXXXXXXX .XXXXXX. ..XXXX.. ..XXXX.. ..XXXX.. ..XXXX..
..XXXX.. ..XXXX.. ..XXXX.. ..XXXX.. .XXXXXX. XXXXXXXX XXX..XXX XX....XX"""),
    ("arrows: chevrons", (2, 8), """
X......X XX....XX XXX..XXX XXXXXXXX .XXXXXX. ..XXXX.. X..XX..X XX....XX
XXX..XXX XXXXXXXX .XXXXXX. ..XXXX.. X..XX..X XX....XX XXX..XXX XXXXXXXX"""),
    ("city: lit windows", (6, 15), """
XXXXXXXX X..XX..X X..XX..X XXXXXXXX XXXXXXXX X..XX..X X..XX..X XXXXXXXX
XXXXXXXX X..XX..X X..XX..X XXXXXXXX XXXXXXXX X..XX..X X..XX..X XXXXXXXX"""),
    ("diamond: facets", (14, 1), """
...XX... ..XXXX.. .XXX.XX. .XX.XXX. XXXXXXXX XX.XXXXX X.XXXXXX XXXXXXXX
XXXXXXXX XXXXXX.X XXXXX.XX XXXXXXXX .XXX.XX. .XX.XXX. ..XXXX.. ...XX..."""),
    ("zigzag: waves", (11, 3), """
XX....XX .XX..XX. ..XXXX.. X..XX..X XX....XX .XX..XX. ..XXXX.. X..XX..X
XX....XX .XX..XX. ..XXXX.. X..XX..X XX....XX .XX..XX. ..XXXX.. X..XX..X"""),
    ("temple: greek key", (9, 15), """
XXXXXXXX X......X X.XXXX.X X.X..X.X X.X.XX.X X.X....X X.XXXXXX ........
XXXXXXXX X......X X.XXXX.X X.X..X.X X.X.XX.X X.X....X X.XXXXXX ........"""),
    ("pillars: studs", (2, 12), """
........ .XXXXXX. .X....X. .X.XX.X. .X.XX.X. .X....X. .XXXXXX. ........
........ .XXXXXX. .X....X. .X.XX.X. .X.XX.X. .X....X. .XXXXXX. ........"""),
    ("cross: woven bands", (4, 14), """
XXX.XXX. XXX.XXX. XXX.XXX. ........ X.XXX.XX X.XXX.XX X.XXX.XX ........
XXX.XXX. XXX.XXX. XXX.XXX. ........ X.XXX.XX X.XXX.XX X.XXX.XX ........"""),
    ("lanes: hedge", (11, 8), """
X.XX.XXX .XXXXX.X XXX.XXXX XX.XXX.X XXXXXXX. .XX.XXXX XXXXX.XX X.XXXXXX
XXX.XX.X .XXXXXXX XX.XX.XX XXXXXXX. X.XXX.XX XXX.XXXX .XXXXX.X XX.XX.XX"""),
    ("sands: dunes", (9, 12), """
X.X.X.X. XXXXXXXX .X.X.X.X XXXXXXXX XXXXXXXX X...XXXX ..X..... XXXXX.XX
XXXXXXXX XXXXXXXX XX...XXX ...X.... XXXXXX.X XXXXXXXX .X.X.X.X X.X.X.X."""),
    ("vault: steel mesh", (6, 12), """
X......X .X....X. ..X..X.. ...XX... ...XX... ..X..X.. .X....X. X......X
X......X .X....X. ..X..X.. ...XX... ...XX... ..X..X.. .X....X. X......X"""),
    ("wings: feathers", (2, 15), """
XXX..... XXXXX... XXXXXXX. ........ XXXX.... XXXXXX.. XXXXXXXX ........
XXX..... XXXXX... XXXXXXX. ........ XXXX.... XXXXXX.. XXXXXXXX ........"""),
]


def cells(art):
    """Return the upper and the lower half. Both bytes of a line stand together, which packs better."""
    lines = art.split()
    assert len(lines) == 16 and all(len(line) == 8 for line in lines)
    return [[int("".join("11" if pixel == "X" else "00" for pixel in line[side:side + 4]), 2)
             for line in lines[half:half + 8] for side in (0, 4)] for half in (0, 8)]
