; Load at $0801 and unpack the game to $2000 before transferring control.
; ZX02 decompressor (c) 2022 DMSC, MIT licence. See ZX02-LICENSE.txt.

relocationBase = $8000
decoderZeroPage = $f7
offsetHigh   = decoderZeroPage      ; Previous match offset high byte, 0..255.
packedPointer     = decoderZeroPage+1 ; Next input byte, 16-bit address.
outputPointer     = decoderZeroPage+3 ; Next output byte, 16-bit address.
bitBuffer    = decoderZeroPage+5    ; Buffered control bits plus refill marker, byte 0..255.
matchPointer    = decoderZeroPage+6 ; Split back-reference address, two bytes.
basicLoadAddress = $0801
gameLoadAddress = EXT ? $1000 : $2000
basicSysToken = $9e
        * = basicLoadAddress
        .word +, 1991
        .null basicSysToken, format("%d", bootGame)
+       .word 0

; Relocate the packed extended game when necessary, then unpack and jump to it.
; In: BASIC SYS startup and build-time entry. Out: running game.
; Clobbers: A, X, Y.
bootGame        sei
.if EXT                         ; first move the packed data clear of the game
                lda #$34                      ; All RAM: the packed data reaches below the I/O registers.
                sta $01
packedPages   = (>(packedSize - 1)) + 1
                ldx #packedPages
                ldy #0
_relocateRead   lda packedGame,y
_relocateWrite  sta relocationBase,y
                iny
                bne _relocateRead
        ; Advance the absolute operands by a page without changing their low bytes.
                inc _relocateRead+2
                inc _relocateWrite+2
                dex
                bne _relocateRead
.endif
                ldy #7
-               ldx initialDecoderState-1,y
                stx offsetHigh-1,y
                dey
                bne -



; Decode the next literal run and copy it into output RAM.
; In: X zero, Y zero, initialized decoder pointers. Out: advanced input and output pointers.
; Clobbers: A, X.
readLiterals    inx
                jsr readLength
_copyLiteralByte
                jsr readByte
                jsr writeByte
                bne _copyLiteralByte
                asl bitBuffer
                bcs readNewOffset
                inx
                jsr readLength

; Copy a back-reference from already decoded output; overlaps are allowed.
; In: X length, carry from decoder, previous offset. Out: advanced output pointer.
; Clobbers: A, X, Y.
copyMatch       lda outputPointer+1
                sbc offsetHigh
                sta matchPointer+1
_copyMatchByte  ldy outputPointer
                lda (matchPointer),y
                ldy #0
                jsr writeByte
                bne _copyMatchByte
                asl bitBuffer
                bcc readLiterals

; Decode a replacement offset and its match length.
; In: X zero, Y zero, next input token. Out: new offset and match, or end of stream.
; Clobbers: A, X.
readNewOffset   inx
                jsr readLength
                beq bootComplete
                dex
                txa
                lsr
                sta offsetHigh
                jsr readByte
                ror
                eor #$ff
                sta matchPointer
                ldx #1
                jsr testLengthBit
                inx
                bcc copyMatch

; Shift one data bit into the accumulated length.
; In: bit buffer and length in A. Out: updated length in X.
; Clobbers: A, X.
appendLengthBit
                asl bitBuffer
                rol
                tax

; Read the interleaved Elias code, replenishing the bit buffer as needed.
; In: X leading length bits, Y zero. Out: X decoded length; flags from X and the control bit.
; Clobbers: A, X.
readLength      asl bitBuffer
                bne testLengthBit
                jsr readByte
                rol
                sta bitBuffer

; Continue reading length bits while carry is set.
; In: X accumulated length and carry control bit. Out: A and X length on return.
; Clobbers: A, X.
testLengthBit   txa
                bcs appendLengthBit
decoderReturn   rts
bootComplete    jmp START
readByte        lda (packedPointer),y
                inc packedPointer
                bne decoderReturn
                inc packedPointer+1
                rts
writeByte       sta (outputPointer),y
                inc outputPointer
                bne +
                inc outputPointer+1
                inc matchPointer+1
+               dex
                rts

initialDecoderState     .byte 0
        .word EXT ? relocationBase : packedGame, gameLoadAddress
        .byte $80,$ff
packedGame    .binary "../build/game.zx02"
packedSize    = * - packedGame
.if EXT
        .cerror packedSize > $6000, "the packed data would reach other data"
.endif
