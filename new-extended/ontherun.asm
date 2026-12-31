; Assemble the extended game in load order, from $1000 to $7fff. All of it stays in memory; only the
; title picture is packed once more, because its bitmap is the playfield of a match.

        .cpu "6502"
        .enc "caps"
        .cdef " ?", $20
        .cdef "@Z", 0
        .include "constants.asm"
        .include "zeropage.asm"
        .include "variables.asm"

        * = $1000
        .include "front/front.asm"
        .include "front/scene.asm"
        .include "front/menu.asm"
        .cerror * > $2000, "the first block overlaps the sprites"
        * = $2000
        .include "graphics.asm"
        .include "main.asm"
        .include "computer.asm"
        .include "navigation.asm"
        .include "clock.asm"
        .include "scoring.asm"
        .include "ghost.asm"
        .include "gold.asm"
packedPicture   .binary "../build/title.zx02"
        .include "tables.asm"
        .cerror * > characterRam, "game overlaps the character set"
        * = characterRam
        .binary "../build/font.bin"
        * = $4000
        .include "unpack.asm"
        .include "sound.asm"
        .include "video.asm"
        .include "screen.asm"
        .include "banner.asm"
        .include "random.asm"
        .include "rounds.asm"
        .include "walls.asm"
        .include "rivals.asm"
        .include "movement.asm"
        .include "movementData.asm"
        .include "serpents.asm"
        .include "contact.asm"
        .include "catch.asm"
        .include "strategy.asm"
        .include "relocation.asm"
        .include "front/result.asm"
        .include "front/career.asm"
        .include "music.asm"
        .include "paint.asm"
        .include "layouts.asm"
        .include "themes.asm"
starFrames      .binary "../build/star.bin"
gameEnd
        .cerror * > $8000, "the game overlaps the sprites of the field"
