; Take the colours out of the cells that a serpent leaves: the floor comes back, or the other serpent gets its
; light edge. serpents.asm puts the colours in.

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
                bne _taken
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
_taken          ldy catchTime
                beq _used
                ldy savedOwner
                and otherPixels,y
                beq _used                     ; Only its own body is left.
                jsr passCell
                jmp _used

; Hand a cell to the other serpent once the owner has left it. A cell has one light colour, so the edge of the
; other one could not be shown here until now.
; In: X corner, savedOwner, target, cellRow at the first row to look at. Out: unless the stamps of the owner
; still reach into the cell, its colour is that of the other serpent, and the painter draws it again.
; Clobbers: A, Y; X preserved.
passCell        stx cellCorner
                ldx savedOwner
                jsr serpentLight
                sta cellColour
                ldx cellCorner
                jsr pointToCell
                lda (colourPointer),y
                and #15
                cmp cellColour
                bne _done                     ; It does not have the light of the owner.
                lda cellRow
                sta rectY
                lda targetX
                clc
                adc cornerColumn,x
                and #$fc
                sta rectX
_row            ldy cellRow
                lda coverageLow,y
                sta pixelPointer
                lda coverageHigh,y
                sta pixelPointer+1
                lda rectX
                lsr
                tay
                lda (pixelPointer),y
                iny
                ora (pixelPointer),y
                ldy savedOwner
                and ownPixels,y
                bne _done
                inc cellRow
                lda cellRow
                and #3
                bne _row
                lda cellRow
                sec
                sbc rectY
                sta rectHeight
                lda #4
                sta rectWidth
                tya
                eor #1
                tax
                jsr serpentLight
                pha
                lda rectX
                lsr
                lsr
                tay
                pla
                sta (colourPointer),y
                lda rectX                     ; The painter looks at the column left of a window, so none starts at 0.
                bne +
                inc rectX
                dec rectWidth
+
                inx                           ; The window at the tail of the other one.
                inx
                stx drawSlot
                dex
                dex
                jsr markWindow
                ldx cellCorner
_done           rts

; After a turn, look for cells in which a serpent still has the light of the other one from an earlier crossing.
; The ticks belong to the two serpents in turn, from the tail to the head. In: catchTime. Clobbers: A, X, Y.
sweptStamps     = 4                           ; In one tick.
sweepCells      lda #celebrationTicks-1
                sec
                sbc catchTime
                ldx #0
                lsr
                bcc +
                inx
+               asl
                asl
                sta sweepPlace
                lda #sweptStamps
                sta sweepLeft
_stamp          lda sweepPlace
                cmp visibleLength,x
                bcs _done
                adc trailTail,x
                and #trailMask
                ora trailOwner,x
                tay
                lda trailX,y
                sta targetX
                lda trailY,y
                sta targetY
                txa
                eor #1
                sta savedOwner
                ldx #3
_corner         lda targetY
                clc
                adc cornerRow,x
                and #$fc
                cmp #firstCoverageRow
                bcs +
                lda #firstCoverageRow
+               sta cellRow
                jsr passCell
                dex
                bpl _corner
                lda savedOwner
                eor #1
                tax
                inc sweepPlace
                dec sweepLeft
                bne _stamp
_done           rts

otherPixels     .byte %11001100,%00110011     ; Counts of the other player in a byte.

; The windows that wait for the painter, see look.asm.
windowLeft      .fill windowCount,0
windowTop       .fill windowCount,0
windowRight     .fill windowCount,0           ; Zero marks an empty window.
windowBottom    .fill windowCount,0
