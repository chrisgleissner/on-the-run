; Assemble the extended game in load order, starting at $2000.
; The build cuts the result in two: the resident part up to $5fff and the front end at $6100.
; It packs the front end on its own and appends it to the resident part.

        .cpu "6502"
        .enc "caps"
        .cdef " ?", $20
        .cdef "@Z", 0
        .include "constants.asm"
        .include "zeropage.asm"
        .include "variables.asm"

        * = $2000
        .include "graphics.asm"
        .include "main.asm"
        .include "screen.asm"
        .include "computer.asm"
        .include "navigation.asm"
packedPicture   .binary "../build/title.zx02"
        .cerror * > characterRam, "game overlaps the character set"
        * = characterRam
        .binary "../build/font.bin"
        * = $4000
        .include "unpack.asm"
        .include "sound.asm"
        .include "video.asm"
        .include "banner.asm"
        .include "clock.asm"
        .include "random.asm"
        .include "scoring.asm"
        .include "walls.asm"
        .include "layouts.asm"
        .include "textures.asm"
        .include "rivals.asm"
        .include "movement.asm"
        .include "movementData.asm"
        .include "serpents.asm"
        .include "contact.asm"
        .include "catch.asm"
        .include "strategy.asm"
        .include "relocation.asm"
        .include "gold.asm"
        .include "ghost.asm"
residentEnd
        .cerror * > $6000, "the resident part exceeds its 16 KiB"
        * = frontBase
        .include "front/front.asm"
frontEnd
        .cerror * > $8000, "the front end exceeds the coverage planes"
