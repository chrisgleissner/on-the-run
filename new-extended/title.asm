; Handle title and result input, draw the title and highlight the mode.
; The frame loop calls updateMenu once per logical tick.

; React to newly pressed directions or fire.
; In: previous and current menu input. Out: mode change, title or new match.
; Clobbers: A, X, Y.
updateMenu      jsr readMenuStick
                tax
                eor previousMenuStick
                stx previousMenuStick
                tay
                lda resultTicks
                beq +
                dec resultTicks
                rts
+               tya
                and previousMenuStick
                tay
                and #stickFire
                beq _directions
        ; Discard the menu call’s return address. Starting a match finishes the tick.
                pla
                pla
                jmp startMatch
_directions
                tya
                and #3
                beq _done
                lda state
                bne showTitle
                tya
                lsr
                lda mode
                bcs _up
                adc #1
                bne _set
_up             sbc #1
_set            and #3
                sta mode
                jmp highlightMode
_done           rts

; Merge both joystick ports and convert to active-high input.
; In: CIA joystick inputs. Out: A stick mask.
; Clobbers: A.
readMenuStick
                lda ciaJoystickTwo
                and ciaJoystickOne
                eor #$ff
                and #stickAll
                rts

; Draw the title logo, help and mode list.
; In: selected mode. Out: title state displayed.
; Clobbers: A, X, Y.
showTitle       lda #titleState
                sta state
                sta vicSpriteEnable
                jsr clearTextScreens
                lda #<logo
                sta sourcePointer
                lda #>logo
                sta sourcePointer+1
                ldx #4
_logo           jsr pointToScreenRow
                ldy #2
                lda #35
                sta scratchByte
_drawLogoCell   sty screenColumn
                ldy #0
                lda (sourcePointer),y
                ldy screenColumn
                cmp #0
                beq _blank
                lda #solidGlyph
                sta (screenPointer),y
                lda #lightGreyColour
                sta (colourPointer),y
_blank          inc sourcePointer
                bne +
                inc sourcePointer+1
+               iny
                dec scratchByte
                bne _drawLogoCell
                inx
                cpx #9
                bne _logo
                ldx #0
_help           stx screenRow
                txa
                clc
                adc #18
                tax
                jsr pointToScreenRow
                ldx screenRow
                lda helpColumn,x
                sta screenColumn
                lda helpLo,x
                ldy helpHi,x
                jsr printScreenText
                ldx screenRow
                inx
                cpx #6
                bne _help
                ldx #0
_drawModeRow    stx screenRow
                txa
                clc
                adc #12
                tax
                jsr pointToScreenRow
                ldx screenRow
                lda #15
                sta screenColumn
                lda menuTextLow,x
                ldy menuTextHigh,x
                jsr printScreenText
                ldx screenRow
                inx
                cpx #4
                bne _drawModeRow

; Highlight the selected menu mode.
; In: selected mode. Out: mode text recoloured.
; Clobbers: A, X, Y.
highlightMode   ldx #3
_colourMode     lda #12
                cpx mode
                bne +
                lda #7
+               ldy #9
                sta scratchByte
                lda menuColourLo,x
                sta colourPointer
                lda menuColourHi,x
                sta colourPointer+1
                lda scratchByte
-               sta (colourPointer),y
                dey
                bpl -
                dex
                bpl _colourMode
                rts
resultTicks .byte 0
