; Draw the serpents. The look of a pixel depends only on the finished shape of its body, never on the order
; in which the stamps came: outer corners are rounded, and the light from the upper left falls on every
; pixel without a neighbour above or to the left. Turns, reversals and crossings therefore stay clean.
;
; changeRectangle collects what has changed in five windows: behind both heads, at both tails and at a cut
; tail. The painter takes the heads first and the others in turn, a column of bytes at a time, as long as the
; beam leaves it the time.

windowCount     = 8
firstSpare      = 5                           ; Windows from here on take what has become too large elsewhere.
windowWidth     = 16
windowHeight    = 12
doubleLines     = 20
firstLook       = 2                           ; Rows of the first and the second player in the buffers.
secondLook      = 18

; The row behind the counts stays empty, for the pixels below the last one. The buffers and the windows follow it.
bodyShape       = coverageBlocks[0]+(coverageRows+1)*coverageWidth
bodyLight       = bodyShape+32
windowLeft      = bodyLight+32
windowTop       = windowLeft+windowCount
windowRight     = windowTop+windowCount       ; Zero marks an empty window.
windowBottom    = windowRight+windowCount
                .cerror windowBottom+windowCount > coverageLimits[0], "the buffers leave the area of the counts"

; Paint what waits, in turn, until the time of this tick is used up. Clobbers: A, X, Y.
paintSerpents   lda state                     ; The result uses the same memory.
                cmp #matchState
                bne _done
                ldx videoStandard
                lda columnDeadline,x
                sta paintLimit
                lda frame                     ; The heads come first, or a body would trail behind its head. In
                and #7                        ; every eighth tick the turn goes on, so nothing waits for ever.
                beq _next
                lda #2
                sta paintTurn
_next           ldy #windowCount
_find           ldx paintTurn
                dex
                bpl +
                ldx #windowCount-1
+               stx paintTurn
                lda windowRight,x
                bne _paint
                dey
                bne _find
_done           lda #0                        ; Other callers need the whole window.
                sta paintLimit
                rts
_paint          lda windowBottom,x
                sec
                sbc windowTop,x
                tay
                lda paintLimit
                sec
                sbc columnLines+3,y
                ldy lookBoth
                beq +
                sbc #doubleLines              ; Near both serpents a column takes longer. Most often the last one tells.
+               jsr timeLeft
                bcs _done
                jsr paintWindow
                jmp _next

; Draw one window and the pixels around it, from right to left. In: X window, paintLimit: the last line to
; begin with another column, or zero. Out: window empty, or what is left of it. Clobbers: A, X, Y.
paintWindow     stx paintSlot
                txa
                and #1                        ; Most often this is the owner.
                sta lookPlayer
                lda windowRight,x             ; Four pixels share a byte. From the last byte to the first.
                tay
                lsr
                lsr
                sta lookColumn
                tya
                and #3
                cmp #3
                bne +
                iny                           ; The neighbours lie in the next byte. Most often they are empty.
                lda #$0f
                jsr anyBody
                beq +
                inc lookColumn
+               lda windowLeft,x
                tay
                lsr
                lsr
                sta lookFirst
                tya
                and #3
                bne +
                dey
                lda #$f0
                jsr anyBody
                beq +
                dec lookFirst
+
                lda windowTop,x
                cmp #firstCoverageRow
                beq +
                sec
                sbc #1
+               sta lookTop
                lda windowBottom,x
                cmp #firstCoverageRow+coverageRows-1
                beq +
                clc
                adc #1
+               sec
                sbc lookTop
                clc
                adc #1
                sta lookRows
                lda #0
                sta windowRight,x
                ldx #1
-               jsr serpentLight
                sta lightColours,x
                dex
                bpl -
_column         lda #0
                sta lookSeen
                ldx lookPlayer
                jsr shapeColumn
                lda lookPlayer
                eor #1
                tax
                lda lookSeen
                and ownPixels,x
                sta lookBoth
                beq +
                jsr shapeColumn
+               jsr writeColumn
                lda lookColumn
                dec lookColumn
                cmp lookFirst
                beq _done
                lda paintLimit
                beq _column
                ldx lookRows                  ; The taller the column, the earlier it has to begin.
                sec
                sbc columnLines,x
                ldy lookBoth
                beq +
                sbc #doubleLines
+               jsr timeLeft
                bcc _column
                ldx paintSlot                 ; The rest waits for the next tick.
                lda lookColumn
                asl
                asl
                ora #2                        ; Its right neighbour is the last pixel of the byte.
                sta windowRight,x
                cmp windowLeft,x
                bcs _done
                sta windowLeft,x
_done           rts

