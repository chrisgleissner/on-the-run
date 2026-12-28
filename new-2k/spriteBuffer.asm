; Sample the four serpent sprites and place the opponent marker.
; In: X player and sprite half. Out: updated half buffer.
; Clobbers: A, Y.
prepareSpriteHalf
                jsr pointToTrail
                lda trailHead,x
                sec
                sbc #bodySpriteCount*bodySampleGap
                tay
                stx secondScratchByte
                lda halfSpriteYOffset,x
                sta scratchByte
                lda #0
                sta spriteXHighBits
                lda #bodySpriteCount+1
                sta savedIndex
                lda halfSpritePositionEnd,x
                tax
_copyTrailSprite
                lda (trailXPointer),y
                asl
                sta spriteBuffer-2,x
                rol spriteXHighBits
                lda (trailYPointer),y
                clc
                adc scratchByte
                sta spriteBuffer-1,x
                tya
                clc
                adc #bodySampleGap
                tay
                dex
                dex
                dec savedIndex
                bne _copyTrailSprite
                ; X is the start of the half. Draw the other head as a ring.
                txa
                tay
                lda secondScratchByte
                eor #1
                tax
                lda playerX,x
                asl
                sta spriteBuffer+bodyPositionBytes,y
                bcc +
                lda spriteXHighBits
                ora #1 << (spriteCount-1)
                sta spriteXHighBits
+               lda playerY,x
                ldx secondScratchByte
                clc
                adc scratchByte
                sta spriteBuffer+bodyPositionBytes+1,y
                lda spriteXHighBits
                sta spriteBuffer+spritePositionBytes,y
                lda headDirection,x
                ora #$80
                sta spriteBuffer+spritePositionBytes+1,y
                cpx chaser
                beq +
                inx
                inx
+               lda sharedColourOne,x
                sta spriteBuffer+spritePositionBytes+2,y
                lda sharedColourTwo,x
                sta spriteBuffer+spritePositionBytes+3,y
                lda markerColours,x
                sta spriteBuffer+spritePositionBytes+4,y
                ldx secondScratchByte
                rts
