variedChimes = false

updateSound     lda headStart
                cmp #tagHeadStart-12
                bne +
                lda #$6b
                ldy #$11
                jsr strike
+               lda headDistance
                .include "../shared/pad.asm"
