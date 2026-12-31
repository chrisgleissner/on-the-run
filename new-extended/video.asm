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

; Set sprite locations, IRQ vectors and bitmap screen colours.
; In: startup machine state. Out: raster split configured.
; Clobbers: A, X, Y.
setupVideo
                ldx #0
-               lda spriteGraphics,x
                sta fieldSprites,x
                lda spriteGraphics+$100,x
                sta fieldSprites+$100,x
                lda spriteGraphics+$200,x
                sta fieldSprites+$200,x
                lda spriteGraphics+$300,x
                sta fieldSprites+$300,x
                lda spriteGraphics+$400,x
                sta fieldSpritesHigh,x
                inx
                bne -
                lda #0                        ; The notice starts blank.
                ldx #spriteBytes-1
-               sta popupImage,x
                dex
                bpl -
                ldx #spriteCount-1
_configureSpriteSlot
                lda figureColour,x
                sta vicSpriteColour,x
                dex
                bpl _configureSpriteSlot
                lda #fieldSpriteMulticolourMask
                sta vicSpriteMulticolour
                lda #whiteColour
                sta vicSharedColourTwo
                lda #<hardwareRasterIrq
                sta hardwareIrqLow
                lda #>hardwareRasterIrq
                sta hardwareIrqHigh
                lda #<kernalRasterIrq
                sta kernalIrqLow
                lda #>kernalRasterIrq
                sta kernalIrqHigh
                lda #0
                sta videoPhase
                sta videoFrame
                lda kernalVideoStandard
                sta videoStandard
                lda #fieldTop
                sta vicRaster
                lda #vicRasterInterrupt
                sta vicInterruptStatus
                sta vicInterruptEnable
                lda #<ignoreNmi               ; RESTORE must not reach the BASIC warm start.
                sta nmiLow
                sta kernalNmiLow
                lda #>ignoreNmi
                sta nmiHigh
                sta kernalNmiHigh
                rts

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
                sta vicControlX
                lda #vicBitmapControlY
                sta vicControlY
                jmp _done
_banner         lda #bannerVicMemory
                sta vicMemory
                bne _done
_bottom         lda #fieldTop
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
updateSprites   lda state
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
                ldx chaser
                lda playerX,x
                sta spriteX+2
                lda playerY,x
                sta spriteY+2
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
                jsr movePopup
                jsr animateSprites
                lda catchTime
                beq +
                jsr moveCatch
                lda #catchSprites
+               sta vicSpriteDoubleWidth
                sta vicSpriteDoubleHeight
                eor #255
                and #fieldSpriteMulticolourMask
                sta vicSpriteMulticolour
                lda #0
                sta spriteXHighBits
                ldx #spriteCount
                ldy #2*spriteCount
_writeSpritePosition
                lda spriteY,x
                asl
                ; ASL clears carry for valid field Y coordinates.
                adc #spriteOriginY
                sta vicSpriteY,y
                lda spriteX,x
                asl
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
                bne _write
                lda #baseSprites
                ldx levelIndex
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
_enable         ldx popupTime
                beq _write
                ora #popupSprite
_write          sta vicSpriteEnable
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

; Announce points above a head. In: A packed decimal points, X player, Y award kind.
; Out: notice started for gold, stars and bites. X preserved. Clobbers: A, Y.
showPoints      cpy #lootAward
                beq +
                cpy #huntAward
                bne _silent
+               pha
                ldy #spaceGlyph
                and #$f0
                beq +
                lsr
                lsr
                lsr
                lsr
                ora #"0"
                tay
+               pla
                and #15
                ora #"0"
                sty popupText+1
                sta popupText+2
                lda #"+"
                cpy #spaceGlyph               ; Keep the sign next to a single digit.
                bne +
                sta popupText+1
                tya
+               sta popupText
                bne startPopup                ; A glyph code is never zero here.
_silent         rts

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
                cpx chaser
                bne _runner
                lda headStart
                beq _look
                lda #closedEyes               ; The chaser waits out the lead.
                bne _setHead
