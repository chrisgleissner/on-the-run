; Two islands share a row and leave three ways across the field.
; Fold the second island back onto the first for the collision test.
insideWall      lda targetY
                sec
                sbc #wallTop
                cmp #wallBottom-wallTop
                bcs _clear
                lda targetX
                jsr wallOffset
                eor #$ff
                cmp #256-wallWidth
                rts
_clear          clc
                rts

; Return X position relative to the start of the appropriate island.
; A third island would start beyond the field.
wallOffset      sec
                sbc wallLeft
                bcc _done
                and #wallSpacing-1
_done           rts

nextLevel       lda #gridGlyph
                jsr drawWall
                inc layoutIndex
                inc screenRam+statusRow*screenWidth+levelColumn
                jsr resetPlayers
                jsr paintWall
                ldy #0
                jmp drawTag

paintWall       ldx layoutIndex
                lda wallColumns,x
                asl
                asl
                adc #screenOriginX-6
                sta wallLeft
                lda #wallGlyph
drawWall        sta secondScratchByte
                ldx #wallRow
                jsr _drawRow
                lda secondScratchByte
                cmp #gridGlyph
                bne +
                inc secondScratchByte
+               ldx #wallRow+statusRow
_drawRow        jsr pointToScreenRow
                ldy layoutIndex
                lda wallColumns,y
                tay
                lda secondScratchByte
                ldx #darkGreyColour
                cmp #wallGlyph
                bne _paint
                ldx #lightGreenColour
_paint          jsr _stripe
                tya
                clc
                adc #wallSpacing/4-wallCells
                tay
_stripe         lda #wallCells
                sta scratchByte
-               lda secondScratchByte
                sta (screenPointer),y
                txa
                sta (colourPointer),y
                iny
                dec scratchByte
                bne -
                rts

wallColumns     .byte 8,11,14
