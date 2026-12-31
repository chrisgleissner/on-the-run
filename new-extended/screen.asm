; Draw text, the two status rows and the big letters.
; The bitmap field is drawn separately, the front end has its own overlay.

; Find the character and colour addresses for a screen row.
; In: X row index. Out: both row pointers. Clobbers: A.
pointToScreenRow
                lda screenRowLow,x
                sta screenPointer
                sta colourPointer
                lda screenRowHigh,x
                sta screenPointer+1
                clc
                adc #>(colourRam-statusScreen)
                sta colourPointer+1
                rts

; Point at a row of the banner screen, which shares the colours.
; In: X row index. Out: both row pointers. Clobbers: A.
pointToBannerRow
                jsr pointToScreenRow
                lda screenPointer+1
                clc
                adc #>(bannerScreen-statusScreen)
                sta screenPointer+1
                rts

; Clear the two text screens and initialize colour RAM.
; In: none. Out: blank screens and disabled sprites. Clobbers: A, X.
clearTextScreens
                ldx #0
                stx vicSpriteEnable
-               lda #spaceGlyph
                sta statusScreen,x
                sta statusScreen+$100,x
                sta statusScreen+$200,x
                sta statusScreen+$2f8,x
                sta bannerScreen,x
                sta bannerScreen+$100,x
                sta bannerScreen+$200,x
                sta bannerScreen+$2f8,x
                lda #greyColour
                sta colourRam,x
                sta colourRam+$100,x
                sta colourRam+$200,x
                sta colourRam+$2f8,x
                inx
                bne -
                rts

; Copy length-prefixed text into a character row.
; In: A/Y address low/high, screen pointer and column. Out: column advanced past the text.
; Clobbers: A, Y.
printScreenText
                sta sourcePointer
                sty sourcePointer+1
                ldy #0
                lda (sourcePointer),y
                sta scratchByte
                iny
_copyTextCharacter
                lda (sourcePointer),y
                sty secondScratchByte
                ldy screenColumn
                sta (screenPointer),y
                inc screenColumn
                ldy secondScratchByte
                iny
                dec scratchByte
                bne _copyTextCharacter
                rts

; Enlarge a word to letters of four by four cells, built from quadrant blocks.
; Each cell shows a two-by-two group of the pixels of the character set.
; In: A/Y text address, X column, bigRow, screen pointers via bigTarget (high byte offset).
; Out: four rows of blocks. Clobbers: A, X, Y.
drawBigText     sta sourcePointer
                sty sourcePointer+1
                stx bigColumn
                lda #0
                sta bigLine
_line           lda bigRow
                clc
                adc bigLine
                tax
                jsr pointToScreenRow
                lda screenPointer+1
                clc
                adc bigTarget
                sta screenPointer+1
                lda bigColumn
                sta screenColumn
                ldy #0
                lda (sourcePointer),y
                sta bigLetters
                iny
_letter         sty bigIndex
                lda (sourcePointer),y
                ldy #0                        ; Eight bytes per glyph.
                sty bitmapPointer+1
                asl
                rol bitmapPointer+1
                asl
                rol bitmapPointer+1
                asl
                rol bitmapPointer+1
                sta bitmapPointer
                lda bitmapPointer+1
                adc #>characterRam
                sta bitmapPointer+1
                lda bigLine
                asl
                tay
                lda (bitmapPointer),y
                sta bigUpper
                iny
                lda (bitmapPointer),y
                sta bigLower
                ldx #4
_cell           lda #0
                asl bigUpper
                rol
                asl bigUpper
                rol
                asl bigLower
                rol
                asl bigLower
                rol
                ora #quadrantGlyph
                ldy screenColumn
                sta (screenPointer),y
                inc screenColumn
                dex
                bne _cell
                ldy bigIndex
                iny
                dec bigLetters
                bne _letter
                inc bigLine
                lda bigLine
                cmp #4
                bne _line
                rts


; Compare the displayed status with current values and redraw when there is time.
; In: game state and raster position. Out: both status rows.
; Clobbers: A, X, Y.
updateStatus
                lda state
                cmp #matchState
                bne _idle
                lda headStart                 ; Only the start and the end of a lead matter here.
                beq +
                lda #1
+               sta leadActive
                lda lossTime                  ; A loss stays beside the score for a while.
                beq +
                dec lossTime
                beq _redraw
                cmp #lossTicks
                bne +
_redraw         lda #255
                sta statusCache
