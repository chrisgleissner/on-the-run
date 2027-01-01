; Announce a round with enlarged letters and a moving shine.
; The banner screen covers the field while the next layout is cleared and painted.

bannerTop       = 6

; Draw the round and the name of the arena, the pairing and what to do.
; In: round, mode, rival, a cleared banner screen. Out: banner screen. Clobbers: A, X, Y.
levelBanner     lda #6
                ldx round
                stx scratchByte
                cpx #$10
                bcc +
                lda #4                        ; Two digits need one more letter.
+               sta bannerColumn
                txa
                and #15
                ora #"0"
                sta roundWordNumber
                lda #7
                cpx #$10
                bcc +
                lda roundWordNumber
                sta roundWordNumber+1
                txa
                lsr
                lsr
                lsr
                lsr
                ora #"0"
                sta roundWordNumber
                lda #8
+               sta roundWord
                lda #>(bannerScreen-statusScreen)
                sta bigTarget
                lda #bannerTop
                sta bigRow
                lda #<roundWord
                ldy #>roundWord
                ldx bannerColumn
                jsr drawBigText
                ldy #0                        ; The arena's name in eight centred characters.
                ldx #0
-               lda arenaName,y
                sta bannerScreen+12*screenColumns+16,x
                iny
                inx
                cpx #8
                bne -
                ldx #16
                ldy #versusText-bannerTexts
                jsr bannerLine
                ldy #nameLength-1
-               lda playerOneName,y
                sta bannerScreen+16*screenColumns+9,y
                dey
                bpl -
                jsr pointToOpponentName
                ldx #0                        ; Skip the blanks in front of a short name.
                ldy #0
-               lda (sourcePointer),y
                cmp #spaceGlyph
                bne +
                cpx #0
                beq _skip
+               sta bannerScreen+16*screenColumns+22,x
                inx
_skip           iny
                cpy #nameLength
                bne -
                lda mode
                bne _final
                lda rival                     ; A word about how this rival plays.
                asl
                asl
                asl
                asl
                tay
                ldx #0
-               lda rivalTraits,y
                sta bannerScreen+18*screenColumns+12,x
                lda #lightGreyColour
                sta colourRam+18*screenColumns+12,x
                iny
                inx
                cpx #16
                bne -
_final          ldy #turnsText-bannerTexts
                lda mode
                beq +
                ldy #turnsForTwoText-bannerTexts
                lda roundIndex
                cmp #roundsForTwo-1
                bne +
                ldy #finalText-bannerTexts
+               lda mode
                bne +
                lda roundIndex                ; Every rival has been beaten once.
                cmp #rivalCount*roundsPerRival
                bne +
                ldy #championText-bannerTexts
+               ldx #20
                jsr bannerLine
                ldx #22
                ldy #fireText-bannerTexts
                jsr bannerLine
                ldx #14                       ; What a turn is worth: a hundred times the round.
                ldy #worthText-bannerTexts
                jsr bannerLine
                ldx #24
                lda round
                lsr
                lsr
                lsr
                lsr
                beq +
                ora #"0"
                sta bannerScreen+14*screenColumns,x
                inx
+               lda round
                and #15
                ora #"0"
                sta bannerScreen+14*screenColumns,x
                lda #"0"
                sta bannerScreen+14*screenColumns+1,x
                sta bannerScreen+14*screenColumns+2,x
                ldx #nameLength-1
-               lda playerColours
                sta colourRam+16*screenColumns+9,x
                lda playerColours+1
                sta colourRam+16*screenColumns+22,x
                lda #yellowColour             ; The worth of a turn.
                sta colourRam+14*screenColumns+24,x
                lda #lightGreyColour
                sta colourRam+12*screenColumns+16,x
                dex
                bpl -
                lda #0
                sta shine

; Paint the letters from bright to deep and let a glint run over them.
; In: shine. Out: colours of four rows. Clobbers: A, X, Y.
animateBanner   inc shine
                ldx #3
_row            stx scratchByte
                lda bannerRowOffset,x
                tay
                lda shine
                clc
                adc scratchByte
                sta secondScratchByte         ; The glint leans to the right.
                lda bannerShade,x
                ldx #31
-               sta colourRam+bannerTop*screenColumns+4,y
                iny
                dex
                bpl -
                ldx scratchByte
                lda secondScratchByte
                and #63
                cmp #26
                bcs _next
                adc bannerRowOffset,x
                tay
                lda #whiteColour
                sta colourRam+bannerTop*screenColumns+6,y
                sta colourRam+bannerTop*screenColumns+7,y
_next           dex
                bpl _row
                rts

; Print a line of the banner in its own column.
; In: X row, Y offset into bannerTexts, whose first byte is the column.
; Out: text drawn in white. Clobbers: A, X, Y.
bannerLine      jsr pointToBannerRow
                lda bannerTexts,y
                sta screenColumn
                lda bannerTexts+1,y
                sta scratchByte
_character      sty secondScratchByte
                lda bannerTexts+2,y
                ldy screenColumn
                sta (screenPointer),y
                lda #whiteColour
                sta (colourPointer),y
                inc screenColumn
                ldy secondScratchByte
                iny
                dec scratchByte
                bne _character
                rts

; Blank the banner screen between both status rows. Clobbers: A, X.
clearBanner     ldx #0
                lda #spaceGlyph
-               sta bannerScreen+screenColumns,x
                sta bannerScreen+screenColumns+$100,x
                sta bannerScreen+screenColumns+$200,x
                sta bannerScreen+screenColumns+$298,x
                inx
                bne -
                rts

bannerShade     .byte whiteColour,yellowColour,8,9
bannerRowOffset .byte 0,40,80,120
bannerColumn    .byte 6
roundWord       .byte 7
                .text "ROUND "
roundWordNumber .text "1 "
bannerTexts
versusText      .byte 18,3
                .text "VS."
turnsText       .byte 10,21
                .text "FIRST CATCH, THEN RUN"
turnsForTwoText .byte 7,26
                .text "P1 CATCHES FIRST, THEN P2."
worthText       .byte 12,11
                .text "WIN A TURN:"
championText    .byte 8,24
                .text "ALL BEATEN! HOW FAR NOW?"
fireText        .byte 15,10
                .text "FIRE: PLAY"
finalText       .byte 15,10
                .text "LAST ROUND"
