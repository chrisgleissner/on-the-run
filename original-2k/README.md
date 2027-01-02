# Original 2K (1991)

| File | What it is |
|---|---|
| `ontherun.prg` | the submitted program, 2,048 bytes, unchanged |
| `source-1991.txt` | the source of 1991, written on the C64 with the assembler Professional-ASS 1.6 by Oliver Stiller (Digital Marketing, 1988) |
| `ontherun.asm` | The [64tass](https://sourceforge.net/projects/tass64/) adaptation uses new English names for labels and constants and builds `ontherun.prg` byte for byte. |
| `ontherun.sha256` | checksum of the submitted program |

The saved source of 1991 differs from the submitted program in one table of five numbers, the times after which the ball moves. `ontherun.asm` has the submitted numbers. The two sprites at the end of the program are not part of the saved source and come from the program itself.

The upper serpent leads, the lower one follows. In the first round port 1 steers the leader and port 2 the follower, in the second round the ports are swapped. Fire doubles the speed of the follower.
