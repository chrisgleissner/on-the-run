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
                lda catchTime                 ; The notice of a decided turn keeps the lower row.
                bne _return
                lda levelPause                ; The screen before a round stays empty but for its few words.
                beq +
                lda paused
                beq _hide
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

_return         rts
_hide           lda #hiddenMark
                cmp statusCache
                beq _return
                sta statusCache
                ldx #screenColumns-1
                lda #spaceGlyph
-               sta statusScreen,x
                sta statusScreen+noticeRow*screenColumns,x
                dex
                bpl -
                lda #0                        ; Draw it all again when play begins.
                sta statusNames
                rts
hiddenMark      = 254                         ; No chaser has this number.

statusSources .byte chaser,levelElapsed,score,score+1
              .byte scoreHundreds,scoreHundreds+1,lives,paused,leadActive,turnLimit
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

; Draw the clock, both roles and the centre: lives, or the round of two people.
; In: match state. Out: status rows. Clobbers: A, X, Y.
drawStatus      jsr drawScores
                lda turnLimit
                sec
                sbc levelElapsed
                ldy #whiteColour              ; The last seconds turn yellow.
                cmp #warningSeconds+1
                bcs +
                ldy #yellowColour
+               sty colourRam+clockColumn-1
                sty colourRam+clockColumn
                sty colourRam+clockColumn+1
                ldx #"0"
-               cmp #10
                bcc +
                sbc #10
                inx
                bne -
+               ora #"0"
                sta statusScreen+clockColumn+1
                stx statusScreen+clockColumn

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
                dex
                bpl _role

                lda paused
                beq _running
                ldy #screenColumns-1          ; A halted match uses the whole row.
-               lda pauseText,y
                sta statusScreen+noticeRow*screenColumns,y
                lda #whiteColour
                sta colourRam+noticeRow*screenColumns,y
                dey
                bpl -
                rts
_running        lda demo
                beq _lives
                ldy #4
-               lda demoNotice,y
                sta statusScreen+noticeRow*screenColumns+centreColumn,y
                dey
                bpl -
                rts
_lives          lda mode
                bne _round
                ldx #startLives-1
-               lda #heartGlyph
                cpx lives
                bcc +
                lda #dotGlyph
+               sta statusScreen+noticeRow*screenColumns+centreColumn+1,x
                lda #lightRedColour
                sta colourRam+noticeRow*screenColumns+centreColumn+1,x
                dex
                bpl -
                rts
_round          ldx #centreColumn-screenColumns+noticeRow*0+40
                ldy #0
                jsr putRound
                lda #"/"
                sta statusScreen+noticeRow*screenColumns+centreColumn+2
                lda #"1"
                sta statusScreen+noticeRow*screenColumns+centreColumn+3
                lda #"0"
                sta statusScreen+noticeRow*screenColumns+centreColumn+4
                rts

; Write the round into the centre of the lower row. Clobbers: A.
putRound        lda round
                lsr
                lsr
                lsr
                lsr
                beq +
                ora #"0"
                sta statusScreen+noticeRow*screenColumns+centreColumn
+               lda round
                and #15
                ora #"0"
                sta statusScreen+noticeRow*screenColumns+centreColumn+1
                rts

; Draw the scores, and the crown of the leader when two people play. Against the computer the
; right-hand side shows the round instead. Clobbers: A, X, Y.
drawScores      ldx #0
                jsr drawScore
                lda mode
                bne _two
                lda round
                lsr
                lsr
                lsr
                lsr
                beq +
                ora #"0"
                sta statusScreen+roundColumn+6
+               lda round
                and #15
                ora #"0"
                sta statusScreen+roundColumn+7
                ldx #5
-               lda roundText,x
                sta statusScreen+roundColumn,x
                lda #whiteColour
                sta colourRam+roundColumn,x
                sta colourRam+roundColumn+2,x
                dex
                bpl -
                lda hall+hallScore            ; The crown goes to whoever passes the best score.
                cmp scoreHundreds
                bne +
                lda hall+hallScore+1
                cmp score
+               lda #spaceGlyph
                bcs +
                lda #crownGlyph
+               sta statusScreen+crownColumnOne
                lda #yellowColour
                sta colourRam+crownColumnOne
                rts
_two            inx
                jsr drawScore
                lda #spaceGlyph
                sta statusScreen+crownColumnOne
                sta statusScreen+crownColumnTwo
                lda scoreHundreds
                cmp scoreHundreds+1
                bne +
                lda score
                cmp score+1
+               beq _done
                ldy #crownColumnOne
                bcs +
                ldy #crownColumnTwo
+               lda #crownGlyph
                sta statusScreen,y
                lda #yellowColour
                sta colourRam,y
_done           rts

; Write a score of five digits without leading zeros. In: X player. Clobbers: A, Y; X preserved.
drawScore       ldy scoreColumn,x
                lda #0
                sta scratchByte
                lda scoreHundreds,x
                jsr _pair
                lda score,x
                jsr _pair
                lda #"0"                      ; Points come in tens.
                sta statusScreen,y
                rts
_pair           pha
                lsr
                lsr
                lsr
                lsr
                jsr _digit
                pla
                and #15
_digit          bne +
                cmp scratchByte
                bne +
                lda #spaceGlyph
                bne _put
+               inc scratchByte
                ora #"0"
_put            sta statusScreen,y
                iny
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
crownColumnOne  = 15
crownColumnTwo  = 24
roundColumn     = 23
scoreColumn     .byte 9,26
roleColumn      .byte 10,24
roleTexts       .text "CHASER"
runnerText      .text "RUNNER"
demoNotice      .text "DEMO "
roundText       .text "ROUND "
        ; Forty characters for the lowest row of a halted match.
pauseText       .text " PAUSED  FIRE: PLAY ON  RUN/STOP: QUIT  "
playerOneName   .text "PLAYER 1"
playerTwoName   .text "PLAYER 2"
playerColours   .byte greenColour,purpleColour,lightGreyColour ; The last one stands for a draw.

; Draw each player's sprint reserve pixel by pixel in six cells.
; In: player sprint energy. Out: bottom row. Clobbers: A, X, Y.
drawSprintBars  lda paused                    ; The words of a halted match cover the bars. Play draws them again.
                bne _done
                ldx #1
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
_done           rts

barStart        .byte 0,34
barCache        .byte 255,255

screenRowLow .for characterRow := 0, characterRow < screenRows, characterRow += 1
        .byte <(statusScreen+characterRow*screenColumns)
        .endfor
screenRowHigh .for characterRow := 0, characterRow < screenRows, characterRow += 1
        .byte >(statusScreen+characterRow*screenColumns)
        .endfor
