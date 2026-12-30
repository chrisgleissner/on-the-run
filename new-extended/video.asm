; Configure the VIC raster split and update the on-screen sprites.
; The field uses bitmap mode and the interface uses character mode.

fieldScreen = $8400
fieldBitmap = $a000
fieldSprites = $8800
fieldTop = 61                   ; Switch after the bad line of the blank row below the status.
fieldBottom = 241

; Set sprite locations, IRQ vectors and bitmap screen colours.
; In: startup machine state. Out: raster split configured.
; Clobbers: A, X, Y.
setupVideo
                ldx #0
-               lda spriteGraphics,x
                sta fieldSprites,x
                inx
                cpx #fieldSpriteImageCount*spriteBytes
                bne -
                ldx #63
-               lda ghostImage,x
                sta fieldSprites+3*spriteBytes,x
                dex
                bpl -
                ldx #spriteCount-1
_configureSpriteSlot
                lda textPointer,x
                sta statusScreen+spritePointerOffset,x
                sta bannerScreen+spritePointerOffset,x
        ; Sprite pointers are relative to their VIC bank, not to CPU RAM.
                sec
                sbc #($2000-(fieldSprites-$8000))/64
                sta fieldScreen+spritePointerOffset,x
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
                jmp initialiseField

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
        ; Both banks see the character ROM here. Keep fetching blank glyphs
        ; across the bank switch, then enable the bitmap on the blank row.
                lda #$14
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
                lda #vicTextControlY
                sta vicControlY
                lda #vicTextControlX
                sta vicControlX
                lda #statusVicMemory
                sta vicMemory
                lda ciaVicBank
                ora #vicTextBank
                sta ciaVicBank
_done           pla
                tay
                pla
                tax
                pla
                rti

; Move head, ring and gold sprites to their current screen positions.
; In: match state and logical coordinates. Out: VIC sprite coordinates and enable mask.
; Clobbers: A, X, Y.
updateSprites   lda state
                cmp #matchState
                bne _hide
                lda levelPause
                bne _hide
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
                lda #0
                sta spriteXHighBits
                ldx #spriteCount-1
                ldy #2*(spriteCount-1)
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
                lda levelIndex
                cmp #2
                lda #figureMask
                bcs _enable
                lda #figureMask & $1f
                bne _enable
_hide           lda #0
_enable         sta vicSpriteEnable
                rts

textPointer .byte $80,$80,$82,$81,$81,$83
figureColour .byte 5,4,10,7,7,3
spriteX .fill spriteCount
spriteY .fill spriteCount

; Keep bitmap colours uniform so both identities can share a cell.

; Set every bitmap cell to the same pair of trail colours.
; In: field screen address. Out: colour nibbles for both players.
; Clobbers: A, X.
initialiseField
                lda #fieldColourNibbles
                ldx #0
_initializeScreenPages
                sta fieldScreen,x
                sta fieldScreen+$100,x
                sta fieldScreen+$200,x
                sta fieldScreen+$300,x
                inx
                cpx #248
                bne _initializeScreenPages
                lda #fieldColourNibbles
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
        .for page := $a0, page < $c0, page += 1
        .byte page
        .endfor
        .for region := 0, region < len(coverageBlocks), region += 1
        .for page := coverageBlocks[region] >> 8, page < coverageLimits[region] >> 8, page += 1
        .byte page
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

drawTop .byte 0
