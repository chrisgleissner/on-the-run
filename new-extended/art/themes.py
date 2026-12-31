"""Draw the wall and floor themes and write them into themes.asm.

A wall tile has four quarters of one character cell each. A quarter looks at the neighbour beside it, the one
above or below it and the one between them, which gives five shapes: inside, inner corner, two straight edges
and outer corner. So walls of any shape join without seams. Pixels are 0 black, 1 dark, 2 middle, 3 light;
every arena brings its own three colours. The floor uses only pixel value 3, whose colour is free in the
cells that the serpents cross.
"""
import math
import random

INSIDE, INNER, ROW, COLUMN, OUTER = range(5)
random.seed(4)
NOISE = [[random.random() for _ in range(8)] for _ in range(16)]


def shape(case, side, line, x, y, radius):
    """Return depth below the surface (negative outside) and the outward normal for a point of a tile."""
    left, top = x < 8, y < 8
    ex, ey = (x if left else 16 - x), (y if top else 16 - y)
    sx, sy = (-1 if left else 1), (-1 if top else 1)
    if case == INSIDE:
        return 8, 0, 0
    if case == INNER:
        distance = math.hypot(ex, ey)
        return min(8, distance), sx * ex / max(distance, 1), sy * ey / max(distance, 1)
    if case == ROW:
        return ey, 0, sy
    if case == COLUMN:
        return ex, sx, 0
    ax, ay = radius - ex, radius - ey
    if ax > 0 and ay > 0:
        distance = math.hypot(ax, ay)
        return radius - distance, sx * ax / max(distance, .1), sy * ay / max(distance, .1)
    return (ex, sx, 0) if ex < ey else (ey, 0, sy)


def light(nx, ny):
    return -.55 * nx - .83 * ny


def bevel(width, inner, outline=1.1):
    """A raised block: lit from the upper left, with a pattern on its top."""
    def paint(depth, nx, ny, cx, y):
        glow = light(nx, ny)
        if depth < outline:
            return 3 if glow > .2 else 1
        if depth < width:
            return 3 if glow > .45 else 2 if glow > -.3 else 1
        return inner(cx, y)
    return paint


def neon(depth, nx, ny, cx, y):
    if depth < 1.2:
        return 1
    if depth < 3.1:
        return 3
    if depth < 4.6:
        return 2
    return 1 if depth > 6 and (cx + y) % 4 == 0 else 0


def tube(depth, nx, ny, cx, y):
    glow = light(nx, ny) * (1 - depth / 9)
    if depth < .9:
        return 1
    return 3 if .28 < glow < .62 else 2 if glow > -.22 else 1


def ball(depth, nx, ny, cx, y):
    """Round and glossy, with a small highlight."""
    fx, fy = cx * 2 + 1 - 8, y + .5 - 8
    if depth < 1:
        return 1
    if math.hypot(fx + 3, fy + 3.4) < 2.3:
        return 3
    return 2 if math.hypot(fx + 2, fy + 2.4) < 7.2 else 1


def stone(cx, y):
    return 1 if NOISE[y][cx] < .12 else 3 if NOISE[(y + 7) % 16][(cx + 3) % 8] < .06 else 2


def brick(cx, y):
    course = y // 4
    return 1 if y % 4 == 3 or (cx + (2 if course % 2 else 0)) % 4 == 0 and y % 4 != 3 and (cx + 2 * (course % 2)) % 8 == 0 else 2


def crystal(cx, y):
    step = (cx * 2 + y) % 16
    return 3 if step in (3, 4) else 1 if step in (10, 11, 12) else 2


def planks(cx, y):
    return 1 if y % 8 == 7 or (y % 8 == 3 and cx in (1, 2, 5)) or (cx == (6 if y < 8 else 2) and y % 8 < 7) else 2


def scales(cx, y):
    row = y // 4
    fx = (cx * 2 + (8 if row % 2 else 0)) % 16
    d = math.hypot((fx % 8) - 3.5, y % 4 - .2)
    return 1 if d > 3.6 else 3 if d < 1.3 else 2


def leaves(cx, y):
    value = NOISE[y][cx]
    return 3 if value < .2 else 1 if value > .62 else 2


def circuit(cx, y):
    if y in (3, 11) and cx != 5 or cx == 2 and 3 <= y <= 11:
        return 3
    return 1 if (cx, y) in ((5, 3), (5, 11), (5, 4), (5, 10)) else 2


