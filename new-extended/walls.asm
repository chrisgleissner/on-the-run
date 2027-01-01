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

; Reset the field, trail cursors and routes for the selected layout.
; In: level index and previous positions. Out: transition initialized.
; Clobbers: A, X, Y.
prepareLevel
                lda musicOn
                beq +
                jsr holdMusic                 ; No note may hang while the next song is unpacked.
+               jsr clearBanner               ; The last banner must not show again before the new one is drawn.
                jsr resetGhost
                lda #0
                sta vicSpriteEnable           ; The banner's bank has other sprite pointers.
                lda #pauseFrames
                ldy demo
                beq +
                lda #demoPauseFrames
+               sta levelPause
                lda #0
                sta bannerSkipped
                sta burstTime
                sta starFlight
                sta cutCount
                sta popupTime
                sta catchTime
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
                ldx #windowCount-1
-               sta windowRight,x
                dex
                bpl -
                ldx #1
_resetPlayerTrail
                lda #0
                sta visibleLength,x
                sta trailDistance,x
                jsr wholeStamp
                lda trailOwner,x
                sta trailHead,x
                sta trailTail,x
                dex
                bpl _resetPlayerTrail
                jsr resetComputerRoutes
                jsr blackenField              ; The arenas are unpacked to the bitmap.
                jsr selectArena
                lda roundIndex
-               cmp #levelSongs
                bcc +
                sbc #levelSongs
                bcs -
+               tax
                jsr selectSong
                jsr buildWallMap
                jmp relocateSerpents

; Clear, paint or seed a slice of the next field.
; In: level transition state. Out: advanced transition.
; Clobbers: A, X, Y.
levelFrame      lda newStick
                and #stickFire
                beq +
                sta bannerSkipped
+               lda clearIndex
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
_seed           lda bannerSkipped
                beq +
                lda levelPause
                cmp #skippedFrames
                bcc +
                lda #skippedFrames            ; Enough ticks for the opening trails.
                sta levelPause
+               lda levelPause
                cmp #2
                bcc _ready
                beq _black
                ldx #1
-               jsr spawnSegment
                jsr spawnSegment
                dex
                bpl -
                jmp _count
_black          jsr blackenField              ; The banner used the colours until now.
                jsr relightSerpents
                jsr blackenField
                jmp _count
_ready          lda #0
                sta revealColumn
                jsr placeGold
                lda #0
                sta openingLevel
_count          lda levelPause
                cmp #3
                bcc +
                jsr animateBanner
+               dec levelPause
                rts

; Expand the mirrored rows of a layout into a byte-per-tile collision map.
; In: arenaRows. Out: wall map.
; Clobbers: A, X, Y.
buildWallMap
                ldx #0
                txa
-               sta wallMap,x
                inx
                bne -
                stx layoutIndex
_row            stx rectangleRow
                ldy layoutIndex
                lda arenaRows,y
                sta layoutBits
                lda arenaRows+1,y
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

fieldRowLow .for characterRow := 0, characterRow < 25, characterRow += 1
        .byte <(fieldBitmap+320*characterRow)
        .endfor
fieldRowHigh .for characterRow := 0, characterRow < 25, characterRow += 1
        .byte >(fieldBitmap+320*characterRow)
        .endfor
mapRow  .for tileRow := 0, tileRow <= mapHeight, tileRow += 1
        .byte tileRow*mapWidth
        .endfor
