; Assemble the 2 KiB game in packed load order.
; The sprite data comes first, followed by the entry point and frame loop.

        .cpu "6502"
        .enc "caps"             ; screen codes
        .cdef " ?",$20
        .cdef "@Z",0

        .include "constants.asm"
        .include "zeropage.asm"

        * = $2000
        .include "graphics.asm"
        .include "main.asm"
        .include "data.asm"
        .include "sound.asm"
        .include "sprites.asm"
        .include "clock.asm"
        .include "setup.asm"
        .include "score.asm"
        .include "screen.asm"
        .include "walls.asm"
        .include "computer.asm"
        .include "movement.asm"
        .include "spriteBuffer.asm"
        .include "tag.asm"
        .include "items.asm"
