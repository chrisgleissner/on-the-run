#!/usr/bin/env python3
"""Report how often a simulated person wins a turn, by rival, role and skill.

Usage: rates.py PRG SYM [matches=20] [skills=average,expert] [rivals=0-8]
Every match plays the two rounds of one rival, so 20 matches give 40 turns in each role. Rival 8 stands for
rounds 17 to 24, where the last rival goes on. The columns: catches the rival, escapes from it, both, and the
ticks of a thousand that took longer than a video frame.
"""
import os, re, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).parent


def measure(program, symbols, rivals, skills, matches, ntsc=False):
    """Play the matches on PAL or NTSC and return the turns as (role, won), the long ticks and all ticks of each rival and skill."""
    with tempfile.TemporaryDirectory(prefix="ontherun-") as folder, ThreadPoolExecutor(4) as pool:
        player = Path(folder) / "play"
        subprocess.run(["gcc", "-O3", "-w", "-o", player, ROOT / "play.c", "-lm"], check=True)

        def play(job):
            rival, skill, seeds = job
            rounds = "24" if rival == 8 else str(2 * rival + 2)
            command = [player, program, symbols, str(min(rival, 7)), skill, *map(str, seeds)]
            # The turns of rounds 15 and 16 belong to rival 7 alone.
            text = subprocess.run(command, env={**os.environ, "FREE": rounds, **({"NTSC": "1"} if ntsc else {})}, check=True, capture_output=True, text=True).stdout
            turns = [(role, won) for number, role, won in re.findall(r" (\d+)([cr])([+-])", text) if rival != 8 or int(number) > 16]
            return rival, skill, turns, [sum(map(int, n)) for n in zip(*re.findall(r"slow (\d+) of (\d+)", text))]

        jobs = [(r, s, range(1 + i, matches + 1, 4)) for r in rivals for s in skills for i in range(min(4, matches))]
        found = {}
        for rival, skill, turns, slow in pool.map(play, jobs):
            entry = found.setdefault((rival, skill), [[], 0, 0])
            entry[0] += turns
            entry[1] += slow[0]
            entry[2] += slow[1]
    return found


def share(turns, roles="cr"):
    """Percentage of the turns in these roles that the simulated person won."""
    return 100 * sum(won == "+" for role, won in turns if role in roles) / max(1, sum(role in roles for role, _ in turns))


if __name__ == "__main__":
    options = dict(a.split("=") for a in sys.argv[3:])
    skills = options.get("skills", "average,expert").split(",")
    first, last = (options.get("rivals", "0-8") + "-" + options.get("rivals", "0-8")).split("-")[:2]
    rivals = range(int(first), int(last) + 1)
    found = measure(*sys.argv[1:3], rivals, skills, int(options.get("matches", 20)))
    print("rival  " + "  ".join(f"{s:>8} catch escape  both  slow" for s in skills))
    for rival in rivals:
        cells = []
        for skill in skills:
            turns, slow, ticks = found[rival, skill]
            cells.append(f"{'':8} {share(turns, 'c'):4.0f}% {share(turns, 'r'):5.0f}% {share(turns):4.0f}% {1000 * slow / ticks:5.1f}")
        print(f"{'7, 17+' if rival == 8 else rival:<6}" + "  ".join(cells))
