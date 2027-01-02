; Configure the VIC raster split and update the on-screen sprites.
; The field uses bitmap mode and the interface uses character mode.

fieldScreen = $8400
fieldBitmap = $a000
fieldSprites = $8000                          ; The first 16 images.
fieldSpritesHigh = $8800                      ; The other four.
fieldTop = 61                   ; Switch after the bad line of the blank row below the status.
fieldBottom = 241
titleTop = 252                  ; Below the text of the previous frame.
titleSplit = 156                ; Within the blank row below the picture.

; Save registers when the RAM IRQ vector bypasses the KERNAL prologue.
; In: hardware IRQ stack frame. Out: continues into the common handler.
; Clobbers: none on return.
hardwareRasterIrq
                pha
                txa
                pha
                tya
                pha

; Switch VIC mode at the top and bottom of the field.
; In: registers already stacked. Out: VIC registers and next raster line.
; Clobbers: none on return.
kernalRasterIrq
                lda cpuMemoryPort             ; The unpacker hides the I/O registers.
                pha
                lda #gameRamMapping
                sta cpuMemoryPort
                lda #vicRasterInterrupt
                sta vicInterruptStatus
                lda state
                beq _title
                lda vicRaster
                cmp #fieldBottom
                bcs _bottom
                lda #fieldBottom
                sta vicRaster
                lda state
                cmp #matchState
                bne _done
                lda levelPause
                bne _banner
        ; The row at the split is blank in both modes, so a change within its lines stays unseen.
_bitmap         lda #$14                      ; Both banks show the character ROM here.
                sta vicMemory
                lda ciaVicBank
                and #255-vicBankBits
                ora #vicFieldBank
                sta ciaVicBank
                lda #fieldVicMemory
                sta vicMemory
                lda #vicBitmapControlX
                ora fieldShake
                sta vicControlX
                lda #vicBitmapControlY
                sta vicControlY
                lda state
                beq _done
                jsr soundOfMatch
                jmp _done
_banner         lda #bannerVicMemory
                sta vicMemory
                jsr soundOfMatch
                jmp _done
_bottom         inc framesPassed
                lda #fieldTop
                sta vicRaster
_text           lda #vicBlackControlY         ; An invalid mode stays black during the change.
                sta vicControlY
                lda #statusVicMemory
                sta vicMemory
                lda ciaVicBank
                ora #vicTextBank
                sta ciaVicBank
                lda #vicBlackTextControlY     ; Fetch blank glyphs before showing any.
                sta vicControlY
                lda #vicTextControlX
                sta vicControlX
                lda #vicTextControlY
                sta vicControlY
_done           pla
                sta cpuMemoryPort
                pla
                tay
                pla
                tax
                pla
_return         rti

; The title shows its picture above and the text screen below a blank row.
_title          lda vicRaster
                cmp #titleTop
                bcs _picture
                cmp #titleSplit
                bcs _panel
                jsr drawScene
                jmp _done
_picture        lda #sceneTop
                sta vicRaster
                bne _bitmap
_panel          lda #titleTop
                sta vicRaster
                bne _text

; Swallow the RESTORE key.
ignoreNmi       rti

; Move head, ring and gold sprites to their current screen positions.
; In: match state and logical coordinates. Out: VIC sprite coordinates and enable mask.
; Clobbers: A, X, Y.
updateSprites   inc animationTick
                lda state
                cmp #matchState
                bne +
                lda levelPause
                beq _show
                lda #0
                sta vicSpriteEnable
                rts
+               lda #0
                sta vicSpriteDoubleWidth
                sta vicSpriteDoubleHeight
                sta vicBorder
                jmp updateFrontSprites
_show
                ldx #1
_copyFigurePositions
                lda playerX,x
                sta spriteX,x
                lda playerY,x
                sta spriteY,x
                lda goldPositionX,x
                sta spriteX+3,x
                lda goldPositionY,x
                sta spriteY+3,x
                dex
                bpl _copyFigurePositions
                lda goldPositionX+starSlot
                sta spriteX+6
                lda goldPositionY+starSlot
                sta spriteY+6
                lda ghostX
                sta spriteX+5
                lda ghostY
                sta spriteY+5
                ldx #1                        ; Show the heads and the ghost between two units as well.
_fine           ldy movementFraction,x
                lda headStepX,x
                jsr halfUnit
                sta fineX,x
                bcc +
                dec spriteX,x
+               ldy movementFraction,x
                lda headStepY,x
                jsr halfUnit
                sta fineY,x
                bcc +
                dec spriteY,x
