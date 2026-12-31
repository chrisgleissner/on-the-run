"""Paint the title picture as C64 multicolour data, using only the Python standard library.

All shapes are signed distance functions in true pixels; a multicolour pixel is two pixels wide.
Colours change along whole raster lines instead of a dither pattern, which keeps the surfaces calm.
Every 4 by 8 cell then keeps black and the three colours that lose the least.

Usage: title.py OUT.bin [PREVIEW.ppm]
"""

import math
import sys
from itertools import combinations
from pathlib import Path

WIDTH, HEIGHT = 160, 104                      # Multicolour pixels, 13 character rows.
BLACK, WHITE, RED, CYAN, PURPLE, GREEN, BLUE, YELLOW = range(8)
ORANGE, BROWN, PINK, DARK, GREY, LIME, SKY, LIGHT = range(8, 16)
# BLACK is the background, which the game recolours line by line. SOLID stays black there and costs a cell
# one of its three colours.
SOLID = 16
PALETTE = [(0, 0, 0), (255, 255, 255), (129, 51, 56), (117, 206, 200), (142, 60, 151), (86, 172, 77),
           (46, 44, 155), (237, 241, 113), (142, 80, 41), (85, 56, 0), (196, 108, 113), (74, 74, 74),
           (123, 123, 123), (169, 255, 159), (112, 109, 235), (178, 178, 178), (0, 0, 0)]

LETTER_TOP, LETTER_HEIGHT, SLANT = 27, 58, 0.21
STROKE = 19
WATER = LETTER_TOP + LETTER_HEIGHT + 2
# The game writes these background colours line by line, as a dusk behind the word (see front/scene.asm).
GLOW_TOP = 60
GLOW = [6, 0, 0, 6, 0, 0, 6, 0, 6, 0, 6, 6, 6, 0, 6, 6, 6, 6, 4, 6, 4, 4, 4, 10, 10, 10, 0]


def box(x, y, left, top, right, bottom, radii=(0, 0, 0, 0)):
    """Distance to a box whose corners are rounded clockwise from the upper left."""
    cx, cy = (left + right) / 2, (top + bottom) / 2
    px, py = x - cx, y - cy
    radius = radii[(1 if px > 0 else 0) if py < 0 else (2 if px > 0 else 3)]
    qx, qy = abs(px) - (right - left) / 2 + radius, abs(py) - (bottom - top) / 2 + radius
    return min(max(qx, qy), 0) + math.hypot(max(qx, 0), max(qy, 0)) - radius


def band(x, y, x0, y0, x1, y1, half):
    """Distance to an endless straight band."""
    length = math.hypot(x1 - x0, y1 - y0)
    return abs((x - x0) * (y1 - y0) - (y - y0) * (x1 - x0)) / length - half


def letter_r(x, y):
    """R: a stem, a round bowl and a straight leg."""
    height, width = LETTER_HEIGHT, 62
    bowl = max(box(x, y, 0, 0, width, 37, (3, 17, 17, 0)), -box(x, y, STROKE, 12.5, width - STROKE + 1, 24.5, (0, 6, 6, 0)))
    stem = box(x, y, 0, 0, STROKE, height, (3, 0, 0, 0))
    leg = max(band(x, y, 30, 30, 53, height, 9.5), box(x, y, 14, 30, width + 6, height))
    return min(bowl, stem, leg)


def letter_u(x, y):
    """U: two stems on a round base."""
    outer = box(x, y, 0, 0, 62, LETTER_HEIGHT, (0, 0, 20, 20))
    return max(outer, -box(x, y, STROKE, -20, 62 - STROKE, LETTER_HEIGHT - 13.5, (0, 0, 7, 7)))


def letter_n(x, y):
    """N: two stems and a diagonal."""
    height = LETTER_HEIGHT
    stems = min(box(x, y, 0, 0, STROKE - 1, height), box(x, y, 46, 0, 64, height))
    return min(stems, max(band(x, y, 9, 0, 55, height, 9.5), box(x, y, 0, 0, 64, height)))


