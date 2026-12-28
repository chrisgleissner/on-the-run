"""Check PAL WAVs from tools/record.py at 100 title and 1250 game frames.

Usage: python3 tests/sound.py build/sound-check/new-2k
Capture the far, medium, touching, gold and tag scenes with the same prefix.
"""

import argparse
import re
import subprocess


def levels(path, start, seconds):
    """Return RMS and sample peak in dBFS for a fixed recording window."""
    result = subprocess.run(
        ["ffmpeg", "-hide_banner", "-nostats", "-ss", str(start), "-i", path,
         "-t", str(seconds), "-af", "volumedetect", "-f", "null", "-"],
        check=True, capture_output=True, text=True,
    )
    return tuple(float(value) for value in re.findall(
        r"(?:mean|max)_volume: (-?[\d.]+) dB", result.stderr
    ))


def check(prefix):
    """Check the separation contrast and the quieter of the two effects."""
    pad = {}
    for scene in ("far", "medium", "touching"):
        # Four swells, after the game has entered its held separation.
        pad[scene] = levels(f"{prefix}-{scene}.wav", 7, 16)
        mean, peak = pad[scene]
        print(f"{scene:8} RMS {mean:5.1f} dBFS, peak {peak:5.1f} dBFS")

    effects = {}
    for effect in ("gold", "tag"):
        _, effects[effect] = levels(f"{prefix}-{effect}.wav", 9.5, 2)
        print(f"{effect:8} peak {effects[effect]:5.1f} dBFS")

    far, medium, touching = (pad[scene][0] for scene in ("far", "medium", "touching"))
    contrast = touching - far
    margin = min(effects.values()) - pad["touching"][1]
    print(f"Far to touching: {contrast:.1f} dB. Minimum effect margin: {margin:.1f} dB.")
    if not far < medium < touching or contrast < 14:
        raise SystemExit("Pad RMS must rise at each separation and gain at least 14 dB")
    if margin < 6:
        raise SystemExit("An effect is less than 6 dB above the touching pad peak")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("prefix")
    check(parser.parse_args().prefix)
