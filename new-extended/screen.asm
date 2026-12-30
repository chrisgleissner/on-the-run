; Draw the character screens, status row, menus and banners.
; The bitmap playfield is drawn separately.

; Find the character and colour addresses for a screen row.
; In: X row index. Out: both row pointers.
; Clobbers: A.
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

; Clear the two text screens and initialize colour RAM.
; In: none. Out: blank screens and disabled sprites.
; Clobbers: A, X.
clearTextScreens
                lda #statusVicMemory
                sta vicMemory
                ldx #0
                stx vicSpritePriority
                stx vicSpriteEnable
_clearFullPages
                lda #spaceGlyph
                sta statusScreen,x
                sta statusScreen+$100,x
                sta statusScreen+$200,x
                sta bannerScreen,x
                sta bannerScreen+$100,x
                sta bannerScreen+$200,x
                lda #greyColour
                sta colourRam,x
                sta colourRam+$100,x
                sta colourRam+$200,x
                inx
                bne _clearFullPages
_clearPartialPage
                lda #spaceGlyph
                sta statusScreen+$300,x
                sta bannerScreen+$300,x
                lda #greyColour
                sta colourRam+$300,x
                inx
                cpx #232
                bne _clearPartialPage
                rts

; A/Y point to a length-prefixed string.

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

        .include "title.asm"

; Compare the displayed status with current values and redraw when there is time.
; In: game state and raster position. Out: status, announcements and sprint bars.
; Clobbers: A, X, Y.
updateStatus
                lda state
                cmp #matchState
                bne _idle
                ldx #9
_scanStatusCache
                lda statusSources,x
                tay
                lda $00,y
                cmp statusCache,x
                bne _refresh
                dex
                bpl _scanStatusCache
                jmp drawSprintBars
_refresh
        ; A late score update can wait for the next score row.
                lda vicRaster
                cmp #frameRaster
                bcs +
                cmp #statusRefreshDeadline
                bcc +
                jmp drawSprintBars
+               ldx #9
_saveStatusCache
                lda statusSources,x
                tay
                lda $00,y
                sta statusCache,x
                dex
                bpl _saveStatusCache
                jsr drawStatus
                jmp drawSprintBars
_idle           lda #255
                sta statusCache
                sta barCache
                sta barCache+1
                rts

statusSources .byte chaser,levelElapsed,mode,score,score+1
              .byte scoreHundreds,scoreHundreds+1,openingLevel,levelIndex,tagNotice
statusCache .fill 10,255

; Draw names, scores, chaser marker and time remaining.
; In: match state. Out: status row mirrored to the banner screen.
; Clobbers: A, X, Y.
drawStatus      lda state
                cmp #matchState
                beq +
                rts
+               ldx #39
_clearStatusRow
                lda #spaceGlyph
                sta statusScreen,x
                lda #whiteColour
                sta colourRam,x
                dex
                bpl _clearStatusRow
                ldx #0
                jsr pointToScreenRow
                stx screenColumn
                lda #<playerOneText
                ldy #>playerOneText
                jsr printScreenText
                lda #28
                sta screenColumn
                lda mode
                cmp #twoPlayerMode
                beq +
                lda #<nameComputer
                ldy #>nameComputer
                bne ++
+               lda #<playerTwoText
                ldy #>playerTwoText
+               jsr printScreenText
                ldx #1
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
                ldy nameEnd,x
                lda playerColourStatus,x
                sta scratchByte
                lda #12
                sta secondScratchByte
-               lda scratchByte
                sta colourRam,y
                dey
                dec secondScratchByte
                bne -
                dex
                bpl _score
                ldx chaser
                lda roleColumn,x
                sta screenColumn
                tay
                lda #10
                ldx #6
-               sta colourRam,y
                iny
                dex
                bne -
                lda #<chaserText
                ldy #>chaserText
                jsr printScreenText
                lda #levelSeconds
                sec
                sbc levelElapsed
                ldx #"0"
-               cmp #10
                bcc +
                sbc #10
                inx
                bne -
