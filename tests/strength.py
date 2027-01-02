#!/usr/bin/env python3
"""Check that the rivals of New extended are as strong as they were tuned to be.

Usage: strength.py [PRG SYM], by default the build in build/.
A simulated good player meets two rivals in a fixed set of matches on PAL. The test fails when the share of
turns that the player wins leaves the accepted range: above it a rival has become weaker, below it stronger.
Every change of the program shuffles the matches, and with this many turns that moves a share by three points
or so. Rivals lose far more when the drawing takes the time of their plans. See sim/rates.py for a whole table.
"""
import sys
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).parent / "sim"))
from rates import measure, share

MATCHES = 80
# Rival: lowest and highest share of turns won, around the shares of release v2.2.0.
ACCEPTED = {4: (54, 74), 7: (16, 36)}

build = Path(__file__).parent.parent / "build/ontherun-new-extended"
program, symbols = sys.argv[1:3] if len(sys.argv) > 2 else (f"{build}.prg", f"{build}.sym")
found = measure(program, symbols, ACCEPTED, ["good"], MATCHES)
failed = False
for rival, (low, high) in ACCEPTED.items():
    turns = found[rival, "good"][0]
    won = share(turns)
    wrong = not low <= won <= high
    failed |= wrong
    print(f"{'FAIL' if wrong else 'ok'} rival {rival}: the player wins {won:.1f} % of {len(turns)} turns, accepted {low} to {high} %")
sys.exit(failed)
