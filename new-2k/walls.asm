; A single island fits both views and leaves a loop with no cul-de-sacs.
; Pad the painted row and both ends so the moving head clears the wall ink.
insideWall      lda targetY
                sec
                sbc #wallTop
                cmp #wallBottom-wallTop
                bcs _clear
                lda targetX
                cmp wallLeft
                bcc _clear
                lda wallRight
                sbc #1
                cmp targetX
                rts
_clear          clc
                rts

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
                adc #wallWidth
                sta wallRight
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
                lda #wallCells
                sta scratchByte
                lda secondScratchByte
                cmp #wallGlyph
                beq _wallColour
                lda #darkGreyColour
                bne _paint
_wallColour     lda #lightGreenColour
_paint          tax
-               lda secondScratchByte
                sta (screenPointer),y
                txa
                sta (colourPointer),y
                iny
                dec scratchByte
                bne -
                rts

wallColumns     .byte 14,6,23
