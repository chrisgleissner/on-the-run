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
                lda #1
                jmp stampSegment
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
_done           rts
_sample         sbc #trailSampleDistance
                sta trailDistance,x
                lda visibleLength,x
                cmp serpentLength,x
                bcc _grow
                ldy trailTail,x
                jsr eraseSegment
                jsr nextTrailIndex
                sty trailTail,x
                jmp _append
_grow           inc visibleLength,x
_append         ldy trailHead,x
                jsr nextTrailIndex
                sty trailHead,x
                lda playerX,x
                sta trailX,y
                sta targetX
                lda playerY,x
                sta trailY,y
                sta targetY
                lda #1
                jmp stampSegment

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
                jsr eraseSegment
                jsr nextTrailIndex
                sty cutTail
                dec cutCount
_done           rts

; Look up a trail sample and remove its stamp.
; In: X owner, Y ring index. Out: reduced coverage for that stamp.
; Clobbers: A.
eraseSegment
                lda trailX,y
                sta targetX
                lda trailY,y
                sta targetY
                lda #255
                jmp stampSegment

; Each logical pixel is two physical raster lines. Half a byte per pixel counts the stamps of both
; players, two bits each. Three means three or more; recount finds out when such a pixel loses a stamp. Mixed pixels use a checkerboard so that neither identity is hidden.

; Update coverage counts and paint the visible three-row diamond. The tables at the end of this file give
; for each column of a stamp, counted from the last multiple of eight, all offsets and masks. Their second
; half belongs to the second player.
; In: A +1 or 255, X owner, Y ring index, target coordinates.
; Out: updated coverage and bitmap; X and Y restored.
; Clobbers: A.
stampSegment
                sta coverageDelta
                stx stampPlayer
                sty stampIndex
                lda targetY
                sec
                sbc #1
                sta stampRow
                lda targetX
                sec
                sbc #2                        ; The widest row starts two columns left of the centre.
                tay
                and #7
                ora stampTable,x
                sta stampBase
                ldx #0
                stx nearKnown
                tya
                and #$f8
                tay
                lsr
                sta counterBase
                tya
                asl
                sta pictureBase
                bcc +
                inx
+               stx pictureBase+1
                lda #3
                sta stampRows
_row            ldy stampRow
                lda coverageLow,y
                clc
                adc counterBase
                sta pixelPointer
                lda coverageHigh,y
                adc #0
                sta pixelPointer+1
                lda bitmapLow,y
                clc
                adc pictureBase
                sta bitmapPointer
                lda bitmapHigh,y
                adc pictureBase+1
                sta bitmapPointer+1
                lda coverageDelta
                bpl +
                tya                           ; The same row in the pattern of the floor.
                asl
                eor #8                        ; Tiles start one character below the top.
                tay
                and #7
                sta floorRow
                tya
                and #8
                asl
                ora floorRow
                sta floorRow
+               ldx stampBase
                ldy stampRows
                cpy #2
                beq _wide
                stx stampLimit
                inx
                inx
                bne _pixel
_wide           dex
                stx stampLimit
                ldx stampBase
                inx
                inx
                inx
_pixel          ldy counterOffset,x
                lda (pixelPointer),y
                sta counterByte
                and ownMask,x
                cmp ownMask,x                 ; The largest count means this many or more.
                beq _full
                bit coverageDelta
                bmi _remove
                cmp #1                        ; Carry clear: the first stamp here.
                lda counterByte
                bcc _first
                clc
                adc ownUnit,x
                sta (pixelPointer),y
_next           dex
                cpx stampLimit
                bne _pixel
                inc stampRow
                dec stampRows
                beq +
                jmp _row
+               ldx stampPlayer
                ldy stampIndex
                rts
_first          adc ownUnit,x
                sta (pixelPointer),y
                and otherMask,x
                beq _own
                txa                           ; Both are here: a checkerboard.
                eor stampRow
                and #1
                cmp stampPlayer
                bne _other
_own            lda ownInk,x
_paint          sta stampInk
                ldy pictureOffset,x
                lda (bitmapPointer),y
                and clearMask,x
                ora stampInk
                sta (bitmapPointer),y
                iny                           ; The floor may differ in the second line.
                lda (bitmapPointer),y
                and clearMask,x
                ora stampInk
                sta (bitmapPointer),y
                jmp _next
_other          lda otherInk,x
                bne _paint
_full           bit coverageDelta
                bpl _next
                jsr recount
                jmp _removed
_remove         lda counterByte
                sec
                sbc ownUnit,x
                sta (pixelPointer),y
_removed        sta counterByte
                and ownMask,x
                bne _next
                lda counterByte
                and otherMask,x
                bne _other
                lda floorColumn,x             ; Put the floor back.
                ora floorRow
                tay
                lda clearMask,x
                eor #255
                sta stampInk
                and floorCells,y
                sta scratchByte
                lda floorCells+1,y
                and stampInk
                sta secondScratchByte
                ldy pictureOffset,x
                lda (bitmapPointer),y
                and clearMask,x
                ora scratchByte
                sta (bitmapPointer),y
                iny
                lda (bitmapPointer),y
                and clearMask,x
                ora secondScratchByte
                sta (bitmapPointer),y
                jmp _next

; Set a counter at its limit to the number of stamps that remain on the pixel, up to three. The stamp that
; goes is still in the ring.
; In: X column in the tables, Y offset of the byte, stampRows. Out: counter updated, A its byte; X preserved.
recount         lda nearKnown
                bne +
                stx recountColumn
                jsr countNear
                ldx recountColumn
