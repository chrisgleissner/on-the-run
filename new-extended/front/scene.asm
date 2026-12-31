; Bring the title picture to life: a dusk glow behind the word, rippling water, flicking tongues
; and blinking eyes. The glow changes the background colour from line to line, so it costs none of
; the three colours of a cell. The water shifts each of its lines sideways.

pictureTop      = 51
glowTop         = pictureTop+60               ; As GLOW_TOP and GLOW in ../art/title.py.
waterTop        = pictureTop+87
waterLines      = 16
sceneTop        = glowTop-2

; Draw the lines of the glow and the water. This runs in the raster interrupt.
; In: line sceneTop. Out: split below the picture requested. Clobbers: A, X.
drawScene       lda #titleSplit
                sta vicRaster
                ldx #glowTop
_glow           lda glowColour-glowTop,x
-               cpx vicRaster
                bne -
                sta vicBackground
                inx
                cpx #glowTop+glowLines
                bne _glow
_water          lda waterShift-waterTop,x
-               cpx vicRaster
                bne -
                sta vicControlX
                inx
                cpx #waterTop+waterLines
                bne _water
                rts

; Prepare the next frame of the water and move the serpents' faces.
; In: videoFrame. Out: waterShift, sprites 3 to 6. Clobbers: A, X, Y.
animateScene    lda videoFrame
                lsr
                lsr
                sta counter
                ldx #waterLines-1
_line           txa
                asl
                adc counter
                and #15
                tay
                lda ripple,y
                cpx #6                        ; The water is calmer near the horizon.
                bcs +
                lsr
+               ora #vicBitmapControlX
                sta waterShift,x
                dex
                bpl _line

        ; Two tongues, then two eyelids.
                lda frontMulticolour
                and #%10000111
                sta frontMulticolour
                ldx #3
_face           lda videoFrame
                clc
                adc faceDelay,x
                cpx #2
                bcs _lid
                cmp #40                       ; The tongue darts out three times in a row.
                bcs _next
                lsr
                lsr
                lsr
                and #1
                clc
                adc #tongueImage
                bne _show
_lid            cmp #9
                bcs _next
                lda #lidImage
_show           sta fieldScreen+spritePointerOffset+3,x
                lda faceColour,x
                sta vicSpriteColour+3,x
                txa
                asl
                tay
                lda faceX,x
                sta vicSpriteX+6,y
                lda faceY,x
                sta vicSpriteY+6,y
                lda faceHigh,x
                ora spriteXHighBits
                sta spriteXHighBits
                lda faceBit,x
                ora frontEnable
                sta frontEnable
_next           dex
                bpl _face
                rts

; Copy the images of the faces behind the sparkle. Clobbers: A, X.
loadFaces       lda #0
                ldx #3*spriteBytes-1
-               sta popupImage+spriteBytes,x
                dex
                cpx #255
                bne -
                ldx #faceArtEnd-faceArt-1
-               lda faceArt,x
                ldy faceArtPlace,x
                sta popupImage+spriteBytes,y
                dex
                bpl -
                rts

tongueImage     = (popupImage-fieldSprites)/spriteBytes+1
lidImage        = tongueImage+2
faceDelay       .byte 0,150,60,200
faceColour      .byte lightRedColour,lightRedColour,greenColour,purpleColour
faceX           .byte <(24+307),24+43,<(24+290),24+26
faceY           .byte 50+55,50+61,50+52,50+54
faceHigh        .byte %00001000,0,%00100000,0
faceBit         .byte %00001000,%00010000,%00100000,%01000000

faceArt         .byte %00000001,%10000000     ; Tongue, fork up.
                .byte %11111110,%00000000
                .byte %11111110,%00000000
                .byte %00000001,%10000000
                .byte %00000000,%01000000     ; Tongue, curled down.
                .byte %11111000,%00000000
                .byte %11111111,%00000000
                .byte %00000111,%11000000
                .byte %00000000,%11000000
                .byte %00111111,%11000000     ; Eyelid.
                .byte %01111111,%11100000
                .byte %11111111,%11110000
                .byte %11111111,%11110000
                .byte %11111111,%11110000
                .byte %01111111,%11100000
                .byte %00000000,%00000000
faceArtEnd
faceArtPlace    .for line := 0, line < 4, line += 1
                .byte 6+3*line,7+3*line
                .endfor
                .for line := 0, line < 5, line += 1
                .byte 64+6+3*line,64+7+3*line
                .endfor
                .for line := 0, line < 7, line += 1
                .byte 128+3*line,129+3*line
                .endfor

ripple          .byte 1,2,2,3,3,3,2,2,1,1,0,0,0,0,1,1
glowColour      .byte 6,0,0,6,0,0,6,0,6,0,6,6,6,0,6,6,6,6,4,6,4,4,4,10,10,10,0
glowLines       = * - glowColour
waterShift      .fill waterLines+1,vicBitmapControlX
                .cerror glowTop+glowLines != waterTop, "the water starts below the glow"
