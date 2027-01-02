; Assemble the extended game in load order, from $1000 to $dfff. What a match does not need all the time
; is packed once more in the store: the title picture, the arenas with their themes, and the songs.
; build.sh assembles this file twice: with PASS=1 to learn where the parts of the store begin, then with
; the store.

        .cpu "6502"
        .enc "caps"
        .cdef " ?", $20
        .cdef "@Z", 0
        .include "constants.asm"
        .include "zeropage.asm"
        .include "variables.asm"

        * = variablesEnd                      ; Here the loader has done its work.
imageStart
        .include "../build/instruments.asm"
        .cerror * > $0b40, "the instruments overlap the song"
        * = $0b40
songHeader                                    ; The song of the round is unpacked here. build.sh names the address.
                                              ; The longest song sets the size.
                .fill songBufferSize
storeOne
        .if PASS == 2
        .binary "../build/store-1.bin"
        .endif
        .cerror * > $2000, "the first part of the store overlaps the sprites"
        * = $2000
        .include "graphics.asm"
        .include "main.asm"
        .include "computer.asm"
        .include "navigation.asm"
        .include "clock.asm"
        .include "scoring.asm"
        .include "ghost.asm"
        .include "gold.asm"
        .include "cells.asm"
        .include "tables.asm"
        .cerror * > characterRam, "game overlaps the character set"
        * = characterRam
        .binary "../build/font.bin"
        * = $4000
        .include "unpack.asm"
        .include "sound.asm"
        .include "effects.asm"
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
        .include "look.asm"
        .include "contact.asm"
        .include "catch.asm"
        .include "strategy.asm"
        .include "relocation.asm"
        .include "player.asm"
        .include "bursts.asm"
        .include "paint.asm"
starImages      .binary "../build/steps.bin",0,starSteps*spriteBytes
gameEnd
storeTwo
        .if PASS == 2
        .binary "../build/store-2.bin"
        .endif
        .cerror * > $8000, "the game overlaps the sprites of the field"

; The arenas are unpacked to the bitmap while the field is black. selectArena copies what it needs.
        .virtual fieldBitmap
        .include "layouts.asm"
        .include "themes.asm"
        .endvirtual

; Title and result: assembled for real in the first pass, from which build.sh takes the code.
        .if PASS == 2
        .virtual frontBase
        .include "front/all.asm"
        .endvirtual
        .endif

        * = careerBase
        .include "front/career.asm"
storeThree
        .if PASS == 2
        .binary "../build/store-3.bin"
        .endif
        .cerror * > fieldBitmap, "the title overlaps the bitmap"

        * = fieldBitmap                       ; The loader unpacks this to where it runs once.
        .include "setup.asm"

        * = $c800                             ; Up to $dfff, half of it below the I/O registers.
storeFour
        .if PASS == 2
        .binary "../build/store-4.bin"
        .endif
        .cerror * > $e000, "the store overlaps the stamp counts"
        .if PASS == 1
        * = frontBase
        .include "front/all.asm"
        .endif
        .cerror frontEnd > pitchLow, "title and result overlap the pitches"
