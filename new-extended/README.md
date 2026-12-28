# New extended (2026)

| File | What it is |
|---|---|
| `ontherun.asm` | the game |
| `computer.asm`, `strategy.asm` | computer routes, pursuits, escapes and difficulty settings |
| `sound.asm`, `../shared/pad.asm` | proximity hum and gold and TAG effects |
| `music.sidwave.yaml` | music and effects as a SIDWave score |
| `logo.asm`, `logo.py` | the large title and the script that makes it |

The build packs everything with ZX02 and adds the unpacker from `../shared/boot.asm`. The limit is 16,384 bytes.

Easy pauses occasionally and mixes pursuit with gold and tail detours. Medium and hard keep moving, react faster and prefer head pursuits, intercepts and safer escapes. Hard starts sprinting and evading at a greater distance. The computer uses the same movement, energy and collision rules as the players.
