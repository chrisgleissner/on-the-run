; Find new head positions at the start of a level.
; Search nearby positions first, then fall back to the starting lanes.

; Find safe positions close to the heads' old positions.
; In: previous heads and new wall map. Out: both new head positions.
; Clobbers: A, X, Y.
relocateSerpents
                ldx #1
_player         lda openingLevel
                bne _spawn
                lda playerX,x
                sta originalX
                lda playerY,x
                sta originalY
                lda #0
                sta relocateIndex
_try            ldy relocateIndex
                lda originalX
                clc
                adc relocateX,y
                sta targetX
                lda originalY
                clc
                adc relocateY,y
                sta targetY
                jsr positionFits
                bcc _next
                lda targetX
                sta candidateX
                clc
                adc spawnDirection,x
                sta targetX
                jsr positionFits
                bcc _next
                txa
                eor #1
                tay
                lda candidateX
                sec
                sbc playerX,y
                clc
                adc #12
                cmp #25
                bcs _found
                lda targetY
                sec
                sbc playerY,y
                clc
                adc #8
                cmp #17
                bcc _next
_found          lda candidateX
                sta playerX,x
                lda targetY
                sta playerY,x
                jmp _placed
_next           inc relocateIndex
                lda relocateIndex
                cmp #relocateEnd-relocateX
                bcc _try
_spawn          lda spawnX,x
                sta playerX,x
                lda spawnY,x
                sta playerY,x
_placed         dex
                bpl _player
        ; A fallback can land on the other trail. In that case use both lanes.
                lda playerX
                sec
                sbc playerX+1
                clc
                adc #12
                cmp #25
                bcs _done
                lda playerY
                sec
                sbc playerY+1
                clc
                adc #8
                cmp #17
                bcs _done
                ldx #1
_restoreSpawnLanes
                lda spawnX,x
                sta playerX,x
                lda spawnY,x
                sta playerY,x
                dex
                bpl _restoreSpawnLanes
_done           rts

relocateX .char 0,-8,8,0,0,-16,16,0,0
relocateEnd
relocateY .char 0,0,0,-8,8,0,0,-16,16
relocateIndex .byte 0
originalX .byte 0
originalY .byte 0
candidateX .byte 0
