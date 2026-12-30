; Advance the match clock and award survival points.
; Schedule layout changes at fixed elapsed times.

; Credit time survived and schedule level changes and the match finish.
; In: current chaser and match timers. Out: updated scores and timers.
; Clobbers: A, X, Y.
updateMatchClock
                ldx chaser
                txa
                eor #1
                tax
                inc survivalFrames,x
                lda survivalFrames,x
                cmp #gameFramesPerSecond
                bne _countMatchSecond
                lda #0
                sta survivalFrames,x
                lda #1
                jsr addScore
_countMatchSecond
                dec framesToSecond
                bne _done
                lda #gameFramesPerSecond
                sta framesToSecond
                inc levelElapsed
                lda levelElapsed
                cmp #levelSeconds
                bne _done
                lda levelIndex
                cmp #lastLevel
                bne +
                jmp showResult
+               lda #0
                sta levelElapsed
                inc nextLevel
_done           rts
