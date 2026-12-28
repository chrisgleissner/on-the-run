; Reuse five VIC sprites in two screen halves.
; Accept a passed raster threshold because sprite DMA can hide the exact line.

; Wait to reuse the hardware sprites for the requested half of the screen.
; In: A raster threshold, X sprite buffer offset. Out: VIC sprite registers and pointers.
; Clobbers: X, Y.
showSpriteHalf
                cmp vicRaster
                bcc +
                bne showSpriteHalf
+
                ldy #0
_copySpriteRegisters
                lda spriteBuffer,x
                sta vicSpriteX,y
                inx
                iny
                cpy #spritePositionBytes
                bne _copySpriteRegisters
                lda spriteBuffer,x
                sta vicSpriteX+16
                lda spriteBuffer+1,x
                sta screenRam+spritePointerOffset
                lda spriteBuffer+2,x
                sta vicSharedColourOne
                lda spriteBuffer+3,x
                sta vicSharedColourTwo
                lda spriteBuffer+4,x
                sta vicMarkerColour
                rts
