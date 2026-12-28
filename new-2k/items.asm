; Gold is the only item. Both heads can collect it.
checkItems      lda goldX
                sta targetX
                lda goldY
                sta targetY
                ldx #1
-               jsr distanceToTarget
                cmp #goldContactDistance
                bcc +
                dex
                bpl -
                rts
+               lda #goldPoints
                clc
                adc pendingPoints,x
                sta pendingPoints,x
                lda #$cd
                ldy #$22
                jsr strike

; Gold sites stay clear of the wall row in every layout.
relocateGold    lda goldX
                beq _chooseSite
                lda #gridGlyph
                jsr drawGold
_chooseSite     jsr nextRandom
                and #goldXRandomMask
                asl
                asl
                adc #goldMinX
                sta goldX
                sta targetX
                jsr nextRandom
                and #7
                tay
                lda goldRows,y
                sta goldY
                sta targetY
                ; A new piece should need another pickup, even if both heads
                ; are sitting still where the previous one was collected.
                ldx #1
-               jsr distanceToTarget
                cmp #goldContactDistance
                bcc _chooseSite
                dex
                bpl -
                lda #goldGlyph
drawGold        sta scratchByte
                lda goldX
                sta targetX
                lda goldY
                sta targetY
                jsr positionToCell
                jsr _drawInHalf
                lda scratchByte
                cmp #gridGlyph
                bne +
                inc scratchByte
+               txa
                clc
                adc #statusRow
                tax
_drawInHalf     jsr pointToScreenRow
                lda scratchByte
                sta (screenPointer),y
                cmp #goldGlyph
                beq _goldColour
                lda #darkGreyColour
                bne _paintColour
_goldColour     lda #yellowColour
_paintColour    sta (colourPointer),y
                rts

nextRandom      lda ciaTimerALow
                eor vicRaster
                adc randomSeed
                sta randomSeed
                rts

goldRows        .byte 62,68,74,78,108,113,118,123
