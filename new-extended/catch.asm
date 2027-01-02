; Celebrate a catch. The match stops for a moment, the pieces leave the field, and large letters jump
; in and say who is "it" now. Only the two heads and the ring around the new chaser stay.
; Four sprites carry twelve letters, drawn from the font at double size.

celebrationTicks = 110
catchSprites    = %11110000
shakeTicks      = 20
shakeOffset     .byte 0,3,1,2
belowField      = 105                         ; The border hides sprites here.

; Advance the celebration by one tick. The first tick draws the letters.
; In: catchTime. Out: letters drawn, or the pieces back on the field at the end.
; Clobbers: A, X, Y.
catchFrame      dec catchTime
                beq _over
                lda catchTime
                cmp #celebrationTicks
                beq drawCatch
                pha
                lda burstWaits                ; The rest of an earlier bite goes twice as fast.
                beq +
                jsr eraseCut
                lda cutCount
                bne +
                ldx burstOwner
                jsr burstSerpent
+               jsr eraseCut
                jsr sweepCells
                pla
                sec
                sbc #celebrationTicks-shakeTicks
                bcc _still
                ldx turnWinner                ; The blow of a catch shakes the field. An escape does not.
                cpx turnChaser
                bne _still
                and #3
                tax
                lda shakeOffset,x
                .byte $2c                     ; BIT skips the next load.
_still          lda #0
                sta fieldShake
                jmp gleamWalls                ; A light runs over the walls.
_over           jsr clearLetters
                ldx #2                        ; Give the pieces their colours back.
-               lda figureColour+4,x
                sta vicSpriteColour+4,x
                dex
                bpl -
                jmp nextTurn

; Compose the message and draw it into the four images from popupImage on.
; In: chaser, mode, demo. Out: images, position. Clobbers: A, X, Y.
drawCatch       jsr clearLetters
                stx shineColumn
                stx catchLength
                stx popupTime
                jsr drawNotice
                lda turnWinner
                cmp turnChaser
                bne _escaped
                lda mode
                ora demo
                bne _number
                lda chaser
                beq _you
                ldy #gotText-catchTexts
                jsr addText
                jsr pointToOpponentName
                ldy #0
-               lda (sourcePointer),y
                cmp #spaceGlyph
                beq +
                jsr addLetter
+               iny
                cpy #nameLength
                bne -
                lda #"!"
                jsr addLetter
                jmp _place
_number         ldy #"1"
                lda chaser
                beq +
                iny
+               sty numberText+1
                ldy #numberText-catchTexts
                .byte $2c                     ; BIT skips the next load.
_you            ldy #youText-catchTexts
                jsr addText
                jmp _place
_escaped        ldy #escapedText-catchTexts
                lda mode
                ora demo
                bne +
                lda turnWinner
                beq +
                ldy #slowText-catchTexts
+               jsr addText
_place          lda catchLength               ; Centre the line. Letters are 8 half pixels wide.
                asl
                asl
                eor #255
                sec
                adc #86
                sta catchX
                ldx chaser                    ; Keep clear of the two heads.
                ldy #18
                lda playerY,x
                cmp #48
                bcs +
                ldy #55
+               sty catchY
                rts

; Say in the lower row what the turn has brought. In: turnWinner, lives, round. Clobbers: A, X, Y.
drawNotice      jsr drawScores
                ldx #screenColumns-1
-               lda #spaceGlyph
                sta statusScreen+noticeRow*screenColumns,x
                lda #whiteColour
                sta colourRam+noticeRow*screenColumns,x
                dex
                bpl -
                lda mode
                ora demo
                bne _points
                lda turnWinner
                bne _lives
_points         ldx turnWinner                ; Points in the colour of the winner.
                lda playerColours,x
                ldx #5
-               sta colourRam+noticeRow*screenColumns+17,x
                dex
                bpl -
                ldx #18
                lda #"+"
                sta statusScreen+noticeRow*screenColumns+17
                lda round
                lsr
                lsr
                lsr
                lsr
                beq +
                ora #"0"
                sta statusScreen+noticeRow*screenColumns,x
                inx
