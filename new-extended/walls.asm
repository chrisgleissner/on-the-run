; Expand the level rectangles into collision tiles and paint the walls.
; The transition spreads clearing and painting across several frames.

mapWidth    = 20
mapHeight    = 11
wallMap = $c100

; Test the outer wall cells touched by a proposed head position.
; In: target coordinates, X player. Out: carry set if clear.
; Clobbers: A, Y.
headClearsWalls
                stx savedPlayer
                lda targetX
                sec
                sbc #headWallRadiusX
                lsr
                lsr
                lsr
                sta wallLeft
                lda targetX
                clc
                adc #headWallRadiusX
                lsr
                lsr
                lsr
                sta wallRight
                lda targetY
                sec
                sbc #wallMapTop+headWallTop   ; Top edge relative to map origin.
                lsr
                lsr
                lsr
                tax
                jsr testWallRow
                bne _blocked
                lda targetY
                sec
                sbc #wallMapTop-headWallBottom; Bottom edge relative to map origin.
                lsr
                lsr
                lsr
                tax
                jsr testWallRow
                bne _blocked
                ldx savedPlayer
                sec
                rts
_blocked        ldx savedPlayer
                clc
                rts

; Test both boundary columns of one wall-map row.
; In: X tile row and cached left/right columns. Out: A occupancy, Z set if both clear.
; Clobbers: A, Y.
testWallRow     lda mapRow,x
                clc
                adc wallLeft
                tay
                lda wallMap,y
                bne _done
                lda mapRow,x
                clc
                adc wallRight
                tay
                lda wallMap,y
_done           rts

; The diamond's entire 3-by-3 neighbourhood must be clear.

; Check the walls around a candidate gold site.
; In: screen row and column. Out: carry set if clear.
; Clobbers: A, X, Y.
goldPositionFits
                lda screenColumn
                sec
                sbc #1
                lsr
                sta wallLeft
                lda screenColumn
                clc
                adc #1
                lsr
                sta wallRight
                lda screenRow
                sec
                sbc #2
                lsr
                tax
                jsr testWallRow
                bne _blocked
                lda screenRow
                lsr
                tax
                jsr testWallRow
                bne _blocked
                sec
                rts
_blocked        clc
                rts

; Select the pending level and start its transition.
; In: pending level index. Out: level prepared and banner drawn.
; Clobbers: A, X, Y.
startLevel
                lda nextLevel
                sta levelIndex
                lda #openingHeadStart
                sta headStart
                jsr prepareLevel

; Draw LEVEL and its one-based numeral.
; In: current level index. Out: alternate screen banner.
; Clobbers: A, X, Y.
levelBanner
                ldx #7
                lda #<levelArt
                ldy #>levelArt
                jsr showBanner
        ; Leave two complete blank columns between the word and numeral.
                lda levelIndex
                asl
                asl
                clc
                adc levelIndex
                sta scratchByte
                ldx #bannerRow
_digit          jsr pointToScreenRow
                lda screenPointer+1
                clc
                adc #>(bannerScreen-statusScreen)
                sta screenPointer+1
                ldy scratchByte
                lda digits,y
                sta secondScratchByte
                ldy #levelDigitColumn
_drawDigitCell  lsr secondScratchByte
                lda #spaceGlyph
                bcc +
                lda #solidGlyph
+               sta (screenPointer),y
                iny
                cpy #levelDigitColumn+levelDigitWidth
                bne _drawDigitCell
                inc scratchByte
                inx
                cpx #bannerRow+5
                bne _digit
                rts

; Reset the field, trail cursors and routes for the selected layout.
; In: level index and previous positions. Out: transition initialized.
; Clobbers: A, X, Y.
prepareLevel
                lda #pauseFrames
                sta levelPause
                lda #0
                sta cutCount
                sta tagNotice
                sta tagArmed
                sta clearIndex
                sta paintLine
                sta goldPositionX
                sta goldPositionX+1
                ldx #1
_resetPlayerTrail
                lda #0
                sta visibleLength,x
                sta trailDistance,x
                lda trailOwner,x
                sta trailHead,x
                sta trailTail,x
                dex
                bpl _resetPlayerTrail
                jsr resetComputerRoutes
                jsr buildWallMap
                jmp relocateSerpents

; Clear, paint or seed a slice of the next field.
; In: level transition state. Out: advanced transition.
; Clobbers: A, X, Y.
levelFrame
                lda clearIndex
                cmp #clearPageEnd-clearPageTable
                bcs _paint
                jsr clearFieldSlice
                jmp _count
_paint          lda paintLine
                cmp #fieldLastRow
                bcs _seed
                ldx #wallRowsPerTick
                stx levelBudget