; Look for a body in a column of pixels beside a window. In: A mask of the pixel in its byte, Y column, X
; window. Out: zero flag set without one. Clobbers: A, Y; X preserved.
anyBody         sta lookOwn
                tya
                lsr
                ldy windowTop,x
                clc
                adc coverageLow,y
                sta pixelPointer
                lda coverageHigh,y
                adc #0
                sta pixelPointer+1
                lda windowBottom,x
                sec
                sbc windowTop,x
                sta lookCount
                ldy #0
                sty lookSeen
_row            lda (pixelPointer),y
                ora lookSeen
                sta lookSeen
                tya
                clc
                adc #coverageWidth
                tay
                bcc +
                inc pixelPointer+1
+               dec lookCount
                bpl _row
                lda lookSeen
                and lookOwn
                rts

; Work out the shape and the light of one player in a column of bytes. Three rows are in work at a time,
; and each pass reads the row below the current one. The passes take turns with the three sets of variables.
; In: X player, lookColumn, lookTop, lookRows. Out: bodyShape and bodyLight, two bits per pixel; lookSeen.
; Clobbers: A, X, Y.
shapeRow        .macro                        ; Offset of the row below, sets above, here and below.
                ldy #\1+1
                lda (pixelPointer),y
                iny
                ora (pixelPointer),y
                beq _read                     ; An empty row needs no neighbours.
                ora lookSeen
                sta lookSeen
                lda (pixelPointer),y
                and lookOwn
                tax
                lda shapeOf,x
                and #$0f
                sta shapeIn+\4
                dey
                lda (pixelPointer),y
                and lookOwn
                tax
                lda shapeOf,x
                and #$f0
                ora shapeIn+\4
                bpl +
                tax
                dey                           ; The last pixel of the byte to the left.
                lda (pixelPointer),y
                and oddOwn
                sta leftOf+\4
                beq _left
                lda #%11000000
                sta leftOf+\4
_left           txa
                ldy #\1+3
                bne _right
+               iny
                iny
_right          lsr
                bcc +
                rol
                tax
                lda (pixelPointer),y          ; The first pixel of the byte to the right.
                and evenOwn
                beq _none
                lda #%00000011
_none           sta rightOf+\4
                txa
                bcc _read                     ; ROL has cleared it.
+               asl
_read           sta shapeIn+\4
                ldx lookIndex
                lda shapeIn+\3
                beq _empty                    ; No body: no shape and no light.
                lsr
                lsr
                ora leftOf+\3
                sta leftShape
                lda shapeIn+\3
                asl
                asl
                ora rightOf+\3
                and leftShape
                sta acrossShape               ; Neighbours on both sides.
                lda shapeIn+\2
                and leftShape
                eor #$ff
                sta openShape                 ; Nothing above or nothing to the left: light.
                lda shapeIn+\2
                and shapeIn+\4
                ora acrossShape               ; A pixel with a gap in both directions is a corner.
                and shapeIn+\3
                sta bodyShape,x
                and openShape
_empty          sta bodyLight,x
                lda shapeIn+\3
                bne +
                sta bodyShape,x
+               inc lookIndex
                dec lookCount
                .endmacro

shapeColumn     lda ownPixels,x
                sta lookOwn
                and #$0f
                sta evenOwn
                eor lookOwn
                sta oddOwn
                lda lookStart,x
                sta lookIndex
                dec lookIndex                 ; The first pass only reads ahead.
                lda #0
                sta shapeIn
                sta shapeIn+1
                sta leftOf+1
                sta rightOf+1
                ldx lookRows
                inx
                stx lookCount
                lda lookColumn                ; From the byte of counts left of the column.
                asl
                ldy lookTop
                cpy #firstCoverageRow
                beq +
                dey                           ; The row above counts as well.
                inc lookCount
                dec lookIndex
+               clc
                adc coverageLow,y
                sta pixelPointer
                lda coverageHigh,y
                adc #0
                sta pixelPointer+1
                lda pixelPointer
                bne +
                dec pixelPointer+1
+               dec pixelPointer
_rows           .shapeRow 0,0,1,2
                bne +
                rts
+               .shapeRow coverageWidth,1,2,0
                bne +
                rts
+               .shapeRow 2*coverageWidth,2,0,1
                beq _done
                lda pixelPointer
                clc
                adc #3*coverageWidth
                sta pixelPointer
                bcc +
                inc pixelPointer+1
+               jmp _rows
_done           rts

