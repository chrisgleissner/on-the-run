; Keep the master volume and both hum gates steady. Changing $d418 at the
; end of a coin used to make the SID's DC offset jump (especially on a 6581).
; Instead, fade the detuned hum with complementary pulse widths: zero width
; is silent, and approaching heads widen the pulses. Slew one unit per tick
; so teleports, tags and level changes do not make a new step in the hum.
; In: A distance between the heads.
updatePad       eor #$ff
                sec
                adc #approachRange
                bcs +
                lda #0
+               sta padLevel
                lda padPhase
                cmp padLevel
                beq _width
                bcc _louder
                dec padPhase
                jmp _width
_louder         inc padPhase
_width          lda padPhase
                asl
                asl
                asl                     ; width 0..800 of 4096
                sta sidInitialValues+2
                eor #$ff
                sta sidInitialValues+9
                lda padPhase
                lsr
                lsr
                lsr
                lsr
                lsr
                sta sidInitialValues+3
                eor #$0f
                sta sidInitialValues+10
        ; The hum is deep while player 1 chases and a little higher for player 2.
                lda chaser
                clc
                adc #>lowFrequency
                sta sidInitialValues+1
                sta sidInitialValues+8
                ldx #13
_copy           lda sidInitialValues,x
                sta sidRegisters,x
                dex
                bpl _copy
        .if variedChimes
        ; Keep both hum voices on the low-pass filter.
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
; Only frequency and pulse width change while the hum is running.
sidInitialValues
                .byte <lowFrequency,>lowFrequency,0,0,pulse|gate,$a9,$11
                .byte <otherFrequency,>otherFrequency,$ff,$0f,pulse|gate,$a9,$11
                .fill 7,0
                .byte 0,humCutoff,$03,lowPass|15   ; voices 1 and 2 filtered
