"""Summarize the RESULT lines that tests/arena.js printed, one row per pairing."""

import json
import re
import sys
from collections import defaultdict


def main():
    pairings = defaultdict(list)
    for match in re.finditer(r"RESULT (\{.*\})", sys.stdin.read()):
        result = json.loads(match.group(1))
        pairings[result["first"], result["second"]].append(result)
    print(f"{'pairing':34} n win%  score      tags      run     gold    bites   other lead near far median longest stuck  lost stars  x1/x2/x3/x4       ghost hits/then caught")
    for (first, second), matches in sorted(pairings.items()):
        def mean(read):
            return sum(map(read, matches)) / len(matches)

        def pair(key):
            return "/".join(f"{mean(lambda m, p=p: m[key][p]):.0f}" for p in (0, 1))

        rates = "-"
        if all("dare" in m for m in matches):
            rates = "/".join(f"{mean(lambda m, r=r: (m['dare'] + [0])[r] / max(1, m['ticks'])):.2f}" for r in (1, 2, 3, 4))
        wins = mean(lambda m: (m["scores"][0] > m["scores"][1]) + 0.5 * (m["scores"][0] == m["scores"][1]))
        print(f"{first + ' v ' + second:34} {len(matches)} {100 * wins:3.0f} {pair('scores'):>9} {pair('tags'):>8}"
              f" {pair('runs'):>9} {pair('gold'):>7} {pair('bites'):>7} {pair('other'):>7} {mean(lambda m: m['leadChanges']):4.1f}"
              f" {mean(lambda m: m['near']):.2f} {mean(lambda m: m['far']):.2f}"
              f" {mean(lambda m: m['medianRole'] or 270):5.1f} {mean(lambda m: m['longestRole']):6.0f} {mean(lambda m: m['stuck']):4.1f} {mean(lambda m: m.get('lost', 0)):5.0f}"
              f" {pair('stars') if all('stars' in m for m in matches) else '-':>5}"
              f"  {rates}"
              f"  {pair('hits') if all('hits' in m for m in matches) else '-'} / {mean(lambda m: m.get('ghostTags', 0)):.1f}")


if __name__ == "__main__":
    main()
