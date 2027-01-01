"""Generate the sprites and head collision outlines used by the two builds.

2K uses $d025 for the body, the individual sprite colour for the outline,
and $d026 for highlights. Its four heads are followed by three body sizes.
Extended uses an individual body colour, black outline, white eyes and a
separate single-colour halo. Its collision outlines follow the sprite data.
"""

import math
import sys
from pathlib import Path

SPRITE_HEIGHT = 21
SPRITE_WIDTH = 24
BYTES_PER_ROW = 3
PAIRS_PER_BYTE = 4
PAIRS_PER_ROW = BYTES_PER_ROW * PAIRS_PER_BYTE
TAG_CENTRE_COLUMN = 6


def pack_multicolour(pixel_pair):
    """Pack four two-bit pixel pairs into each byte and pad to one sprite slot."""
    sprite = bytearray()
    for row in range(SPRITE_HEIGHT):
        for byte_column in range(BYTES_PER_ROW):
            packed_byte = 0
            for pair in range(PAIRS_PER_BYTE):
                column = byte_column * PAIRS_PER_BYTE + pair
                packed_byte = (packed_byte << 2) | pixel_pair(column, row)
            sprite.append(packed_byte)
    return bytes(sprite) + b"\0"


def ball(radius):
    """Return the pixel function for one shaded 2K body segment."""

    def pixel_pair(column, row):
        """Choose background, outline, highlight or body ink by distance."""
        offset_x = (column * 2 + 1) - 12
        offset_y = row + 0.5 - 10.5
        distance = math.hypot(offset_x, offset_y)
        if distance > radius:
            return 0
        if distance > radius - 2:
            return 2
        if math.hypot(offset_x + radius * 0.3, offset_y + radius * 0.35) < radius * 0.33:
            return 3
        return 1

    return pixel_pair


def head(facing_x, facing_y):
    """Return the pixel function for a 2K head facing along the given vector."""

    def pixel_pair(column, row):
        """Draw the jaw, snout, ridge and eyes in head-relative coordinates."""
        offset_x = (column * 2 + 1) - 12
        offset_y = row + 0.5 - 10.5
        forward = offset_x * facing_x + offset_y * facing_y
        sideways = abs(offset_x * facing_y - offset_y * facing_x)
        # All four faces share an ink outline so the game can test head contact
        # with one table. The facing direction only changes the markings.
        distance = math.hypot(offset_x, offset_y)
        if distance > 9.5:
            return 0
        if 1 <= forward < 4.5 and 3 <= sideways < 6.2:
            return 3
        if distance > 7.5 or forward > 8.4:
            return 2
        if forward < -1 and sideways < 1.3:
            return 2
        return 1

    return pixel_pair


def tag_figure(radius):
    """Return the pixel function for a round extended head or figure."""

    def pixel_pair(column, row):
        """Use black for the rim and individual ink for the body."""
        offset_x = (column - TAG_CENTRE_COLUMN) * 2
        offset_y = row - 10
        distance = math.hypot(offset_x, offset_y)
        if distance > radius:
            return 0
        if distance > radius - 1.8:
            return 1
        return 2

    return pixel_pair


def eyes(shift_x, shift_y, look):
    """Return the pixel function for a head whose eyes look one way.

    The eyes are normal, wide (close to the chaser) or closed (frozen or waiting).
    """
    body = tag_figure(7.1)

    def pixel_pair(column, row):
        """Put two eyes on the round body, moved toward the direction of travel."""
        offset_x = column - TAG_CENTRE_COLUMN - shift_x
        offset_y = row - 10 - shift_y
        rows = {"normal": (-2, -1, 0), "wide": (-3, -2, -1, 0, 1), "closed": (0,)}[look]
        ink = body(column, row)
        return 3 if ink == 2 and offset_x in (-1, 1) and offset_y in rows else ink

    return pixel_pair


def gold(step):
    """Return one step of the gold diamond: cut facets with a light that runs over them."""
    glint = -9 + 18 * step / (GOLD_STEPS - 1)

    def pixel_pair(column, row):
        """Draw the diamond around its collection coordinate, with a black rim."""
        offset_x = 2 * (column - TAG_CENTRE_COLUMN)
        offset_y = row - 10
        distance = abs(offset_x) + abs(offset_y)
        if distance > 9:
            return 0
        if distance > 7:
            return 1
        return 3 if abs(offset_x + offset_y - glint) < 1.6 else 2

    return pixel_pair


def pack_hires(pixel):
    """Pack a one-bit-per-pixel sprite and pad it to one sprite slot."""
    sprite = bytearray()
    for row in range(SPRITE_HEIGHT):
        packed_row = 0
        for column in range(SPRITE_WIDTH):
            packed_row = (packed_row << 1) | bool(pixel(column, row))
        sprite.extend(packed_row.to_bytes(BYTES_PER_ROW, "big"))
    return bytes(sprite) + b"\0"


def halo(dashed):
    """Return the chaser's ring. A dashed ring marks a chaser who has to wait."""

    def pixel(column, row):
        """Keep the ring between two radii and cut it into eight dashes on request."""
        offset_x, offset_y = column - 12.5, row - 10
        if not 8.2 <= math.hypot(offset_x, offset_y) <= 10.1:
            return False
        return not dashed or (math.degrees(math.atan2(offset_y, offset_x)) + 11.25) % 45 < 24

    return pixel


