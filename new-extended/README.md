# New extended (2026)

A game of tag for one or two players in at most 16,384 bytes. One serpent runs, the other chases, and
a touch swaps the roles. A single player climbs a ladder of eight rivals. The game saves the ladder and
the hall of fame on the disk it was loaded from.

## Rules

- A match has five levels of 54 seconds. Points on the last level count twice.
- The RUNNER earns one point per second. While a free CHASER is near, the RUNNER earns two points per
  second, and four when the CHASER is very near. `X2` or `X4` appears beside the sprint bar.
- When the CHASER touches the RUNNER's head, the match stops for a good second, large letters announce who is
  "it", and the roles swap. The new RUNNER gets a lead of 3.5 seconds.
- Fire sprints. A long tail makes breath run out sooner.
- A star appears twice per level for nine seconds. It also refills the sprint bar.
- From level 3 a ghost hunts the RUNNER, straight through the walls but slower than a walking serpent. Its
  touch freezes either serpent for one second and costs half a full breath. Then it rests for four seconds.
  It is dark while it rests and flashes when it is close to the RUNNER.

| Event | Gain | Loss of the other |
|---|---|---|
| Running for a second | 1, near the CHASER 2 or 4 | |
| Biting off tail segments | 1 per two segments | 1 per two segments |
| Tail at the end of a level | 1 per two segments beyond the starting length, rounded up | |
| Gold, which adds four segments | 5 as RUNNER, 2 as CHASER | |
| Star | 10 | |
| Catching the RUNNER | 15 | 10 |

A score never falls below zero. The result screen splits the points into running, gold (with star and
tails), hunting (catches and bites) and losses.

- After a defeat, the result screen gives one tip about the kind of points where the player fell furthest
  behind the rival.
- RUN/STOP pauses, and Q then leaves the match.

## Rating and stars

Points against a weak and a strong rival are not comparable, so the hall of fame ranks a rating:

- Ahead: `strength of the rival + 2 × (own points − rival's points)`, at most 800 more
- Behind: `strength of the rival × 2 × own points / (own points + rival's points)`

A draw gives the rival's own strength, from 600 for WORMY to 2000 for HYDRA. Every point ahead counts
twice, so playing for more points pays more than only avoiding the rival. A match without any own points
is worth next to nothing. A narrow defeat by a strong rival can therefore rate higher than the best win
against WORMY.

The first win against a rival opens the next one. A win earns one star, half as many points again as the
rival earns two, and twice as many earns three.

## Saving

After a match that changed the ladder or the hall of fame, the game writes the sequential file
`OTR SCORES` (94 bytes) to the drive it was loaded from. The file has a version mark and a checksum. The
game ignores a damaged file. It writes the new file under the name `OTR NEW` first and renames it, so a
failed save keeps the old file. If a save stops just before the renaming, the next start completes it. Disk access stops after five seconds without progress. Without a
drive, results last until the computer is switched off. A program that an emulator starts directly,
without a drive number, uses drive 8 if one answers.

## Memory

| Range | Use |
|---|---|
| `$0200–$0258`, `$02a7–$02ff` | Working variables |
| `$0340–$039d` | Ladder and hall of fame |
| `$0400` | Text screen with the two status rows |
| `$0800–$0bff`, `$1000–$1fff`, `$6100–$7fff`, `$8a00–$9fff`, `$c800–$caff`, `$e000–$feff` | Counts of overlapping trail stamps during a match |
| `$0c00` | Text screen for the level banner |
| `$2000–$37ff`, `$4000–$5fff` | Resident program, sprites and the packed title picture |
| `$3800–$3bff` | Character set |
| `$3c00–$3fff`, `$c000–$c7ff` | Map, trail and route tables |
| `$6100–$7fff` outside a match | Front end: title, menu, results, hall of fame, saving and music |
| `$8000–$89ff` | Field colours and sprites |
| `$a000–$bfff` | Field or title bitmap |
| `$cb00–$dfff` | Packed front end, partly below the I/O registers |

The front end is unpacked again whenever a match ends, because a match overwrites its memory.

## Files

| File | What it is |
|---|---|
| `ontherun.asm` | the memory layout and the order of all parts |
| `main.asm`, `clock.asm`, `scoring.asm` | frame loop, match, points |
| `movement.asm`, `serpents.asm`, `contact.asm`, `catch.asm`, `gold.asm`, `ghost.asm` | rules on the field |
| `computer.asm`, `strategy.asm`, `rivals.asm` | routes and goals of the computer, and what sets the rivals apart |
| `walls.asm`, `layouts.asm`, `textures.asm`, `banner.asm` | levels |
| `video.asm`, `screen.asm` | raster split, sprites, status rows |
| `variables.asm`, `zeropage.asm`, `constants.asm` | working memory and shared values |
| `front/scene.asm` | the living title: glow, rippling water, tongues and eyelids |
| `unpack.asm`, `front/` | everything outside a match |
| `sound.asm`, `../shared/pad.asm`, `music.asm` | proximity hum, effects, tune |
| `music.sidwave.yaml` | the tune as a SIDWave score, the model for `music.asm` |
| `art/` | Python scripts that draw the font, the title picture, the layouts and the wall patterns |

`art/layouts.py` and `art/textures.py` print `layouts.asm` and `textures.asm`. The build runs the other
two scripts itself.
