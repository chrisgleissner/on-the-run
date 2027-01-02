#!/usr/bin/env python3
"""Compare the arenas: a simulated good player against rival 4 in rounds 9 and 10, so that only the arena differs.

Usage: arenas.py PRG SYM [matches=20] [ntsc]
The columns: catches the rival, escapes from it, mean distance of the heads, tiles a runner visits in a second,
seconds until a catch.
"""
import os, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

options = dict((a + "=1").split("=")[:2] for a in sys.argv[3:])
matches = int(options.get("matches", 20))
with tempfile.TemporaryDirectory(prefix="ontherun-") as folder, ThreadPoolExecutor(4) as pool:
    player = Path(folder) / "play"
    subprocess.run(["gcc", "-O3", "-w", "-o", player, Path(__file__).parent / "play.c", "-lm"], check=True)

    def play(arena):
        env = {**os.environ, "ARENA": str(arena), "FREE": "10", "TURNS": "1", **({"NTSC": "1"} if "ntsc" in options else {})}
        seeds = map(str, range(arena * 50 + 1, arena * 50 + matches + 1))
        text = subprocess.run([player, *sys.argv[1:3], "4", "good", *seeds], env=env, check=True, capture_output=True, text=True).stdout
        return [line.split() for line in text.splitlines() if line.startswith("T ")]

    print("arena  catch escape  gap  tiles/s  seconds")
    for arena, turns in enumerate(pool.map(play, range(40))):
        share = lambda role: 100 * sum(t[4] == "+" for t in turns if t[3] == role) / max(1, sum(t[3] == role for t in turns))
        caught = [int(t[6]) for t in turns if t[3] == "c" and t[4] == "+"]
        print(f"{arena:5} {share('c'):5.0f}% {share('r'):5.0f}% {sum(float(t[8]) for t in turns) / len(turns):4.0f}"
              f" {sum(int(t[16]) for t in turns) / max(1, sum(int(t[6]) for t in turns)):8.1f} {sum(caught) / max(1, len(caught)):8.1f}")
