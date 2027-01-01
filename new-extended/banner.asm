; Announce a round with enlarged letters and a moving shine.
; The banner screen covers the field while the next layout is cleared and painted.

bannerTop       = 8
nameRow         = bannerTop+6
rivalRow        = bannerTop+8
extraRow        = bannerTop+11

; Draw the round, the name of the arena and the rival. Everything else can be seen in play.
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
                sta bannerScreen+nameRow*screenColumns+16,x
                iny
                inx
                cpx #8
                bne -
                ldx #nameLength-1
                lda #lightGreyColour
-               sta colourRam+nameRow*screenColumns+16,x
                dex
                bpl -
                ldx #extraRow
                lda mode
                bne _two
                lda roundIndex                ; Every rival has been beaten once.
                cmp #rivalCount*roundsPerRival
                bne _rival
                ldy #championText-bannerTexts
                jsr bannerLine
_rival          jsr pointToOpponentName       ; Right-aligned: count the blanks in front of it.
                ldy #255
-               iny
                lda (sourcePointer),y
                cmp #spaceGlyph
                beq -
                sty scratchByte
                tya                           ; Centre "VS. " and the rest of the name.
                clc
                adc #screenColumns-4-nameLength
                lsr
                tax
                ldy #0
-               lda versusText,y
                sta bannerScreen+rivalRow*screenColumns,x
                lda #lightGreyColour
                sta colourRam+rivalRow*screenColumns,x
                inx
                iny
                cpy #4
                bne -
                ldy scratchByte
-               lda (sourcePointer),y
                sta bannerScreen+rivalRow*screenColumns,x
                lda playerColours+1
                sta colourRam+rivalRow*screenColumns,x
                inx
                iny
                cpy #nameLength
                bne -
                beq _shine
_two            lda roundIndex
                cmp #roundsForTwo-1
                bne _shine
                ldy #finalText-bannerTexts
                jsr bannerLine
_shine          lda #0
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
versusText      .text "VS. "
bannerTexts
championText    .byte 14,11
                .text "ALL BEATEN!"
finalText       .byte 15,10
                .text "LAST ROUND"