_paintNextWallRow
                jsr paintWallRow
                dec levelBudget
                beq _count
                lda paintLine
                cmp #fieldLastRow
                bcc _paintNextWallRow
                bcs _count
_seed           lda levelPause
                cmp #2
                bcc _ready
                ldx #1
-               jsr spawnSegment
                jsr spawnSegment
                dex
                bpl -
                jmp _count
_ready          jsr placeGold
                lda #0
                sta openingLevel
_count          dec levelPause
                rts

; For each rectangle, the lists hold inclusive tile coordinates.

; Expand the level rectangles into a byte-per-tile collision map.
; In: level index. Out: wall map.
; Clobbers: A, X, Y.
buildWallMap
                ldx #0
                txa
-               sta wallMap,x
                inx
                bne -
                ldx levelIndex
                lda levelStart,x
                sta rectangleIndex
_rect           ldx rectangleIndex
                lda rectX1,x
                bmi _done
                lda rectY1,x
                sta rectangleRow
_row            ldy rectangleRow
                lda mapRow,y
                clc
                adc rectX1,x
                tay
                lda rectX2,x
                sec
                sbc rectX1,x
                tax
                lda #1
-               sta wallMap,y
                iny
                dex
                bpl -
                ldx rectangleIndex
                inc rectangleRow
                lda rectY2,x
                cmp rectangleRow
                bcs _row
                inc rectangleIndex
                bne _rect
_done           rts

; Paint one character-height strip of the bitmap.
; In: next wall row. Out: rendered strip and advanced row index.
; Clobbers: A, X, Y.
paintWallRow
                ldx paintLine
                bne _row
                inc paintLine
                inx
_row            jsr pointToScreenRow
                ldy #screenColumns-1
_clearWallTextRow
                lda #greyColour
                sta (colourPointer),y
                lda #spaceGlyph
                sta (screenPointer),y
                dey
                bpl _clearWallTextRow
                lda fieldRowLow,x
                sta bitmapPointer
                lda fieldRowHigh,x
                sta bitmapPointer+1
                txa
                sec
                sbc #1
                lsr
                tay
                lda mapRow,y
                sta rectangleRow
                ldy #0
                stx savedPlayer
                ldx #mapWidth
_tile           stx rectangleIndex
                ldx rectangleRow
                lda wallMap,x
                beq _skip
                lda #255
        .for offset := 0, offset < 16, offset += 1
                sta (bitmapPointer),y
                iny
        .endfor
                jmp _next
_skip           tya
                clc
                adc #16
                tay
_next           inc rectangleRow
                cpy #0
                bne +
                inc bitmapPointer+1
+               ldx rectangleIndex
                dex
                bne _tile
                ldx savedPlayer
                inc paintLine
                rts

fieldRowLow .for characterRow := 0, characterRow < 25, characterRow += 1
        .byte <(fieldBitmap+320*characterRow)
        .endfor
fieldRowHigh .for characterRow := 0, characterRow < 25, characterRow += 1
        .byte >(fieldBitmap+320*characterRow)
        .endfor
mapRow  .for tileRow := 0, tileRow <= mapHeight, tileRow += 1
        .byte tileRow*mapWidth
        .endfor
levelTimes .byte secondLevelTime,thirdLevelTime,fourthLevelTime,fifthLevelTime,255
levelStart .byte 0,4,9,15,22
rectX1 .byte  7,11,16,255,  5,12, 3,16,255,  5,9,13, 2,17,255,  3,7,12,15,2,17,255,  3,8,11,15,5,2,17,255
rectX2 .byte  8,12,17,  0,  7,14, 3,16,  0,  6,10,14,2,17,  0,  4,8,13,16,2,17,  0,  4,9,12,16,6,2,17,0
rectY1 .byte  5, 5, 7,  0,  4, 7, 7, 3,  0,  4, 6, 4,6, 7,  0,  3,6, 6, 3,7, 7,  0,  3,4, 6, 4,8,7, 7,0
rectY2 .byte  5, 5, 7,  0,  5, 8, 8, 4,  0,  5, 7, 5,7, 8,  0,  4,7, 7, 4,8, 8,  0,  5,5, 7, 5,8,8, 8,0

levelArt
        .null "#   ### # # ### #  "
        .null "#   #   # # #   #  "
        .null "#   ##  # # ##  #  "
        .null "#   #   # # #   #  "
        .null "### ###  #  ### ###"
digits  .byte 2,3,2,2,7, 7,4,7,1,7, 7,4,6,4,7, 5,5,7,4,4, 7,1,7,4,7
savedPlayer  .byte 0
wallLeft .byte 0
wallRight .byte 0
rectangleIndex    .byte 0
rectangleRow .byte 0
levelBudget .byte 0