+               ldy stampRows
                txa
                eor #255                      ; Pixels are numbered from the right.
                sec
                adc firstPixel,y
                clc
                adc stampBase
                tay
                lda pixelBit,y
                ldy counterOffset,x
                bit countFours
                bne _still                    ; Three or more remain without the one that goes.
                bit countTwos
                beq _single
                bit countOnes
                beq _one
                lda ownUnit,x                 ; Three with the one that goes: two remain.
                asl
                bne _set
_single         lda #0
                beq _set
_one            lda ownUnit,x
_set            sta nearCarry
                lda counterByte
                eor ownMask,x                 ; All bits were set: clear them.
                ora nearCarry
                sta (pixelPointer),y
                rts
_still          lda counterByte
                rts

; Count for each of the eight pixels of the stamp that goes how many stamps of its serpent cover it, in the
; live trail and in a tail that is being cut. Each bit of the three sums stands for one pixel.
; In: stampPlayer, targetX, targetY. Out: countOnes, countTwos, countFours. Clobbers: A, X, Y.
countNear       inc nearKnown
                lda #0
                sta countOnes
                sta countTwos
                sta countFours
                ldy stampPlayer
                lda trailHead,y
                sta nearLast
                lda trailTail,y
                tay
                jsr _scan
                lda cutCount
                beq _done
                ldx stampPlayer
                cpx cutPlayer
                bne _done
                clc                           ; The last one of the cut, in the ring of its owner.
                adc cutTail
                sec
                sbc #1
                and #trailMask
                ora trailOwner,x
                sta nearLast
                ldy cutTail
_scan           lda trailY,y
                sec
                sbc targetY
                clc
                adc #2
                cmp #5
                bcs _far
                tax
                lda trailX,y
                sec
                sbc targetX
                clc
                adc #3
                cmp #7
                bcs _far
                adc sharedRow,x
                tax
                lda sharedPixels,x
                beq _far
                tax
                and countOnes                 ; Add one to the sum of every shared pixel.
                sta nearCarry
                txa
                eor countOnes
                sta countOnes
                lda nearCarry
                beq _far
                tax
                and countTwos
                ora countFours
                sta countFours
                txa
                eor countTwos
                sta countTwos
_far            cpy nearLast
                beq _done
                iny
                tya
                and #trailMask
                bne _scan
                ldy stampPlayer               ; The ring of the first serpent starts at 0, the other at 128.
                beq _scan
                ldy #trailMask+1
                bne _scan
_done           rts

; The pixels of a stamp: bits 0 and 1 in its first row, 2 to 5 in the second, 6 and 7 in the third, each
; row from the right. Another stamp at a distance of up to three columns and two rows shares some of them.
firstPixel      .byte 0,8,5,2                 ; By the rows that are left: the number of the leftmost pixel.
pixelBit        .byte $01,$02,$04,$08,$10,$20,$40,$80
sharedRow       .byte 0,7,14,21,28
sharedPixels    .for deltaRow := -2, deltaRow <= 2, deltaRow += 1
                .for deltaColumn := -3, deltaColumn <= 3, deltaColumn += 1
shared          := 0
pixelNumber     := 0
                .for shapeRow := 0, shapeRow < 3, shapeRow += 1
halfWidth       := shapeRow == 1 ? 2 : 1
                .for shapeColumn := halfWidth-1, shapeColumn >= -halfWidth, shapeColumn -= 1
otherRow        := shapeRow-deltaRow
otherColumn     := shapeColumn-deltaColumn
otherHalf       := otherRow == 1 ? 2 : 1
                .if otherRow >= 0 && otherRow <= 2 && otherColumn >= -otherHalf && otherColumn < otherHalf
shared          |= 1 << pixelNumber
                .endif
pixelNumber     += 1
                .endfor
                .endfor
                .byte shared
                .endfor
                .endfor

; Columns 0 to 10 from a multiple of eight, for the first player and from 16 on for the second. An even
; column has its counters in the lower half of a byte, and the first player comes first in each half.
stampTable      .byte 0,16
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
otherMask       .perColumn otherMaskOf
otherMaskOf     .sfunction column, owner, maskOf(column, 1-owner)
ownUnit         .perColumn unitOf
unitOf          .sfunction column, owner, maskOf(column, owner)/3
pictureOffset   .perColumn pictureAt
pictureAt       .sfunction column, owner, (column >> 2)*8
clearMask       .perColumn clearOf
clearOf         .sfunction column, owner, 255-(3 << (6-2*(column & 3)))
ownInk          .perColumn inkOf
inkOf           .sfunction column, owner, (owner+1) << (6-2*(column & 3))
otherInk        .perColumn otherInkOf
otherInkOf      .sfunction column, owner, inkOf(column, 1-owner)
floorColumn     .perColumn floorAt
floorAt         .sfunction column, owner, (column & 4)*2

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
bitmapLow .for logicalRow := 0, logicalRow < 100, logicalRow += 1
        .byte <(fieldBitmap+(logicalRow/4)*320+(logicalRow%4)*2)
        .endfor
bitmapHigh .for logicalRow := 0, logicalRow < 100, logicalRow += 1
        .byte >(fieldBitmap+(logicalRow/4)*320+(logicalRow%4)*2)
        .endfor