+               ldx #statusSourceEnd-statusSources-1
_scanStatusCache
                ldy statusSources,x
                lda $00,y
                cmp statusCache,x
                bne _refresh
                dex
                bpl _scanStatusCache
                jmp drawSprintBars
_refresh
        ; A late score update can wait for the next tick.
                lda vicRaster
                cmp #frameRaster
                bcs +
                cmp #statusRefreshDeadline
                bcs _bars
+               ldx #statusSourceEnd-statusSources-1
_saveStatusCache
                ldy statusSources,x
                lda $00,y
                sta statusCache,x
                dex
                bpl _saveStatusCache
                lda statusNames
                bne +
                jsr drawNames
+               jsr drawStatus
_bars           jmp drawSprintBars
_idle           lda #255
                sta statusCache
                sta barCache
                sta barCache+1
                lda #0
                sta statusNames
                rts

statusSources .byte chaser,levelElapsed,score,score+1
              .byte scoreHundreds,scoreHundreds+1,levelIndex,tagNotice
              .byte dareRate,paused,leadActive
statusSourceEnd
statusCache .fill statusSourceEnd-statusSources,255

; Draw the parts of the status rows that stay the same for a whole match.
; In: mode, rival. Out: names, colours and the clock symbol. Clobbers: A, X, Y.
drawNames       inc statusNames
                lda #255                      ; The bars share the lower row.
                sta barCache
                sta barCache+1
                ldx #screenColumns-1
-               lda #spaceGlyph
                sta statusScreen,x
                sta statusScreen+noticeRow*screenColumns,x
                lda playerColours
                cpx #20
                bcc +
                lda playerColours+1
+               sta colourRam,x
                sta colourRam+noticeRow*screenColumns,x
                dex
                bpl -
                ldx #nameLength-1
-               lda playerOneName,x
                sta statusScreen,x
                dex
                bpl -
                jsr pointToOpponentName
                ldy #nameLength-1
-               lda (sourcePointer),y
                sta statusScreen+screenColumns-nameLength,y
                dey
                bpl -
                lda #clockGlyph
                sta statusScreen+clockColumn-1
                lda #whiteColour
                ldx #2
-               sta colourRam+clockColumn-1,x
                dex
                bpl -
                ldx #4
-               sta colourRam+noticeRow*screenColumns+centreColumn,x
                dex
                bpl -
                rts

; Draw scores, the leader's crown, the clock, both roles and the centre notice.
; In: match state. Out: status rows. Clobbers: A, X, Y.
drawStatus      ldx #1
_score          ldy scoreColumn,x
                lda scoreHundreds,x
                ora #"0"
                sta statusScreen,y
                lda score,x
                lsr
                lsr
                lsr
                lsr
                ora #"0"
                sta statusScreen+1,y
                lda score,x
                and #15
                ora #"0"
                sta statusScreen+2,y
                dex
                bpl _score
                lda #spaceGlyph
                sta statusScreen+crownColumnOne
                sta statusScreen+crownColumnTwo
                lda scoreHundreds
                cmp scoreHundreds+1
                bne +
                lda score
                cmp score+1
+               beq _clock
                ldy #crownColumnOne
                bcs +
                ldy #crownColumnTwo
+               lda #crownGlyph
                sta statusScreen,y
                lda #yellowColour
                sta colourRam,y
_clock          ldx #1
_loss           ldy lossColumn,x
                lda #spaceGlyph
                sta statusScreen,y
                sta statusScreen+1,y
                sta statusScreen+2,y
                lda lossTime
                beq +
                cpx lossPlayer
                bne +
                lda #whiteColour
                sta colourRam,y
                sta colourRam+1,y
                sta colourRam+2,y
                lda #"-"
                sta statusScreen,y
                lda lossPoints
                lsr
                lsr
                lsr
                lsr
                ora #"0"
                sta statusScreen+1,y
                lda lossPoints
                and #15
                ora #"0"
                sta statusScreen+2,y
+               dex
                bpl _loss
                lda #levelSeconds
                sec
                sbc levelElapsed
                ldx #"0"
-               cmp #10
                bcc +
                sbc #10
                inx
                bne -
+               ora #"0"
                sta statusScreen+clockColumn+1
                stx statusScreen+clockColumn
                ldx #whiteColour              ; The last seconds of a level turn yellow.
                lda levelElapsed
                cmp #levelSeconds-warningSeconds
                bcc +
                ldx #yellowColour
+               stx colourRam+clockColumn-1
                stx colourRam+clockColumn
                stx colourRam+clockColumn+1

        ; Roles: the chaser's stands out, but turns grey while waiting.
                ldx #1
