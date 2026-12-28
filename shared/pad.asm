; Two very low pulse voices, slightly out of tune, behind a low-pass filter, their
; pulse widths gliding in opposite directions. They are silent while the heads are
; far apart and the master volume raises them as the chaser closes in.
; In: A distance between the heads.
updatePad       eor #$ff
                sec
                adc #approachRange      ; closeness = approachRange - distance
                bcs +
                lda #0
+               sta padLevel
                lsr
                lsr
                lsr                     ; volume 0 to 12
                ldy #pulse|gate
                ldx effectHold
                beq +
        ; A gold or tag sound gets full volume, and the hum steps aside for it.
                lda #15
                ldy #pulse
+               ora #lowPass
                sta sidRegisters+24
                sty sidInitialValues+4
                sty sidInitialValues+11
        ; The hum is deep while player 1 chases and a little higher for player 2.
                lda chaser
                clc
                adc #>lowFrequency      ; chaser is 0 or 1
                sta sidInitialValues+1
                sta sidInitialValues+8
                inc padPhase            ; one sweep in about 5 s
                lda padPhase
                bpl +
                eor #$ff                ; a triangle wave, 0 to 127
+               tax
                asl
                asl
                asl
                asl
                sta sidInitialValues+2
                eor #$ff                ; the second voice glides the other way
                sta sidInitialValues+9
                txa
                lsr
                lsr
                lsr
                lsr
                clc
                adc #4                  ; widths from a quarter to three quarters
                sta sidInitialValues+3
                eor #$0f
                sta sidInitialValues+10
                ldx #13                 ; voices 1 and 2; voice 3 belongs to the effects
_copy           lda sidInitialValues,x
                sta sidRegisters,x
                dex
                bpl _copy
        .if variedChimes
        ; The extended title tune leaves its own filter settings behind.
                lda #humCutoff
                sta sidRegisters+22
                lda #$03
                sta sidRegisters+23
        .endif
                lda effectHold
                beq _done
                dec effectHold
                bne _done
                lda #triangle           ; let the effect's voice go
                sta sidRegisters+18
_done           rts

; A short bell-like note on voice 3. In: A and Y frequency low and high.
strike = *
                ldx #48
                stx effectHold
                ldx #$09
                stx sidRegisters+19
        .if variedChimes
                ldx #0
                stx sidRegisters+20
        .endif
                sta sidRegisters+14
                sty sidRegisters+15
                ldx #triangle
                stx sidRegisters+18
                inx
                stx sidRegisters+18
                rts

approachRange   = 100
triangle        = $10
pulse           = $40
gate            = 1
lowPass         = $10
humCutoff       = 14
lowFrequency    = $03a9                 ; A1
otherFrequency  = $03ad                 ; a fraction sharp, so the two drift

; Frequency, pulse width, control, attack/decay, sustain/release for each voice.
; Bytes 4, 9 to 11 and 24 change as the game runs.
sidInitialValues
                .byte <lowFrequency,>lowFrequency,0,8,pulse,$a9,$31
                .byte <otherFrequency,>otherFrequency,0,8,pulse,$a9,$31
                .fill 7,0
                .byte 0,humCutoff,$03,lowPass   ; voices 1 and 2 filtered
