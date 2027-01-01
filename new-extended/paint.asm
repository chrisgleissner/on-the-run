; Paint an arena from its theme and light it up.
; A wall cell looks at its neighbours, so walls of any shape join without seams. themes.asm explains the cells.

cellsPerQuarter = 5
floorOffset     = 4*cellsPerQuarter*8

; Unpack all arenas to the bitmap and keep the record and the theme of the current one.
; In: arena, black field. Out: arenaRecord, themeBuffer, floorCells. Clobbers: A, X, Y.
selectArena     ldy #arenaBlock
                jsr unpackBlock
                lda #<allArenas
                sta sourcePointer
                lda #>allArenas
                sta sourcePointer+1
                ldx arena
                beq _found
-               lda sourcePointer
                clc
                adc #arenaSize
                sta sourcePointer
                bcc +
                inc sourcePointer+1
+               dex
                bne -
_found          ldy #arenaSize-1
-               lda (sourcePointer),y
                sta arenaRecord,y
                dey
                bpl -
                ldx arenaTheme
                lda themeLow,x
                sta sourcePointer
                lda themeHigh,x
                sta sourcePointer+1
                ldy #themeSize-1
-               lda (sourcePointer),y
                sta themeBuffer,y
                dey
                cpy #$ff
                bne -
                ldy #floorOffset
                ldx #0
-               lda (sourcePointer),y
                sta floorCells,x
                iny
                inx
                cpx #32
                bne -

; Give the second serpent its colour, or another one when walls or floor have that colour already.
; In: mode, rival, arena record. Out: playerColours+1, figureColour+1. Clobbers: A, X, Y.
chooseRivalColour
                ldx #purpleColour             ; Every rival has a colour of its own.
                lda mode
                bne +
                ldy rival
                ldx rivalColour,y
+               ldy #spareColourEnd-spareColours-1
_check          stx wallInk
                lda arenaRecord+23
                jsr _compare
                beq _taken
                lda arenaRecord+24
                jsr _compare
                beq _taken
                stx playerColours+1
                stx figureColour+1
                rts
_taken          ldx spareColours,y
                dey
                bpl _check
                stx playerColours+1
                stx figureColour+1
                rts
_compare        pha                           ; Zero flag: one of the two nibbles is this colour.
                and #15
                cmp wallInk
                beq +
                pla
                lsr
                lsr
                lsr
                lsr
                cmp wallInk
                rts
+               pla
                lda #0
                rts
spareColours    .byte 10,15,8,14,purpleColour ; Tried from the last to the first.
spareColourEnd

themeLow        .for theme := 0, theme < themeCount, theme += 1
                .byte <(allThemes+theme*themeSize)
                .endfor
themeHigh       .for theme := 0, theme < themeCount, theme += 1
                .byte >(allThemes+theme*themeSize)
                .endfor

; Choose the shape of a wall quarter from its three neighbours and copy its cell.
wallQuarter     .macro
                lda wallMap+\2,x
                asl
                ora wallMap+\1,x
                asl
                ora wallMap+\2+\1,x
                tax
                lda shapeOffset,x
                clc
                adc #\3*cellsPerQuarter*8
                jsr copyThemeCell
                ldx rectangleRow
                .endmacro

; Paint one character row of the bitmap, walls and floor. A row takes about half a frame.
; In: next row in paintLine. Out: rendered row and advanced row index. Clobbers: A, X, Y.
paintWallRow    ldx paintLine
                bne +
                inx                           ; The row below the status stays blank.
+               stx paintLine
                lda fieldRowLow,x
                sta bitmapPointer
                lda fieldRowHigh,x
                sta bitmapPointer+1
                lda #<themeBuffer
                sta sourcePointer
                lda #>themeBuffer
                sta sourcePointer+1
                lda paintLine
                sec
                sbc #1
                lsr
                tay
                lda mapRow,y
                sta rectangleRow
                lda #mapWidth
                sta rectangleIndex
                bcs _lower
_upper          ldx rectangleRow
                lda wallMap,x
                beq _upperFloor
                .wallQuarter -1,-mapWidth,0
                .wallQuarter 1,-mapWidth,1
                jmp _upperNext
_upperFloor     lda #floorOffset
                jsr copyThemeCell
                lda #floorOffset+8
                jsr copyThemeCell
_upperNext      inc rectangleRow
                dec rectangleIndex
                bne _upper
                beq _done
_lower          ldx rectangleRow
                lda wallMap,x
                beq _lowerFloor
                .wallQuarter -1,mapWidth,2
                .wallQuarter 1,mapWidth,3
                jmp _lowerNext
_lowerFloor     lda #floorOffset+16
                jsr copyThemeCell
                lda #floorOffset+24
                jsr copyThemeCell
_lowerNext      inc rectangleRow
                dec rectangleIndex
                bne _lower
