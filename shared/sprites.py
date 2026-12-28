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


def tag_figure(radius, face=False):
    """Return the pixel function for a round extended head or figure."""

    def pixel_pair(column, row):
        """Use black for the rim, white for eyes and individual ink for the body."""
        offset_x = (column - TAG_CENTRE_COLUMN) * 2
        offset_y = row - 10
        distance = math.hypot(offset_x, offset_y)
        if distance > radius:
            return 0
        if distance > radius - 1.8:
            return 1
        if face and offset_x in (-2, 2) and offset_y in (-2, -1, 0):
            return 3
        return 2

    return pixel_pair


def gold(column, row):
    """Draw the gold diamond around its collection coordinate."""
    offset_x = abs(2 * (column - TAG_CENTRE_COLUMN) - 1)
    offset_y = abs(row - 10)
    return 2 if offset_x + offset_y <= 7 else 0


def halo():
    """Pack the chaser's ring as a one-bit-per-pixel sprite."""
    sprite = bytearray()
    for row in range(SPRITE_HEIGHT):
        packed_row = 0
        for column in range(SPRITE_WIDTH):
            distance = math.hypot(column - 12.5, row - 10)
            packed_row = (packed_row << 1) | (8.2 <= distance <= 10.1)
        sprite.extend(packed_row.to_bytes(BYTES_PER_ROW, "big"))
    return sprite + b"\0"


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
    """Build the extended head, gold, ring and silhouette, in load order."""
    face = tag_figure(7.1, face=True)
    return pack_multicolour(face) + pack_multicolour(gold) + halo() + collision_outline(face)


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
    extended = "ext" in sys.argv[2:]
    output.write_bytes(extended_sprites() if extended else compact_sprites())


if __name__ == "__main__":
    main()
