# On the Run

A Commodore 64 game of tag entered in **64'er magazine’s 2K competition in 1991** and improved in 2026. Two serpents share the field. The CHASER closes in while the RUNNER tries to stay clear.

[![New extended gameplay showcase](media/gameplay.gif)](media/gameplay.mp4)

[Video with sound](media/gameplay.mp4) · [Playable releases](https://github.com/chrisgleissner/on-the-run/releases) · [New extended source](new-extended/ontherun.asm)

## Three versions

| Version | PRG size | Game | Download |
|---|---:|---|---|
| [Original 2K](original-2k) | 2,048 bytes | Two players alternate roles between rounds across five stages. | [PRG](https://github.com/chrisgleissner/on-the-run/releases/latest/download/ontherun-original-2k.prg) |
| [New 2K](new-2k) | 2,042 bytes | One or two players, three layouts, one piece of gold at a time. | [PRG](https://github.com/chrisgleissner/on-the-run/releases/latest/download/ontherun-new-2k.prg) |
| [New extended](new-extended) | 16,183 bytes | Eight computer rivals of rising strength, or two players. Twenty arenas, gold, stars, growing tails, sprinting, a ghost that hunts the RUNNER, and a hall of fame saved to disk. | [PRG](https://github.com/chrisgleissner/on-the-run/releases/latest/download/ontherun-new-extended.prg) · [D64](https://github.com/chrisgleissner/on-the-run/releases/latest/download/ontherun-new-extended.d64) |

ZX02 compresses the New 2K file to fit 2,048 bytes. The 1991 original is uncompressed. The extended build also uses ZX02 and fits its 16,384-byte limit.

### Original 2K

| Title | Round in progress | Close approach |
|---|---|---|
| ![Original title screen](media/original-2k-1.png) | ![Original split-screen round](media/original-2k-2.png) | ![Original distance feedback](media/original-2k-3.png) |

Each stage gives both players a 30-second turn as CHASER. The RUNNER uses port 1 in the first round, then port 2. The CHASER uses the other port and can hold fire to double movement. The moving ball can block the CHASER. At displayed distance 0–1 the CHASER earns 100 points per update, at 2–14 it earns 15 minus the distance, and at 15–31 it earns one. Longer distances can deduct points. Distance also drives the SID tone and noise.

### New 2K

| Demo | Match | Result |
|---|---|---|
| ![New 2K title demo](media/new-2k-1.png) | ![New 2K split-screen match](media/new-2k-2.png) | ![New 2K result](media/new-2k-3.png) |

### New extended

| Title | Match | Result |
|---|---|---|
| ![New extended title and menu](media/new-extended-1.png) | ![New extended match with a rival](media/new-extended-2.png) | ![New extended result](media/new-extended-3.png) |

## Playing the new versions

In both versions head contact swaps the roles and gives the new RUNNER a 3.5-second lead. A match lasts 4 minutes 30 seconds of play. Player 1 uses port 2 and Player 2 uses port 1. In New extended a single player can use either port.

### New 2K

- Fire on port 2 starts a solo match, and fire on port 1 starts two-player play.
- The RUNNER earns one point per accumulated second, and either player earns five per gold.
- Each of the three layouts lasts 90 seconds and has two barriers with a passage between them.
- The result stays visible for at least 3.5 seconds, even with fire held.

### New extended

- The card on the title is the match against the computer: left for an easier rival, right for a harder one, fire starts. All eight are open. Down reaches two-player play, the hall of fame and three pages of help.
- The RUNNER earns one point per second, two near the CHASER and four very near. Gold pays the RUNNER 5 and the CHASER 2 and grows the tail, a star pays 10 and refills the breath for sprinting. Tails pay at the end of each level.
- A catch pays 15 points and costs the caught serpent 10. Bitten tail segments move points from the victim to the biter. The last level counts twice.
- From level 3 a ghost hunts the RUNNER through the walls. Its touch freezes either serpent for a second. Blue means it hunts, grey means it is harmless.
- RUN/STOP pauses. Fire then plays on, RUN/STOP again leaves the match.
- Points against weak and strong rivals are not comparable, so the hall of fame ranks a rating that includes the strength of the rival. The game saves the stars and the hall of fame on its disk.

[`new-extended/README.md`](new-extended/README.md) lists all rules, the rating formula and the memory map. Use the D64 image to keep results: the game saves to the disk it was loaded from.

### Sound

Both new versions hum louder as the heads come closer, and the pitch shows who is chasing. The hum fades through its pulse width while the SID's master volume stays fixed, which avoids a thump after a pickup.

## Build and tests

Run `./build.sh` with Python 3, 64tass and ZX02. The script writes the three PRGs and the disk image to `build/`, checks their byte limits and verifies the original against its checksum. Load a PRG and enter `RUN`. The workflow publishes them in its `on-the-run` artifact.

The JavaScript suites run in VICE through C64 Bridge. [`tools/bridge.mjs`](tools/bridge.mjs) finds the labels next to the PRG, starts a private emulator and prints the log and the paths of the screenshots:

```
node tools/bridge.mjs --both tests/flow.js
node tools/bridge.mjs --set SEED=1..6 --set 'FIRST=["clever","good"]' --set SECOND=3 tests/arena.js
node tools/bridge.mjs --both --disk '{"files":[]}' tests/career.js
```

`--both` runs PAL and NTSC, `--prg` selects another build, and `--set` passes a value to the script.

| Script | Coverage |
|---|---|
| [`rules.js`](tests/rules.js) | Scoring, contact, roles, walls, levels, ghost, bites and timing. `--set 'RULE_GROUP="core"'` runs one group. |
| [`flow.js`](tests/flow.js) | Pause, quit, demo and the end of a match in New extended. |
| [`front.js`](tests/front.js) | Title, menu, help, results, initials and the hall of fame. |
| [`career.js`](tests/career.js) | Saving and loading on a disk, a missing drive and a write-protected disk. |
| [`recover.js`](tests/recover.js) | Recovery of a save that stopped before its last step. |
| [`timing.js`](tests/timing.js) | Lost frames and the slowest tick per level. `--set ARENA=0..19` runs all arenas. |
| [`flicker.js`](tests/flicker.js) | The colours behind the title: every line of every frame, and the start of the timer that places them. |
| [`arena.js`](tests/arena.js) | Matches played through the joystick ports by simulated players of different plans and skills. It chooses a rival and writes nothing else to the game's memory, except with `PART` or `TUNE`. [`arena-report.py`](tools/arena-report.py) summarises the results. |
| [`soak.js`](tests/soak.js) | Repeated matches with randomized steering and checks for progress and field bounds. |
| [`play.js`](tests/play.js) | Full matches with simulated players. New 2K also measures intervals between TAGs in computer-only matches. |
| [`difficulty.js`](tests/difficulty.js) | The differences between the rivals of New extended. |
| [`sid.js`](tests/sid.js) | Stable SID master volume and hum gates through effects, with smooth distance fades in both new versions. |
| [`sound.py`](tests/sound.py) | PAL WAV checks for distance levels, gold and TAG peak margins, and the coin-ending thump on either SID model. |

The showcase and the WAV files come from [`tools/record.py`](tools/record.py).

## Licence

[GPL v3](LICENSE), © 1991–2026 Christian Gleissner. The ZX02 unpacker is [MIT-licensed](shared/ZX02-LICENSE.txt).
