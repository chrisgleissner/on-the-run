; Store trail samples in two circular buffers and draw them on the shared bitmap.
; A count of up to three stamps per pixel and player preserves pixels when stamp shapes overlap.

spawnX .byte 39,116
spawnY .byte 12,12
spawnDirection .byte 253,3
trailOwner .byte 0,128

; Append a segment behind the head during a level transition.
; In: X player. Out: new stamped segment unless target length reached.
; Clobbers: A, Y.
spawnSegment
                lda #minimumLength
                ldy openingLevel
                beq +
                lda #initialLength
+               cmp visibleLength,x
                beq _done
                ldy trailTail,x
                lda visibleLength,x
                beq _first
                dey
                tya
                and #trailMask
                ora trailOwner,x
                sta stampIndex
                ldy trailTail,x
                lda trailX,y
                ldy stampIndex
                clc
                adc spawnDirection,x
                jmp _place
_first          lda playerX,x
_place          sta targetX
                sta trailX,y
                lda playerY,x
                sta targetY
                sta trailY,y
                sty trailTail,x
                inc visibleLength,x
                jmp countSegment              ; drawOpening shows them all at once.
_done           rts

; Raise the target trail length up to its cap.
; In: A segment count, X player. Out: updated target length.
; Clobbers: A.
growSerpent     clc
                adc serpentLength,x
                cmp #maximumLength+1
                bcc +
                lda #maximumLength
+               sta serpentLength,x
                rts

; Sample the trail once the movement-distance threshold is reached.
; In: X player and previous position. Out: updated distance and trail.
; Clobbers: A, Y.
advanceTrail
                lda playerX,x
                cmp previousX
                beq _vertical
                lda playerY,x
                cmp previousY
                beq _straight
                lda #3
                bne _distance
_vertical
                lda playerY,x
                cmp previousY
                beq _done
_straight
                lda #2
_distance
                clc
                adc trailDistance,x
                cmp #trailSampleDistance
                bcs _sample
                sta trailDistance,x
                jmp trimTail
_done           rts
_sample         sbc #trailSampleDistance
                sta trailDistance,x
                inc visibleLength,x           ; shrinkTail takes the last stamp away in the next tick.
                ldy trailHead,x
                jsr nextTrailIndex
                sty trailHead,x
                lda playerX,x
                sta trailX,y
                sta targetX
                lda playerY,x
                sta trailY,y
                sta targetY

; Draw a whole stamp and light the cells it touches. In: X owner, Y ring index, target. Clobbers: A.
drawSegment     jsr lightCells
countSegment    stx drawSlot
                lda #1
                sta coverageDelta
                lda #stampWidth
                sta rectWidth
                lda #stampHeight
                sta rectHeight
                lda targetX
                sec
                sbc #stampLeft
                sta rectX
                lda targetY
                sec
                sbc #stampTop
                sta rectY
                jmp changeRectangle

; Take the last stamp away once the trail is longer than it may be. Drawing and erasing fall on different
; ticks, which keeps both serpents within the time of one frame.
; In: X owner. Clobbers: A, Y.
shrinkTail      lda serpentLength,x
                cmp visibleLength,x
                bcs _done
                ldy trailTail,x
                stx restSlot
                jsr eraseSegment
                jsr nextTrailIndex
                sty trailTail,x
                dec visibleLength,x
_done           rts

; Advance a circular index without changing owners.
; In: Y combined ring index, X owner. Out: Y next combined index.
; Clobbers: A, Y.
nextTrailIndex
                iny
                tya
                and #trailMask
                ora trailOwner,x
                tay
                rts

; Remove the oldest cut stamps first. Even with both players following a
; closed path, new samples cannot overtake the removal cursor in the ring.

; Retire one cut stamp from the bitmap per active tick.
; In: pending cut state. Out: advanced erase cursor and remaining count.
; Clobbers: A, X, Y.
eraseCut
                lda cutCount
                beq _done
                ldx cutPlayer
                ldy cutTail
                lda #cutSlot
                sta restSlot
                jsr eraseSegment
                jsr nextTrailIndex
                sty cutTail
                dec cutCount