+               cpx chaser
                bne +
                lda spriteX,x                 ; The ring stays around its head.
                sta spriteX+2
                lda spriteY,x
                sta spriteY+2
                lda fineX,x
                sta fineX+2
                lda fineY,x
                sta fineY+2
+               dex
                bpl _fine
                ldy ghostFraction
                lda ghostStep
                jsr halfUnit
                sta fineX+5
                bcc +
                dec spriteX+5
+               ldy ghostFraction
                lda ghostStep+1
                jsr halfUnit
                sta fineY+5
                bcc +
                dec spriteY+5
+               lda starFlight                ; The star zooms in from the far side and slows down.
                beq _landed
                tay
                lda flightWay,y
                ldy spriteX+6
                cpy #80
                bcc +
                eor #255
                adc #0                        ; Carry is set.
+               clc
                adc spriteX+6
                sta spriteX+6
_landed         lda burstTime
                beq +
                jsr placeBurst
+               jsr movePopup
                jsr animateSprites
                jsr animateBurst
                lda catchTime
                beq +
                jsr moveCatch
                lda #catchSprites
+               ora burstBit
                sta vicSpriteDoubleWidth
                sta vicSpriteDoubleHeight
                eor #255
                and #fieldSpriteMulticolourMask
                sta vicSpriteMulticolour
                lda #0
                sta spriteXHighBits
                ldx #spriteCount
                ldy #2*spriteCount
_writeSpritePosition
                lsr fineY,x
                lda spriteY,x
                rol
                ; ROL clears carry for valid field Y coordinates.
                adc #spriteOriginY
                sta vicSpriteY,y
                lsr fineX,x
                lda spriteX,x
                rol
                ; Shift the ninth bit into the packed VIC X register.
                rol spriteXHighBits
                clc
                adc #spriteOriginX
                bcc +
                inc spriteXHighBits
+               sta vicSpriteX,y
                dey
                dey
                dex
                bpl _writeSpritePosition
                lda spriteXHighBits
                sta vicSpriteXHigh
                lda #catchSprites | baseSprites & %111
                ldx catchTime
                beq +
                ora burstBit
                bne _write
+               lda #baseSprites
                ldx danger
                cpx #2
                bcc +
                ora #ghostSprite
+               ldx starTime
                beq _enable
                cpx #starWarning
                bcs +
                pha
                txa
                and #4
                tax
                pla
                cpx #0
                beq _enable
+               ora #starSprite
                bne _enable
_enable         ora burstBit
                ldx popupTime
                beq _write
                ora #popupSprite
_write          sta vicSpriteEnable
                rts

flightTicks     = 24
flightWay       .for left := 0, left <= flightTicks, left += 1
                .byte left*left/4
                .endfor

; In: A step 255, 0 or 1, Y fraction of a unit. Out: A half unit 0 or 1, carry set if it lies one unit
; back. X preserved.
halfUnit        cpy #128
                bcc _whole
                cmp #2                        ; Backwards: one unit back and half a unit forth.
                and #1
                rts
_whole          lda #0
                rts

; Raise the notice in the last sprite and let it fade.
; In: popup state. Out: sprite position and colour. Clobbers: A, X.
movePopup       lda popupTime
                beq _done
                dec popupTime
                ldx popupColour
                cmp #12
                bcs +
                ldx #greyColour
+               stx vicSpriteColour+7
                and #3
                bne _done
                lda spriteY+7
                cmp #popupTopLimit            ; Above the field its picture is not loaded.
                bcc _done
                dec spriteY+7
_done           rts

; Announce points above a head. In: A tens in packed decimal, X player. X preserved. Clobbers: A, Y.
showPoints      pha
                lsr
                lsr
                lsr
                lsr
                beq _plus
                ora #"0"
                bne _first
_plus           lda #"+"
_first          sta popupText
                pla
                and #15
                ora #"0"
                sta popupText+1
                lda #"0"
                sta popupText+2

; Draw popupText into the last sprite at a head. In: X player. Clobbers: A, Y; X preserved.
startPopup      lda playerColours,x
                sta popupColour
                lda playerX,x
                sta spriteX+7
                lda playerY,x
                sec
                sbc #6
                cmp #popupTopLimit
                bcs +
                adc #16                       ; No room above: start below the head.
+               sta spriteY+7
                lda #popupTicks
                sta popupTime
                stx popupPlayer
                ldx #2
_glyph          lda popupText,x
                jsr pointToGlyph
                txa
                clc
                adc #<(popupImage+6*3)
                sta otherPointer
                lda #>popupImage
                sta otherPointer+1
                ldy #0