WORD = [(letter_r, 0), (letter_u, 71), (letter_n, 142)]
WORD_LEFT = 59


def word(x, y, letters=(0, 1, 2)):
    """Distance to the slanted main word, or to some of its letters."""
    y -= LETTER_TOP
    x -= WORD_LEFT + (LETTER_HEIGHT - y) * SLANT
    return min(WORD[index][0](x - WORD[index][1], y) for index in letters)


def blend(ramp, position, row):
    """Pick a colour of a ramp. Between two of them, whole lines alternate."""
    position = max(0.0, min(len(ramp) - 1.001, position * (len(ramp) - 1)))
    step = int(position)
    return ramp[step + (position - step > (0.33, 0.67)[row & 1])]


class Picture:
    """A canvas of colour numbers."""

    def __init__(self):
        """Start with a black picture."""
        self.pixels = [[BLACK] * WIDTH for _ in range(HEIGHT)]

    def lettering(self):
        """Chrome: the sky above a sharp horizon, the ground below it, bright upper and dark lower edges."""
        sky, ground = [SKY, SKY, SKY, CYAN, WHITE], [BROWN, ORANGE, ORANGE, YELLOW, YELLOW]
        for row in range(LETTER_TOP - 1, LETTER_TOP + LETTER_HEIGHT + 1):
            for column in range(WIDTH):
                x, y = 2 * column + 1, row + 0.5
                distance = word(x, y)
                if distance > 0.5:
                    continue
                slope_x, slope_y = word(x + 1, y) - word(x - 1, y), word(x, y + 1) - word(x, y - 1)
                part = (y - LETTER_TOP) / LETTER_HEIGHT
                horizon = 0.53
                colour = blend(sky, part / horizon, row) if part < horizon else blend(ground, (part - horizon) / (1 - horizon), row)
                light = -0.5 * slope_x - slope_y
                if distance > -2.3 and light > 0.5:
                    colour = WHITE
                elif distance > -2.3 and light < -0.5:
                    colour = BLUE if part < horizon else BROWN
                self.pixels[row][column] = colour

    def reflection(self):
        """The water mirrors the whole scene, darker and squashed. The game makes it ripple."""
        dark = {WHITE: SKY, CYAN: SKY, SKY: BLUE, BLUE: BLUE, YELLOW: ORANGE, ORANGE: BROWN, BROWN: BROWN,
                LIME: GREEN, GREEN: DARK, DARK: DARK, PINK: PURPLE, PURPLE: BLUE}
        for row in range(WATER, HEIGHT):
            source = WATER - 1 - round((row - WATER) * 2.3)
            for column in range(WIDTH):
                self.pixels[row][column] = dark.get(self.pixels[source][column], BLACK)

    def small_word(self, text, centre, top):
        """Thin, widely spaced capitals between two fading lines."""
        shapes = {"O": ["01110", "10001", "10001", "10001", "10001", "10001", "01110"],
                  "N": ["10001", "11001", "11101", "10111", "10011", "10001", "10001"],
                  "T": ["11111", "00100", "00100", "00100", "00100", "00100", "00100"],
                  "H": ["10001", "10001", "10001", "11111", "10001", "10001", "10001"],
                  "E": ["11111", "10000", "10000", "11110", "10000", "10000", "11111"], " ": ["00"] * 7}
        width = sum(len(shapes[c][0]) + 3 for c in text) - 3
        left = centre - width // 2
        for character in text:
            shape = shapes[character]
            for row in range(12):
                for column, bit in enumerate(shape[row * 7 // 12]):
                    if bit == "1":
                        self.pixels[top + row][left + column] = WHITE if row < 4 else LIGHT if row < 9 else GREY
            left += len(shape[0]) + 3
        for side, start in ((-1, centre - width // 2 - 5), (1, centre + width // 2 + 4)):
            for step in range(34):
                self.pixels[top + 5][start + side * step] = SKY if step < 14 else BLUE
                if step < 20:
                    self.pixels[top + 6][start + side * step] = BLUE

    def body(self, curve, start, end, radius, ramp, under=()):
        """Draw a tapering, round body along a curve, lit from above. The letters in under cover it."""
        shadow, middle, light, shine = ramp
        count = 700
        points = [curve(start + (end - start) * index / count) for index in range(count + 1)]
        lengths = [0.0]
        for (x0, y0), (x1, y1) in zip(points, points[1:]):
            lengths.append(lengths[-1] + math.hypot(x1 - x0, y1 - y0))
        for row in range(HEIGHT):
            for column in range(WIDTH):
                x, y = 2 * column + 1, row + 0.5
                gap = word(x, y, under) if under else 99
                if gap <= 0.5:
                    continue
                best, index = min(((px - x) ** 2 + (py - y) ** 2, i) for i, (px, py) in enumerate(points))
                size, distance = radius(lengths[index] / lengths[-1]), math.sqrt(best)
                if distance > size:
                    # A black rim, but only on top of a letter: elsewhere it would cut the background.
                    if distance <= size + 1.8 and word(x, y) <= 0.5:
                        self.pixels[row][column] = SOLID
                    continue
                x0, y0 = points[max(0, index - 1)]
                x1, y1 = points[min(count, index + 1)]
                across = ((x1 - x0) * (y - points[index][1]) - (y1 - y0) * (x - points[index][0])) / math.hypot(x1 - x0, y1 - y0) / size
                colour = shadow if across > 0.5 else shine if -0.68 < across < -0.25 and size > 3 else light if across < 0.12 else middle
                self.pixels[row][column] = colour

    def head(self, x, y, size, ramp, tilt=0.0):
        """Draw a slim head that looks to the right, with a narrow eye. The game adds the tongue."""
        shadow, middle, light, shine = ramp
        cos, sin = math.cos(tilt), math.sin(tilt)

        def shape(u, v):
            """Skull and snout as two blended circles, flattened at the jaw."""
            skull = math.hypot(u * 0.86, v * 1.05) - size
            snout = math.hypot(max(0, u - size * 1.05) * 0.9 + min(0, u) * 0.4, (v - size * 0.16) * 1.2) - size * 0.62
            mix = max(0.0, 1 - abs(skull - snout) / (size * 0.7))
            return min(skull, snout) - mix * mix * size * 0.17

        for row in range(HEIGHT):
            for column in range(WIDTH):
                dx, dy = 2 * column + 1 - x, row + 0.5 - y
                u, v = dx * cos + dy * sin, dy * cos - dx * sin
                if abs(u) > size * 4 or abs(v) > size * 2:
                    continue
                distance = shape(u, v)
                if distance <= 0:
                    level = v / size
                    colour = shine if -0.78 < level < -0.52 and u < size * 0.9 else light if level < 0.12 else middle if level < 0.55 else shadow
                    if abs(v - size * (0.42 - 0.05 * u / size)) < 0.55 and u > size * 0.35:
                        colour = SOLID                  # The mouth.
                    ex, ey = (u - size * 0.62) / (size * 0.42), (v + size * 0.2 - u * 0.0) / (size * 0.27)
                    if ex * ex + ey * ey < 1.9:
                        colour = SOLID
                    if ex * ex + ey * ey < 1.0 and v > -size * 0.46 + (size - u) * -0.05:
                        colour = SOLID if abs(ex - 0.1) < 0.28 else YELLOW
                    self.pixels[row][column] = colour

    def encode(self):
        """Return bitmap, screen and colour bytes, and update the picture to what the VIC can show."""
        def error(a, b):
            """Weigh a wrong colour as the eye does, brightness first."""
            (r, g, b0), (s, h, c) = PALETTE[a], PALETTE[b]
            luma = 0.3 * (r - s) + 0.59 * (g - h) + 0.11 * (b0 - c)
            mixed = {a, b} & {DARK, GREEN, LIME} and {a, b} & {YELLOW, ORANGE, BROWN, WHITE, CYAN, SKY}
            return (3 * luma * luma + (r - s) ** 2 + (g - h) ** 2 + (b0 - c) ** 2) * (3 if mixed else 1)

        bitmap, screen, colours = bytearray(), bytearray(), bytearray()
        for top in range(0, HEIGHT, 8):
            for left in range(0, WIDTH, 4):
                for y in range(top, top + 8):          # Off the glow the background is as good as black.
                    if not GLOW_TOP <= y < GLOW_TOP + len(GLOW):
                        self.pixels[y][left:left + 4] = [
                            BLACK if colour == SOLID else colour for colour in self.pixels[y][left:left + 4]]
                cell = [self.pixels[top + y][left + x] for y in range(8) for x in range(4)]
                present = sorted(set(cell) - {BLACK})
                counts = {c: cell.count(c) for c in set(cell)}
                options = combinations(present, 3) if len(present) > 3 else [tuple(present)]
                chosen = list(min(options, key=lambda some: sum(
                    n * min(error(c, o) for o in some + (BLACK,)) for c, n in counts.items())))
                table = {c: min(chosen + [BLACK], key=lambda o: error(c, o)) for c in counts}
                chosen += [0] * (3 - len(chosen))
                codes = {BLACK: 0}
                for code, colour in enumerate(chosen, 1):
                    codes.setdefault(colour, code)
                for y in range(8):
                    byte = 0
                    for x in range(4):
                        colour = table[cell[4 * y + x]]
                        self.pixels[top + y][left + x] = colour
                        byte = byte << 2 | codes[colour]
                    bitmap.append(byte)
                screen.append((chosen[0] & 15) << 4 | chosen[1] & 15)
                colours.append(chosen[2] & 15)
        return bytes(bitmap + screen + colours)


def paint():
    """Compose the picture: the word, its reflection and the chase through it."""
    picture = Picture()
    green, purple = (DARK, GREEN, GREEN, LIME), (BLUE, PURPLE, PURPLE, PINK)

    def runner(x):
        """The green serpent swings through the word."""
        return x, 60 + 16 * math.sin((x - 30) / 27.5)

    def hunter(x):
        """The purple serpent closes in from the left edge."""
        return x, 65 + 8 * math.sin((x + 34) / 14)

    def slim(part):
        """A long thin tail that fills out towards the neck."""
        return 1.2 + 4.9 * min(1, part * 2.4) ** 0.75

    picture.lettering()
    # The body passes behind the R, over the U and behind the N.
    picture.body(runner, 36, 291, slim, green, under=(0, 2))
    picture.head(*runner(291), 9.5, green, -0.12)
    picture.body(hunter, -20, 27, lambda part: 7.4, purple)
    picture.head(*hunter(27), 9.5, purple, 0.1)
    for column, row, colour in ((12, 9, SKY), (5, 31, WHITE), (21, 22, BLUE), (14, 40, BLUE), (27, 34, SKY), (146, 28, SKY),
                                (151, 12, WHITE), (156, 36, BLUE), (139, 19, BLUE), (3, 18, BLUE), (145, 40, WHITE)):
        picture.pixels[row][column] = colour
    picture.reflection()
    picture.small_word("ON THE", 85, 6)
    return picture


def main():
    """Write the packed picture and an optional preview."""
    picture = paint()
    Path(sys.argv[1]).write_bytes(picture.encode())
    if len(sys.argv) > 2:
        glow = dict(enumerate(GLOW, GLOW_TOP))
        rows = b"".join(bytes(value for colour in row for _ in (0, 1) for value in PALETTE[colour or glow.get(y, 0)])
                        for y, row in enumerate(picture.pixels))
        Path(sys.argv[2]).write_bytes(f"P6 {WIDTH * 2} {HEIGHT} 255\n".encode() + rows)


if __name__ == "__main__":
    main()
