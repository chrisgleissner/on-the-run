; Advance the match clock and award survival points.
; Schedule layout changes at fixed elapsed times.

; Credit time survived and schedule level changes and the match finish.
; In: current chaser, dare rate and match timers. Out: updated scores and timers.
; Clobbers: A, X, Y.
updateMatchClock
                jsr updateDare
                lda chaser
                eor #1
                tax
                lda survivalFrames,x
                clc
                adc dareRate
                cmp #gameFramesPerSecond
                bcc _keep
                sbc #gameFramesPerSecond
                sta survivalFrames,x
                lda #runAward
                sta awardKind
                lda #1
                jsr addScore
                ldy dareRate
                dey
                beq _countMatchSecond
                lda dareEffects-1,y
                jsr startEffect
                jmp _countMatchSecond
_keep           sta survivalFrames,x
_countMatchSecond
                dec framesToSecond
                bne _done
                lda #gameFramesPerSecond
                sta framesToSecond
                inc levelElapsed
                lda levelElapsed
                cmp #levelSeconds-warningSeconds
                bcc _done
                cmp #levelSeconds
                beq _over
                lda #clockEffect
                jmp startEffect
_over           lda levelIndex
                cmp #lastLevel
                bne +
                jsr payTails
                jmp showResult
+               lda #0
                sta levelElapsed
                inc nextLevel
_done           rts

dareEffects     .byte dareEffect,dareEffect,dareNearEffect
