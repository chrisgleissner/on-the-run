# New extended (2026)

A game of tag in at most 24,576 bytes. One serpent hunts, the other runs, and after every turn they swap.
One player climbs through ever harder rounds against eight rivals, two players play ten rounds against each
other. The game saves the best scores of both on the disk it was loaded from.

## Rules

- Every round is a new arena and has two turns. Player 1 hunts first, then the roles swap.
- The CHASER wins the turn by touching the RUNNER's head before the clock runs out. Otherwise the RUNNER wins it.
- Against the computer a lost turn costs one of three lives. The game ends when none is left.
- Two players play ten rounds. The higher score wins. The last round pays most, so the match stays open.

| Event | Points |
|---|---|
| Winning a turn | 100 times the round |
| Star | 50 |
| Gold | 10 |

- Fire sprints. A long tail makes breath run out sooner. Walking brings it back.
- Gold adds four segments to the tail. A CHASER that bites a tail cuts it off, and every segment gives breath.
- A caught serpent loses its body and starts the next turn short.
- A star appears once per turn for nine seconds. It also refills the breath.
- From round 5 a ghost hunts the RUNNER, straight through the walls but slower than a walking serpent. Its
  touch freezes either serpent for one second and costs half a full breath. Then it rests for four seconds.
  It is blue while it hunts and grey while it rests. A grey ghost is harmless.
- The crown stands beside the score of the leading player, or of a single player who has passed the best score.

RUN/STOP pauses a match. Fire then plays on, and RUN/STOP again returns to the menu.

## The climb

Two rounds belong to each rival, from WORMY in rounds 1 and 2 to HYDRA from round 15 on. The card on the title
screen starts the game: left and right choose the first rival, and a stronger one starts at a later round.
Three things change with every round: the CHASER's clock falls from 30 to 12 seconds for the person, the time to
survive rises from 10 to 16 seconds, and the rival moves in more and more of the ticks. The tables stand in
`rounds.asm`. They were tuned with simulated people, who reach these rounds with three lives:

| Player | Median round | Mean score |
|---|---|---|
| Beginner | 3 | 700 |
| Average | 6 | 2,700 |
| Good | 8 | 6,700 |
| Expert | 13 | 14,600 |

There are forty arenas in fourteen styles of wall and floor. One player always starts at the first, two players
at a random one.

## Saving

Initials for the hall of fame can be typed on the keyboard (RETURN confirms, DEL goes back) or chosen with the
joystick. After a match that changed the first rival or the hall of fame, the game writes the sequential file
`OTR SCORES` (102 bytes) to the drive it was loaded from. The file has a version mark and a checksum. The
game ignores a damaged file and the file of the version before. It writes the new file under the name `OTR NEW` first and renames it, so a
failed save keeps the old file. If a save stops just before the renaming, the next start completes it. Disk access stops after five seconds without progress. Without a
drive, results last until the computer is switched off. A program that an emulator starts directly,
without a drive number, uses drive 8 if one answers.

## Memory

| Range | Use |
|---|---|
| `$0200–$0258`, `$02a7–$02ff`, `$0800–$0bff` | Working variables |
| `$0340–$03a6` | Hall of fame |
| `$0400` | Text screen with the two status rows |
| `$0c00` | Text screen for the round banner |
| `$1000–$1fff` | Title and menu |
| `$2000–$37ff`, `$4000–$7fff` | Program, sprites, arenas and the packed title picture |
| `$3800–$3bff` | Character set |
| `$3c00–$3fff`, `$c000–$c7ff` | Map, trail and route tables |
| `$8000–$89ff` | Field colours and sprites |
| `$8a00–$9fff`, `$e000–$feff` | Counts of overlapping trail stamps, one byte per pixel |
| `$a000–$bfff` | Field or title bitmap |

## Files

| File | What it is |
|---|---|
| `ontherun.asm` | the memory layout and the order of all parts |
| `main.asm`, `rounds.asm`, `clock.asm`, `scoring.asm` | frame loop, rounds, turns, lives, points |
| `movement.asm`, `serpents.asm`, `contact.asm`, `catch.asm`, `gold.asm`, `ghost.asm` | rules on the field |
| `computer.asm`, `strategy.asm`, `rivals.asm` | routes and goals of the computer, and what sets the rivals apart |
| `walls.asm`, `banner.asm` | wall map and the announcement of a round |
| `layouts.asm`, `themes.asm`, `paint.asm` | the forty arenas, the fourteen styles and their painting |
| `video.asm`, `screen.asm` | raster split, sprites, status rows |
| `variables.asm`, `zeropage.asm`, `constants.asm` | working memory and shared values |
| `front/scene.asm` | the living title: glow, rippling water, tongues and eyelids. A timer locked to the raster beam times the colour changes |
| `tables.asm` | the first hall of fame |
| `unpack.asm`, `front/` | the title picture and everything outside a match |
| `sound.asm`, `../shared/pad.asm`, `music.asm` | proximity hum, effects, tune |
| `music.sidwave.yaml` | the tune as a SIDWave score, the model for `music.asm` |
| `art/` | Python scripts that draw the font, the title picture, the arenas and the styles |

`art/layouts.py` checks the arenas and prints `layouts.asm`, `art/themes.py` prints `themes.asm`. The build runs
the other two scripts itself.