_line           lda (bitmapPointer),y
                sty scratchByte
                ldy #0
                sta (otherPointer),y
                lda otherPointer
                clc
                adc #3
                sta otherPointer
                ldy scratchByte
                iny
                cpy #7
                bne _line
                dex
                bpl _glyph
                ldx popupPlayer
                rts

; In: A glyph below 64. Out: bitmapPointer at its eight lines. Clobbers: A.
pointToGlyph    pha
                asl
                asl
                asl
                sta bitmapPointer
                pla
                lsr
                lsr
                lsr
                lsr
                lsr
                clc
                adc #>characterRam
                sta bitmapPointer+1
                rts

popupImage      = $8900                       ; Drawn from the font; a catch uses four images from here.
popupSprite     = %10000000
popupTicks      = 40
popupTopLimit   = 11

; Choose the images and changing colours of all sprites.
; The first raster lines of a sprite can lie above the split, where the VIC still reads the
; copy at $2000, so both screens receive matching pointers.
; In: game state. Out: sprite pointers and colours. Clobbers: A, X, Y.
animateSprites  ldx #1
_head           lda ghostFreeze,x
                beq _awake
                and #4                        ; A frozen head flashes in the ghost's colour.
                lsr
                lsr
                tay
                lda frozenColour,y
                bne +
                lda figureColour,x
+               sta vicSpriteColour,x
                lda #closedEyes
                bne _setHead
_awake          lda figureColour,x
                sta vicSpriteColour,x
                lda catchTime                 ; Whoever lost the turn shuts its eyes.
                beq +
                cpx turnWinner
                beq +
                lda #closedEyes
                bne _setHead
+
                cpx chaser
                bne _runner
                lda headStart
                beq _look
                lda #closedEyes               ; The chaser waits out the lead.
                bne _setHead
_runner         lda headGap
                cmp #nearRange
                bcs _look
                lda #wideEyes
                bne +
_look           lda #0
+               sta imageBase
                lda motionIdle,x
                cmp #25
                bcs _ahead
                ldy travelDirection,x
                lda directionForStick,y
                clc
                adc #1
                adc imageBase
                bne _setHead
_ahead          lda videoFrame                ; An idle serpent blinks now and then.
                and #$7c
                bne +
                lda #closedEyes
                bne _setHead
+               lda imageBase
_setHead        jsr setImage
                dex
                bpl _head
                ldx #2
                lda #ringImage
                ldy headStart
                beq +
                lda #ringImage+1
+               jsr setImage
                ldy #goldImage
                inx
                jsr animateImage
                lda statusScreen+spritePointerOffset+3
                sta statusScreen+spritePointerOffset+4
                lda fieldScreen+spritePointerOffset+3
                sta fieldScreen+spritePointerOffset+4
                inx
                inx
                lda danger
                cmp #2
                bcc +
                ldy #ghostImage
                jsr animateImage
+               lda starTime
                beq +
                lda catchTime                 ; The letters use its sprite, and a burst its images.
                bne +
                inx
                ldy #starImage
                jsr animateImage
+       ; The ghost has two looks: its own colour while it hunts, dark while it rests and harms nobody.
                ldy #11                       ; Dark grey.
                lda ghostRest
                bne +
                ldy figureColour+5
+               sty vicSpriteColour+5
                lda #(popupImage-fieldSprites)/spriteBytes
                sta fieldScreen+spritePointerOffset+7
                rts

; Show the current step of an animation and write half of the next step into the hidden image of its pair.
; A step lasts two ticks. In: X sprite, Y first image of the pair: gold, star or ghost; animationTick.
; Out: pointers of the sprite set. Clobbers: A, Y; X preserved.
animateImage    stx savedOwner
                sty savedIndex
                lda animationTick
                lsr
                pha
                clc
                adc #1
                cpy #starImage
                beq _star
                bcs _ghost
                and #31                       ; The light runs over the gold, then it rests.
                cmp #goldSteps+2              ; By now both images show the gold at rest.
                bcc +
                jmp _resting
+               cmp #goldSteps
                bcc +
                lda #0
+               adc #starSteps
                jmp _copy
_ghost          lsr                           ; The hem flows by one pixel every other step.
                and #ghostSteps-1
                clc
                adc #starSteps+goldSteps
                bne _copy
_star           and #15
                cmp #starSteps                ; The way back mirrors the first half.
                bcc _copy
                eor #15
                adc #0                        ; Carry is set: 16 minus the step.
