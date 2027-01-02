# On the Run

*On the Run* is a game of tag for the Commodore 64. Two serpents share a field: one hunts, the other runs.

I began it on 5 May 1991 and entered it in the 2K competition of the German magazine 64'er, where a whole program had to fit into 2,048 bytes. This repository preserves my game byte for byte. It also holds two new versions from 2026, which I made with modern tools for the same computer: one that keeps to the 2 KB limit, and a larger one with forty arenas, eight computer rivals and music.

[![New extended in play](media/new-extended.gif)](media/new-extended.mp4)

**Play it now:** download [New extended](https://github.com/chrisgleissner/on-the-run/releases/latest/download/ontherun-new-extended.d64), put a joystick in port 2, load the game on a C64 or in an emulator and enter `RUN`.

Videos with sound: [Original 2K](media/original-2k.mp4) (its border flashes quickly), [New 2K](media/new-2k.mp4), [New extended](media/new-extended.mp4).

## Three versions

| Version | PRG size | Game | Download |
|---|---:|---|---|
| [Original 2K](original-2k), 1991 | 2,048 bytes | Two players take turns as hunter and hunted across five stages. | [PRG](https://github.com/chrisgleissner/on-the-run/releases/latest/download/ontherun-original-2k.prg) |
| [New 2K](new-2k), 2026 | 2,042 bytes | One or two players, three layouts with walls, and gold to collect. | [PRG](https://github.com/chrisgleissner/on-the-run/releases/latest/download/ontherun-new-2k.prg) |
| [New extended](new-extended), 2026 | 31,075 bytes | A climb against eight computer rivals, or ten rounds for two players. Forty arenas, sprints, growing tails, a ghost, eight songs and two halls of fame saved to disk. | [PRG](https://github.com/chrisgleissner/on-the-run/releases/latest/download/ontherun-new-extended.prg) · [D64](https://github.com/chrisgleissner/on-the-run/releases/latest/download/ontherun-new-extended.d64) |

All three run on a plain C64. None needs a memory expansion.

## History

### What this game means to me

I got my C64 for Christmas 1986. It was mainly a present for my older brother, who needed it for maths, but it soon drew me in as well. It is an early C64C, still with the long board and removable chips, and it still works.

*On the Run* was not my first game, but it was my first major one, and the first of those I tried to get published. I was in high school. The 2K competition attracted me because it was true to the spirit of the C64: doing a lot with very little. Getting as much as I could out of very little code really appealed to me.

At the time I enjoyed games like *Turrican II* and *Katakis*, and playing with friends, with two joysticks. The idea came from the playground, and from wanting to make a game for more than one player. A computer opponent, at least a good one, seemed too hard for 2,048 bytes. I called myself Greez, because I thought the name sounded good.

I coded everything on the C64 itself. By then I also had a 1541-II floppy drive, another Christmas present, from 1988 or 1989, and a 12-inch monochrome monitor, a Philips BM7502. That screen meant a lot to me. I loved how crisp the image was, and its afterglow took away the flicker, to which I am very sensitive. To my eyes even the best LED screens I have used do not match it. With the computer, the drive and the monitor together I had the best development setup I could wish for. I have kept all three.

Apart from the assembler I had next to no tools. I drew the sprites on squared maths paper. To get under the limit, I printed the whole game on continuous paper on my 9-pin dot matrix printer, crossed out opcodes with a pen, wrote in others and typed them back into the C64. It took a long time and many printouts. The moment it finally fit was a wonderful feeling. The sound stayed very limited, and I wish I had had more time for it.

For me the C64 was always about the edge of what is possible, never about looking back, and I really wanted multiplexed sprites. The effect fascinated me, and I learned a lot about the machine and about assembly language. But it came with a split screen, and that makes the field so low that it is often very hard to avoid the opponent. For the gameplay, a single screen may have been better.

The reviewers had suggestions for the gameplay and the sound. I started a second version, with gold to collect and mines, and then dropped it. Later I moved to the 8086 and self-published a small Tetris clone for the DOS command line, and I went on to study computer science at university. It was *On the Run* that had sparked my joy in development.

I still feel that excitement, now with modern tools and AI. In the versions of 2026 it was important to me that the original idea lives on, one serpent hunting the other. New 2K still has the split screen. New extended has a single one, with eight computer rivals, eight songs, and the gold.

### The magazine

64'er was a German monthly devoted to the C64. Markt & Technik published it in Haar, on the edge of Munich, from April 1984, and the last issue with editorial content appeared in November 1996. Much of it was made to be used at the keyboard:

- It printed complete programs as listings for readers to type in. Its own tools, Checksummer and MSE, used checksums to catch typing errors.
- Many of these programs came from readers, who competed for prizes. The listing of the month earned 2,000 marks, later 3,000. Chris Hülsbeck and Manfred Trenz, later known for *Turrican*, took part early in their careers.
- Courses taught assembler and explained the memory of the C64 in detail.

### The 2K competition

64'er announced the competition as new in October 1990. A program could be a game, a tool or anything else, in any language, as long as it was no longer than 2 KB and started with `RUN`. That also kept the listings short enough to type in.

| | |
|---|---|
| Announced | Issue 10/1990 |
| First winners printed | Issue 1/1991: *Crash Ball*, *Vier gewinnt* (Connect Four) and *Cross-Reference* |
| Prizes at the start | 400, 300, 200 and 100 marks, for up to four programs a month |
| Followed by | A 5 KB competition, from early 1993 |
| End | I found no announcement. The last 2K program I found is in issue 5/1994. |

Sources: the [scanned issues at the Internet Archive](https://archive.org/details/64er_1990_10), the [C64-Wiki](https://www.c64-wiki.com/wiki/64'er) and the [German Wikipedia](https://de.wikipedia.org/wiki/64%E2%80%99er).

### Then and now

The assembler I used was Professional-ASS 1.6, an editor and assembler in one program. Oliver Stiller wrote it in 1988 and Digital Marketing published it. The disk magazine Magic Disk 64 [reviewed it in German](https://magicdisk.untergrund.net/md/MD8912/MD8912-GAME-TEST-ANWENDERPROGRAMME.html), and it has an entry in the [Commodore Languages List](https://telarity.com/~dan/cbm/languages.html). My work disks still hold the assembler next to the source of the game. They also hold the unfinished second version. The comments in its source date the work on it to 30 July 1991 and 10 January 1992.

The [folder of the original](original-2k) holds the program I submitted and that source, German comments included. A second version of the source, with English names, is for [64tass](https://sourceforge.net/projects/tass64/) ([manual](https://tass64.sourceforge.net/)), an assembler that runs on today's computers. It still produces the same 2,048 bytes, and every build checks this. The two new versions are written for 64tass as well.

For the new versions I also use a modern packer, [ZX02](https://github.com/dmsc/zx02), which makes room for more game in the same space. Scripts play them in an emulator and check every video frame. A simulator plays hundreds of matches to measure how strong each rival is. The C64 itself needs no upgrade to run them.

## The games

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
| Points | 100 × round for a turn, 50 × round for a star, 10 × round for gold |
| Game | 3 lives against the computer, 10 rounds for two players |
| Hall of fame | 8 places for one player and 8 for two, saved to disk |
| Music | 8 songs, about 17 minutes before the first repeats |
| Sound effects | on the lead voice, or on a second SID of their own |
| Size | 31,075 bytes packed, for 64 KiB of memory without expansion |
| Video standards | PAL and NTSC, both at 50 game steps per second |

All forty arenas in the order of play. The first game starts at the first one, and every further game against the computer goes on where the last one stopped. Each calls for its own play: long walls to circle, a river with few bridges, rooms with two doors, or open ground where only breath counts.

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

The rivals get stronger step by step. In simulated matches an average player wins about 85 of 100 turns against WORMY, 45 against VIPER and 20 against HYDRA.

How far does one get? The simulator described below played 160 games from round 1, starting in all forty arenas, half of them on PAL and half on NTSC:

| Simulated player | Median last round | Best round | Mean score | Mean length |
|---|---:|---:|---:|---:|
| Beginner | 3 | 6 | 920 | 2:09 |
| Average | 6.5 | 10 | 3,860 | 3:24 |
| Good | 9 | 14 | 9,620 | 5:00 |
| Expert | 13 | 16 | 20,310 | 6:49 |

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
- Whoever wins a turn gets 100 points times the round. Gold pays 10 times the round and lets the tail grow, a star pays 50 times the round and refills the breath for sprinting.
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

ZX02 compresses the New 2K file to fit 2,048 bytes. The 1991 original is uncompressed. The extended build uses ZX02 twice. The whole program is packed, and inside it the songs, the arenas, the title picture and the code of the title are packed again and unpacked when they are needed. It runs on a C64 with 64 KiB and needs no memory expansion.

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

[`tests/sim`](tests/sim) runs the packed game on a small 6502 simulator, several hundred matches in minutes. `play.c` plays New extended with simulated people from beginner to expert and prints every turn; the clock and pace tables in [`rounds.asm`](new-extended/rounds.asm) come from its results. `trails.c` compares the field with the trails at every tick. `pace.c` counts the lost frames of two computers in every arena, and `rates.py` prints how often a simulated person wins against each rival, and `arenas.py` how the arenas differ when everything else is equal:

```
gcc -O3 -o build/play tests/sim/play.c -lm
build/play build/ontherun-new-extended.prg build/ontherun-new-extended.sym 0 average 1 2 3
```

The videos of the new versions and the WAV files come from [`tools/record.py`](tools/record.py), with the computer playing both sides. [`tools/record_original.py`](tools/record_original.py) films the original, which has no computer player: a script moves both joysticks.

## Licence

[GPL v3](LICENSE), © 1991–2026 Christian Gleissner. The ZX02 unpacker is [MIT-licensed](shared/ZX02-LICENSE.txt).