_done           rts

; A stamp is a block of four by three pixels. Stamps follow each other at three units, so they join to an
; even band. Between two samples the last stamp loses a column or a row per unit, so the tail follows as
; smoothly as the head. What is left of a stamp at the end is kept for both serpents and for a cut tail.
stampWidth      = 4
stampHeight     = 3
stampLeft       = 2                           ; From the sample to the first column and row.
stampTop        = 1
cutSlot         = 2

; Remove what is left of the last stamp. In: X owner, Y ring index, restSlot. Out: the slot is whole again.
; Clobbers: A.
eraseSegment    lda trailX,y
                sta targetX
                lda trailY,y
                sta targetY
                lda #0
                sta nearKnown
                lda #255
                sta coverageDelta
                stx savedOwner
                ldx restSlot
                inx
                inx
                stx drawSlot
                dex
                dex
                lda restWidth,x
                sta rectWidth
                lda restHeight,x
                sta rectHeight
                jsr restCorner
                jsr wholeStamp
                ldx savedOwner
                lda rectWidth
                beq +
                lda rectHeight
                beq +
                jsr changeRectangle
+               jmp darkenCells

; In: X slot, target. Out: rectX, rectY at the corner of the rest. Clobbers: A.
restCorner      lda targetX
                sec
                sbc #stampLeft
                clc
                adc restLeft,x
                sta rectX
                lda targetY
                sec
                sbc #stampTop
                clc
                adc restTop,x
                sta rectY
                rts

; In: X slot. Out: its stamp is whole. Clobbers: A.
wholeStamp      lda #0
                sta restLeft,x
                sta restTop,x
                lda #stampWidth
                sta restWidth,x
                lda #stampHeight
                sta restHeight,x
                rts

; A bite or a catch cuts the trail: the cut part starts with what is left of the old last stamp.
; In: X owner. Clobbers: A.
cutRest         lda restLeft,x
                sta restLeft+cutSlot
                lda restTop,x
                sta restTop+cutSlot
                lda restWidth,x
                sta restWidth+cutSlot
                lda restHeight,x
                sta restHeight+cutSlot
                jmp wholeStamp

; Draw the end of the tail one unit closer to the next sample.
; In: X owner. Clobbers: A, Y.
trimTail        lda visibleLength,x
                cmp #2
                bcc _still
                cmp serpentLength,x
                bcc _still                    ; A growing serpent keeps its tail where it is.
                lda cutCount
                beq +
                cpx cutPlayer                 ; The counts of a cut expect whole stamps.
                bne +
_still          rts
+               ldy trailTail,x
                lda trailX,y
                sta targetX
                lda trailY,y
                sta targetY
                inx
                inx
                stx drawSlot
                dex
                dex
                jsr nextTrailIndex
                lda trailX,y
                sec
                sbc targetX
                sta tailStepX
                lda trailY,y
                sec
                sbc targetY
                sta tailStepY
                lda #0
                sta nearKnown
                lda #255
                sta coverageDelta
                lda tailStepX
                beq _rows
                bpl +
                eor #255
                adc #1                        ; Carry is clear after a borrow.
+               clc
                adc restWidth,x
                cmp #stampWidth+1             ; As many columns as the next sample is away.
                bcc _rows
                jsr restCorner
                lda restHeight,x
                beq _done
                sta rectHeight
                lda #1
                sta rectWidth
                dec restWidth,x
                lda tailStepX
                bmi +
                inc restLeft,x                ; It moves right and loses its left column.
                bne _column
+               lda rectX
                clc
                adc restWidth,x
                sta rectX
_column         jsr changeRectangle
_rows           lda tailStepY
                beq _done
                bpl +
                eor #255
                clc
                adc #1
+               clc
                adc restHeight,x
                cmp #stampHeight+1
                bcc _done
                jsr restCorner
                lda restWidth,x
                sta rectWidth
                lda #1
                sta rectHeight
                dec restHeight,x
                lda tailStepY
                bmi +
                inc restTop,x
                bne _row