_copy           jsr imageAddress              ; A times 64.
                lda scratchByte
                ldx savedIndex
                cpx #starImage
                beq _own
                clc
                adc #<(otherSteps-starSteps*spriteBytes)
                sta sourcePointer
                tya
                adc #>(otherSteps-starSteps*spriteBytes)
                bne +
_own            clc
                adc #<starImages
                sta sourcePointer
                tya
                adc #>starImages
+               sta sourcePointer+1
                pla
                pha
                and #1
                eor #1
                ora savedIndex
                ldx state                     ; The field and the other screens have a bank each.
                cpx #matchState
                beq _field
                clc
                adc #spriteGraphics/spriteBytes
                jsr imageAddress
                jmp _write
_field          jsr fieldImage
                jsr imageAddress
                tya
                ora #>fieldSprites
                tay
_write          sty screenPointer+1
                lda scratchByte
                sta screenPointer
                lda animationTick
                and #1
                beq +
                lda #spriteBytes/2
+               tay
                ldx #spriteBytes/8
-               .for column := 0, column < 4, column += 1
                lda (sourcePointer),y
                sta (screenPointer),y
                iny
                .endfor
                dex
                bne -
                ldx savedOwner
_resting        lda savedIndex
                cmp #starImage
                bne +
                lda animationTick             ; The face of the star is bright, its edge is darker.
                lsr
                and #15
                tay
                lda starShade,y
                sta vicSpriteColour,x
+               pla
                and #1
                ora savedIndex
                jmp setImage

; In: A image number. Out: 64 times as much, low byte in scratchByte, high byte in Y. Clobbers: A.
imageAddress    sta scratchByte
                lsr
                ror scratchByte
                lsr
                ror scratchByte
                tay
                lda scratchByte
                and #$c0
                sta scratchByte
                rts
; Point one sprite at an image in both VIC banks.
; In: A image, X sprite. Out: pointers set; A, X preserved. Clobbers: Y.
setImage        tay
                pha
                clc
                adc #spriteGraphics/spriteBytes
                sta statusScreen+spritePointerOffset,x
                tya
                jsr fieldImage
                sta fieldScreen+spritePointerOffset,x
                pla
                rts

; In: A image. Out: A its number in the bank of the field.
fieldImage      cmp #spriteBankSplit
                bcc +
                adc #(fieldSpritesHigh-fieldSprites)/spriteBytes-spriteBankSplit-1
+               rts

; Images in the order of ../shared/sprites.py. Each set of eyes looks ahead, up, down, left, right.
wideEyes        = 5
closedEyes      = 10
ringImage       = 12
goldImage       = 14
starImage       = 16
ghostImage      = 18
starSteps       = 9                           ; As STAR_STEPS, GOLD_STEPS and GHOST_STEPS there.
goldSteps       = 8
ghostSteps      = 8
baseSprites     = %0011111
ghostSprite     = %0100000
starSprite      = %1000000
frozenColour    .byte 0,3
starShade       .byte 1,1,7,7,7,7,8,8,8,8,8,7,7,7,7,1
figureColour .byte 5,4,10,7,7,3,7,1

; Clear four pages at a time while the transition hides the old field.
; Run-time memory includes the loader's old copy of the compressed program.

; Zero four hidden bitmap or coverage pages.
; In: clear page index. Out: four cleared pages and advanced index.
; Clobbers: A, X, Y.
clearFieldSlice
                ldx clearIndex
                lda clearPageTable,x
                ; Patch the four store operands with the next page numbers.
                sta _first+2
                lda clearPageTable+1,x
                sta _second+2
                lda clearPageTable+2,x
                sta _third+2
                lda clearPageTable+3,x
                sta _fourth+2
                txa
                clc
                adc #clearPagesPerTick
                sta clearIndex
                ldy #0
                tya
_first          sta clearPagePlaceholder,y
_second         sta clearPagePlaceholder,y
_third          sta clearPagePlaceholder,y
_fourth         sta clearPagePlaceholder,y
                iny
                bne _first
                rts

; Keep the vector page outside the clear.
clearPageTable
        .byte $a0,$a1,$bc,$bd,$be,$bf         ; Rows of the bitmap that no arena covers.
        .for region := 0, region < len(coverageBlocks), region += 1
        .for clearPage := coverageBlocks[region] >> 8, clearPage < coverageLimits[region] >> 8, clearPage += 1
        .byte clearPage
        .endfor
        .endfor
        .fill (-( *-clearPageTable)) & 3,$a0  ; Fill the last group with a page that is cleared anyway.
clearPageEnd

