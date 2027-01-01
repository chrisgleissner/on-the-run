; Everything outside a match: title, menu, help, hall of fame, results and the tune.

; Print a list of texts. Each entry holds row, column, colour and the characters up to a zero.
; In: A/Y address of a list that ends with a row of 255. Out: texts. Clobbers: A, X, Y.
printList       sta sourcePointer
                sty sourcePointer+1
                ldy #0
_entry          lda (sourcePointer),y
                bmi _done
                tax
                jsr pointToScreenRow
                iny
                lda (sourcePointer),y
                sta screenColumn
                iny
                lda (sourcePointer),y
                sta textColour
                iny
_character      lda (sourcePointer),y
                beq _next
                jsr putCharacter
                iny
                bne _character
_next           iny
                bne _entry
_done           rts

; Write a text up to its zero at the current position. In: A/Y address. Clobbers: A, X, Y.
putText         sta sourcePointer
                sty sourcePointer+1
                ldy #0
-               lda (sourcePointer),y
                beq +
                jsr putCharacter
                iny
                bne -
+               rts

; Write one character in the current colour. In: A code, screen pointers and column.
; Out: column advanced. Clobbers: A; X, Y preserved.
putCharacter    sty savedColumn
                ldy screenColumn
                sta (screenPointer),y
                lda textColour
                sta (colourPointer),y
                inc screenColumn
                ldy savedColumn
                rts

; Write a digit pair or a single digit. In: A packed decimal. Clobbers: A.
putRating       cmp #$10                      ; The first digit may stay blank.
                bcs putDecimal
                pha
                lda #spaceGlyph
                jsr putCharacter
                pla
                jmp putDigit
putDecimal      pha
                lsr
                lsr
                lsr
                lsr
                ora #"0"
                jsr putCharacter
                pla
putDigit        and #15
                ora #"0"
                jmp putCharacter

; Write a score of five digits without leading zeros. In: X player. Clobbers: A, X, Y.
putScore        lda scoreHundreds,x
                ldy score,x
putPoints       sty savedGlyph
                ldx #0
                jsr _pair
                lda savedGlyph
                jsr _pair
                lda #"0"                      ; Points come in tens.
                jmp putCharacter
_pair           pha
                lsr
                lsr
                lsr
                lsr
                jsr _digit
                pla
                and #15
_digit          bne +
                cpx #0
                bne +
                lda #spaceGlyph
                jmp putCharacter
+               inx
                jmp putDigit

; Write a rival's name without its leading blanks. In: A rival. Clobbers: A, Y.
putRival        asl
                asl
                asl
                tay
                lda #nameLength
                sta counter
_character      lda rivalNames,y
                cmp #spaceGlyph
                beq +
                jsr putCharacter
+               iny
                dec counter
                bne _character
                rts

; Set the position for the calls above. In: X row, A column, Y colour. Clobbers: A.
moveTo          sta screenColumn
                sty textColour
                jmp pointToScreenRow

; Blank the rows from X to the bottom. Clobbers: A, X, Y.
clearRows       jsr pointToScreenRow
                ldy #screenColumns-1
                lda #spaceGlyph
-               sta (screenPointer),y
                dey
                bpl -
                inx
                cpx #screenRows
                bne clearRows
                lda #0
                ldx #7
-               sta frontKind,x
                dex
                bpl -
                rts

; Draw a rounded frame from frameLeft to frameRight. In: X top row, A height, Y colour. Clobbers: A, X, Y.
drawFrame       sty textColour
                sta counter
                ldy #frameTopLeftGlyph
                jsr _line
_side           jsr pointToScreenRow
                ldy frameLeft
                sty screenColumn
                lda #frameLeftGlyph
                jsr putCharacter
                ldy frameRight
                sty screenColumn
                lda #frameRightGlyph
                jsr putCharacter
                inx
                dec counter
                bne _side
                ldy #frameBottomLeftGlyph
_line           sty savedGlyph
                jsr pointToScreenRow
                lda frameLeft
                sta screenColumn
                lda savedGlyph
                jsr putCharacter