+               pha
                txa
                ldy chaser
                ldx clockColumn,y
                sta statusScreen,x
                pla
                ora #"0"
                sta statusScreen+1,x
                ldx #39
-               lda statusScreen,x
                sta bannerScreen,x
                dex
                bpl -

; Mirror LEVEL and TAG in the bottom HUD row.
drawNotice      ldy #6
_level          lda levelNotice,y
                cpy #6
                bne +
                lda levelIndex
                clc
                adc #"1"
+               sta statusScreen+noticeRow*screenColumns+16,y
                sta bannerScreen+noticeRow*screenColumns+16,y
                lda #whiteColour
                sta colourRam+noticeRow*screenColumns+16,y
                dey
                bpl _level
                ldy #2
_tag            lda #spaceGlyph
                ldx tagNotice
                beq +
                lda tagNoticeText,y
+               sta statusScreen+noticeRow*screenColumns+28,y
                sta bannerScreen+noticeRow*screenColumns+28,y
                lda #whiteColour
                sta colourRam+noticeRow*screenColumns+28,y
                dey
                bpl _tag
                rts
levelNotice     .text "LEVEL 1"
tagNoticeText   .text "TAG"

; Draw each player's sprint reserve in six cells.
; In: player sprint energy. Out: bottom row on both screens.
; Clobbers: A, X, Y.
drawSprintBars  ldx #1
_bar            lda sprintEnergy,x
                and #$f8
                cmp barCache,x
                beq _nextBar
                sta barCache,x
                ldy barStart,x
                lda #8
                sta secondScratchByte
_drawEnergyCell
                lda sprintEnergy,x
                cmp secondScratchByte
                lda #spaceGlyph
                bcc +
                lda #sprintBarGlyph
+               sta statusScreen+noticeRow*screenColumns,y
                sta bannerScreen+noticeRow*screenColumns,y
                lda playerColourStatus,x
                sta colourRam+noticeRow*screenColumns,y
                iny
                lda secondScratchByte
                clc
                adc #8
                sta secondScratchByte
                cmp #56
                bne _drawEnergyCell
_nextBar        dex
                bpl _bar
                rts

barStart        .byte 0,34
barCache        .byte 255,255

; An alternate character page blanks the field while a message is up.
; Colours are shared with the main screen, while character codes are separate.
bannerRow = 10
bannerWidth = 27

; Draw a five-row bitmap-letter message on the alternate text screen.
; In: A/Y art address low/high, X column. Out: banner rows on alternate screen.
; Clobbers: A, X, Y.
showBanner
                sta sourcePointer
                sty sourcePointer+1
                stx screenColumn
                ldx #bannerRow
                lda #0
                sta secondScratchByte
_row            jsr pointToScreenRow
                lda screenPointer+1
                clc
                adc #>(bannerScreen-statusScreen)
                sta screenPointer+1
                ldy #6
                lda #spaceGlyph
-               sta (screenPointer),y
                iny
                cpy #6+bannerWidth
                bne -
                ldy #0
_width          lda (sourcePointer),y
                beq _endrow
                sty scratchByte
                pha
                tya
                clc
                adc screenColumn
                tay
                pla
                cmp #"#"
                bne _space
                lda #solidGlyph
                bne _tile                     ; The solid glyph makes this branch unconditional.
_space          lda #spaceGlyph
_tile           sta (screenPointer),y
                ldy scratchByte
                iny
                bne _width
_endrow         tya
                sec
                adc sourcePointer
                sta sourcePointer
                bcc +
                inc sourcePointer+1
+               inx
                cpx #bannerRow+5
                bne _row
                rts

; Draw the winner or draw and both final scores.
; In: match scores and mode. Out: result screen.
; Clobbers: A, X, Y.
showResult      lda #resultDelay
                sta resultTicks
                lda #resultState
                sta state
                lda #0
                sta vicSpriteEnable
                ldx #39
-               lda #spaceGlyph
                sta statusScreen,x
                sta statusScreen+noticeRow*screenColumns,x
                dex
                bpl -
                ldx #12
                jsr pointToScreenRow
                lda #13
                sta screenColumn
                lda scoreHundreds
                cmp scoreHundreds+1
                bne +
                lda score
                cmp score+1
