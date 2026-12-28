; Store trail samples in two circular buffers and draw them on the shared bitmap.
; Per-player coverage counts preserve pixels when stamp shapes overlap.

trailX = $c000
trailY = $8000
spawnX .byte 39,116
spawnY .byte 18,18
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

; Each logical pixel is two physical raster lines. An exact byte count per
; owner survives even 128 coincident stamps. Mixed pixels use a checkerboard
; so a shared site never turns into a wall or hides either identity.

; Update coverage counts and paint the visible three-row diamond.
; In: A +1 or 255, X owner, Y ring index, target coordinates.
; Out: updated coverage and bitmap; X and Y restored.
; Clobbers: A.
stampSegment
                sta coverageDelta
                stx stampPlayer
                sty stampIndex
                jsr safeStampTime
                lda targetY
                sec
                sbc #1
                sta stampRow
                lda #3
                sta stampRows
_row            ldy stampRow
                lda bitmapLow,y
                sta bitmapPointer
                lda bitmapHigh,y
                sta bitmapPointer+1
                ldx stampPlayer
                beq _green
                lda purpleLow,y
                sta pixelPointer
                lda purpleHigh,y
                sta pixelPointer+1
                lda greenLow,y
                sta otherPointer
                lda greenHigh,y
                jmp _other
_green          lda greenLow,y
                sta pixelPointer
                lda greenHigh,y
                sta pixelPointer+1
                lda purpleLow,y
                sta otherPointer
                lda purpleHigh,y
_other          sta otherPointer+1
                lda targetX
                ldx stampRows
                sec
                sbc stampInset,x
                sta stampColumn
                lda stampWidth,x
                sta stampPixels
_pixel          ldy stampColumn
                lda (pixelPointer),y
                clc
                adc coverageDelta
                sta (pixelPointer),y
        ; Only a zero-to-one or one-to-zero transition changes a pixel.
                cmp #2
                bcs _next
                cmp coverageDelta
                beq _paint
                cmp #0
                bne _next
_paint          sta stampPresent
                ldx stampPlayer
                lda (otherPointer),y
                beq _own
                lda stampPresent
                beq _opposite
                tya
                eor stampRow
                and #1
                tax
                bpl _ink
_opposite
                txa
                eor #1
                tax
                bpl _ink
_own            lda stampPresent
                beq _blank
_ink            inx
                bne _colour
_blank          ldx #0
_colour         tya
                and #3
                ora inkOffset,x
                tax
                lda pairInk,x
                sta stampInk
                tya
                and #3
                tax
                tya
                and #$fc
                asl
                tay
                bcc +
                inc bitmapPointer+1
+               php
                lda (bitmapPointer),y
                and pairClear,x
                ora stampInk
                sta (bitmapPointer),y
                iny
                sta (bitmapPointer),y
                plp
                bcc _next
                dec bitmapPointer+1
_next           inc stampColumn
                dec stampPixels
                bne _pixel
                inc stampRow
                dec stampRows
                beq _done
                jmp _row
_done           ldx stampPlayer
                ldy stampIndex
                rts

stampInset .byte 0,1,2,1
stampWidth .byte 0,2,4,2
pairClear .byte $3f,$cf,$f3,$fc
inkOffset .byte 0,4,8
pairInk .byte 0,0,0,0,$40,$10,$04,$01,$80,$20,$08,$02
coverageDelta .byte 0
stampPlayer .byte 0
stampIndex .byte 0
stampRow .byte 0
stampRows .byte 0
stampColumn .byte 0
stampPixels .byte 0
stampInk .byte 0
stampPresent .byte 0

; Pack logical rows into the spare RAM on either side of the VIC bank.
firstCoverageRow = fieldMinY-1
coverageRows = fieldMaxY-fieldMinY+3
coverageAddresses .function firstRow
addresses := []
bank := 0
address := coverageBlocks[bank]
        .for logicalRow := 0, logicalRow < coverageRows*2, logicalRow += 1
        .if address+160 > coverageLimits[bank]
bank := bank+1
address := coverageBlocks[bank]
        .endif
addresses ..= [address]
address += 160
        .endfor
        .endf addresses[firstRow:firstRow+coverageRows]
greenAddresses = coverageAddresses(0)
purpleAddresses = coverageAddresses(coverageRows)
greenLow .fill firstCoverageRow,0
        .byte <greenAddresses
greenHigh .fill firstCoverageRow,0
        .byte >greenAddresses
purpleLow .fill firstCoverageRow,0
        .byte <purpleAddresses
purpleHigh .fill firstCoverageRow,0
        .byte >purpleAddresses
bitmapLow .for logicalRow := 0, logicalRow < 100, logicalRow += 1
        .byte <(fieldBitmap+(logicalRow/4)*320+(logicalRow%4)*2)
        .endfor
bitmapHigh .for logicalRow := 0, logicalRow < 100, logicalRow += 1
        .byte >(fieldBitmap+(logicalRow/4)*320+(logicalRow%4)*2)
        .endfor