def lava(cx, y):
    value = math.sin(cx * math.pi / 4 + 1.7 * math.sin(y * math.pi / 8)) + math.cos(y * math.pi / 8)
    return 3 if value > 1.25 else 2 if value > .55 else 1


def mesh(cx, y):
    return 3 if (cx * 2 + y) % 8 == 0 else 1 if (cx * 2 - y) % 8 == 0 else 0


def windows(cx, y):
    return 3 if y % 8 in (2, 3, 4) and cx % 4 in (1, 2) else 1 if y % 8 == 5 and cx % 4 in (1, 2) else 2


def waves(cx, y):
    return 3 if (y + round(1.6 * math.sin(cx * math.pi / 4))) % 8 == 0 else 1 if (y + round(1.6 * math.sin(cx * math.pi / 4))) % 8 == 4 else 2


# Floors: true where the dim floor colour shows.
def plain(cx, y):
    return False


def grid(cx, y):
    return y == 0 or cx == 0


def dotted(cx, y):
    return (y == 0 and cx % 2 == 0) or (cx == 0 and y % 4 == 0)


def pebbles(cx, y):
    return NOISE[y][cx] < .05


def ripples(cx, y):
    return (y + round(1.6 * math.sin(cx * math.pi / 4))) % 8 == 0


def rain(cx, y):
    return (cx + y // 2) % 8 == 0 and y % 4 < 2


def studs(cx, y):
    return (cx, y) in ((4, 8), (0, 0))


def tiles(cx, y):
    return y == 15 or cx == (7 if y < 8 else 3) or y == 7


def crosses(cx, y):
    return (cx == 4 and 6 <= y <= 10) or (y == 8 and 3 <= cx <= 5)


def diamonds(cx, y):
    return abs(cx * 2 + .5 - 8) + abs(y - 8) in (7.5, 8.5) and (cx + y) % 2 == 0


def weave(cx, y):
    return (y % 8 == 2 and cx % 8 < 3) or (cx == 5 and y % 16 in (7, 9, 11))


def stars(cx, y):
    return (cx, y) in ((1, 3), (6, 12), (3, 9))


THEMES = {
    "stone": (6, bevel(3.4, stone), dotted),
    "brick": (4, bevel(2.4, brick), studs),
    "bubble": (8, ball, ripples),
    "neon": (6, neon, grid),
    "pipe": (7, tube, rain),
    "crystal": (7, bevel(3, crystal), diamonds),
    "wood": (3, bevel(2, planks), weave),
    "scales": (7, bevel(2.2, scales), pebbles),
    "hedge": (7, bevel(2, leaves), pebbles),
    "circuit": (3, bevel(2, circuit), crosses),
    "lava": (7, bevel(2.2, lava), stars),
    "mesh": (4, bevel(2.6, mesh), tiles),
    "city": (2, bevel(1.6, windows), grid),
    "water": (8, bevel(2.4, waves), stars),
}


def theme_cells(name):
    """Return 24 cells: five shapes for each quarter, then four cells of floor."""
    radius, paint, floor = THEMES[name]
    cells = []
    for quarter in range(4):
        for case in range(5):
            cell = []
            for line in range(8):
                y = line + 8 * (quarter // 2)
                value = 0
                for column in range(4):
                    cx = column + 4 * (quarter % 2)
                    depth, nx, ny = shape(case, 0, 0, cx * 2 + 1, y + .5, radius)
                    value = value * 4 + (paint(depth, nx, ny, cx, y) if depth > 0 else 0)
                cell.append(value)
            cells.append(cell)
    for quarter in range(4):
        cells.append([sum((3 if floor(column + 4 * (quarter % 2), line + 8 * (quarter // 2)) else 0) << (6 - 2 * column)
                          for column in range(4)) for line in range(8)])
    return cells


def main():
    print("; Printed by art/themes.py. A theme holds five shapes for each quarter of a wall tile and four floor cells.")
    print(f"themeSize       = 192\nthemeCount      = {len(THEMES)}\nallThemes")
    for name in THEMES:
        print(f"        ; {name}")
        for cell in theme_cells(name):
            print("        .byte " + ",".join(f"${value:02x}" for value in cell))


if __name__ == "__main__":
    main()
