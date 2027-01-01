; Unpack blocks of the store and switch between the match and the other screens.
; ZX02 decompressor (c) 2022 DMSC, MIT licence. See ../shared/ZX02-LICENSE.txt.

pictureColours  = fieldBitmap+13*320          ; Two tables of 520 bytes follow the bitmap.
allRamMapping   = $34
decoder         = $f7
decoderOffset   = decoder+1                   ; High byte of the last distance.
decoderInput    = decoder+2
decoderOutput   = decoder+4
decoderBits     = decoder+6
decoderMatch    = decoder+7

; Unpack a block of the store. The raster interrupt goes on, so a picture stays steady meanwhile.
; The blocks are numbered in build/store.asm.
; In: Y block. Out: block unpacked. Clobbers: A, X, Y.
unpackBlock     lda blockLow,y
                sta decoderInput
                lda blockHigh,y
                sta decoderInput+1
                lda blockTarget,y
                sta decoderOutput+1
                ldx #0
                stx decoderOffset
                cpy #firstSongBlock
                bcc +
                ldx #<songHeader              ; The songs do not begin at a page.
+               stx decoderOutput
                .cerror (<fieldBitmap) != 0, "the other blocks begin at a page"
                lda #$80
                sta decoderBits
                lda #$ff
                sta decoderMatch
                lda #allRamMapping
                sta cpuMemoryPort
                ldy #0
                ldx #0
_literals       inx
                jsr _length
-               jsr _get
                jsr _put
                bne -
                asl decoderBits
                bcs _newOffset
                inx
                jsr _length
_copy           lda decoderOutput+1
                sbc decoderOffset
                sta decoderMatch+1
-               ldy decoderOutput
                lda (decoderMatch),y
                ldy #0
                jsr _put
                bne -
                asl decoderBits
                bcc _literals
_newOffset      inx
                jsr _length
                beq _end
                dex
                txa
                lsr
                sta decoderOffset
                jsr _get
                ror
                eor #$ff
                sta decoderMatch
                ldx #1
                jsr _test
                inx
                bcc _copy
_append         asl decoderBits
                rol
                tax
_length         asl decoderBits
                bne _test
                jsr _get
                rol
                sta decoderBits
_test           txa
                bcs _append
_return         rts
_end            lda #gameRamMapping
                sta cpuMemoryPort
                rts
_get            lda (decoderInput),y
                inc decoderInput
                bne _return
                inc decoderInput+1
                pha
                php                           ; The caller needs the carry.
                lda decoderInput+1            ; The store goes on in another part of memory.
                cmp #$20
                bne +
                lda #<storeTwo
                sta decoderInput
                lda #>storeTwo
                sta decoderInput+1
+               cmp #$80
                bne +
                lda #<storeThree
                sta decoderInput
                lda #>storeThree
                sta decoderInput+1
+               cmp #$a0
                bne +
                lda #>storeFour
                sta decoderInput+1
+               plp
                pla
                rts
_put            sta (decoderOutput),y
                inc decoderOutput
                bne +
                inc decoderOutput+1
                inc decoderMatch+1
+               dex
                rts

; Packed blocks and the pages that they are unpacked to.
        .if PASS == 2
        .include "../build/store.asm"
        .else
blockLow        .fill blockCount
blockHigh       .fill blockCount
blockTarget     .fill blockCount
        .endif
                .cerror decoder+8 > $ff, "the decoder leaves zero page"

; Darken the screen without cutting through a picture. Clobbers: A.
darkenScreen    lda #frameRaster
-               cmp vicRaster
                bne -
                sei
                lda #0
                sta vicSpriteEnable
                lda vicControlY
                and #$ef
                sta vicControlY
                rts

; Leave for the title. In: none. Out: title shown. Clobbers: A, X, Y.
showTitle       jsr quietScreen
                jsr unpackFront
                ldy #pictureBlock
                jsr unpackBlock
                ldx #titleSong
                jsr selectSong
                lda #titleState
                sta state
                jsr drawTitle
                jmp showText

; Leave a match for its result, or for the title after a demonstration.
; In: scores. Out: result shown. Clobbers: A, X, Y.
showResult      lda demo
                bne endDemo
                jsr quietScreen
                jsr unpackFront
                ldx #resultSong
                jsr selectSong
                lda #resultState
                sta state
                jsr drawResult

; Show the text screen from the next frame on. Clobbers: A.
showText        lda #0
                sta paused
                lda #vicTextControlY
                sta vicControlY
                lda #vicTextControlX
                sta vicControlX
                lda #statusVicMemory
                sta vicMemory
                lda ciaVicBank
                ora #vicTextBank
                sta ciaVicBank
                cli
                rts

; Fetch the code of the title and the result. Clobbers: A, X, Y.
unpackFront     ldy #frontBlock
                jmp unpackBlock

quietScreen     jsr darkenScreen
                jmp initialiseSound

; Let two computers play while nobody touches the joysticks.
; In: rival. Out: a running demonstration. Clobbers: A, X, Y.
startDemo       lda rival
                sta savedRival
                lda mode
                sta savedMode
                lda demoLevel                 ; Later layouts come with stronger players.
                clc
                adc #3
                sta rival
                lda #0
                sta mode
                inc demo
                jmp startMatch

; Return from the demonstration to the title and restore the choice.
; Clobbers: A, X, Y.
endDemo         ldx demoLevel
                dex
                bpl +
                ldx #demoLevels-1
+               stx demoLevel
                lda #0
                sta demo
                lda savedMode
                sta mode
                lda savedRival
                sta rival
                jmp showTitle

demoLevels      = 5
demoLevel       .byte demoLevels-1
