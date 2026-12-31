"""Check PAL WAVs from tools/record.py at 100 title and 1250 game frames.

Usage: python3 tests/sound.py build/sound-check/new-2k
Capture the far, medium, touching, gold and tag scenes with the same prefix.
"""

import argparse
import array
import math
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


def low_band_rms(path, start, seconds):
    """Measure the thump band without depending on a scientific Python package."""
    result = subprocess.run(
        ["ffmpeg", "-v", "error", "-ss", str(start), "-i", path, "-t", str(seconds),
         "-af", "lowpass=f=80:p=2", "-ac", "1", "-ar", "44100", "-f", "f32le", "-"],
        check=True, capture_output=True,
    )
    samples = array.array("f")
    samples.frombytes(result.stdout)
    if not samples:
        raise SystemExit("No audio in the coin ending window")
    rms = math.sqrt(sum(sample * sample for sample in samples) / len(samples))
    return 20 * math.log10(max(rms, 1e-9))


def check_coin_ending(path):
    """The far-apart gold fixture must return quietly after the note decays.

    In the standard 100/1250-frame capture the coin is struck at frame 500
    (about 9.98 s), and the old master-volume switch occurs 48 ticks later.
    Compare that ending with the same fixture's idle floor on either SID model.
    """
    idle = low_band_rms(path, 8, 0.5)
    ending = low_band_rms(path, 10.85, 0.3)
    print(f"Coin ending below 80 Hz: {ending:.1f} dBFS; idle {idle:.1f} dBFS")
    if ending > idle + 12:
        raise SystemExit("Coin ending has a low-frequency thump above the idle floor")


def check(prefix):
    """Check the separation contrast and the quieter of the two effects."""
    pad = {}
    for scene in ("far", "medium", "touching"):
        # Let the fade settle, measure several beats of the detuned voices and stop before the first star chimes.
        pad[scene] = levels(f"{prefix}-{scene}.wav", 7, 9)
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
    check_coin_ending(f"{prefix}-gold.wav")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("prefix", nargs="?")
    parser.add_argument("--coin-ending", metavar="WAV", help="check a far-apart gold capture on either SID model")
    args = parser.parse_args()
    if args.coin_ending:
        check_coin_ending(args.coin_ending)
    elif args.prefix:
        check(args.prefix)
    else:
        parser.error("provide a fixture prefix or --coin-ending WAV")