_done           inc paintLine
                rts

; Inside, inner corner, straight along the row, straight along the column, outer corner. The index has
; bit 2 for the wall above or below, bit 1 for the one beside, bit 0 for the diagonal one.
shapeOffset     .byte 32,32,16,16,24,24,8,0

; Copy a cell of the theme to the bitmap. In: A offset in the theme. Out: bitmapPointer advanced.
; Clobbers: A, X, Y.
copyThemeCell   clc
                adc sourcePointer
                sta _read+1
                lda sourcePointer+1
                adc #0
                sta _read+2
                ldy #7
_read           lda themeBuffer,y
                sta (bitmapPointer),y
                dey
                bpl _read
                lda bitmapPointer
                clc
                adc #8
                sta bitmapPointer
                bcc +
                inc bitmapPointer+1
+               rts

; Make the field black, so that it can light up. The two status rows keep their colours.
; Clobbers: A, X.
blackenField    lda #0
                ldx #230
-               .for part := 0, part < 4, part += 1
                sta fieldScreen+screenColumns-1+230*part,x
                sta colourRam+screenColumns-1+230*part,x
                .endfor
                dex
                bne -
                rts

; Light the arena from the middle to both sides, behind a white edge.
; In: revealColumn, 0 for the middle. Out: advanced. Clobbers: A, X, Y.
revealArena     lda #screenColumns/2-1
                sec
                sbc revealColumn
                pha
                jsr colourColumn
                pla
                beq +
                tax
                dex
                txa
                jsr whitenColumn
+               lda #screenColumns/2
                clc
                adc revealColumn
                pha
                jsr colourColumn
                pla
                cmp #screenColumns-1
                bcs +
                adc #1
                jsr whitenColumn
+               inc revealColumn
                rts

; Give a column of cells its colours, or make its walls and floor white.
; In: A column. Clobbers: A, X, Y.
whitenColumn    ldx #whiteColour
                stx floorInk
                stx wallInk
                ldx #whiteColour*17
                stx wallPair
                bne +
colourColumn    ldx arenaWall
                stx wallPair
                pha
                lda arenaLight
                sta floorInk                  ; Colour RAM ignores the upper four bits.
                lsr
                lsr
                lsr
                lsr
                sta wallInk
                pla
+               sta screenColumn
                lsr
                sta rectangleRow
                lda playerColours
                asl
                asl
                asl
                asl
                ora playerColours+1
                sta floorPair
                lda #<(colourRam+screenColumns)
                sta colourPointer
                sta screenPointer
                lda #>(colourRam+screenColumns)
                sta colourPointer+1
                lda #>(fieldScreen+screenColumns)
                sta screenPointer+1
                ldx rectangleRow
_tile           ldy screenColumn
                lda wallMap,x
                beq _floor
                lda wallPair
                sta (screenPointer),y
                lda wallInk
                sta (colourPointer),y
                jsr _down
                lda wallPair
                sta (screenPointer),y
                lda wallInk
                jmp _second
_floor          lda floorPair
                sta (screenPointer),y
                lda floorInk
                sta (colourPointer),y
                jsr _down
                lda floorPair
                sta (screenPointer),y
                lda floorInk
_second         sta (colourPointer),y
                jsr _down
                txa
                clc
                adc #mapWidth
                tax
                cpx #mapWidth*mapHeight
                bcc _tile
                rts
_down           lda colourPointer
                clc
                adc #screenColumns
                sta colourPointer
                sta screenPointer
                bcc +
                inc colourPointer+1
                inc screenPointer+1
+               rts
                .cerror (<fieldScreen) != (<colourRam), "both pointers share their low byte"

; Let a gleam run over the walls now and then. In: shineColumn. Clobbers: A, X, Y.
gleamWalls      ldx shineColumn
                inc shineColumn
                cpx #screenColumns+1
                bcc +
                jmp _pause
+
                txa
                beq +
                dex                           ; The column before gets its own colour back.
                lda arenaLight
                lsr
                lsr
                lsr
                lsr
                jsr _paint
                ldx shineColumn
                dex
                cpx #screenColumns
                bcc +
                rts
+               ldy #whiteColour
                lda arenaLight
                and #$f0
                cmp #whiteColour<<4
                bne +
                ldy #yellowColour
+               tya
_paint          sta wallInk
                stx screenColumn
                txa
                lsr
                tay
        .for tileRow := 1, tileRow < mapHeight-1, tileRow += 1
                lda wallMap+tileRow*mapWidth,y
                beq +
                lda wallInk
                sta colourRam+(2*tileRow+1)*screenColumns,x
                sta colourRam+(2*tileRow+2)*screenColumns,x
+
        .endfor
_done           rts
_pause          cpx #150
                bcc _done
                lda #0
                sta shineColumn
                rts