+               lda round
                and #15
                ora #"0"
                sta statusScreen+noticeRow*screenColumns,x
                lda #"0"
                sta statusScreen+noticeRow*screenColumns+1,x
                sta statusScreen+noticeRow*screenColumns+2,x
                rts
_lives          ldx #livesTextEnd-livesText-1
-               lda livesText,x
                sta statusScreen+noticeRow*screenColumns+13,x
                dex
                bpl -
                ldx #startLives-1             ; The hearts that are left.
-               lda #spaceGlyph
                cpx lives
                bcs +
                lda #heartGlyph
+               sta statusScreen+noticeRow*screenColumns+24,x
                lda #lightRedColour
                sta colourRam+noticeRow*screenColumns+24,x
                dex
                bpl -
                lda lives
                bne +
                lda #"0"
                sta statusScreen+noticeRow*screenColumns+24
+               rts
livesText       .text "LIVES LEFT"
livesTextEnd

; In: none. Out: four blank images, X zero. Clobbers: A.
clearLetters    ldx #0
                txa
-               sta popupImage,x
                inx
                bne -
                rts

; Add a text up to its zero. In: Y offset into catchTexts. Clobbers: A, X, Y.
addText         lda catchTexts,y
                beq _done
                jsr addLetter
                iny
                bne addText
_done           rts

; Draw one letter with every line doubled. In: A glyph. Clobbers: A, X; Y preserved.
addLetter       sty catchText
                jsr pointToGlyph
                ldx catchLength
                inc catchLength
                lda letterPlace,x
                tax
                ldy #0
-               lda (bitmapPointer),y
                sta popupImage,x
                sta popupImage+3,x
                txa
                clc
                adc #6
                tax
                iny
                cpy #7
                bne -
                ldy catchText
                rts

; Move the letters: the four sprites jump in one after the other, overshoot and settle.
; In: catchTime. Out: sprite positions, pointers, colours. Clobbers: X, Y.
moveCatch       lda #0                        ; The border flashes once at the moment of the catch.
                ldx catchTime
                cpx #celebrationTicks-4
                bcc _letters                  ; Every write shows as a grey dot on later VIC versions.
                beq +
                ldx chaser
                lda playerColours,x
+               sta vicBorder
_letters        ldx #3
_sprite         lda #celebrationTicks-1
                sec
                sbc catchTime
                sbc letterDelay,x
                bmi _wait
                cmp #letterJumpEnd-letterJump
                bcc +
                lda #letterJumpEnd-letterJump-1
+               tay
                lda catchY
                clc
                adc letterJump,y
                sta spriteY+4,x
                lda catchX
                clc
                adc letterColumn,x
                sta spriteX+4,x
                txa
                clc
                adc #(popupImage-fieldSprites)/spriteBytes
                sta fieldScreen+spritePointerOffset+4,x
                lda catchTime                 ; Flash between white and the colour of the new chaser.
                and #8
                beq _white
                ldy chaser
                lda playerColours,y
                bne +
_white          lda #whiteColour
+               sta vicSpriteColour+4,x
_next           dex
                bpl _sprite
                rts
_wait           lda #belowField
                sta spriteY+4,x
                bne _next

catchTexts
youText         .text "YOU'RE IT!",0
gotText         .text "GOT ",0
numberText      .text "P1 IS IT!",0
escapedText     .text "ESCAPED!",0
slowText        .text "TOO SLOW!",0
letterPlace     .for image := 0, image < 4, image += 1
                .byte image*spriteBytes+9, image*spriteBytes+10, image*spriteBytes+11
                .endfor
letterColumn    .byte 0,24,48,72
letterDelay     .byte 0,3,6,9
letterJump      .char 26,18,11,5,1,-2,-4,-4,-3,-1,0
letterJumpEnd
