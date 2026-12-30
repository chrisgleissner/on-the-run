; Float through walls on the same figure eight every round. One horizontal
; sweep takes two vertical sweeps. A full lap takes 16, 10.24 or 8 seconds.
ghostX = spriteX+5
ghostY = spriteY+5
ghostSpeed      .byte 0,0,82,128,164
ghostPhase      .byte 0
ghostFraction   .byte 0
ghostTouch      .byte 0,0
ghostFreeze     .byte 0,0

resetGhost      lda #0
                sta ghostPhase
                sta ghostFraction
                sta ghostTouch
                sta ghostTouch+1
                sta ghostFreeze
                sta ghostFreeze+1
                jmp positionGhost

; Count down after movement so a new hit blocks the next 50 game ticks.
advanceGhost    ldx #1
_thaw           lda ghostFreeze,x
                beq +
                dec ghostFreeze,x
+               dex
                bpl _thaw
                ldx levelIndex
                cpx #2
                bcc _done
                lda headStart
                bne _done                     ; never penalise a frozen chaser
                lda ghostFraction
                clc
                adc ghostSpeed,x
                sta ghostFraction
                bcc +
                inc ghostPhase
                jsr positionGhost
+               ldx #1
_player         lda playerX,x
                sec
                sbc ghostX
                clc
                adc #5
                cmp #11
                bcs _clear
                lda playerY,x
                sec
                sbc ghostY
                clc
                adc #5
                cmp #11
                bcs _clear
                lda ghostTouch,x
                bne _next
                inc ghostTouch,x
                lda #gameFramesPerSecond
                sta ghostFreeze,x
                lda sprintEnergy,x
                sec
                sbc #maxSprintEnergy/2
                bcs +
                lda #0
+               sta sprintEnergy,x
                jmp _next
_clear          lda #0
                sta ghostTouch,x
_next           dex
                bpl _player
_done           rts

; Fold the phase into two triangle waves, a quarter vertical cycle apart.
positionGhost   lda ghostPhase
                bpl +
                eor #$ff
+               clc
                adc #16
                sta ghostX
                lda ghostPhase
                clc
                adc #32
                and #127
                cmp #64
                bcc +
                eor #127
+               clc
                adc #18
                sta ghostY
                rts

; Single-colour sprite centred on the same origin as the heads.
ghostImage      .fill 9,0
                .byte $00,$f0,$00
                .byte $03,$fc,$00
                .byte $07,$fe,$00
                .byte $0f,$ff,$00
                .byte $0e,$67,$00
                .byte $0e,$67,$00
                .byte $0f,$ff,$00
                .byte $0f,$ff,$00
                .byte $0f,$9f,$00
                .byte $0f,$9f,$00
                .byte $0f,$ff,$00
                .byte $0f,$ff,$00
                .byte $0d,$fb,$00
                .byte $08,$61,$00
                .fill 64-(*-ghostImage),0
