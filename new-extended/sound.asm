; Drive the proximity hum, the effects on voice 3 and the tune on the other screens.
; The hum itself lives in ../shared/pad.asm, which the 2K version also uses.
variedChimes = true

initialiseSound ldx #24
-               lda sidInitialValues,x
                sta sidRegisters,x
                dex
                bpl -
                lda #0
                sta padPhase
                sta effectHold
                sta effectWait
                sta effectPriority
                rts

; Update voice 3, then the hum or the tune.
; In: state, headGap. Out: SID registers. Clobbers: A, X, Y.
updateSound     jsr continueEffect
                lda state
                cmp #matchState
                beq _match
                jmp updateMusic
_match          lda paused
                ora levelPause
                ora catchTime                 ; Let the chant stand alone.
                bne _distant
                lda headGap
                jmp updatePad
_distant        lda #255
                jmp updatePad

; Start an effect unless a more important one is still sounding.
; In: A effect index. Out: first note struck. Clobbers: A, Y; X preserved.
startEffect     tay
                lda effectWait
                beq +
                cpy effectPriority            ; The table lists the effects by importance.
                bcs +
                rts
+               sty effectPriority
                lda effectStart,y
                sta effectStep
                stx savedEffectX
                jsr nextNote
                ldx savedEffectX
                rts

; Count down the current note and strike the next one.
; In: effect state. Out: updated voice 3. Clobbers: A, X, Y.
continueEffect  lda effectWait
                beq _done
                dec effectWait
                beq nextNote
_done           rts

nextNote        ldy effectStep
                lda effectNotes,y
                beq _end
                sta effectWait
                lda effectNotes+3,y
                sta effectWave
                lda effectNotes+2,y
                pha
                lda effectNotes+1,y
                tax
                tya
                clc
                adc #4
                sta effectStep
                pla
                tay
                txa
                jsr strike
                lda effectWave
                cmp #triangle
                beq _end
                sta sidRegisters+18
_end            rts

; Effects in ascending order of importance.
dareEffect      = 0
dareNearEffect  = 1
clockEffect     = 2
starAppearsEffect = 3
levelEffect     = 4
goldEffect      = 5
biteEffect      = 6
starEffect      = 7
freezeEffect    = 8
tagEffect       = 9
triumphEffect   = 10

note            .macro
                .byte \3, <\1, >\1, \2
                .endmacro
noise           = $80

; Each note holds its length in ticks, frequency and waveform. Length zero ends the effect.
effectNotes
dareNotes       .note $1a1c, triangle, 4
                .byte 0
dareNearNotes   .note $2733, triangle, 4
                .byte 0
clockNotes      .note $1390, triangle, 8
                .byte 0
appearNotes     .note $2bd9, triangle, 7
                .note $3a89, triangle, 12
                .byte 0
levelNotes      .note $0e9a, triangle, 9
                .note $1173, triangle, 9
                .note $15ed, triangle, 16
                .byte 0
goldNotes       .note $22cd, triangle, 14
                .byte 0
biteNotes       .note $1800, noise | gate, 3
                .note $15ed, triangle, 4
                .note $1173, triangle, 4
                .note $0e9a, triangle, 9
                .byte 0
starNotes       .note $1d34, triangle, 5
                .note $22e6, triangle, 5
                .note $2bd9, triangle, 5
                .note $3a69, triangle, 14
                .byte 0
freezeNotes     .note $1390, triangle, 5
                .note $0f82, triangle, 5
                .note $0c4e, triangle, 5
                .note $09c8, triangle, 14
                .byte 0
        ; The teasing chant of every playground, G G E A G E, then again higher and faster, and a raspberry.
tagNotes        .note $1800, noise | gate, 3
                .note $3426, triangle, 8
                .note $3426, triangle, 8
                .note $2bd9, triangle, 8
                .note $3a89, triangle, 8
                .note $3426, triangle, 8
                .note $2bd9, triangle, 13
                .note $459c, triangle, 5
                .note $459c, triangle, 5
                .note $3a89, triangle, 5
                .note $4e23, triangle, 5
                .note $459c, triangle, 5
                .note $3a89, triangle, 10
                .note $0a00, noise | gate, 3
                .note $0700, noise | gate, 3
                .note $0a00, noise | gate, 3
                .note $0500, noise | gate, 9
                .byte 0
triumphNotes    .note $1800, noise | gate, 3
                .note $22ce, triangle, 6
                .note $2bd9, triangle, 6
                .note $3426, triangle, 6
                .note $459c, triangle, 11
                .note $3426, triangle, 6
                .note $459c, triangle, 20
                .byte 0

effectStart     .byte dareNotes-effectNotes, dareNearNotes-effectNotes, clockNotes-effectNotes
                .byte appearNotes-effectNotes, levelNotes-effectNotes, goldNotes-effectNotes
                .byte biteNotes-effectNotes, starNotes-effectNotes, freezeNotes-effectNotes
                .byte tagNotes-effectNotes, triumphNotes-effectNotes

                .include "../shared/pad.asm"

