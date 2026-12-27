"""Draws the serpent sprites (multicolour) and writes them as binary data.

Colours: 1 = $d025 body, 2 = sprite colour (dark outline), 3 = $d026 highlight.
Order: head up, down, left, right, then three body sizes.
"""
import math, sys

def pack(pix):
    out = bytearray()
    for y in range(21):
        for b in range(3):
            v = 0
            for i in range(4):
                v = v << 2 | pix(b * 4 + i, y)
            out.append(v)
    return bytes(out) + b'\0'

def ball(r):
    def pix(x, y):
        dx, dy = (x * 2 + 1) - 12, y + .5 - 10.5
        d = math.hypot(dx, dy)
        if d > r: return 0
        if d > r - 2: return 2
        if math.hypot(dx + r * .3, dy + r * .35) < r * .33: return 3
        return 1
    return pix

def head(ux, uy):
    """Seen from above, looking along (ux, uy): narrow snout, wide jaw, two eyes."""
    def pix(x, y):
        dx, dy = (x * 2 + 1) - 12, y + .5 - 10.5
        f = dx * ux + dy * uy          # forward
        s = abs(dx * uy - dy * ux)     # sideways
        if f > 10 or f < -10: return 0
        w = 9 - max(0, f) * .55 if f > -4 else 9 - (-4 - f) * .8
        if s > w: return 0
        if 1 <= f < 4.5 and 3 <= s < 6.2: return 3      # eyes
        if s > w - 2 or f > 8.4: return 2
        if f < -1 and s < 1.3: return 2                 # ridge
        return 1
    return pix

D = math.sqrt(.5)
straight = [head(0, -1), head(0, 1), head(-1, 0), head(1, 0)]
diagonal = [head(-D, -D), head(-D, D), head(D, -D), head(D, D)]     # extended edition
body = [ball(9), ball(7.2), ball(5)]
shapes = straight + (diagonal if 'ext' in sys.argv[2:] else []) + body
open(sys.argv[1], 'wb').write(b''.join(pack(s) for s in shapes))
