; Unpack the title picture, and the front end from the RAM below the I/O registers.
; ZX02 decompressor (c) 2022 DMSC, MIT licence. See ../shared/ZX02-LICENSE.txt.

frontBase       = $6100                       ; Unused coverage planes hold the front end.
packedFront     = $cb00                       ; The end of the last block lies below the I/O registers.
pictureColours  = fieldBitmap+13*320          ; Two tables of 520 bytes follow the bitmap.
allRamMapping   = $34
decoder         = $f7
decoderOffset   = decoder+1                   ; High byte of the last distance.
decoderInput    = decoder+2
decoderOutput   = decoder+4
decoderBits     = decoder+6
decoderMatch    = decoder+7

; Move the packed front end below the I/O registers, once at the start.
; In: block at $6000. Out: block at $cb00. Clobbers: A, X, Y.
storeFront      lda #allRamMapping
                sta cpuMemoryPort
                ldx #>($e000-packedFront)
                ldy #0
_read           lda $6000,y
_write          sta packedFront,y
                iny
                bne _read
                inc _read+2
                inc _write+2
                dex
                bne _read
                lda #gameRamMapping
                sta cpuMemoryPort
                rts

; Unpack a block with interrupts off and the screen dark.
; In: Y offset into blockTable. Out: block unpacked. Clobbers: A, X, Y.
unpackBlock     sei
                ldx #0
-               lda blockTable,y
                sta decoderOffset,x
                iny
                inx
                cpx #6
                bne -
                stx decoderMatch              ; Any value: the first match sets it.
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
                rts
_put            sta (decoderOutput),y
                inc decoderOutput
                bne +
                inc decoderOutput+1
                inc decoderMatch+1
+               dex
                rts

; Distance, source, target and the first control bits.
blockTable      .byte 0
                .word packedPicture,fieldBitmap
                .byte $80
frontBlock      = * - blockTable
                .byte 0
                .word packedFront,frontBase
                .byte $80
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
showTitle       jsr loadFront
                ldy #0
                jsr unpackBlock
                lda #titleState
                sta state
                jsr drawTitle
                jmp showText

; Leave a match for its result, or for the title after a demonstration.
; In: scores. Out: result shown. Clobbers: A, X, Y.
showResult      lda demo
                bne endDemo
                jsr loadFront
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

loadFront       jsr darkenScreen
                jsr initialiseSound
                ldy #frontBlock
                jmp unpackBlock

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
