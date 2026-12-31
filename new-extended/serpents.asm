; Store trail samples in two circular buffers and draw them on the shared bitmap.
; A count of up to fifteen stamps per pixel and player preserves pixels when stamp shapes overlap.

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

; Each logical pixel is two physical raster lines. One byte per pixel counts the stamps of both
; players, four bits each. Mixed pixels use a checkerboard so that neither identity is hidden.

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
                tya                           ; The same row in the pattern of the floor.
                asl
                eor #8                        ; Tiles start one character below the top.
                pha
                and #7
                sta floorRow
                pla
                and #8
                asl
                ora floorRow
                sta floorRow
                lda coverageLow,y
                sta pixelPointer
                lda coverageHigh,y
                sta pixelPointer+1
                lda targetX
                ldx stampRows
                sec
                sbc stampInset,x
                sta stampColumn
                lda stampWidth,x
                sta stampPixels
_pixel          ldy stampColumn
                ldx stampPlayer
                lda (pixelPointer),y
                and coverageMask,x
                cmp coverageMask,x            ; The largest count means this many or more.
                beq _full
                bit coverageDelta
                bmi _remove
                cmp #0
                php                           ; Z: the first stamp here.
                lda (pixelPointer),y
                clc
                adc coverageUnit,x
                sta (pixelPointer),y
                plp
                beq _paint
                jmp _next
_full           bit coverageDelta
                bpl _next
                jsr recount
                jmp _removed
_remove         lda (pixelPointer),y
                sec
                sbc coverageUnit,x
                sta (pixelPointer),y
_removed        and coverageMask,x
                bne _next
_paint          lda coverageDelta             ; One for a new pixel, zero for one that is gone.
                bpl +
                lda #0
+               sta stampPresent
                txa
                eor #1
                tax
                lda (pixelPointer),y
                and coverageMask,x
                php
                ldx stampPlayer
                plp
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
                bne _ink
                jmp _blank
_ink            inx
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
                iny                           ; The floor may differ in the second line.
                lda (bitmapPointer),y
                and pairClear,x
                ora stampInk
                sta (bitmapPointer),y
                plp
                bcc _next
                dec bitmapPointer+1
_next           inc stampColumn
                dec stampPixels
                beq +
                jmp _pixel
+
                inc stampRow
                dec stampRows
                beq _done
                jmp _row
_done           ldx stampPlayer
                ldy stampIndex
                rts
_blank          tya                           ; Put the floor back.
                and #4
                asl
                ora floorRow
                sta scratchByte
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
                lda pairClear,x
                eor #255
                sta stampInk
                lda pairClear,x
                ldx scratchByte
                sta scratchByte
                lda floorCells,x
                and stampInk
                sta secondScratchByte
                lda (bitmapPointer),y
                and scratchByte
                ora secondScratchByte
                sta (bitmapPointer),y
                iny
                lda floorCells+1,x
                and stampInk
                sta secondScratchByte
                lda (bitmapPointer),y
                and scratchByte
                ora secondScratchByte
                sta (bitmapPointer),y
                plp
                bcc +
                dec bitmapPointer+1
+               jmp _next

; Count the stamps on a pixel whose counter is at its limit. The stamp that goes is still in the ring.
; Rare: a serpent has to turn to and fro on the spot for this.
; In: X owner, Y column, stampRow. Out: counter updated, A its byte; X, Y preserved.
recount         lda #0
                sta stampCount
                ldy trailTail,x
                lda cutCount                  ; A tail that is being cut comes first.
                sta recountCut
                beq _stamp
                cpx cutPlayer
                bne _whole
                ldy cutTail
                jmp _stamp
_whole          lda #0
                sta recountCut
_stamp          sty scratchByte
                lda trailY,y
                sec
                sbc stampRow
                clc
                adc #1
                cmp #3
                bcs _next
                tax
                lda stampColumn
                sec
                sbc trailX,y
                clc
                adc stampInset+1,x
                cmp stampWidth+1,x
                bcs _next
                inc stampCount
                lda stampCount
                cmp #16
                beq _still                    ; Fifteen or more remain without the one that goes.
_next           ldx stampPlayer
                lda recountCut
                beq _live
                dec recountCut
                bne _older
                ldy trailTail,x
                jmp _stamp
_live           lda scratchByte
                cmp trailHead,x
                beq _counted
_older          ldy scratchByte
                jsr nextTrailIndex
                jmp _stamp
_counted        ldy stampColumn
                lda (pixelPointer),y
                eor coverageMask,x            ; All bits were set: clear them.
                ldx stampCount
-               dex
                beq +
                ldy stampPlayer
                clc
                adc coverageUnit,y
                bne -
+               ldy stampColumn
                sta (pixelPointer),y
                ldx stampPlayer
                rts
_still          ldx stampPlayer
                ldy stampColumn
                lda (pixelPointer),y
                rts

coverageMask    .byte $0f,$f0
coverageUnit    .byte $01,$10
stampInset .byte 0,1,2,1
stampWidth .byte 0,2,4,2
pairClear .byte $3f,$cf,$f3,$fc
inkOffset .byte 0,4,8
pairInk .byte 0,0,0,0,$40,$10,$04,$01,$80,$20,$08,$02

; Pack logical rows into the spare RAM on either side of the VIC bank.
firstCoverageRow = fieldMinY-1
coverageRows = fieldMaxY-fieldMinY+3
coverageAddresses .function firstRow
addresses := []
bank := 0
address := coverageBlocks[bank]
        .for logicalRow := 0, logicalRow < coverageRows, logicalRow += 1
        .if address+160 > coverageLimits[bank]
bank := bank+1
address := coverageBlocks[bank]
        .endif
addresses ..= [address]
address += 160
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
