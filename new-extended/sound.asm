variedChimes = true

initialiseSound ldx #24
-               lda sidInitialValues,x
                sta sidRegisters,x
                dex
                bpl -
                rts

updateSound     lda state
                cmp #matchState
                bne _distant
                lda headStart
                cmp #tagHeadStart-12
                bne _distance
                lda tagNotice
                beq _distance
                lda #$6b
                ldy #$11
                jsr strikeEffect
_distance       lda playerX
                sec
                sbc playerX+1
                bcs +
                eor #$ff
                adc #1
+               sta soundDistanceX
                lda playerY
                sec
                sbc playerY+1
                bcs +
                eor #$ff
                adc #1
+               clc
                adc soundDistanceX
                bcc updatePad
_distant        lda #255
                jmp updatePad

startTagSound   lda #$1c
                ldy #$1a
                jmp strikeEffect

playGoldSound   ldx tagNotice
                beq _gold
                ldx headStart
                cpx #tagHeadStart-12
                bcc _gold
                rts                       ; Keep both notes of the tag audible.
_gold           lda #$cd
                ldy #$22
                jmp strikeEffect

strikeEffect = strike
                .include "../shared/pad.asm"

padPhase        .byte 0
padLevel        .byte 0
soundDistanceX  .byte 0
effectHold      .byte 0
