"""Check the five field layouts and print them as the packed rows in layouts.asm.

Every layout is mirrored, so only the left ten tiles are stored. The checks use the head's real
extent: every place a head can stand must be connected and offer at least two ways out.
"""

LAYOUTS = {
    "brackets": """
        ....................
        ....................
        ...##..........##...
        ...#............#...
        ........#..#........
        ........#..#........
        ........#..#........
        ...#............#...
        ...##..........##...
        ....................
        ....................""",
    "gates": """
        ....................
        ....................
        ..####..####..####..
        ....................
        .....##......##.....
        ........####........
        .....##......##.....
        ....................
        ..####..####..####..
        ....................
        ....................""",
    "rooms": """
        ....................
        ....................
        ..###..######..###..
        ..#..............#..
        ..#..##..##..##..#..
        .........##.........
        ..#..##..##..##..#..
        ..#..............#..
        ..###..######..###..
        ....................
        ....................""",
    "columns": """
        ....................
        ....................
        ..##...#....#...##..
        ..##...#....#...##..
        .......#....#.......
        ....##...##...##....
        .......#....#.......
        ..##...#....#...##..
        ..##...#....#...##..
        ....................
        ....................""",
    "maze": """
        ....................
        ....................
        ..###.##.##.##.###..
        ..#..............#..
        ....##.#.##.#.##....
        ..#.#..#....#..#.#..
        ....##.#.##.#.##....
        ..#..............#..
        ..###.##.##.##.###..
        ....................
        ....................""",
}
SPAWNS = ((39, 12), (116, 12))
LANDMARKS = (0, 9, 19, 23, 36, 100, 119, 200, 210, 219, 107, 112, 84, 95, 65, 74, 145, 154)


def check(name, rows):
    """Return the number of open tiles after checking size, symmetry and movement."""
    assert len(rows) == 11 and all(len(row) == 20 and row == row[::-1] for row in rows), name
    wall = [[cell == "#" for cell in row] for row in rows] + [[False] * 20]

    def fits(x, y):
        return 4 <= x <= 156 and 9 <= y <= 90 and not any(
            wall[(edge - 4) >> 3][side >> 3] for edge in (y - 3, y + 3) for side in (x - 3, x + 3))

    places = {(x, y) for x in range(4, 157) for y in range(9, 91) if fits(x, y)}
    start = next(iter(places))
    seen, queue = {start}, [start]
    for x, y in queue:
        ways = [place for place in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)) if place in places]
        assert len(ways) >= 2, (name, "dead end", x, y)
        for place in ways:
            if place not in seen:
                seen.add(place)
                queue.append(place)
    assert seen == places, (name, "unreachable places", len(places - seen))
    for tile in range(220):
        x, y = tile % 20 * 8 + 4, max(9, tile // 20 * 8 + 8)
        assert wall[tile // 20][tile % 20] or (x, y) in places, (name, "tile centre does not fit", tile)
    for x, y in SPAWNS:
        for back in range(0, 25):
            assert (x - back if x < 80 else x + back, y) in places, (name, "spawn", x, y)
    return sum(not cell for row in wall[:11] for cell in row), [m for m in LANDMARKS if not wall[m // 20][m % 20]]


def main():
    """Check all layouts, then print one byte pair per row."""
    print("; Printed by layouts.py, which also checks every layout. Bit 0 is the left edge.")
    print("layoutRows")
    for name, art in LAYOUTS.items():
        rows = art.split()
        free, landmarks = check(name, rows)
        packed = [sum((cell == "#") << column for column, cell in enumerate(row[:10])) for row in rows]
        print(f"        ; {name}, {free} open tiles, {len(landmarks)} landmarks")
        print("        .word " + ",".join(f"${row:03x}" for row in packed))


if __name__ == "__main__":
    main()
