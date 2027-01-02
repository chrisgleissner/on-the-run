# New extended (2026)

A game of tag for a C64 with 64 KiB, without a memory expansion. One serpent hunts, the other runs, and after every turn they swap.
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
| Star | 50 times the round |
| Gold | 10 times the round |

Stars and gold stop growing at round 19.

- Fire sprints. A long tail makes breath run out sooner. Walking brings it back.
- Gold adds four segments to the tail. A CHASER that bites a tail cuts it off, and every segment gives breath.
- A caught serpent loses its body and starts the next turn short.
- A star appears once per turn for nine seconds. It also refills the breath.
- From round 5 a ghost hunts the RUNNER, straight through the walls but slower than a walking serpent. Its
  touch freezes either serpent for one second and costs half a full breath. Then it rests for four seconds.
  It is blue while it hunts and grey while it rests. A grey ghost is harmless.
- The crown stands beside the score of the leading player, or of a single player who has passed the best score.

The screen before a round stays for five seconds, and fire skips it. M turns the music on and off.
RUN/STOP pauses a match. Fire then plays on, and RUN/STOP again returns to the menu.

## The climb

Two rounds belong to each rival, from WORMY in rounds 1 and 2 to HYDRA from round 15 on. The card on the title
screen starts the game: left and right choose the first rival, and a stronger one starts at a later round.
Three things change with every round: the CHASER's clock falls from 30 to 12 seconds for the person, the time to
survive rises from 10 to 16 seconds, and the rival moves in more and more of the ticks. The tables stand in
`rounds.asm`. They were tuned with simulated people, who reach these rounds with three lives:

| Player | Median round | Mean score |
|---|---|---|
| Beginner | 3 | 920 |
| Average | 6.5 | 3,860 |
| Good | 9 | 9,620 |
| Expert | 13 | 20,310 |

There are forty arenas in fourteen styles of wall and floor. The first climb starts at the first, and
every later climb goes on where the last one stopped, until the computer is switched off. Two players start at a random one.

## Saving

Initials for the hall of fame can be typed on the keyboard (RETURN confirms, DEL goes back) or chosen with the
joystick. After a match that changed the first rival or the hall of fame, the game writes the sequential file
`OTR SCORES` (102 bytes) to the drive it was loaded from. The file has a version mark and a checksum. The
game ignores a damaged file and files of earlier versions, whose scores counted differently. It writes the new file under the name `OTR NEW` first and renames it, so a
failed save keeps the old file. If a save stops just before the renaming, the next start completes it. Disk access stops after five seconds without progress. Without a
drive, results last until the computer is switched off. A program that an emulator starts directly,
without a drive number, uses drive 8 if one answers.

## Music and effects

`music/` holds the eight songs and the jingles as SIDSource scores in YAML. `art/music.py` checks them and turns them into the
compact form that `player.asm` plays. It accepts only songs whose rows all last equally long.

- Voice 1 has bass and drums, voice 2 chords, hats and a second melody, voice 3 the lead.
- All voices that start a note on the same row start it in the same tick.
- In a match the raster interrupt plays the sound, so the beat does not depend on how much the game has to do.
  On NTSC the player runs in five of six frames, which keeps the tempo of PAL.
- Each round has an intro, which sounds while the screen before the round is shown. `intros.sidsource.yaml` holds one
  for every song of the rounds, and `art/music.py` stores it in front of that song. It uses no theme of a song. It lasts 2.2 to 2.9 seconds on all three voices, in the key and tempo of the song, and the song follows on the next beat.
  Fire ends the intro, and the song starts with its first beat. The song repeats without its intro. A demonstration
  has no intro.
- `jingles.sidsource.yaml` holds four jingles for the end of a turn. They always lie in memory and are transposed to the
  key of the song. One is for a catch by player 1, one for a catch by player 2, one for a runner who got away, and one
  for a rival who got away. A catch also starts with a blow, which is an effect.
- A jingle interrupts the song. If the round goes on, the jingle takes 1.6 seconds and the song returns on the next beat,
  at the start of the bar that was interrupted. If the round or the match ends, the jingle plays to its end.
- An effect takes the third voice and uses the key of the song. The lead returns with its next note.
- At the start the game looks for a second SID between `$d420` and `$d7e0`. If it finds one, the effects play there on
  three voices and the lead is never interrupted. It does not look above `$de00`, where cartridges have their registers.
- With the music off, a match has the proximity hum, the effects, the intros and the jingles.

## Memory

| Range | Use |
|---|---|
| `$0200–$0258`, `$02a7–$02ff`, `$0800–$0b3f` | Working variables and the instruments of the songs |
| `$0100–$015f`, `$03a6–$03ff` | Parts of the jingles. The stack never reaches down to them |
| `$0340–$03a5` | Hall of fame |
| `$0400` | Text screen with the two status rows |
| `$0b40` | The song that plays now, unpacked. The longest song sets the size |
| Behind it, up to `$1fff` | Store, part 1 |
| `$2000–$37ff`, `$4000–$7fff` | Program, sprites and store, part 2 |
| `$3800–$3bff` | Character set |
| `$3c00–$3fff`, `$c000–$c7ff` | Map, trail and route tables |
| `$8000–$89ff` | Field colours and sprites |
| `$8a00–$9fff` | Hall of fame code and store, part 3 |
| `$a000–$bfff` | Field or title bitmap |
| `$c800–$dfff` | Store, part 4, half of it below the I/O registers |
| `$e000–$faff` | In a match the counts of overlapping trail stamps and the buffers of the painter, otherwise the code of title and result |
| `$fb00–$ffbf` | Pitches and animation steps of the star and the gold |

The store holds what is not needed all the time, packed with ZX02: the title picture, the arenas with their
styles, the code of title and result, and the songs. `tools/store.py` divides it among the four gaps.

## Files

| File | What it is |
|---|---|
| `ontherun.asm` | the memory layout and the order of all parts |
| `main.asm`, `rounds.asm`, `clock.asm`, `scoring.asm` | frame loop, rounds, turns, lives, points |
| `movement.asm`, `serpents.asm`, `contact.asm`, `catch.asm`, `gold.asm`, `ghost.asm` | rules on the field |
| `computer.asm`, `strategy.asm`, `rivals.asm` | routes and goals of the computer, and what sets the rivals apart |
| `look.asm` | draws the serpents from their finished outline: rounded corners, light from the upper left |
| `cells.asm` | gives the colours of a cell back to the floor or to the other serpent; the windows that wait for the painter |
| `bursts.asm` | small explosions and the flight of the star |
| `walls.asm`, `banner.asm` | wall map and the announcement of a round |
| `layouts.asm`, `themes.asm`, `paint.asm` | the forty arenas, the fourteen styles and their painting |
| `video.asm`, `screen.asm` | raster split, sprites, status rows |
| `variables.asm`, `zeropage.asm`, `constants.asm` | working memory and shared values |
| `front/scene.asm` | the living title: glow, rippling water, tongues and eyelids. A timer locked to the raster beam times the colour changes |
| `tables.asm` | the first hall of fame |
| `unpack.asm`, `front/` | the title picture and everything outside a match |
| `sound.asm`, `effects.asm`, `../shared/pad.asm` | when sound plays and on which chip, effects, proximity hum |
| `player.asm`, `music/` | the player of the songs and their scores |
| `setup.asm` | what runs once at the start, with the search for a second SID |
| `art/` | Python scripts that draw the font, the title picture, the arenas and the styles, and convert the songs |

`art/layouts.py` checks the arenas and prints `layouts.asm`, `art/themes.py` prints `themes.asm`. The build runs
the other scripts itself.
