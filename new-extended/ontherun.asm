; Assemble the extended game in load order, starting at $2000.
; Keep the second code region clear of the character set.

        .cpu "6502"
        .enc "caps"
        .cdef " ?", $20
        .cdef "@Z", 0
        .include "constants.asm"
        .include "zeropage.asm"

        * = $2000
        .include "graphics.asm"
        .include "main.asm"
        .include "clock.asm"
        .include "random.asm"
        .include "screen.asm"
        .include "video.asm"
        .include "gold.asm"
        .include "walls.asm"
        .include "computer.asm"
        .include "strategy.asm"
        .include "relocation.asm"
        .cerror * > characterRam, "game overlaps the character set"
        .if benchmark
        * = $3e00
        .include "../tests/bench.asm"
        .cerror * > $4000, "observer overlaps the second code region"
        .endif
        * = $4000
        .include "sound.asm"
        .include "movement.asm"
        .include "movementData.asm"
        .include "serpents.asm"
        .include "contact.asm"
        .include "navigation.asm"
        .include "ghost.asm"
        .cerror * > $6000, "unpacked game exceeds 16 KiB"