_runner         lda dareRate
                cmp #1
                beq _look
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
                lda videoFrame
                lsr
                lsr
                lsr
                lsr
                and #1
                pha
                ora #goldImage
                inx
                jsr setImage
                eor #1
                inx
                jsr setImage
                pla
                pha
                ora #ghostImage
                inx
                jsr setImage
                pla
                ora #starImage
                inx
                jsr setImage
                lda videoFrame
                lsr
                lsr
                and #3
                tay
                lda starColour,y
                sta vicSpriteColour+6
        ; The ghost is dark while it rests and flashes when it closes in on the runner.
                ldy #11                       ; Dark grey.
                lda ghostRest
                bne +
                ldy figureColour+5
                lda chaser
                eor #1
                tax
                jsr ghostGap
                cmp #ghostNear
                bcs +
                lda videoFrame
                and #4
                beq +
                ldy #whiteColour
+               sty vicSpriteColour+5
                lda #(popupImage-fieldSprites)/spriteBytes
                sta fieldScreen+spritePointerOffset+7
                rts

; Point one sprite at an image in both VIC banks.
; In: A image, X sprite. Out: pointers set; A, X preserved. Clobbers: Y.
setImage        tay
                pha
                clc
                adc #spriteGraphics/spriteBytes
                sta statusScreen+spritePointerOffset,x
                tya
                cmp #spriteBankSplit
                bcc +
                adc #(fieldSpritesHigh-fieldSprites)/spriteBytes-spriteBankSplit-1
+               sta fieldScreen+spritePointerOffset,x
                pla
                rts

; Images in the order of ../shared/sprites.py. Each set of eyes looks ahead, up, down, left, right.
wideEyes        = 5
closedEyes      = 10
ringImage       = 12
goldImage       = 14
starImage       = 16
ghostImage      = 18
baseSprites     = %0011111
ghostSprite     = %0100000
starSprite      = %1000000
frozenColour    .byte 0,3
figureColour .byte 5,4,10,7,7,3,1,1
starColour      .byte 1,7,1,15

; Keep bitmap colours uniform so both identities can share a cell.

; Set every bitmap cell to the same pair of trail colours.
; In: field screen address. Out: colour nibbles for both players.
; Clobbers: A, X.
initialiseField
                lda playerColours
                asl
                asl
                asl
                asl
                ora playerColours+1
                ldx #0
_initializeScreenPages
                sta fieldScreen,x
                sta fieldScreen+$100,x
                sta fieldScreen+$200,x
                sta fieldScreen+$300,x
                inx
                cpx #248
                bne _initializeScreenPages
                ldx #7
-               sta fieldScreen+248,x
                sta fieldScreen+$100+248,x
                sta fieldScreen+$200+248,x
                dex
                bpl -
                rts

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
        .for clearPage := $a0, clearPage < $c0, clearPage += 1
        .byte clearPage
        .endfor
        .for region := 0, region < len(coverageBlocks), region += 1
        .for clearPage := coverageBlocks[region] >> 8, clearPage < coverageLimits[region] >> 8, clearPage += 1
        .byte clearPage
        .endfor
        .endfor
        .fill (-( *-clearPageTable)) & 3,$fe
clearPageEnd

; Never edit a stamp while the VIC is fetching any of its three row pairs.
; A draw can encounter several bad lines, so allow 24 lines before its top.

; Wait if the raster can fetch a stamp while it is being changed.
; In: target Y and raster position. Out: safe drawing window.
; Clobbers: A.
safeStampTime
                lda levelPause
                bne _safe
                lda vicControlY
                bmi _safe
                lda targetY
                asl
                clc
                adc #stampRasterOrigin
                sta drawTop
                sec
                sbc #stampLeadRasterLines
                cmp vicRaster
                bcs _safe
                lda drawTop
                clc
                adc #stampHeightRasterLines
-               cmp vicRaster
                bcs -
_safe           rts

