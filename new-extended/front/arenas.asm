; Copy a part of the record up to an offset to the next place in its table.
copyPart        .macro
                ldx arenaPlaces+\2
-               lda (sourcePointer),y
                sta \1,x
                iny
                inx
                cpy #\3
                bne -
                stx arenaPlaces+\2
                .endmacro

; Choose the five arenas of a match and copy them into the resident part.
; Four rivals own a block of five each, the other four take one from every block. So neighbours in the
; ladder never share an arena. Two people get another set after every match that somebody wins.
; In: mode, rival, wins. Out: arena tables. Clobbers: A, X, Y.
loadArenas      lda rival
                ldx mode
                beq +
                lda wins
                clc
                adc wins+1
                and #7
+               sta arenaSet
                lda #0
                ldx #5
-               sta arenaPlaces,x
                dex
                bpl -
_arena          lda arenaSet
                cmp #4
                bcs _across
                asl                           ; Five times the set plus the level.
                asl
                adc arenaSet
                adc arenaPlaces+4
                bcc _copy
_across         lda arenaPlaces+4             ; Four times the level plus the rest of the set.
                asl
                asl
                adc arenaSet
                sec
                sbc #4
_copy           pha                           ; Records of 64 bytes.
                lsr
                lsr
                clc
                adc #>allLayouts
                sta sourcePointer+1
                pla
                ror
                ror
                ror
                and #%11000000
                clc
                adc #<allLayouts
                sta sourcePointer
                bcc +
                inc sourcePointer+1
+               ldy #0
                .copyPart layoutRows,0,22
                .copyPart wallPatterns,1,54
                .copyPart wallColour,2,56
                .copyPart layoutNames,3,64
                inc arenaPlaces+4
                lda arenaPlaces+4
                cmp #levelCount
                beq +
                jmp _arena
+               rts
arenaSet        .byte 0
arenaPlaces     .fill 6,0                     ; The next place in every table, and the level.
        .include "../layouts.asm"
                .cerror layoutCount != 20, "the choice of arenas expects twenty"