+               lda rectY
                clc
                adc restHeight,x
                sta rectY
_row            jmp changeRectangle
_done           rts

; Each logical pixel is two physical raster lines. Half a byte per pixel counts the stamps of both
; players, two bits each. Three means three or more; recount finds out when such a pixel loses a stamp.

; Update the counts of a rectangle. Where a body begins or ends the window of drawSlot grows, and
; paintSerpents draws it from the finished shape later in the tick. The tables at the end of this file give
; for each column, counted from the last multiple of eight, all offsets and masks. Their second half belongs
; to the second player.
; In: coverageDelta 1 or 255, X owner, rectX, rectY, rectWidth, rectHeight, target for recounts, drawSlot.
; Out: updated coverage and window; X and Y restored. Clobbers: A.
changeRectangle stx stampPlayer
                sty stampIndex
                lda #0
                sta shapeChanged
                lda rectY
                sta stampRow
                lda rectHeight
                sta stampRows
                lda rectX                     ; The pixels of the rectangle in up to three bytes.
                and #1
                asl
                asl
                ora unitTable,x
                clc
                adc rectWidth
                tay
                lda firstUnits-1,y
                sta stampUnits
                lda secondUnits-1,y
                sta stampUnits+1
                lda thirdUnits-1,y
                sta stampUnits+2
                lda targetX                   ; From a column of the tables to one of the stamp.
                sec
                sbc #stampLeft
                sta columnShift
                lda rectX
                and #$f8
                sec
                sbc columnShift
                sec
                sbc stampTable,x
                sta columnShift
                lda rectX
                and #$f8
                lsr
                sta counterBase
                lda rectX
                and #7
                lsr
                sta firstByte
_row            ldy stampRow
                lda coverageLow,y
                clc
                adc counterBase
                sta pixelPointer
                lda coverageHigh,y
                adc #0
                sta pixelPointer+1
                ldy firstByte
                ldx #0
_byte           lda stampUnits,x
                beq _rowDone
                sta stampUnit
                lda (pixelPointer),y
                sta counterByte
                lsr
                and counterByte
                and stampUnit
                bne _full                     ; A pixel at the limit.
                bit coverageDelta
                bmi _remove
                lda counterByte
                lsr
                ora counterByte
                and stampUnit
                cmp stampUnit
                beq +
                inc shapeChanged              ; The first stamp on a pixel.
+               lda counterByte
                clc
                adc stampUnit
                sta (pixelPointer),y
_next           iny
                inx
                cpx #3
                bcc _byte
_rowDone        inc stampRow
                dec stampRows
                bne _row
                ldx stampPlayer
                lda shapeChanged
                beq +
                lda levelPause                ; The banner has the colours now.
                bne +
                jsr markWindow
+               ldy stampIndex
                rts
_remove         lda counterByte
                sec
                sbc stampUnit
                sta (pixelPointer),y
                sta counterByte
                lsr
                ora counterByte
                and stampUnit
                cmp stampUnit
                beq _next
                inc shapeChanged
                bne _next
_full           sty fullByte                  ; Look at both pixels on their own.
                stx unitIndex
                tya
                asl
                ldx stampPlayer
                ora stampTable,x
                tax
                lda stampUnit
                and #$0f
                beq +
                jsr changePixel
+               inx
                lda stampUnit
                and #$f0
                beq +
                jsr changePixel
+               ldy fullByte
                ldx unitIndex
                jmp _next

; In: X column in the tables, fullByte, counterByte, coverageDelta. Out: count and counterByte updated.
; Clobbers: A, Y; X preserved.
changePixel     lda counterByte
                and ownMask,x
                cmp ownMask,x                 ; The largest count means this many or more.
                beq _full
                bit coverageDelta
                bmi _remove
                cmp #1                        ; Carry clear: the first stamp here.
                bcs +
                inc shapeChanged
                clc
+               lda counterByte
                clc
                adc ownUnit,x
_store          sta counterByte
                ldy fullByte
                sta (pixelPointer),y
