# On the Run

**A two-player chase for the Commodore 64. Written in 1991, picked up again in 2026.**

[![build](https://github.com/chrisgleissner/on-the-run/actions/workflows/build.yml/badge.svg)](https://github.com/chrisgleissner/on-the-run/actions/workflows/build.yml)
[![License: GPL v3](https://img.shields.io/badge/License-GPL%20v3-blue.svg)](LICENSE)

Two serpents, two halves of the screen, one hunt. One player is the hunter, the other the prey. Get close enough for long enough and the prey is caught: now the hunter has to run.

![A chase in the new extended version](media/gameplay.gif)

**[Watch a whole match with sound](media/gameplay.mp4)** (new extended version, the computer plays both sides)

## Three versions

| | Original 2K | New 2K | New extended |
|---|---|---|---|
| **Year** | 1991 | 2026 | 2026 |
| **Size** | 2,048 bytes | 1,908 bytes (limit 2,048) | 7,137 bytes (limit 16,384) |
| **Source** | [`original-2k/`](original-2k) | [`new-2k/`](new-2k) | [`new-extended/`](new-extended) |
| **Program** | `ontherun-original-2k.prg` | `ontherun-new-2k.prg` | `ontherun-new-extended.prg` |
| **Players** | 2 | 1 or 2 | 1 (three levels) or 2 |
| **Sound** | one tone that follows the distance | heartbeat and effects | music and effects |

Every folder holds the complete source of its version. The only parts that the two new versions share are the unpacker and the script that draws the sprites, in [`shared/`](shared).

To play, take the programs from the latest [build](https://github.com/chrisgleissner/on-the-run/actions/workflows/build.yml) (artifact `on-the-run`), or [build them yourself](#build). They run on a C64 and in an emulator such as VICE: load one and type `RUN`.

### Original 2K (1991)

| | | |
|---|---|---|
| ![Original, chase](media/original-2k-1.png) | ![Original, close to the other player](media/original-2k-2.png) | ![Original, the border flashes when the distance is small](media/original-2k-3.png) |

The game as it went to the magazine. It puts 16 sprites on the screen, twice as many as the C64 has, in 2,048 bytes. The closer the follower is to the leader, the faster the score runs.

[`source-1991.txt`](original-2k/source-1991.txt) is the source as it was saved in 1991, with its German comments. [`ontherun.asm`](original-2k/ontherun.asm) is the same source for a current assembler, and it builds the submitted program byte for byte. CI checks that for every change on `main`.

### New 2K (2026)

| | | |
|---|---|---|
| ![New 2K, the hunter closes in](media/new-2k-1.png) | ![New 2K, after a catch](media/new-2k-2.png) | ![New 2K, race for the gold](media/new-2k-3.png) |

What fits into the same 2 KB today. It is a new program with the idea of the old one:

- a catch swaps the roles at once, in one match of 90 seconds that gets faster
- the score rises slowly, and nothing is lost in a blink
- gold to grab, mines to avoid, and a sprint that has to recharge
- a computer opponent
- serpents with a head, a body and a tail, on a grid that moves against you
- low, soft sound

### New extended (2026)

| | | |
|---|---|---|
| ![Extended, stage 2](media/new-extended-1.png) | ![Extended, stage 3](media/new-extended-2.png) | ![Extended, stage 5](media/new-extended-3.png) |

The new 2K version with room to breathe:

- music for the title, the chase and the end, written as text with [SIDWave](https://github.com/chrisgleissner/sidwave)
- five stages with their own pattern and colours, like the five stages of 1991
- three levels of computer opponent: easy, medium and hard
- three pieces of gold and three mines, and a mine also takes your sprint
- a shock wave at every catch, and a hunter who gets faster until it catches something

## How to play the new versions

| | |
|---|---|
| **Player 1**, upper serpent | joystick in port 2 |
| **Player 2**, lower serpent | joystick in port 1 |
| **Fire** | sprint; the bar shows what is left, and it refills when you let go |
| **Start, new 2K** | fire on port 2: against the computer; fire on port 1: two players |
| **Start, new extended** | up and down choose the mode, fire starts |

Both players are on the same field, and each half of the screen shows one of them. The coloured patch in your half marks where the other one is.

| Event | Points |
|---|---|
| Prey stays free | +1 per second |
| Hunter stays on the prey | rises with closeness |
| Catch | +10 for the hunter, up to −5 for the prey |
| Gold | +5 |
| Mine | −5 |

The bar in the middle fills while the hunter is close. When it is full, the prey is caught.

## From 1991 to today

| When | What |
|---|---|
| 5 May 1991 | Work begins. An early source still carries the title "Ravers" ([source](archive/ravers-1991.txt)). |
| 1991 | **Original 2K** goes to the 2 KB competition of the German magazine 64'er. It is not selected, but a friendly letter comes back that asks for improvements. |
| 30 July 1991 | Work on **Run II** begins, the answer to that letter ([source](archive/run-ii-1992/run-ii-1.txt)). |
| 10 January 1992 | Second round of Run II, with gold, mines and soft scrolling ([source](archive/run-ii-1992/run-ii-2.txt)). It stays unfinished: school comes first. |
| 2026 | **New 2K** and **new extended** take up both the old idea and the plans for Run II. |

## Build

```sh
./build.sh
```

This writes the three programs to `build/` and stops when one is over its limit, or when the original differs from the program of 1991. It needs:

- Python 3
- [64tass](https://sourceforge.net/projects/tass64/), the assembler
- [ZX02](https://github.com/dmsc/zx02), which packs the new versions
- [SIDWave](https://www.npmjs.com/package/sidwave), which compiles the music

`ZX02` and `SIDWAVE` may name the commands when they are not on the path.

## Tests

The scripts in [`tests/`](tests) run in VICE through [C64 Bridge](https://github.com/chrisgleissner/c64bridge) (`c64_program run_js`). `prepare.py` gives them the addresses of a build.

| Script | What it checks |
|---|---|
| `rules.js` | points, catches, sprint, gold, mines, stages, winner and draw, in both new versions |
| `soak.js` | long random matches: the game never stops, and no serpent leaves its field |
| `play.js` | whole matches of simulated beginners, average and good players, to set the difficulty |

[`tools/record.py`](tools/record.py) records the video, frame by frame.

## Licence

On the Run is free software under the [GNU General Public License, version 3](LICENSE). Copyright (c) 1991-2026 Christian Gleissner.

The unpacker in [`shared/boot.asm`](shared/boot.asm) is part of ZX02 by DMSC and has the [MIT licence](shared/ZX02-LICENSE.txt).