-               lda #lineGlyph
                jsr putCharacter
                ldy screenColumn
                cpy frameRight
                bne -
                ldy savedGlyph
                iny
                tya
                jsr putCharacter
                inx
                rts

; Place a sprite of the interface. In: X slot, A kind (0 off), Y index into spritePlaces.
; Clobbers: A, Y.
placeSprite     sta frontKind,x
                lda spritePlaces,y
                sta frontX,x
                lda spritePlaces+1,y
                sta frontY,x
                rts

; Show and animate the interface sprites. The frame loop calls this outside a match.
; X positions are in two-pixel units. Clobbers: A, X, Y.
updateFrontSprites
                lda #0
                sta spriteXHighBits
                sta frontEnable
                sta frontMulticolour
                ldx #spriteCount-1
_sprite         txa
                asl
                tay
                lda frontY,x
                sta vicSpriteY,y
                lda frontX,x
                asl
                rol spriteXHighBits
                sta vicSpriteX,y
                lda frontColour,x
                sta vicSpriteColour,x
                lda frontKind,x
                cmp #1
                rol frontEnable
                cmp #headKind
                beq _head
                cmp #sleepKind
                bne +
                lda #closedEyes
                bne _set
+               cmp #goldImage
                bcc _ring
                tay
                cmp #starImage                ; Only gold uses several colours.
                rol frontMulticolour
                lda frontMulticolour
                eor #1
                sta frontMulticolour
                jsr animateImage
                jmp _placed
_ring           sta savedGlyph                ; Pairs of images alternate.
                lda videoFrame
                lsr
                lsr
                lsr
                lsr
                and #1
                clc
                adc savedGlyph
                bne _set
_head           txa                           ; The two serpents blink and look around in turn.
                asl
                asl
                asl
                asl
                asl
                adc videoFrame
                lsr
                lsr
                lsr
                lsr
                tay
                lda headDance,y
_set            cmp #ringImage                ; Heads use several colours.
                rol frontMulticolour
                pha
                lda frontMulticolour
                eor #1
                sta frontMulticolour
                pla
                jsr setImage
_placed         dex
                bpl _sprite
                lda state                     ; A sparkle wanders over the letters of the title.
                bne _enable
                jsr animateScene
                lda videoFrame
                lsr
                lsr
                lsr
                lsr
                lsr
                and #7
                tay
                lda sparkleX,y
                asl
                sta vicSpriteX+14
                bcc +
                lda spriteXHighBits
                ora #popupSprite
                sta spriteXHighBits
+               lda sparkleY,y
                sta vicSpriteY+14
                lda videoFrame
                lsr
                lsr
                and #7
                tay
                lda sparkleColour,y
                beq _enable
                sta vicSpriteColour+7
                lda frontEnable
                ora #popupSprite
                sta frontEnable
_enable         lda spriteXHighBits
                sta vicSpriteXHigh
                lda frontEnable
                sta vicSpriteEnable
                lda frontMulticolour
                sta vicSpriteMulticolour
                rts

headKind        = 1                           ; Larger kinds are the first image of a pair.
sleepKind       = 2
headDance       .byte 4,4,4,0,0,closedEyes,0,0,3,3,3,0,0,closedEyes,wideEyes,wideEyes
frontKind       .fill 8,0
frontX          .fill 8,0
frontY          .fill 8,0
frontColour     .fill 8,0
frontEnable     .byte 0
frontMulticolour .byte 0
; X in two-pixel units, Y in lines.
spritePlaces    .byte 28,171                  ; Rival card.
                .byte 26,168, 26,192, 26,216  ; Three help items.
                .byte 18,68, 154,68           ; Both sides of the result.
; The sparkle's place for each eighth of the cycle, and how it flares up and fades.
sparkleX        .byte 46,113,85,73,148,85,46,85
sparkleY        .byte 75,75,75,77,75,75,75,75  ; Above the glow, whose timing sprites disturb.
sparkleColour   .byte 12,15,1,1,15,12,0,0
textColour      .byte 0
savedColumn     .byte 0
savedGlyph      .byte 0
counter         .byte 0
frameLeft       .byte 2
frameRight      .byte 37

