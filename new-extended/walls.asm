; Expand the level rectangles into collision tiles and paint the walls.
; The transition spreads clearing and painting across several frames.

mapWidth    = 20
mapHeight    = 11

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

; Select the pending level and start its transition.
; In: pending level index. Out: level prepared and banner drawn.
; Clobbers: A, X, Y.
startLevel
                jsr payTails
                lda nextLevel
                sta levelIndex
                lda #openingHeadStart
                sta headStart
                jsr prepareLevel
                lda #bonusPauseFrames
                sta levelPause
                lda #levelEffect
                jsr startEffect
                jmp levelBanner

; Reset the field, trail cursors and routes for the selected layout.
; In: level index and previous positions. Out: transition initialized.
; Clobbers: A, X, Y.
prepareLevel
                jsr resetGhost
                lda #pauseFrames
                sta levelPause
                lda #0
                sta cutCount
                sta tagNotice
                sta popupTime
                sta catchTime
                sta lossTime
                sta tagArmed
                sta clearIndex
                sta paintLine
                sta goldPositionX
                sta goldPositionX+1
                sta goldPositionX+starSlot
                sta starTime
                sta starSearch
                sta slideFlag
                sta slideFlag+1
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
                beq _colour
                ldx #1
-               jsr spawnSegment
                jsr spawnSegment
                dex
                bpl -
                jmp _count
_colour         jsr colourWalls               ; The banner used the colours until now.
                jmp _count
_ready          jsr placeGold
                lda #0
                sta openingLevel
_count          lda levelPause
                cmp #3
                bcc +
                jsr animateBanner
+               dec levelPause
                rts

; Give the walls light upper and dark lower halves.
; In: level, rival colour. Out: colour RAM below the status row. Clobbers: A, X, Y.
colourWalls     lda levelIndex
                asl
                tax
                lda wallColour+1,x
                cmp playerColours+1           ; Never paint walls in the colour of a serpent.
                bne +
                ldx #0
+               lda wallColour,x
                sta wallShade
                lda wallColour+1,x
                ldx #1
_row            sta scratchByte
                jsr pointToScreenRow
                lda scratchByte
                ldy #screenColumns-1
-               sta (colourPointer),y
                dey
                bpl -
                ldy wallShade                 ; Swap both shades for the next row.
                sta wallShade
                tya
                inx
                cpx #noticeRow
                bne _row
                rts

; Expand the mirrored rows of a layout into a byte-per-tile collision map.
; In: level index. Out: wall map.
; Clobbers: A, X, Y.
buildWallMap
                ldx #0
                txa
-               sta wallMap,x
                inx
                bne -
                ldy levelIndex
                lda layoutOffset,y
                sta layoutIndex
_row            stx rectangleRow
                ldy layoutIndex
                lda layoutRows,y
                sta layoutBits
                lda layoutRows+1,y
                sta layoutBits+1
                iny
                iny
                sty layoutIndex
                ldy mapRow,x                  ; Y runs right from the left edge, X left from the right one.
                lda mapRow+1,x
                tax
                dex
_tile           lsr layoutBits+1
                ror layoutBits
                bcc +
                lda #1
                sta wallMap,y
                sta wallMap,x
+               iny
                stx rectangleIndex
                cpy rectangleIndex
                beq _filled                   ; Both cursors have met in the middle.
                dex
                jmp _tile
_filled         ldx rectangleRow
                inx
                cpx #mapHeight
                bne _row
                rts

layoutOffset    .byte 0,22,44,66,88

; Paint one character-height strip of the bitmap.
; In: next wall row. Out: rendered strip and advanced row index.
; Clobbers: A, X, Y.
paintWallRow
                ldx paintLine
                bne _row
                inc paintLine
                inx
_row            jsr pointToScreenRow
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
                stx savedPlayer
                txa                           ; Odd rows show the upper half of a tile.
                lsr
                lda levelIndex
                rol
                eor #1
                asl
                asl
                asl
                asl
                tay
                ldx #0
-               lda wallPatterns,y
                sta wallPattern,x
                iny
                inx
                cpx #16
                bne -
                ldy #0
                ldx #mapWidth
_tile           stx rectangleIndex
                ldx rectangleRow
                lda wallMap,x
                beq _skip
        .for offset := 0, offset < 16, offset += 1 ; The left cell, then the right one.
                lda wallPattern+(offset & 7)*2+(offset >> 3)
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
                beq +
                jmp _tile
+               ldx savedPlayer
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
; The five arenas of the current match, chosen by loadArenas.
levelCount      = 5
layoutRows      .fill levelCount*2*mapHeight,0 ; Mirrored rows.
wallPatterns    .fill levelCount*32,0         ; Four cells per arena.
wallColour      .fill levelCount*2,0          ; Dark and light shade.
layoutNames     .fill levelCount*8,0