_done           rts
_full           bit coverageDelta
                bpl _done
                jsr recount
                sta counterByte
                jmp _removed
_remove         lda counterByte
                sec
                sbc ownUnit,x
                jsr _store
_removed        and ownMask,x
                bne _done
                inc shapeChanged
                rts

; Add the changed rectangle to the window of drawSlot. A window that would grow too large goes
; to a spare one.
; In: rectangle, drawSlot. Out: window. Clobbers: A, Y; X preserved.
markWindow      stx windowOwner
                ldx drawSlot
                lda rectX
                clc
                adc rectWidth
                sec
                sbc #1
                sta newRight
                lda rectY
                clc
                adc rectHeight
                sec
                sbc #1
                sta newBottom
                lda windowRight,x
                beq _fresh
                cmp newRight
                bcc +
                sta newRight
+               lda windowBottom,x
                cmp newBottom
                bcc +
                sta newBottom
+               lda windowLeft,x
                cmp rectX
                bcc +
                lda rectX
+               sta newLeft
                lda windowTop,x
                cmp rectY
                bcc +
                lda rectY
+               sta newTop
                lda newRight
                sec
                sbc newLeft
                cmp #windowWidth
                bcs _far
                lda newBottom
                sec
                sbc newTop
                cmp #windowHeight
                bcc _keep
_far            ldy #windowCount-1            ; Put the old window aside for the painter.
-               lda windowRight,y
                beq _free
                dey
                cpy #firstSpare
                bcs -
                jsr paintWindow               ; None is free, which is rare.
                jmp _again
_free           lda windowLeft,x
                sta windowLeft,y
                lda windowTop,x
                sta windowTop,y
                lda windowRight,x
                sta windowRight,y
                lda windowBottom,x
                sta windowBottom,y
                lda #0
                sta windowRight,x
_again
                ldx windowOwner
                jmp markWindow
_fresh          lda rectX
                sta newLeft
                lda rectY
                sta newTop
_keep           lda newLeft
                sta windowLeft,x
                lda newTop
                sta windowTop,x
                lda newRight
                sta windowRight,x
                lda newBottom
                sta windowBottom,x
                ldx windowOwner
                rts

; Set a counter at its limit to the number of stamps that remain on the pixel, up to three. The stamp that
; goes is still in the ring.
; In: X column in the tables, Y offset of the byte, stampRow. Out: counter updated, A its byte; X preserved.
recount         lda nearKnown
                bne +
                stx recountColumn
                jsr countNear
                ldx recountColumn
+               lda stampRow                  ; Pixels are numbered along the rows, from 0 to 11.
                sec
                sbc targetY
                clc
                adc #stampTop
                asl
                asl
                sta scratchByte
                txa
                clc
                adc columnShift
                clc
                adc scratchByte
                ldy #0
                cmp #8
                bcc +
                iny                           ; The last row has a byte of its own.
+               and #7
                sty scratchByte
                tay
                lda pixelBit,y
                ldy scratchByte
                sta scratchByte
                and countFours,y
                bne _still                    ; Three or more remain without the one that goes.
                lda scratchByte
                and countTwos,y
                beq _set
                lda scratchByte
                and countOnes,y
                beq _one
                lda ownUnit,x                 ; Three with the one that goes: two remain.
                asl
                bne _set
_one            lda ownUnit,x
_set            sta scratchByte
                lda counterByte
                eor ownMask,x                 ; All bits were set: clear them.
                ora scratchByte
                ldy counterOffset,x
                sta (pixelPointer),y
                rts
_still          lda counterByte
                rts

; Count for each of the twelve pixels of the stamp that goes how many stamps of its serpent cover it, in
; the live trail and in a tail that is being cut. Each bit of the three sums stands for one pixel.
; In: stampPlayer, target. Out: countOnes, countTwos, countFours, two bytes each. Clobbers: A, X, Y.
countNear       inc nearKnown
                lda #0
                ldx #5