STAR_STEPS = 16
GHOST_STEPS = 8
GOLD_STEPS = 8
SUBPIXELS = 8


def covered(inside, column, row):
    """Say whether a shape covers at least half of a pixel, so that its edges come out even."""
    hits = sum(
        inside(column + (x + .5) / SUBPIXELS, row + (y + .5) / SUBPIXELS)
        for y in range(SUBPIXELS) for x in range(SUBPIXELS)
    )
    return 2 * hits >= SUBPIXELS ** 2


# Half the width of the star in each of its lines, and half the gap between its legs.
STAR_LINES = [(1, 0), (1, 0), (2, 0), (2, 0), (3, 0), (3, 0), (4, 0), (11, 0), (10, 0), (8, 0), (7, 0), (6, 0),
              (6, 0), (6, 0), (7, 0), (7, 1), (8, 3), (8, 4), (9, 6), (9, 8)]


def star(step):
    """Return one step of half a turn of an upright five-pointed star round its vertical axis.

    Every step is its own mirror image and keeps its full height, so the edges stay clean while it turns."""
    width = abs(math.cos(math.pi * step / STAR_STEPS))

    def pixel(column, row):
        if row >= len(STAR_LINES):
            return False
        half, gap = (length * width for length in STAR_LINES[row])
        distance = column - 12 if column >= 12 else 11 - column
        half = max(1, round(half))
        return min(round(gap), half - 1) <= distance < half

    return pixel


def ghost(step):
    """Return one step of the ghost: a smooth hood whose hem flows to one side."""
    phase = 2 * math.pi * step / GHOST_STEPS

    def inside(x, y):
        x -= 12
        if abs(x) > 7:
            return False
        if y < 9:
            return math.hypot(x, y - 9) <= 7
        return y < 16 + 1.7 * math.sin(x * 2 * math.pi / 7 + phase)

    def pixel(column, row):
        """Cut two eyes out of the hood."""
        x, y = column, row
        eye = (x in (8, 9, 10) or x in (13, 14, 15)) and 7 <= y <= 10 and not (x in (8, 10, 13, 15) and y in (7, 10))
        return covered(inside, column, row) and not eye

    return pixel


def collision_outline(figure):
    """Encode inclusive left and right opaque pair offsets, with empty-row sentinels."""
    left_edges = bytearray()
    right_edges = bytearray()
    for row in range(SPRITE_HEIGHT):
        occupied = [column for column in range(PAIRS_PER_ROW) if figure(column, row)]
        if occupied:
            left_edges.append((min(occupied) - TAG_CENTRE_COLUMN) & 255)
            right_edges.append((max(occupied) - TAG_CENTRE_COLUMN) & 255)
        else:
            left_edges.append(127)
            right_edges.append(128)
    return left_edges + right_edges


def extended_sprites():
    """Build the 20 images in the order that video.asm names, then the collision outline."""
    directions = ((0, 0), (0, -2), (0, 2), (-1, 0), (1, 0))
    heads = [eyes(x, y, look) for look in ("normal", "wide") for x, y in directions]
    heads.append(eyes(0, 0, "closed"))
    images = [pack_multicolour(figure) for figure in heads]
    images.append(pack_multicolour(eyes(0, 2, "closed")))
    images += [pack_hires(halo(dashed)) for dashed in (False, True)]
    images += [pack_multicolour(gold(0))] * 2     # The game writes the next steps of these six images.
    images += [pack_hires(star(0))] * 2
    images += [pack_hires(ghost(0))] * 2
    outlines = {bytes(collision_outline(figure)) for figure in heads}
    assert len(outlines) == 1, "every head must share one silhouette"
    return b"".join(images) + outlines.pop()


def compact_sprites():
    """Build four oriented 2K heads followed by the three body sizes."""
    heads = [head(0, -1), head(0, 1), head(-1, 0), head(1, 0)]
    bodies = [ball(9), ball(7.2), ball(5)]
    # For each raster-line separation, store one more than the maximum
    # horizontal offset (pixel pairs) for which two head silhouettes touch.
    ink_rows = [
        [column for column in range(PAIRS_PER_BYTE * BYTES_PER_ROW) if heads[0](column, row)]
        for row in range(SPRITE_HEIGHT)
    ]
    contact_limits = bytes(
        max(
            (max(top) - min(bottom) + 1
             for top, bottom in zip(ink_rows, ink_rows[dy:]) if top and bottom),
            default=0,
        )
        for dy in range(SPRITE_HEIGHT)
    )
    def opponent_ring(column, row):
        distance = math.hypot((column * 2 + 1) - 12, row - 10)
        return 3 if 8.5 < distance < 10.5 else 0

    return b"".join(pack_multicolour(sprite) for sprite in heads + bodies + [opponent_ring]) + contact_limits


def main():
    """Write the requested sprite set to the output path."""
    output = Path(sys.argv[1])
    if "steps" in sys.argv[2:]:               # The second half of the star's steps mirrors the first.
        output.write_bytes(b"".join(
            [pack_hires(star(step)) for step in range(STAR_STEPS // 2 + 1)]
            + [pack_multicolour(gold(step)) for step in range(GOLD_STEPS)]
            + [pack_hires(ghost(step)) for step in range(GHOST_STEPS)]))
        return
    extended = "ext" in sys.argv[2:]
    output.write_bytes(extended_sprites() if extended else compact_sprites())


if __name__ == "__main__":
    main()
