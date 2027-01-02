# On the Run

A Commodore 64 game of tag entered in **64'er magazine’s 2K competition in 1991** and improved in 2026. Two serpents share the field. The CHASER closes in while the RUNNER tries to stay clear.

[![New extended in play](media/new-extended.gif)](media/new-extended.mp4)

Videos with sound: [Original 2K](media/original-2k.mp4), [New 2K](media/new-2k.mp4), [New extended](media/new-extended.mp4). The border of the original flashes quickly. · [Playable releases](https://github.com/chrisgleissner/on-the-run/releases) · [New extended source](new-extended/ontherun.asm)

## Three versions

| Version | PRG size | Game | Download |
|---|---:|---|---|
| [Original 2K](original-2k) | 2,048 bytes | Two players alternate roles between rounds across five stages. | [PRG](https://github.com/chrisgleissner/on-the-run/releases/latest/download/ontherun-original-2k.prg) |
| [New 2K](new-2k) | 2,042 bytes | One or two players, three layouts, one piece of gold at a time. | [PRG](https://github.com/chrisgleissner/on-the-run/releases/latest/download/ontherun-new-2k.prg) |
| [New extended](new-extended) | 31,021 bytes | A climb through ever harder rounds against eight computer rivals, or ten rounds for two players. Forty arenas, gold, stars, growing tails, sprinting, a ghost that hunts the RUNNER, eight songs, and two halls of fame saved to disk. | [PRG](https://github.com/chrisgleissner/on-the-run/releases/latest/download/ontherun-new-extended.prg) · [D64](https://github.com/chrisgleissner/on-the-run/releases/latest/download/ontherun-new-extended.d64) |

ZX02 compresses the New 2K file to fit 2,048 bytes. The 1991 original is uncompressed. The extended build uses ZX02 twice. The whole program is packed, and inside it the songs, the arenas, the title picture and the code of the title are packed again and unpacked when they are needed. It runs on a C64 with 64 KiB and needs no memory expansion.

### Original 2K

[![Original 2K in play](media/original-2k.gif)](media/original-2k.mp4)

| Title | Round in progress | Close approach |
|---|---|---|
| ![Original title screen](media/original-2k-1.png) | ![Original split-screen round](media/original-2k-2.png) | ![Original distance feedback](media/original-2k-3.png) |

Each stage gives both players a 30-second turn as CHASER. The RUNNER uses port 1 in the first round, then port 2. The CHASER uses the other port and can hold fire to double movement. The moving ball can block the CHASER. At displayed distance 0–1 the CHASER earns 100 points per update, at 2–14 it earns 15 minus the distance, and at 15–31 it earns one. Longer distances can deduct points. Distance also drives the SID tone and noise.

### New 2K

[![New 2K in play](media/new-2k.gif)](media/new-2k.mp4)

| Demo | Match | Result |
|---|---|---|
| ![New 2K title demo](media/new-2k-1.png) | ![New 2K split-screen match](media/new-2k-2.png) | ![New 2K result](media/new-2k-3.png) |

### New extended

| Title | Match | Result |
|---|---|---|
| ![New extended title and menu](media/new-extended-1.png) | ![New extended match with a rival](media/new-extended-2.png) | ![New extended result](media/new-extended-3.png) |

| In numbers | |
|---|---|
| Arenas | 40, in 14 styles of wall and floor |
| Rivals | 8, two rounds each, the strongest from round 15 on |
| Turn | 30 to 12 seconds to catch the rival, 10 to 16 seconds to escape it |
| Points | 100 × round for a turn, 50 for a star, 10 for gold |
| Game | 3 lives against the computer, 10 rounds for two players |
| Hall of fame | 8 places for one player and 8 for two, saved to disk |
| Music | 8 songs, about 17 minutes before the first repeats |
| Sound effects | on the lead voice, or on a second SID of their own |
| Size | 31,021 bytes packed, for 64 KiB of memory without expansion |
| Video standards | PAL and NTSC, both at 50 game steps per second |

All forty arenas, in the order of the rounds:

![The forty arenas](media/new-extended-arenas.png)

| Rival | Rounds | Habit |
|---|---|---|
| WORMY | 1–2 | Slow and sleepy |
| MAGPIE | 3–4 | Hoards gold |
| NIBBLER | 5–6 | Eats tails |
| SLINKY | 7–8 | Hard to catch |
| VIPER | 9–10 | Never lets go |
| JINX | 11–12 | Cuts you off |
| COBRA | 13–14 | Breathless speed |
| HYDRA | from 15 | Master of all |

How far does one get? The simulator below played 160 games from round 1, half of them on PAL and half on NTSC:

| Simulated player | Median last round | Best round | Mean score | Mean length |
|---|---:|---:|---:|---:|
| Beginner | 3 | 5 | 680 | 1:58 |
| Average | 6 | 9 | 3,140 | 3:22 |
| Good | 8 | 13 | 6,700 | 4:43 |
| Expert | 13 | 16 | 14,340 | 6:29 |

## Playing the new versions

In both versions the CHASER must touch the RUNNER's head. Player 1 uses port 2 and Player 2 uses port 1. In New extended a single player can use either port.

### New 2K

- Fire on port 2 starts a solo match, and fire on port 1 starts two-player play.
- Head contact swaps the roles and gives the new RUNNER a 3.5-second lead. A match lasts 4 minutes 30 seconds of play.
- The RUNNER earns one point per accumulated second, and either player earns five per gold.
- Each of the three layouts lasts 90 seconds and has two barriers with a passage between them.
- The result stays visible for at least 3.5 seconds, even with fire held.

### New extended

- Every round is a new arena with two turns. First Player 1 hunts, then the roles swap. The CHASER must make the catch before the clock runs out, and the RUNNER must last that long.
- Whoever wins a turn gets 100 points times the round. Gold pays 10 and lets the tail grow, a star pays 50 and refills the breath for sprinting.
- Against the computer every lost turn costs one of three lives, and the game goes on until none is left. Two players play ten rounds, and the higher score wins.
- The rounds get harder: stronger rivals, less time to catch them, more time to survive, and from round 5 a ghost that hunts the RUNNER through the walls. Its touch freezes either serpent for a second. Blue means it hunts, grey means it is harmless.
- The card on the title starts the game against the computer. Left and right choose the first rival, and a stronger one starts at a later round. Down reaches two-player play, the hall of fame and three pages of help.
- The screen before a round names the round, its arena and the rival. It stays for five seconds, and fire skips it.
- M turns the music on and off at any time, except while a name is typed. The title menu has the same switch.
- RUN/STOP pauses. Fire then plays on, RUN/STOP again leaves the match.

[`new-extended/README.md`](new-extended/README.md) lists all rules and the memory map. Use the D64 image to keep results: the game saves to the disk it was loaded from.

### Sound

New extended has eight songs of about two minutes each: one for the title, one for the scores and six that alternate between the rounds. Each song has its own tune. The playground taunt belongs to the title song and to the jingle of a catch. What the songs share is their set of instruments and the chase: in every one a second voice imitates the lead.

| Song | Where | Key and tempo |
|---|---|---|
| On the Run | Title | E minor, 150 BPM |
| Catch Me If You Can | Rounds | A minor, 125 BPM |
| Street Party | Rounds | G major, 150 BPM |
| Hide and Seek | Rounds | C minor, 143 BPM, three steps to a beat |
| Rooftops | Rounds | E minor, 125 BPM |
| Seven Steps | Rounds | D Phrygian, 107 BPM |
| Last Breath | Rounds | B minor, 150 BPM |
| Home Before Dark | Scores | C major, 94 BPM |

The scores are [SIDSource](new-extended/music) files in YAML. The build converts them for the player of the game, so they are the only source of the music. Effects take the voice of the lead for a moment and use the key of the song, while bass, drums and chords play on. With a second SID at another address the game gives the effects a chip of their own. It finds the second chip at the start and plays on one SID when there is none.

Every round opens with an intro of two to three seconds, in the key and tempo of its song. Every turn ends with a jingle in the same key: one for a catch by player 1, one for a catch by player 2, one for a runner who got away and one for a rival who got away.

With the music off, New extended still plays the intros and jingles. Otherwise it hums like New 2K: louder as the heads come closer, and the pitch shows who is chasing. The hum fades through its pulse width while the SID's master volume stays fixed, which avoids a thump after a pickup.

## Build and tests

Run `./build.sh` with Python 3, PyYAML, 64tass and ZX02. The script writes the three PRGs and the disk image to `build/`, checks their byte limits and verifies the original against its checksum. Load a PRG and enter `RUN`. The workflow publishes them in its `on-the-run` artifact.

The JavaScript suites run in VICE through C64 Bridge. [`tools/bridge.mjs`](tools/bridge.mjs) finds the labels next to the PRG, starts a private emulator and prints the log and the paths of the screenshots:

```
node tools/bridge.mjs --both tests/flow.js
node tools/bridge.mjs --both --disk '{"files":[]}' tests/career.js
```

`--both` runs PAL and NTSC, `--prg` selects another build, and `--set` passes a value to the script.

| Script | Coverage |
|---|---|
| [`rules.js`](tests/rules.js) | Scoring, contact, roles, walls, arenas, ghost, bites and timing. `--set 'RULE_GROUP="core"'` runs one group, which New extended needs because of the time limit of a run. |
| [`flow.js`](tests/flow.js) | Pause, quit, demo and the end of a match in New extended. |
| [`front.js`](tests/front.js) | Title, menu, help, results, initials and the hall of fame. |
| [`career.js`](tests/career.js) | Saving and loading on a disk, a missing drive and a write-protected disk. |
| [`recover.js`](tests/recover.js) | Recovery of a save that stopped before its last step. |
| [`timing.js`](tests/timing.js) | Lost frames and the slowest tick per level. `--set ARENA=0..39` runs all arenas. |
| [`strength.py`](tests/strength.py) | The strength of two rivals against a simulated good player on the 6502 simulator. It fails when a change makes them weaker or stronger. |
| [`flicker.js`](tests/flicker.js) | The colours behind the title: every line of every frame, and the start of the timer that places them. |
| [`soak.js`](tests/soak.js) | Repeated matches with randomized steering and checks for progress and field bounds. |
| [`play.js`](tests/play.js) | Full matches with simulated players. New 2K also measures intervals between TAGs in computer-only matches. |
| [`songs.js`](tests/songs.js) | Every song unpacks to its place, plays and leaves the instruments alone. |
| [`jingles.js`](tests/jingles.js) | The intros and jingles start at once, use three voices on a steady grid and end cleanly, and the song starts or returns on the beat. Also with fire, a pause, the music off and a demonstration. |
| [`sid.js`](tests/sid.js) | Stable SID master volume and hum gates through effects, with smooth distance fades in both new versions. |
| [`sound.py`](tests/sound.py) | PAL WAV checks for distance levels, gold and TAG peak margins, and the coin-ending thump on either SID model. |

[`tests/sim`](tests/sim) runs the packed game on a small 6502 simulator, several hundred matches in minutes. `play.c` plays New extended with simulated people from beginner to expert and prints every turn; the clock and pace tables in [`rounds.asm`](new-extended/rounds.asm) come from its results. `trails.c` compares the field with the trails at every tick. `pace.c` counts the lost frames of two computers in every arena, and `rates.py` prints how often a simulated person wins against each rival:

```
gcc -O3 -o build/play tests/sim/play.c -lm
build/play build/ontherun-new-extended.prg build/ontherun-new-extended.sym 0 average 1 2 3
```

The videos of the new versions and the WAV files come from [`tools/record.py`](tools/record.py), with the computer playing both sides. [`tools/record_original.py`](tools/record_original.py) films the original, which has no computer player: a script moves both joysticks.

## Licence

[GPL v3](LICENSE), © 1991–2026 Christian Gleissner. The ZX02 unpacker is [MIT-licensed](shared/ZX02-LICENSE.txt).