-               sta countOnes,x
                dex
                bpl -
                lda targetY
                sec
                sbc #stampHeight-1
                sta _rows+1
                ldx stampPlayer
                ldy trailTail,x
                lda visibleLength,x
                jsr _scan
                lda cutCount
                beq _done
                ldx stampPlayer
                cpx cutPlayer
                bne _done
                ldy cutTail
_scan           sta nearLeft                  ; Stamps to look at from Y on.
                tya
                and #trailMask
                eor #trailMask
                clc
                adc #1                        ; So many until the end of the ring.
                cmp nearLeft
                bcc +
                lda nearLeft
+               tax
                lda nearLeft
                stx nearLeft
                sec
                sbc nearLeft
                sta nearLeft                  ; The rest starts at the beginning of the ring.
                sec                           ; Carry stays set throughout the loop.
_stamp          lda trailY,y
_rows           sbc #0
                cmp #2*stampHeight-1
                bcc _near
_next           iny
                dex
                bne _stamp
                lda nearLeft
                beq _done
                ldx stampPlayer
                ldy trailOwner,x
                jmp _scan
_done           rts
_near           stx recountLeft
                tax
                lda trailX,y
                sec
                sbc targetX
                clc
                adc #stampWidth-1
                cmp #2*stampWidth-1
                bcs _far
                adc sharedRow,x
                tax
        .for part := 0, part < 2, part += 1
                lda sharedPixels+35*part,x
                beq +
                sta nearCarry
                and countOnes+part            ; Add one to the sum of every shared pixel.
                pha
                lda nearCarry
                eor countOnes+part
                sta countOnes+part
                pla
                beq +
                sta nearCarry
                and countTwos+part
                ora countFours+part
                sta countFours+part
                lda nearCarry
                eor countTwos+part
                sta countTwos+part
+
        .endfor
_far            ldx recountLeft
                sec
                jmp _next

; Give the cells of a new stamp the light colour of its serpent for the bright edge. The floor in them
; would take that colour too, so it goes until the body has left the cell.
; In: X owner, target. X, Y preserved. Clobbers: A.
lightCells      stx savedOwner
                sty savedIndex
                txa
                eor #1
                tax
                jsr serpentLight
                sta otherLight
                ldx savedOwner
                jsr serpentLight
                sta cellColour
                ldx #3
_cell           lda targetX                   ; Corners in the same cell count once.
                and cornerMask,x
                cmp cornerSkip,x
                beq _lit
                cpx #2
                bcc +
                lda targetY
                eor #1                        ; One and two become zero and three.
                and #3
                beq _lit
                cmp #3
                beq _lit
+
                jsr pointToCell
                lda (colourPointer),y
                and #15
                cmp cellColour
                beq _lit
                cmp otherLight                ; The other serpent came first and keeps its colour.
                beq _lit
                lda cellColour
                sta (colourPointer),y
                jsr pointToFloor              ; Empty a cell that shows nothing but floor.
-               lda floorCells,x
                cmp (bitmapPointer),y
                bne +
                dex
                dey
                bpl -
                ldy #7
                lda #0
-               sta (bitmapPointer),y
                dey
                bpl -
+               ldx cellCorner
_lit            dex
                bpl _cell
                ldx savedOwner
                ldy savedIndex
                rts

; In: X player. Out: A the light colour of the serpent. It tells lit cells from others, so it differs from
; the floor's. Clobbers: Y.
serpentLight    ldy playerColours,x
                lda lightOf,y
                eor arenaLight
                and #15
                beq +
                lda lightOf,y
                rts
+               lda #whiteColour
                cmp lightOf,y
                bne +
                lda #lightGreyColour
+               rts

; In: X corner, Y column and cellLine as pointToCell leaves them. Out: bitmapPointer at the cell, Y 7,
; X at the last byte of its floor in floorCells; the corner in cellCorner. Clobbers: A.
pointToFloor    stx cellCorner
                ldx #0
                tya
                asl
                asl
                asl
                bcc +
                inx
