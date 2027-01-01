; A small burst where something happened: a find, a bite or a catch. Eight sparks fly apart for a quarter
; of a second. The burst takes the sprite of the piece that has just gone, so it needs no other room.

burstSteps      = 6                           ; Steps with sparks, two ticks each.
burstTicks      = 2*(burstSteps+2)            ; Two more steps erase them from both images.
burstLowest     = 80
burstImages     = (popupImage-fieldSprites)/spriteBytes+1 ; A pair that only the letters of a catch use.
catchImages     = (fieldSpritesHigh-fieldSprites)/spriteBytes ; Their place during a catch: the star's pair.

; Start a burst in place of any other. In: A colour, X sprite 3 to 6, target. X, Y preserved. Clobbers: A.
startBurst      pha
                jsr clearBurst                ; The letters of a catch and the title leave these images in use.
                pla
                sta burstColour
                stx burstSprite
                lda targetX                   ; The sprite has double size, which moves its centre.
                sec
                sbc #6
                sta burstX
                lda targetY
                sbc #5
                cmp #fieldMinY                ; Its picture is missing in the rows of the status.
                bcs +
                lda #fieldMinY
+               cmp #burstLowest
                bcc +
                lda #burstLowest
+               sta burstY
                lda #burstTicks
                sta burstTime
                lda #burstImages
                sta burstPair
                rts

; Erase both images. X, Y preserved. Clobbers: A.
clearBurst      txa
                pha
                ldx #spriteBytes/2-1
                lda #0
-               .for quarter := 0, quarter < 4, quarter += 1
                sta popupImage+spriteBytes+quarter*spriteBytes/2,x
                .endfor
                dex
                bpl -
                ldx burstSprite               ; The piece gets its colour back.
                lda figureColour,x
                sta vicSpriteColour,x
                pla
                tax
                rts

; Burst where a serpent was caught. In: X the serpent that lost. Clobbers: A, X.
startCatchBurst lda playerX,x
                sta targetX
                lda playerY,x
                sta targetY
                lda #whiteColour
                ldx #3
                jsr startBurst
                lda #catchImages
                sta burstPair
                ldx #2*spriteBytes-1
                lda #0
-               sta fieldSpritesHigh,x
                dex
                bpl -
                rts

; Put the sprite of the burst at its place. In: burstTime. Clobbers: A, X.
placeBurst      ldx burstSprite
                lda burstX
                sta spriteX,x
                lda burstY
                sta spriteY,x
                lda #0
                sta fineX,x
                sta fineY,x
                rts

; Draw the next step and show it. In: burstTime. Out: burstBit, pointer. Clobbers: A, X, Y.
animateBurst    lda #0
                sta burstBit
                lda burstTime
                beq _done
                dec burstTime
                lda #burstTicks
                sec
                sbc burstTime
                sbc #1
                lsr
                sta burstStep
                and #1
                clc
                adc burstPair
                ldx burstSprite
                sta fieldScreen+spritePointerOffset,x
                sec                           ; The images lie at $8800 to $8a00.
                sbc #catchImages
                lsr
                ror scratchByte
                lsr
                ror scratchByte
                ora #>fieldSpritesHigh
                sta screenPointer+1
                lda scratchByte
                and #$c0
                sta screenPointer
                lda burstColour
                sta vicSpriteColour,x
                lda spriteBit,x
                sta burstBit
                lda burstTime                 ; Two ticks per step: draw in the first one only.
                lsr
                bcc _last
                lda burstStep
                sec
                sbc #2
                bcc +
                ldx #0                        ; Erase the step that this image showed before.
                jsr _sparks
+               lda burstStep
                cmp #burstSteps
                bcs _done
                ldx #255
                jsr _sparks
_done           rts
_last           lda burstTime
                bne _done
                sta burstBit
                lda burstPair
                cmp #catchImages
                beq +
                jmp clearBurst
+               ldx burstSprite               ; During a catch the letters are in those images.
                lda figureColour,x
                sta vicSpriteColour,x
                rts
_sparks         stx scratchByte
                asl
                asl
                asl
                tax
                lda #8
                sta secondScratchByte
-               ldy sparkPlace,x
        .for line := 0, line < 2, line += 1
                lda sparkBits,x
                ora (screenPointer),y
                and scratchByte
                sta (screenPointer),y
                .if line == 0
                iny
                iny
                iny
                .endif
        .endfor
                inx
                dec secondScratchByte
                bne -
                rts

; Byte and bits of every spark in every step: two pixels wide and two lines high, later one pixel wide.
sparkAt         .sfunction spark, step, int(12.5 + (2.0+step*(3.1-step*0.24)) * cos(rad(45.0*spark)))
sparkRow        .sfunction spark, step, int(10.0 + (2.0+step*(2.9-step*0.24)) * sin(rad(45.0*spark)))
sparkColumn     .sfunction spark, step, (int(sparkAt(spark, step)) & 7) == 7 ? int(sparkAt(spark, step))-1 : int(sparkAt(spark, step))
sparkPlace      .for step := 0, step < burstSteps, step += 1
                .for spark := 0, spark < 8, spark += 1
                .byte 3*int(sparkRow(spark, step)) + (sparkColumn(spark, step) >> 3)
                .endfor
                .endfor
sparkBits       .for step := 0, step < burstSteps, step += 1
                .for spark := 0, spark < 8, spark += 1
                .byte (step < 2 ? $c0 : $80) >> (sparkColumn(spark, step) & 7)
                .endfor
                .endfor
spriteBit       .byte 1,2,4,8,16,32,64,128