_role           lda roleColumn,x
                tay
                clc
                adc #6
                sta screenColumn
                lda #whiteColour
                cpx chaser
                bne _roleColour
                lda #lightRedColour
                ldy leadActive
                beq +
                lda #greyColour
+               ldy roleColumn,x
_roleColour
                sta scratchByte
                txa
                pha
                ldx #runnerText-roleTexts
                cmp chaser
                bne +
                ldx #0
+
-               lda roleTexts,x
                sta statusScreen+noticeRow*screenColumns,y
                lda scratchByte
                sta colourRam+noticeRow*screenColumns,y
                inx
                iny
                cpy screenColumn
                bne -
                pla
                tax
        ; The runner's point rate stands beside that player's sprint bar.
                ldy rateColumn,x
                lda #spaceGlyph
                sta statusScreen+noticeRow*screenColumns,y
                sta statusScreen+noticeRow*screenColumns+1,y
                cpx chaser
                beq _nextRole
                lda dareRate
                cmp #2
                bcc _nextRole
                ora #"0"
                sta statusScreen+noticeRow*screenColumns+1,y
                lda #"X"
                sta statusScreen+noticeRow*screenColumns,y
                lda #yellowColour
                sta colourRam+noticeRow*screenColumns,y
                sta colourRam+noticeRow*screenColumns+1,y
_nextRole       dex
                bpl _role

        ; The centre shows one mark per level, or a message.
                lda paused
                beq _running
                ldy #screenColumns-1          ; A halted match uses the whole row.
-               lda pausedText,y
                sta statusScreen+noticeRow*screenColumns,y
                lda #whiteColour
                sta colourRam+noticeRow*screenColumns,y
                dey
                bpl -
                rts
_running        ldy #4
_centre         lda tagNotice
                beq +
                lda tagNoticeText,y
                bne _put
+               lda demo
                beq +
                lda demoNotice,y
                bne _put
+               lda #dotGlyph
                cpy levelIndex
                bcc _put
                lda #starFullGlyph
                cpy levelIndex
                beq _put
                lda #"."
_put            sta statusScreen+noticeRow*screenColumns+centreColumn,y
                dey
                bpl _centre
                rts

; Point at the eight characters of the right-hand player's name.
; In: mode, rival. Out: sourcePointer. Clobbers: A, X, Y.
pointToOpponentName
                lda #<playerTwoName
                ldx #>playerTwoName
                ldy mode
                bne +
                lda rival
                asl
                asl
                asl
                adc #<rivalNames
                pha
                lda #>rivalNames
                adc #0
                tax
                pla
+               sta sourcePointer
                stx sourcePointer+1
                rts

nameLength      = 8
clockColumn     = 19
centreColumn    = 17
crownColumnOne  = 13
crownColumnTwo  = 26
scoreColumn     .byte 9,28
lossColumn      .byte 14,23
roleColumn      .byte 10,24
rateColumn      .byte 7,31
roleTexts       .text "CHASER"
runnerText      .text "RUNNER"
demoNotice      .text "DEMO "
tagNoticeText   .text "TAG! "
playerOneName   .text "PLAYER 1"
playerTwoName   .text "PLAYER 2"
playerColours   .byte greenColour,purpleColour,lightGreyColour ; The last one stands for a draw.

; Draw each player's sprint reserve pixel by pixel in six cells.
; In: player sprint energy. Out: bottom row. Clobbers: A, X, Y.
drawSprintBars  ldx #1
_bar            lda sprintEnergy,x
                cmp barCache,x
                beq _nextBar
                sta barCache,x
                sta scratchByte
                ldy barStart,x
                lda #6
                sta secondScratchByte
_cell           lda scratchByte
                cmp #8
                bcc +
                lda #8
+               ora #barGlyph                 ; The nine glyphs start at a multiple of sixteen.
                sta statusScreen+noticeRow*screenColumns,y
                lda scratchByte
                sec
                sbc #8
                bcs +
                lda #0
+               sta scratchByte
                iny
                dec secondScratchByte
                bne _cell
_nextBar        dex
                bpl _bar
                rts

barStart        .byte 0,34
barCache        .byte 255,255

screenRowLow .for characterRow := 0, characterRow < screenRows, characterRow += 1
        .byte <(statusScreen+characterRow*screenColumns)
        .endfor
screenRowHigh .for characterRow := 0, characterRow < screenRows, characterRow += 1
        .byte >(statusScreen+characterRow*screenColumns)
        .endfor