+               ldy cellLine
                clc
                adc fieldRowLow,y
                sta bitmapPointer
                txa
                adc fieldRowHigh,y
                sta bitmapPointer+1
                lda bitmapPointer             ; Tiles have two by two cells and start one cell below the top.
                and #8
                ora #7
                sta cellRow
                tya
                lsr
                lda cellRow
                bcs +
                ora #16
+               tax
                ldy #7
                rts

; Put the floor and its colour back in the cells that the removed stamp was the last to touch.
; In: target. X, Y preserved. Clobbers: A.
darkenCells     stx savedOwner
                sty savedIndex
                ldx #3
_cell           lda targetX
                and cornerMask,x
                cmp cornerSkip,x
                beq _used
                cpx #2
                bcc +
                lda targetY
                eor #1
                and #3
                beq _used
                cmp #3
                beq _used
+
                jsr pointToCell
                lda (colourPointer),y
                eor arenaLight
                and #15
                beq _used                     ; It shows the floor already.
                lda targetY
                clc
                adc cornerRow,x
                and #$fc                      ; First row of the cell, or the first one with counts.
                cmp #firstCoverageRow
                bcs +
                lda #firstCoverageRow
+               tay
                sty cellRow
_row            lda coverageLow,y
                sta pixelPointer
                lda coverageHigh,y
                sta pixelPointer+1
                lda targetX
                clc
                adc cornerColumn,x
                lsr
                and #$fe
                tay
                lda (pixelPointer),y
                iny
                ora (pixelPointer),y
                bne _used
                inc cellRow
                ldy cellRow
                tya
                and #3
                bne _row
                jsr pointToCell
                lda arenaLight
                sta (colourPointer),y
                jsr pointToFloor
-               lda floorCells,x
                sta (bitmapPointer),y
                dex
                dey
                bpl -
                ldx cellCorner
_used           dex
                bpl _cell
                ldx savedOwner
                ldy savedIndex
                rts

; In: X corner 0..3, target. Out: colourPointer and Y at its cell; X preserved. Clobbers: A.
pointToCell     lda targetY
                clc
                adc cornerRow,x
                lsr
                lsr
                tay
                sty cellLine
                lda fieldRowLow,y             ; Eight bytes of the bitmap belong to one cell.
                sta colourPointer
                lda fieldRowHigh,y
                sec
                sbc #>fieldBitmap
                lsr
                ror colourPointer
                lsr
                ror colourPointer
                lsr
                ror colourPointer
                ora #>colourRam
                sta colourPointer+1
                lda targetX
                clc
                adc cornerColumn,x
                lsr
                lsr
                tay
                rts

; Draw both serpents while the field is black, and light them again as the arena gets its colours.
; Clobbers: A, X, Y.
relightSerpents ldx #1
_serpent        lda levelPause
                bne +
                lda revealColumn              ; Both serpents take turns until the last column has its light.
                cmp #screenColumns/2
                bcs +
                txa
                eor revealColumn
                lsr
                bcs _next
+               lda visibleLength,x
                beq _next
                ldy trailTail,x
_stamp          lda trailX,y
                sta targetX
                lda trailY,y
                sta targetY
                lda levelPause
                bne +
                lda targetX                   ; Now only the colours are missing. Wait for those of the arena.
                lsr
                lsr
                sec
                sbc #screenColumns/2
                bcs _right
                eor #255
_right          cmp revealColumn
                bcs _drawn
                jsr lightCells
                jmp _drawn
+               jsr lightCells
                stx drawSlot
                lda targetX
                sec
                sbc #stampLeft
                sta rectX
                lda targetY
                sec
                sbc #stampTop
                sta rectY
                lda #stampWidth
                sta rectWidth
                lda #stampHeight
                sta rectHeight
                sty stampIndex
                jsr markWindow
                ldy stampIndex
_drawn          tya
                cmp trailHead,x
                beq _next
                jsr nextTrailIndex
                jmp _stamp
_next           dex
                bpl _serpent
                ldx #windowCount-1            ; All of them, before the field turns black again.
_window         lda windowRight,x
                beq +
                stx stampPlayer
                jsr paintWindow
                ldx stampPlayer
