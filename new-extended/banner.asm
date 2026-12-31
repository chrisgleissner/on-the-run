; Announce a level with enlarged letters and a moving shine.
; The banner screen covers the field while the next layout is cleared and painted.

bannerTop       = 6

; Draw the level number and name, then the pairing or the tail payments.
; In: level, openingLevel, tailBonus, rival. Out: banner screen. Clobbers: A, X, Y.
levelBanner     jsr clearBanner
                lda levelIndex
                clc
                adc #"1"
                sta levelWordNumber
                lda #>(bannerScreen-statusScreen)
                sta bigTarget
                lda #bannerTop
                sta bigRow
                lda #<levelWord
                ldy #>levelWord
                ldx #6
                jsr drawBigText
                lda levelIndex                ; The layout's name in eight centred characters.
                asl
                asl
                asl
                tay
                ldx #0
-               lda layoutNames,y
                sta bannerScreen+12*screenColumns+16,x
                iny
                inx
                cpx #8
                bne -
                lda openingLevel
                beq _bonus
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
                iny
                inx
                cpx #16
                bne -
                beq _final
_bonus          ldx #16
                ldy #bonusText-bannerTexts
                jsr bannerLine
                ldx #1
_player         ldy bonusColumn,x
                lda #"+"
                sta bannerScreen+18*screenColumns,y
                lda tailBonus,x
                lsr
                lsr
                lsr
                lsr
                ora #"0"
                sta bannerScreen+18*screenColumns+1,y
                lda tailBonus,x
                and #15
                ora #"0"
                sta bannerScreen+18*screenColumns+2,y
                lda playerColours,x
                sta colourRam+18*screenColumns,y
                sta colourRam+18*screenColumns+1,y
                sta colourRam+18*screenColumns+2,y
                dex
                bpl _player
_final          lda levelIndex
                cmp #lastLevel
                bne +
                ldx #21
                ldy #finalText-bannerTexts
                jsr bannerLine
+               ldx #nameLength-1
-               ldy openingLevel
                beq +
                lda playerColours
                sta colourRam+16*screenColumns+9,x
                lda playerColours+1
                sta colourRam+16*screenColumns+22,x
+               lda #lightGreyColour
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
                ldx #27
-               sta colourRam+bannerTop*screenColumns+6,y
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
bonusColumn     .byte 9,28
levelWord       .byte 7
                .text "LEVEL "
levelWordNumber .text "1"
bannerTexts
versusText      .byte 18,3
                .text "VS."
bonusText       .byte 11,18
                .text "EVERY TAIL PAYS UP"
finalText       .byte 7,26
                .text "LAST LEVEL: ALL POINTS X 2"
layoutNames     .text "BRACKETS"," GATES  "," ROOMS  ","COLUMNS ","  MAZE  "
