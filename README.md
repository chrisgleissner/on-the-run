# On the Run

A Commodore 64 game of tag entered in **64'er magazine’s 2K competition in 1991** and improved in 2026. Two serpents share the field. The CHASER closes in while the RUNNER tries to stay clear.

[![New extended gameplay showcase](media/gameplay.gif)](media/gameplay.mp4)

[Video with sound](media/gameplay.mp4) · [Playable releases](https://github.com/chrisgleissner/on-the-run/releases) · [New extended source](new-extended/ontherun.asm)

## Three versions

| Version | PRG size | Game | Download |
|---|---:|---|---|
| [Original 2K](original-2k) | 2,048 bytes | Two players alternate roles between rounds across five stages. | [PRG](https://github.com/chrisgleissner/on-the-run/releases/latest/download/ontherun-original-2k.prg) |
| [New 2K](new-2k) | 2,042 bytes | One or two players, three layouts, one piece of gold at a time. | [PRG](https://github.com/chrisgleissner/on-the-run/releases/latest/download/ontherun-new-2k.prg) |
| [New extended](new-extended) | 6,303 bytes | Three computer difficulties or two players. Five layouts, two pieces of gold at a time, growing tails and sprinting. | [PRG](https://github.com/chrisgleissner/on-the-run/releases/latest/download/ontherun-new-extended.prg) |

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
| ![New extended title and menu](media/new-extended-1.png) | ![New extended match with the cyan ghost](media/new-extended-2.png) | ![New extended result](media/new-extended-3.png) |

## Playing the new versions

- Player 1 uses port 2 and Player 2 uses port 1. In New 2K, fire on port 2 starts a solo match and fire on port 1 starts two-player play. In New extended, up/down selects the mode and fire starts.
- Matches last 4 minutes 30 seconds. The clock counts down each level, 90 seconds in New 2K and 54 seconds in New extended. The result stays visible for at least 3.5 seconds, even with fire held.
- Head contact triggers a TAG, swaps roles and gives the new RUNNER a 3.5-second lead. A TAG itself earns no points. The RUNNER earns one point per accumulated second, and either player earns five per gold.
- New extended’s computer reacts faster at higher difficulties. Medium and hard pursue without deliberate pauses, favour head pursuits and intercepts, and sprint and evade sooner. Easy still leaves occasional openings.
- New 2K has two barriers per layout, with a passage between them and a route around either end. New extended adds more obstacles as the match advances.
- New extended adds four tail segments per gold. The CHASER can take segments from the RUNNER’s tail for one point each, capped at eight per bite. Hold fire to sprint. Longer tails tire sooner. The RUNNER can cross the CHASER’s tail freely. Only the CHASER can bite.
- From level 3 in New extended, a cyan ghost flies through walls in a figure eight. It speeds up each level and pauses during head starts. On contact, either serpent freezes for one second and loses up to three of its six sprint bars. It can move and recover sprint energy again when the freeze ends.
- Both new versions are silent while the heads are far apart. As the chaser closes in, a low hum of two slightly detuned voices fades in and grows. Its pitch shows which player is chasing. Gold and TAG have their own short notes. The hum fades smoothly through pulse width while the SID’s master volume stays fixed, avoiding a thump after a pickup.

## Build and tests

Run `./build.sh` with Python 3, 64tass and ZX02. The script writes the three PRGs to `build/`, checks their byte limits and verifies the original against its checksum. Load a PRG and enter `RUN`. The workflow publishes the programs in its `on-the-run` artifact.

The JavaScript suites use C64 Bridge with VICE. [`tests/prepare.py`](tests/prepare.py) supplies each build’s labels. Run the suites on both PAL and NTSC.

| Script | Coverage |
|---|---|
| [`rules.js`](tests/rules.js) | Scoring, contact, roles, walls, levels, the hum's loudness by distance and results. Also covers ghost contact, sprinting, tail bites and raster timing in New extended. |
| [`soak.js`](tests/soak.js) | Repeated matches with randomized steering and checks for progress and field bounds. |
| [`play.js`](tests/play.js) | Full matches with simulated players. New 2K also measures intervals between TAGs in computer-only matches. |
| [`sound.py`](tests/sound.py) | PAL WAV checks for distance levels, gold and TAG peak margins, and the coin-ending thump on either SID model. |
| [`sid.js`](tests/sid.js) | Stable SID master volume and hum gates through effects, with smooth distance fades in both new versions. |
| [`difficulty.js`](tests/difficulty.js) | Extended computer pursuit, earlier sprinting and difficulty-specific pauses. |

The screenshots and showcase use [`tools/record.py`](tools/record.py).

Prepare a JavaScript check with `python3 tests/prepare.py build/ontherun-new-extended.lbl tests/sid.js build/check.js`, then run it with C64 Bridge's `c64_program run_js`, using the matching PRG as `path` and `build/check.js` as `code`. Repeat with the New 2K labels and PRG for shared sound checks. The extended rules can run separately by prefixing the prepared script with `const RULE_GROUP = "core";` (or `"layouts"`, `"timing"`, `"computer"`, `"ghost"`) to stay within the bridge's request timeout. For a separate 6581 coin capture, use `tools/record.py --sid-model 0 --scene gold` and check the WAV with `python3 tests/sound.py --coin-ending <file.wav>`.

## Licence

[GPL v3](LICENSE), © 1991–2026 Christian Gleissner. The ZX02 unpacker is [MIT-licensed](shared/ZX02-LICENSE.txt).