; Put a column of bytes on the screen, cell by cell. Cells that show the floor are left alone.
; In: lookColumn, lookTop, lookRows, buffers, lookBoth. Clobbers: A, X, Y.
writeColumn     lda lookRows
                sta lookCount
                ldx lookPlayer
                lda ownInk,x
                sta lookOwn
                lda lookStart,x
                sta lookIndex
                lda lookTop
                sta lookRow
                lsr
                lsr
                tax
                lda fieldRowHigh,x            ; Eight bytes of the bitmap belong to one cell.
                sec
                sbc #>fieldBitmap
                sta colourPointer+1
                lda fieldRowLow,x
                lsr colourPointer+1
                ror
                lsr colourPointer+1
                ror
                lsr colourPointer+1
                ror
                sta colourPointer
                lda colourPointer+1
                ora #>colourRam
                sta colourPointer+1
                lda #0
                sta bitmapPointer+1
                lda lookColumn
                asl
                asl
                asl
                rol bitmapPointer+1
                clc
                adc fieldRowLow,x
                sta bitmapPointer
                lda bitmapPointer+1
                adc fieldRowHigh,x
                sta bitmapPointer+1
_cell           ldy lookColumn
                lda (colourPointer),y
                and #15
                ldx #0
                ldy #0
                cmp lightColours              ; A serpent has its light only in cells of its own colour.
                bne +
                dex
+               cmp lightColours+1
                bne +
                dey
+               stx lightShown
                sty lightShown+1
                txa
                ora lightShown+1
                bne _shown
-               inc lookIndex                 ; The cell shows the floor: pass it by.
                inc lookRow
                dec lookCount
                beq _done
                lda lookRow
                and #3
                bne -
                beq _below
_done           rts
_shown          lda lookRow                   ; A wall can have the same light colour, and a body never enters it.
                lsr
                lsr
                lsr
                adc #0                        ; The tiles start half a tile below the top.
                beq +
                tay
                lda lookColumn
                lsr
                clc
                adc mapRow-1,y
                tay
                lda wallMap,y
                bne -
+               lda lookRow
                and #3
                asl
                tay
                ldx lookBoth
                bne _mixed
                ldx lookPlayer
                lda lightShown,x
                sta lookLight
                ldx lookIndex
_line           lda bodyLight,x
                and lookLight
                sta lookInk
                lda bodyShape,x
                and lookOwn
                ora lookInk
                sta (bitmapPointer),y
                iny
                sta (bitmapPointer),y
                iny
                inx
                dec lookCount
                beq _done
                cpy #8
                bcc _line
                stx lookIndex
                lda lookRow
                and #%11111100
                clc
                adc #4
                sta lookRow
_below          lda colourPointer             ; The next cell.
                clc
                adc #screenColumns
                sta colourPointer
                bcc +
                inc colourPointer+1
                clc
+               lda bitmapPointer
                adc #<(8*screenColumns)
                sta bitmapPointer
                lda bitmapPointer+1
                adc #>(8*screenColumns)
                sta bitmapPointer+1
                jmp _cell
_mixed          lda lookIndex                 ; Both are near: where they share a pixel, a checkerboard.
                and #15
                tax
                lda bodyLight,x
                and lightShown
                sta lookInk
                lda bodyShape,x
                and ownInk
                ora lookInk
                sta lookInk
                lda bodyShape+secondLook-firstLook,x
                eor #$ff
                and lookInk
                sta lookInk
                lda bodyLight+secondLook-firstLook,x
                and lightShown+1
                sta lookLight
                lda bodyShape+secondLook-firstLook,x
                and ownInk+1
                ora lookLight
                sta lookLight
                lda bodyShape,x
                eor #$ff
                and lookLight
                ora lookInk
                sta lookInk
                lda lookRow
                lsr
                lda bodyShape,x
                and bodyShape+secondLook-firstLook,x
                bcs +
                and #%01100110
                bcc _join
+               and #%10011001
_join           ora lookInk
                sta (bitmapPointer),y
                iny
                sta (bitmapPointer),y
                iny
                inc lookIndex
                inc lookRow
                dec lookCount
                beq +
                cpy #8
                bcc _mixed
                jmp _below
+               rts

columnLines     .byte 0,5,10,15,20,25,30,35,40,45,50,55,60,65,70,70,70 ; Raster lines for so many rows.
columnDeadline  .byte 242,220                 ; The last line to draw at. NTSC has a spare frame after five ticks.
ownPixels       .byte %00110011,%11001100     ; Counts of both pixels in a byte.
ownInk          .byte %01010101,%10101010
lookStart       .byte firstLook,secondLook
; The counts of one player in a byte, masked, as two pixels of the bitmap in either half of a byte.
shapeOf         .for counts := 0, counts < 256, counts += 1
pixels          := (((counts & $0f) != 0) ? %1100 : 0) | (((counts & $f0) != 0) ? %0011 : 0)
                .byte pixels*17
                .endfor