+               dex
                bpl _window
                rts

; The right corners share a cell with the left ones if X is two above a multiple of four, and the lower
; ones with the upper ones if Y is one or two above it. Zero in a mask with 255 never matches.
cornerMask      .byte 0,3,0,3
cornerSkip      .byte 255,stampLeft,255,stampLeft
cornerRow       .char -stampTop,-stampTop,stampHeight-stampTop-1,stampHeight-stampTop-1
cornerColumn    .char -stampLeft,stampWidth-stampLeft-1,-stampLeft,stampWidth-stampLeft-1
lightOf         .byte 12,1,10,1,10,13,14,1,7,8,1,12,15,1,3,1 ; A lighter neighbour of every colour.

; Another stamp at a distance of up to three columns and two rows shares some of the twelve pixels.
pixelBit        .byte $01,$02,$04,$08,$10,$20,$40,$80
sharedRow       .byte 0,7,14,21,28
sharedOf        .function part
result := []
                .for deltaRow := -stampHeight+1, deltaRow < stampHeight, deltaRow += 1
                .for deltaColumn := -stampWidth+1, deltaColumn < stampWidth, deltaColumn += 1
shared := 0
                .for pixelNumber := 8*part, pixelNumber < 12 <? 8*part+8, pixelNumber += 1
row := pixelNumber / stampWidth - deltaRow
column := pixelNumber % stampWidth - deltaColumn
                .if row >= 0 && row < stampHeight && column >= 0 && column < stampWidth
shared |= 1 << (pixelNumber - 8*part)
                .endif
                .endfor
result ..= [shared]
                .endfor
                .endfor
                .endf result
sharedPixels    .byte sharedOf(0)
                .byte sharedOf(1)

; Columns 0 to 10 from a multiple of eight, for the first player and from 16 on for the second. An even
; column has its counters in the lower half of a byte, and the first player comes first in each half.
stampTable      .byte 0,16
unitTable       .byte 0,8
; The units of a rectangle one to four pixels wide that begins at an even or an odd column, byte by byte.
firstUnits      .byte $01,$11,$11,$11,$10,$10,$10,$10, $04,$44,$44,$44,$40,$40,$40,$40
secondUnits     .byte $00,$00,$01,$11,$00,$01,$11,$11, $00,$00,$04,$44,$00,$04,$44,$44
thirdUnits      .byte $00,$00,$00,$00,$00,$00,$00,$01, $00,$00,$00,$00,$00,$00,$00,$04
perColumn       .macro                        ; Name of the function that gives the value.
                .for stampOwner := 0, stampOwner < 2, stampOwner += 1
                .for tableColumn := 0, tableColumn < 11, tableColumn += 1
                .byte \1(tableColumn, stampOwner)
                .endfor
                .if stampOwner == 0
                .fill 5
                .endif
                .endfor
                .endmacro
maskOf          .sfunction column, owner, 3 << (4*(column & 1) + 2*owner)
counterOffset   .perColumn counterAt
counterAt       .sfunction column, owner, column >> 1
ownMask         .perColumn maskOf
ownUnit         .perColumn unitOf
unitOf          .sfunction column, owner, maskOf(column, owner)/3

; The rows lie one behind the other in the RAM below the KERNAL.
firstCoverageRow = fieldMinY-1
coverageWidth = 80
coverageRows = fieldMaxY-fieldMinY+3
coverageAddresses .function firstRow
addresses := []
bank := 0
address := coverageBlocks[bank]
        .for logicalRow := 0, logicalRow < coverageRows, logicalRow += 1
        .if address+coverageWidth > coverageLimits[bank]
bank := bank+1
address := coverageBlocks[bank]
        .endif
addresses ..= [address]
address += coverageWidth
        .endfor
        .endf addresses[firstRow:firstRow+coverageRows]
coveragePlane = coverageAddresses(0)
coverageLow .fill firstCoverageRow,0
        .byte <coveragePlane
coverageHigh .fill firstCoverageRow,0
        .byte >coveragePlane