+
                bcc _second
                beq _draw
                lda #<playerOneWins
                ldy #>playerOneWins
                bne _show
_second         lda mode
                cmp #twoPlayerMode
                beq +
                lda #<winComputer
                ldy #>winComputer
                bne _show
+               lda #<playerTwoWins
                ldy #>playerTwoWins
                bne _show
_draw           lda #<drawText
                ldy #>drawText
_show           jsr printScreenText
                ldx #0
_scores         stx screenRow
                txa
                clc
                adc #15
                tax
                jsr pointToScreenRow
                lda #14
                sta screenColumn
                ldx screenRow
                beq _firstName
                lda mode
                cmp #twoPlayerMode
                beq _secondName
                lda #<nameComputer
                ldy #>nameComputer
                bne _name
_firstName
                lda #<playerOneText
                ldy #>playerOneText
                bne _name
_secondName
                lda #<playerTwoText
                ldy #>playerTwoText
_name           jsr printScreenText
                ldx screenRow
                ldy #23
                lda scoreHundreds,x
                ora #"0"
                sta (screenPointer),y
                iny
                lda score,x
                lsr
                lsr
                lsr
                lsr
                ora #"0"
                sta (screenPointer),y
                iny
                lda score,x
                and #15
                ora #"0"
                sta (screenPointer),y
                lda playerColourStatus,x
-               sta (colourPointer),y
                dey
                cpy #13
                bne -
                inx
                cpx #2
                bne _scores
                ldx #20
                jsr pointToScreenRow
                lda #15
                sta screenColumn
                lda #<pressFire
                ldy #>pressFire
                jmp printScreenText

screenRowLow .for characterRow := 0, characterRow < screenRows, characterRow += 1
        .byte <(statusScreen+characterRow*screenColumns)
        .endfor
screenRowHigh .for characterRow := 0, characterRow < screenRows, characterRow += 1
        .byte >(statusScreen+characterRow*screenColumns)
        .endfor
scoreColumn .byte 9,37
nameEnd .byte 11,39
roleColumn .byte 13,21
clockColumn .byte 20,18
playerColourStatus .byte 5,4
playerOneText   .ptext "PLAYER 1"
playerTwoText   .ptext "PLAYER 2"
nameComputer .ptext "COMPUTER"
chaserText  .ptext "CHASER"
playerOneWins    .ptext "PLAYER 1 WINS"
playerTwoWins    .ptext "PLAYER 2 WINS"
winComputer  .ptext "COMPUTER WINS"
drawText    .ptext "     DRAW"
easyText    .ptext "EASY"
mediumText  .ptext "MEDIUM"
hardText    .ptext "HARD"
twoPlayerText     .ptext "2 PLAYERS"
menuTextLow  .byte <easyText,<mediumText,<hardText,<twoPlayerText
menuTextHigh  .byte >easyText,>mediumText,>hardText,>twoPlayerText
menuColourLo .for characterRow := 12, characterRow < 16, characterRow += 1
        .byte <(colourRam+characterRow*screenColumns+15)
        .endfor
menuColourHi .for characterRow := 12, characterRow < 16, characterRow += 1
        .byte >(colourRam+characterRow*screenColumns+15)
        .endfor

helpColumn .byte 4,5,5,8,14,2
helpLo  .byte <help1,<help2,<help3,<help4,<help5,<help6
helpHi  .byte >help1,>help2,>help3,>help4,>help5,>help6
help1   .ptext "GOLD: 5 POINTS AND A LONGER TAIL"
help2   .ptext "CHASER TAGS THE RUNNER'S HEAD"
help3   .ptext "CHASER BITES OFF TAILS TO GROW"
help4   .ptext "LONG TAILS TIRE SOONER"
help5   .ptext "FIRE: SPRINT"
help6   .ptext "LVL 3+ GHOST: 1S FREEZE, SPRINT DRAIN"
pressFire .ptext "PRESS FIRE"
        .include "logo.asm"
