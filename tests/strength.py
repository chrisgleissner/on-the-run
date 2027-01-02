#!/usr/bin/env python3
"""Check that the rivals of New extended are as strong as they were tuned to be.

Usage: strength.py [PRG SYM], by default the build in build/.
A simulated good player meets two rivals in a fixed set of matches on PAL and NTSC. The test fails when the share of
turns that the player wins is too far from that of release v2.2.0: with more the rival has become weaker, with
less stronger.
Every change of the program shuffles the matches, and with this many turns that moves a share by four points
or so. Rivals lose far more when the drawing takes the time of their plans. See sim/rates.py for a whole table.
"""
import sys
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).parent / "sim"))
from rates import measure, share

MATCHES = 80
# Standard and rival: for catches and for escapes, the share of release v2.2.0 in percent.
EXPECTED = {("PAL", 4): (86, 41), ("PAL", 7): (32, 12), ("NTSC", 4): (93, 38), ("NTSC", 7): (54, 18)}
TOLERANCE = 15

build = Path(__file__).parent.parent / "build/ontherun-new-extended"
program, symbols = sys.argv[1:3] if len(sys.argv) > 2 else (f"{build}.prg", f"{build}.sym")
failed = False
for standard in "PAL", "NTSC":
    rivals = [rival for name, rival in EXPECTED if name == standard]
    found = measure(program, symbols, rivals, ["good"], MATCHES, standard == "NTSC")
    for rival in rivals:
        turns = found[rival, "good"][0]
        for role, name, expected in zip("cr", ("catches", "escapes from"), EXPECTED[standard, rival]):
            won = share(turns, role)
            wrong = abs(won - expected) > TOLERANCE
            failed |= wrong
            print(f"{'FAIL' if wrong else 'ok'} {standard}: the player {name} rival {rival} in {won:.0f} % of {len(turns) // 2} turns, "
                  f"expected {expected} +/- {TOLERANCE}")
sys.exit(failed)
